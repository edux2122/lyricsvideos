import 'dart:convert';
import 'dart:io';

import '../models/media_info.dart';
import 'ffmpeg_locator.dart';

const supportedMediaExtensions = <String>[
  'mp3',
  'wav',
  'flac',
  'aac',
  'm4a',
  'ogg',
  'opus',
  'wma',
  'mp4',
  'm4v',
  'mov',
  'mkv',
  'webm',
  'avi',
  'mpeg',
  'mpg',
];

class MediaProbeException implements Exception {
  MediaProbeException(this.message);
  final String message;
  @override
  String toString() => message;
}

Future<MediaInfo> probeMedia(String path, {String? ffprobePath}) async {
  final probe = ffprobePath ?? (await locateToolchain()).ffprobePath;
  if (probe == null) {
    throw MediaProbeException(
      'ffprobe was not found. Install FFmpeg and ensure ffprobe is on PATH.',
    );
  }
  final result = await Process.run(probe, [
    '-v',
    'quiet',
    '-print_format',
    'json',
    '-show_format',
    '-show_streams',
    path,
  ]);
  if (result.exitCode != 0) {
    throw MediaProbeException(
      'Could not read media file: ${result.stderr}'.trim(),
    );
  }
  final decoded = jsonDecode(result.stdout as String) as Map<String, dynamic>;
  final streams = (decoded['streams'] as List? ?? const [])
      .cast<Map<String, dynamic>>();
  final format = decoded['format'] as Map<String, dynamic>? ?? const {};
  Map<String, dynamic>? audio;
  Map<String, dynamic>? video;
  for (final stream in streams) {
    final type = stream['codec_type'];
    if (type == 'audio' && audio == null) {
      audio = stream;
    }
    if (type == 'video' && video == null) {
      // Album art in MP3 is a video stream with attached_pic.
      final disposition = stream['disposition'] as Map<String, dynamic>?;
      final attached = disposition?['attached_pic'] == 1;
      if (!attached) {
        video = stream;
      }
    }
  }
  final durationSeconds = double.tryParse('${format['duration'] ?? ''}') ??
      double.tryParse('${audio?['duration'] ?? video?['duration'] ?? ''}') ??
      0;
  return MediaInfo(
    path: path,
    durationMs: (durationSeconds * 1000).round(),
    hasVideo: video != null,
    hasAudio: audio != null,
    width: video == null ? null : video['width'] as int?,
    height: video == null ? null : video['height'] as int?,
    formatName: format['format_name'] as String?,
    audioCodec: audio?['codec_name'] as String?,
    videoCodec: video?['codec_name'] as String?,
  );
}
