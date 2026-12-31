#!/usr/bin/env python3
"""Local faster-whisper CLI for Lyrics Videos.

Writes OpenAI-Whisper-style JSON with segment and word timestamps.
Does not invent lyrics: empty audio yields an error exit.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np


def main() -> int:
    parser = argparse.ArgumentParser(description="Transcribe audio with faster-whisper")
    parser.add_argument("audio")
    parser.add_argument("--output", required=True)
    parser.add_argument(
        "--model",
        default=os.environ.get("LYRICSVIDEOS_WHISPER_MODEL", "base"),
    )
    parser.add_argument("--device", default=os.environ.get("LYRICSVIDEOS_WHISPER_DEVICE", "cpu"))
    parser.add_argument(
        "--compute-type",
        default=os.environ.get("LYRICSVIDEOS_WHISPER_COMPUTE", "int8"),
    )
    args = parser.parse_args()

    try:
        from faster_whisper import WhisperModel
    except ImportError:
        print(
            "faster-whisper is not installed. Run: pip install faster-whisper",
            file=sys.stderr,
        )
        return 2

    model = WhisperModel(args.model, device=args.device, compute_type=args.compute_type)
    audio = load_audio(args.audio)
    segments, info = model.transcribe(audio, word_timestamps=True)
    payload = {
        "text": "",
        "language": getattr(info, "language", None),
        "segments": [],
    }
    texts: list[str] = []
    for segment in segments:
        words = []
        for word in segment.words or []:
            token = (word.word or "").strip()
            if not token:
                continue
            words.append(
                {
                    "word": token,
                    "start": float(word.start),
                    "end": float(word.end),
                }
            )
        text = (segment.text or "").strip()
        if not text:
            continue
        texts.append(text)
        payload["segments"].append(
            {
                "start": float(segment.start),
                "end": float(segment.end),
                "text": text,
                "words": words,
            }
        )
    payload["text"] = " ".join(texts).strip()
    if not payload["segments"]:
        print("The transcript contained no lyric segments.", file=sys.stderr)
        return 3

    with open(args.output, "w", encoding="utf-8") as handle:
        json.dump(payload, handle, indent=2)
        handle.write("\n")
    return 0


def load_audio(path: str) -> np.ndarray:
    wav_path = path
    tmp_name = None
    if not path.lower().endswith(".wav"):
        tmp = tempfile.NamedTemporaryFile(suffix=".wav", delete=False)
        tmp.close()
        tmp_name = tmp.name
        wav_path = tmp_name
        subprocess.run(
            ["ffmpeg", "-y", "-i", path, "-ac", "1", "-ar", "16000", wav_path],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    try:
        with wave.open(wav_path, "rb") as handle:
            channels = handle.getnchannels()
            sample_width = handle.getsampwidth()
            rate = handle.getframerate()
            frames = handle.readframes(handle.getnframes())
        if sample_width != 2:
            raise RuntimeError("Expected 16-bit PCM WAV for transcription.")
        audio = np.frombuffer(frames, dtype=np.int16).astype(np.float32) / 32768.0
        if channels > 1:
            audio = audio.reshape(-1, channels).mean(axis=1)
        if rate != 16000:
            duration = audio.shape[0] / float(rate)
            target = int(duration * 16000)
            audio = np.interp(
                np.linspace(0, audio.shape[0], target, endpoint=False),
                np.arange(audio.shape[0]),
                audio,
            ).astype(np.float32)
        return audio
    finally:
        if tmp_name:
            os.unlink(tmp_name)


if __name__ == "__main__":
    raise SystemExit(main())
