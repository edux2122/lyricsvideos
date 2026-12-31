class AppSettings {
  const AppSettings({
    this.pexelsApiKey = '',
    this.pixabayApiKey = '',
    this.googleApiKey = '',
    this.googleSearchEngineId = '',
  });

  final String pexelsApiKey;
  final String pixabayApiKey;
  final String googleApiKey;
  final String googleSearchEngineId;

  bool get hasPexels => pexelsApiKey.trim().isNotEmpty;
  bool get hasPixabay => pixabayApiKey.trim().isNotEmpty;
  bool get hasGoogle =>
      googleApiKey.trim().isNotEmpty && googleSearchEngineId.trim().isNotEmpty;

  AppSettings copyWith({
    String? pexelsApiKey,
    String? pixabayApiKey,
    String? googleApiKey,
    String? googleSearchEngineId,
  }) {
    return AppSettings(
      pexelsApiKey: pexelsApiKey ?? this.pexelsApiKey,
      pixabayApiKey: pixabayApiKey ?? this.pixabayApiKey,
      googleApiKey: googleApiKey ?? this.googleApiKey,
      googleSearchEngineId: googleSearchEngineId ?? this.googleSearchEngineId,
    );
  }

  Map<String, Object?> toJson() => {
        'pexelsApiKey': pexelsApiKey,
        'pixabayApiKey': pixabayApiKey,
        'googleApiKey': googleApiKey,
        'googleSearchEngineId': googleSearchEngineId,
      };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    return AppSettings(
      pexelsApiKey: json['pexelsApiKey'] as String? ?? '',
      pixabayApiKey: json['pixabayApiKey'] as String? ?? '',
      googleApiKey: json['googleApiKey'] as String? ?? '',
      googleSearchEngineId: json['googleSearchEngineId'] as String? ?? '',
    );
  }
}
