# Contributing

Thanks for helping with Lyrics Videos.

## Setup

1. Install Flutter 3.50+ and FFmpeg
2. `flutter pub get`
3. `flutter analyze` and `flutter test`
   Pull requests also run those checks in GitHub Actions.
4. `flutter run -d linux` (or your desktop target)

## Guidelines

- Keep the MIT license on application source
- Do not add copyrighted songs, lyrics, fonts, or stock footage
- Do not add paid API lock-in for core transcription; local engines stay first-class
- Do not fake transcription results
- Record user-facing changes in `CHANGELOG.md`
- Prefer original templates and OFL/public-domain assets; update `docs/ASSETS.md`

## Pull requests

Describe what changed, how you verified it, and which platforms you could not run.
