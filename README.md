# v_story_viewer

Display image, video, text, voice, and custom stories in a Flutter app. The viewer handles story progress, gestures, group transitions, and synchronized background music.

[![pub package](https://img.shields.io/pub/v/v_story_viewer.svg)](https://pub.dev/packages/v_story_viewer)
[![license](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT)

## Showcase

| Story Circle List | Image Story | Video Story |
|:-----------------:|:-----------:|:-----------:|
| ![Story List](images/1.png) | ![Image Story](images/2.png) | ![Video Story](images/3.png) |

| Text Story | Voice Story | 3D Cube Transition |
|:----------:|:-----------:|:------------------:|
| ![Text Story](images/4.png) | ![Voice Story](images/5.png) | ![Cube Transition](images/6.png) |

## Features

- **Multiple Story Types**: Image, Video, Text, Voice, and fully Custom content
- **3D Cube Transition**: Smooth cube-style page transitions between users (horizontal)
- **Vertical Group Paging**: Optional vertical navigation between story groups
- **Auto-Progress**: Automatic advancement with synced progress bar
- **Background Music**: Per-story music with clipping, looping, mixing, and synchronized pause/navigation
- **Gesture Controls**: Tap, long-press, swipe navigation with RTL support
- **Keyboard Support**: Arrow keys, Space, Escape for desktop/web
- **Caching**: Built-in video/audio caching for mobile platforms
- **Preloading**: Automatic preloading of next media content
- **24-Hour Expiry**: Stories automatically expire after 24 hours
- **Full Customization**: Custom headers, footers, progress bars, and content builders
- **Internationalization**: Configurable texts for all UI elements
- **Cross-Platform**: Android, iOS, Web, Windows, Linux, macOS

## Installation

Version 4.0.0 requires Flutter 3.50.0 or later with Dart 3.14.x or a newer Dart 3 release. Its widgets use `material_ui` and `cupertino_ui`. Host code that creates a `MaterialPageRoute` or supplies Material widgets should import `material_ui`.

The published `v_story_viewer` 3.0.0 release has a Flutter 3.47 and Dart 3.13 minimum. See the [published release README](https://pub.dev/packages/v_story_viewer/versions/3.0.0).

Run the [example app](example/README.md) from this repository. The example uses the local package and resolves its shared dependencies from pub.dev.

## Quick Start

### 1. Import the Package

```dart
import 'package:material_ui/material_ui.dart';
import 'package:v_story_viewer/v_story_viewer.dart';
```

### 2. Create Story Data

```dart
final storyGroups = [
  VStoryGroup(
    user: VStoryUser(
      id: 'user_1',
      name: 'John Doe',
      imageUrl: 'https://example.com/avatar.jpg',
    ),
    stories: [
      VImageStory(
        url: 'https://example.com/story1.jpg',
        createdAt: DateTime.now(),
        isSeen: false,
      ),
      VVideoStory(
        url: 'https://example.com/story2.mp4',
        createdAt: DateTime.now(),
        isSeen: false,
      ),
    ],
  ),
];
```

### 3. Display Story Circles

```dart
VStoryCircleList(
  storyGroups: storyGroups,
  onUserTap: (group, index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VStoryViewer(
          storyGroups: storyGroups,
          initialGroupIndex: index,
          onClose: (_, __) => Navigator.pop(context),
          onComplete: (_, __) => Navigator.pop(context),
        ),
      ),
    );
  },
)
```

## Example App

The `example/` app includes tabs for Basic, Advanced, Vertical, Custom, and
Music setups. Open the **Music** tab to test duration policies, clip looping,
pause/resume, next/previous navigation, app lifecycle synchronization, and
audio mixing. On web, tap the speaker icon once to allow audible playback.

## Story Types

### VImageStory

Display static images from URL or local file.

```dart
VImageStory(
  url: 'https://example.com/image.jpg',      // Network URL
  // OR
  filePath: '/path/to/local/image.jpg',      // Local file
  caption: 'Beautiful sunset!',               // Optional caption
  duration: Duration(seconds: 7),             // Default: 5 seconds
  createdAt: DateTime.now(),
  isSeen: false,
  overlayBuilder: (context) => Positioned(    // Optional overlay
    bottom: 100,
    child: Text('Watermark', style: TextStyle(color: Colors.white)),
  ),
)
```

### VVideoStory

Auto-playing video with duration detection.

```dart
VVideoStory(
  url: 'https://example.com/video.mp4',
  // OR
  filePath: '/path/to/local/video.mp4',
  caption: 'Check this out!',
  duration: null,  // null = uses video's actual duration
  createdAt: DateTime.now(),
  isSeen: false,
)
```

**Features:**
- Auto-play when story becomes active
- Auto-pause on navigation, long-press, or app background
- Mute/unmute toggle (web starts muted for autoplay compliance)
- Optional caching on mobile platforms

### VTextStory

Text content with solid background color.

```dart
// Plain text
VTextStory(
  text: 'Hello World!',
  backgroundColor: Colors.purple,
  textStyle: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
  duration: Duration(seconds: 5),
  createdAt: DateTime.now(),
  isSeen: false,
)

// Rich text with TextSpan
VTextStory(
  text: '',
  richText: TextSpan(
    children: [
      TextSpan(text: 'Hello ', style: TextStyle(color: Colors.white)),
      TextSpan(text: 'World', style: TextStyle(color: Colors.yellow)),
    ],
  ),
  backgroundColor: Colors.blue,
  createdAt: DateTime.now(),
  isSeen: false,
)

// Custom text builder (e.g., for Markdown)
VTextStory(
  text: '# Hello\n**Bold** and *italic*',
  textBuilder: (context, text) => MarkdownBody(data: text),
  backgroundColor: Colors.black,
  createdAt: DateTime.now(),
  isSeen: false,
)
```

### Built-in Text Parsing

Enable automatic text parsing for markdown-style formatting, links, phones, emails, mentions, and hashtags - **no external packages required**:

```dart
VTextStory(
  text: 'Hello **World**! Contact @john at john@email.com or call +1234567890 #flutter',
  enableParsing: true,
  parserConfig: VTextParserConfig(
    // Tap callbacks
    onUrlTap: (url) => launchUrl(Uri.parse(url)),
    onPhoneTap: (phone) => launchUrl(Uri.parse('tel:$phone')),
    onEmailTap: (email) => launchUrl(Uri.parse('mailto:$email')),
    onMentionTap: (mention) => openProfile(mention), // 'john' (without @)
    onHashtagTap: (tag) => searchHashtag(tag),       // 'flutter' (without #)
  ),
  backgroundColor: Colors.purple,
  createdAt: DateTime.now(),
  isSeen: false,
)
```

**Supported Patterns:**

| Pattern | Syntax | Example |
|---------|--------|---------|
| Bold | `**text**` or `__text__` | **bold text** |
| Italic | `*text*` or `_text_` | *italic text* |
| Code | `` `code` `` | `inline code` |
| Link | `[text](url)` | [Click here](https://...) |
| URL | Auto-detected | https://example.com |
| Email | Auto-detected | user@example.com |
| Phone | Auto-detected | +1 (234) 567-8900 |
| Mention | `@username` | @john |
| Hashtag | `#tag` | #flutter |

**Custom Styling:**

```dart
VTextParserConfig(
  boldStyle: TextStyle(fontWeight: FontWeight.w900, color: Colors.yellow),
  italicStyle: TextStyle(fontStyle: FontStyle.italic, color: Colors.cyan),
  codeStyle: TextStyle(fontFamily: 'Courier', backgroundColor: Colors.black45),
  urlStyle: TextStyle(color: Colors.blue, decoration: TextDecoration.underline),
  phoneStyle: TextStyle(color: Colors.green),
  emailStyle: TextStyle(color: Colors.orange),
  mentionStyle: TextStyle(color: Colors.cyan, fontWeight: FontWeight.w600),
  hashtagStyle: TextStyle(color: Colors.pink, fontWeight: FontWeight.w600),
)
```

### VVoiceStory

Audio with visual progress slider.

```dart
VVoiceStory(
  url: 'https://example.com/voice.mp3',
  // OR
  filePath: '/path/to/local/audio.mp3',
  backgroundColor: Colors.indigo,
  caption: 'Voice message',
  duration: null,  // null = uses audio's actual duration
  createdAt: DateTime.now(),
  isSeen: false,
)
```

### Background Music

Attach optional music to any story through `VStoryMusic`. The viewer waits for
content and music readiness, uses one master progress timeline, and keeps music
aligned when pausing, resuming, tapping next/previous, or swiping groups.

```dart
VImageStory(
  url: 'https://example.com/photo.jpg',
  duration: Duration(seconds: 12),
  music: VStoryMusic(
    source: VPlatformFile.fromUrl(
      networkUrl: 'https://example.com/theme.mp3',
    ),
    clipStart: Duration(seconds: 5),
    clipEnd: Duration(seconds: 15),
    durationPolicy: VStoryMusicDurationPolicy.shortest,
    mixPolicy: VStoryMusicMixPolicy.duckOriginal,
    volume: 0.35,
    originalAudioVolume: 0.2,
    loop: true,
  ),
  createdAt: DateTime.now(),
  isSeen: false,
)
```

`VPlatformFile.fromUrl`, `.fromPath`, `.fromBytes`, and `.fromAssets` are
supported. Local paths are unavailable on web.

#### Duration policies

| Policy | Effective story duration |
| --- | --- |
| `keepStoryDuration` | Explicit story duration, detected media duration, or configured default |
| `matchMusicClip` | Selected music clip duration |
| `shortest` | Shorter of the story duration and selected music clip |

An explicit `VStoryItem.duration` always takes precedence over a duration
reported by video, voice, or custom content before the music policy is applied.

#### Playback and mixing

- Story progress is the master timeline. Music seeks back into alignment when
  drift exceeds the correction threshold.
- Hold, manual pause, reply/caption interactions, app backgrounding, group
  swipes, and next/previous navigation pause or stop music with the story.
- `mix` preserves original audio, `duckOriginal` lowers it, and
  `replaceOriginal` mutes it.
- Music failures call `onMusicError` and do not block story playback.
- Built-in video and voice players apply every mix policy. Custom content
  receives muted state for global mute and replace mode, but must implement
  numeric ducking itself.

### VCustomStory

Fully custom content with lifecycle control.

```dart
VCustomStory(
  contentBuilder: (context, isPaused, isMuted, onLoaded, onError) {
    return Lottie.network(
      'https://example.com/animation.json',
      repeat: false,
      animate: !isPaused,
      onLoaded: (composition) {
        onLoaded(composition.duration);  // MUST call when ready
      },
      errorBuilder: (_, __, error) {
        onError(error ?? 'Failed to load');
        return Icon(Icons.error);
      },
    );
  },
  caption: 'Custom animation',
  createdAt: DateTime.now(),
  isSeen: false,
)
```

**Important:** Your `contentBuilder` MUST:
1. Call `onLoaded(duration)` when content is ready (progress bar waits for this)
2. Call `onError(error)` if loading fails
3. Respond to `isPaused` to pause/resume animations
4. Respect `isMuted` for any audio content

## Configuration

### VStoryConfig

Full configuration for the story viewer.

```dart
VStoryViewer(
  storyGroups: groups,
  config: VStoryConfig(
    // Colors
    unseenGradient: [Colors.purple, Colors.pink],
    seenColor: Colors.grey,
    progressColor: Colors.white,
    progressBackgroundColor: Colors.white.withOpacity(0.3),

    // Timing
    defaultDuration: Duration(seconds: 5),
    networkTimeout: 30,
    maxRetries: 5,

    // Caching (mobile only)
    enableCaching: true,
    maxCacheSize: 500 * 1024 * 1024,  // 500MB
    maxCacheAge: Duration(days: 7),
    maxCacheObjects: 100,
    enablePreloading: true,
    groupScrollDirection: Axis.horizontal,

    // Visibility toggles
    showHeader: true,
    showProgressBar: true,
    showBackButton: true,
    showUserInfo: true,
    showMenuButton: true,
    showCloseButton: true,
    showReplyField: true,
    showEmojiButton: true,
    autoPauseOnBackground: true,
    hideStatusBar: true,

    // Internationalization
    texts: VStoryTexts(
      replyHint: 'Send message...',
      closeLabel: 'Close',
      // ... more texts
    ),
  ),
)
```

### Visibility Flags

| Flag | Default | Description |
|------|---------|-------------|
| `showHeader` | `true` | Show/hide entire header section |
| `showProgressBar` | `true` | Show/hide progress segments |
| `showBackButton` | `true` | Show/hide back arrow |
| `showUserInfo` | `true` | Show/hide avatar + name + time |
| `showMenuButton` | `true` | Show/hide three dots menu |
| `showCloseButton` | `true` | Show/hide X button |
| `showReplyField` | `true` | Show/hide reply input |
| `showEmojiButton` | `true` | Show/hide emoji picker |
| `autoPauseOnBackground` | `true` | Auto-pause when app backgrounds |
| `hideStatusBar` | `true` | Immersive mode (mobile) |

### Group Scroll Direction

Use `groupScrollDirection` to control how users move between story groups:

```dart
VStoryConfig(
  groupScrollDirection: Axis.vertical, // or Axis.horizontal
)
```

Notes:
- `Axis.horizontal` uses the 3D cube transition.
- `Axis.vertical` uses a standard PageView (no cube) and disables swipe up/down
  callbacks to avoid gesture conflicts.

### VStoryCircleConfig

Configuration for story circle appearance.

```dart
VStoryCircleList(
  storyGroups: groups,
  circleConfig: VStoryCircleConfig(
    size: 72,                         // Total circle size
    unseenColor: Color(0xFF4CAF50),   // Green for unseen
    seenColor: Color(0xFF808080),     // Gray for seen
    ringWidth: 3.0,                   // Ring thickness
    ringPadding: 3.0,                 // Gap between ring and avatar
    segmentGap: 0.08,                 // 8% gap between segments
  ),
)
```

### VStoryTexts (Internationalization)

```dart
VStoryTexts(
  replyHint: 'Send message...',
  pauseLabel: 'Pause',
  playLabel: 'Play',
  muteLabel: 'Mute',
  unmuteLabel: 'Unmute',
  closeLabel: 'Close',
  nextLabel: 'Next',
  previousLabel: 'Previous',
  sendLabel: 'Send',
  viewedLabel: 'Viewed',
  errorLoadingMedia: 'Failed to load media',
  tapToRetry: 'Tap to retry',
  backLabel: 'Back',
  menuLabel: 'Menu',
  emojiLabel: 'Emoji',
  keyboardLabel: 'Keyboard',
  noRecentEmojis: 'No recent emojis',
  searchEmoji: 'Search emoji',
)
```

## Custom Builders

Replace any component with your own implementation.

### Custom Header

```dart
VStoryConfig(
  headerBuilder: (context, user, item, onClose) => Row(
    children: [
      CircleAvatar(backgroundImage: NetworkImage(user.imageUrl)),
      SizedBox(width: 8),
      Text(user.name, style: TextStyle(color: Colors.white)),
      Spacer(),
      IconButton(
        icon: Icon(Icons.close, color: Colors.white),
        onPressed: onClose,
      ),
    ],
  ),
)
```

### Custom Footer

```dart
VStoryConfig(
  footerBuilder: (context, group, item, onReplyFocusChanged) => Padding(
    padding: EdgeInsets.all(16),
    child: Row(
      children: [
        Expanded(
          child: Focus(
            onFocusChange: onReplyFocusChanged,
            child: TextField(
              decoration: InputDecoration(hintText: 'Reply...'),
            ),
          ),
        ),
        SizedBox(width: 12),
        Icon(Icons.favorite_border, color: Colors.white),
        SizedBox(width: 16),
        Icon(Icons.share, color: Colors.white),
      ],
    ),
  ),
)
```

### Custom Progress Bar

```dart
VStoryConfig(
  progressBuilder: (context, count, index, progress) => Row(
    children: List.generate(count, (i) => Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 2),
        child: LinearProgressIndicator(
          value: i < index ? 1.0 : (i == index ? progress : 0.0),
          backgroundColor: Colors.grey,
          valueColor: AlwaysStoppedAnimation(Colors.white),
        ),
      ),
    )),
  ),
)
```

### Custom Content Builders

```dart
VStoryConfig(
  // Custom image loading
  imageBuilder: (context, story, onLoaded, onError) {
    return CachedNetworkImage(
      imageUrl: story.url!,
      fit: BoxFit.contain,
      imageBuilder: (_, provider) {
        onLoaded();
        return Image(image: provider);
      },
      errorWidget: (_, __, error) {
        onError(error);
        return Icon(Icons.error);
      },
    );
  },

  // Custom video player
  videoBuilder: (context, story, isPaused, isMuted, onLoaded, onError) {
    return BetterPlayer.network(
      story.url!,
      betterPlayerConfiguration: BetterPlayerConfiguration(
        autoPlay: !isPaused,
      ),
    );
  },

  // Custom loading widget
  loadingBuilder: (context) => Center(
    child: SpinKitWave(color: Colors.white),
  ),

  // Custom error widget
  errorBuilder: (context, error, retry) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.error, color: Colors.red),
      Text('Failed: $error'),
      ElevatedButton(onPressed: retry, child: Text('Retry')),
    ],
  ),
)
```

`onLoaded` and `onError` are safe to call from synchronous cache-hit builder
callbacks. The viewer defers its lifecycle update until the current widget
build completes.

## Callbacks

### VStoryViewer Callbacks

```dart
VStoryViewer(
  storyGroups: groups,

  // Called when all stories viewed
  onComplete: (group, item) => Navigator.pop(context),

  // Called when close button tapped
  onClose: (group, item) => Navigator.pop(context),

  // Called when story becomes visible (track seen state here)
  onStoryViewed: (group, item) {
    markAsSeen(group.user.id, item);
  },

  // Called on pause (long press, app background)
  onPause: (group, item) => pauseBackgroundMusic(),

  // Called on resume
  onResume: (group, item) => resumeBackgroundMusic(),

  // Called when story skipped via tap
  onSkip: (group, item) => analytics.logSkip(item),

  // Called when reply submitted
  onReply: (group, item, text) {
    sendReply(group.user.id, text);
  },

  // Called on progress updates (~60fps, throttled)
  onProgress: (group, item, progress) {
    print('Progress: ${(progress * 100).toInt()}%');
  },

  // Called when content fails to load
  onError: (group, item, error) {
    logError(error);
  },

  // Music errors are non-fatal
  onMusicError: (group, item, error) {
    logError(error);
  },

  // Called when content loaded
  onLoad: (group, item) {
    preloadNextContent();
  },

  // Called on swipe up gesture (horizontal group paging only)
  onSwipeUp: (group, item) {
    openLinkInBrowser();
  },

  // Called when user avatar/name tapped (async, pauses story)
  onUserTap: (group, item) async {
    await Navigator.push(context, UserProfileRoute(group.user));
    return true;  // Return true to resume, false to stay paused
  },

  // Called when menu button tapped (async, pauses story)
  onMenuTap: (group, item) async {
    final action = await showModalBottomSheet(...);
    if (action == 'report') reportStory(item);
    return true;  // Return true to resume
  },
)
```

## Gesture Controls

| Gesture | Action |
|---------|--------|
| Tap left side | Previous story |
| Tap right side | Next story |
| Long press | Pause story |
| Swipe left/right | Navigate between users (when horizontal) |
| Swipe up/down | Navigate between users (when vertical) |
| Swipe down | Close viewer (horizontal only) |
| Swipe up | Triggers `onSwipeUp` callback (horizontal only) |

## Keyboard Controls (Desktop/Web)

| Key | Action |
|-----|--------|
| Left Arrow | Previous story |
| Right Arrow | Next story |
| Space | Toggle pause/play |
| Escape | Close viewer |

## Story Expiry

Stories automatically expire 24 hours after `createdAt`:

```dart
final story = VImageStory(
  url: 'https://example.com/image.jpg',
  createdAt: DateTime.now().subtract(Duration(hours: 25)),
  isSeen: false,
);

print(story.isExpired);  // true - story is older than 24 hours
```

The viewer automatically filters expired stories. Use `VStoryGroup.validStories` to get non-expired stories.

## Tracking Seen State

The viewer does NOT automatically mark stories as seen. Track it yourself:

```dart
VStoryViewer(
  storyGroups: groups,
  onStoryViewed: (group, item) {
    // Update in your backend/database
    storyService.markAsSeen(
      userId: group.user.id,
      storyId: item.hashCode.toString(),
    );

    // Update local state
    setState(() {
      // Update isSeen in your data model
    });
  },
)
```

## Caching

Video and audio caching is supported on mobile platforms (Android/iOS):

```dart
VStoryConfig(
  enableCaching: true,                    // Enable caching
  maxCacheSize: 500 * 1024 * 1024,        // 500MB max cache size
  maxCacheAge: Duration(days: 7),         // Cache expires after 7 days
  maxCacheObjects: 100,                   // Max 100 cached files
  enablePreloading: true,                 // Preload next video/audio
)
```

**Note:** Web and desktop platforms always stream directly from URL (no caching).

## RTL Support

The viewer automatically adapts to RTL (right-to-left) text direction:

- Tap zones are mirrored (left = next, right = previous)
- Progress bar direction is preserved
- Text alignment follows system settings

## Complete Example

```dart
import 'package:material_ui/material_ui.dart';
import 'package:v_story_viewer/v_story_viewer.dart';

class StoryPage extends StatefulWidget {
  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  late List<VStoryGroup> storyGroups;

  @override
  void initState() {
    super.initState();
    storyGroups = _createStoryData();
  }

  List<VStoryGroup> _createStoryData() {
    return [
      VStoryGroup(
        user: VStoryUser(
          id: 'user_1',
          name: 'Alice',
          imageUrl: 'https://i.pravatar.cc/150?u=alice',
        ),
        stories: [
          VImageStory(
            url: 'https://picsum.photos/1080/1920?random=1',
            caption: 'Beautiful day!',
            createdAt: DateTime.now().subtract(Duration(hours: 2)),
            isSeen: false,
          ),
          VVideoStory(
            url: 'https://sample-videos.com/video321/mp4/720/big_buck_bunny_720p_1mb.mp4',
            caption: 'Fun video',
            createdAt: DateTime.now().subtract(Duration(hours: 1)),
            isSeen: false,
          ),
        ],
      ),
      VStoryGroup(
        user: VStoryUser(
          id: 'user_2',
          name: 'Bob',
          imageUrl: 'https://i.pravatar.cc/150?u=bob',
        ),
        stories: [
          VTextStory(
            text: 'Hello World!',
            backgroundColor: Colors.deepPurple,
            textStyle: TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
            createdAt: DateTime.now(),
            isSeen: false,
          ),
        ],
      ),
    ];
  }

  void _openViewer(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VStoryViewer(
          storyGroups: storyGroups,
          initialGroupIndex: index,
          config: VStoryConfig(
            showReplyField: true,
            progressColor: Colors.white,
          ),
          onStoryViewed: (group, item) {
            print('Viewed: ${group.user.name}');
          },
          onReply: (group, item, text) {
            print('Reply to ${group.user.name}: $text');
          },
          onComplete: (_, __) => Navigator.pop(context),
          onClose: (_, __) => Navigator.pop(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Stories')),
      body: Column(
        children: [
          VStoryCircleList(
            storyGroups: storyGroups,
            showUserName: true,
            circleConfig: VStoryCircleConfig(
              size: 80,
              unseenColor: Colors.green,
              seenColor: Colors.grey,
            ),
            onUserTap: (group, index) => _openViewer(index),
          ),
          // Rest of your content
        ],
      ),
    );
  }
}
```

## Dependencies

- [video_player](https://pub.dev/packages/video_player) - Video playback
- [extended_image](https://pub.dev/packages/extended_image) - Image loading with state callbacks
- [audioplayers](https://pub.dev/packages/audioplayers) - Audio playback
- [timeago](https://pub.dev/packages/timeago) - Relative time formatting
- [emoji_picker_flutter](https://pub.dev/packages/emoji_picker_flutter) - Emoji picker for replies
- [flutter_cache_manager](https://pub.dev/packages/flutter_cache_manager) - Media caching

## Platform Support

| Platform | Support |
|----------|---------|
| Android | Full support |
| iOS | Full support |
| Web | Full support (no caching) |
| Windows | Full support (no caching) |
| Linux | Full support (no caching) |
| macOS | Full support (no caching) |

## License

MIT License - see [LICENSE](LICENSE) for details.

## Author

**Hatem Ragap**
- Email: hatemragapdev@gmail.com
- GitHub: [github.com/hatemragap](https://github.com/hatemragab)

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Issues

Found a bug or have a feature request? Please open an issue on the [GitHub repository](https://github.com/v-chat-sdk/v_story_viewer/issues).

## Apple example targets

The bundled Apple examples target iOS 15 and macOS 12.

## Host-controlled story navigation and playback

`initialItemIndex` selects an item inside the initial group's `sortedStories`
list. It defaults to zero, and invalid group/item indices are rejected.

Set `VStoryConfig.enableGroupTransitions` to `false` for immediate group changes
from taps, keyboard navigation, automatic advance, and swipes. During a drag,
the current group remains stationary. A completed swipe switches groups on
release; short, cancelled, and boundary drags retain the current group.
Horizontal gestures respect RTL, and drag callbacks retain playback pauses.
When transitions are enabled, `enableCubeTransition: false` keeps ordinary page
sliding without the cube effect. Both options default to `true` and are
available in all configuration presets and `copyWith`.

Hosts that own navigation can set `closeRouteOnDismiss: false` and handle
`onClose`. The viewer then stops playback and reports dismissal once without
popping the host's route. The default remains `true` for existing consumers.

### Videos with a player-owned clock

Use `playerTimedVideoBuilder` when a custom renderer owns actual video playback
or trims a clip. It takes precedence over `config.videoBuilder` and receives:

```dart
Widget Function(
  BuildContext context,
  VVideoStory story,
  bool paused,
  bool muted,
  ValueChanged<Duration> onLoaded,
  ValueChanged<VStoryError> onError,
  ValueChanged<double> onPlaybackProgress,
)
```

The adapter must apply `paused`/`muted` to its player, call `onLoaded` with the
played clip's duration, and report normalized progress from `0.0` to `1.0`
relative to that clip. Actual playback progress updates the bar and reaching
`1.0` advances once. This mode runs no independent duration timer; time spent
buffering or paused must not advance the video story. The viewer ignores
paused, non-finite, and stale-session reports and clamps finite progress to the
valid range.

Background music uses the reported clip duration and progress for its elapsed
timeline, including pause/resume and drift synchronization. Existing duration
and music-duration policies continue to govern ordinary timer-driven stories;
the player owns auto-advance for videos using this builder. The renderer should
release its player when disposed, and a new playback session receives a new
widget subtree key.
