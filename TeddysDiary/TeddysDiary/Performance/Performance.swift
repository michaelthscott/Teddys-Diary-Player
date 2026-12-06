//
//  Performance.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import os
import PerformanceMusic
import PerformanceSpeech
import PerformanceUtilities

nonisolated private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "TeddysDiary", category: "Performance")

nonisolated extension RoleConfiguration {
    /// Teddy reads her diary in Moira's Irish voice, from the centre.
    static let teddy = RoleConfiguration(name: "Teddy", language: "en-IE", preferredVoiceNames: ["Moira"],
                                         pace: 1, standardVolume: 1, pan: 0)

    /// The diary's roles, in the order of `DiaryRole`.
    static let diary = [teddy]
}

/// A performance of the diary with a string quartet's accompaniment.
///
/// The performance runs as a single cancellable task on the main actor, performing one cue for each
/// part as the score notates it. Any intermission plays in full first. Then the part is recited on
/// the main actor once the cue reaches its recitation, while each instrument plays its stretches in
/// a child task off it, and the cue finishes when they're all done.
///
/// Pausing closes the sound bank's pause gate, which halts the accompaniment at its next note and
/// the recitation at its next part, and pauses the voice and the audio engine in place.
@Observable final class Performance {
    enum PlaybackState {
        case stopped
        case playing
        case paused
    }

    let diary: Diary
    /// Every part of the diary, in the order they're recited.
    let parts: [DiaryPart]
    let speakers: Speakers
    let score: DiaryScore
    let arranger: Arranger
    /// How far the performance has reached, for the views to follow.
    let progress = DiaryProgress()
    /// The day the performance starts from, or `nil` to start from the beginning.
    let startDate: Date?
    /// What the melodies are composed with. Each performance starts from a copy of it, so a seeded
    /// generator composes the same music every time.
    let randomNumberGenerator: any RandomNumberGenerator
    /// The number of weeks whose titles have been shown in this performance.
    private(set) var announcedWeekIndex: Int?
    /// How the parts are declaimed. Each part is shaped as its cue is made, so a change takes
    /// effect from the next part.
    var style = DeclamationStyle.standard
    /// How loud the music is played, from 0 to 1, against the voices. It's heard at once, even
    /// mid-performance. Changes are made in order with the engine's, so the last one set is heard.
    var musicVolume: Float = 1 {
        didSet {
            let volume = musicVolume
            controlEngine { await $0.setVolume(volume) }
        }
    }
    private(set) var state: PlaybackState = .stopped

    private let speech: any SpeechSynthesizing
    private let soundBank: SoundBank
    private var performanceTask: Task<Void, Never>?
    /// The most recent change to the audio engine. Each change waits for the previous one, so the
    /// engine is paused, resumed and stopped in the order they were requested.
    private var engineControlTask: Task<Void, Never>?

    /// Creates a performance of the diary as the score notates it.
    /// - Parameters:
    ///   - score: The score.
    ///   - diary: The diary.
    ///   - speakers: The voice for Teddy. By default, chosen for the diary's roles.
    ///   - soundBank: The sound bank to play on. By default, one of its own.
    ///   - speech: What recites the parts. By default, a speech synthesizer.
    ///   - startDate: The day to start from. By default, the first.
    ///   - randomNumberGenerator: What the melodies are composed with. By default, the system's.
    init(score: DiaryScore = .bundled,
         diary: Diary = .bundled,
         speakers: Speakers? = nil,
         soundBank: SoundBank? = nil,
         speech: (any SpeechSynthesizing)? = nil,
         startDate: Date? = nil,
         randomNumberGenerator: any RandomNumberGenerator = SystemRandomNumberGenerator()) {
        self.score = score
        arranger = Arranger(score: score.score)
        self.diary = diary
        parts = DiaryPart.parts(of: diary)
        self.speakers = speakers ?? Speakers(roles: RoleConfiguration.diary)
        do {
            self.soundBank = try soundBank ?? SoundBank()
        } catch {
            fatalError("Couldn't make the sound bank: \(error)")
        }
        self.speech = speech ?? SpeechSynthesizer(warmUpText: "Teddy's diary")
        self.startDate = startDate
        self.randomNumberGenerator = randomNumberGenerator
    }

    /// Starts performing the diary from the beginning, or resumes a paused performance.
    /// Does nothing if the performance is already playing.
    func play() {
        switch state {
        case .stopped:
            progress.reset()
            announcedWeekIndex = nil
            soundBank.pauseGate.resume()
            state = .playing
            performanceTask = Task { [weak self] in
                await self?.run()
            }
        case .paused:
            resume()
        case .playing:
            break
        }
    }

    /// Pauses the performance in place. Does nothing unless the performance is playing.
    func pause() {
        guard state == .playing else { return }
        soundBank.pauseGate.pause()
        speech.pause()
        controlEngine { await $0.pauseEngine() }
        state = .paused
    }

