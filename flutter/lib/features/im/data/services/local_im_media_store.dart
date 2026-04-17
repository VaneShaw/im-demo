import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/models/image_attachment.dart';
import '../../domain/models/voice_attachment.dart';

class LocalImMediaStore {
  Future<String> persistImage(ImageAttachment attachment) async {
    final sourcePath = attachment.sourcePath;
    if (sourcePath == null || sourcePath.isEmpty) {
      throw StateError('Image attachment does not contain a source file path.');
    }

    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw StateError('Image source file does not exist: $sourcePath');
    }

    final destination = await _createDestinationFile(
      subdirectory: 'images',
      originalName: attachment.name,
      fallbackExtension: _extensionFromPath(sourcePath, '.jpg'),
    );
    await sourceFile.copy(destination.path);
    return destination.path;
  }

  Future<String> persistVoice(VoiceAttachment attachment) async {
    final sourceFile = File(attachment.filePath);
    if (!await sourceFile.exists()) {
      throw StateError(
        'Voice source file does not exist: ${attachment.filePath}',
      );
    }

    final destination = await _createDestinationFile(
      subdirectory: 'voices',
      originalName: attachment.fileName,
      fallbackExtension: _extensionFromPath(attachment.filePath, '.m4a'),
    );
    await sourceFile.copy(destination.path);
    return destination.path;
  }

  Future<File> _createDestinationFile({
    required String subdirectory,
    required String originalName,
    required String fallbackExtension,
  }) async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/im_media/$subdirectory');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final safeName = _sanitizeFileName(originalName);
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final extension = _extensionFromPath(safeName, fallbackExtension);
    final fileName = '${timestamp}_$safeName';
    final normalizedName = fileName.endsWith(extension)
        ? fileName
        : '$fileName$extension';
    return File('${directory.path}/$normalizedName');
  }

  String _sanitizeFileName(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return 'media';
    }

    return trimmed.replaceAll(RegExp(r'[^\w\.\-]+'), '_');
  }

  String _extensionFromPath(String input, String fallback) {
    final dotIndex = input.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == input.length - 1) {
      return fallback;
    }
    return input.substring(dotIndex);
  }
}
