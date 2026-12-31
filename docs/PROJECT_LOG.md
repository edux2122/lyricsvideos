# Project log

## 2026-12-30

- Started from an empty repository with README and MIT license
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

## 2026-12-30 keyless search and look chat

- Added keyless NASA Image and Video Library search and Wikimedia Commons search
- Search results can be browsed and selected into the lyric video
- Added a look chat that calls a configured free model and does not invent replies
- Live NASA search, selection, preview, and export were verified without a key
- Wikimedia Commons search and download succeeded earlier without a key; a later search returned the busy error and the app showed it
- NASA image selection prefers a JPEG so the preview can show the background
- A public Qwen2.5 1.5B model ran locally with no API key and returned a look plan the app applied
- With no model configured, the look chat showed an error and did not invent a reply
- Pexels, Pixabay, and Google still need a user-supplied free key

## 2026-12-30 search retry and privacy

- Wikimedia Commons search retries when the official API reports that search is busy
- Local `.env` files and provider settings files are ignored by git
- NASA and Wikimedia Commons live search and download were run again without a key
- Pexels, Pixabay, and Google still need a user-supplied free key

