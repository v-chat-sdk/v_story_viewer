import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../models/v_story_config.dart';
import '../models/v_story_error.dart';
import '../models/v_story_group.dart';
import '../models/v_story_item.dart';
import '../models/v_story_music.dart';
import '../controllers/story_controller.dart';
import '../controllers/story_duration_resolver.dart';
import '../controllers/story_music_controller.dart';
import '../transitions/cube_page_view.dart';
import '../utils/story_cache_manager.dart';
import 'v_story_header.dart';
import 'v_story_collapsed_caption.dart';
import 'v_story_progress.dart';
import 'v_story_reply_field.dart';
import 'content/image_content.dart';
import 'content/text_content.dart';
import 'content/video_content.dart';
import 'content/voice_content.dart';

/// A video renderer whose normalized playback progress owns auto-advance.
///
/// Call `onLoaded` with the played clip's duration, then report progress from
/// 0.0 to 1.0 relative to that clip. Apply the supplied pause and mute state to
/// the player. The viewer does not run an independent duration timer for it.
typedef StoryPlayerTimedVideoBuilder = Widget Function(
  BuildContext context,
  VVideoStory story,
  bool paused,
  bool muted,
  ValueChanged<Duration> onLoaded,
  ValueChanged<VStoryError> onError,
  ValueChanged<double> onPlaybackProgress,
);

/// Full-screen story viewer with 3D cube transitions (Instagram/WhatsApp style).
///
/// Displays stories from multiple users with auto-advancing progress,
/// gesture controls, and rich media support (images, videos, text, voice).
///
/// ## Basic Usage
/// ```dart
/// Navigator.push(context, MaterialPageRoute(
///   builder: (_) => VStoryViewer(
///     storyGroups: myStoryGroups,
///     initialGroupIndex: 0,
///     onStoryViewed: (group, item) {
///       // Mark story as seen in your backend
///     },
///     onComplete: (group, item) {
///       Navigator.pop(context);
///     },
///   ),
/// ));
/// ```
///
/// ## Full Example with All Callbacks
/// ```dart
/// VStoryViewer(
///   storyGroups: storyGroups,
///   initialGroupIndex: selectedIndex,
///   config: VStoryConfig(
///     progressColor: Colors.blue,
///     showReplyField: true,
///   ),
///   onStoryViewed: (group, item) => markAsSeen(group.user.id, item),
///   onPause: (group, item) => pauseBackgroundMusic(),
///   onResume: (group, item) => resumeBackgroundMusic(),
///   onReply: (group, item, text) => sendReply(group.user.id, text),
///   onUserTap: (group, item) async {
///     await showUserProfile(group.user);
///     return true; // Resume story
///   },
///   onMenuTap: (group, item) async {
///     final action = await showStoryMenu();
///     if (action == 'report') reportStory(item);
///     return true; // Resume story
///   },
///   onComplete: (_, __) => Navigator.pop(context),
///   onClose: (_, __) => Navigator.pop(context),
/// )
/// ```
///
/// ## Gesture Controls
/// | Gesture | Action |
/// |---------|--------|
/// | Tap left side | Previous story |
/// | Tap right side | Next story |
/// | Long press | Pause story |
/// | Swipe left/right | Navigate between users (3D cube) |
/// | Swipe up | Triggers [onSwipeUp] callback |
///
/// ## Keyboard Controls (Desktop/Web)
/// | Key | Action |
/// |-----|--------|
/// | Left Arrow | Previous story |
/// | Right Arrow | Next story |
/// | Space | Toggle pause |
/// | Escape | Close viewer |
///
/// ## Story Types
/// Renders appropriate content based on story type:
/// - [VImageStory]: Static image with optional caption
/// - [VVideoStory]: Video with auto-play and duration detection
/// - [VTextStory]: Styled text with background color
/// - [VVoiceStory]: Audio with visual waveform
/// - [VCustomStory]: Custom widget via builder
///
/// ## Callback Timing
/// | Callback | When Fired |
/// |----------|------------|
/// | [onLoad] | Content finished loading |
/// | [onStoryViewed] | Story becomes visible (after load) |
/// | [onProgress] | Progress updates (~60fps throttled) |
/// | [onPause] | Story paused (long press, app background) |
/// | [onResume] | Story resumed |
/// | [onSkip] | Story skipped via tap navigation |
/// | [onComplete] | All stories in all groups viewed |
/// | [onClose] | Close button tapped |
///
/// ## Important Notes
/// - The viewer does NOT automatically mark stories as seen
/// - Use [onStoryViewed] to track seen state in your backend
/// - [onUserTap] and [onMenuTap] pause until callback completes
/// - Web platform shows additional play/pause and mute buttons
///
/// ## See Also
/// - [VStoryCircleList] for story list display
/// - [VStoryConfig] for customization options
/// - [VStoryGroup] and [VStoryItem] for data models
class VStoryViewer extends StatefulWidget {
  /// List of story groups to display.
  ///
  /// Each group represents one user's stories.
  /// Must not be empty.
  final List<VStoryGroup> storyGroups;

  /// Initial group to display (0-based index).
  ///
  /// Typically set to the tapped user's index from [VStoryCircleList].
  /// Defaults to 0 (first user).
  final int initialGroupIndex;

  /// Initial item in the selected group's sorted story list.
  final int initialItemIndex;

  /// Whether dismissal pops the current route after invoking [onClose].
  /// Set to false when the host owns navigation.
  final bool closeRouteOnDismiss;

  /// Optional renderer that reports actual video progress and clip duration.
  /// Takes precedence over [VStoryConfig.videoBuilder] for video stories.
  final StoryPlayerTimedVideoBuilder? playerTimedVideoBuilder;

