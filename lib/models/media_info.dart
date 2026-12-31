class MediaInfo {
  const MediaInfo({
    required this.path,
    required this.durationMs,
    required this.hasVideo,
    required this.hasAudio,
    this.width,
    this.height,
    this.formatName,
    this.audioCodec,
    this.videoCodec,
  });

  final String path;
  final int durationMs;
  final bool hasVideo;
  final bool hasAudio;
  final int? width;
  final int? height;
  final String? formatName;
  final String? audioCodec;
  final String? videoCodec;

  String get fileName {
    final normalized = path.replaceAll('\\', '/');
    final slash = normalized.lastIndexOf('/');
    return slash == -1 ? normalized : normalized.substring(slash + 1);
  }

  Map<String, Object?> toJson() => {
        'path': path,
        'durationMs': durationMs,
        'hasVideo': hasVideo,
        'hasAudio': hasAudio,
        'width': width,
        'height': height,
        'formatName': formatName,
        'audioCodec': audioCodec,
        'videoCodec': videoCodec,
      };

  factory MediaInfo.fromJson(Map<String, Object?> json) {
    return MediaInfo(
      path: json['path']! as String,
      durationMs: json['durationMs']! as int,
      hasVideo: json['hasVideo']! as bool,
      hasAudio: json['hasAudio']! as bool,
      width: json['width'] as int?,
      height: json['height'] as int?,
      formatName: json['formatName'] as String?,
      audioCodec: json['audioCodec'] as String?,
      videoCodec: json['videoCodec'] as String?,
    );
  }
}
