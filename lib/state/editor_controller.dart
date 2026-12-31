import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../models/app_settings.dart';
import '../models/lyric_cue.dart';
import '../models/media_info.dart';
import '../models/project.dart';
import '../models/stock_asset.dart';
import '../services/export_service.dart';
import '../services/ffmpeg_locator.dart';
import '../services/fonts_locator.dart';
import '../services/lyric_timing.dart';
import '../services/media_probe.dart';
import '../services/project_io.dart';
import '../services/settings_store.dart';
import '../services/stock_search.dart';
import '../services/transcription_service.dart';
import '../services/visual_chat.dart';
import '../services/visual_director.dart';
import '../templates/template_spec.dart';

class EditorController extends ChangeNotifier {
  EditorController() {
    _player.onPositionChanged.listen((position) {
      positionMs = position.inMilliseconds;
      notifyListeners();
    });
    _player.onPlayerComplete.listen((_) {
      playing = false;
      notifyListeners();
    });
    _player.onDurationChanged.listen((duration) {
      if (project.media != null && duration.inMilliseconds > 0) {
        project.media = MediaInfo(
          path: project.media!.path,
          durationMs: duration.inMilliseconds,
          hasVideo: project.media!.hasVideo,
          hasAudio: project.media!.hasAudio,
          width: project.media!.width,
          height: project.media!.height,
          formatName: project.media!.formatName,
          audioCodec: project.media!.audioCodec,
          videoCodec: project.media!.videoCodec,
        );
        notifyListeners();
      }
    });
  }

  final AudioPlayer _player = AudioPlayer();
  LyricProject project = LyricProject(
    id: const Uuid().v4(),
    title: 'Untitled lyric video',
  );

  ToolchainStatus? toolchain;
  TranscriptionAvailability? transcription;
  int positionMs = 0;
  bool playing = false;
  bool busy = false;
  String? status;
  String? error;
  String? selectedCueId;
  int markIndex = 0;
  String? lastExportPath;
  AppSettings settings = const AppSettings();
  List<StockAsset> stockResults = const [];
  StockProvider stockProvider = StockProvider.nasa;
  StockMediaKind stockKind = StockMediaKind.image;
  final List<String> chatLines = <String>[];

  LyricTemplate get template => templateById(project.templateId);
  LyricCue? get activeCue => cueAt(project.cues, positionMs);
  int get durationMs => project.durationMs;

  void dismissError() {
    error = null;
    notifyListeners();
  }

  Future<void> bootstrap() async {
    toolchain = await locateToolchain();
    transcription = await checkTranscription();
    settings = await loadSettings();
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    settings = next;
    await saveSettings(next);
    status = 'Saved provider settings';
    notifyListeners();
  }

  void suggestVisualTreatment() {
    final suggestion = suggestVisuals(project.lyricsText);
    project.visual = directionFromSuggestion(suggestion)
      ..backgroundPath = project.visual.backgroundPath
      ..backgroundKind = project.visual.backgroundKind
      ..backgroundCredit = project.visual.backgroundCredit;
    project.templateId = suggestion.templateId;
    applyLyricFlow(project.cues, suggestion.lyricFlow);
    status = suggestion.note;
    notifyListeners();
  }

  void setVisualMood(String mood) {
    project.visual.mood = mood;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    project.visual.searchQuery = query;
    notifyListeners();
  }

  void setLyricFlow(String flow) {
    project.visual.lyricFlow = flow;
    applyLyricFlow(project.cues, flow);
    status = 'Lyric flow set to $flow';
    notifyListeners();
  }

  void setStockProvider(StockProvider provider) {
    stockProvider = provider;
    stockResults = const [];
    notifyListeners();
  }

  void setStockKind(StockMediaKind kind) {
    stockKind = kind;
    stockResults = const [];
    notifyListeners();
  }

  Future<void> sendVisualPrompt(String prompt) async {
    await _guard(() async {
      status = 'Asking the configured chat model…';
      notifyListeners();
      final plan = await askVisualChat(
        prompt: prompt,
        lyrics: project.lyricsText,
        settings: settings,
      );
      chatLines.add('You: ${prompt.trim()}');
      chatLines.add('Model: ${plan.reply}');
      project.visual.mood = plan.mood;
      project.visual.searchQuery = plan.searchQuery;
      project.visual.lyricFlow = plan.lyricFlow;
      project.visual.treatmentNote = plan.reply;
      project.templateId = plan.templateId;
      applyLyricFlow(project.cues, plan.lyricFlow);
      status = 'Applied the model plan. Review it, then search for a background.';
    });
  }

