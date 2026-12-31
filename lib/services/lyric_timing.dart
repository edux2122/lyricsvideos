import 'package:uuid/uuid.dart';

import '../models/lyric_cue.dart';

const _uuid = Uuid();

List<String> splitLyricLines(String text) {
  return text
      .replaceAll('\r\n', '\n')
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
}

List<LyricCue> cuesFromText(
  String text, {
  required int durationMs,
  LyricPlacement placement = LyricPlacement.bottom,
}) {
  final lines = splitLyricLines(text);
  if (lines.isEmpty) {
    return [];
  }
  final safeDuration = durationMs <= 0 ? lines.length * 3000 : durationMs;
  return distributeCues(lines, durationMs: safeDuration, placement: placement);
}

List<LyricCue> distributeCues(
  List<String> lines, {
  required int durationMs,
  LyricPlacement placement = LyricPlacement.bottom,
}) {
  if (lines.isEmpty) {
    return [];
  }
  final span = durationMs <= 0 ? lines.length * 3000 : durationMs;
  final slice = span / lines.length;
  return [
    for (var i = 0; i < lines.length; i++)
      LyricCue(
        id: _uuid.v4(),
        text: lines[i],
        startMs: (slice * i).round(),
        endMs: i == lines.length - 1 ? span : (slice * (i + 1)).round(),
        placement: placement,
      ),
  ];
}

void applyLyricText(List<LyricCue> cues, String text, int durationMs) {
  final lines = splitLyricLines(text);
  if (lines.length == cues.length) {
    for (var i = 0; i < lines.length; i++) {
      cues[i].text = lines[i];
    }
    return;
  }
  cues
    ..clear()
    ..addAll(cuesFromText(text, durationMs: durationMs));
}

LyricCue? cueAt(List<LyricCue> cues, int positionMs) {
  for (final cue in cues) {
    if (cue.contains(positionMs)) {
      return cue;
    }
  }
  return null;
}

int clampMs(int value, int min, int max) {
  if (value < min) return min;
  if (value > max) return max;
  return value;
}

void moveCue(LyricCue cue, int deltaMs, int durationMs) {
  final length = cue.durationMs;
  var start = cue.startMs + deltaMs;
  var end = cue.endMs + deltaMs;
  if (start < 0) {
    start = 0;
    end = length;
  }
  if (durationMs > 0 && end > durationMs) {
    end = durationMs;
    start = (end - length).clamp(0, durationMs);
  }
  cue.startMs = start;
  cue.endMs = end;
}

void markLineStart(List<LyricCue> cues, int index, int positionMs, int durationMs) {
  if (index < 0 || index >= cues.length) {
    return;
  }
  final cue = cues[index];
  cue.startMs = clampMs(positionMs, 0, durationMs > 0 ? durationMs : positionMs);
  if (index > 0 && cues[index - 1].endMs > cue.startMs) {
    cues[index - 1].endMs = cue.startMs;
  }
  if (cue.endMs <= cue.startMs) {
    final nextStart = index + 1 < cues.length ? cues[index + 1].startMs : durationMs;
    cue.endMs = nextStart > cue.startMs ? nextStart : cue.startMs + 1500;
  }
}

String formatTimestamp(int ms) {
  final clamped = ms < 0 ? 0 : ms;
  final minutes = clamped ~/ 60000;
  final seconds = (clamped % 60000) ~/ 1000;
  final millis = clamped % 1000;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  final mmm = millis.toString().padLeft(3, '0');
  return '$mm:$ss.$mmm';
}

int? parseTimestamp(String raw) {
  final text = raw.trim();
  final parts = text.split(':');
  try {
    if (parts.length == 1) {
      return (double.parse(parts[0]) * 1000).round();
    }
    if (parts.length == 2) {
      final minutes = int.parse(parts[0]);
      final seconds = double.parse(parts[1]);
      return (((minutes * 60) + seconds) * 1000).round();
    }
    if (parts.length == 3) {
      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);
      final seconds = double.parse(parts[2]);
      return ((((hours * 60) + minutes) * 60 + seconds) * 1000).round();
    }
  } on FormatException {
    return null;
  }
  return null;
}
