enum LyricPlacement { top, center, bottom }

class LyricWord {
  const LyricWord({
    required this.text,
    required this.startMs,
    required this.endMs,
  });

  final String text;
  final int startMs;
  final int endMs;

  bool contains(int positionMs) => positionMs >= startMs && positionMs < endMs;

  Map<String, Object?> toJson() => {
        'text': text,
        'startMs': startMs,
        'endMs': endMs,
      };

  factory LyricWord.fromJson(Map<String, Object?> json) {
    return LyricWord(
      text: json['text']! as String,
      startMs: json['startMs']! as int,
      endMs: json['endMs']! as int,
    );
  }
}

class LyricCue {
  LyricCue({
    required this.id,
    required this.text,
    required this.startMs,
    required this.endMs,
    this.placement = LyricPlacement.bottom,
    List<LyricWord>? words,
  }) : words = words ?? <LyricWord>[];

  final String id;
  String text;
  int startMs;
  int endMs;
  LyricPlacement placement;
  List<LyricWord> words;

  int get durationMs => (endMs - startMs).clamp(0, 1 << 30);

  bool contains(int positionMs) => positionMs >= startMs && positionMs < endMs;

  LyricCue copy() => LyricCue(
        id: id,
        text: text,
        startMs: startMs,
        endMs: endMs,
        placement: placement,
        words: List<LyricWord>.from(words),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'text': text,
        'startMs': startMs,
        'endMs': endMs,
        'placement': placement.name,
        'words': words.map((word) => word.toJson()).toList(),
      };

  factory LyricCue.fromJson(Map<String, Object?> json) {
    return LyricCue(
      id: json['id']! as String,
      text: json['text']! as String,
      startMs: json['startMs']! as int,
      endMs: json['endMs']! as int,
      placement: LyricPlacement.values.firstWhere(
        (value) => value.name == json['placement'],
        orElse: () => LyricPlacement.bottom,
      ),
      words: [
        for (final item in (json['words'] as List? ?? const []))
          LyricWord.fromJson(Map<String, Object?>.from(item as Map)),
      ],
    );
  }
}
