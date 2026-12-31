import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

Future<String?> pickMediaPath(BuildContext context) {
  return pickExistingPath(
    context,
    dialogTitle: 'Import audio or video',
    allowedExtensions: const [
      'mp3',
      'wav',
      'flac',
      'aac',
      'm4a',
      'ogg',
      'opus',
      'wma',
      'mp4',
      'm4v',
      'mov',
      'mkv',
      'webm',
      'avi',
      'mpeg',
      'mpg',
    ],
  );
}

Future<String?> pickProjectPath(BuildContext context) {
  return pickExistingPath(
    context,
    dialogTitle: 'Open lyric video project',
    allowedExtensions: const ['json'],
  );
}

Future<String?> pickExistingPath(
  BuildContext context, {
  required String dialogTitle,
  required List<String> allowedExtensions,
}) async {
  try {
    final file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    return file?.path;
  } catch (_) {
    final zenity = await _zenityOpen(dialogTitle, allowedExtensions);
    if (zenity != null) {
      return zenity;
    }
    if (!context.mounted) {
      return null;
    }
    return promptForPath(context, title: dialogTitle);
  }
}

Future<String?> pickDirectoryPath(
  BuildContext context, {
  required String dialogTitle,
}) async {
  try {
    final dir = await FilePicker.pickDirectory(dialogTitle: dialogTitle);
    return dir?.toFilePath();
  } catch (_) {
    final zenity = await _zenityDirectory(dialogTitle);
    if (zenity != null) {
      return zenity;
    }
    if (!context.mounted) {
      return null;
    }
    return promptForPath(context, title: dialogTitle, directory: true);
  }
}

Future<String?> promptForPath(
  BuildContext context, {
  required String title,
  bool directory = false,
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (context) => _PathDialog(title: title, directory: directory),
  );
  if (result == null || result.isEmpty) {
    return null;
  }
  return result;
}

class _PathDialog extends StatefulWidget {
  const _PathDialog({required this.title, required this.directory});

  final String title;
  final bool directory;

  @override
  State<_PathDialog> createState() => _PathDialogState();
}

class _PathDialogState extends State<_PathDialog> {
  late final TextEditingController _controller;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_closed) {
      return;
    }
    _closed = true;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: widget.directory ? 'Folder path' : 'File path',
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (_closed) {
              return;
            }
            _closed = true;
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

Future<String?> _zenityOpen(String title, List<String> extensions) async {
  if (!Platform.isLinux) {
    return null;
  }
  final filter = extensions.map((ext) => '*.$ext').join(' ');
  try {
    final result = await Process.run('zenity', [
      '--file-selection',
      '--title=$title',
      '--file-filter=$filter',
    ]);
    if (result.exitCode == 0) {
      final path = (result.stdout as String).trim();
      return path.isEmpty ? null : path;
    }
  } on ProcessException {
    return null;
  }
  return null;
}

Future<String?> _zenityDirectory(String title) async {
  if (!Platform.isLinux) {
    return null;
  }
  try {
    final result = await Process.run('zenity', [
      '--file-selection',
      '--directory',
      '--title=$title',
    ]);
    if (result.exitCode == 0) {
      final path = (result.stdout as String).trim();
      return path.isEmpty ? null : path;
    }
  } on ProcessException {
    return null;
  }
  return null;
}
