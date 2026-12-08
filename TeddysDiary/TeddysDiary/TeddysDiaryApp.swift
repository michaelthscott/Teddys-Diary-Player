//
//  TeddysDiaryApp.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import SwiftUI
import AVFoundation
import PerformanceSpeech

private let musicVolumeKey = "MusicVolume"

@main
struct TeddysDiaryApp: App {
    @State private var performance: Performance
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // The recitation, the roles' volumes and the music's volume are tuned in the settings, and
        // kept between launches. The app loads and saves them, rather than the performance, so that
        // performances made in tests leave them alone.
        let performance = Performance(startDate: Self.startDate)
        performance.style = .saved()
        performance.speakers.volumes = Speakers.savedVolumes()
        if let musicVolume = UserDefaults.standard.object(forKey: musicVolumeKey) as? NSNumber {
            performance.musicVolume = min(max(musicVolume.floatValue, 0), 1)
        }
        _performance = State(initialValue: performance)
    }

    /// The day to start from, given in a debug build as a launch argument such as
    /// `-StartDate 1985-01-15`, so that a later day can be heard without waiting for it.
    private static var startDate: Date? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "StartDate").flatMap(Diary.dateFormatter.date(from:))
        #else
        nil
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(performance)
                .environment(performance.speakers)
                // A voice downloaded while the app is open is taken up, so the listener needn't relaunch it.
                .task {
                    for await _ in NotificationCenter.default.notifications(named: AVSpeechSynthesizer.availableVoicesDidChangeNotification) {
                        performance.speakers.refresh()
                    }
                }
                // The voices may have been downloaded in the system's settings while the app was in the background.
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        performance.speakers.refresh()
                    }
                }
                .modifier(SavesSettings(performance: performance))
        }
        // Tall enough to show nine weeks in ten whole, with the header and controls, and as wide as
        // the text's column.
        .defaultSize(width: 720, height: 860)
        #if os(macOS)
        Settings {
            SettingsWindow()
                .environment(performance)
                .environment(performance.speakers)
                // The settings can be open with the main window closed.
                .modifier(SavesSettings(performance: performance))
        }
        #endif
    }
}

/// Saves the settings whenever they change, for the next launch.
private struct SavesSettings: ViewModifier {
    let performance: Performance

    func body(content: Content) -> some View {
        content
            .onChange(of: performance.style) { _, style in
                style.save()
            }
            .onChange(of: performance.speakers.volumes) {
                performance.speakers.saveVolumes()
            }
            .onChange(of: performance.musicVolume) { _, volume in
                UserDefaults.standard.set(volume, forKey: musicVolumeKey)
            }
    }
}
