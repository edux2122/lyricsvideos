class ExportPreset {
  const ExportPreset({
    required this.id,
    required this.label,
    required this.extension,
    required this.videoCodec,
    required this.audioCodec,
    this.extraArgs = const [],
  });

  final String id;
  final String label;
  final String extension;
  final String videoCodec;
  final String audioCodec;
  final List<String> extraArgs;

  static const mp4H264 = ExportPreset(
    id: 'mp4_h264',
    label: 'MP4 (H.264 + AAC)',
    extension: 'mp4',
    videoCodec: 'libx264',
    audioCodec: 'aac',
    extraArgs: ['-pix_fmt', 'yuv420p', '-movflags', '+faststart', '-crf', '18'],
  );

  static const mp4H265 = ExportPreset(
    id: 'mp4_h265',
    label: 'MP4 (H.265 + AAC)',
    extension: 'mp4',
    videoCodec: 'libx265',
    audioCodec: 'aac',
    extraArgs: ['-pix_fmt', 'yuv420p', '-tag:v', 'hvc1', '-crf', '22'],
  );

  static const movH264 = ExportPreset(
    id: 'mov_h264',
    label: 'MOV (H.264 + AAC)',
    extension: 'mov',
    videoCodec: 'libx264',
    audioCodec: 'aac',
    extraArgs: ['-pix_fmt', 'yuv420p', '-crf', '18'],
  );

  static const webmVp9 = ExportPreset(
    id: 'webm_vp9',
    label: 'WebM (VP9 + Opus)',
    extension: 'webm',
    videoCodec: 'libvpx-vp9',
    audioCodec: 'libopus',
    extraArgs: ['-b:v', '0', '-crf', '32', '-row-mt', '1'],
  );

  static const mkvH264 = ExportPreset(
    id: 'mkv_h264',
    label: 'MKV (H.264 + AAC)',
    extension: 'mkv',
    videoCodec: 'libx264',
    audioCodec: 'aac',
    extraArgs: ['-pix_fmt', 'yuv420p', '-crf', '18'],
  );

  static const all = [mp4H264, mp4H265, movH264, webmVp9, mkvH264];

  static ExportPreset byId(String id) =>
      all.firstWhere((preset) => preset.id == id, orElse: () => mp4H264);
}

class ExportResolution {
  const ExportResolution(this.id, this.label, this.width, this.height);

  final String id;
  final String label;
  final int width;
  final int height;

  static const hd720 = ExportResolution('720p', '1280×720', 1280, 720);
  static const hd1080 = ExportResolution('1080p', '1920×1080', 1920, 1080);
  static const uhd2160 = ExportResolution('2160p', '3840×2160', 3840, 2160);

  static const all = [hd720, hd1080, uhd2160];

  static ExportResolution byId(String id) =>
      all.firstWhere((item) => item.id == id, orElse: () => hd1080);
}
