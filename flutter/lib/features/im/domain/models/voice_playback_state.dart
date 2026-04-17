class VoicePlaybackState {
  const VoicePlaybackState({
    required this.messageId,
    required this.isPlaying,
    required this.position,
    required this.duration,
  });

  const VoicePlaybackState.idle()
    : messageId = null,
      isPlaying = false,
      position = Duration.zero,
      duration = Duration.zero;

  final String? messageId;
  final bool isPlaying;
  final Duration position;
  final Duration duration;

  VoicePlaybackState copyWith({
    Object? messageId = _sentinel,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
  }) {
    return VoicePlaybackState(
      messageId: identical(messageId, _sentinel)
          ? this.messageId
          : messageId as String?,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
    );
  }

  static const Object _sentinel = Object();
}
