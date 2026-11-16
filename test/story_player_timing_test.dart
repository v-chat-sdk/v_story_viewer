import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_story_viewer/v_story_viewer.dart';

import 'support/player_timed_video_probe.dart';
import 'support/story_host_test_support.dart';
import 'support/story_native_audio_probe.dart';

void main() {
  late StoryNativeAudioProbe audio;
  setUp(() async {
    audio = StoryNativeAudioProbe();
    await audio.install();
  });

  testWidgets(
    'actual player progress owns the progress bar and automatic advance',
    (tester) async {
      final probe = PlayerTimedVideoProbe();
      final progress = <double>[];
      var viewed = 0;
      final group = VStoryGroup(
        user: const VStoryUser(id: 'first', name: 'first', imageUrl: 'avatar'),
        stories: [
          ...videoStoryTestGroup('video').stories,
          ...textStoryTestGroup('following').stories,
        ],
      );
      await tester.pumpWidget(
        storyHostApp(
          VStoryViewer(
            storyGroups: [group],
            closeRouteOnDismiss: false,
            playerTimedVideoBuilder: probe.build,
            config: storyHostTestConfig.copyWith(
              progressBuilder: (_, _, index, value) =>
                  Text('progress:$index:${value.toStringAsFixed(2)}'),
            ),
            onProgress: (_, _, value) => progress.add(value),
            onStoryViewed: (_, _) => viewed++,
          ),
        ),
      );
      final report = probe.current!.progress;
      probe.current!.loaded(const Duration(seconds: 2));
      await pumpStoryHostFrames(tester);
      expect(probe.current!.paused, isFalse);
      await tester.pump(const Duration(seconds: 10));
      expect(viewed, 0);
      expect(find.text('following-0'), findsNothing);
      expect(find.text('progress:0:0.00'), findsOneWidget);
      report(.25);
      await tester.pump();
      expect(find.text('progress:0:0.25'), findsOneWidget);
      expect(progress.last, .25);
      report(1);
      report(1);
      await pumpStoryHostFrames(tester);
      expect(viewed, 1);
      expect(find.text('following-0'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'pause, invalid values, and stale session callbacks cannot advance playback',
    (tester) async {
      final probe = PlayerTimedVideoProbe();
      final progress = <double>[];
      var viewed = 0;
      var errors = 0;
      await tester.pumpWidget(
        storyHostApp(
          VStoryViewer(
            storyGroups: [
              videoStoryTestGroup('first'),
              videoStoryTestGroup('second'),
            ],
            closeRouteOnDismiss: false,
            playerTimedVideoBuilder: probe.build,
            config: storyHostTestConfig.copyWith(enableGroupTransitions: false),
            onProgress: (_, _, value) => progress.add(value),
            onStoryViewed: (_, _) => viewed++,
            onError: (_, _, _) => errors++,
          ),
        ),
      );
      final first = probe.current!;
      first.loaded(const Duration(seconds: 10));
      await pumpStoryHostFrames(tester);
      first.progress(double.nan);
      first.progress(double.infinity);
      first.progress(double.negativeInfinity);
      expect(progress, isEmpty);
      first.progress(-.2);
      expect(progress.last, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(probe.current!.paused, isTrue);
      final count = progress.length;
      first.progress(1);
      await tester.pump(const Duration(seconds: 2));
      expect(progress.length, count);
      expect(viewed, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(probe.current!.paused, isFalse);
      first.progress(1.2);
      await pumpStoryHostFrames(tester);
      expect(viewed, 1);
      expect(progress.last, 1);
      final second = probe.current!;
      expect(second.story.url, contains('second'));
      second.loaded(const Duration(seconds: 8));
      await pumpStoryHostFrames(tester);
      final progressBeforeStale = progress.length;
      first.progress(1);
      first.loaded(const Duration(seconds: 1));
      first.error(const VStoryNetworkError(message: 'stale error'));
      await tester.pump();
      expect(viewed, 1);
      expect(errors, 0);
      expect(progress.length, progressBeforeStale);
      expect(
        progress.every((value) => value.isFinite && value >= 0 && value <= 1),
        isTrue,
      );
      second.progress(.4);
      expect(progress.last, .4);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'terminal player completion and host dismissal are reported once',
    (tester) async {
      final probe = PlayerTimedVideoProbe();
      var viewed = 0;
      var completed = 0;
      var closed = 0;
      var reentered = false;
      await tester.pumpWidget(
        storyHostApp(
          VStoryViewer(
            storyGroups: [videoStoryTestGroup('first')],
            closeRouteOnDismiss: false,
            playerTimedVideoBuilder: probe.build,
            config: storyHostTestConfig,
            onProgress: (_, _, value) {
              if (value == 1 && !reentered) {
                reentered = true;
                probe.current!.progress(1);
              }
            },
            onStoryViewed: (_, _) => viewed++,
            onComplete: (_, _) => completed++,
            onClose: (_, _) => closed++,
          ),
        ),
      );
      final report = probe.current!.progress;
      probe.current!.loaded(const Duration(seconds: 1));
      await pumpStoryHostFrames(tester);
      report(1);
      report(1);
      await tester.pump();
      expect(viewed, 1);
      expect(completed, 1);
      expect(closed, 1);
      expect(find.byType(VStoryViewer), findsOneWidget);
      expect(probe.current!.paused, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(seconds: 3));
      expect(closed, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'background music uses trimmed player elapsed time rather than its duration timer',
    (tester) async {
      final probe = PlayerTimedVideoProbe();
      final music = VStoryMusic(
        source: VPlatformFile.fromUrl(
          networkUrl: 'https://example.com/music.mp3',
        ),
        clipStart: const Duration(seconds: 2),
        clipEnd: const Duration(seconds: 6),
        durationPolicy: VStoryMusicDurationPolicy.matchMusicClip,
      );
      await tester.pumpWidget(
        storyHostApp(
          VStoryViewer(
            storyGroups: [videoStoryTestGroup('first', music: music)],
            closeRouteOnDismiss: false,
            playerTimedVideoBuilder: probe.build,
            config: storyHostTestConfig,
          ),
        ),
      );
      probe.current!.loaded(const Duration(seconds: 10));
      await pumpStoryHostFrames(tester, frames: 20);
      expect(
        probe.current!.paused,
        isFalse,
        reason: 'audio calls: ${audio.calls}, seeks: ${audio.seeks}',
      );
      probe.current!.progress(.5);
      await pumpStoryHostFrames(tester, frames: 10);
      // Actual clip elapsed is 10s * .5 = 5s; the 4s music clip loops at 2s,
      // so its expected position is 2s + (5s % 4s) = 3s, not 4s or 2s.
      expect(audio.seeks, contains(const Duration(seconds: 3)));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      final seeksBeforeResume = audio.seeks.length;
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await pumpStoryHostFrames(tester, frames: 10);
      expect(audio.seeks.length, greaterThan(seeksBeforeResume));
      expect(audio.seeks.last, const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await pumpStoryHostFrames(tester);
    },
  );
}
