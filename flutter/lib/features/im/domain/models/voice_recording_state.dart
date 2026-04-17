class VoiceRecordingState {
  const VoiceRecordingState({
    required this.isRecording,
    required this.duration,
  });

  const VoiceRecordingState.idle()
    : isRecording = false,
      duration = Duration.zero;

  final bool isRecording;
  final Duration duration;
}
