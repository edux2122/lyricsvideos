# Project log

## 2026-12-30

- Started from an empty repository with README and MIT license (copyright 2027 Eduardo Marín)
- Chose Flutter for one UI codebase and FFmpeg for probe/export
- Implemented milestone 1: import, lyric edit/sync, templates, timeline, export path
- Verified on Linux: unit tests, widget test, ffprobe import, FFmpeg lyric-video export
- Verified the Linux desktop UI: import MP3, edit/sync lyrics, timeline, template preview, playback, and MP4 export
- Android SDK, Xcode, and a Windows toolchain were not available in this workspace

## 2026-12-30 follow-up

- Installed faster-whisper 1.2.1 and the `base` model; transcribed a short original spoken clip with line and word timestamps
- Wired word-level karaoke into the preview and ASS export
- Added GitHub Actions for `flutter analyze` and `flutter test`
- Installed Android SDK 36 and built `build/app/outputs/flutter-apk/app-debug.apk`
- iOS, macOS, and Windows binaries were still not built here

## 2026-12-30 visuals and providers

- Added local lyric analysis for mood, imagery, template, search query, and lyric flow, with controls to change them
- Added official Pexels, Pixabay, and Google Custom Search clients
- Provider keys are empty by default and entered in the app; no keys are committed
- Live provider search was not run because no free user key was configured
- Empty-key errors and provider JSON parsing are covered by tests

