# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Nutria FMV Player is a GPLv3 Flutter **desktop** app (Windows is the main target) that plays interactive movies (`.fmv` files) made with Nutria FMV Maker (separate repo, `k-pasta/Nutria_FMV_Maker`). It shows the story's main menu, plays its videos, shows the answers over them, runs its logic (variables), plays music and subtitles, and has a pause menu with saving and loading.

The Player is a thin app around packages that live in the Maker repo and come from GitHub (`git:` with `path:`), pinned to a commit by `pubspec.lock`, so this repo builds on its own:
- `nutria_fmv_playback` (Flutter): the Player itself (playing a story, its menus, music, saves; see its own files). The Maker's Play mode and the Android app use it too.
- `nutria_fmv_screens` (Flutter): draws designed screens exactly as the Maker's designer does, and ships the built-in fonts.
- `nutria_fmv_protocol` (pure Dart): the `.fmv` format and the rules both apps share (media lookup, answer timing).

How to work with them:
- The packages depend on each other by path, so `pubspec.yaml` also pins the protocol and the screens package under `dependency_overrides` (otherwise pub sees two sources).
- After a change is pushed to the Maker's `main`, run `flutter pub upgrade nutria_fmv_playback nutria_fmv_protocol nutria_fmv_screens`.
- To work on both repos at once, create a `pubspec_overrides.yaml` (git-ignored) with `dependency_overrides:` giving the three packages as `path: ../../Nutria_FMV_Maker/packages/<name>`, plus `gamepads_windows: 0.1.4+1` (the file replaces the pubspec's overrides). Delete it again before committing, or the lock file records the local paths.
- The Player's tests are the playback package's (`flutter test` there).

## Commands

```sh
flutter pub get
flutter run -d windows                # or: flutter run -d windows -a "C:\path\story.fmv"
flutter analyze
flutter test
```

## Architecture

```
lib/
  main.dart            starts media_kit and the window, gives the package its services
                       (LocalStoryFiles, DesktopWindow), opens a story passed on the
                       command line, and shows PlayerHome inside PlayerKeys
  desktop_window.dart  PlayerWindow for the desktop (window_manager): full screen, quit
```

- **A game:** the Maker's "Export as a game" copies this app's release build, renamed after the story, with `story.fmvpack` (or `<exe name>.fmvpack`) next to it. Started with no arguments next to such a file, the Player plays it straight away, with no "Open a story" button (`canOpenStoriesProvider`), and the window takes the story's title. The Maker builds its copy with its `tool/bundle_runtime.ps1`.
- The version info in `windows/runner/Runner.rc` (company, description, copyright) is what every game's file properties show.

Everything else (playback, music, saves, the screens) is in `nutria_fmv_playback`. Its own layout is the one this app used to have: `core/` (Story, MusicDirector, SaveGame), `services/` (video and audio engines, StoryFiles, StoryMedia), `app/` (PlaythroughNotifier, settings, the window interface), `ui/` (PlayerHome and the screens).

## Conventions

The same as the Maker's: `package:material_ui/material_ui.dart` instead of material.dart, package imports only, a one-line `//` header per file, `///` docs on public types, comment the *why*, keep `flutter analyze` clean (`analysis_options.yaml` has the lints).
