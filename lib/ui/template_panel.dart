import 'package:material_ui/material_ui.dart';

import '../models/export_preset.dart';
import '../models/stock_asset.dart';
import '../state/editor_controller.dart';
import '../templates/template_spec.dart';
import 'settings_page.dart';

class TemplatePanel extends StatefulWidget {
  const TemplatePanel({super.key, required this.controller});

  final EditorController controller;

  @override
  State<TemplatePanel> createState() => _TemplatePanelState();
}

class _TemplatePanelState extends State<TemplatePanel> {
  late final TextEditingController _mood;
  late final TextEditingController _query;
  late final TextEditingController _prompt;

  EditorController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _mood = TextEditingController(text: controller.project.visual.mood);
    _query = TextEditingController(text: controller.project.visual.searchQuery);
    _prompt = TextEditingController();
    controller.addListener(_syncFields);
  }

  void _syncFields() {
    if (_mood.text != controller.project.visual.mood &&
        !_mood.selection.isValid) {
      _mood.text = controller.project.visual.mood;
    }
    if (_query.text != controller.project.visual.searchQuery &&
        controller.project.visual.searchQuery.isNotEmpty &&
        !_query.selection.isValid) {
      _query.text = controller.project.visual.searchQuery;
    }
    if (_mood.text != controller.project.visual.mood &&
        controller.project.visual.mood.isNotEmpty &&
        !_mood.selection.isValid) {
      _mood.text = controller.project.visual.mood;
    }
  }

  @override
  void dispose() {
    controller.removeListener(_syncFields);
    _mood.dispose();
    _query.dispose();
    _prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return ColoredBox(
          color: const Color(0xFF14141A),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Templates', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text(
                'Original layouts using SIL Open Font License type. Search NASA or Wikimedia Commons without a key, or add a free Pexels, Pixabay, or Google key.',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: controller.busy
                    ? null
                    : () {
                        controller.suggestVisualTreatment();
                        _mood.text = controller.project.visual.mood;
                        _query.text = controller.project.visual.searchQuery;
                      },
                child: const Text('Suggest visuals from lyrics'),
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(labelText: 'Mood'),
                controller: _mood,
                onChanged: controller.setVisualMood,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey(controller.project.visual.lyricFlow),
                initialValue: controller.project.visual.lyricFlow,
                decoration: const InputDecoration(labelText: 'Lyric flow'),
                items: const [
                  DropdownMenuItem(value: 'bottom', child: Text('Bottom')),
                  DropdownMenuItem(value: 'center', child: Text('Center')),
                  DropdownMenuItem(value: 'top', child: Text('Top')),
                  DropdownMenuItem(value: 'alternate', child: Text('Alternate top and bottom')),
                ],
                onChanged: (value) {
                  if (value != null) controller.setLyricFlow(value);
                },
              ),
              if (controller.project.visual.treatmentNote.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    controller.project.visual.treatmentNote,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 16),
              const Text('Look chat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text(
                'Describe the look. A configured free model applies template, lyric flow, and search. Nothing is invented if no model is configured.',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _prompt,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'What should this song look like?',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: controller.busy
                    ? null
                    : () => controller.sendVisualPrompt(_prompt.text),
                child: const Text('Apply look'),
              ),
              for (final line in controller.chatLines)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(line, style: const TextStyle(fontSize: 12)),
                ),
              const SizedBox(height: 16),
              const Text('Web background', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(labelText: 'Search query'),
                controller: _query,
                onChanged: controller.setSearchQuery,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<StockProvider>(
                key: ValueKey(controller.stockProvider),
                initialValue: controller.stockProvider,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Provider'),
                items: [
                  for (final provider in StockProvider.values)
                    DropdownMenuItem(
                      value: provider,
                      child: Text(
                        provider.needsKey ? '${provider.label} (free key)' : '${provider.label} (no key)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) controller.setStockProvider(value);
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<StockMediaKind>(
                key: ValueKey(controller.stockKind),
                initialValue: controller.stockKind,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Media'),
                items: const [
                  DropdownMenuItem(value: StockMediaKind.image, child: Text('Image')),
                  DropdownMenuItem(value: StockMediaKind.video, child: Text('Video')),
                ],
                onChanged: (value) {
                  if (value != null) controller.setStockKind(value);
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: controller.busy ? null : controller.searchStockMedia,
                      child: const Text('Search'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SettingsPage(controller: controller),
                        ),
                      );
                    },
                    child: const Text('Keys'),
                  ),
                ],
              ),
              if (controller.project.visual.backgroundCredit != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(controller.project.visual.backgroundCredit!),
                  trailing: TextButton(
                    onPressed: controller.clearBackground,
                    child: const Text('Clear'),
                  ),
                ),
              for (final asset in controller.stockResults)
                Card(
                  color: const Color(0xFF1C1C24),
                  child: ListTile(
                    leading: asset.previewUrl.isEmpty
                        ? const Icon(Icons.image_outlined)
                        : Image.network(
                            asset.previewUrl,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                          ),
                    title: Text(asset.credit, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${asset.provider.label} · ${asset.kind.name}'),
                    onTap: controller.busy ? null : () => controller.useStockAsset(asset),
                  ),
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
      },
    );
  }
}
