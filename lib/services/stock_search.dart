import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../models/app_settings.dart';
import '../models/stock_asset.dart';
import 'ffmpeg_locator.dart';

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
      StockProvider.nasa => _searchNasa(httpClient, trimmed, kind),
      StockProvider.commons => _searchCommons(httpClient, trimmed, kind),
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
    final downloadUrl = asset.provider == StockProvider.nasa
        ? await _nasaDownloadUrl(httpClient, asset)
        : asset.downloadUrl;
    final response = await httpClient.get(
      Uri.parse(downloadUrl),
      headers: _headersFor(asset.provider),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StockSearchException(
        'Could not download ${asset.provider.name} asset (${response.statusCode}).',
      );
    }
    final sniffed = _sniffExtension(response.bodyBytes);
    final ext = sniffed ?? _extensionFor(downloadUrl, asset.kind);
    final safeId = asset.id
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_')
        .replaceAll(RegExp(r'\.(jpg|jpeg|png|webp|tif|tiff|mp4|webm|ogv)$', caseSensitive: false), '');
    await Directory(directory).create(recursive: true);
    final path = p.join(directory, '${asset.provider.name}_$safeId.$ext');
    await File(path).writeAsBytes(response.bodyBytes);
    if (asset.kind == StockMediaKind.image && (ext == 'tif' || ext == 'tiff')) {
      return await _convertImageToJpeg(path);
    }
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
      'Google Custom Search is used for images only. Use NASA, Wikimedia Commons, Pexels, or Pixabay for video.',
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

const commonsUserAgent =
    'LyricsVideos/0.1 (https://github.com/edux2122/lyricsvideos)';

Map<String, String> _headersFor(StockProvider provider) {
  if (provider == StockProvider.commons) {
    return {'User-Agent': commonsUserAgent, 'Api-User-Agent': commonsUserAgent};
  }
  return const {};
}

Future<List<StockAsset>> _searchNasa(
  http.Client client,
  String query,
  StockMediaKind kind,
) async {
  final uri = Uri.https('images-api.nasa.gov', '/search', {
    'q': query,
    'media_type': kind == StockMediaKind.video ? 'video' : 'image',
    'page_size': '12',
  });
  final response = await client.get(uri);
  _ensureOk(response, 'NASA');
  return parseNasa(jsonDecode(response.body), kind);
}

Future<String> _nasaDownloadUrl(http.Client client, StockAsset asset) async {
  final response = await client.get(
    Uri.https('images-api.nasa.gov', '/asset/${asset.id}'),
  );
  _ensureOk(response, 'NASA');
  final decoded = jsonDecode(response.body);
  final items = decoded is Map
      ? ((decoded['collection'] as Map?)?['items'] as List? ?? const [])
      : const [];
  final hrefs = [
    for (final item in items)
      if (item is Map) _https('${item['href'] ?? ''}'),
  ];
  final chosen = chooseNasaDownloadHref(hrefs, asset.kind);
  if (chosen.isEmpty) {
    throw StockSearchException('NASA did not return a downloadable file for ${asset.id}.');
  }
  return chosen;
}

String chooseNasaDownloadHref(Iterable<String> hrefs, StockMediaKind kind) {
  final urls = hrefs.where((href) => href.isNotEmpty).toList();
  if (kind == StockMediaKind.video) {
    for (final marker in ['~medium.mp4', '~mobile.mp4', '.mp4', '.webm']) {
      final match = urls.where((href) => href.toLowerCase().contains(marker));
      if (match.isNotEmpty) return match.first;
    }
  } else {
    for (final marker in ['~large.jpg', '~medium.jpg', '.jpg', '.jpeg', '.png', '.webp']) {
      final match = urls.where((href) => href.toLowerCase().contains(marker));
      if (match.isNotEmpty) return match.first;
    }
  }
  return urls.isEmpty ? '' : urls.first;
}

bool isCommonsBusyError(Object? decoded, {int? statusCode}) {
  if (statusCode == 429 || statusCode == 503) return true;
  if (decoded is! Map || decoded['error'] is! Map) return false;
  final error = decoded['error'] as Map;
  final code = '${error['code'] ?? ''}'.toLowerCase();
  final info = '${error['info'] ?? ''}'.toLowerCase();
  return code.contains('too-busy') ||
      code.contains('ratelimit') ||
      info.contains('too busy') ||
      info.contains('rate limit');
}

Future<List<StockAsset>> _searchCommons(
  http.Client client,
  String query,
  StockMediaKind kind,
) async {
  final filetype = kind == StockMediaKind.video ? 'video' : 'bitmap';
  final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
    'action': 'query',
    'format': 'json',
    'generator': 'search',
    'gsrsearch': '$query filetype:$filetype',
    'gsrnamespace': '6',
    'gsrlimit': '12',
    'prop': 'imageinfo',
    'iiprop': 'url|size|mime|extmetadata',
    'iiurlwidth': '320',
  });
  const attempts = 4;
  StockSearchException? lastBusy;
  for (var attempt = 0; attempt < attempts; attempt++) {
    final response = await client.get(uri, headers: _headersFor(StockProvider.commons));
    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      decoded = null;
    }
    if (isCommonsBusyError(decoded, statusCode: response.statusCode)) {
      final info = decoded is Map && decoded['error'] is Map
          ? '${(decoded['error'] as Map)['info'] ?? 'Search is currently too busy. Please try again later.'}'
          : 'Search is currently too busy. Please try again later.';
      lastBusy = StockSearchException('Wikimedia Commons: $info');
      if (attempt < attempts - 1) {
        await Future<void>.delayed(Duration(seconds: 1 << attempt));
        continue;
      }
      throw lastBusy;
    }
    _ensureOk(response, 'Wikimedia Commons');
    if (decoded is Map && decoded['error'] is Map) {
      final info = '${(decoded['error'] as Map)['info'] ?? 'search failed'}';
      throw StockSearchException('Wikimedia Commons: $info');
    }
    return parseCommons(decoded, kind);
  }
  throw lastBusy ?? StockSearchException('Wikimedia Commons: search failed');
}

