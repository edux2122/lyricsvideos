# Architecture

One Flutter codebase targets Android, iOS, macOS, Windows, and Linux.

```
UI (home, editor, preview, timeline)
        │
EditorController
        │
 ┌──────┼──────────────┬────────────────┐
 probe  lyrics/sync    templates/ASS    local ASR
                              │
                     stock search (optional keys)
        │
     FFmpeg / ffprobe (desktop process)
```

## Layers

- `lib/models` — project, media info, lyric cues, export presets
- `lib/services` — FFmpeg probe/export, ASS writer, project JSON, local transcription, visual direction, official stock search
- `lib/templates` — original template specs
- `lib/ui` — import, lyric editor, preview painter, timeline
- `tool/pipeline_cli.dart` — headless probe, transcribe, and export

## Media

The user picks a local file. `ffprobe` reads duration and streams. MP3 cover art is ignored as video. Playback uses `audioplayers`. Preview is a Flutter painter; export burns styled ASS onto the source video or a generated background.

## Lyrics

Users paste text or run a local Whisper-class engine. Cues store text, start, end, placement, and optional word timestamps. The timeline can drag or nudge a cue. Nothing in the transcription path fabricates lines if a model is missing. When words are present, preview and ASS export highlight them in time.

## Export

`lib/services/export_service.dart` writes a temporary ASS file and runs FFmpeg. Desktop builds invoke `ffmpeg` as a separate process. Mobile embedding of FFmpeg is remaining work; the project format and export arguments are shared.

## Project files

`.lvproj.json` stores media path, lyrics, timings, template, and export settings.
