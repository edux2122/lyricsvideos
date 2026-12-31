enum LyricPlacement { top, center, bottom }

class LyricCue {
  LyricCue({
    required this.id,
    required this.text,
    required this.startMs,
    required this.endMs,
    this.placement = LyricPlacement.bottom,
  });

  final String id;
  String text;
  int startMs;
  int endMs;
  LyricPlacement placement;

  int get durationMs => (endMs - startMs).clamp(0, 1 << 30);

  bool contains(int positionMs) => positionMs >= startMs && positionMs < endMs;

  LyricCue copy() => LyricCue(
        id: id,
        text: text,
        startMs: startMs,
        endMs: endMs,
        placement: placement,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'text': text,
        'startMs': startMs,
        'endMs': endMs,
        'placement': placement.name,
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
    );
  }
}
