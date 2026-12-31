import '../models/lyric_cue.dart';
import '../templates/template_spec.dart';

String writeAss({
  required List<LyricCue> cues,
  required LyricTemplate template,
  required int width,
  required int height,
}) {
  final buffer = StringBuffer()
    ..writeln('[Script Info]')
    ..writeln('Title: lyricsvideos')
    ..writeln('ScriptType: v4.00+')
    ..writeln('WrapStyle: 0')
    ..writeln('ScaledBorderAndShadow: yes')
    ..writeln('PlayResX: $width')
    ..writeln('PlayResY: $height')
    ..writeln()
    ..writeln('[V4+ Styles]')
    ..writeln(
      'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding',
    );

  for (final placement in LyricPlacement.values) {
    buffer.writeln(_styleLine(template, placement, width, height));
  }

  buffer
    ..writeln()
    ..writeln('[Events]')
    ..writeln(
      'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text',
    );

  for (final cue in cues) {
    if (cue.text.trim().isEmpty || cue.endMs <= cue.startMs) {
      continue;
    }
    final style = _styleName(cue.placement);
    buffer.writeln(
      'Dialogue: 0,${_assTime(cue.startMs)},${_assTime(cue.endMs)},$style,,0,0,0,,{\\fad(140,140)}${_karaokeOrPlain(cue)}',
    );
  }
  return buffer.toString();
}

String _styleName(LyricPlacement placement) => 'Lyric_${placement.name}';

String _styleLine(
  LyricTemplate template,
  LyricPlacement placement,
  int width,
  int height,
) {
  final scale = height / 1080;
  final fontSize = (template.fontSize * scale).round();
  final outline = (template.outline * scale).clamp(1, 12).round();
  final marginV = switch (placement) {
    LyricPlacement.top => (height * 0.10).round(),
    LyricPlacement.center => 0,
    LyricPlacement.bottom => (height * (template.letterbox ? 0.14 : 0.10)).round(),
  };
  final alignment = switch (placement) {
    LyricPlacement.top => 8,
    LyricPlacement.center => 5,
    LyricPlacement.bottom => 2,
  };
  final marginH = (width * 0.08).round();
  return 'Style: ${_styleName(placement)},${template.assFontName},$fontSize,${_assColor(template.primaryColor)},&H000000FF,${_assColor(template.outlineColor)},&H80000000,${template.bold ? -1 : 0},0,0,0,100,100,0,0,1,$outline,0,$alignment,$marginH,$marginH,$marginV,1';
}

String _assTime(int ms) {
  final clamped = ms < 0 ? 0 : ms;
  final hours = clamped ~/ 3600000;
  final minutes = (clamped % 3600000) ~/ 60000;
  final seconds = (clamped % 60000) ~/ 1000;
  final centiseconds = (clamped % 1000) ~/ 10;
  return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.${centiseconds.toString().padLeft(2, '0')}';
}

String _assColor(int argb) {
  final r = (argb >> 16) & 0xFF;
  final g = (argb >> 8) & 0xFF;
  final b = argb & 0xFF;
  String hex(int value) => value.toRadixString(16).padLeft(2, '0').toUpperCase();
  return '&H00${hex(b)}${hex(g)}${hex(r)}';
}

String _karaokeOrPlain(LyricCue cue) {
  if (cue.words.isEmpty) {
    return _escape(cue.text);
  }
  final parts = <String>[];
  for (final word in cue.words) {
    final durationCs = ((word.endMs - word.startMs) / 10).round().clamp(1, 1000);
    parts.add('{\\k$durationCs}${_escape(word.text)}');
  }
  return parts.join(' ');
}

String _escape(String text) {
  return text
      .replaceAll('\\', r'\\')
      .replaceAll('{', r'\{')
      .replaceAll('}', r'\}')
      .replaceAll('\n', r'\N');
}
