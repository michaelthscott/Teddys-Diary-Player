//
//  DiaryCursor.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation

/// Steps through the parts of the diary in the order they're recited, saying where each begins a
/// week, a day or an entry, so that the score's sections can be chosen for it.
nonisolated struct DiaryCursor: Sendable {
    let parts: [DiaryPart]
    /// The index of the current part, or `parts.endIndex` once every part has been recited.
    private(set) var index: Int
    /// The index of the part the cursor started at, which begins the performance.
    let startIndex: Int

    /// A cursor at the first part of the day of the date, or of the diary when the date is `nil` or
    /// isn't in it.
    init(diary: Diary, startingAt date: Date? = nil) {
        let parts = DiaryPart.parts(of: diary)
        self.parts = parts
        let days = diary.weeks.map(\.days)
        let start = date.flatMap { date in
            parts.firstIndex { days[$0.weekIndex][$0.dayIndex].date >= date }
        } ?? 0
        index = start
        startIndex = start
    }

    /// The part to recite next, or `nil` once every part has been recited.
    var currentPart: DiaryPart? {
        parts.indices.contains(index) ? parts[index] : nil
    }

    /// The part before the current one in this performance, or `nil` at its start.
    private var previousPart: DiaryPart? {
        index > startIndex && parts.indices.contains(index - 1) ? parts[index - 1] : nil
    }

    /// Whether the current part begins the performance.
    var isStartOfDiary: Bool {
        index == startIndex && currentPart != nil
    }

    /// Whether the current part begins a week, or the performance.
    var isStartOfWeek: Bool {
        guard let currentPart else { return false }
        return previousPart.map { $0.weekIndex != currentPart.weekIndex } ?? true
    }

    /// Whether the current part begins a day, or the performance.
    var isStartOfDay: Bool {
        guard let currentPart else { return false }
        return previousPart.map { $0.weekIndex != currentPart.weekIndex || $0.dayIndex != currentPart.dayIndex } ?? true
    }

    /// Whether the current part begins Teddy's entry for its day.
    var isStartOfEntry: Bool {
        currentPart.map { $0.kind == .entry && $0.index == 0 } ?? false
    }

    /// Moves on to the next part, returning the part moved past.
    @discardableResult
    mutating func next() -> DiaryPart? {
        defer { index = min(index + 1, parts.endIndex) }
        return currentPart
    }
}
