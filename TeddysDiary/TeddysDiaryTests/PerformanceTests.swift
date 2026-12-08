//
//  PerformanceTests.swift
//  TeddysDiaryTests
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import AVFoundation
import Testing
import PerformanceMusic
import PerformanceSpeech
import PerformanceTestSupport
import PerformanceUtilities
@testable import TeddysDiary

extension Speakers {
    /// The installed voices, listed once for all the tests, as listing them is slow.
    private static let installedVoices = AVSpeechSynthesisVoice.speechVoices()

    /// Speakers for the diary's roles, from the installed voices listed once.
    static func cachedDiary() -> Speakers {
        Speakers(roles: RoleConfiguration.diary, installedVoices: installedVoices)
    }
}

/// The score, the cues it makes for the diary, and a whole week performed on a manual clock, with
/// the parts recited by a stand-in that records them rather than by real speech.
@MainActor
struct PerformanceTests {
    let clock = ManualClock()
    let soundBank: SoundBank
    let speech: RecordingSpeech
    /// The diary's first week alone, so that a whole performance takes a week.
    let diary = Diary(weeks: [Diary.bundled.weeks[0]])

    init() async throws {
        soundBank = try SoundBank(clock: clock)
        speech = RecordingSpeech(clock: clock, gate: soundBank.pauseGate)
        // Loading the presets takes longer than the clock waits for the music to reach its next
        // sleep, so they're loaded before anything is timed.
        try await soundBank.warmUp(Instrument.quartet)
    }

    /// Moves the clock on a second at a time until the condition holds, or a few minutes have passed.
    private func advance(until condition: () -> Bool) async {
        for _ in 0..<300 where !condition() {
            await clock.advance(by: .seconds(1))
        }
    }

    private func performance(diary: Diary? = nil, startDate: Date? = nil) -> Performance {
        Performance(diary: diary ?? self.diary, speakers: .cachedDiary(), soundBank: soundBank, speech: speech,
                    startDate: startDate, randomNumberGenerator: SeededRandomNumberGenerator(seed: 1))
    }

    /// The bundled score has every section the performance plays, music in each intermission, and
    /// the quartet's four instruments.
    @Test func testBundledScore() {
        let score = DiaryScore.bundled
        #expect(score.score.title == "Teddy's Diary")
        for intermission in [score.introduction, score.week, score.day] {
            #expect(!intermission.tracks.isEmpty)
            #expect(intermission.seconds > 0)
        }
        #expect(score.titleRest > .zero)
        #expect(score.score.instruments == Set(Instrument.quartet))
        #expect(score.entryFirstPart.tracks.allSatisfy { $0.notes == .diary })
    }

    /// Each part gets the section of the score for where it comes, and the role that reads it:
    /// Teddy reads the dates and entries from the centre.
    @Test func testCuesTakeTheirRolesAndSections() throws {
        let performance = performance(diary: .bundled, startDate: Diary.dateFormatter.date(from: "1985-01-15"))
        var sequence = EventsSequence(performance: performance)
        let score = performance.score
        let speakers = performance.speakers
        var cues: [Cue] = []
        while cues.count < 12, let cue = sequence.next() {
            cues.append(cue)
        }
        let first = try #require(cues.first)
        #expect(first.beginsDiary)
        #expect(first.intermissionLength == .seconds(score.introduction.seconds))
        #expect(first.weekIndex == 3)
        #expect(first.recitationStart == .seconds(score.date.recitationStart))
        for cue in cues {
            let role = cue.part.role.index
            #expect(cue.speaker == speakers.speaker(forRole: role))
            #expect(cue.pan == 0)
            #expect(cue.declamation.position == cue.part.position)
            let expected: Interlude = switch (cue.part.kind, cue.part.index) {
            case (.month, _), (.date, _): score.date
            case (.entry, 0): score.entryFirstPart
            case (.entry, _): score.entryLaterParts
            }
            #expect(cue.recitationStart == .seconds(expected.recitationStart))
            #expect(cue.events.count == expected.tracks.flatMap(\.instruments).count)
        }
        // The next day opens with the day's intermission, not the week's.
        let nextDay = try #require(cues.first { $0.part.dayIndex == 2 })
        #expect(nextDay.intermissionLength == .seconds(score.day.seconds))
        #expect(nextDay.weekIndex == nil)
    }

    /// A seeded composer keeps every instrument of the quartet within its range, in every section.
    @Test func testTheQuartetStaysWithinItsRanges() throws {
        let performance = performance(diary: .bundled)
        var sequence = EventsSequence(performance: performance)
        var count = 0
        while count < 60, let cue = sequence.next() {
            for event in cue.intermission + cue.events {
                let range = try #require(event.instrument.range)
                #expect(event.notes.elements.allSatisfy { range.contains($0.value) }, "\(event.instrument)")
            }
            count += 1
        }
    }

    /// A whole week is performed: every part recited in order, each by its role's voice, at its
    /// pan, and the performance stops by itself at the end.
    @Test(.timeLimit(.minutes(2))) func testPerformsAWholeWeek() async throws {
        let performance = performance()
        let expected = DiaryPart.parts(of: diary)
        let elapsed = await clock.measure { @MainActor in
            performance.play()
            while performance.state != .stopped {
                try? await Task.sleep(for: .milliseconds(1))
            }
        }
        #expect(speech.recitations.map(\.string) == expected.map { Declamation(string: $0.string, position: $0.position).words.map(\.text).joined(separator: " ") })
        let speakers = performance.speakers
        for (recitation, part) in zip(speech.recitations, expected) {
            #expect(recitation.voice == speakers.speaker(forRole: part.role.index).id)
            #expect(recitation.pan == speakers.pan(forRole: part.role.index))
            #expect(recitation.volume == speakers.volume(forRole: part.role.index))
        }
        // The recitations follow one another in time, after the title's rest and the introduction.
        let starts = speech.recitations.map(\.start.offset)
        #expect(starts == starts.sorted())
        let introduction = performance.score.titleRest + .seconds(performance.score.introduction.seconds)
        #expect((starts.first ?? .zero) >= introduction)
        #expect(elapsed > introduction + speech.length * expected.count)
        #expect(performance.progress.recitedPartIDs == Set(expected.map(\.id)))
        #expect(performance.progress.currentPart == nil)
        #expect(speech.warmUps.count == 1)
    }

    /// Stopping part-way through stops the speech and leaves the performance ready to start again.
    @Test(.timeLimit(.minutes(1))) func testStops() async {
        let performance = performance()
        performance.play()
        await advance { !speech.recitations.isEmpty }
        #expect(performance.state == .playing)
        performance.stop()
        #expect(performance.state == .stopped)
        #expect(speech.stopCount == 1)
        #expect(performance.progress.currentPart == nil)
    }

    /// Pausing holds the performance in place, and resuming carries on from there.
    @Test(.timeLimit(.minutes(1))) func testPausesAndResumes() async {
        let performance = performance()
        performance.play()
        await advance { !speech.recitations.isEmpty }
        performance.pause()
        #expect(performance.state == .paused)
        let recited = speech.recitations.count
        await clock.advance(by: .seconds(60))
        #expect(speech.recitations.count == recited)
        #expect(recited > 0)
        performance.resume()
        #expect(performance.state == .playing)
        await advance { speech.recitations.count > recited }
        #expect(speech.recitations.count > recited)
        performance.stop()
    }
}