    /// Resumes a paused performance from where it was paused. Does nothing unless the performance is paused.
    func resume() {
        guard state == .paused else { return }
        controlEngine { soundBank in
            do {
                try await soundBank.resumeEngine()
            } catch {
                logger.error("Couldn't resume the audio engine: \(String(describing: error))")
            }
        }
        speech.resume()
        soundBank.pauseGate.resume()
        state = .playing
    }

    /// Stops the performance, silencing the voices and the accompaniment.
    func stop() {
        performanceTask?.cancel()
        performanceTask = nil
        // Release anything waiting at the gate so that it can see it has been cancelled.
        soundBank.pauseGate.resume()
        speech.stop()
        controlEngine { await $0.stopEngine() }
        progress.currentPart = nil
        state = .stopped
    }

    /// Changes the audio engine after any earlier change has been made.
    private func controlEngine(_ change: @escaping @Sendable (SoundBank) async -> Void) {
        let previous = engineControlTask
        let soundBank = soundBank
        engineControlTask = Task {
            await previous?.value
            await change(soundBank)
        }
    }

    /// Performs the diary from the start date.
    private func run() async {
        // The accompaniment starts the engine itself, outside the queue of engine changes, so let
        // the last performance's stop take effect first; otherwise it could stop this one's engine.
        await engineControlTask?.value
        // Ready the voices while the introduction plays, so that neither starts its first part stuttering.
        speech.warmUp(speakers.voices.map(\.voice))
        // Load every instrument before the introduction, so that none loads its preset while others play.
        let instruments = score.score.instruments
        controlEngine { soundBank in
            do {
                try await soundBank.warmUp(instruments)
            } catch {
                logger.error("Couldn't warm up the instruments: \(String(describing: error))")
            }
        }
        await engineControlTask?.value
        var events = EventsSequence(performance: self)
        // Where each instrument's melody stopped in the last part, for the next to carry on.
        var melodies: [String: Cycle<Note>] = [:]
        while !Task.isCancelled, let cue = events.next(continuing: melodies) {
            await soundBank.pauseGate.wait()
            guard !Task.isCancelled else { break }
            melodies = await perform(cue)
        }
        // A cancelled performance was stopped, and `stop()` has already tidied up — possibly
        // before a new performance started, which this mustn't disturb.
        guard !Task.isCancelled else { return }
        performanceTask = nil
        controlEngine { await $0.stopEngine() }
        progress.currentPart = nil
        state = .stopped
    }

    /// Performs one cue, returning when the recitation and every instrument have finished.
    /// - Returns: Where each instrument's melody stopped, not counting the intermission's.
    private func perform(_ cue: Cue) async -> [String: Cycle<Note>] {
        logger.debug("\(cue.description)")
        let soundBank = soundBank
        // Show the diary's title as the performance starts, and rest after it before the introduction.
        // Time paused doesn't count towards a rest.
        if cue.beginsDiary {
            progress.isTitleAnnounced = true
            if cue.titleRest > .zero {
                try? await soundBank.pauseGate.sleep(for: cue.titleRest)
                guard !Task.isCancelled else { return [:] }
            }
        }
        await EventPlayer.playIntermission(cue.intermission, lasting: cue.intermissionLength, on: soundBank)
        guard !Task.isCancelled else { return [:] }
        // Show the week's title before its first day, and rest after it.
        if let weekIndex = cue.weekIndex {
            announcedWeekIndex = weekIndex
            if cue.weekTitleRest > .zero {
                try? await soundBank.pauseGate.sleep(for: cue.weekTitleRest)
                guard !Task.isCancelled else { return [:] }
            }
        }
        // The recitation is a task of its own, so that instruments playing until it finishes can wait
        // for it. It runs on the main actor, as this does. Time paused doesn't count towards its start.
        let part = cue.part
        let declamation = cue.declamation
        let voice = cue.speaker.voice
        let pace = cue.pace
        let pan = cue.pan
        let volume = cue.volume
        let recitationStart = cue.recitationStart
        let recitation = Task {
            try? await soundBank.pauseGate.sleep(for: recitationStart)
            await soundBank.pauseGate.wait()
            guard !Task.isCancelled else { return }
            // The part is shown as recited before speech begins, so that the text appears as it's spoken.
            self.progress.currentPart = part
            self.progress.recitedPartIDs.insert(part.id)
            await self.speech.speak(declamation, in: voice, pace: pace, pan: pan, volume: volume)
        }
        // The events are `Sendable`, so they play off the main actor while the part is recited on it.
        let events = cue.events
        async let melodies = EventPlayer.play(events, on: soundBank, alongside: recitation)
        await withTaskCancellationHandler {
            await recitation.value
        } onCancel: {
            recitation.cancel()
        }
        return await melodies
    }
}
