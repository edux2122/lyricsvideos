import 'package:material_ui/material_ui.dart';

import '../models/lyric_cue.dart';
import '../services/lyric_timing.dart';
import '../state/editor_controller.dart';

class TimelineBar extends StatelessWidget {
  const TimelineBar({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final duration = controller.durationMs <= 0 ? 1 : controller.durationMs;
    return Container(
      height: 132,
      color: const Color(0xFF101014),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: controller.togglePlay,
                icon: Icon(controller.playing ? Icons.pause : Icons.play_arrow),
              ),
              Text(
                '${formatTimestamp(controller.positionMs)} / ${formatTimestamp(controller.durationMs)}',
                style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
              ),
              const SizedBox(width: 12),
              FilledButton.tonal(
                onPressed: controller.markCurrentLine,
                child: const Text('Mark line'),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Nudge left',
                onPressed: () => controller.nudgeSelected(-100),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Nudge right',
                onPressed: () => controller.nudgeSelected(100),
                icon: const Icon(Icons.chevron_right),
              ),
              const Spacer(),
              Text('${controller.project.cues.length} cues'),
            ],
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onTapDown: (details) {
                    final ratio = (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
                    controller.seek((ratio * duration).round());
                  },
                  child: CustomPaint(
                    painter: _TimelinePainter(
                      cues: controller.project.cues,
                      durationMs: duration,
                      positionMs: controller.positionMs,
                      selectedId: controller.selectedCueId,
                    ),
                    child: Stack(
                      children: [
                        for (final cue in controller.project.cues)
                          _CueBlock(
                            cue: cue,
                            durationMs: duration,
                            width: constraints.maxWidth,
                            selected: cue.id == controller.selectedCueId,
                            onSelect: () => controller.selectCue(cue.id),
                            onDrag: (deltaPx) {
                              final deltaMs = ((deltaPx / constraints.maxWidth) * duration).round();
                              controller.selectCue(cue.id);
                              controller.nudgeSelected(deltaMs);
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CueBlock extends StatelessWidget {
  const _CueBlock({
    required this.cue,
    required this.durationMs,
    required this.width,
    required this.selected,
    required this.onSelect,
    required this.onDrag,
  });

  final LyricCue cue;
  final int durationMs;
  final double width;
  final bool selected;
  final VoidCallback onSelect;
  final ValueChanged<double> onDrag;

  @override
  Widget build(BuildContext context) {
    final left = (cue.startMs / durationMs) * width;
    final blockWidth = ((cue.endMs - cue.startMs) / durationMs) * width;
    return Positioned(
      left: left,
      width: blockWidth.clamp(8, width),
      top: 18,
      bottom: 8,
      child: GestureDetector(
        onTap: onSelect,
        onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE8C872) : const Color(0xFF3D4A66),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              cue.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: selected ? Colors.black : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  _TimelinePainter({
    required this.cues,
    required this.durationMs,
    required this.positionMs,
    required this.selectedId,
  });

  final List<LyricCue> cues;
  final int durationMs;
  final int positionMs;
  final String? selectedId;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()..color = const Color(0xFF1C1C24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      track,
    );
    final x = (positionMs / durationMs) * size.width;
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, size.height),
      Paint()
        ..color = const Color(0xFFFF5A5A)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter oldDelegate) => true;
}
