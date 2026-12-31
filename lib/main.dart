import 'package:material_ui/material_ui.dart';

import 'state/editor_controller.dart';
import 'ui/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LyricsVideosApp());
}

class LyricsVideosApp extends StatefulWidget {
  const LyricsVideosApp({super.key, this.bootstrap = true});

  final bool bootstrap;

  @override
  State<LyricsVideosApp> createState() => _LyricsVideosAppState();
}

class _LyricsVideosAppState extends State<LyricsVideosApp> {
  late final EditorController controller;

  @override
  void initState() {
    super.initState();
    controller = EditorController();
    if (widget.bootstrap) {
      controller.bootstrap();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lyrics Videos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE8C872),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Source Sans 3',
      ),
      home: HomePage(controller: controller),
    );
  }
}
