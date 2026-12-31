import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../models/app_settings.dart';
import '../models/stock_asset.dart';

class StockSearchException implements Exception {
  StockSearchException(this.message);
  final String message;
  @override
  String toString() => message;
}

Future<List<StockAsset>> searchStock({
  required StockProvider provider,
  required String query,
  required AppSettings settings,
  StockMediaKind kind = StockMediaKind.image,
  http.Client? client,
}) async {
  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    throw StockSearchException('Enter a search query first.');
  }
  final httpClient = client ?? http.Client();
  try {
    return await switch (provider) {
      StockProvider.pexels => _searchPexels(httpClient, trimmed, settings, kind),
      StockProvider.pixabay => _searchPixabay(httpClient, trimmed, settings, kind),
      StockProvider.google => _searchGoogle(httpClient, trimmed, settings, kind),
    };
  } finally {
    if (client == null) {
      httpClient.close();
    }
  }
}

Future<String> downloadStockAsset(
  StockAsset asset, {
  required String directory,
  http.Client? client,
}) async {
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient.get(Uri.parse(asset.downloadUrl));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StockSearchException(
        'Could not download ${asset.provider.name} asset (${response.statusCode}).',
      );
    }
    final ext = asset.kind == StockMediaKind.video ? 'mp4' : 'jpg';
    final path = p.join(directory, '${asset.provider.name}_${asset.id}.$ext');
    await Directory(directory).create(recursive: true);
    await File(path).writeAsBytes(response.bodyBytes);
    return path;
  } finally {
    if (client == null) {
      httpClient.close();
    }
  }
}

Future<List<StockAsset>> _searchPexels(
  http.Client client,
  String query,
  AppSettings settings,
  StockMediaKind kind,
) async {
  if (!settings.hasPexels) {
    throw StockSearchException(
      'Pexels needs a free API key. Add it in Settings. See docs/PROVIDERS.md.',
    );
  }
  final path = kind == StockMediaKind.video ? 'videos/search' : 'v1/search';
  final uri = Uri.https('api.pexels.com', path, {
    'query': query,
    'per_page': '12',
  });
  final response = await client.get(uri, headers: {
    'Authorization': settings.pexelsApiKey.trim(),
  });
  _ensureOk(response, 'Pexels');
  return parsePexels(jsonDecode(response.body), kind);
}

Future<List<StockAsset>> _searchPixabay(
  http.Client client,
  String query,
  AppSettings settings,
  StockMediaKind kind,
) async {
  if (!settings.hasPixabay) {
    throw StockSearchException(
      'Pixabay needs a free API key. Add it in Settings. See docs/PROVIDERS.md.',
    );
  }
  final path = kind == StockMediaKind.video ? '/api/videos/' : '/api/';
  final uri = Uri.https('pixabay.com', path, {
    'key': settings.pixabayApiKey.trim(),
    'q': query,
    'per_page': '12',
    'safesearch': 'true',
  });
  final response = await client.get(uri);
  _ensureOk(response, 'Pixabay');
  return parsePixabay(jsonDecode(response.body), kind);
}

Future<List<StockAsset>> _searchGoogle(
  http.Client client,
  String query,
  AppSettings settings,
  StockMediaKind kind,
) async {
  if (!settings.hasGoogle) {
    throw StockSearchException(
      'Google search needs a Custom Search JSON API key and search engine ID. Add both in Settings. See docs/PROVIDERS.md.',
    );
  }
  if (kind == StockMediaKind.video) {
    throw StockSearchException(
      'Google Custom Search is used for images only. Use Pexels or Pixabay for video.',
    );
  }
  final uri = Uri.https('www.googleapis.com', '/customsearch/v1', {
    'key': settings.googleApiKey.trim(),
    'cx': settings.googleSearchEngineId.trim(),
    'q': query,
    'searchType': 'image',
    'num': '8',
  });
  final response = await client.get(uri);
  _ensureOk(response, 'Google Custom Search');
  return parseGoogle(jsonDecode(response.body));
}

void _ensureOk(http.Response response, String provider) {
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw StockSearchException(
      '$provider request failed (${response.statusCode}). Check the configured key.',
    );
  }
}

List<StockAsset> parsePexels(Object? decoded, StockMediaKind kind) {
  if (decoded is! Map) {
    return const [];
  }
  if (kind == StockMediaKind.video) {
    final videos = decoded['videos'];
    if (videos is! List) return const [];
    return [
      for (final raw in videos)
        if (raw is Map) _pexelsVideo(raw),
    ];
  }
  final photos = decoded['photos'];
  if (photos is! List) return const [];
  return [
    for (final raw in photos)
      if (raw is Map) _pexelsPhoto(raw),
  ];
}

