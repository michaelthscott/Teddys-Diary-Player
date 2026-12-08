//
//  DiaryPartTests.swift
//  TeddysDiaryTests
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import Testing
import PerformanceSpeech
@testable import TeddysDiary

struct DiaryPartTests {
    let parts = DiaryPart.parts(of: .bundled)

    /// An entry is split into its sentences, each without the spaces around it.
    @Test func testSplitsIntoSentences() {
        let sentences = DiaryPart.sentences(in: "Twinbrook with Joan. Went shopping and paid bills afterwards and met Sarah. Phoned Mike. It’s very cold and snowy in London.")
        #expect(sentences == ["Twinbrook with Joan.", "Went shopping and paid bills afterwards and met Sarah.", "Phoned Mike.", "It’s very cold and snowy in London."])
    }

    /// A number in brackets, or with a decimal point, doesn't end a sentence.
    @Test func testKeepsAbbreviationsInTheirSentence() {
        #expect(DiaryPart.sentences(in: "Joan (17), a keen birdwatcher, saw a white wagtail in 2.5 inches of snow at Lambeg.").count == 1)
    }

    /// Each day opens with its date, then Teddy's entry, all read by Teddy.
    @Test func testOrdersEachDay() throws {
        let day = parts.filter { $0.weekIndex == 3 && $0.dayIndex == 1 }
        #expect(day.first?.kind == .date)
        #expect(day.first?.string == "Tuesday the fifteenth.")
        #expect(day.first?.heading == "TUESDAY 15")
        #expect(day.dropFirst().allSatisfy { $0.kind == .entry })
        #expect(day.dropFirst().first?.string == "Twinbrook with Joan.")
        #expect(day.allSatisfy { $0.role == .teddy })
    }

    /// Only the last part of a day is final. The date ends its own passage, and every other sentence
    /// is followed by another.
    @Test func testPositions() {
        for (index, part) in parts.enumerated() {
            let next = parts.indices.contains(index + 1) ? parts[index + 1] : nil
            let endsDay = next.map { $0.weekIndex != part.weekIndex || $0.dayIndex != part.dayIndex } ?? true
            let endsPassage = next.map { $0.kind != part.kind } ?? true
            if endsDay {
                #expect(part.position == .final, "\(part.string)")
            } else if endsPassage {
                #expect(part.position == .end, "\(part.string)")
            } else {
                #expect(part.position == .caesura, "\(part.string)")
            }
        }
    }

    /// Each week opens with its months and year, before its first day's date.
    @Test func testAnnouncesEachWeek() {
        let months = parts.enumerated().filter { $0.element.kind == .month }
        #expect(months.count == 54)
        for (index, part) in months {
            #expect(part.dayIndex == 0)
            #expect(parts[index + 1].kind == .date)
        }
        #expect(months.first?.element.string == "December 1984.")
        #expect(months.first?.element.heading == "DECEMBER 1984")
    }

    /// The parts are numbered in order, so a part's identifier is its place in the diary.
    @Test func testIdentifiersAreTheirPlaces() {
        #expect(parts.map(\.id) == Array(parts.indices))
    }
}
