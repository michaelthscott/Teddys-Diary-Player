# Teddy's Diary Player

A multiplatform app, for iOS, iPadOS and macOS, that performs Teddy's diary of 1985.

Each day of the diary is read aloud: Moira (Irish English) announces the date and reads Teddy's
entry. A string quartet plays throughout, on a General MIDI SoundFont, its melodies composed live from the patterns of
*The Star of the County Down*.

The voices sound best in their enhanced downloads, which the app asks for while they aren't installed.

## Structure

| Path | Contents |
| --- | --- |
| `TeddysDiary/TeddysDiary/Diary` | The diary, its parts, and the cursor that steps through them |
| `TeddysDiary/TeddysDiary/Music` | The note selection and the quartet |
| `TeddysDiary/TeddysDiary/Performance` | The cues and the performance |
| `TeddysDiary/TeddysDiary/Views` | The performance and settings |
| `TeddysDiary/TeddysDiary/Assets.xcassets` | The diary (`Teddys-Diary.dataset`), the score (`Score.dataset/Score.md`) and the note patterns (`NotePatterns.dataset`), made from *The Star of the County Down* by PerformanceKit's `performance-patterns` tool |
| `scripts` | `release` and `testflight` |

The engine is [PerformanceKit](https://github.com/michaelthscott/PerformanceKit).

In a debug build, the launch argument `-StartDate 1985-01-15` starts the performance from that day.

## Licences and credits

| Material | Licence |
| --- | --- |
| The app's code, tests and scripts, its score (`Score.md`) and its note patterns from *The Star of the County Down*, a traditional tune | [MIT](LICENSE) |
| Teddy's diary entries (the `teddy` values in `Teddys-Diary.json`) | All rights reserved; not licensed by this repository |
| The PerformanceKit engine | Its own licence, in [PerformanceKit](https://github.com/michaelthscott/PerformanceKit) |
