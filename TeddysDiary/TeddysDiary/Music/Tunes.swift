//
//  Tunes.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import PerformanceMusic
import PerformanceUtilities

// DRAFT: the tunes are transcribed from memory, and are to be checked against a score before
// they're relied on. Pitches are in the app's naming, with middle C as C3. Durations are at the
// standard tempo, a crotchet to the beat; each tune's key and time signature are in its comment.

nonisolated extension Tune {
    /// The Star of the County Down, in E aeolian, 3/4: the first verse's tune, then the chorus's.
    static let starOfTheCountyDown = Tune("The Star of the County Down", [
        // Near to Banbridge town in the County Down
        Note(value: .b1, duration: .crotchet),
        Note(value: .e2, duration: .crotchet), Note(value: .e2, duration: .crotchet), Note(value: .d2, duration: .crotchet),
        Note(value: .e2, duration: .crotchet), Note(value: .g2, duration: .crotchet), Note(value: .a2, duration: .crotchet),
        Note(value: .b2, duration: .minim), Note(value: .a2, duration: .crotchet),
        Note(value: .g2, duration: .crotchet), Note(value: .e2, duration: .crotchet), Note(value: .d2, duration: .crotchet),
        // One morning in July
        Note(value: .e2, duration: .crotchet), Note(value: .e2, duration: .crotchet), Note(value: .d2, duration: .crotchet),
        Note(value: .e2, duration: .crotchet), Note(value: .g2, duration: .crotchet), Note(value: .a2, duration: .crotchet),
        Note(value: .b2, duration: .dottedMinim),
        // Down a boreen green came a sweet colleen
        Note(value: .d3, duration: .crotchet), Note(value: .d3, duration: .crotchet), Note(value: .c3, duration: .crotchet),
        Note(value: .b2, duration: .crotchet), Note(value: .a2, duration: .crotchet), Note(value: .b2, duration: .crotchet),
        Note(value: .c3, duration: .minim), Note(value: .b2, duration: .crotchet),
        Note(value: .a2, duration: .crotchet), Note(value: .g2, duration: .crotchet), Note(value: .e2, duration: .crotchet),
        // And she smiled as she passed me by
        Note(value: .e2, duration: .crotchet), Note(value: .e2, duration: .crotchet), Note(value: .d2, duration: .crotchet),
        Note(value: .e2, duration: .crotchet), Note(value: .g2, duration: .crotchet), Note(value: .a2, duration: .crotchet),
        Note(value: .b2, duration: .minim), Note(value: .a2, duration: .crotchet),
        Note(value: .g2, duration: .crotchet), Note(value: .e2, duration: .crotchet), Note(value: .d2, duration: .crotchet),
        Note(value: .e2, duration: .dottedMinim),
    ])

    /// Le Vieux Chalet, by Joseph Bovet (1911), in G major, 3/4: the first verse's tune.
    static let leVieuxChalet = Tune("Le Vieux Chalet", [
        // Là-haut sur la montagne
        Note(value: .g2, duration: .crotchet), Note(value: .g2, duration: .crotchet), Note(value: .a2, duration: .crotchet),
        Note(value: .b2, duration: .crotchet), Note(value: .b2, duration: .crotchet), Note(value: .c3, duration: .crotchet),
        Note(value: .b2, duration: .dottedMinim),
        // L'était un vieux chalet
        Note(value: .d3, duration: .crotchet), Note(value: .c3, duration: .crotchet), Note(value: .b2, duration: .crotchet),
        Note(value: .c3, duration: .minim), Note(value: .a2, duration: .crotchet),
        Note(value: .b2, duration: .dottedMinim),
        // Murs blancs, toit de bardeaux
        Note(value: .b2, duration: .minim), Note(value: .b2, duration: .crotchet),
        Note(value: .a2, duration: .crotchet), Note(value: .a2, duration: .crotchet), Note(value: .b2, duration: .crotchet),
        Note(value: .a2, duration: .dottedMinim),
        // Devant la porte un vieux bouleau
        Note(value: .a2, duration: .crotchet), Note(value: .b2, duration: .crotchet), Note(value: .c3, duration: .crotchet),
        Note(value: .d3, duration: .crotchet), Note(value: .c3, duration: .crotchet), Note(value: .b2, duration: .crotchet),
        Note(value: .a2, duration: .minim), Note(value: .b2, duration: .crotchet),
        Note(value: .a2, duration: .dottedMinim),
        // Là-haut sur la montagne
        Note(value: .g2, duration: .crotchet), Note(value: .g2, duration: .crotchet), Note(value: .a2, duration: .crotchet),
        Note(value: .b2, duration: .crotchet), Note(value: .b2, duration: .crotchet), Note(value: .c3, duration: .crotchet),
        Note(value: .d3, duration: .dottedMinim),
        // L'était un vieux chalet
        Note(value: .e3, duration: .crotchet), Note(value: .d3, duration: .crotchet), Note(value: .c3, duration: .crotchet),
        Note(value: .b2, duration: .minim), Note(value: .a2, duration: .crotchet),
        Note(value: .g2, duration: .dottedMinim),
    ])
}

nonisolated extension NoteSelection {
    /// The diary's music: patterns three wide from the Star of the County Down, at a gentle tempo.
    static let diary = NoteSelection(tunes: [.starOfTheCountyDown], operations: [.union], tempo: 66)
}

nonisolated extension Instrument {
    // The string quartet, in the app's naming, with middle C as C3.
    static let violinI = Instrument(name: "Violin I", program: .violin, range: .g2 ... .e6)
    static let violinII = Instrument(name: "Violin II", program: .violin, range: .g2 ... .a5)
    static let viola = Instrument(name: "Viola", program: .viola, range: .c2 ... .e5)
    static let cello = Instrument(name: "Cello", program: .cello, range: .c1 ... .a3)

    static let quartet = [violinI, violinII, viola, cello]
}
