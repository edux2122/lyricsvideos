import 'package:flutter_test/flutter_test.dart';
import 'package:lyricsvideos/main.dart';

void main() {
  testWidgets('home screen offers media import', (tester) async {
    await tester.pumpWidget(const LyricsVideosApp(bootstrap: false));
    await tester.pump();
    expect(find.text('Lyrics Videos'), findsOneWidget);
    expect(find.text('Import audio or video'), findsOneWidget);
  });
}
