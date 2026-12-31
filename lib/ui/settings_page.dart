import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../state/editor_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.controller});

  final EditorController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _pexels;
  late final TextEditingController _pixabay;
  late final TextEditingController _googleKey;
  late final TextEditingController _googleCx;
  late final TextEditingController _chatUrl;
  late final TextEditingController _chatModel;
  late final TextEditingController _chatKey;

  @override
  void initState() {
    super.initState();
    final settings = widget.controller.settings;
    _pexels = TextEditingController(text: settings.pexelsApiKey);
    _pixabay = TextEditingController(text: settings.pixabayApiKey);
    _googleKey = TextEditingController(text: settings.googleApiKey);
    _googleCx = TextEditingController(text: settings.googleSearchEngineId);
    _chatUrl = TextEditingController(text: settings.chatBaseUrl);
    _chatModel = TextEditingController(text: settings.chatModel);
    _chatKey = TextEditingController(text: settings.chatApiKey);
  }

  @override
  void dispose() {
    _pexels.dispose();
    _pixabay.dispose();
    _googleKey.dispose();
    _googleCx.dispose();
    _chatUrl.dispose();
    _chatModel.dispose();
    _chatKey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B10),
      appBar: AppBar(title: const Text('Provider settings')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Keys stay empty until you add your own free keys. Nothing is bundled. See docs/PROVIDERS.md.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pexels,
            decoration: const InputDecoration(labelText: 'Pexels API key'),
            obscureText: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pixabay,
            decoration: const InputDecoration(labelText: 'Pixabay API key'),
            obscureText: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _googleKey,
            decoration: const InputDecoration(labelText: 'Google Custom Search API key'),
            obscureText: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _googleCx,
            decoration: const InputDecoration(labelText: 'Google search engine ID'),
          ),
          const SizedBox(height: 20),
          const Text('Chat model. Leave empty until you run a free local provider such as Ollama.'),
          const SizedBox(height: 12),
          TextField(
            controller: _chatUrl,
            decoration: const InputDecoration(
              labelText: 'Chat base URL',
              hintText: 'http://127.0.0.1:11434',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _chatModel,
            decoration: const InputDecoration(
              labelText: 'Chat model',
              hintText: 'qwen2.5:1.5b',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _chatKey,
            decoration: const InputDecoration(labelText: 'Chat API key (optional)'),
            obscureText: true,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () async {
              await widget.controller.updateSettings(
                AppSettings(
                  pexelsApiKey: _pexels.text.trim(),
                  pixabayApiKey: _pixabay.text.trim(),
                  googleApiKey: _googleKey.text.trim(),
                  googleSearchEngineId: _googleCx.text.trim(),
                  chatBaseUrl: _chatUrl.text.trim(),
                  chatModel: _chatModel.text.trim(),
                  chatApiKey: _chatKey.text.trim(),
                ),
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save settings'),
          ),
        ],
      ),
    );
  }
}
