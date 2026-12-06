# Teddy's Diary Player + PerformanceKit

## Context
`Teddys-Diary/Assets.xcassets/Teddys-Diary.dataset/Teddys-Diary.json` holds the diary as `diary.weeks[].days[]`, with each day stored as `{number, weekday, date, teddy?}`. There are 54 weeks and 378 days, from 24 Dec 1984 to 5 Jan 1986. The goal is a multiplatform app (iOS, iPadOS, macOS and visionOS 27.2, as the template already targets) that performs the diary from start to end, like Connaught Square. A string quartet plays music composed live from *Star of the County Down* on a GM soundfont (*Edelweiss* was dropped on 2026-12-06, as it is still in copyright). Moira (en-IE, female) announces the dates and reads the diary entries.

`The-Ballad-of-Connaught-Square-Player` already solves most of the engine problems. Its generic parts move into a new **PerformanceKit** repo, used as a remote SwiftPM dependency. Teddy's Diary is the first app to use it. Connaught Square moves onto it in a later phase, which is not part of this work.

## Phase 0 — Rename the Xcode project to `TeddysDiary`
This follows Connaught Square's layout (`ConnaughtSquare/ConnaughtSquare.xcodeproj`). Xcode must be closed first, because it caches the project. All moves are done with `git mv` so the history is kept.

| Now | After |
| --- | --- |
| `Teddys-Diary/` (repo subfolder) | `TeddysDiary/` |
| `Teddys-Diary/Teddys-Diary.xcodeproj` | `TeddysDiary/TeddysDiary.xcodeproj` |
| `Teddys-Diary/Teddys-Diary/` (sources) | `TeddysDiary/TeddysDiary/` |

In `project.xcproj`:
- Line 14: the folder path and target membership become `TeddysDiary`.
- Lines 19, 25 and 27: the target name and product become `TeddysDiary` and `TeddysDiary.app`.
- The module name becomes `TeddysDiary`.
- The display name stays "Teddy's Diary".

Other changes:
- The data asset `Teddys-Diary.dataset` keeps its name, because it names the data rather than the project.
- The user-specific `xcuserdata/.../xcschememanagement.plist` is deleted, and Xcode regenerates it.
- The scheme becomes `TeddysDiary`, and the test target becomes `TeddysDiaryTests`.

Then reopen the project in Xcode and run `BuildProject` to confirm the rename before anything else is done.

## Phase 1 — PerformanceKit (new repo `~/Developer/GitHub/PerformanceKit`)
`Package.swift`: tools version 6.2, with platforms iOS, macOS and visionOS 27. Targets use Swift 6 with `defaultIsolation(nil)`, i.e. nonisolated, matching Connaught Square. Each product below has its own test target using Swift Testing, and the existing Connaught Square tests are ported alongside the code.

| Product | Contents (from `ConnaughtSquare/ConnaughtSquare/...`) |
| --- | --- |
| `PerformanceUtilities` | `Utilities/PauseGate`, `Cycle`, `WeightedSet` (drop its SwiftUI import), `Weighted`, `AnyRandomNumberGenerator`, `SafeRawRepresentable`, `AssetManager` (takes a `Bundle` parameter), `StringExtensions` |
| `PerformanceTestSupport` | `ManualClock` and `SeededRandomNumberGenerator`, moved out of the Connaught Square tests |
| `PerformanceMusic` | `Note*`, `Vector`, `ArraySliceSequence`, `Tune` without the static tunes, `Composer`, `NoteSelection`, `Assignment`, `Instrument`/`InstrumentName`, `Arranger`, `SoundBank`, and `Event`/`Stretch`/`Moment`/`Track`/`Interlude`, moved out of Performance. Also the stretch-playing engine from `Performance.play(_:on:alongside:)`, as `EventPlayer`. The `GeneralUser GS MuseScore v1.442.sf2` file becomes a package resource, so `SoundBank` defaults to `Bundle.module`. |
| `PerformanceSpeech` | `SpeechSynthesizer`/`SpeechSynthesizing` (warm-up text becomes a parameter), `SSMLRenderer`, `Declamation`/`DeclamationStyle`, `VoiceSelection`, `Speaker`, `Speakers`, `VoiceTurns`, `VoiceDownloadNotice`. It also takes `Lexicon` and the phonology types it needs (`Word`, `Pronunciation`, `Phoneme`, `Syllable*`, `StressedSyllable`, `CorrectPronunciation`) and `Lexicon.json` as a resource. |

