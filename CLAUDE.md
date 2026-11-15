# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Flutter package (`v_story_viewer` on pub.dev) for WhatsApp/Instagram-style story viewing: image, video, text, voice, and fully custom stories with 3D cube transitions. Pure UI + local state — no backend calls; the host app owns seen-state and persistence via callbacks. Contributor guidance also lives in `AGENTS.md`.

## Commands

```bash
flutter pub get                                  # install deps
flutter analyze                                  # lint (flutter_lints defaults, no custom rules)
flutter test                                     # run tests (single file: test/v_story_viewer_test.dart)
flutter test --plain-name "<test name>"          # run one test by name
dart format lib test example/lib                 # format
cd example && flutter pub get && flutter run -d <device>   # demo app
```

The `example/` app is the integration/visual test surface — tabs for basic, advanced, custom-content, and vertical-paging demos. Run it to verify gesture/media behavior; unit tests only cover models and controller.

## Architecture

Public API is exported only through `lib/v_story_viewer.dart`; everything under `lib/src/` is implementation. Never expose internal helpers directly.

- **Models** (`src/models/`)
  - `v_story_item.dart` — `sealed class VStoryItem` with five `final` subclasses: `VImageStory`, `VVideoStory`, `VTextStory`, `VVoiceStory`, `VCustomStory`. Content rendering selects via exhaustive `switch`; adding a variant means updating every switch (compiler enforces) plus the content widget set.
  - `v_story_error.dart` — `sealed class VStoryError` (Load/Network/Timeout/Cache/Format/Permission), surfaced through `onError` and `errorBuilder`.
  - `v_story_config.dart` — `VStoryConfig`: visibility flags, cache limits, `groupScrollDirection`, `VStoryTexts` (i18n strings), and all customization builder typedefs (loading, error, header, footer, progress, image, video, voice). Has named presets `.forOwner()`, `.forViewer()`, `.minimal()` — a new config field must be threaded through the default constructor, all three presets, and `copyWith`.
- **Controller** (`src/controllers/story_controller.dart`) — internal `ChangeNotifier` holding group/item index, `StoryState` (loading/playing/paused/error), and progress. Users interact via `VStoryViewer` callbacks, not the controller.
- **Viewer** (`src/widgets/v_story_viewer.dart`, ~1200 lines) — the orchestrator. Owns the progress `AnimationController`, pointer-based tap-vs-hold detection (200 ms / 20 px thresholds), keyboard controls (arrows/space/escape), `AppLifecycleListener` for background pause, preload queue (max 2 concurrent), and immersive system UI mode.
- **Content widgets** (`src/widgets/content/`) — one widget per story type: `extended_image` (images, load-state callbacks), `video_player`, `audioplayers`.
- **Cache** (`src/utils/story_cache_manager.dart`) — `flutter_cache_manager` wrapper. Mobile-only (`StoryCacheManager.isCachingSupported`); web/desktop always stream from URL.
- **Text parser** (`src/utils/text_parser.dart`) — regex-based, zero-dependency parsing for `VTextStory` (`enableParsing: true`): bold/italic/code, URLs, emails, phones, @mentions, #hashtags, with per-type tap callbacks and styles in `VTextParserConfig`.
- **Transitions** (`src/transitions/cube_page_view.dart`) — Matrix4 perspective cube between user groups, bouncing physics.

### Load contract (core invariant)

Progress never advances until content reports ready. Every content widget — and every custom `imageBuilder` / `videoBuilder` / `voiceBuilder` / `VCustomStory.contentBuilder` — receives an `onLoaded` callback and MUST call it: video/voice pass real media duration, custom passes a duration or `null` (falls back to `config.defaultDuration`). If `onLoaded` is never called, the story never advances. Failures go through `onError` → exponential backoff retry (1s, 2s, 4s, 8s, 16s) → auto-skip 5s after final failure.

### Sorted-order indexing

`StoryController` navigates `VStoryGroup.sortedStories` — unseen first, then seen, expired filtered out — NOT the raw `stories` list. The `item` passed to callbacks refers to that sorted order. `previousGroup()` lands on the LAST story of the previous group (Instagram behavior).

### Vertical mode caveat

`groupScrollDirection: Axis.vertical` replaces the cube with a plain `PageView` and disables swipe-up/down callbacks (gesture conflict).

## Conventions

- Callbacks pass rich objects `(VStoryGroup group, VStoryItem item, ...)` — never bare indexes.
- `onUserTap` / `onMenuTap` return `Future<bool>`: viewer pauses until the future completes; the returned bool decides whether playback resumes.
- The viewer never mutates `isSeen` — host app tracks it via `onStoryViewed` and rebuilds groups.
- 24h expiry from `createdAt`, computed in UTC (`isExpired`).
- RTL: left/right tap zones swap based on `Directionality.of(context)`.
- Prefer Flutter built-ins (`LinearProgressIndicator`, `Slider`, `AnimationController`) and existing deps before adding packages.
- Media controllers dispose immediately on navigation, re-initialize on return; no preloading of the next user's content beyond the bounded preload queue.
- Max 20 ring segments in `VStoryCircle` (performance).
- Models are immutable with `copyWith`; keep `const` constructors.
- Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`). User-facing changes update `README.md`, `CHANGELOG.md`, and the `pubspec.yaml` version together.

## Rules

1. No backend APIs — UI + state management only.
2. Preserve the sealed-class + exhaustive-switch design for story types and errors.
3. New public types must be exported from `lib/v_story_viewer.dart` and doc-commented.
4. **Always ask clarifying questions** before coding to get a very clear understanding of the requirement — this is very important.