  Future<void> searchStockMedia() async {
    await _guard(() async {
      status = 'Searching ${stockProvider.name}…';
      notifyListeners();
      stockResults = await searchStock(
        provider: stockProvider,
        query: project.visual.searchQuery,
        settings: settings,
        kind: stockKind,
      );
      status = stockResults.isEmpty
          ? 'No ${stockProvider.name} results for that query'
          : '${stockResults.length} ${stockProvider.name} results';
    });
  }

  Future<void> useStockAsset(StockAsset asset) async {
    await _guard(() async {
      status = 'Downloading ${asset.provider.name} media…';
      notifyListeners();
      final dir = await Directory.systemTemp.createTemp('lyricsvideos_stock_');
      final path = await downloadStockAsset(asset, directory: dir.path);
      project.visual.backgroundPath = path;
      project.visual.backgroundKind =
          asset.kind == StockMediaKind.video ? 'video' : 'image';
      project.visual.backgroundCredit = asset.credit;
      status = 'Using ${asset.credit}';
    });
  }

  void clearBackground() {
    project.visual.backgroundPath = null;
    project.visual.backgroundKind = null;
    project.visual.backgroundCredit = null;
    status = 'Background cleared';
    notifyListeners();
  }

  Future<void> importMedia(String path) async {
    await _guard(() async {
      status = 'Reading media…';
      notifyListeners();
      final info = await probeMedia(path, ffprobePath: toolchain?.ffprobePath);
      if (!info.hasAudio && !info.hasVideo) {
        throw MediaProbeException('That file has no audio or video stream.');
      }
      project.media = info;
      project.title = p.basenameWithoutExtension(path);
      positionMs = 0;
      playing = false;
      await _player.stop();
      if (info.hasAudio) {
        await _player.setSource(DeviceFileSource(path));
      }
      if (project.cues.isNotEmpty && project.lyricsText.isNotEmpty) {
        applyLyricText(project.cues, project.lyricsText, info.durationMs);
      }
      status = 'Imported ${info.fileName}';
    });
  }

  void setLyricsText(String text) {
    project.lyricsText = text;
    notifyListeners();
  }

  void applyLyricsFromEditor() {
    applyLyricText(project.cues, project.lyricsText, durationMs);
    markIndex = 0;
    selectedCueId = project.cues.isEmpty ? null : project.cues.first.id;
    status = '${project.cues.length} lyric lines ready to sync';
    notifyListeners();
  }

  void distributeEvenly() {
    if (project.cues.isEmpty) {
      applyLyricsFromEditor();
    }
    final lines = project.cues.map((cue) => cue.text).toList();
    project.cues = distributeCues(
      lines,
      durationMs: durationMs,
      placement: template.defaultPlacement,
    );
    status = 'Lines spaced across the song';
    notifyListeners();
  }

  Future<void> identifyLyrics() async {
    final media = project.media;
    if (media == null) {
      error = 'Import audio or video before identifying lyrics.';
      notifyListeners();
      return;
    }
    await _guard(() async {
      status = 'Running local transcription…';
      notifyListeners();
      transcription = await checkTranscription();
      if (!(transcription?.ready ?? false)) {
        throw TranscriptionException(transcription?.message ?? 'Local transcription is unavailable.');
      }
      final cues = await transcribeMedia(media.path);
      project.cues = cues;
      project.lyricsText = cues.map((cue) => cue.text).join('\n');
      markIndex = 0;
      final wordCount = cues.fold<int>(0, (sum, cue) => sum + cue.words.length);
      status = wordCount > 0
          ? 'Identified ${cues.length} lines and $wordCount word timestamps'
          : 'Identified ${cues.length} lines with the local model';
    });
  }

  Future<void> togglePlay() async {
    final media = project.media;
    if (media == null || !media.hasAudio) {
      return;
    }
    if (playing) {
      await _player.pause();
      playing = false;
    } else {
      await _player.resume();
      playing = true;
    }
    notifyListeners();
  }

