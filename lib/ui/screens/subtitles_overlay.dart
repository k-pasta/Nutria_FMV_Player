// The subtitles of the playing video.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/app/settings.dart';
import 'package:nutria_fmv_player/ui/screens/player_screen.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';

/// The subtitle cues of the file at [path] (as the story writes it), or
/// `null` if it can't be read. Gone when not shown, so another story's file
/// of the same name is read anew.
final subtitleCuesProvider = FutureProvider.autoDispose
    .family<List<FmvSubtitleCue>?, String>((ref, path) async {
      final text = await ref
          .read(playthroughProvider.notifier)
          .media
          .text(path);
      return text == null ? null : parseSrt(text);
    });

/// The subtitles of the playing video, in the viewer's language, as the
/// story's subtitles screen designs them (or the Player's own look).
class SubtitlesOverlay extends ConsumerWidget {
  const SubtitlesOverlay({super.key, required this.node});

  final FmvNode node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choice = ref.watch(settingsProvider.select((s) => s.subtitles));
    if (choice == kSubtitlesOff) return const SizedBox.shrink();
    final path =
        (choice == null ? null : node.subtitleTracks[choice]) ?? node.subtitles;
    if (path == null) return const SizedBox.shrink();
    final cues = ref.watch(subtitleCuesProvider(path)).value;
    if (cues == null) return const SizedBox.shrink();
    final position = ref.watch(playthroughProvider.select((p) => p.position));
    final cue = cues
        .where((c) => c.start <= position && position < c.end)
        .firstOrNull;
    if (cue == null) return const SizedBox.shrink();
    // Designed in the Maker: its "caption" element, where and how it is.
    final design = ref
        .read(playthroughProvider.notifier)
        .story
        ?.project
        .subtitlesScreen;
    if (design != null && !design.isEmpty) {
      return PlayerScreen(
        screen: design,
        content: ScreenContent(caption: cue.text),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: const Alignment(0, 0.82),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text.rich(
            markdownSpan(
              cue.text,
              TextStyle(
                color: Colors.white,
                fontSize: constraints.maxHeight * 0.04,
                height: 1.25,
              ),
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
