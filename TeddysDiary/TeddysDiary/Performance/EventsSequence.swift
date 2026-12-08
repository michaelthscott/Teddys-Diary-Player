//
//  EventsSequence.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import PerformanceMusic
import PerformanceSpeech
import PerformanceUtilities

/// The sections of the score the performance plays, looked up once, so that a score missing one
/// fails as the performance is made rather than part-way through.
nonisolated struct DiaryScore: Sendable {
    let score: Score
    /// The rest after the diary's title appears, before the introduction.
    let titleRest: Duration
    /// Played before the first day.
    let introduction: Intermission
    /// The rest after each week's title appears, before its first day's music.
    let weekTitleRest: Duration
    /// Played after each week, before the next.
    let week: Intermission
    /// Played after each day, before the next in the same week.
    let day: Intermission
    /// Opens the announcement of each day's date.
    let date: Interlude
    /// Opens the first sentence of an entry, and each later one.
    let entryFirstPart: Interlude
    let entryLaterParts: Interlude

    /// The score in the app's assets, played by the quartet.
    static let bundled: DiaryScore = {
        do {
            return try DiaryScore(score: .asset(instruments: Instrument.quartet, notes: .diary))
        } catch {
            fatalError("Failed to read the score: \(error)")
        }
    }()

    /// The score's sections for the diary.
    /// - Throws: A `ScoreError` if a section is missing, or recited where it shouldn't be, or not where it should.
    init(score: Score) throws {
        self.score = score
        titleRest = .seconds(try score.intermission("Diary", "Title").seconds)
        introduction = try score.intermission("Diary", "Introduction")
        weekTitleRest = .seconds(try score.intermission("Week", "Title").seconds)
        week = try score.intermission("Week", "Intermission")
        day = try score.intermission("Day", "Intermission")
        date = try score.interlude("Day", "Date")
        entryFirstPart = try score.interlude("Day", "Entry first part")
        entryLaterParts = try score.interlude("Day", "Entry later parts")
    }
}

/// Everything performed for one part of the diary: any rest and intermission before it, when the
/// part starts being recited, what the instruments play around it, and who recites it.
struct Cue {
    /// Whether the part begins the performance, so the diary's title appears before anything else.
    var beginsDiary = false
    /// The rest after the diary's title appears, before the intermission.
    var titleRest: Duration = .zero
    /// Played in full before the rest of the cue starts.
    let intermission: [Event]
    /// The length of the intermission, which lasts at least as long as its events.
    let intermissionLength: Duration
    /// The index of the week the part begins, whose title appears after the intermission, or `nil`.
    var weekIndex: Int? = nil
    /// The rest after the week's title appears.
    var weekTitleRest: Duration = .zero
    /// From the start of the cue's interlude to the start of the recitation.
    let recitationStart: Duration
    let events: [Event]
    let part: DiaryPart
    /// The part as it's to be recited, its pitch centred on the note its music plays most often.
    let declamation: Declamation
    let speaker: Speaker
    /// What the speaker's rate is multiplied by.
    var pace: Float = 1
    /// Where the speaker stands in stereo, from -1 on the left to 1 on the right.
    var pan: Float = 0
    /// How loud the speaker's role is played, from 0 to 1.
    var volume: Float = 1
}

extension Cue: CustomStringConvertible {
    var description: String {
        "intermission(\(intermissionLength)): \(intermission.map(\.description).joined(separator: "; ")); \(events.map(\.description).joined(separator: "; ")); speak(\(speaker.name) at \(recitationStart), pan \(pan)): \(part.string)"
    }
}

/// Produces the cues that make up a performance, one for each part of the diary, as the score notates them.
///
/// It reads the speakers on the main actor, so the performance drives it by calling `next()`
/// rather than iterating it.
struct EventsSequence {
    let performance: Performance
    private(set) var cursor: DiaryCursor
    /// The melodies are composed with a copy of the performance's random number generator, so a
    /// seeded generator composes the same music for every sequence of the performance.
    private var generator: AnyRandomNumberGenerator
    /// The melodies are arranged with a copy of the performance's arranger, so the composers' initial
    /// notes start afresh with each sequence too.
    private var arranger: Arranger

    init(performance: Performance) {
        self.performance = performance
        cursor = DiaryCursor(diary: performance.diary, startingAt: performance.startDate)
        generator = AnyRandomNumberGenerator(performance.randomNumberGenerator)
        arranger = performance.arranger
    }

    /// The cue for the next part of the diary, or `nil` once every part has been recited.
    /// - Parameter melodies: Where each instrument's melody stopped in the part before, by name, for
    ///   the instruments that continue theirs. An intermission starts them all afresh.
    mutating func next(continuing melodies: [String: Cycle<Note>] = [:]) -> Cue? {
        guard let part = cursor.currentPart else { return nil }
        let score = performance.score
        let intermission = currentIntermission
        let interlude = currentInterlude(for: part)
        var intermissionEvents: [Event] = []
        if let intermission {
            intermissionEvents = arranger.events(for: intermission.interlude, partDuration: .zero, using: &generator)
        }
        // The music is composed to last about as long as the part is expected to take to recite, and
        // the recitation's pitch then centres on the note the music plays most often.
        var declamation = Declamation(string: part.string, position: part.position, style: performance.style)
        let events = arranger.events(for: interlude, partDuration: declamation.expectedDuration,
                                     continuing: intermission == nil ? melodies : [:], using: &generator)
        declamation.baseline = Declamation.baseline(for: events)
        let role = part.role.index
        let speakers = performance.speakers
        let cue = Cue(beginsDiary: cursor.isStartOfDiary,
                      titleRest: cursor.isStartOfDiary ? score.titleRest : .zero,
                      intermission: intermissionEvents,
                      intermissionLength: .seconds(intermission?.seconds ?? 0),
                      weekIndex: cursor.isStartOfWeek ? part.weekIndex : nil,
                      weekTitleRest: cursor.isStartOfWeek ? score.weekTitleRest : .zero,
                      recitationStart: .seconds(interlude.recitationStart),
                      events: events,
                      part: part,
                      declamation: declamation,
                      speaker: speakers.speaker(forRole: role),
                      pace: speakers.pace(forRole: role),
                      pan: speakers.pan(forRole: role),
                      volume: speakers.volume(forRole: role))
        cursor.next()
        return cue
    }

    /// The introduction before the first day, or the intermission after the week or day that ends
    /// before the current part, the week's taking the place of the day's, or `nil` if the part
    /// doesn't begin a day.
    private var currentIntermission: Intermission? {
        let score = performance.score
        if cursor.isStartOfDiary {
            return score.introduction
        } else if cursor.isStartOfWeek {
            return score.week
        } else if cursor.isStartOfDay {
            return score.day
        } else {
            return nil
        }
    }

    /// The interlude that opens the part: the date's, which opens the week's months too, or the
    /// entry's first or later parts'.
    private func currentInterlude(for part: DiaryPart) -> Interlude {
        let score = performance.score
        switch part.kind {
        case .month, .date:
            return score.date
        case .entry:
            return part.index == 0 ? score.entryFirstPart : score.entryLaterParts
        }
    }
}
