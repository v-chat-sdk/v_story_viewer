import 'package:material_ui/material_ui.dart';
import 'package:v_story_viewer/v_story_viewer.dart';

typedef VideoProbeSession = ({
  VVideoStory story,
  bool paused,
  bool muted,
  ValueChanged<Duration> loaded,
  ValueChanged<VStoryError> error,
  ValueChanged<double> progress,
});

class PlayerTimedVideoProbe {
  VideoProbeSession? current;

  Widget build(
    BuildContext context,
    VVideoStory story,
    bool paused,
    bool muted,
    ValueChanged<Duration> onLoaded,
    ValueChanged<VStoryError> onError,
    ValueChanged<double> onProgress,
  ) {
    current = (
      story: story,
      paused: paused,
      muted: muted,
      loaded: onLoaded,
      error: onError,
      progress: onProgress,
    );
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Text('player:${story.url}', textDirection: TextDirection.ltr),
      ),
    );
  }
}
