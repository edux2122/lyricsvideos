import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../models/lyric_cue.dart';
import 'ffmpeg_locator.dart';

const _uuid = Uuid();

class TranscriptionEngine {
  const TranscriptionEngine({
    required this.id,
    required this.binaryPath,
    required this.kind,
  });

  final String id;
  final String binaryPath;
  final TranscriptionEngineKind kind;
}

enum TranscriptionEngineKind { whisperCpp, openAiWhisper, fasterWhisper }

class TranscriptionAvailability {
  const TranscriptionAvailability({
    required this.engines,
    required this.modelPath,
    required this.message,
  });

  final List<TranscriptionEngine> engines;
  final String? modelPath;
  final String message;

  bool get ready =>
      engines.isNotEmpty &&
      (modelPath != null ||
          engines.any((e) => e.kind != TranscriptionEngineKind.whisperCpp));
}

class TranscriptionException implements Exception {
  TranscriptionException(this.message);
  final String message;
  @override
  String toString() => message;
}

Future<TranscriptionAvailability> checkTranscription() async {
  final engines = <TranscriptionEngine>[];
  for (final name in ['whisper-cli', 'whisper-cpp', 'whisper.cpp']) {
    final path = await _which(name);
    if (path != null) {
      engines.add(TranscriptionEngine(
        id: name,
        binaryPath: path,
        kind: TranscriptionEngineKind.whisperCpp,
      ));
    }
  }
  final whisper = await _which('whisper');
  if (whisper != null) {
    engines.add(TranscriptionEngine(
      id: 'whisper',
      binaryPath: whisper,
      kind: TranscriptionEngineKind.openAiWhisper,
    ));
  }
  final faster = await _which('faster-whisper') ?? await _repoFasterWhisper();
  if (faster != null) {
    engines.add(TranscriptionEngine(
      id: 'faster-whisper',
      binaryPath: faster,
      kind: TranscriptionEngineKind.fasterWhisper,
    ));
  }

  final model = await _findModel();
  if (engines.isEmpty) {
    return TranscriptionAvailability(
      engines: engines,
      modelPath: model,
      message:
          'No local Whisper-class engine was found. Install whisper.cpp, openai-whisper, or faster-whisper. Lyrics are never invented when transcription is unavailable.',
    );
  }
  if (engines.any((e) => e.kind == TranscriptionEngineKind.whisperCpp) &&
      model == null &&
      engines.every((e) => e.kind == TranscriptionEngineKind.whisperCpp)) {
    return TranscriptionAvailability(
      engines: engines,
      modelPath: model,
      message:
          'whisper.cpp is installed, but no model file was found. Set LYRICSVIDEOS_WHISPER_MODEL to a ggml model path.',
    );
  }
  return TranscriptionAvailability(
    engines: engines,
    modelPath: model,
    message: 'Local transcription engine ready: ${engines.first.id}',
  );
}

Future<List<LyricCue>> transcribeMedia(String mediaPath) async {
  final availability = await checkTranscription();
  if (availability.engines.isEmpty) {
    throw TranscriptionException(availability.message);
  }
  final engine = availability.engines.first;
  if (engine.kind == TranscriptionEngineKind.whisperCpp &&
      availability.modelPath == null) {
    throw TranscriptionException(availability.message);
  }

  final tools = await locateToolchain();
  if (tools.ffmpegPath == null) {
    throw TranscriptionException('FFmpeg is required to prepare audio for transcription.');
  }

  final workDir = await Directory.systemTemp.createTemp('lyricsvideos_asr_');
  try {
    final wavPath = p.join(workDir.path, 'audio.wav');
    final convert = await Process.run(tools.ffmpegPath!, [
      '-y',
      '-i',
      mediaPath,
      '-ac',
      '1',
      '-ar',
      '16000',
      wavPath,
    ]);
    if (convert.exitCode != 0) {
      throw TranscriptionException('Could not extract audio for transcription.');
    }

    switch (engine.kind) {
      case TranscriptionEngineKind.whisperCpp:
        return await _runWhisperCpp(engine, availability.modelPath!, wavPath, workDir.path);
      case TranscriptionEngineKind.openAiWhisper:
        return await _runOpenAiWhisper(engine, wavPath, workDir.path);
      case TranscriptionEngineKind.fasterWhisper:
        return await _runFasterWhisper(engine, wavPath, workDir.path);
    }
  } finally {
    await workDir.delete(recursive: true);
  }
}

Future<List<LyricCue>> _runWhisperCpp(
  TranscriptionEngine engine,
  String modelPath,
  String wavPath,
  String workDir,
) async {
  final outBase = p.join(workDir, 'transcript');
  final result = await Process.run(engine.binaryPath, [
    '-m',
    modelPath,
    '-f',
    wavPath,
    '-oj',
    '-of',
    outBase,
  ]);
  if (result.exitCode != 0) {
    throw TranscriptionException(
      'whisper.cpp failed: ${result.stderr}'.trim(),
    );
  }
  final jsonFile = File('$outBase.json');
  if (!await jsonFile.exists()) {
    throw TranscriptionException('whisper.cpp did not write a JSON transcript.');
  }
  return parseWhisperCppJson(await jsonFile.readAsString());
}

