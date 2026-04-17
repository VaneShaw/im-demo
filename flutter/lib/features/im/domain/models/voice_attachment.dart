class VoiceAttachment {
  const VoiceAttachment({
    required this.fileName,
    required this.filePath,
    required this.duration,
  });

  final String fileName;
  final String filePath;
  final Duration duration;
}
