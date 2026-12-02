// A story's media: found next to the story by the shared rule
// (media_paths.dart), or served from inside a bundle (.fmvpack) without
// unpacking it.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:nutria_fmv_player/core/media_paths.dart';
import 'package:nutria_fmv_protocol/bundle.dart';
import 'package:path/path.dart' as p;

/// Where the files a story mentions are, as the players open them.
abstract interface class StoryMedia {
  /// What the video and audio players open for [written] (a path as the
  /// story writes it): a file path or a URL. Not found: [written] itself,
  /// so the player's error names it.
  String playable(String written);

  /// The bytes of [written] (an image, a font), or `null` if not found.
  Future<Uint8List?> bytes(String written);

  /// The text of [written] (subtitles), or `null` if not found.
  Future<String?> text(String written);

  /// Lets go of what it holds (a bundle's server).
  Future<void> close();
}

/// Media as written (tests, and before a story is open).
class PlainMedia implements StoryMedia {
  const PlainMedia();

  @override
  String playable(String written) => written;

  @override
  Future<Uint8List?> bytes(String written) async => null;

  @override
  Future<String?> text(String written) async => null;

  @override
  Future<void> close() async {}
}

/// The media of a story in folder [storyDir], found by [mediaCandidates].
class FolderMedia implements StoryMedia {
  FolderMedia(this.storyDir);

  final String storyDir;
  final _found = <String, String>{};

  String? _locate(String written) => _found[written] ??=
      mediaCandidates(
        written,
        storyDir,
      ).where((path) => File(path).existsSync()).firstOrNull ??
      '';

  @override
  String playable(String written) {
    final found = _locate(written);
    return found == null || found.isEmpty ? written : found;
  }

  @override
  Future<Uint8List?> bytes(String written) async {
    final path = playable(written);
    try {
      return await File(path).readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<String?> text(String written) async {
    final data = await bytes(written);
    if (data == null) return null;
    try {
      return const Utf8Decoder().convert(data);
    } on FormatException {
      // Not UTF-8: byte by byte rather than not at all.
      return String.fromCharCodes(data);
    }
  }

  @override
  Future<void> close() async {}
}

/// The media inside [bundle], served on this computer only (127.0.0.1) to
/// the players, with byte ranges so they can seek.
class BundleMedia implements StoryMedia {
  BundleMedia._(this.bundle, this._server);

  final FmvBundle bundle;
  final HttpServer _server;

  /// Opens a server for [bundle]'s files.
  static Future<BundleMedia> serve(FmvBundle bundle) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final media = BundleMedia._(bundle, server);
    server.listen(media._handle);
    return media;
  }

  /// [written]'s name in the bundle: as written, else in `media`.
  String? _entry(String written) {
    final name = written
        .replaceAll(r'\', '/')
        .replaceFirst(RegExp(r'^\./'), '');
    if (bundle.entries.containsKey(name)) return name;
    final inMedia = '$kMediaFolder/${name.split('/').last}';
    return bundle.entries.containsKey(inMedia) ? inMedia : null;
  }

  @override
  String playable(String written) {
    final name = _entry(written);
    if (name == null) return written;
    final path = name.split('/').map(Uri.encodeComponent).join('/');
    return 'http://127.0.0.1:${_server.port}/$path';
  }

  @override
  Future<Uint8List?> bytes(String written) async {
    final name = _entry(written);
    return name == null ? null : bundle.read(name);
  }

  @override
  Future<String?> text(String written) async {
    final name = _entry(written);
    return name == null ? null : bundle.readText(name);
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    final name = Uri.decodeComponent(request.uri.path.substring(1));
    final entry = bundle.entries[name];
    if (entry == null ||
        (request.method != 'GET' && request.method != 'HEAD')) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }
    var start = 0;
    var end = entry.length - 1;
    final range = RegExp(
      r'bytes=(\d*)-(\d*)',
    ).firstMatch(request.headers.value(HttpHeaders.rangeHeader) ?? '');
    if (range != null) {
      final from = int.tryParse(range[1]!);
      final to = int.tryParse(range[2]!);
      if (from != null) {
        start = from;
        if (to != null) end = to < end ? to : end;
      } else if (to != null) {
        // The last [to] bytes.
        start = entry.length - to;
      }
      if (start > end || start >= entry.length) {
        response
          ..statusCode = HttpStatus.requestedRangeNotSatisfiable
          ..headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes */${entry.length}',
          );
        await response.close();
        return;
      }
      response
        ..statusCode = HttpStatus.partialContent
        ..headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-$end/${entry.length}',
        );
    }
    response.headers
      ..set(HttpHeaders.acceptRangesHeader, 'bytes')
      ..contentType = _contentType(name)
      ..contentLength = end - start + 1;
    if (request.method == 'HEAD') {
      await response.close();
      return;
    }
    try {
      await response.addStream(
        File(
          bundle.path,
        ).openRead(entry.offset + start, entry.offset + end + 1),
      );
    } on Object {
      // The player stopped reading (it seeks by opening another range).
    }
    try {
      await response.close();
    } on Object {
      // Already gone.
    }
  }

  static ContentType _contentType(String name) =>
      switch (p.extension(name).toLowerCase()) {
        '.mp4' || '.m4v' => ContentType('video', 'mp4'),
        '.webm' => ContentType('video', 'webm'),
        '.mkv' => ContentType('video', 'x-matroska'),
        '.mov' => ContentType('video', 'quicktime'),
        '.mp3' => ContentType('audio', 'mpeg'),
        '.ogg' || '.oga' => ContentType('audio', 'ogg'),
        '.wav' => ContentType('audio', 'wav'),
        '.flac' => ContentType('audio', 'flac'),
        '.m4a' || '.aac' => ContentType('audio', 'mp4'),
        '.png' => ContentType('image', 'png'),
        '.jpg' || '.jpeg' => ContentType('image', 'jpeg'),
        '.srt' => ContentType('text', 'plain', charset: 'utf-8'),
        _ => ContentType.binary,
      };

  @override
  Future<void> close() => _server.close(force: true);
}
