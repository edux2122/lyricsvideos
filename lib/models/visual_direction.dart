class VisualDirection {
  VisualDirection({
    this.mood = '',
    List<String>? imagery,
    this.searchQuery = '',
    this.lyricFlow = 'bottom',
    this.treatmentNote = '',
    this.backgroundPath,
    this.backgroundKind,
    this.backgroundCredit,
  }) : imagery = imagery ?? <String>[];

  String mood;
  List<String> imagery;
  String searchQuery;
  String lyricFlow;
  String treatmentNote;
  String? backgroundPath;
  String? backgroundKind;
  String? backgroundCredit;

  Map<String, Object?> toJson() => {
        'mood': mood,
        'imagery': imagery,
        'searchQuery': searchQuery,
        'lyricFlow': lyricFlow,
        'treatmentNote': treatmentNote,
        'backgroundPath': backgroundPath,
        'backgroundKind': backgroundKind,
        'backgroundCredit': backgroundCredit,
      };

  factory VisualDirection.fromJson(Map<String, Object?> json) {
    return VisualDirection(
      mood: json['mood'] as String? ?? '',
      imagery: [
        for (final item in (json['imagery'] as List? ?? const [])) '$item',
      ],
      searchQuery: json['searchQuery'] as String? ?? '',
      lyricFlow: json['lyricFlow'] as String? ?? 'bottom',
      treatmentNote: json['treatmentNote'] as String? ?? '',
      backgroundPath: json['backgroundPath'] as String?,
      backgroundKind: json['backgroundKind'] as String?,
      backgroundCredit: json['backgroundCredit'] as String?,
    );
  }
}
