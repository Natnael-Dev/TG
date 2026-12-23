import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

/// A file chosen or captured on the device, before it is copied into the app.
typedef Picked = ({String path, String name});

abstract class VoiceRecorder {
  /// False if there is no microphone or permission was refused.
  Future<bool> start(String path);
  Future<void> stop();
  Future<void> cancel();
  void dispose();
}

abstract class AudioHandle {
  Stream<Duration> get position;
  Stream<void> get completed;
  Future<void> play(String path, double rate);
  Future<void> pause();
  Future<void> resume();
  Future<void> setRate(double rate);
  void dispose();
}

/// Notifies when the position or playing state changes.
abstract class VideoHandle extends ChangeNotifier {
  Future<void> initialize();
  Duration get duration;
  Duration get position;
  bool get playing;
  double get aspectRatio;
  Widget view();
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);
}

/// Everything the chat needs from plugins, replaceable in tests.
/// Cancelled pickers return null or an empty list; failures throw.
abstract class ChatDevices {
  static ChatDevices instance = PluginDevices();

  Future<List<Picked>> pickImages();
  Future<Picked?> takePhoto();
  Future<Picked?> pickVideo({required bool camera});
  Future<List<Picked>> pickFiles({required bool audio});

  /// What was picked while Android had destroyed the app, once.
  Future<List<Picked>> lostPicks() async => const [];

  /// Width over height, or null if the file is not a readable image.
  Future<double?> imageAspect(String path);

  /// Length of an audio or video file, or null if it cannot be read.
  Future<Duration?> mediaDuration(String path, {required bool video});
  VoiceRecorder recorder();
  AudioHandle audio();
  VideoHandle video(File file);
}

class PluginDevices extends ChatDevices {
  final _images = ImagePicker();

  Picked? _picked(XFile? f) => f == null ? null : (path: f.path, name: f.name);

  @override
  Future<List<Picked>> pickImages() async =>
      [for (final f in await _images.pickMultiImage()) (path: f.path, name: f.name)];

  @override
  Future<Picked?> takePhoto() async => _picked(await _images.pickImage(source: ImageSource.camera));

  @override
  Future<Picked?> pickVideo({required bool camera}) async => _picked(
      await _images.pickVideo(source: camera ? ImageSource.camera : ImageSource.gallery));

  @override
  Future<List<Picked>> pickFiles({required bool audio}) async => [
        for (final f in await FilePicker.pickFiles(type: audio ? FileType.audio : FileType.any))
          if (f.path != null) (path: f.path!, name: f.name)
      ];

  @override
  Future<List<Picked>> lostPicks() async {
    if (!Platform.isAndroid) return const [];
    final lost = await _images.retrieveLostData();
    final files = lost.files ?? [?lost.file];
    return [for (final f in files) (path: f.path, name: f.name)];
  }

  @override
  Future<double?> imageAspect(String path) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromFilePath(path);
      // Decoding (small) rather than reading the header honours rotation.
      final codec = await ui.instantiateImageCodecFromBuffer(buffer, targetWidth: 64);
      final image = (await codec.getNextFrame()).image;
      final aspect = image.width / image.height;
      image.dispose();
      codec.dispose();
      return aspect;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Duration?> mediaDuration(String path, {required bool video}) async {
    VideoPlayerController? v;
    AudioPlayer? a;
    try {
      if (video) {
        v = VideoPlayerController.file(File(path));
        await v.initialize().timeout(const Duration(seconds: 8));
        return v.value.duration;
      }
      a = AudioPlayer();
      await a.setSource(DeviceFileSource(path)).timeout(const Duration(seconds: 8));
      return await a.getDuration();
    } catch (_) {
      return null;
    } finally {
      await v?.dispose();
      await a?.dispose();
    }
  }

  @override
  VoiceRecorder recorder() => _Recorder();

  @override
  AudioHandle audio() => _Audio();

  @override
  VideoHandle video(File file) => _Video(file);
}

class _Recorder implements VoiceRecorder {
  AudioRecorder? _r;

  @override
  Future<bool> start(String path) async {
    try {
      final r = _r ??= AudioRecorder();
      if (!await r.hasPermission()) return false;
      await r.start(const RecordConfig(), path: path);
      return true;
    } catch (e) {
      debugPrint('Recording unavailable: $e');
      return false;
    }
  }

  @override
  Future<void> stop() async => _r?.stop();

  @override
  Future<void> cancel() async => _r?.cancel();

  @override
  void dispose() => _r?.dispose().ignore();
}

class _Audio implements AudioHandle {
  final _p = AudioPlayer();

  @override
  Stream<Duration> get position => _p.onPositionChanged;
  @override
  Stream<void> get completed => _p.onPlayerComplete;

  @override
  Future<void> play(String path, double rate) async {
    await _p.play(DeviceFileSource(path));
    await _p.setPlaybackRate(rate);
  }

  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> resume() => _p.resume();
  @override
  Future<void> setRate(double rate) => _p.setPlaybackRate(rate);
  @override
  void dispose() => _p.dispose().ignore();
}

class _Video extends VideoHandle {
  _Video(File file) : _c = VideoPlayerController.file(file) {
    _c.addListener(notifyListeners);
  }
  final VideoPlayerController _c;

  @override
  Future<void> initialize() => _c.initialize();
  @override
  Duration get duration => _c.value.duration;
  @override
  Duration get position => _c.value.position;
  @override
  bool get playing => _c.value.isPlaying;
  @override
  double get aspectRatio => _c.value.aspectRatio;
  @override
  Widget view() => VideoPlayer(_c);
  @override
  Future<void> play() => _c.play();
  @override
  Future<void> pause() => _c.pause();
  @override
  Future<void> seek(Duration to) => _c.seekTo(to);

  @override
  void dispose() {
    _c.removeListener(notifyListeners);
    _c.dispose().ignore();
    super.dispose();
  }
}
