# Lyrics Videos

Open-source lyric video maker for Android, iOS, macOS, and Windows.

Import a song you already have, identify or paste the lyrics, fix typos, sync lines on a timeline, preview an original template, and export a video. There are no paid tiers and no artificial feature limits.

## What this milestone does

- Import MP3, MP4, and other common audio/video formats
- Edit lyric text and per-line start/end times
- Tap-to-mark sync while the track plays
- Place lines on a timeline and choose top, center, or bottom placement
- Preview original templates (Concert Gold, Broadcast Clean, Neon Night, Cinema Credits, Studio Minimal)
- Export MP4 (H.264/H.265), MOV, WebM, and MKV through FFmpeg
- Local Whisper-class transcription when a model and engine are installed; the app never invents lyrics
- Word-level karaoke highlighting when the engine returns word timestamps

## Requirements

- Flutter 3.50 or later
- FFmpeg and ffprobe on `PATH` (desktop). See [docs/FFMPEG.md](docs/FFMPEG.md)
- Optional: whisper.cpp, openai-whisper, or faster-whisper for local lyric identification. See [docs/AI_LYRICS.md](docs/AI_LYRICS.md)

## Run

```bash
flutter pub get
flutter run -d linux    # or windows, macos, android, ios
```

Headless pipeline (same probe/export code as the app):

```bash
dart run tool/pipeline_cli.dart status
dart run tool/pipeline_cli.dart probe song.mp3
dart run tool/pipeline_cli.dart transcribe song.mp3
dart run tool/pipeline_cli.dart export --media song.mp3 --lyrics lyrics.txt --out out.mp4
```

## Documentation

- [docs/PLAN.md](docs/PLAN.md) — milestone scope and remaining work
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [docs/BUILD.md](docs/BUILD.md) — Android, Apple, Windows, Linux
- [docs/AI_LYRICS.md](docs/AI_LYRICS.md)
- [docs/ASSETS.md](docs/ASSETS.md)
- [docs/FFMPEG.md](docs/FFMPEG.md)
- [CONTRIBUTING.md](CONTRIBUTING.md)
- [CHANGELOG.md](CHANGELOG.md)

## License

Application source: MIT, copyright 2027 Eduardo Marín. See [LICENSE](LICENSE).

Bundled fonts are SIL Open Font License 1.1. FFmpeg is a separate program; see [docs/FFMPEG.md](docs/FFMPEG.md).