  Future<void> seek(int ms) async {
    positionMs = clampMs(ms, 0, durationMs);
    await _player.seek(Duration(milliseconds: positionMs));
    notifyListeners();
  }

  void selectCue(String id) {
    selectedCueId = id;
    final index = project.cues.indexWhere((cue) => cue.id == id);
    if (index >= 0) {
      markIndex = index;
    }
    notifyListeners();
  }

  void updateCueText(String id, String text) {
    final cue = _cueById(id);
    if (cue == null) return;
    cue.text = text;
    cue.words = [];
    project.lyricsText = project.cues.map((item) => item.text).join('\n');
    notifyListeners();
  }

  void updateCueTimes(String id, {int? startMs, int? endMs}) {
    final cue = _cueById(id);
    if (cue == null) return;
    if (startMs != null) {
      cue.startMs = clampMs(startMs, 0, durationMs);
    }
    if (endMs != null) {
      cue.endMs = clampMs(endMs, 0, durationMs);
    }
    if (cue.endMs <= cue.startMs) {
      cue.endMs = cue.startMs + 200;
    }
    notifyListeners();
  }

  void setCuePlacement(String id, LyricPlacement placement) {
    final cue = _cueById(id);
    if (cue == null) return;
    cue.placement = placement;
    notifyListeners();
  }

  void nudgeSelected(int deltaMs) {
    final cue = selectedCueId == null ? null : _cueById(selectedCueId!);
    if (cue == null) return;
    moveCue(cue, deltaMs, durationMs);
    notifyListeners();
  }

  void markCurrentLine() {
    if (project.cues.isEmpty) return;
    if (markIndex >= project.cues.length) {
      markIndex = project.cues.length - 1;
    }
    markLineStart(project.cues, markIndex, positionMs, durationMs);
    selectedCueId = project.cues[markIndex].id;
    if (markIndex < project.cues.length - 1) {
      markIndex += 1;
    } else {
      project.cues[markIndex].endMs = durationMs;
    }
    status = 'Marked line ${markIndex + (markIndex < project.cues.length - 1 ? 0 : 1)}';
    notifyListeners();
  }

  void setTemplate(String id) {
    project.templateId = id;
    notifyListeners();
  }

  void setExportPreset(String id) {
    project.exportPresetId = id;
    notifyListeners();
  }

  void setResolution(String id) {
    project.resolutionId = id;
    notifyListeners();
  }

  Future<void> saveTo(String path) async {
    await saveProject(project, path);
    status = 'Saved project';
    notifyListeners();
  }

  Future<void> openFrom(String path) async {
    await _guard(() async {
      project = await loadProject(path);
      positionMs = 0;
      playing = false;
      selectedCueId = project.cues.isEmpty ? null : project.cues.first.id;
      if (project.media != null && project.media!.hasAudio) {
        await _player.setSource(DeviceFileSource(project.media!.path));
      }
      status = 'Opened ${project.title}';
    });
  }

  Future<void> exportTo(String outputPath) async {
    final media = project.media;
    if (media == null) {
      error = 'Import audio or video before exporting.';
      notifyListeners();
      return;
    }
    if (project.cues.isEmpty) {
      error = 'Add and time lyrics before exporting.';
      notifyListeners();
      return;
    }
    await _guard(() async {
      status = 'Exporting…';
      notifyListeners();
      final fontsDir = await locateFontsDir();
      final result = await exportLyricVideo(
        ExportRequest(
          media: media,
          cues: project.cues,
          template: template,
          outputPath: outputPath,
          preset: project.exportPreset,
          resolution: project.resolution,
          fontsDir: fontsDir,
          backgroundPath: project.visual.backgroundPath,
          backgroundKind: project.visual.backgroundKind,
        ),
        onProgress: (line) {
          if (line.contains('time=')) {
            status = line;
            notifyListeners();
          }
        },
      );
      lastExportPath = result.outputPath;
      status = 'Exported ${p.basename(result.outputPath)}';
    });
  }

  LyricCue? _cueById(String id) {
    for (final cue in project.cues) {
      if (cue.id == id) return cue;
    }
    return null;
  }

  Future<void> _guard(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } catch (err) {
      error = err.toString();
      status = null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }
}

bool mediaFileExists(String path) => File(path).existsSync();
