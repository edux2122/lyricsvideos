import 'package:material_ui/material_ui.dart';

import '../models/export_preset.dart';
import '../state/editor_controller.dart';
import '../templates/template_spec.dart';

class TemplatePanel extends StatelessWidget {
  const TemplatePanel({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF14141A),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Templates', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text(
            'Original layouts using SIL Open Font License type. No stock footage.',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 12),
          for (final template in lyricTemplates)
            Card(
              color: controller.project.templateId == template.id
                  ? const Color(0xFF2A2618)
                  : const Color(0xFF1C1C24),
              child: ListTile(
                title: Text(template.name),
                subtitle: Text(template.description),
                selected: controller.project.templateId == template.id,
                onTap: () => controller.setTemplate(template.id),
              ),
            ),
          const SizedBox(height: 16),
          const Text('Export', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: controller.project.exportPresetId,
            decoration: const InputDecoration(labelText: 'Format'),
            items: [
              for (final preset in ExportPreset.all)
                DropdownMenuItem(value: preset.id, child: Text(preset.label)),
            ],
            onChanged: (value) {
              if (value != null) controller.setExportPreset(value);
            },
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: controller.project.resolutionId,
            decoration: const InputDecoration(labelText: 'Resolution'),
            items: [
              for (final resolution in ExportResolution.all)
                DropdownMenuItem(value: resolution.id, child: Text(resolution.label)),
            ],
            onChanged: (value) {
              if (value != null) controller.setResolution(value);
            },
          ),
        ],
      ),
    );
  }
}
