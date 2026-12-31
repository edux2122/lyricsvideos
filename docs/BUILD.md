# Build

Install [Flutter](https://docs.flutter.dev/get-started/install) 3.50+ and FFmpeg. Then:

```bash
flutter pub get
flutter doctor
```

## Linux (verified in this environment)

```bash
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev \
  libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-good
flutter run -d linux
flutter build linux
```

The system file picker needs a D-Bus session and xdg-desktop-portal. If the picker is unavailable, use **Import from path**.

## Windows

On a Windows machine with Visual Studio 2022 (Desktop development with C++):

```bat
flutter build windows
```

Put `ffmpeg.exe` and `ffprobe.exe` on `PATH`, or set `FFMPEG_PATH` and `FFPROBE_PATH`.

This Linux workspace cannot produce a Windows binary. The `windows/` runner is generated and ready to build on Windows.

## macOS

On a Mac with Xcode:

```bash
flutter build macos
```

The macOS runner currently turns off App Sandbox so the app can launch a user-installed FFmpeg. Re-enable sandboxing after FFmpeg is bundled as a helper. Install FFmpeg with Homebrew (`brew install ffmpeg`) or set `FFMPEG_PATH`.

## iOS

On a Mac with Xcode and a signing team:

```bash
flutter build ios
```

Import uses the system file picker. On-device FFmpeg and Whisper are not bundled yet. Remaining work: embed an LGPL FFmpeg build and a Whisper-class runtime, then test on a device.

## Android

Install the Android SDK, then:

```bash
flutter build apk
```

A debug APK was built in this Linux workspace after installing Android SDK 36:

```bash
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk` (`com.lyricsvideos.lyricsvideos`, version 0.1.0). It was not installed on a device or emulator here. Remaining work: embed FFmpeg (for example an LGPL mobile build), add a local transcription runtime, and test on a device.

## Signing and stores

No store signing, notarization, or Play/App Store packaging is included in milestone 1.
