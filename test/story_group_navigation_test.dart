import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_story_viewer/src/transitions/cube_page_view.dart';
import 'package:v_story_viewer/v_story_viewer.dart';

import 'support/story_host_test_support.dart';
import 'support/story_native_audio_probe.dart';

void main() {
  setUp(() => StoryNativeAudioProbe().install());

  for (final (width, direction) in [
    (390.0, TextDirection.ltr),
    (1280.0, TextDirection.ltr),
    (390.0, TextDirection.rtl),
  ]) {
    testWidgets(
      'instant navigation covers swipe, taps, keys, and automatic advance at $width $direction',
      (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var pauses = 0;
        var resumes = 0;
        await tester.pumpWidget(
          storyHostApp(
            VStoryViewer(
              storyGroups: [
                textStoryTestGroup('first'),
                textStoryTestGroup('second'),
              ],
              closeRouteOnDismiss: false,
              config: storyHostTestConfig.copyWith(
                enableGroupTransitions: false,
              ),
              onPause: (_, _) => pauses++,
              onResume: (_, _) => resumes++,
            ),
            direction: direction,
          ),
        );
        await pumpStoryHostFrames(tester);
        final page = tester.widget<PageView>(find.byType(PageView)).controller!;
        final sign = direction == TextDirection.ltr ? -1 : 1;
        final start = Offset(width * (sign < 0 ? .85 : .15), 250);
        final cancelled = await tester.startGesture(start);
        await cancelled.moveBy(Offset(sign * 24.0, 0));
        await tester.pump();
        await cancelled.moveBy(
          Offset(sign * 10.0, 0),
          timeStamp: const Duration(milliseconds: 200),
        );
        await cancelled.up(timeStamp: const Duration(milliseconds: 800));
        await tester.pump();
        expect(page.page, 0);
        expect(pauses, greaterThanOrEqualTo(1));
        expect(resumes, greaterThanOrEqualTo(1));

        final gesture = await tester.startGesture(start);
        await gesture.moveBy(Offset(sign * 24.0, 0));
        await tester.pump();
        await gesture.moveBy(
          Offset(sign * width * .65, 0),
          timeStamp: const Duration(milliseconds: 200),
        );
        await tester.pump(const Duration(milliseconds: 16));
        expect(page.page, 0);
        await tester.pump(const Duration(milliseconds: 100));
        expect(page.page, 0);
        await gesture.up();
        await tester.pump();
        expect(page.page, 1);
        expect(page.position.isScrollingNotifier.value, isFalse);
        await pumpStoryHostFrames(tester);
        expect(find.text('second-0'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        expect(page.page, 0);
        expect(page.position.isScrollingNotifier.value, isFalse);
        await pumpStoryHostFrames(tester);
        final tapX = direction == TextDirection.ltr ? .75 : .25;
        await tester.tapAt(Offset(width * tapX, 250));
        await tester.pump();
        expect(page.page, 1);
        expect(page.position.isScrollingNotifier.value, isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await pumpStoryHostFrames(tester);
        expect(page.page, 0);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump();
        expect(page.page, 1);
        expect(page.position.isScrollingNotifier.value, isFalse);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('disabling cube retains an ordinary animated page slide', (
    tester,
  ) async {
    final controller = PageController();
    await tester.pumpWidget(
      MaterialApp(
        home: CubePageView(
          controller: controller,
          itemCount: 2,
          enableCubeTransition: false,
          itemBuilder: (_, index) =>
              ColoredBox(color: index == 0 ? Colors.red : Colors.blue),
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(650, 250));
    await gesture.moveBy(const Offset(-24, 0));
    await gesture.moveBy(
      const Offset(-300, 0),
      timeStamp: const Duration(milliseconds: 200),
    );
    await tester.pump();
    expect(controller.page, greaterThan(0));
    expect(controller.page, lessThan(1));
    expect(
      tester
          .widgetList<Transform>(find.byType(Transform))
          .where((widget) => widget.transform.entry(3, 2) == 0.001),
      isEmpty,
    );
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('instant cancelled and boundary drags balance their callbacks', (
    tester,
  ) async {
    final controller = PageController();
    var starts = 0;
    var ends = 0;
    var cancels = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CubePageView(
          controller: controller,
          itemCount: 2,
          animateTransitions: false,
          onDragStart: () => starts++,
          onDragEnd: () => ends++,
          onDragCancel: () => cancels++,
          itemBuilder: (_, _) => const ColoredBox(color: Colors.black),
        ),
      ),
    );
    final cancelled = await tester.startGesture(const Offset(650, 250));
    await cancelled.moveBy(const Offset(-50, 0));
    await tester.pump();
    await cancelled.cancel();
    await tester.pump();
    expect(controller.page, 0);
    final boundary = await tester.startGesture(const Offset(100, 250));
    await boundary.moveBy(const Offset(24, 0));
    await boundary.moveBy(
      const Offset(200, 0),
      timeStamp: const Duration(milliseconds: 200),
    );
    await boundary.up();
    await tester.pump();
    expect(controller.page, 0);
    expect(starts, 2);
    expect(ends, 0);
    expect(cancels, 2);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
