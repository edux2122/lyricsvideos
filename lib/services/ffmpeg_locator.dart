import 'dart:io';

class ToolchainStatus {
  const ToolchainStatus({
    required this.ffmpegPath,
    required this.ffprobePath,
    required this.ffmpegVersion,
  });

  final String? ffmpegPath;
  final String? ffprobePath;
  final String? ffmpegVersion;

  bool get ready => ffmpegPath != null && ffprobePath != null;
}

Future<ToolchainStatus> locateToolchain() async {
  final ffmpeg = await _firstExisting([
    Platform.environment['FFMPEG_PATH'],
    Platform.environment['LYRICSVIDEOS_FFMPEG'],
    await _which('ffmpeg'),
    '/usr/bin/ffmpeg',
    '/usr/local/bin/ffmpeg',
    '/opt/homebrew/bin/ffmpeg',
  ]);
  final ffprobe = await _firstExisting([
    Platform.environment['FFPROBE_PATH'],
    Platform.environment['LYRICSVIDEOS_FFPROBE'],
    await _which('ffprobe'),
    '/usr/bin/ffprobe',
    '/usr/local/bin/ffprobe',
    '/opt/homebrew/bin/ffprobe',
  ]);
  String? version;
  if (ffmpeg != null) {
    final result = await Process.run(ffmpeg, ['-version']);
    if (result.exitCode == 0) {
      version = (result.stdout as String).split('\n').first.trim();
    }
  }
  return ToolchainStatus(
    ffmpegPath: ffmpeg,
    ffprobePath: ffprobe,
    ffmpegVersion: version,
  );
}

Future<String?> _which(String name) async {
  final command = Platform.isWindows ? 'where' : 'which';
  try {
    final result = await Process.run(command, [name]);
    if (result.exitCode == 0) {
      final line = (result.stdout as String).split(RegExp(r'\r?\n')).first.trim();
      if (line.isNotEmpty) {
        return line;
      }
    }
  } on ProcessException {
    return null;
  }
  return null;
}

Future<String?> _firstExisting(List<String?> candidates) async {
  for (final candidate in candidates) {
    if (candidate == null || candidate.isEmpty) {
      continue;
    }
    if (await File(candidate).exists()) {
      return candidate;
    }
  }
  return null;
}