StockAsset _pexelsPhoto(Map raw) {
  final src = raw['src'] as Map? ?? const {};
  return StockAsset(
    provider: StockProvider.pexels,
    kind: StockMediaKind.image,
    id: '${raw['id']}',
    previewUrl: '${src['medium'] ?? src['large'] ?? ''}',
    downloadUrl: '${src['large2x'] ?? src['large'] ?? src['original'] ?? ''}',
    pageUrl: '${raw['url'] ?? ''}',
    credit: 'Photo by ${raw['photographer'] ?? 'Pexels'} on Pexels',
    width: raw['width'] as int?,
    height: raw['height'] as int?,
  );
}

StockAsset _pexelsVideo(Map raw) {
  final files = (raw['video_files'] as List? ?? const []).whereType<Map>().toList();
  files.sort((a, b) => ((b['width'] as int?) ?? 0).compareTo((a['width'] as int?) ?? 0));
  final file = files.isEmpty ? const {} : files.first;
  final pictures = (raw['video_pictures'] as List? ?? const []).whereType<Map>();
  return StockAsset(
    provider: StockProvider.pexels,
    kind: StockMediaKind.video,
    id: '${raw['id']}',
    previewUrl: pictures.isEmpty ? '' : '${pictures.first['picture'] ?? ''}',
    downloadUrl: '${file['link'] ?? ''}',
    pageUrl: '${raw['url'] ?? ''}',
    credit: 'Video by ${raw['user'] is Map ? raw['user']['name'] : 'Pexels'} on Pexels',
    width: raw['width'] as int?,
    height: raw['height'] as int?,
  );
}

List<StockAsset> parsePixabay(Object? decoded, StockMediaKind kind) {
  if (decoded is! Map) return const [];
  final hits = decoded['hits'];
  if (hits is! List) return const [];
  return [
    for (final raw in hits)
      if (raw is Map)
        kind == StockMediaKind.video ? _pixabayVideo(raw) : _pixabayImage(raw),
  ];
}

StockAsset _pixabayImage(Map raw) {
  return StockAsset(
    provider: StockProvider.pixabay,
    kind: StockMediaKind.image,
    id: '${raw['id']}',
    previewUrl: '${raw['webformatURL'] ?? raw['previewURL'] ?? ''}',
    downloadUrl: '${raw['largeImageURL'] ?? raw['webformatURL'] ?? ''}',
    pageUrl: '${raw['pageURL'] ?? ''}',
    credit: 'Image by ${raw['user'] ?? 'Pixabay'} on Pixabay',
    width: raw['imageWidth'] as int?,
    height: raw['imageHeight'] as int?,
  );
}

StockAsset _pixabayVideo(Map raw) {
  final videos = raw['videos'] as Map? ?? const {};
  final medium = videos['medium'] as Map? ?? videos['small'] as Map? ?? const {};
  return StockAsset(
    provider: StockProvider.pixabay,
    kind: StockMediaKind.video,
    id: '${raw['id']}',
    previewUrl: '${raw['userImageURL'] ?? ''}',
    downloadUrl: '${medium['url'] ?? ''}',
    pageUrl: '${raw['pageURL'] ?? ''}',
    credit: 'Video by ${raw['user'] ?? 'Pixabay'} on Pixabay',
    width: medium['width'] as int?,
    height: medium['height'] as int?,
  );
}

List<StockAsset> parseGoogle(Object? decoded) {
  if (decoded is! Map) return const [];
  final items = decoded['items'];
  if (items is! List) return const [];
  return [
    for (final raw in items)
      if (raw is Map)
        StockAsset(
          provider: StockProvider.google,
          kind: StockMediaKind.image,
          id: '${raw['cacheId'] ?? raw['link']}',
          previewUrl: '${(raw['image'] is Map ? raw['image']['thumbnailLink'] : null) ?? raw['link'] ?? ''}',
          downloadUrl: '${raw['link'] ?? ''}',
          pageUrl: '${raw['image'] is Map ? raw['image']['contextLink'] ?? raw['link'] : raw['link']}',
          credit: 'Image from Google Custom Search: ${raw['displayLink'] ?? 'unknown source'}',
          width: raw['image'] is Map ? raw['image']['width'] as int? : null,
          height: raw['image'] is Map ? raw['image']['height'] as int? : null,
        ),
  ];
}