  /// Configuration for viewer appearance and behavior.
  ///
  /// Controls colors, durations, visibility flags, and custom builders.
  /// See [VStoryConfig] for all options.
  final VStoryConfig config;

  /// Called when all stories in all groups have been viewed.
  ///
  /// Typically used to close the viewer:
  /// ```dart
  /// onComplete: (group, item) => Navigator.pop(context),
  /// ```
  final void Function(VStoryGroup group, VStoryItem item)? onComplete;

  /// Called when close button is tapped.
  ///
  /// Typically used to close the viewer:
  /// ```dart
  /// onClose: (group, item) => Navigator.pop(context),
  /// ```
  final void Function(VStoryGroup group, VStoryItem item)? onClose;

  /// Called when a story becomes visible (after loading).
  ///
  /// **Important**: Use this to track seen state in your backend.
  /// The viewer does NOT automatically update [VStoryItem.isSeen].
  final void Function(VStoryGroup group, VStoryItem item)? onStoryViewed;

  /// Called when story playback is paused.
  ///
  /// Triggers: long press, app background, reply field focus.
  final void Function(VStoryGroup group, VStoryItem item)? onPause;

  /// Called when story playback resumes.
  final void Function(VStoryGroup group, VStoryItem item)? onResume;

  /// Called when a story is skipped via tap navigation.
  ///
  /// Fires when user taps to go to next/previous story.
  final void Function(VStoryGroup group, VStoryItem item)? onSkip;

  /// Called when user submits a reply.
  ///
  /// The `text` parameter contains the reply message.
  final void Function(VStoryGroup group, VStoryItem item, String text)? onReply;

  /// Called on progress updates (~60fps, throttled).
  ///
  /// The `progress` parameter is 0.0 to 1.0.
  final void Function(VStoryGroup group, VStoryItem item, double progress)?
  onProgress;

  /// Called when content fails to load.
  ///
  /// Provides structured error information for specific error handling:
  /// ```dart
  /// onError: (group, item, error) {
  ///   switch (error) {
  ///     case VStoryNetworkError():
  ///       showSnackBar('Check your internet connection');
  ///     case VStoryTimeoutError():
  ///       showSnackBar('Loading timed out');
  ///     case VStoryCacheError():
  ///       clearCache();
  ///     case VStoryFormatError():
  ///       log('Unsupported: ${error.format}');
  ///     case VStoryPermissionError():
  ///       requestPermission();
  ///     case VStoryLoadError():
  ///       log('Failed: ${error.message}');
  ///   }
  /// },
  /// ```
  final void Function(VStoryGroup group, VStoryItem item, VStoryError error)?
  onError;

  /// Called when optional background music fails.
  ///
  /// Music errors are non-fatal: story content and progress continue.
  final void Function(VStoryGroup group, VStoryItem item, VStoryError error)?
  onMusicError;

  /// Called when content finishes loading.
  ///
  /// Fires before [onStoryViewed].
  final void Function(VStoryGroup group, VStoryItem item)? onLoad;

  /// Called when user swipes up on a story.
  ///
  /// Typically used for "See more" or link navigation.
  /// Disabled when [VStoryConfig.groupScrollDirection] is [Axis.vertical].
  final void Function(VStoryGroup group, VStoryItem item)? onSwipeUp;

  /// Called when the user taps on user avatar/name in header.
  ///
  /// The story is paused while waiting for this callback to complete.
  /// Return `true` to resume the story, `false` to keep it paused.
  ///
  /// Example:
  /// ```dart
  /// onUserTap: (group, item) async {
  ///   await Navigator.push(context, UserProfileRoute(group.user));
  ///   return true; // Resume story after returning
  /// },
  /// ```
  final Future<bool> Function(VStoryGroup group, VStoryItem item)? onUserTap;

  /// Called when the user taps the three-dots menu button.
  ///
  /// The story is paused while waiting for this callback to complete.
  /// Return `true` to resume the story, `false` to keep it paused.
  /// If this callback is null, the three-dots button is hidden.
  ///
  /// Example:
  /// ```dart
  /// onMenuTap: (group, item) async {
  ///   final action = await showModalBottomSheet(...);
  ///   if (action == 'report') reportStory(item);
  ///   return true; // Resume story
  /// },
  /// ```
  final Future<bool> Function(VStoryGroup group, VStoryItem item)? onMenuTap;

  /// Creates a full-screen story viewer.
  const VStoryViewer({
    super.key,
    required this.storyGroups,
    this.initialGroupIndex = 0,
    this.initialItemIndex = 0,
    this.closeRouteOnDismiss = true,
    this.playerTimedVideoBuilder,
    this.config = const VStoryConfig(),
    this.onComplete,
    this.onClose,
    this.onStoryViewed,
    this.onPause,
    this.onResume,
    this.onSkip,
    this.onReply,
    this.onProgress,
    this.onError,
    this.onMusicError,
    this.onLoad,
    this.onSwipeUp,
    this.onUserTap,
    this.onMenuTap,
  });
  @override
  State<VStoryViewer> createState() => _VStoryViewerState();
}

enum _StoryPauseReason {
  preparing,
  manual,
  pointerHold,
  reply,
  caption,
  appLifecycle,
  groupDrag,
  callback,
}

