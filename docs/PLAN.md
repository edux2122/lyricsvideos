# Milestone 1 plan

Open-source lyrics video maker for Android, iOS, macOS, and Windows. One Flutter codebase, local media pipeline, FFmpeg export.

## Goal of this milestone

Ship a first version that runs: import MP3/MP4 (and other common formats), edit and time lyrics, preview an original template, place lines on a timeline, and export a video. Record architecture, platform builds, licenses, and remaining work in the repo.

## In scope

- Flutter project with Android, iOS, macOS, Windows, and Linux targets
- Import audio/video the user already has (no bundled copyrighted songs or lyrics)
- Lyric text editor: paste, fix typos, split into lines
- Sync: set start/end times, tap-to-mark while playing, drag lines on a timeline
- Local transcription pipeline aimed at Whisper-class models; no fake lyrics if a model is not installed
- At least one professional, original lyric-video template (procedural backgrounds, OFL fonts)
- Timeline placement of lyric cues
- Export path to MP4 and other FFmpeg-supported formats
- Docs: README, architecture, per-platform build, contribution notes, changelog, asset sources, FFmpeg license

## Out of scope for milestone 1

- Bundling a Whisper model in the app binary
- App Store / Play Store / Microsoft Store packaging and signing
- Cloud accounts, paid APIs, or feature paywalls
- Scraped stock footage, commercial fonts, or third-party lyric videos

## Remaining after this milestone

- Device packaging, store signing, and on-device QA for Android, iOS, macOS, and Windows
- Bundled or guided install of a local Whisper model on each platform
- Word-level karaoke highlight once alignment timestamps are available
- More templates, waveform display, and mobile FFmpeg embedding
