//
//  Tunes.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import PerformanceMusic

nonisolated extension NoteSelection {
    /// The diary's music: patterns three wide from the Star of the County Down, at a gentle tempo.
    /// The patterns are made privately from the tune by PerformanceKit's `performance-patterns`
    /// tool, and shipped as the `NotePatterns` data asset.
    static let diary: NoteSelection = {
        do {
            return NoteSelection(patterns: try .asset(named: "NotePatterns"), operations: [.union], tempo: 66)
        } catch {
            fatalError("Failed to read the note patterns: \(error)")
        }
    }()
}

nonisolated extension Instrument {
    // The string quartet, in the app's naming, with middle C as C3.
    static let violinI = Instrument(name: "Violin I", program: .violin, range: .g2 ... .e6)
    static let violinII = Instrument(name: "Violin II", program: .violin, range: .g2 ... .a5)
    static let viola = Instrument(name: "Viola", program: .viola, range: .c2 ... .e5)
    static let cello = Instrument(name: "Cello", program: .cello, range: .c1 ... .a3)

    static let quartet = [violinI, violinII, viola, cello]
}
