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
- Local lyric analysis that suggests mood, imagery, template, search query, and lyric flow; you can change all of those
- Web background search through official Pexels and Pixabay APIs, and Google only through the official Custom Search JSON API after you add your own keys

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

## AI declaration

This project uses AI and network services as follows.

**Runs on the device**

- Local Whisper-class transcription (`faster-whisper`, whisper.cpp, or OpenAI Whisper) when you install an engine and model. Audio is converted locally and is not uploaded by this app.
- Lyric timing from the engine's line and word timestamps, plus the editor's manual sync.
- Lyric visual suggestions from a local keyword analysis of the lyric text you already have. That analysis proposes mood, imagery, a search query, a template, and a lyric flow. It is not a cloud model, and it can be wrong.

**Leaves the device**

- Only if you search for a background: the query and your configured API key go to the official Pexels, Pixabay, or Google Custom Search API you selected. Downloading a result fetches that file from the provider.
- Nothing is sent to those services until you add a key and press Search. Keys are empty by default and are not stored in this repository.

**Review required**

Transcription, timing, mood suggestions, and search results can be wrong, incomplete, or unsuitable. Review lyrics, sync, visuals, and the license of any downloaded image or video before you publish.

The application source stays MIT and reproducible. Provider keys are user configuration, documented in [docs/PROVIDERS.md](docs/PROVIDERS.md).

## Documentation

- [docs/PLAN.md](docs/PLAN.md) — milestone scope and remaining work
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [docs/BUILD.md](docs/BUILD.md) — Android, Apple, Windows, Linux
- [docs/AI_LYRICS.md](docs/AI_LYRICS.md)
- [docs/PROVIDERS.md](docs/PROVIDERS.md)
- [docs/ASSETS.md](docs/ASSETS.md)
- [docs/FFMPEG.md](docs/FFMPEG.md)
- [CONTRIBUTING.md](CONTRIBUTING.md)
- [CHANGELOG.md](CHANGELOG.md)

## License

Application source: MIT, copyright 2027 Eduardo Marín. See [LICENSE](LICENSE).

Bundled fonts are SIL Open Font License 1.1. FFmpeg is a separate program; see [docs/FFMPEG.md](docs/FFMPEG.md).
