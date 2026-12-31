class AppSettings {
  const AppSettings({
    this.pexelsApiKey = '',
    this.pixabayApiKey = '',
    this.googleApiKey = '',
    this.googleSearchEngineId = '',
    this.chatBaseUrl = '',
    this.chatModel = '',
    this.chatApiKey = '',
  });

  final String pexelsApiKey;
  final String pixabayApiKey;
  final String googleApiKey;
  final String googleSearchEngineId;
  final String chatBaseUrl;
  final String chatModel;
  final String chatApiKey;

  bool get hasPexels => pexelsApiKey.trim().isNotEmpty;
  bool get hasPixabay => pixabayApiKey.trim().isNotEmpty;
  bool get hasGoogle =>
      googleApiKey.trim().isNotEmpty && googleSearchEngineId.trim().isNotEmpty;
  bool get hasChat => chatBaseUrl.trim().isNotEmpty && chatModel.trim().isNotEmpty;

  AppSettings copyWith({
    String? pexelsApiKey,
    String? pixabayApiKey,
    String? googleApiKey,
    String? googleSearchEngineId,
    String? chatBaseUrl,
    String? chatModel,
    String? chatApiKey,
  }) {
    return AppSettings(
      pexelsApiKey: pexelsApiKey ?? this.pexelsApiKey,
      pixabayApiKey: pixabayApiKey ?? this.pixabayApiKey,
      googleApiKey: googleApiKey ?? this.googleApiKey,
      googleSearchEngineId: googleSearchEngineId ?? this.googleSearchEngineId,
      chatBaseUrl: chatBaseUrl ?? this.chatBaseUrl,
      chatModel: chatModel ?? this.chatModel,
      chatApiKey: chatApiKey ?? this.chatApiKey,
    );
  }

  Map<String, Object?> toJson() => {
        'pexelsApiKey': pexelsApiKey,
        'pixabayApiKey': pixabayApiKey,
        'googleApiKey': googleApiKey,
        'googleSearchEngineId': googleSearchEngineId,
        'chatBaseUrl': chatBaseUrl,
        'chatModel': chatModel,
        'chatApiKey': chatApiKey,
      };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    return AppSettings(
      pexelsApiKey: json['pexelsApiKey'] as String? ?? '',
      pixabayApiKey: json['pixabayApiKey'] as String? ?? '',
      googleApiKey: json['googleApiKey'] as String? ?? '',
      googleSearchEngineId: json['googleSearchEngineId'] as String? ?? '',
      chatBaseUrl: json['chatBaseUrl'] as String? ?? '',
      chatModel: json['chatModel'] as String? ?? '',
      chatApiKey: json['chatApiKey'] as String? ?? '',
    );
  }
}