class _VStoryViewerState extends State<VStoryViewer>
    with TickerProviderStateMixin {
  late StoryController _controller;
  late PageController _pageController;
  late AnimationController _progressAnimController;
  late StoryMusicController _musicController;
  Timer? _autoSkipTimer;
  final Set<_StoryPauseReason> _pauseReasons = {_StoryPauseReason.preparing};
  bool _isContentLoaded = false;
  bool _isMusicSettled = true;
  bool _isMusicAvailable = false;
  Duration? _contentDuration;
  Duration? _musicSourceDuration;
  int _sessionId = 0;
  int? _completedPlayerSession;
  bool _isClosed = false;
  bool _isCompleting = false;
  final FocusNode _focusNode = FocusNode();
  // Long press focus mode
  bool _isLongPressed = false;
  // Reply overlay state
  bool _isReplyFieldFocused = false;
  bool _isCaptionExpanded = false;
  // Mute state for web
  bool _isMuted = kIsWeb;
  // Pointer tracking for instant pause (tap vs hold detection)
  DateTime? _pointerDownTime;
  Offset? _pointerDownPosition;
  static const _tapThreshold = Duration(milliseconds: 200);
  static const _moveThreshold = 20.0;
  // Progress callback throttling
  DateTime? _lastProgressCallback;
  DateTime? _lastMusicSync;
  // App lifecycle handling
  AppLifecycleListener? _lifecycleListener;
  // Preload queue management
  final Set<String> _preloadingUrls = {};
  static const _maxConcurrentPreloads = 2;
  static const _musicPreparationTimeout = Duration(seconds: 3);

  bool get _isPaused => _isClosed || _pauseReasons.isNotEmpty;

  bool get _isPlayerTimedVideo =>
      widget.playerTimedVideoBuilder != null &&
      _controller.currentItem is VVideoStory;

  @override
  void initState() {
    super.initState();
    _controller = StoryController(
      storyGroups: widget.storyGroups,
      initialGroupIndex: widget.initialGroupIndex,
      initialItemIndex: widget.initialItemIndex,
    );
    _pageController = PageController(initialPage: widget.initialGroupIndex);
    _progressAnimController = AnimationController(vsync: this);
    _musicController = StoryMusicController(onError: _onMusicControllerError);
    _progressAnimController.addListener(_onProgressUpdate);
    _progressAnimController.addStatusListener(_onProgressComplete);
    _setupLifecycleListener();
    _initializeCacheManager();
    _setupImmersiveMode();
    _beginStorySession(updateUi: false);
  }

  void _setupImmersiveMode() {
    if (widget.config.hideStatusBar) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _restoreSystemUI() {
    if (widget.config.hideStatusBar) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _initializeCacheManager() {
    if (widget.config.enableCaching && StoryCacheManager.isCachingSupported) {
      StoryCacheManager.instance.initialize(
        maxCacheSize: widget.config.maxCacheSize,
        maxCacheAge: widget.config.maxCacheAge,
        maxCacheObjects: widget.config.maxCacheObjects,
      );
    }
  }

  void _setupLifecycleListener() {
    if (!widget.config.autoPauseOnBackground) return;
    _lifecycleListener = AppLifecycleListener(
      onInactive: _onAppInactive,
      onPause: _onAppPaused,
      onResume: _onAppResumed,
      onHide: _onAppPaused,
      onDetach: _onAppDetached,
    );
  }

  void _onAppInactive() {
    _pauseProgress(_StoryPauseReason.appLifecycle);
  }

  void _onAppPaused() {
    _pauseProgress(_StoryPauseReason.appLifecycle);
  }

  void _onAppResumed() {
    _resumeProgress(_StoryPauseReason.appLifecycle);
  }

  void _onAppDetached() {
    _progressAnimController.stop();
    unawaited(_musicController.stop().catchError((_) {}));
  }

  @override
  void dispose() {
    _restoreSystemUI();
    try {
      _preloadingUrls.clear();
      _lifecycleListener?.dispose();
      _autoSkipTimer?.cancel();
      unawaited(_musicController.dispose().catchError((_) {}));
    } catch (_) {}
    try {
      _progressAnimController.removeListener(_onProgressUpdate);
      _progressAnimController.removeStatusListener(_onProgressComplete);
      _progressAnimController.dispose();
    } catch (_) {}
    try {
      _pageController.dispose();
    } catch (_) {}
    try {
      _controller.dispose();
    } catch (_) {}
    try {
      _focusNode.dispose();
    } catch (_) {}
    super.dispose();
  }

  void _onProgressUpdate() {
    if (_isClosed || _isPlayerTimedVideo) return;
    _controller.setProgress(_progressAnimController.value);
    final now = DateTime.now();
    if (_lastProgressCallback == null ||
        now.difference(_lastProgressCallback!).inMilliseconds >= 16) {
      _lastProgressCallback = now;
      widget.onProgress?.call(
        _controller.currentGroup,
        _controller.currentItem,
        _progressAnimController.value,
      );
    }
    _synchronizeMusicIfDue(now);
  }

  void _synchronizeMusicIfDue(DateTime now) {
    if (_lastMusicSync == null ||
        now.difference(_lastMusicSync!) >= StoryMusicController.syncInterval) {
      _lastMusicSync = now;
      _runMusicOperation(_musicController.synchronize(_storyElapsed));
    }
  }

  void _onProgressComplete(AnimationStatus status) {
    if (!_isClosed && status == AnimationStatus.completed) {
      widget.onStoryViewed?.call(
        _controller.currentGroup,
        _controller.currentItem,
      );
      _goToNext();
    }
  }

  void _onVideoPlaybackProgress(int session, double progress) {
    if (!mounted ||
        _isClosed ||
        session != _sessionId ||
        _completedPlayerSession == session ||
        !_isPlayerTimedVideo ||
        !_isContentLoaded ||
        _isPaused ||
        !progress.isFinite) {
      return;
    }
    if (_deferDuringBuild(() => _onVideoPlaybackProgress(session, progress))) {
      return;
    }
    final normalized = progress.clamp(0.0, 1.0);
    if (normalized >= 1) _completedPlayerSession = session;
    _controller.setProgress(normalized);
    _synchronizeMusicIfDue(DateTime.now());
    widget.onProgress?.call(
      _controller.currentGroup,
      _controller.currentItem,
      normalized,
    );
    if (normalized >= 1 && mounted && !_isClosed && session == _sessionId) {
      widget.onStoryViewed?.call(
        _controller.currentGroup,
        _controller.currentItem,
      );
      if (mounted && !_isClosed && session == _sessionId) _goToNext();
    }
  }

  Duration get _storyElapsed {
    final duration = _isPlayerTimedVideo
        ? _contentDuration
        : _progressAnimController.duration;
    if (duration == null || duration <= Duration.zero) return Duration.zero;
    final progress = _isPlayerTimedVideo
        ? _controller.progress
        : _progressAnimController.value;
    return Duration(microseconds: (duration.inMicroseconds * progress).round());
  }

  void _pauseProgress([_StoryPauseReason reason = _StoryPauseReason.manual]) {
    if (_isClosed) return;
    final wasPaused = _isPaused;
    if (!_pauseReasons.add(reason)) return;
    if (!wasPaused) {
      _progressAnimController.stop();
      _controller.setState(StoryState.paused);
      _runMusicOperation(_musicController.pause());
      widget.onPause?.call(_controller.currentGroup, _controller.currentItem);
    }
    if (mounted) setState(() {});
  }

  void _resumeProgress([
    _StoryPauseReason reason = _StoryPauseReason.manual,
    bool notify = true,
  ]) {
    if (_isClosed) return;
    final wasPaused = _isPaused;
    if (!_pauseReasons.remove(reason)) return;
    if (wasPaused && !_isPaused) {
      if (_isContentLoaded && _isMusicSettled) {
        _controller.setState(StoryState.playing);
        if (!_isPlayerTimedVideo &&
            _progressAnimController.status != AnimationStatus.completed) {
          _progressAnimController.forward();
        }
        if (_isMusicAvailable) {
          _runMusicOperation(_resumeMusicAtTimeline(_storyElapsed));
        }
      }
      if (notify) {
        widget.onResume?.call(
          _controller.currentGroup,
          _controller.currentItem,
        );
      }
    }
    if (mounted) setState(() {});
  }

  void _runMusicOperation(Future<void> operation) {
    final session = _sessionId;
    final group = _controller.currentGroup;
    final story = _controller.currentItem;
    unawaited(_guardMusicOperation(operation, session, group, story));
  }

  Future<void> _resumeMusicAtTimeline(Duration initialPosition) async {
    await _musicController.resumeAt(initialPosition);
    await _musicController.synchronize(_storyElapsed);
  }

  Future<void> _guardMusicOperation(
    Future<void> operation,
    int session,
    VStoryGroup group,
    VStoryItem story,
  ) async {
    try {
      await operation;
    } catch (error, stackTrace) {
      await _disableMusic(error, stackTrace, session, group, story);
    }
  }

  void _onMusicControllerError(Object error, StackTrace stackTrace) {
    final session = _sessionId;
    final group = _controller.currentGroup;
    final story = _controller.currentItem;
    unawaited(_disableMusic(error, stackTrace, session, group, story));
  }

  Future<void> _disableMusic(
    Object error,
    StackTrace stackTrace,
    int session,
    VStoryGroup group,
    VStoryItem story,
  ) async {
    if (!mounted || _isClosed || session != _sessionId || !_isMusicAvailable) {
      return;
    }
    _isMusicAvailable = false;
    widget.onMusicError?.call(
      group,
      story,
      VStoryLoadError.fromException(error, stackTrace),
    );
    setState(() {});
    try {
      await _musicController.stop();
    } catch (_) {
      // The story continues even if releasing the failed player also fails.
    }
  }

  void _beginStorySession({bool updateUi = true}) {
    if (_isClosed) return;
    _completedPlayerSession = null;
    final session = ++_sessionId;
    final group = _controller.currentGroup;
    final story = _controller.currentItem;

    _autoSkipTimer?.cancel();
    _pauseReasons
      ..remove(_StoryPauseReason.caption)
      ..remove(_StoryPauseReason.callback)
      ..add(_StoryPauseReason.preparing);
    _isCaptionExpanded = false;
    _isContentLoaded = false;
    _isMusicSettled = story.music == null;
    _isMusicAvailable = false;
    _contentDuration = null;
    _musicSourceDuration = null;
    _lastMusicSync = null;
    _lastProgressCallback = null;
    _controller.setState(StoryState.loading);
    _progressAnimController.stop();
    _progressAnimController.reset();
    unawaited(_musicController.stop().catchError((_) {}));

    final music = story.music;
    if (music != null) {
      unawaited(_prepareMusic(session, group, story, music));
    }
    if (updateUi && mounted) setState(() {});
  }

  Future<void> _prepareMusic(
    int session,
    VStoryGroup group,
    VStoryItem story,
    VStoryMusic music,
  ) async {
    try {
      final preparation = await _musicController
          .prepare(
            music,
            enableCaching: widget.config.enableCaching,
            volume: _effectiveMusicVolume(music),
          )
          .timeout(_musicPreparationTimeout);
      if (!mounted || _isClosed || session != _sessionId) return;
      _musicSourceDuration = preparation.sourceDuration;
      await _musicController
          .setVolume(_effectiveMusicVolume(music))
          .timeout(const Duration(seconds: 1));
      if (!mounted || _isClosed || session != _sessionId) return;
      _isMusicAvailable = true;
      _isMusicSettled = true;
      _tryStartSession(session);
    } catch (error, stackTrace) {
      if (!mounted || _isClosed || session != _sessionId) return;
      _isMusicSettled = true;
      _isMusicAvailable = false;
      _musicSourceDuration = null;
      unawaited(_musicController.stop().catchError((_) {}));
      widget.onMusicError?.call(
        group,
        story,
        VStoryLoadError.fromException(error, stackTrace),
      );
      _tryStartSession(session);
    }
  }

  void _tryStartSession(int session) {
    if (_isClosed ||
        session != _sessionId ||
        !_isContentLoaded ||
        !_isMusicSettled) {
      return;
    }
    var storyDuration = StoryDurationResolver.resolve(
      story: _controller.currentItem,
      fallbackDuration: widget.config.defaultDuration,
      contentDuration: _contentDuration,
      musicSourceDuration: _musicSourceDuration,
    );
    if (storyDuration <= Duration.zero) {
      storyDuration = widget.config.defaultDuration;
    }
    _progressAnimController.duration = storyDuration;
    _resumeProgress(_StoryPauseReason.preparing, false);
  }

  void _goToNext() {
    if (_isClosed || _isCompleting) return;
    if (!_controller.next()) {
      if (!_controller.nextGroup()) {
        _isCompleting = true;
        widget.onComplete?.call(
          _controller.currentGroup,
          _controller.currentItem,
        );
        _close();
      } else {
        if (widget.config.enableGroupTransitions) {
          _pageController.nextPage(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          );
        } else {
          _pageController.jumpToPage(_controller.currentGroupIndex);
        }
        _beginStorySession();
      }
    } else {
      _beginStorySession();
    }
  }

  void _goToPrevious() {
    if (_isClosed || _isCompleting) return;
    if (_controller.previous()) {
      widget.onSkip?.call(_controller.currentGroup, _controller.currentItem);
      _beginStorySession();
    } else if (_controller.previousGroup()) {
      widget.onSkip?.call(_controller.currentGroup, _controller.currentItem);
      if (widget.config.enableGroupTransitions) {
        _pageController.previousPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      } else {
        _pageController.jumpToPage(_controller.currentGroupIndex);
      }
      _beginStorySession();
    } else if (_isPlayerTimedVideo) {
      _beginStorySession();
    } else {
      if (_isPaused) {
        _progressAnimController.value = 0;
      } else {
        _progressAnimController.forward(from: 0);
        if (_isMusicAvailable) {
          _runMusicOperation(_resumeMusicAtTimeline(Duration.zero));
        }
      }
    }
  }

  void _close() {
    if (_isClosed || !mounted) return;
    _isClosed = true;
    ++_sessionId;
    _autoSkipTimer?.cancel();
    _progressAnimController.stop();
    _controller.setState(StoryState.paused);
    unawaited(_musicController.stop().catchError((_) {}));
    setState(() {});
    widget.onClose?.call(_controller.currentGroup, _controller.currentItem);
    if (widget.closeRouteOnDismiss && mounted) Navigator.of(context).pop();
  }

  bool _deferDuringBuild(VoidCallback callback) {
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      return false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) callback();
    });
    return true;
  }

  void _onContentLoaded(int session, {Duration? duration}) {
    if (!mounted || _isClosed || session != _sessionId || _isContentLoaded) {
      return;
    }
    if (_deferDuringBuild(
      () => _onContentLoaded(session, duration: duration),
    )) {
      return;
    }
    _isContentLoaded = true;
    _contentDuration = duration;
    widget.onLoad?.call(_controller.currentGroup, _controller.currentItem);
    _tryStartSession(session);
    if (mounted) setState(() {});
    if (widget.config.enablePreloading) {
      _preloadNextMedia();
    }
  }

  void _preloadNextMedia() {
    if (!widget.config.enableCaching || !StoryCacheManager.isCachingSupported) {
      return;
    }
    if (_preloadingUrls.length >= _maxConcurrentPreloads) return;

    final capacity = _maxConcurrentPreloads - _preloadingUrls.length;
    final targets = <MapEntry<String, String>>[];
    final selectedUrls = <String>{..._preloadingUrls};

    void addTargets(VStoryItem story) {
      for (final target in _cacheTargetsFor(story)) {
        if (targets.length >= capacity) return;
        if (selectedUrls.add(target.value)) {
          targets.add(target);
        }
      }
    }

    final currentGroup = _controller.currentGroup;
    final currentIndex = _controller.currentItemIndex;
    final stories = currentGroup.sortedStories;
    for (var i = currentIndex + 1; i < stories.length; i++) {
      addTargets(stories[i]);
      if (targets.length >= capacity) break;
    }

    if (targets.length < capacity && !_controller.isLastGroup) {
      final nextGroupIndex = _controller.currentGroupIndex + 1;
      final nextGroup = widget.storyGroups[nextGroupIndex];
      for (final story in nextGroup.sortedStories) {
        addTargets(story);
        if (targets.length >= capacity) break;
      }
    }

    for (final target in targets) {
      _preloadingUrls.add(target.value);
      unawaited(_preloadTarget(target));
    }
  }

  Future<void> _preloadTarget(MapEntry<String, String> target) async {
    try {
      final cached = await StoryCacheManager.instance.getCachedFile(target.key);
      if (cached == null) {
        await StoryCacheManager.instance.preloadFile(target.value, target.key);
      }
    } catch (_) {
      // Preloading is best effort and never blocks the active story.
    } finally {
      _preloadingUrls.remove(target.value);
    }
  }

  List<MapEntry<String, String>> _cacheTargetsFor(VStoryItem story) {
    final targets = <MapEntry<String, String>>[];
    if (story is VVideoStory && story.url != null && story.cacheKey != null) {
      targets.add(MapEntry(story.cacheKey!, story.url!));
    }
    if (story is VVoiceStory && story.url != null && story.cacheKey != null) {
      targets.add(MapEntry(story.cacheKey!, story.url!));
    }
    final source = story.music?.source;
    final musicUrl = source?.fullNetworkUrl;
    if (source != null &&
        source.isFromUrl &&
        musicUrl != null &&
        musicUrl.isNotEmpty) {
      targets.add(MapEntry(source.getCachedUrlKey, musicUrl));
    }
    return targets;
  }

  void _onContentError(int session, VStoryError error) {
    if (!mounted || _isClosed || session != _sessionId) return;
    if (_deferDuringBuild(() => _onContentError(session, error))) return;
    widget.onError?.call(
      _controller.currentGroup,
      _controller.currentItem,
      error,
    );
    _autoSkipTimer?.cancel();
    _autoSkipTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && session == _sessionId) {
        _goToNext();
      }
    });
  }

  void _handleKeyboard(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowRight:
        _goToNext();
        break;
      case LogicalKeyboardKey.arrowLeft:
        _goToPrevious();
        break;
      case LogicalKeyboardKey.space:
        if (_pauseReasons.contains(_StoryPauseReason.manual)) {
          _resumeProgress(_StoryPauseReason.manual);
        } else {
          _pauseProgress(_StoryPauseReason.manual);
        }
        break;
      case LogicalKeyboardKey.escape:
        _close();
        break;
    }
  }

  void _handleTapNavigation(Offset localPosition) {
    if (_isClosed || _pauseReasons.contains(_StoryPauseReason.appLifecycle)) {
      return;
    }
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final screenWidth = MediaQuery.of(context).size.width;
    final leftThreshold = screenWidth * 0.5;
    if (isRtl) {
      if (localPosition.dx > screenWidth - leftThreshold) {
        _goToPrevious();
      } else {
        widget.onSkip?.call(_controller.currentGroup, _controller.currentItem);
        _goToNext();
      }
    } else {
      if (localPosition.dx < leftThreshold) {
        _goToPrevious();
      } else {
        widget.onSkip?.call(_controller.currentGroup, _controller.currentItem);
        _goToNext();
      }
    }
  }

  // Instant pointer handlers (no delay like onLongPressStart)
  void _onPointerDown(PointerDownEvent event) {
    _pointerDownTime = DateTime.now();
    _pointerDownPosition = event.position;
    _pauseProgress(_StoryPauseReason.pointerHold);
    setState(() => _isLongPressed = true);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (_pointerDownTime == null || _pointerDownPosition == null) return;
    final duration = DateTime.now().difference(_pointerDownTime!);
    final distance = (event.position - _pointerDownPosition!).distance;
    setState(() => _isLongPressed = false);
    if (duration < _tapThreshold && distance < _moveThreshold) {
      _handleTapNavigation(event.localPosition);
    }
    _pointerDownTime = null;
    _pointerDownPosition = null;
    _resumeProgress(_StoryPauseReason.pointerHold);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    setState(() => _isLongPressed = false);
    _pointerDownTime = null;
    _pointerDownPosition = null;
    _resumeProgress(_StoryPauseReason.pointerHold);
  }

  // Reply field focus handlers
  void _onReplyFieldFocus() {
    _pauseProgress(_StoryPauseReason.reply);
    setState(() => _isReplyFieldFocused = true);
  }

  void _onReplyFieldUnfocus() {
    setState(() => _isReplyFieldFocused = false);
    _resumeProgress(_StoryPauseReason.reply);
  }

  void _dismissReplyOverlay() {
    FocusScope.of(context).unfocus();
  }

  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
    final music = _controller.currentItem.music;
    if (music != null && _isMusicAvailable) {
      _runMusicOperation(
        _musicController.setVolume(_effectiveMusicVolume(music)),
      );
    }
  }

  void _togglePause() {
    if (_pauseReasons.contains(_StoryPauseReason.manual)) {
      _resumeProgress(_StoryPauseReason.manual);
    } else {
      _pauseProgress(_StoryPauseReason.manual);
    }
  }

  void _toggleCaptionExpanded() {
    setState(() {
      _isCaptionExpanded = !_isCaptionExpanded;
    });
    if (_isCaptionExpanded) {
      _pauseProgress(_StoryPauseReason.caption);
    } else {
      _resumeProgress(_StoryPauseReason.caption);
    }
  }

  double _effectiveMusicVolume(VStoryMusic music) =>
      _isMuted ? 0.0 : music.volume;

  double get _originalAudioVolume {
    if (_isMuted) return 0.0;
    if (!_isMusicAvailable) return 1.0;
    final music = _controller.currentItem.music;
    if (music == null) return 1.0;
    return switch (music.mixPolicy) {
      VStoryMusicMixPolicy.mix => 1.0,
      VStoryMusicMixPolicy.duckOriginal => music.originalAudioVolume,
      VStoryMusicMixPolicy.replaceOriginal => 0.0,
    };
  }

  bool get _customContentMuted =>
      _isMuted ||
      (_isMusicAvailable &&
          _controller.currentItem.music?.mixPolicy ==
              VStoryMusicMixPolicy.replaceOriginal);

  bool get _isMediaStory {
    final story = _controller.currentItem;
    return story is VVideoStory || story is VVoiceStory || story.music != null;
  }

  static final _captionDecoration = BoxDecoration(
    color: Colors.black.withValues(alpha: 0.6),
    borderRadius: BorderRadius.circular(8),
  );
  String? _getCaptionForStory(VStoryItem story) => switch (story) {
    VImageStory s => s.caption,
    VVideoStory s => s.caption,
    VVoiceStory s => s.caption,
    VCustomStory s => s.caption,
    VTextStory() => null,
  };
  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyboard,
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            // Main viewer
            CubePageView(
              controller: _pageController,
              itemCount: widget.storyGroups.length,
              scrollDirection: widget.config.groupScrollDirection,
              enableCubeTransition: widget.config.enableCubeTransition,
              animateTransitions: widget.config.enableGroupTransitions,
              onDragStart: () => _pauseProgress(_StoryPauseReason.groupDrag),
              onDragEnd: () => _resumeProgress(_StoryPauseReason.groupDrag),
              onDragCancel: () => _resumeProgress(_StoryPauseReason.groupDrag),
              onPageChanged: (index) {
                final changed = index != _controller.currentGroupIndex;
                if (changed) {
                  _controller.goToGroup(index);
                  _beginStorySession();
                } else {
                  _controller.settleGroupNavigation();
                }
              },
              itemBuilder: (context, groupIndex) {
                return _buildStoryPage(groupIndex);
              },
            ),
            // Reply focus overlay (0.3 opacity)
            if (_isReplyFieldFocused)
              Positioned.fill(
                key: const ValueKey('reply_overlay'),
                child: GestureDetector(
                  onTap: _dismissReplyOverlay,
                  child: ColoredBox(color: Colors.black.withValues(alpha: 0.3)),
                ),
              ),
            // Footer - on top of overlay for interaction
            if (!_isLongPressed &&
                (widget.config.footerBuilder != null ||
                    widget.config.showReplyField))
              Positioned(
                key: const ValueKey('reply_footer'),
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 0,
                right: 0,
                child: SafeArea(
                  top: false,
                  bottom: MediaQuery.of(context).viewInsets.bottom == 0,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: widget.config.footerBuilder != null
                          ? widget.config.footerBuilder!(
                              context,
                              _controller.currentGroup,
                              _controller.currentItem,
                              (hasFocus) {
                                if (hasFocus) {
                                  _onReplyFieldFocus();
                                } else {
                                  _onReplyFieldUnfocus();
                                }
                              },
                            )
                          : VStoryReplyField(
                              onSubmit: (text) {
                                widget.onReply?.call(
                                  _controller.currentGroup,
                                  _controller.currentItem,
                                  text,
                                );
                                _dismissReplyOverlay();
                              },
                              texts: widget.config.texts,
                              showEmojiButton: widget.config.showEmojiButton,
                              onFocus: _onReplyFieldFocus,
                              onUnfocus: _onReplyFieldUnfocus,
                            ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoryPage(int groupIndex) {
    final group = widget.storyGroups[groupIndex];
    final isCurrentGroup = groupIndex == _controller.currentGroupIndex;
    final allowVerticalGestures =
        widget.config.groupScrollDirection == Axis.horizontal;
    return GestureDetector(
      onVerticalDragEnd: allowVerticalGestures
          ? (details) {
              if (details.primaryVelocity != null &&
                  details.primaryVelocity! > 300) {
                _close();
              } else if (details.primaryVelocity != null &&
                  details.primaryVelocity! < -300) {
                widget.onSwipeUp?.call(
                  _controller.currentGroup,
                  _controller.currentItem,
                );
              }
            }
          : null,
      child: Stack(
        children: [
          // Story content
          Positioned.fill(
            child: isCurrentGroup ? _buildContent() : const SizedBox.expand(),
          ),
          // Navigation tap zones - above content, below controls (excludes footer area)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bottomPadding = MediaQuery.of(context).padding.bottom;
                final footerHeight =
                    (widget.config.showReplyField ||
                        widget.config.footerBuilder != null)
                    ? 100.0 + bottomPadding
                    : 0.0;
                return Column(
                  children: [
                    Expanded(
                      child: Listener(
                        onPointerDown: _onPointerDown,
                        onPointerUp: _onPointerUp,
                        onPointerCancel: _onPointerCancel,
                        behavior: HitTestBehavior.translucent,
                        child: const SizedBox.expand(),
                      ),
                    ),
                    SizedBox(height: footerHeight),
                  ],
                );
              },
            ),
          ),
          // Story overlay (captions, stickers, watermarks)
          if (isCurrentGroup && _controller.currentItem.overlayBuilder != null)
            _controller.currentItem.overlayBuilder!(context),
          // Caption
          if (isCurrentGroup &&
              _getCaptionForStory(_controller.currentItem) != null)
            Positioned(
              bottom: widget.config.showReplyField ? 80 : 16,
              left: 16,
              right: 16,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: GestureDetector(
                      onTap: _toggleCaptionExpanded,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: _captionDecoration,
                        constraints: _isCaptionExpanded
                            ? BoxConstraints(
                                maxHeight:
                                    MediaQuery.sizeOf(context).height * 0.4,
                              )
                            : null,
                        child: _isCaptionExpanded
                            ? SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _getCaptionForStory(
                                        _controller.currentItem,
                                      )!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.config.texts.showLessLabel,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : VStoryCollapsedCaption(
                                text: _getCaptionForStory(
                                  _controller.currentItem,
                                )!,
                                showMoreLabel:
                                    widget.config.texts.showMoreLabel,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Progress bar
          if (widget.config.showProgressBar)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final storyCount = group.sortedStories.length;
                          final currentIndex = isCurrentGroup
                              ? _controller.currentItemIndex
                              : 0;
                          final progress = isCurrentGroup
                              ? _controller.progress
                              : 0.0;
                          // Use custom progress builder if provided
                          if (widget.config.progressBuilder != null) {
                            return widget.config.progressBuilder!(
                              context,
                              storyCount,
                              currentIndex,
                              progress,
                            );
                          }
                          final screenWidth = MediaQuery.of(context).size.width;
                          final progressHeight = kIsWeb && screenWidth > 800
                              ? (screenWidth > 1200 ? 5.0 : 4.0)
                              : 2.5;
                          return VStoryProgress(
                            storyCount: storyCount,
                            currentIndex: currentIndex,
                            progress: progress,
                            height: progressHeight,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Header - hide on long press
          if (widget.config.showHeader && !_isLongPressed)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: widget.config.headerBuilder != null
                        ? widget.config.headerBuilder!(
                            context,
                            group.user,
                            isCurrentGroup
                                ? _controller.currentItem
                                : group.sortedStories.first,
                            _close,
                          )
                        : VStoryHeader(
                            user: group.user,
                            timestamp: isCurrentGroup
                                ? _controller.currentItem.createdAt
                                : null,
                            onUserTap: widget.onUserTap != null
                                ? () async {
                                    final session = _sessionId;
                                    _pauseProgress(_StoryPauseReason.callback);
                                    final shouldResume =
                                        await widget.onUserTap!(
                                          _controller.currentGroup,
                                          _controller.currentItem,
                                        );
                                    if (!mounted || session != _sessionId) {
                                      return;
                                    }
                                    if (!shouldResume) {
                                      _pauseProgress(_StoryPauseReason.manual);
                                    }
                                    _resumeProgress(_StoryPauseReason.callback);
                                  }
                                : null,
                            onMenuTap:
                                widget.onMenuTap != null && isCurrentGroup
                                ? () async {
                                    final session = _sessionId;
                                    _pauseProgress(_StoryPauseReason.callback);
                                    final shouldResume =
                                        await widget.onMenuTap!(
                                          group,
                                          _controller.currentItem,
                                        );
                                    if (!mounted || session != _sessionId) {
                                      return;
                                    }
                                    if (!shouldResume) {
                                      _pauseProgress(_StoryPauseReason.manual);
                                    }
                                    _resumeProgress(_StoryPauseReason.callback);
                                  }
                                : null,
                            onCloseTap: _close,
                            isPaused: _isPaused,
                            isMuted: _isMuted,
                            showMuteButton: _isMediaStory,
                            onPlayPauseTap: _togglePause,
                            onMuteTap: _toggleMute,
                            showBackButton: widget.config.showBackButton,
                            showUserInfo: widget.config.showUserInfo,
                            showMenuButton: widget.onMenuTap != null,
                            showCloseButton: widget.config.showCloseButton,
                          ),
                  ),
                ),
              ),
            ),
          // Web navigation arrows
          if (kIsWeb && !_isLongPressed) ...[
            Positioned(
              left: 16,
              top: 0,
              bottom: 0,
              child: Center(
                child: _buildNavArrow(
                  icon: CupertinoIcons.chevron_left,
                  enabled:
                      !_controller.isFirstStory || !_controller.isFirstGroup,
                  onTap: _goToPrevious,
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: 0,
              bottom: 0,
              child: Center(
                child: _buildNavArrow(
                  icon: CupertinoIcons.chevron_right,
                  enabled: !_controller.isLastStory || !_controller.isLastGroup,
                  onTap: _goToNext,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent() {
    final story = _controller.currentItem;
    final config = widget.config;
    final loadingBuilder = config.loadingBuilder;
    final errorBuilder = config.errorBuilder;
    final session = _sessionId;
    void onError(VStoryError error) => _onContentError(session, error);
    return switch (story) {
      VImageStory() =>
        config.imageBuilder != null
            ? config.imageBuilder!(
                context,
                story,
                () => _onContentLoaded(session),
                onError,
              )
            : ImageContent(
                key: ValueKey(
                  '${_controller.currentGroupIndex}_${_controller.currentItemIndex}_${session}_image',
                ),
                story: story,
                onLoaded: () => _onContentLoaded(session),
                onError: onError,
                loadingBuilder: loadingBuilder,
                errorBuilder: errorBuilder,
              ),
      VTextStory() => TextContent(
        key: ValueKey(
          '${_controller.currentGroupIndex}_${_controller.currentItemIndex}_${session}_text',
        ),
        story: story,
        onLoaded: () => _onContentLoaded(session),
      ),
      VVideoStory() when widget.playerTimedVideoBuilder != null => KeyedSubtree(
        key: ValueKey(session),
        child: widget.playerTimedVideoBuilder!(
          context,
          story,
          _isPaused,
          _customContentMuted,
          (duration) => _onContentLoaded(session, duration: duration),
          onError,
          (progress) => _onVideoPlaybackProgress(session, progress),
        ),
      ),
      VVideoStory() =>
        config.videoBuilder != null
            ? config.videoBuilder!(
                context,
                story,
                _isPaused,
                _customContentMuted,
                (duration) => _onContentLoaded(session, duration: duration),
                onError,
              )
            : VideoContent(
                key: ValueKey(
                  '${_controller.currentGroupIndex}_${_controller.currentItemIndex}_${session}_video',
                ),
                story: story,
                isPaused: _isPaused,
                isMuted: _isMuted,
                volume: _originalAudioVolume,
                enableCaching: config.enableCaching,
                onLoaded: (duration) =>
                    _onContentLoaded(session, duration: duration),
                onError: onError,
                loadingBuilder: loadingBuilder,
                errorBuilder: errorBuilder,
              ),
      VVoiceStory() =>
        config.voiceBuilder != null
            ? config.voiceBuilder!(
                context,
                story,
                _isPaused,
                _customContentMuted,
                (duration) => _onContentLoaded(session, duration: duration),
                onError,
              )
            : VoiceContent(
                key: ValueKey(
                  '${_controller.currentGroupIndex}_${_controller.currentItemIndex}_${session}_voice',
                ),
                story: story,
                isPaused: _isPaused,
                isMuted: _isMuted,
                volume: _originalAudioVolume,
                enableCaching: config.enableCaching,
                onLoaded: (duration) =>
                    _onContentLoaded(session, duration: duration),
                onError: onError,
                loadingBuilder: loadingBuilder,
                errorBuilder: errorBuilder,
              ),
      VCustomStory() => story.contentBuilder(
        context,
        _isPaused,
        _customContentMuted,
        (duration) => _onContentLoaded(session, duration: duration),
        onError,
      ),
    };
  }

  Widget _buildNavArrow({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 24,
            color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}
