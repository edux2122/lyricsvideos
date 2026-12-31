import 'package:material_ui/material_ui.dart';

import '../state/editor_controller.dart';
import 'editor_page.dart';
import 'path_picker.dart';
import 'settings_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.project.media != null) {
          return EditorPage(controller: controller);
        }
        final toolchain = controller.toolchain;
        final transcription = controller.transcription;
        return Scaffold(
          backgroundColor: const Color(0xFF0B0B10),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lyrics Videos',
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        fontSize: 48,
                        color: Color(0xFFE8C872),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Import a song, identify and edit the lyrics, sync them on a timeline, and export a lyric video.',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 28),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: controller.busy ? null : () => _import(context),
                          icon: const Icon(Icons.library_music_outlined),
                          label: const Text('Import audio or video'),
                        ),
                        OutlinedButton.icon(
                          onPressed: controller.busy ? null : () => _open(context),
                          icon: const Icon(Icons.folder_open),
                          label: const Text('Open project'),
                        ),
                        TextButton(
                          onPressed: controller.busy ? null : () => _importPath(context),
                          child: const Text('Import from path'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SettingsPage(controller: controller),
                              ),
                            );
                          },
                          child: const Text('Provider settings'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    _StatusLine(
                      label: 'FFmpeg',
                      value: toolchain == null
                          ? 'Checking…'
                          : toolchain.ready
                              ? toolchain.ffmpegVersion ?? 'Ready'
                              : 'Not found — install FFmpeg to probe and export',
                    ),
                    _StatusLine(
                      label: 'Local lyrics AI',
                      value: transcription?.message ?? 'Checking…',
                    ),
                    if (controller.error != null) ...[
                      const SizedBox(height: 16),
                      Text(controller.error!, style: const TextStyle(color: Color(0xFFFF8A80))),
                    ],
                    const SizedBox(height: 24),
                    const Text(
                      'You supply the audio. The app does not ship copyrighted songs or lyrics.',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _import(BuildContext context) async {
    final path = await pickMediaPath(context);
    if (path == null) return;
    await controller.importMedia(path);
  }

  Future<void> _importPath(BuildContext context) async {
    final path = await promptForPath(context, title: 'Import audio or video');
    if (path == null) return;
    await controller.importMedia(path);
  }

  Future<void> _open(BuildContext context) async {
    final path = await pickProjectPath(context);
    if (path == null) return;
    await controller.openFrom(path);
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: Color(0xFFE8C872))),
          ),
          Expanded(child: Text(value, style: const TextStyle(color: Colors.white70))),
        ],
      ),
    );
  }
}
