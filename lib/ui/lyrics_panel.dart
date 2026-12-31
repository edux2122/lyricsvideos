import 'package:material_ui/material_ui.dart';

import '../models/lyric_cue.dart';
import '../services/lyric_timing.dart';
import '../state/editor_controller.dart';

class LyricsPanel extends StatefulWidget {
  const LyricsPanel({super.key, required this.controller});

  final EditorController controller;

  @override
  State<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends State<LyricsPanel> {
  late final TextEditingController _text;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.controller.project.lyricsText);
  }

  @override
  void didUpdateWidget(covariant LyricsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.controller.project.lyricsText;
    if (_text.text != next && widget.controller.project.cues.isNotEmpty) {
      _text.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ColoredBox(
      color: const Color(0xFF14141A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Lyrics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: _text,
              minLines: 6,
              maxLines: 8,
              onChanged: controller.setLyricsText,
              decoration: const InputDecoration(
                hintText: 'Paste your lyrics here, one line per cue.',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: controller.applyLyricsFromEditor,
                  child: const Text('Apply text'),
                ),
                OutlinedButton(
                  onPressed: controller.distributeEvenly,
                  child: const Text('Space evenly'),
                ),
                OutlinedButton(
                  onPressed: controller.busy ? null : controller.identifyLyrics,
                  child: const Text('Identify lyrics'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: controller.project.cues.length,
              itemBuilder: (context, index) {
                final cue = controller.project.cues[index];
                final selected = cue.id == controller.selectedCueId;
                return ListTile(
                  selected: selected,
                  title: Text(cue.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${formatTimestamp(cue.startMs)} → ${formatTimestamp(cue.endMs)}'),
                  onTap: () {
                    controller.selectCue(cue.id);
                    controller.seek(cue.startMs);
                  },
                  trailing: DropdownButton<LyricPlacement>(
                    value: cue.placement,
                    onChanged: (value) {
                      if (value != null) {
                        controller.setCuePlacement(cue.id, value);
                      }
                    },
                    items: const [
                      DropdownMenuItem(value: LyricPlacement.top, child: Text('Top')),
                      DropdownMenuItem(value: LyricPlacement.center, child: Text('Center')),
                      DropdownMenuItem(value: LyricPlacement.bottom, child: Text('Bottom')),
                    ],
                  ),
                );
              },
            ),
          ),
          if (controller.selectedCueId != null) _CueEditor(controller: controller),
        ],
      ),
    );
  }
}

class _CueEditor extends StatelessWidget {
  const _CueEditor({required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    LyricCue? cue;
    for (final item in controller.project.cues) {
      if (item.id == controller.selectedCueId) {
        cue = item;
        break;
      }
    }
    if (cue == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          TextFormField(
            key: ValueKey('${cue.id}-text'),
            initialValue: cue.text,
            decoration: const InputDecoration(labelText: 'Fix line'),
            onChanged: (value) => controller.updateCueText(cue!.id, value),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: ValueKey('${cue.id}-start-${cue.startMs}'),
                  initialValue: formatTimestamp(cue.startMs),
                  decoration: const InputDecoration(labelText: 'Start'),
                  onFieldSubmitted: (value) {
                    final parsed = parseTimestamp(value);
                    if (parsed != null) {
                      controller.updateCueTimes(cue!.id, startMs: parsed);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  key: ValueKey('${cue.id}-end-${cue.endMs}'),
                  initialValue: formatTimestamp(cue.endMs),
                  decoration: const InputDecoration(labelText: 'End'),
                  onFieldSubmitted: (value) {
                    final parsed = parseTimestamp(value);
                    if (parsed != null) {
                      controller.updateCueTimes(cue!.id, endMs: parsed);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
