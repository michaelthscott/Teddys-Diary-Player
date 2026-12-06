//
//  SettingsViews.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import SwiftUI
import PerformanceSpeech

// Adapted from The Ballad of Connaught Square's settings. They're copied rather than shared in
// PerformanceKit, as they read each app's own performance.

/// The voice for each role, chosen from those in its language, and how loud it's played.
struct SpeakersView: View {
    @Environment(Speakers.self) var speakers

    var body: some View {
        @Bindable var speakers = speakers
        VStack(alignment: .leading) {
            VoiceDownloadNotice(work: "The diary")
            // The roles are fixed by the diary, so their indices are stable identities.
            ForEach(speakers.roles.indices, id: \.self) { index in
                Picker(selection: $speakers.voices[index], label: Text(speakers.roles[index])) {
                    ForEach(speakers.availableSpeakers(forRole: index)) { speaker in
                        Text(speaker.name).tag(speaker)
                    }
                }
                volumeSlider(forRole: index)
            }
        }
    }

    /// How loud the role is played. Its title clears the role's volume, so that the role plays at
    /// its standard volume, which matches the voices. A change is heard from the role's next part.
    func volumeSlider(forRole role: Int) -> some View {
        let name = speakers.roles[role]
        let volume = Binding<Float> {
            speakers.volume(forRole: role)
        } set: {
            speakers.volumes[name] = $0
        }
        return LabeledContent {
            HStack {
                Slider(value: volume, in: 0...1)
                Text(volume.wrappedValue, format: .number.precision(.fractionLength(2)))
                    .monospacedDigit()
                    .frame(width: 44, alignment: .trailing)
            }
        } label: {
            Button("\(name) volume") {
                speakers.volumes[name] = nil
            }
            .buttonStyle(.plain)
            .help("Click to reset to the volume that matches the voices")
        }
    }
}

/// The tunables of the declamation, each reset to its standard value by clicking its title.
struct RecitationSettingsView: View {
    @Environment(Performance.self) var performance

    var body: some View {
        @Bindable var performance = performance
        let standard = DeclamationStyle.standard
        Section("Contour (semitones)") {
            slider("Rise to first stress", value: $performance.style.contourDepth, default: standard.contourDepth, in: 0...8)
            slider("Declination", value: $performance.style.declination, default: standard.declination, in: 0...6)
            slider("Final fall", value: $performance.style.finalFall, default: standard.finalFall, in: 0...8)
            slider("Question rise", value: $performance.style.finalRise, default: standard.finalRise, in: 0...8)
            slider("Stress boost", value: $performance.style.stressBoost, default: standard.stressBoost, in: 0...5)
        }
        Section("Rate (× default)") {
            slider("Base rate", value: $performance.style.baseRate, default: standard.baseRate, in: 0.4...1.6)
            slider("Stressed words", value: $performance.style.stressRate, default: standard.stressRate, in: 0.6...1.2)
        }
        Section("Pauses (ms)") {
            pause("Trailing …", $performance.style.trailingEllipsisPause, default: standard.trailingEllipsisPause)
            pause("Hesitation …", $performance.style.hesitationPause, default: standard.hesitationPause)
            pause("Comma", $performance.style.commaPause, default: standard.commaPause)
            pause("Between sentences", $performance.style.caesuraPause, default: standard.caesuraPause)
            pause("After the date or entry", $performance.style.endPause, default: standard.endPause)
            pause("End of the day", $performance.style.finalPause, default: standard.finalPause)
        }
    }

    /// A tunable's title, which resets the tunable to its standard value when clicked.
    private func resetTitle(_ title: String, reset: @escaping () -> Void) -> some View {
        Button(title, action: reset)
            .buttonStyle(.plain)
            .help("Click to reset to the standard value")
    }

    private func slider<Value: BinaryFloatingPoint>(_ title: String, value: Binding<Value>, default standard: Value, in range: ClosedRange<Value>) -> some View
    where Value.Stride: BinaryFloatingPoint {
        LabeledContent {
            HStack {
                Slider(value: value, in: range)
                Text(Double(value.wrappedValue), format: .number.precision(.fractionLength(2)))
                    .monospacedDigit()
                    .frame(width: 44, alignment: .trailing)
            }
        } label: {
            resetTitle(title) { value.wrappedValue = standard }
        }
    }

    private func pause(_ title: String, _ duration: Binding<Duration>, default standard: Duration) -> some View {
        let milliseconds = Binding<Double> {
            Double(duration.wrappedValue.components.seconds) * 1000 + Double(duration.wrappedValue.components.attoseconds) / 1e15
        } set: {
            duration.wrappedValue = .milliseconds(Int($0.rounded()))
        }
        return LabeledContent {
            HStack {
                Slider(value: milliseconds, in: 0...2000, step: 25)
                Text(milliseconds.wrappedValue, format: .number.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .frame(width: 44, alignment: .trailing)
            }
        } label: {
            resetTitle(title) { duration.wrappedValue = standard }
        }
    }
}

/// How loud the quartet plays against the voices.
struct MusicSettingsView: View {
    @Environment(Performance.self) var performance

    var body: some View {
        @Bindable var performance = performance
        Section("Music") {
            LabeledContent {
                HStack {
                    Slider(value: $performance.musicVolume, in: 0...1)
                    Text(performance.musicVolume, format: .number.precision(.fractionLength(2)))
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)
                }
            } label: {
                Button("Music volume") {
                    performance.musicVolume = 1
                }
                .buttonStyle(.plain)
                .help("Click to reset to full volume")
            }
        }
    }
}

extension Bundle {
    /// The version and build number, such as "1.0 (1)", read from the Info.plist.
    var versionAndBuild: String {
        let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(version) (\(build))"
    }
}

struct VersionView: View {
    var body: some View {
        LabeledContent("Version", value: Bundle.main.versionAndBuild)
    }
}

/// The settings, as a tab on iOS and visionOS.
struct SettingsTab: View {
    var body: some View {
        Form {
            Section {
                SpeakersView()
            } header: {
                Text("Voices")
                    .font(.largeTitle)
            }
            MusicSettingsView()
            RecitationSettingsView()
            Section {
                VersionView()
            }
        }
        .formStyle(.grouped)
    }
}

#if os(macOS)
/// The settings, in the Settings window on macOS.
struct SettingsWindow: View {
    var body: some View {
        Form {
            SpeakersView()
            MusicSettingsView()
            RecitationSettingsView()
            Section {
                VersionView()
            }
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 560)
    }
}
#endif

#Preview("Settings", traits: .modifier(PreviewPerformance())) {
    SettingsTab()
}
