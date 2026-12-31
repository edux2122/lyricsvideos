import '../models/lyric_cue.dart';

class LyricTemplate {
  const LyricTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.fontFamily,
    required this.assFontName,
    required this.primaryColor,
    required this.outlineColor,
    required this.backgroundColor,
    required this.accentColor,
    required this.defaultPlacement,
    required this.letterbox,
    required this.fontSize,
    required this.outline,
    required this.bold,
  });

  final String id;
  final String name;
  final String description;
  final String fontFamily;
  final String assFontName;
  final int primaryColor;
  final int outlineColor;
  final int backgroundColor;
  final int accentColor;
  final LyricPlacement defaultPlacement;
  final bool letterbox;
  final int fontSize;
  final int outline;
  final bool bold;
}

const lyricTemplates = <LyricTemplate>[
  LyricTemplate(
    id: 'concert_gold',
    name: 'Concert Gold',
    description: 'Letterboxed stage look with warm serif titles.',
    fontFamily: 'Playfair Display',
    assFontName: 'Playfair Display',
    primaryColor: 0xFFE8C872,
    outlineColor: 0xFF1A1208,
    backgroundColor: 0xFF0C0B0A,
    accentColor: 0xFFC9A227,
    defaultPlacement: LyricPlacement.bottom,
    letterbox: true,
    fontSize: 64,
    outline: 3,
    bold: false,
  ),
  LyricTemplate(
    id: 'broadcast_clean',
    name: 'Broadcast Clean',
    description: 'Centered white sans-serif, television lyric plate.',
    fontFamily: 'Montserrat',
    assFontName: 'Montserrat',
    primaryColor: 0xFFF5F5F5,
    outlineColor: 0xFF101014,
    backgroundColor: 0xFF121218,
    accentColor: 0xFF8AB4FF,
    defaultPlacement: LyricPlacement.center,
    letterbox: false,
    fontSize: 58,
    outline: 4,
    bold: true,
  ),
  LyricTemplate(
    id: 'neon_night',
    name: 'Neon Night',
    description: 'Condensed display type with a cyan edge light.',
    fontFamily: 'Bebas Neue',
    assFontName: 'Bebas Neue',
    primaryColor: 0xFF5CE1E6,
    outlineColor: 0xFF041418,
    backgroundColor: 0xFF070910,
    accentColor: 0xFFFF4FD8,
    defaultPlacement: LyricPlacement.center,
    letterbox: false,
    fontSize: 84,
    outline: 3,
    bold: false,
  ),
  LyricTemplate(
    id: 'cinema_credits',
    name: 'Cinema Credits',
    description: 'Cream roman capitals over a dark theatrical field.',
    fontFamily: 'Cinzel',
    assFontName: 'Cinzel',
    primaryColor: 0xFFF3E6C8,
    outlineColor: 0xFF140F0A,
    backgroundColor: 0xFF090807,
    accentColor: 0xFFB08968,
    defaultPlacement: LyricPlacement.bottom,
    letterbox: true,
    fontSize: 52,
    outline: 2,
    bold: false,
  ),
  LyricTemplate(
    id: 'studio_minimal',
    name: 'Studio Minimal',
    description: 'Quiet editorial type for acoustic and vocal tracks.',
    fontFamily: 'Source Sans 3',
    assFontName: 'Source Sans 3',
    primaryColor: 0xFFF2F2F2,
    outlineColor: 0xFF000000,
    backgroundColor: 0xFF161616,
    accentColor: 0xFFD0D0D0,
    defaultPlacement: LyricPlacement.bottom,
    letterbox: false,
    fontSize: 54,
    outline: 2,
    bold: false,
  ),
];

LyricTemplate templateById(String id) {
  return lyricTemplates.firstWhere(
    (template) => template.id == id,
    orElse: () => lyricTemplates.first,
  );
}
