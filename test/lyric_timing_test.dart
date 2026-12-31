import 'package:flutter_test/flutter_test.dart';
import 'package:lyricsvideos/services/ass_writer.dart';
import 'package:lyricsvideos/services/lyric_timing.dart';
import 'package:lyricsvideos/services/transcription_service.dart';
import 'package:lyricsvideos/templates/template_spec.dart';

void main() {
  test('splits lyric lines and drops blanks', () {
    expect(splitLyricLines('Hello\n\nWorld\n'), ['Hello', 'World']);
  });

  test('spaces cues across the song duration', () {
    final cues = cuesFromText('One\nTwo\nThree', durationMs: 9000);
    expect(cues, hasLength(3));
    expect(cues.first.startMs, 0);
    expect(cues.last.endMs, 9000);
    expect(cues[1].startMs, cues[0].endMs);
  });

  test('marks a line start and closes the previous cue', () {
    final cues = cuesFromText('One\nTwo', durationMs: 8000);
    markLineStart(cues, 0, 500, 8000);
    markLineStart(cues, 1, 3200, 8000);
    expect(cues[0].startMs, 500);
    expect(cues[0].endMs, 3200);
    expect(cues[1].startMs, 3200);
  });

  test('writes ASS with template font and escaped text', () {
    final cues = cuesFromText('Hold {the} line', durationMs: 4000);
    final ass = writeAss(
      cues: cues,
      template: templateById('concert_gold'),
      width: 1920,
      height: 1080,
    );
    expect(ass, contains('Playfair Display'));
    expect(ass, contains(r'Hold \{the\} line'));
    expect(ass, contains('Dialogue:'));
  });

  test('parses whisper.cpp JSON without inventing text', () {
    const json = '''
    {
      "transcription": [
        {"offsets": {"from": 0, "to": 1200}, "text": " First line"},
        {"offsets": {"from": 1200, "to": 2500}, "text": " Second line"}
      ]
    }
    ''';
    final cues = parseWhisperCppJson(json);
    expect(cues.map((cue) => cue.text), ['First line', 'Second line']);
    expect(cues.first.endMs, 1200);
  });

  test('parses OpenAI Whisper JSON segments', () {
    const json = '''
    {
      "segments": [
        {"start": 0.5, "end": 1.75, "text": " Sung words"}
      ]
    }
    ''';
    final cues = parseOpenAiWhisperJson(json);
    expect(cues.single.text, 'Sung words');
    expect(cues.single.startMs, 500);
    expect(cues.single.endMs, 1750);
  });

  test('parses word timestamps and writes karaoke ASS', () {
    const json = '''
    {
      "segments": [
        {
          "start": 0.0,
          "end": 1.2,
          "text": "Hold the note",
          "words": [
            {"word": "Hold", "start": 0.0, "end": 0.4},
            {"word": "the", "start": 0.4, "end": 0.7},
            {"word": "note", "start": 0.7, "end": 1.2}
          ]
        }
      ]
    }
    ''';
    final cues = parseOpenAiWhisperJson(json);
    expect(cues.single.words.map((word) => word.text), ['Hold', 'the', 'note']);
    expect(cues.single.words[1].startMs, 400);
    final ass = writeAss(
      cues: cues,
      template: templateById('neon_night'),
      width: 1280,
      height: 720,
    );
    expect(ass, contains(r'{\k40}Hold'));
    expect(ass, contains(r'{\k30}the'));
  });
}