Future<List<LyricCue>> _runOpenAiWhisper(
  TranscriptionEngine engine,
  String wavPath,
  String workDir,
) async {
  final result = await Process.run(engine.binaryPath, [
    wavPath,
    '--output_format',
    'json',
    '--output_dir',
    workDir,
    '--word_timestamps',
    'True',
  ]);
  if (result.exitCode != 0) {
    throw TranscriptionException('whisper failed: ${result.stderr}'.trim());
  }
  final jsonFile = File(p.join(workDir, 'audio.json'));
  if (!await jsonFile.exists()) {
    throw TranscriptionException('whisper did not write a JSON transcript.');
  }
  return parseOpenAiWhisperJson(await jsonFile.readAsString());
}

Future<List<LyricCue>> _runFasterWhisper(
  TranscriptionEngine engine,
  String wavPath,
  String workDir,
) async {
  final outPath = p.join(workDir, 'transcript.json');
  final result = await Process.run(engine.binaryPath, [
    wavPath,
    '--output',
    outPath,
  ]);
  if (result.exitCode != 0) {
    throw TranscriptionException(
      'faster-whisper failed: ${result.stderr}'.trim(),
    );
  }
  final jsonFile = File(outPath);
  if (!await jsonFile.exists()) {
    throw TranscriptionException('faster-whisper did not write a JSON transcript.');
  }
  return parseOpenAiWhisperJson(await jsonFile.readAsString());
}

List<LyricCue> parseOpenAiWhisperJson(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map) {
    throw TranscriptionException('Unrecognized Whisper JSON.');
  }
  final segments = decoded['segments'];
  if (segments is! List || segments.isEmpty) {
    throw TranscriptionException('The transcript contained no lyric segments.');
  }
  return [
    for (final raw in segments)
      if (raw is Map)
        LyricCue(
          id: _uuid.v4(),
          text: '${raw['text'] ?? ''}'.trim(),
          startMs: (((raw['start'] as num?) ?? 0) * 1000).round(),
          endMs: (((raw['end'] as num?) ?? 0) * 1000).round(),
          words: _parseWords(raw['words']),
        ),
  ].where((cue) => cue.text.isNotEmpty && cue.endMs > cue.startMs).toList();
}

List<LyricWord> _parseWords(Object? raw) {
  if (raw is! List) {
    return const [];
  }
  return [
    for (final item in raw)
      if (item is Map && '${item['word'] ?? item['text'] ?? ''}'.trim().isNotEmpty)
        LyricWord(
          text: '${item['word'] ?? item['text']}'.trim(),
          startMs: (((item['start'] as num?) ?? 0) * 1000).round(),
          endMs: (((item['end'] as num?) ?? 0) * 1000).round(),
        ),
  ];
}

List<LyricCue> parseWhisperCppJson(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map) {
    throw TranscriptionException('Unrecognized whisper.cpp JSON.');
  }
  final items = decoded['transcription'] ?? decoded['segments'];
  if (items is! List || items.isEmpty) {
    throw TranscriptionException('The transcript contained no lyric segments.');
  }
  final cues = <LyricCue>[];
  for (final raw in items) {
    if (raw is! Map) continue;
    final text = '${raw['text'] ?? ''}'.trim();
    if (text.isEmpty) continue;
    int startMs = 0;
    int endMs = 0;
    final offsets = raw['offsets'];
    if (offsets is Map) {
      startMs = (offsets['from'] as num?)?.round() ?? 0;
      endMs = (offsets['to'] as num?)?.round() ?? 0;
    } else if (raw['start'] is num && raw['end'] is num) {
      startMs = ((raw['start'] as num) * 1000).round();
      endMs = ((raw['end'] as num) * 1000).round();
    }
    if (endMs <= startMs) {
      endMs = startMs + 1500;
    }
    cues.add(LyricCue(
      id: _uuid.v4(),
      text: text,
      startMs: startMs,
      endMs: endMs,
      words: _parseWords(raw['words']),
    ));
  }
  if (cues.isEmpty) {
    throw TranscriptionException('The transcript contained no lyric segments.');
  }
  return cues;
}

Future<String?> _findModel() async {
  final env = Platform.environment['LYRICSVIDEOS_WHISPER_MODEL'];
  final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
  final candidates = <String?>[
    env,
    if (home != null) p.join(home, '.lyricsvideos', 'models', 'ggml-base.bin'),
    if (home != null) p.join(home, '.lyricsvideos', 'models', 'ggml-small.bin'),
    'models/ggml-base.bin',
  ];
  for (final candidate in candidates) {
    if (candidate != null && await File(candidate).exists()) {
      return candidate;
    }
  }
  return null;
}

Future<String?> _repoFasterWhisper() async {
  final candidates = <String>[
    p.join(Directory.current.path, 'tool', 'faster-whisper'),
    p.join(p.dirname(Platform.resolvedExecutable), 'tool', 'faster-whisper'),
    p.join(Directory.current.path, '..', 'tool', 'faster-whisper'),
  ];
  for (final candidate in candidates) {
    if (await File(candidate).exists()) {
      return candidate;
    }
  }
  return null;
}

Future<String?> _which(String name) async {
  final command = Platform.isWindows ? 'where' : 'which';
  try {
    final result = await Process.run(command, [name]);
    if (result.exitCode == 0) {
      final line = (result.stdout as String).split(RegExp(r'\r?\n')).first.trim();
      if (line.isNotEmpty) return line;
    }
  } on ProcessException {
    return null;
  }
  return null;
}
