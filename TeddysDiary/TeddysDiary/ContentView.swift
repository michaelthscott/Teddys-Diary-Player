//
//  ContentView.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        #if os(macOS)
        // On macOS the settings are in the Settings window instead.
        PerformanceTab()
        #else
        TabView {
            Tab("Diary", systemImage: "book") {
                PerformanceTab()
            }
            Tab("Settings", systemImage: "gear") {
                SettingsTab()
            }
        }
        #endif
    }
}

/// A performance for previews, with its speakers in the environment.
struct PreviewPerformance: PreviewModifier {
    static func makeSharedContext() async throws -> Performance {
        Performance()
    }

    func body(content: Content, context: Performance) -> some View {
        content
            .environment(context)
            .environment(context.speakers)
    }
}

#Preview("ContentView", traits: .modifier(PreviewPerformance())) {
    ContentView()
}
