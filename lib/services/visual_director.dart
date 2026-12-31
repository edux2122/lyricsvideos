import '../models/lyric_cue.dart';
import '../models/visual_direction.dart';

class VisualSuggestion {
  const VisualSuggestion({
    required this.mood,
    required this.imagery,
    required this.searchQuery,
    required this.templateId,
    required this.lyricFlow,
    required this.note,
  });

  final String mood;
  final List<String> imagery;
  final String searchQuery;
  final String templateId;
  final String lyricFlow;
  final String note;
}

const _moodLexicon = <String, List<String>>{
  'night': ['night', 'moon', 'dark', 'midnight', 'star', 'shadow'],
  'love': ['love', 'heart', 'kiss', 'darling', 'baby', 'forever'],
  'fire': ['fire', 'burn', 'flame', 'heat', 'wild'],
  'rain': ['rain', 'storm', 'tear', 'cry', 'cold'],
  'city': ['city', 'street', 'lights', 'downtown', 'neon'],
  'ocean': ['ocean', 'sea', 'wave', 'tide', 'shore'],
  'hope': ['hope', 'rise', 'light', 'sun', 'morning', 'free'],
  'party': ['dance', 'party', 'club', 'beat', 'move'],
};

VisualSuggestion suggestVisuals(String lyrics) {
  final text = lyrics.toLowerCase();
  final scores = <String, int>{};
  final imagery = <String>[];
  for (final entry in _moodLexicon.entries) {
    var score = 0;
    for (final word in entry.value) {
      if (text.contains(word)) {
        score += 1;
        if (!imagery.contains(word)) {
          imagery.add(word);
        }
      }
    }
    if (score > 0) {
      scores[entry.key] = score;
    }
  }
  final mood = scores.isEmpty
      ? 'neutral'
      : (scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .first
          .key;
  final query = imagery.isEmpty ? mood : imagery.take(3).join(' ');
  final templateId = switch (mood) {
    'night' || 'city' => 'neon_night',
    'love' || 'hope' => 'concert_gold',
    'rain' => 'cinema_credits',
    'party' || 'fire' => 'broadcast_clean',
    _ => 'studio_minimal',
  };
  final lyricFlow = switch (mood) {
    'party' || 'fire' => 'center',
    'rain' || 'night' => 'alternate',
    _ => 'bottom',
  };
  return VisualSuggestion(
    mood: mood,
    imagery: imagery,
    searchQuery: query,
    templateId: templateId,
    lyricFlow: lyricFlow,
    note:
        'Local lyric analysis suggested a $mood treatment. Review and change the mood, search, template, and lyric flow before export.',
  );
}

void applyLyricFlow(List<LyricCue> cues, String flow) {
  for (var i = 0; i < cues.length; i++) {
    cues[i].placement = switch (flow) {
      'top' => LyricPlacement.top,
      'center' => LyricPlacement.center,
      'alternate' => i.isEven ? LyricPlacement.bottom : LyricPlacement.top,
      _ => LyricPlacement.bottom,
    };
  }
}

VisualDirection directionFromSuggestion(VisualSuggestion suggestion) {
  return VisualDirection(
    mood: suggestion.mood,
    imagery: List<String>.from(suggestion.imagery),
    searchQuery: suggestion.searchQuery,
    lyricFlow: suggestion.lyricFlow,
    treatmentNote: suggestion.note,
  );
}
