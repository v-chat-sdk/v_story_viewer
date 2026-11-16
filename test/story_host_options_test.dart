import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_story_viewer/v_story_viewer.dart';

import 'support/story_host_test_support.dart';
import 'support/story_native_audio_probe.dart';

void main() {
  setUp(() => StoryNativeAudioProbe().install());

  test('transition options are available in all presets and copyWith', () {
    const defaults = [
      VStoryConfig(),
      VStoryConfig.forOwner(),
      VStoryConfig.forViewer(),
      VStoryConfig.minimal(),
    ];
    const changed = [
      VStoryConfig(enableCubeTransition: false, enableGroupTransitions: false),
      VStoryConfig.forOwner(
        enableCubeTransition: false,
        enableGroupTransitions: false,
      ),
      VStoryConfig.forViewer(
        enableCubeTransition: false,
        enableGroupTransitions: false,
      ),
      VStoryConfig.minimal(
        enableCubeTransition: false,
        enableGroupTransitions: false,
      ),
    ];
    for (var index = 0; index < defaults.length; index++) {
      expect(defaults[index].enableCubeTransition, isTrue);
      expect(defaults[index].enableGroupTransitions, isTrue);
      expect(changed[index].enableCubeTransition, isFalse);
      expect(changed[index].enableGroupTransitions, isFalse);
      final copy = changed[index].copyWith(
        defaultDuration: const Duration(seconds: 7),
      );
      expect(copy.enableCubeTransition, isFalse);
      expect(copy.enableGroupTransitions, isFalse);
      expect(
        copy
            .copyWith(enableCubeTransition: true, enableGroupTransitions: true)
            .enableGroupTransitions,
        isTrue,
      );
    }
  });

  test('controller selects an initial item in the selected group', () {
    final groups = [
      textStoryTestGroup('first', count: 2),
      textStoryTestGroup('second', count: 3),
    ];
    final controller = StoryController(
      storyGroups: groups,
      initialGroupIndex: 1,
      initialItemIndex: 2,
    );
    addTearDown(controller.dispose);
    expect(controller.currentGroupIndex, 1);
    expect(controller.currentItemIndex, 2);
    expect((controller.currentItem as VTextStory).text, 'second-2');
  });

  test('controller rejects invalid initial indices', () {
    final groups = [textStoryTestGroup('first', count: 2)];
    expect(() => StoryController(storyGroups: []), throwsArgumentError);
    expect(
      () => StoryController(storyGroups: groups, initialGroupIndex: -1),
      throwsRangeError,
    );
    expect(
      () => StoryController(storyGroups: groups, initialGroupIndex: 1),
      throwsRangeError,
    );
    expect(
      () => StoryController(storyGroups: groups, initialItemIndex: -1),
      throwsRangeError,
    );
    expect(
      () => StoryController(storyGroups: groups, initialItemIndex: 2),
      throwsRangeError,
    );
  });

  testWidgets('viewer forwards the initial item selection', (tester) async {
    await tester.pumpWidget(
      storyHostApp(
        VStoryViewer(
          storyGroups: [textStoryTestGroup('first', count: 3)],
          initialItemIndex: 1,
          closeRouteOnDismiss: false,
          config: storyHostTestConfig,
        ),
      ),
    );
    await pumpStoryHostFrames(tester);
    expect(find.text('first-1'), findsOneWidget);
    expect(find.text('first-0'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'host-owned dismissal calls onClose once without popping the route',
    (tester) async {
      final navigation = GlobalKey<NavigatorState>();
      var closes = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigation,
          home: const Scaffold(body: Text('host-route')),
        ),
      );
      navigation.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => VStoryViewer(
            storyGroups: [textStoryTestGroup('first')],
            closeRouteOnDismiss: false,
            config: storyHostTestConfig,
            onClose: (_, _) => closes++,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await pumpStoryHostFrames(tester);
      expect(navigation.currentState!.canPop(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(closes, 1);
      expect(navigation.currentState!.canPop(), isTrue);
      expect(find.byType(VStoryViewer), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(seconds: 10));
      expect(closes, 1);
      expect(navigation.currentState!.canPop(), isTrue);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('default dismissal still pops the viewer route', (tester) async {
    final navigation = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigation,
        home: const Scaffold(body: Text('host-route')),
      ),
    );
    navigation.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => VStoryViewer(
          storyGroups: [textStoryTestGroup('first')],
          config: storyHostTestConfig,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpStoryHostFrames(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(navigation.currentState!.canPop(), isFalse);
    expect(find.text('host-route'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