String _https(String url) => url.startsWith('http://') ? 'https://${url.substring(7)}' : url;

String _extensionFor(String url, StockMediaKind kind) {
  final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
  for (final ext in ['mp4', 'webm', 'ogv', 'jpg', 'jpeg', 'png', 'webp', 'tif', 'tiff']) {
    if (path.endsWith('.$ext')) return ext == 'jpeg' ? 'jpg' : ext;
  }
  return kind == StockMediaKind.video ? 'mp4' : 'jpg';
}

String? _sniffExtension(List<int> bytes) {
  if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
    return 'jpg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'webp';
  }
  if (bytes.length >= 4 &&
      ((bytes[0] == 0x49 && bytes[1] == 0x49 && bytes[2] == 0x2A && bytes[3] == 0x00) ||
          (bytes[0] == 0x4D && bytes[1] == 0x4D && bytes[2] == 0x00 && bytes[3] == 0x2A))) {
    return 'tif';
  }
  return null;
}

Future<String> _convertImageToJpeg(String sourcePath) async {
  final toolchain = await locateToolchain();
  final ffmpeg = toolchain.ffmpegPath;
  if (ffmpeg == null) {
    throw StockSearchException(
      'This image is a TIFF. Install FFmpeg so the app can convert it for preview and export.',
    );
  }
  final outputPath = p.setExtension(sourcePath, '.jpg');
  final result = await Process.run(ffmpeg, [
    '-y',
    '-i',
    sourcePath,
    '-frames:v',
    '1',
    outputPath,
  ]);
  if (result.exitCode != 0 || !File(outputPath).existsSync()) {
    throw StockSearchException('Could not convert the downloaded TIFF image to JPEG.');
  }
  return outputPath;
}

void _ensureOk(http.Response response, String provider) {
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw StockSearchException(
      '$provider request failed (${response.statusCode}). Check the configured key.',
    );
  }
}

List<StockAsset> parseNasa(Object? decoded, StockMediaKind kind) {
  if (decoded is! Map) return const [];
  final items = (decoded['collection'] as Map?)?['items'];
  if (items is! List) return const [];
  return [
    for (final raw in items)
      if (raw is Map) _nasaItem(raw, kind),
  ].where((asset) => asset.id.isNotEmpty).toList();
}

StockAsset _nasaItem(Map raw, StockMediaKind kind) {
  final data = (raw['data'] as List? ?? const []).whereType<Map>();
  final meta = data.isEmpty ? const {} : data.first;
  final links = (raw['links'] as List? ?? const []).whereType<Map>();
  final preview = links.isEmpty ? '' : _https('${links.first['href'] ?? ''}');
  final id = '${meta['nasa_id'] ?? ''}';
  final title = '${meta['title'] ?? id}';
  return StockAsset(
    provider: StockProvider.nasa,
    kind: kind,
    id: id,
    previewUrl: preview,
    downloadUrl: preview,
    pageUrl: 'https://images.nasa.gov/details/$id',
    credit: 'NASA: $title',
  );
}

List<StockAsset> parseCommons(Object? decoded, StockMediaKind kind) {
  if (decoded is! Map) return const [];
  final pages = (decoded['query'] as Map?)?['pages'];
  if (pages is! Map) return const [];
  final ordered = pages.values.whereType<Map>().toList()
    ..sort((a, b) => ((a['index'] as int?) ?? 0).compareTo((b['index'] as int?) ?? 0));
  return [
    for (final page in ordered)
      if ((page['imageinfo'] as List?)?.isNotEmpty ?? false)
        _commonsItem(page, kind),
  ];
}

StockAsset _commonsItem(Map page, StockMediaKind kind) {
  final info = (page['imageinfo'] as List).first as Map;
  final meta = info['extmetadata'] as Map? ?? const {};
  final artist = _stripHtml('${(meta['Artist'] as Map?)?['value'] ?? 'Wikimedia Commons'}');
  final title = '${page['title'] ?? ''}'.replaceFirst('File:', '');
  return StockAsset(
    provider: StockProvider.commons,
    kind: kind,
    id: title,
    previewUrl: '${info['thumburl'] ?? info['url'] ?? ''}',
    downloadUrl: '${info['url'] ?? ''}',
    pageUrl: '${info['descriptionurl'] ?? ''}',
    credit: '$title by $artist on Wikimedia Commons',
    width: info['width'] as int?,
    height: info['height'] as int?,
  );
}

String _stripHtml(String value) {
  return value.replaceAll(RegExp(r'<[^>]+>'), '').trim();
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
