//
//  Diary.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import Foundation
import PerformanceUtilities

/// Teddy's diary, from Christmas Eve 1984 to the fifth of January 1986, a week at a time.
nonisolated struct Diary: Decodable, Sendable {
    let weeks: [Week]

    /// The diary in the app's assets.
    static let bundled: Diary = {
        do {
            return try asset()
        } catch {
            fatalError("Failed to read the diary: \(error)")
        }
    }()

    /// Reads the diary from its data asset, where it's kept under a `diary` key.
    /// - Throws: `AssetError.missing` if there's no such asset, or the `DecodingError` if it can't be read.
    static func asset(named name: String = "Teddys-Diary", from bundle: Bundle = .main) throws -> Diary {
        try decoder.decode(File.self, from: assetData(name, from: bundle)).diary
    }

    /// Reads dates written as `1984-12-24`, each as the start of its day in UTC, so that a date
    /// is the same day wherever the diary is read.
    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(dateFormatter)
        return decoder
    }()

    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .gmt
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// The asset as it's stored.
    private struct File: Decodable {
        let diary: Diary
    }

    /// Every day, in order.
    var days: [Day] {
        weeks.flatMap(\.days)
    }
}

/// A week of the diary, numbered from 1.
nonisolated struct Week: Decodable, Sendable, Identifiable {
    let number: Int
    let days: [Day]

    var id: Int { number }

    /// The months the week falls in, in English, and the year of its first day.
    private var monthsAndYear: (months: [String], year: Int) {
        let months = [days.first, days.last].compactMap { $0.map { Day.months[$0.month - 1] } }
        let distinct = months.first == months.last ? Array(months.prefix(1)) : months
        return (distinct, days.first?.year ?? 0)
    }

    /// The week's title as it's shown, such as "DECEMBER/JANUARY 1984".
    var title: String {
        let (months, year) = monthsAndYear
        return "\(months.joined(separator: "/").uppercased()) \(year)"
    }

    /// The week's title as it's announced, such as "December, January 1984."
    var announcement: String {
        let (months, year) = monthsAndYear
        return "\(months.joined(separator: ", ")) \(year)."
    }
}

/// A day of the diary: its date, and Teddy's entry, if she wrote one.
nonisolated struct Day: Decodable, Sendable, Identifiable {
    /// The day's number in the diary, counting from 1.
    let number: Int
    let weekday: String
    let date: Date
    /// Teddy's entry, or `nil` on a day she didn't write.
    let teddy: String?

    var id: Int { number }

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// The date as it's announced, such as "Monday the twenty-fourth."
    var announcement: String {
        "\(weekday) the \(Self.ordinal(dayOfMonth))."
    }

    /// The date as it's shown, such as "MONDAY 24".
    var heading: String {
        "\(weekday.uppercased()) \(dayOfMonth)"
    }

    /// The months, in English whatever the listener's language, as Teddy wrote.
    static let months = ["January", "February", "March", "April", "May", "June", "July", "August",
                         "September", "October", "November", "December"]

    /// The day of the month in words, such as "twenty-fourth".
    static func ordinal(_ day: Int) -> String {
        let units = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth"]
        let teens = ["tenth", "eleventh", "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth",
                     "seventeenth", "eighteenth", "nineteenth"]
        switch day {
        case 1...9: return units[day]
        case 10...19: return teens[day - 10]
        case 20: return "twentieth"
        case 21...29: return "twenty-" + units[day - 20]
        case 30: return "thirtieth"
        case 31: return "thirty-first"
        default: return "\(day)th"
        }
    }

    /// The year the date falls in.
    var year: Int {
        Self.calendar.component(.year, from: date)
    }

    /// The month the date falls in, from 1 for January.
    var month: Int {
        Self.calendar.component(.month, from: date)
    }

    /// The day of the month, from 1.
    var dayOfMonth: Int {
        Self.calendar.component(.day, from: date)
    }
}

/// How far the performance has reached through the diary, for the views to follow.
@Observable final class DiaryProgress {
    /// The part being recited, or `nil` before the first and after the last.
    var currentPart: DiaryPart?
    /// The parts recited so far in this performance, by their identifiers.
    var recitedPartIDs: Set<DiaryPart.ID> = []
    /// Whether the diary's title has been shown, which happens as the performance starts.
    var isTitleAnnounced = false

    /// Forgets the last performance's progress, for the next to start afresh.
    func reset() {
        currentPart = nil
        recitedPartIDs = []
        isTitleAnnounced = false
    }
}
