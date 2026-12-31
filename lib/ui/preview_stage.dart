import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/lyric_cue.dart';
import '../templates/template_spec.dart';

class PreviewStage extends StatelessWidget {
  const PreviewStage({
    super.key,
    required this.template,
    required this.cue,
    required this.positionMs,
    required this.durationMs,
    required this.title,
    this.backgroundPath,
  });

  final LyricTemplate template;
  final LyricCue? cue;
  final int positionMs;
  final int durationMs;
  final String title;
  final String? backgroundPath;

  @override
  Widget build(BuildContext context) {
    final path = backgroundPath;
    final lower = path?.toLowerCase() ?? '';
    final hasImage = path != null &&
        path.isNotEmpty &&
        (lower.endsWith('.jpg') ||
            lower.endsWith('.jpeg') ||
            lower.endsWith('.png') ||
            lower.endsWith('.webp')) &&
        File(path).existsSync();
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xFF101018),
                child: Center(
                  child: Text(
                    'This background image could not be previewed.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ),
          CustomPaint(
            painter: _PreviewPainter(
              template: template,
              cue: cue,
              positionMs: positionMs,
              durationMs: durationMs,
              title: title,
              hideBackground: hasImage,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter({
    required this.template,
    required this.cue,
    required this.positionMs,
    required this.durationMs,
    required this.title,
    required this.hideBackground,
  });

  final LyricTemplate template;
  final LyricCue? cue;
  final int positionMs;
  final int durationMs;
  final String title;
  final bool hideBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (!hideBackground) {
      final bg = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(template.backgroundColor),
            Color.lerp(Color(template.backgroundColor), Color(template.accentColor), 0.18)!,
          ],
        ).createShader(rect);
      canvas.drawRect(rect, bg);
    }

    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
      ).createShader(rect);
    canvas.drawRect(rect, vignette);

    if (template.letterbox) {
      final bar = Paint()..color = Colors.black;
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.08), bar);
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.92, size.width, size.height * 0.08),
        bar,
      );
    }

    final accent = Paint()
      ..color = Color(template.accentColor).withValues(alpha: 0.85)
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(size.width * 0.18, size.height * 0.18),
      Offset(size.width * 0.82, size.height * 0.18),
      accent,
    );

    final titlePainter = TextPainter(
      text: TextSpan(
        text: title.toUpperCase(),
        style: TextStyle(
          fontFamily: template.fontFamily,
          fontSize: size.height * 0.035,
          letterSpacing: 3,
          color: Color(template.accentColor).withValues(alpha: 0.8),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.8);
    titlePainter.paint(
      canvas,
      Offset((size.width - titlePainter.width) / 2, size.height * 0.12),
    );

    final placement = cue?.placement ?? template.defaultPlacement;
    final lyricStyle = TextStyle(
      fontFamily: template.fontFamily,
      fontSize: size.height * (template.fontSize / 1080) * 1.6,
      fontWeight: template.bold ? FontWeight.w700 : FontWeight.w500,
      color: Color(template.primaryColor),
      shadows: [
        Shadow(
          color: Color(template.outlineColor),
          blurRadius: 8,
        ),
      ],
    );
    final lyricPainter = TextPainter(
      text: _lyricSpan(cue, lyricStyle, template),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.84);

    final dy = switch (placement) {
      LyricPlacement.top => size.height * 0.22,
      LyricPlacement.center => (size.height - lyricPainter.height) / 2,
      LyricPlacement.bottom => size.height * 0.72 - lyricPainter.height / 2,
    };
    lyricPainter.paint(
      canvas,
      Offset((size.width - lyricPainter.width) / 2, dy),
    );

    if (durationMs > 0) {
      final progress = (positionMs / durationMs).clamp(0.0, 1.0);
      final barY = size.height * 0.90;
      canvas.drawRRect(
        RRect.fromLTRBR(
          size.width * 0.12,
          barY,
          size.width * 0.88,
          barY + 3,
          const Radius.circular(2),
        ),
        Paint()..color = Colors.white24,
      );
      canvas.drawRRect(
        RRect.fromLTRBR(
          size.width * 0.12,
          barY,
          size.width * 0.12 + size.width * 0.76 * progress,
          barY + 3,
          const Radius.circular(2),
        ),
        Paint()..color = Color(template.accentColor),
      );
    }
  }

  TextSpan _lyricSpan(LyricCue? cue, TextStyle style, LyricTemplate template) {
    if (cue == null) {
      return TextSpan(text: 'Import a song and add lyrics', style: style);
    }
    if (cue.words.isEmpty) {
      return TextSpan(text: cue.text, style: style);
    }
    return TextSpan(
      children: [
        for (var i = 0; i < cue.words.length; i++)
          TextSpan(
            text: i == 0 ? cue.words[i].text : ' ${cue.words[i].text}',
            style: style.copyWith(
              color: cue.words[i].contains(positionMs) ||
                      positionMs >= cue.words[i].endMs
                  ? Color(template.accentColor)
                  : Color(template.primaryColor).withValues(alpha: 0.55),
            ),
          ),
      ],
    );
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter oldDelegate) {
    return oldDelegate.cue?.id != cue?.id ||
        oldDelegate.cue?.text != cue?.text ||
        oldDelegate.positionMs != positionMs ||
        oldDelegate.template.id != template.id ||
        oldDelegate.title != title ||
        oldDelegate.hideBackground != hideBackground;
  }
}
