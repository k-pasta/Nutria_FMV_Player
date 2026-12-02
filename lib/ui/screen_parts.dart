// What the Player adds to the shared screen drawing (nutria_fmv_screens):
// loading a story's font files, and image or video backgrounds.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/services/story_media.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';

/// The font family a font file of the story is loaded under, or `null` if
/// it can't be.
final fontFamilyProvider = FutureProvider.family<String?, String>((
  ref,
  path,
) async {
  try {
    final media = ref.read(playthroughProvider.notifier).media;
    final bytes = await media.bytes(path);
    if (bytes == null) return null;
    // Named after where it really is: another story's font of the same
    // name is another family.
    final family = 'story-font-${media.playable(path).hashCode}';
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    return family;
  } on Object {
    return null;
  }
});

/// The families the font files of [screen]'s styles are loaded under (a
/// font still loading is left out: its text uses the built-in font).
Map<String, String> loadedFonts(WidgetRef ref, FmvMenuScreen screen) {
  final fonts = <String, String>{};
  for (final element in screen.elements) {
    final path = element.style.font;
    if (path == null || fonts.containsKey(path)) continue;
    final family = ref.watch(fontFamilyProvider(path)).value;
    if (family != null) fonts[path] = family;
  }
  return fonts;
}

/// The background of [screen], or `null` without one.
Widget? backgroundOf(FmvMenuScreen screen) => switch (screen.background) {
  final path? => StoryBackground(key: ValueKey(path), path: path),
  null => null,
};

/// An image, or a video looping without sound, from the story's media.
class StoryBackground extends ConsumerStatefulWidget {
  const StoryBackground({super.key, required this.path});

  final String path;

  @override
  ConsumerState<StoryBackground> createState() => _StoryBackgroundState();
}

class _StoryBackgroundState extends ConsumerState<StoryBackground> {
  Player? _player;
  VideoController? _controller;
  late final StoryMedia _media = ref.read(playthroughProvider.notifier).media;
  late final Future<Uint8List?> _image = _media.bytes(widget.path);

  static const _images = {'png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp'};

  bool get _isImage =>
      _images.contains(widget.path.split('.').last.toLowerCase());

  @override
  void initState() {
    super.initState();
    if (!_isImage) {
      final player = Player();
      _player = player;
      _controller = VideoController(player);
      player
        ..setVolume(0)
        ..setPlaylistMode(PlaylistMode.single)
        ..open(Media(_media.playable(widget.path)));
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return FutureBuilder(
        future: _image,
        builder: (context, snapshot) => switch (snapshot.data) {
          final bytes? => Image.memory(
            bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          null => const SizedBox.shrink(),
        },
      );
    }
    return Video(
      controller: controller,
      controls: NoVideoControls,
      fit: BoxFit.cover,
    );
  }
}
