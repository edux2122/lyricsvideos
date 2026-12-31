import 'dart:io';

import 'package:lyricsvideos/models/export_preset.dart';
import 'package:lyricsvideos/services/export_service.dart';
import 'package:lyricsvideos/services/ffmpeg_locator.dart';
import 'package:lyricsvideos/services/fonts_locator.dart';
import 'package:lyricsvideos/services/lyric_timing.dart';
import 'package:lyricsvideos/services/media_probe.dart';
import 'package:lyricsvideos/services/transcription_service.dart';
import 'package:lyricsvideos/templates/template_spec.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage:\n'
      '  dart run tool/pipeline_cli.dart probe <media>\n'
      '  dart run tool/pipeline_cli.dart transcribe <media>\n'
      '  dart run tool/pipeline_cli.dart export --media <file> --lyrics <txt> --out <file> [--template concert_gold] [--preset mp4_h264] [--background image-or-video]\n'
      '  dart run tool/pipeline_cli.dart export --media <file> --transcript <json> --out <file>',
    );
    exitCode = 64;
    return;
  }

  switch (args.first) {
    case 'status':
      final tools = await locateToolchain();
      final asr = await checkTranscription();
      stdout.writeln(tools.ffmpegVersion ?? 'ffmpeg missing');
      stdout.writeln(asr.message);
    case 'probe':
      final info = await probeMedia(args[1]);
      stdout.writeln(
        '${info.fileName} durationMs=${info.durationMs} audio=${info.hasAudio} video=${info.hasVideo} format=${info.formatName}',
      );
    case 'transcribe':
      try {
        final cues = await transcribeMedia(args[1]);
        for (final cue in cues) {
          stdout.writeln('${cue.startMs}-${cue.endMs}\t${cue.text}');
          for (final word in cue.words) {
            stdout.writeln('  ${word.startMs}-${word.endMs}\t${word.text}');
          }
        }
      } on TranscriptionException catch (error) {
        stderr.writeln(error.message);
        exitCode = 2;
      }
    case 'export':
      await _export(args.skip(1).toList());
    default:
      stderr.writeln('Unknown command ${args.first}');
      exitCode = 64;
  }
}

Future<void> _export(List<String> args) async {
  String? media;
  String? lyrics;
  String? transcript;
  String? out;
  var templateId = 'concert_gold';
  var presetId = 'mp4_h264';
  String? background;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--media':
        media = args[++i];
      case '--lyrics':
        lyrics = args[++i];
      case '--transcript':
        transcript = args[++i];
      case '--out':
        out = args[++i];
      case '--template':
        templateId = args[++i];
      case '--preset':
        presetId = args[++i];
      case '--background':
        background = args[++i];
    }
  }
  if (media == null || out == null || (lyrics == null && transcript == null)) {
    throw ArgumentError('export needs --media, --out, and --lyrics or --transcript');
  }
  final info = await probeMedia(media);
  final template = templateById(templateId);
  final cues = transcript != null
      ? parseOpenAiWhisperJson(await File(transcript).readAsString())
      : cuesFromText(
          await File(lyrics!).readAsString(),
          durationMs: info.durationMs,
          placement: template.defaultPlacement,
        );
  final fontsDir = await locateFontsDir();
  final result = await exportLyricVideo(
    ExportRequest(
      media: info,
      cues: cues,
      template: template,
      outputPath: out,
      preset: ExportPreset.byId(presetId),
      resolution: ExportResolution.hd720,
      fontsDir: fontsDir,
      backgroundPath: background,
      backgroundKind: background == null
          ? null
          : background.toLowerCase().endsWith('.mp4')
              ? 'video'
              : 'image',
    ),
    onProgress: stderr.writeln,
  );
  stdout.writeln(result.outputPath);
}
