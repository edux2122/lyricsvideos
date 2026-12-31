enum StockProvider { pexels, pixabay, google }

enum StockMediaKind { image, video }

class StockAsset {
  const StockAsset({
    required this.provider,
    required this.kind,
    required this.id,
    required this.previewUrl,
    required this.downloadUrl,
    required this.pageUrl,
    required this.credit,
    this.width,
    this.height,
  });

  final StockProvider provider;
  final StockMediaKind kind;
  final String id;
  final String previewUrl;
  final String downloadUrl;
  final String pageUrl;
  final String credit;
  final int? width;
  final int? height;
}
