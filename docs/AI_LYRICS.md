# Local lyric identification

The app is built for on-device or local transcription. It does not call a paid API, and it does not invent lyrics when a model is missing.

## Engines

At startup the app looks for:

1. `whisper-cli`, `whisper-cpp`, or `whisper.cpp` (whisper.cpp)
2. `whisper` (OpenAI Whisper)
3. `faster-whisper` on `PATH`, or `tool/faster-whisper` in this repository

whisper.cpp also needs a ggml model. Set:

```bash
export LYRICSVIDEOS_WHISPER_MODEL="$HOME/.lyricsvideos/models/ggml-base.bin"
```

faster-whisper uses a CTranslate2 model name or path. Default: `base`.

```bash
python3 -m venv .venv
.venv/bin/pip install faster-whisper numpy
export PATH="$PWD/tool:$PATH"
export LYRICSVIDEOS_PYTHON="$PWD/.venv/bin/python"
```

`tool/faster_whisper_cli.py` writes JSON with segment and word timestamps.

## Pipeline

1. FFmpeg converts the imported media to 16 kHz mono WAV
2. The local engine writes JSON
3. Segments become lyric cues with start and end times
4. Word timestamps, when present, drive karaoke preview and ASS `\k` highlighting
5. The user edits typos and can re-mark lines on the timeline

If the engine returns only line times, manual sync stays available.

## If nothing is installed

The home screen reports that no engine was found. **Identify lyrics** fails with that message. Paste lyrics and sync them by hand instead.

## Models

Download models from the upstream projects (whisper.cpp / faster-whisper / OpenAI Whisper). Do not commit model weights to this repository.

Synthetic speech and sung vocals can be misheard. The editor is there to correct the transcript.

## Visual direction

After lyrics exist, **Suggest visuals from lyrics** runs a local keyword analysis. It proposes mood, imagery, a stock search query, a template, and a lyric flow. You can change each of those. The suggestion can be wrong.

The look chat can replace that suggestion when a free model is configured. If none is configured, the chat reports that and does not invent a reply.

Background search uses official provider APIs only. See [PROVIDERS.md](PROVIDERS.md).