**Generalisations needed for the quartet:**
1. **Instrument identity is separate from GM program.** `Instrument { name: String, program: InstrumentName, range: ClosedRange<NoteValue> }` lets Violin I and Violin II both use program 40. `SoundBank` keys its samplers by instrument rather than by program. Ranges in the app's naming (C3 = 60): violin G2 and up, viola C2 and up, cello C1 and up.
2. **Widen `NoteValue` to MIDI 0–127.** The new cases are generated with the same naming; `.d2 = 50` and the other existing cases are unchanged. In `Composer`, each instrument transposes the tunes by octaves into its own range and clamps to that range rather than to the tunes' extremes.
3. **Add a tempo.** `NoteDuration` keeps beat-relative values. A `tempo` (bpm) on `NoteSelection` or the score scales them to real time, and the default of 60 keeps Connaught Square's behaviour.
4. **Generic score.** `Score` becomes a tree of named sections parsed from Markdown headings by `ScoreMarkdown`, e.g. `score["Day", "Entry"]`. The Interlude, Intermission and Track line syntax stays the same. Each app maps its own structure onto the section names.
5. **`Declamation` works on generic parts.** It takes a string, its pronunciations, and a `PartPosition` (start, end, caesura, final). There is no dependency on `Part` or `Line`. `baseline(for:)` takes `[Event]`, which now lives in Music.
6. **`Speakers` is configured by roles.** Each `RoleConfiguration` sets a role name, language, preferred voice names, pace, standard volume and pan. The hard-coded `en-GB`, Daniel/Arthur, `paces` and `standardVolumes` are replaced by this configuration. `VoiceSelection` already handles one language per role.

During development the app uses the package as a local package from a sibling folder. Once the package builds and its tests pass, I'll ask about visibility before creating the GitHub repo `michaelthscott/PerformanceKit`. I'll then push and tag `0.1.0`, and the app switches to the remote dependency (`from: "0.1.0"`).

## Phase 2 — Teddy's Diary app (`TeddysDiary/TeddysDiary/`)
Project settings:
- Swift 6.
- Bundle ID `org.michaelthscott.TeddysDiary`.
- Display name "Teddy's Diary", music category, `ITSAppUsesNonExemptEncryption = NO`.
- Sandbox and hardened runtime as in Connaught Square.
- Keep the template's MainActor default isolation for app code.

`MyApp.swift` is renamed `TeddysDiaryApp.swift`. The template's `#Playground` and `import Playgrounds` are removed from `ContentView.swift`.

**Files:**
- `Diary/Diary.swift`: Codable `Diary`, `Week` and `Day` (`date` parsed as `Date`, `teddy: String?`), loaded with `decodeAsset("Teddys-Diary")`, plus an `@Observable` wrapper for UI progress.
- `Diary/DiaryPart.swift`: splits each entry into sentence parts with `NLTokenizer(.sentence)`. Each part gets a role (`.teddy`) and a `PartPosition`.
- `Diary/DiaryCursor.swift`: steps through weeks, days and the entry's parts, reporting `isStartOfWeek/Day/Entry` (modelled on `BalladCursor.swift`).
- `Music/Tunes.swift`: `Tune.starOfTheCountyDown` (E aeolian, 3/4). **I'll draft it for you to check against a score before it's used.**
- `Score.dataset/Score.md`: these sections, each with Violin I, Violin II, Viola and Cello cues:
  - Diary → Title, Introduction
  - Week → Title, Intermission
  - Day → Date, Entry first part, Entry later parts, Intermission
- `Performance/EventsSequence.swift` and `Performance/Performance.swift`: port the Connaught Square versions onto `DiaryCursor` and the generic score, reusing `EventPlayer`, `PauseGate` and `SpeechSynthesizer` from PerformanceKit.
  - Moira announces each day's weekday and date ("Monday, the twenty-fourth of December") before the entry.
- Roles:

  | Role | Voice | Pan |
  | --- | --- | --- |
  | Teddy | Moira (en-IE), enhanced or premium preferred | 0 |
- `Views/`:
  - `PerformanceTab`: diary title, the current week and day, and the text scrolling with the spoken part highlighted. Play, pause and stop.
  - Settings: the macOS `Settings` window, or a `SettingsTab` on iOS and visionOS. They reuse `SpeakersView`, `RecitationSettingsView`, `MusicSettingsView`, `VoiceDownloadNotice` and `VersionView`.
  - The settings shared with Connaught Square (SpeakersView and the like) move into a `PerformanceKitUI` product if they turn out to be generic enough. Otherwise they're copied.
- Persistence: as in Connaught Square, `UserDefaults` keys `DeclamationStyle`, `RoleVolumes` and `MusicVolume`, saved by a `SavesSettings` modifier.
- Repo:
  - `CHANGELOG.md` (Keep a Changelog).
  - The README is updated.
  - `scripts/release` and `scripts/testflight` are adapted from Connaught Square, with new project path and scheme.
  - The sibling `Teddys-Diary` repo, which held the original copy of `Teddys-Diary.json`, was deleted on 2026-12-06. A private copy is kept outside any repo.

**Tests** (`TeddysDiaryTests`, Swift Testing; the target will be added):
- Diary decoding counts: 54 weeks, 378 days.
- Sentence splitting.
- Cursor order through a day.
- `EventsSequence` gives the right roles and score sections.
- A seeded composer stays within each instrument's range.
- A whole-week `Performance` run on `ManualClock` with `RecordingSpeech`.

## Phase 3 (follow-up, not now)
Move Connaught Square onto PerformanceKit and delete its duplicated code.

## Verification
- `swift test` in PerformanceKit; the ported Connaught Square tests must pass.
- `BuildProject` for the macOS and iOS simulator destinations, and `RunAllTests` for the app.
- `RunProject` on macOS: playback starts with the intro quartet, then Moira reads 24 Dec 1984. Jumping forward with a debug build setting reaches 15 Jan 1985, where Moira reads "Twinbrook with Joan." Pause, resume and stop all work.
- Check the voice-download notice appears when Moira (Enhanced) isn't installed.
