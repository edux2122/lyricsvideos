import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../state/editor_controller.dart';
import 'lyrics_panel.dart';
import 'path_picker.dart';
import 'preview_stage.dart';
import 'settings_page.dart';
import 'template_panel.dart';
import 'timeline_bar.dart';

class EditorPage extends StatelessWidget {
  const EditorPage({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF0B0B10),
          appBar: AppBar(
            title: Text(controller.project.title),
            actions: [
              IconButton(
                tooltip: 'Provider settings',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SettingsPage(controller: controller),
                    ),
                  );
                },
                icon: const Icon(Icons.settings_outlined),
              ),
              IconButton(
                tooltip: 'Save project',
                onPressed: controller.busy ? null : () => _save(context),
                icon: const Icon(Icons.save_outlined),
              ),
              IconButton(
                tooltip: 'Export video',
                onPressed: controller.busy ? null : () => _export(context),
                icon: const Icon(Icons.movie_creation_outlined),
              ),
            ],
          ),
          body: Column(
            children: [
              if (controller.error != null)
                MaterialBanner(
                  content: Text(controller.error!),
                  actions: [
                    TextButton(
                      onPressed: controller.dismissError,
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
              if (controller.status != null)
                LinearProgressIndicator(
                  minHeight: 2,
                  value: controller.busy ? null : 1,
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 1100;
                    final preview = Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: PreviewStage(
                                template: controller.template,
                                cue: controller.activeCue,
                                positionMs: controller.positionMs,
                                durationMs: controller.durationMs,
                                title: controller.project.title,
                                backgroundPath: controller.project.visual.backgroundPath,
                              ),
                            ),
                          ),
                          if (controller.status != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                controller.status!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    );
                    if (!wide) {
                      return Column(
                        children: [
                          SizedBox(height: 220, child: preview),
                          Expanded(child: LyricsPanel(controller: controller)),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        SizedBox(width: 340, child: LyricsPanel(controller: controller)),
                        Expanded(child: preview),
                        SizedBox(width: 300, child: TemplatePanel(controller: controller)),
                      ],
                    );
                  },
                ),
              ),
              TimelineBar(controller: controller),
            ],
          ),
        );
      },
    );
  }

  Future<void> _save(BuildContext context) async {
    final dir = await pickDirectoryPath(context, dialogTitle: 'Save project folder');
    if (dir == null) return;
    final path = p.join(dir, '${controller.project.title}.lvproj.json');
    await controller.saveTo(path);
  }

  Future<void> _export(BuildContext context) async {
    final dir = await pickDirectoryPath(context, dialogTitle: 'Choose export folder');
    if (dir == null) return;
    final preset = controller.project.exportPreset;
    final path = p.join(
      dir,
      '${controller.project.title}.${preset.extension}',
    );
    await controller.exportTo(path);
    if (context.mounted && controller.lastExportPath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Wrote ${controller.lastExportPath}')),
      );
    }
  }
}
