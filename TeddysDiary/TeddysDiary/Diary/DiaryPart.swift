//
//  DiaryPart.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import NaturalLanguage
import PerformanceSpeech

/// Who recites a part: Teddy reads her diary and the date of each day.
nonisolated enum DiaryRole: Int, Sendable, CaseIterable {
    case teddy

    /// The role's place among the speakers' roles.
    var index: Int { rawValue }
}

/// One sentence of the diary as it's recited: the announcement of a week's months, of a day's
/// date, or a sentence of Teddy's entry for the day.
nonisolated struct DiaryPart: Identifiable, Sendable, Hashable {
    enum Kind: Sendable, Hashable {
        /// The week's months and year, such as "December, January 1984."
        case month
        /// The day's weekday and date, such as "Monday the twenty-fourth."
        case date
        /// A sentence of Teddy's entry.
        case entry
    }

    /// The part's place in the whole diary, counting from 0.
    let id: Int
    /// The index of the part's week in the diary.
    let weekIndex: Int
    /// The index of the part's day in its week.
    let dayIndex: Int
    let kind: Kind
    /// The part as it's spoken.
    let string: String
    /// The part as it's shown, such as "MONDAY 24" for "Monday the twenty-fourth."
    let heading: String
    /// The part's place among the parts of its kind on its day, counting from 0.
    let index: Int
    /// Where the part comes in its passage. The last part of a day ends it.
    let position: PartPosition

    var role: DiaryRole {
        .teddy
    }

    /// The text split into sentences, without the spaces between them.
    static func sentences(in text: String) -> [String] {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        return tokenizer.tokens(for: text.startIndex..<text.endIndex)
            .map { text[$0].trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    /// Every part of the diary, in the order they're recited: each week's months and year before its
    /// first day, each day's date, then the sentences of its entry.
    ///
    /// The months and the date each end a passage of their own. Each sentence but the last of an
    /// entry is followed by another, and the last part of each day ends it, so it pauses for longer
    /// before the next day.
    static func parts(of diary: Diary) -> [DiaryPart] {
        var parts: [DiaryPart] = []
        for (weekIndex, week) in diary.weeks.enumerated() {
            for (dayIndex, day) in week.days.enumerated() {
                // Each passage's sentences, as they're spoken and as they're shown.
                var passages: [(Kind, [(String, String)])] = []
                if dayIndex == 0 {
                    passages.append((.month, [(week.announcement, week.title)]))
                }
                passages.append((.date, [(day.announcement, day.heading)]))
                if let teddy = day.teddy {
                    passages.append((.entry, sentences(in: teddy).map { ($0, $0) }))
                }
                passages.removeAll { $0.1.isEmpty }
                for (passageIndex, (kind, sentences)) in passages.enumerated() {
                    let isLastPassage = passageIndex == passages.count - 1
                    for (index, (sentence, heading)) in sentences.enumerated() {
                        let isLast = index == sentences.count - 1
                        let position: PartPosition = isLast ? (isLastPassage ? .final : .end) : .caesura
                        parts.append(DiaryPart(id: parts.count, weekIndex: weekIndex, dayIndex: dayIndex, kind: kind,
                                               string: sentence, heading: heading, index: index, position: position))
                    }
                }
            }
        }
        return parts
    }
}
