// A video playing, with its subtitles, answers, "click to go on" and the
// pause menu over it.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/app/window.dart';
import 'package:nutria_fmv_player/services/video_engine.dart';
import 'package:nutria_fmv_player/ui/screens/choices_overlay.dart';
import 'package:nutria_fmv_player/ui/screens/pause_menu.dart';
import 'package:nutria_fmv_player/ui/screens/subtitles_overlay.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';

/// How a video fills the window.
BoxFit boxFitOf(FmvVideoFit fit) => switch (fit) {
  FmvVideoFit.fit => BoxFit.contain,
  FmvVideoFit.fitWidth || FmvVideoFit.fillWidth => BoxFit.fitWidth,
  FmvVideoFit.fitHeight || FmvVideoFit.fillHeight => BoxFit.fitHeight,
  FmvVideoFit.fill => BoxFit.cover,
  FmvVideoFit.stretch => BoxFit.fill,
};

/// A video playing, with what goes over it.
class PlayingView extends ConsumerWidget {
  const PlayingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(playthroughProvider.notifier);
    final nodeId = ref.watch(playthroughProvider.select((p) => p.nodeId));
    final paused = ref.watch(playthroughProvider.select((p) => p.paused));
    final waiting = ref.watch(
      playthroughProvider.select((p) => p.waitingAtEnd),
    );
    final story = notifier.story;
    final node = story?.node(nodeId);
    if (story == null || node == null) return const SizedBox.expand();
    final settings = story.settingsOf(node);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            // A click goes on after a video that waits at its end.
            onTap: notifier.continueAtEnd,
            onDoubleTap: ref.read(fullScreenProvider.notifier).toggle,
            child: ref
                .read(videoEngineProvider)
                .view(boxFitOf(settings.videoFit)),
          ),
        ),
        Positioned.fill(child: SubtitlesOverlay(node: node)),
        if (node.isBranched) const Positioned.fill(child: ChoicesOverlay()),
        if (waiting && !node.isBranched)
          const Positioned(
            right: 24,
            bottom: 24,
            child: Text(
              'Click to go on',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ),
        if (paused) const Positioned.fill(child: PauseMenu()),
      ],
    );
  }
}
