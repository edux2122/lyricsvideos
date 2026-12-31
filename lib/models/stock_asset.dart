enum StockProvider { nasa, commons, pexels, pixabay, google }

extension StockProviderLabel on StockProvider {
  String get label => switch (this) {
        StockProvider.nasa => 'NASA Image and Video Library',
        StockProvider.commons => 'Wikimedia Commons',
        StockProvider.pexels => 'Pexels',
        StockProvider.pixabay => 'Pixabay',
        StockProvider.google => 'Google Custom Search',
      };

  bool get needsKey => switch (this) {
        StockProvider.nasa || StockProvider.commons => false,
        StockProvider.pexels || StockProvider.pixabay || StockProvider.google => true,
      };
}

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
