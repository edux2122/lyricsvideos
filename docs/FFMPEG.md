# FFmpeg

Export and media probing use FFmpeg and ffprobe.

## How the app uses FFmpeg

Desktop builds run `ffmpeg` and `ffprobe` as separate processes. The app looks at `FFMPEG_PATH` / `FFPROBE_PATH`, then `PATH`, then common install locations.

The Flutter application source is MIT. FFmpeg is not linked into the Dart binary in milestone 1.

## License

FFmpeg is mostly LGPL 2.1+, with optional GPL components depending on the build.

- Prefer an LGPL FFmpeg build if you redistribute binaries with the app
- A GPL build (for example with libx264) is common for local installs; if you ship that build, the combined distribution must follow GPL terms
- Document the exact FFmpeg configure line you ship

This repository does not vendor FFmpeg. Users install it themselves on desktop.

## Mobile

Android and iOS still need an embedded FFmpeg (or platform encoder) before export works on those devices. That embedding must keep the FFmpeg license intact (LGPL notice, relinkability if required).

## Useful commands

```bash
ffmpeg -version
ffprobe -version
```
