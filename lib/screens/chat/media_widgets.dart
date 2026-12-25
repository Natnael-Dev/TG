import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../data/media.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import 'devices.dart';
import 'painters.dart';

/// Width over height of a photo message. Attached photos keep theirs in the
/// seed, times 1000; samples derive it from the seed.
double photoAspect(Message m) => m.media == null
    ? PhotoArt.aspectFor(m.seed)
    : (m.seed > 0 ? (m.seed / 1000).clamp(0.5, 2.0) : 1);

class MissingMedia extends StatelessWidget {
  const MissingMedia({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFF4A5560),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.broken_image_outlined, color: Colors.white70, size: 36),
            Text('$label unavailable', style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
      );
}

/// A photo message's picture: the attached file or the generated sample.
class MessagePhoto extends StatelessWidget {
  const MessagePhoto(this.message, {super.key, this.fit = BoxFit.cover, this.cacheWidth});
  final Message message;
  final BoxFit fit;

  /// Decode width in pixels; by default enough for a bubble. A camera photo at
  /// full size takes tens of megabytes each.
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    if (message.media == null) return PhotoArt(seed: message.seed);
    final file = Media.resolve(message.media);
    if (file == null) return const MissingMedia(label: 'Photo');
    return Image.file(file,
        cacheWidth: cacheWidth ?? (300 * MediaQuery.devicePixelRatioOf(context)).round(),
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const MissingMedia(label: 'Photo'));
  }
}

/// Shown size of a message's file; samples without bytes get a made-up one.
String mediaSizeLabel(Message m) => m.fileSize > 0
    ? sizeLabel(m.fileSize)
    : m.type == MessageType.file
        ? '${120 + m.text.length * 37} KB'
        : sizeLabel(90000 + (m.seed * 26627 + m.id.length * 4099) % 400000);

/// The download arrow of a file not yet on the device. Tapping [start] fills a
/// short progress ring, after which [done] is called.
class DownloadButton extends StatefulWidget {
  const DownloadButton({super.key, required this.builder, required this.done, this.color});
  final Widget Function(VoidCallback start, Widget button) builder;
  final VoidCallback done;

  /// Circle colour.
  final Color? color;

  @override
  State<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<DownloadButton> {
  bool _loading = false;

  void _start() {
    if (!_loading) setState(() => _loading = true);
  }

  @override
  Widget build(BuildContext context) => widget.builder(
        _start,
        Container(
          width: 44,
          height: 44,
          decoration:
              BoxDecoration(shape: BoxShape.circle, color: widget.color ?? const Color(0x8C000000)),
          child: _loading
              ? TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.05, end: 1),
                  duration: const Duration(milliseconds: 600),
                  onEnd: widget.done,
                  builder: (_, v, _) => Stack(alignment: Alignment.center, children: [
                    CircularProgressIndicator(value: v, strokeWidth: 2.5, color: Colors.white),
                    const Icon(Icons.close, color: Colors.white, size: 20),
                  ]),
                )
              : const Icon(Icons.arrow_downward, color: Colors.white, size: 26),
        ),
      );
}

/// A photo or video that has not been downloaded: blurred, with its size.
class NotDownloaded extends StatelessWidget {
  const NotDownloaded({
    super.key,
    required this.message,
    required this.from,
    required this.onDownload,
    required this.child,
  });
  final Message message;

  /// Sender named beside the size; empty for none.
  final String from;
  final VoidCallback onDownload;
  final Widget child;

  String get _size {
    final label = mediaSizeLabel(message);
    final bytes = message.fileSize;
    // Telegram keeps one decimal here, e.g. "113.9 KB".
    return bytes >= 10240 && bytes < 1024 * 1024 ? '${(bytes / 1024).toStringAsFixed(1)} KB' : label;
  }

  @override
  Widget build(BuildContext context) => DownloadButton(
        done: onDownload,
        builder: (start, button) => Semantics(
          button: true,
          label: 'Download, $_size',
          child: GestureDetector(
            key: ValueKey('download-${message.id}'),
            onTap: start,
            child: Stack(fit: StackFit.expand, children: [
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22, tileMode: TileMode.clamp),
                child: child,
              ),
              const ColoredBox(color: Color(0x80000000)),
              Center(child: button),
              Positioned(
                left: 10,
                right: 10,
                top: 6,
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: _size),
                    if (from.isNotEmpty)
                      TextSpan(text: ' $from', style: const TextStyle(color: Color(0xFF6EC1FF))),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Still face of a video message: play button and length.
class VideoThumb extends StatelessWidget {
  const VideoThumb(this.message, {super.key});
  final Message message;

  @override
  Widget build(BuildContext context) {
    if (Media.resolve(message.media) == null) return const MissingMedia(label: 'Video');
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF48586B), Color(0xFF1C232C)])),
      ),
      const Center(
        child: CircleAvatar(
          radius: 24,
          backgroundColor: Color(0x80000000),
          child: Icon(Icons.play_arrow, color: Colors.white, size: 32),
        ),
      ),
      Positioned(
        left: 6,
        top: 6,
        child: DecoratedBox(
          decoration:
              BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(10)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(durationLabel(message.duration),
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ),
      ),
    ]);
  }
}

/// Full-screen video playback.
class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key, required this.file, this.title = ''});
  final File file;
  final String title;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  late final VideoHandle _video = ChatDevices.instance.video(widget.file);
  bool _ready = false, _failed = false;

  @override
  void initState() {
    super.initState();
    _video.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _video.play();
    }).catchError((Object e) {
      debugPrint('Video failed: $e');
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_video.playing) {
      _video.pause();
    } else {
      if (_video.position >= _video.duration) _video.seek(Duration.zero);
      _video.play();
    }
  }

  @override
  Widget build(BuildContext context) => DarkSystemBars(child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 18)),
        ),
        body: _failed
            ? const EmptyState(icon: Icons.videocam_off_outlined, title: 'Cannot play this video')
            : !_ready
                ? const Center(child: CircularProgressIndicator())
                : ListenableBuilder(
                    listenable: _video,
                    builder: (context, _) {
                      final total = _video.duration.inMilliseconds.clamp(1, 1 << 31);
                      final at = _video.position.inMilliseconds.clamp(0, total);
                      return SafeArea(
                        child: Column(children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _toggle,
                              child: Center(
                                child: AspectRatio(
                                    aspectRatio: _video.aspectRatio, child: _video.view()),
                              ),
                            ),
                          ),
                          Row(children: [
                            IconButton(
                              tooltip: _video.playing ? 'Pause' : 'Play',
                              color: Colors.white,
                              icon: Icon(_video.playing ? Icons.pause : Icons.play_arrow),
                              onPressed: _toggle,
                            ),
                            Text(durationLabel(at ~/ 1000),
                                style: const TextStyle(color: Colors.white)),
                            Expanded(
                              child: Slider(
                                value: at / total,
                                onChanged: (v) =>
                                    _video.seek(Duration(milliseconds: (v * total).round())),
                              ),
                            ),
                            Text(durationLabel(_video.duration.inSeconds),
                                style: const TextStyle(color: Colors.white)),
                            const SizedBox(width: 12),
                          ]),
                        ]),
                      );
                    },
                  ),
      ));
}

String sizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(bytes < 10240 ? 1 : 0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
