import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/export_preset.dart';
import '../models/lyric_cue.dart';
import '../models/media_info.dart';
import '../templates/template_spec.dart';
import 'ass_writer.dart';
import 'ffmpeg_locator.dart';

class ExportRequest {
  const ExportRequest({
    required this.media,
    required this.cues,
    required this.template,
    required this.outputPath,
    required this.preset,
    required this.resolution,
    required this.fontsDir,
    this.backgroundPath,
    this.backgroundKind,
  });

  final MediaInfo media;
  final List<LyricCue> cues;
  final LyricTemplate template;
  final String outputPath;
  final ExportPreset preset;
  final ExportResolution resolution;
  final String fontsDir;
  final String? backgroundPath;
  final String? backgroundKind;
}

class ExportResult {
  const ExportResult({required this.outputPath, required this.log});
  final String outputPath;
  final String log;
}

class ExportException implements Exception {
  ExportException(this.message);
  final String message;
  @override
  String toString() => message;
}

typedef ExportProgress = void Function(String line);

Future<ExportResult> exportLyricVideo(
  ExportRequest request, {
  ExportProgress? onProgress,
}) async {
  final tools = await locateToolchain();
  if (tools.ffmpegPath == null) {
    throw ExportException(
      'FFmpeg was not found. Install FFmpeg and ensure it is on PATH.',
    );
  }
  if (!request.media.hasAudio && !request.media.hasVideo) {
    throw ExportException('The imported file has no audio or video stream.');
  }

  final workDir = await Directory.systemTemp.createTemp('lyricsvideos_export_');
  try {
    final assPath = p.join(workDir.path, 'lyrics.ass');
    await File(assPath).writeAsString(
      writeAss(
        cues: request.cues,
        template: request.template,
        width: request.resolution.width,
        height: request.resolution.height,
      ),
    );

    final args = buildFfmpegArgs(
      request: request,
      assPath: assPath,
    );
    onProgress?.call('ffmpeg ${args.join(' ')}');
    final process = await Process.start(tools.ffmpegPath!, args);
    final log = StringBuffer();
    process.stderr.transform(const SystemEncoding().decoder).listen((chunk) {
      log.write(chunk);
      onProgress?.call(chunk.trim());
    });
    process.stdout.transform(const SystemEncoding().decoder).listen(log.write);
    final code = await process.exitCode;
    if (code != 0) {
      throw ExportException('FFmpeg export failed ($code).\n$log');
    }
    final output = File(request.outputPath);
    if (!await output.exists() || await output.length() == 0) {
      throw ExportException('Export finished without writing ${request.outputPath}.');
    }
    return ExportResult(outputPath: request.outputPath, log: log.toString());
  } finally {
    await workDir.delete(recursive: true);
  }
}

List<String> buildFfmpegArgs({
  required ExportRequest request,
  required String assPath,
}) {
  final width = request.resolution.width;
  final height = request.resolution.height;
  final durationSec = (request.media.durationMs / 1000).clamp(0.1, 24 * 3600);
  final fontsDir = _escapeFilterPath(request.fontsDir);
  final ass = _escapeFilterPath(assPath);
  final subtitle = 'ass=$ass:fontsdir=$fontsDir';
  final letterbox = request.template.letterbox
      ? ',drawbox=x=0:y=0:w=iw:h=ih*0.08:color=black:t=fill,drawbox=x=0:y=ih*0.92:w=iw:h=ih*0.08:color=black:t=fill'
      : '';

  final args = <String>['-y'];
  final background = request.backgroundPath;
  if (background != null && background.isNotEmpty) {
    if (request.backgroundKind == 'video') {
      args.addAll(['-stream_loop', '-1', '-i', background]);
    } else {
      args.addAll(['-loop', '1', '-i', background]);
    }
    args.addAll(['-i', request.media.path]);
    final filter =
        '[0:v]scale=$width:$height:force_original_aspect_ratio=increase,crop=$width:$height,setsar=1,format=yuv420p$letterbox,$subtitle[v]';
    args.addAll(['-filter_complex', filter, '-map', '[v]']);
    if (request.media.hasAudio) {
      args.addAll(['-map', '1:a:0']);
    }
  } else if (request.media.hasVideo) {
    args.addAll(['-i', request.media.path]);
    final filter =
        '[0:v]scale=$width:$height:force_original_aspect_ratio=increase,crop=$width:$height,setsar=1$letterbox,$subtitle[v]';
    args.addAll(['-filter_complex', filter, '-map', '[v]']);
    if (request.media.hasAudio) {
      args.addAll(['-map', '0:a:0']);
    }
  } else {
    final bg = _colorFilter(request.template.backgroundColor);
    args.addAll([
      '-f',
      'lavfi',
      '-i',
      'color=c=$bg:s=${width}x$height:d=$durationSec:r=30',
      '-i',
      request.media.path,
    ]);
    final filter = '[0:v]format=yuv420p$letterbox,$subtitle[v]';
    args.addAll(['-filter_complex', filter, '-map', '[v]', '-map', '1:a:0']);
  }

  args.addAll([
    '-c:v',
    request.preset.videoCodec,
    ...request.preset.extraArgs,
    '-c:a',
    request.preset.audioCodec,
    '-shortest',
    request.outputPath,
  ]);
  return args;
}

String _colorFilter(int argb) {
  final rgb = argb & 0xFFFFFF;
  return '0x${rgb.toRadixString(16).padLeft(6, '0')}';
}

String _escapeFilterPath(String path) {
  return path.replaceAll('\\', '/').replaceAll(':', r'\:').replaceAll("'", r"\'");
}
