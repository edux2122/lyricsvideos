import 'export_preset.dart';
import 'lyric_cue.dart';
import 'media_info.dart';
import 'visual_direction.dart';

class LyricProject {
  LyricProject({
    required this.id,
    required this.title,
    this.media,
    List<LyricCue>? cues,
    this.templateId = 'concert_gold',
    this.exportPresetId = 'mp4_h264',
    this.resolutionId = '1080p',
    this.lyricsText = '',
    VisualDirection? visual,
  })  : cues = cues ?? <LyricCue>[],
        visual = visual ?? VisualDirection();

  final String id;
  String title;
  MediaInfo? media;
  List<LyricCue> cues;
  String templateId;
  String exportPresetId;
  String resolutionId;
  String lyricsText;
  VisualDirection visual;

  int get durationMs => media?.durationMs ?? 0;

  ExportPreset get exportPreset => ExportPreset.byId(exportPresetId);
  ExportResolution get resolution => ExportResolution.byId(resolutionId);

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'media': media?.toJson(),
        'cues': cues.map((cue) => cue.toJson()).toList(),
        'templateId': templateId,
        'exportPresetId': exportPresetId,
        'resolutionId': resolutionId,
        'lyricsText': lyricsText,
        'visual': visual.toJson(),
      };

  factory LyricProject.fromJson(Map<String, Object?> json) {
    final mediaJson = json['media'];
    return LyricProject(
      id: json['id']! as String,
      title: json['title']! as String,
      media: mediaJson is Map<String, Object?>
          ? MediaInfo.fromJson(mediaJson)
          : mediaJson is Map
              ? MediaInfo.fromJson(Map<String, Object?>.from(mediaJson))
              : null,
      cues: [
        for (final item in (json['cues'] as List? ?? const []))
          LyricCue.fromJson(Map<String, Object?>.from(item as Map)),
      ],
      templateId: json['templateId'] as String? ?? 'concert_gold',
      exportPresetId: json['exportPresetId'] as String? ?? 'mp4_h264',
      resolutionId: json['resolutionId'] as String? ?? '1080p',
      lyricsText: json['lyricsText'] as String? ?? '',
      visual: json['visual'] is Map
          ? VisualDirection.fromJson(Map<String, Object?>.from(json['visual'] as Map))
          : VisualDirection(),
    );
  }
}
