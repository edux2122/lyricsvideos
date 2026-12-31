import 'dart:convert';
import 'dart:io';

import '../models/project.dart';

Future<void> saveProject(LyricProject project, String path) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  await file.writeAsString('${encoder.convert(project.toJson())}\n');
}

Future<LyricProject> loadProject(String path) async {
  final raw = await File(path).readAsString();
  final decoded = jsonDecode(raw);
  if (decoded is! Map) {
    throw const FormatException('Project file is not a JSON object.');
  }
  return LyricProject.fromJson(Map<String, Object?>.from(decoded));
}
