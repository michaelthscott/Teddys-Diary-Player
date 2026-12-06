//
//  DiaryCursorTests.swift
//  TeddysDiaryTests
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import Testing
@testable import TeddysDiary

struct DiaryCursorTests {
    let diary = Diary.bundled

    private func date(_ string: String) throws -> Date {
        try #require(Diary.dateFormatter.date(from: string))
    }

    /// The cursor starts at the first part, which begins the diary, its first week and its first day.
    @Test func testStartsAtTheBeginning() {
        let cursor = DiaryCursor(diary: diary)
        #expect(cursor.currentPart?.id == 0)
        #expect(cursor.isStartOfDiary)
        #expect(cursor.isStartOfWeek)
        #expect(cursor.isStartOfDay)
        #expect(!cursor.isStartOfEntry)
    }

    /// Stepping through a day: the date, the entry's first sentence and later ones, and on to the
    /// next day.
    @Test func testStepsThroughADay() throws {
        var cursor = DiaryCursor(diary: diary, startingAt: try date("1985-01-15"))
        #expect(cursor.isStartOfDiary)
        #expect(cursor.currentPart?.kind == .date)
        cursor.next()
        #expect(!cursor.isStartOfDay)
        #expect(cursor.isStartOfEntry)
        #expect(cursor.currentPart?.string == "Twinbrook with Joan.")
        cursor.next()
        #expect(cursor.currentPart?.kind == .entry)
        #expect(!cursor.isStartOfEntry)
        while cursor.currentPart?.kind == .entry {
            cursor.next()
        }
        #expect(cursor.isStartOfDay)
        #expect(!cursor.isStartOfWeek)
        #expect(!cursor.isStartOfDiary)
        #expect(cursor.currentPart?.string == "Wednesday, the sixteenth of January.")
    }

    /// A new week begins with its first day.
    @Test func testBeginsEachWeek() {
        var cursor = DiaryCursor(diary: diary)
        var weekStarts: [Int] = []
        while let part = cursor.currentPart {
            if cursor.isStartOfWeek {
                weekStarts.append(part.weekIndex)
                #expect(cursor.isStartOfDay)
                #expect(part.dayIndex == 0)
            }
            cursor.next()
        }
        #expect(weekStarts == Array(0..<54))
    }

    /// The cursor moves past the last part to the end, and stays there.
    @Test func testFinishes() {
        var cursor = DiaryCursor(diary: diary)
        var count = 0
        while cursor.next() != nil {
            count += 1
        }
        #expect(count == cursor.parts.count)
        #expect(cursor.currentPart == nil)
        #expect(cursor.next() == nil)
        #expect(!cursor.isStartOfDay)
    }

    /// A date outside the diary, before or after it, starts the performance at the beginning.
    @Test func testStartDatesOutsideTheDiary() throws {
        #expect(DiaryCursor(diary: diary, startingAt: try date("1980-01-01")).currentPart?.id == 0)
        #expect(DiaryCursor(diary: diary, startingAt: try date("1990-01-01")).currentPart?.id == 0)
    }
}
