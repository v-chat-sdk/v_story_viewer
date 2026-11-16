# Repository Guidelines

## Project Structure & Module Organization

The package API is exported from `lib/v_story_viewer.dart`; keep implementation details under `lib/src/`. Source is grouped by responsibility: `models/`, `controllers/`, `widgets/`, `painters/`, `transitions/`, and `utils/`. Package tests live in `test/`. Use `example/` as the runnable integration and visual test app, with demo screens in `example/lib/`. README images belong in `images/`, while design notes are kept in `ai/`. Do not edit generated platform registrants or files under `build/`.

## Flutter 3.50 verification workflow

Use the installed project-compatible Flutter 3.50/Dart 3.14 SDK. Keep direct `material_ui`/`cupertino_ui` dependencies consistent with their imports; design widgets no longer come from `flutter/material.dart` or `flutter/cupertino.dart`. Prefer neutral Flutter libraries when design widgets are unnecessary. Preserve this project's architecture and public contracts.

Resolve dependencies from each affected package root with `flutter pub get --no-example`. For a design migration, run `dart fix --apply --code=migrate_design_widgets` and review its output. After every code edit, run these commands sequentially from the affected package root:

```sh
dart fix --apply
dart format .
flutter analyze
```

Fix and format must finish before analysis or tests. Analyzer-only verification is the default. Run a focused test or build when requested or needed to prove a specific behavior change; choose the smallest useful check. Passing analysis does not prove runtime, provider, native linking, or integration behavior. Never suppress maintained-source diagnostics to obtain a pass. Preserve tool-owned generated files.

Existing web runners: `example`. When a run is requested, use the existing web development workflow with one explicitly selected target and port, then inspect it with Playwright MCP. An explicitly requested `flutter build web` is a compile check, separate from the development run. Do not add web targets merely to validate a migration.

Use a reachable physical Android device only when web is unsupported and device execution is requested. No emulator or simulator is authorized. This Linux VPS cannot execute native iOS/macOS builds or assume access to a phone attached to the Mac. Observe the global 500 MB download rule and preserve existing edits, credentials, caches, and running sessions. Do not push, publish, deploy, or run native builds without task authorization.

Use one handwritten class/widget per file; a StatefulWidget and its paired State may share a file. Apply SOLID without speculative abstractions. Keep UI, coordination, domain behavior, transport, persistence, and provider mechanics in their existing layers; use explicit types and correct async ownership/disposal. Do not impose another project’s state management or architecture.


## Coding Style & Naming Conventions

Use idiomatic, null-safe Dart with 2-space indentation. Name types with `UpperCamelCase`, members with `lowerCamelCase`, and files with `snake_case.dart`. Prefer `const` constructors, immutable configuration objects, and focused widgets. Keep public types documented and exported through `lib/v_story_viewer.dart`; avoid exposing internal helpers. Preserve the sealed story-model design and exhaustive switch handling when adding a story variant. Reuse Flutter primitives and existing dependencies before introducing packages.

## Testing Guidelines

Use `flutter_test`. Name files `*_test.dart`, group tests by public type or widget, and write behavior-focused test names such as `sortedStories puts unseen first`. Cover model rules, controller state transitions, error paths, and changed widget interactions. Add or update example-app widget tests for integration behavior. No numeric coverage gate is configured, but changed logic should have regression coverage.

## Commit & Pull Request Guidelines

Follow the repository’s Conventional Commit style: `feat:`, `fix:`, `docs:`, or `chore:` followed by a concise imperative summary. Pull requests should explain behavior and compatibility impact, link relevant issues, list validation commands, and include screenshots or GIFs for visual changes. Update `README.md` and `CHANGELOG.md` for user-facing API or behavior changes.

## Scope & Safety

This package owns story UI and local state, not backend services. Preserve the 24-hour expiry, seen-state callback ownership, and cross-platform behavior. Never commit credentials, local environment files, generated output, or device-specific data.

## Local package migration dependencies

The development overrides in `pubspec_overrides.yaml`, `example/pubspec_overrides.yaml` point to migrated sibling packages in the organized workspace. Keep the relative layout when developing this migration. Hosted releases may still expose legacy Material theme types. Before distributing a checkout independently, release compatible dependency versions and update its hosted constraints; do not publish local paths or force incompatible overrides.
