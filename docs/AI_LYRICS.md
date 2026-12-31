# Local lyric identification

The app is built for on-device or local transcription. It does not call a paid API, and it does not invent lyrics when a model is missing.

## Engines

At startup the app looks for:

1. `whisper-cli`, `whisper-cpp`, or `whisper.cpp` (whisper.cpp)
2. `whisper` (OpenAI Whisper)
3. `faster-whisper`

whisper.cpp also needs a ggml model. Set:

```bash
export LYRICSVIDEOS_WHISPER_MODEL="$HOME/.lyricsvideos/models/ggml-base.bin"
```

or place the file at `~/.lyricsvideos/models/ggml-base.bin`.

## Pipeline

1. FFmpeg converts the imported media to 16 kHz mono WAV
2. The local engine writes JSON
3. Segments become lyric cues with start and end times
4. The user edits typos and can re-mark lines on the timeline

Word-level karaoke highlighting is planned once word timestamps are wired through the preview and ASS writer. OpenAI Whisper is already asked for `--word_timestamps True`; milestone 1 stores line/segment times.

## If nothing is installed

The home screen reports that no engine was found. **Identify lyrics** fails with that message. Paste lyrics and sync them by hand instead.

## Models

Download models from the upstream projects (whisper.cpp / OpenAI Whisper). Do not commit model weights to this repository.
