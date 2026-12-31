import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/app_settings.dart';

Future<File> settingsFile() async {
  final dir = await getApplicationSupportDirectory();
  return File(p.join(dir.path, 'lyricsvideos_settings.json'));
}

Future<AppSettings> loadSettings({File? file}) async {
  final target = file ?? await settingsFile();
  if (!await target.exists()) {
    return const AppSettings();
  }
  final decoded = jsonDecode(await target.readAsString());
  if (decoded is! Map) {
    return const AppSettings();
  }
  return AppSettings.fromJson(Map<String, Object?>.from(decoded));
}

Future<void> saveSettings(AppSettings settings, {File? file}) async {
  final target = file ?? await settingsFile();
  await target.parent.create(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  await target.writeAsString('${encoder.convert(settings.toJson())}\n');
}
