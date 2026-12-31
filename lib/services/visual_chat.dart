import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_settings.dart';
import '../templates/template_spec.dart';

class VisualChatException implements Exception {
  VisualChatException(this.message);
  final String message;
  @override
  String toString() => message;
}

class VisualChatPlan {
  const VisualChatPlan({
    required this.reply,
    required this.mood,
    required this.templateId,
    required this.lyricFlow,
    required this.searchQuery,
  });

  final String reply;
  final String mood;
  final String templateId;
  final String lyricFlow;
  final String searchQuery;
}

const _flows = {'bottom', 'center', 'top', 'alternate'};

Future<VisualChatPlan> askVisualChat({
  required String prompt,
  required String lyrics,
  required AppSettings settings,
  http.Client? client,
}) async {
  final text = prompt.trim();
  if (text.isEmpty) {
    throw VisualChatException('Describe how the song should look.');
  }
  if (!settings.hasChat) {
    throw VisualChatException(
      'No chat model is configured. Set a free local provider URL and model in Settings. See docs/PROVIDERS.md.',
    );
  }
  final httpClient = client ?? http.Client();
  try {
    final base = settings.chatBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/v1/chat/completions');
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (settings.chatApiKey.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${settings.chatApiKey.trim()}';
    }
    final response = await httpClient.post(
      uri,
      headers: headers,
      body: jsonEncode({
        'model': settings.chatModel.trim(),
        'temperature': 0.2,
        'messages': [
          {
            'role': 'system',
            'content':
                'You direct lyric-video visuals. Reply with one JSON object and nothing else, using keys reply, mood, templateId, lyricFlow, searchQuery. reply is one short sentence. mood is one or two words. templateId must be exactly one of: ${lyricTemplates.map((item) => item.id).join(', ')}. lyricFlow must be exactly one of: bottom, center, top, alternate. lyricFlow is lyric placement, not lyric text. searchQuery is a short image or video search. Do not invent lyrics.',
          },
          {
            'role': 'user',
            'content': 'Look: $text\nLyrics:\n$lyrics',
          },
        ],
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw VisualChatException(
        'Chat provider failed (${response.statusCode}). Check the configured URL and model.',
      );
    }
    return parseVisualChatResponse(response.body);
  } on VisualChatException {
    rethrow;
  } catch (error) {
    throw VisualChatException('Chat provider could not be reached: $error');
  } finally {
    if (client == null) {
      httpClient.close();
    }
  }
}

VisualChatPlan parseVisualChatResponse(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map) {
    throw VisualChatException('The chat provider returned an unreadable reply.');
  }
  final choices = decoded['choices'];
  String content = '';
  if (choices is List && choices.isNotEmpty && choices.first is Map) {
    final message = (choices.first as Map)['message'];
    if (message is Map) {
      content = '${message['content'] ?? ''}';
    }
  }
  if (content.trim().isEmpty) {
    throw VisualChatException('The chat provider returned an empty reply.');
  }
  final jsonText = _extractJson(content);
  final plan = jsonDecode(jsonText);
  if (plan is! Map) {
    throw VisualChatException('The chat provider did not return a visual plan.');
  }
  final templateId = '${plan['templateId'] ?? ''}';
  final lyricFlow = '${plan['lyricFlow'] ?? ''}';
  if (!lyricTemplates.any((item) => item.id == templateId)) {
    throw VisualChatException('The chat provider suggested an unknown template.');
  }
  if (!_flows.contains(lyricFlow)) {
    throw VisualChatException('The chat provider suggested an unknown lyric flow.');
  }
  final searchQuery = '${plan['searchQuery'] ?? ''}'.trim();
  if (searchQuery.isEmpty) {
    throw VisualChatException('The chat provider did not suggest a search query.');
  }
  return VisualChatPlan(
    reply: '${plan['reply'] ?? content}'.trim(),
    mood: '${plan['mood'] ?? ''}'.trim(),
    templateId: templateId,
    lyricFlow: lyricFlow,
    searchQuery: searchQuery,
  );
}

String _extractJson(String content) {
  final start = content.indexOf('{');
  final end = content.lastIndexOf('}');
  if (start < 0 || end <= start) {
    throw VisualChatException('The chat provider did not return JSON.');
  }
  return content.substring(start, end + 1);
}
