import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Files the user attaches. Messages and profiles store only the file name, so
/// references survive the app's directory moving between installs.
class Media {
  static Directory? _dir;

  /// Called at launch. Tests point this at a temporary directory.
  static Future<void> init([Directory? directory]) async {
    final base = directory ??
        Directory('${(await getApplicationDocumentsDirectory()).path}/media');
    _dir = await base.create(recursive: true);
  }

  static int _seq = 0;

  /// A fresh, not yet existing file, e.g. for a voice recording.
  static File newFile(String extension) => File(
      '${_dir!.path}/${DateTime.now().microsecondsSinceEpoch}-${_seq++}.$extension');

  /// Copies a picked file into app storage and returns its reference.
  static Future<String> import(String sourcePath) async {
    final name = sourcePath.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final target = newFile(dot < 0 ? 'bin' : name.substring(dot + 1).toLowerCase());
    await File(sourcePath).copy(target.path);
    return nameOf(target);
  }

  static String nameOf(File f) => f.uri.pathSegments.last;

  /// The file behind a reference, or null if it is missing.
  static File? resolve(String? reference) {
    if (reference == null || _dir == null) return null;
    final f = File('${_dir!.path}/$reference');
    return f.existsSync() ? f : null;
  }
}
