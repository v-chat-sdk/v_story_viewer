import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_story_viewer/v_story_viewer.dart';

const storyHostTestConfig = VStoryConfig(
  enableCaching: false,
  enablePreloading: false,
  hideStatusBar: false,
  showHeader: false,
  showReplyField: false,
  showEmojiButton: false,
);

VStoryGroup textStoryTestGroup(
  String id, {
  int count = 1,
  Duration duration = const Duration(seconds: 3),
}) {
  final now = DateTime.now();
  return VStoryGroup(
    user: VStoryUser(id: id, name: id, imageUrl: 'avatar'),
    stories: List.generate(
      count,
      (index) => VTextStory(
        text: '$id-$index',
        duration: duration,
        createdAt: now.add(Duration(milliseconds: index)),
        isSeen: false,
      ),
    ),
  );
}

VStoryGroup videoStoryTestGroup(String id, {VStoryMusic? music}) {
  return VStoryGroup(
    user: VStoryUser(id: id, name: id, imageUrl: 'avatar'),
    stories: [
      VVideoStory(
        url: 'https://example.com/$id.mp4',
        createdAt: DateTime.now(),
        isSeen: false,
        music: music,
      ),
    ],
  );
}

Future<void> pumpStoryHostFrames(WidgetTester tester, {int frames = 5}) async {
  for (var index = 0; index < frames; index++) {
    // Flush method-channel acknowledgements and async audio ownership cleanup
    // without fast-forwarding the viewer's complete story duration.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

Widget storyHostApp(
  Widget viewer, {
  TextDirection direction = TextDirection.ltr,
}) {
  return MaterialApp(
    builder: (_, child) =>
        Directionality(textDirection: direction, child: child!),
    home: viewer,
  );
}
