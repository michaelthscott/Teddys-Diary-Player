//
//  DiaryTests.swift
//  TeddysDiaryTests
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import Testing
@testable import TeddysDiary

struct DiaryTests {
    let diary = Diary.bundled

    /// The diary runs for 54 weeks of seven days, from Christmas Eve 1984 to the fifth of January
    /// 1986.
    @Test func testDecodesTheWholeDiary() throws {
        #expect(diary.weeks.count == 54)
        #expect(diary.days.count == 378)
        #expect(diary.weeks.allSatisfy { $0.days.count == 7 })
        let first = try #require(diary.days.first)
        let last = try #require(diary.days.last)
        #expect(Diary.dateFormatter.string(from: first.date) == "1984-12-24")
        #expect(Diary.dateFormatter.string(from: last.date) == "1986-01-05")
    }

    /// Some days have no entry, but every day has a weekday and date.
    @Test func testDaysWithoutAnEntry() {
        let unwritten = diary.days.filter { $0.teddy == nil }
        #expect(!unwritten.isEmpty)
        #expect(diary.days.allSatisfy { !$0.weekday.isEmpty })
    }

    /// The date is announced in words, and shown as the weekday in capitals and the day of the month.
    @Test func testAnnouncesTheDate() throws {
        let first = try #require(diary.days.first)
        #expect(first.announcement == "Monday the twenty-fourth.")
        #expect(first.heading == "MONDAY 24")
        #expect(diary.weeks[2].days[0].heading == "MONDAY 7")
    }

    /// A week is titled with its months, both when it spans two, and the year of its first day.
    @Test func testTitlesTheWeek() {
        #expect(diary.weeks[0].title == "DECEMBER 1984")
        #expect(diary.weeks[0].announcement == "December 1984.")
        #expect(diary.weeks[1].title == "DECEMBER/JANUARY 1984")
        #expect(diary.weeks[1].announcement == "December, January 1984.")
        #expect(diary.weeks[2].title == "JANUARY 1985")
        #expect(diary.weeks[2].announcement == "January 1985.")
    }

    @Test(arguments: [(1, "first"), (2, "second"), (3, "third"), (11, "eleventh"), (12, "twelfth"),
                      (20, "twentieth"), (21, "twenty-first"), (22, "twenty-second"), (30, "thirtieth"), (31, "thirty-first")])
    func testOrdinals(day: Int, word: String) {
        #expect(Day.ordinal(day) == word)
    }
}
