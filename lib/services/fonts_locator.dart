import 'dart:io';

import 'package:path/path.dart' as p;

/// Finds the bundled OFL fonts for FFmpeg/libass.
Future<String> locateFontsDir() async {
  final candidates = <String>[
    p.join(Directory.current.path, 'assets', 'fonts'),
    p.join(p.dirname(Platform.resolvedExecutable), 'data', 'flutter_assets', 'assets', 'fonts'),
    p.join(p.dirname(Platform.resolvedExecutable), 'flutter_assets', 'assets', 'fonts'),
    p.join(Directory.current.path, 'data', 'flutter_assets', 'assets', 'fonts'),
  ];
  for (final candidate in candidates) {
    final dir = Directory(candidate);
    if (await dir.exists()) {
      final fonts = await dir
          .list()
          .where((entity) => entity.path.toLowerCase().endsWith('.ttf'))
          .toList();
      if (fonts.isNotEmpty) {
        return dir.path;
      }
    }
  }
  throw StateError(
    'Bundled fonts were not found. Expected assets/fonts next to the project or inside the Flutter asset bundle.',
  );
}
