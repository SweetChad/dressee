import 'dart:io';

import 'photo_storage.dart';

/// Stores picked photos as files inside the application documents directory.
///
/// Picker files often live in a temporary cache that the OS can clear, so the
/// photo is copied to durable storage. Missing sources (for example in tests)
/// are returned unchanged, which keeps injected test paths working.
class FilePhotoStorage implements PhotoStorage, PhotoStorageDeleter {
  FilePhotoStorage(this.directory);

  final Directory directory;

  static final RegExp _safeExtension = RegExp(r'\.[A-Za-z0-9]{1,5}$');

  @override
  Future<String> persist(String sourcePath) async {
    if (sourcePath.startsWith('data:')) {
      return sourcePath;
    }
    final source = File(sourcePath);
    if (!await source.exists()) {
      return sourcePath;
    }
    if (_isInsideStorage(source)) {
      return sourcePath;
    }

    await directory.create(recursive: true);
    final extension = _extensionFor(sourcePath);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    var name = 'photo-$stamp$extension';
    var suffix = 1;
    while (await File(_join(directory.path, name)).exists()) {
      name = 'photo-$stamp-$suffix$extension';
      suffix += 1;
    }

    final temporary = File(_join(directory.path, '$name.tmp'));
    final destination = File(_join(directory.path, name));
    await source.copy(temporary.path);
    await temporary.rename(destination.path);
    return destination.path;
  }

  @override
  Future<void> delete(String path) async {
    if (path.startsWith('data:')) {
      return;
    }
    final file = File(path);
    if (!_isInsideStorage(file)) {
      return;
    }
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on Object catch (_) {
      // The item is already gone; failing cleanup must not surface an error.
    }
  }

  bool _isInsideStorage(File source) {
    final directoryPath = directory.absolute.path;
    final sourcePath = source.absolute.path;
    final prefix = directoryPath.endsWith(Platform.pathSeparator)
        ? directoryPath
        : '$directoryPath${Platform.pathSeparator}';
    return sourcePath.startsWith(prefix);
  }

  String _extensionFor(String sourcePath) {
    final separatorIndex = sourcePath.lastIndexOf(Platform.pathSeparator);
    final slashIndex = sourcePath.lastIndexOf('/');
    final start = separatorIndex > slashIndex ? separatorIndex : slashIndex;
    final baseName = start >= 0 ? sourcePath.substring(start + 1) : sourcePath;
    final match = _safeExtension.firstMatch(baseName);
    if (match == null) {
      return '.jpg';
    }
    return match.group(0)!.toLowerCase();
  }

  String _join(String directoryPath, String name) {
    if (directoryPath.endsWith(Platform.pathSeparator)) {
      return '$directoryPath$name';
    }
    return '$directoryPath${Platform.pathSeparator}$name';
  }
}
