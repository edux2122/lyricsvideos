# Plan

Open-source lyrics video maker for Android, iOS, macOS, and Windows. One Flutter codebase, local media pipeline, FFmpeg export.

## Milestone 1 (done)

Import MP3/MP4, edit and time lyrics, preview original templates, place cues on a timeline, and export video. Docs, MIT license, and project log are in the repo.

## Follow-up now in this branch

- Real local faster-whisper path with a small `base` model
- Word timestamps from the engine, karaoke preview, and ASS `\k` highlighting
- GitHub Actions for `flutter analyze` and `flutter test` on pull requests
- Android debug APK built in this Linux environment

## Visuals and web search now in this branch

- Local lyric analysis suggests mood, imagery, template, search query, and lyric flow
- The user can change mood, lyric flow, template, and the chosen background
- Official Pexels and Pixabay clients, plus Google Custom Search only when the user configures a key and search engine ID
- Provider keys live in app settings and stay empty by default
- Keyless NASA and Wikimedia Commons search, with browse-and-select backgrounds
- Look chat wired to a configurable free OpenAI-compatible provider

## Remaining

- iOS, macOS, and Windows binaries (need those toolchains)
- On-device Android/iOS FFmpeg and Whisper embedding
- Store signing and packaging
- Larger Whisper models for sung vocals; tiny/base models mis-hear some synthetic or sung audio
- Waveform display and more templates
- Live Pexels, Pixabay, or Google search once a user supplies free keys
- A user-installed local chat model; the app does not bundle model weights
