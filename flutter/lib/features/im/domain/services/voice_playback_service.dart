import '../models/voice_playback_state.dart';

abstract class VoicePlaybackService {
  Stream<VoicePlaybackState> watchPlaybackState();

  Future<void> togglePlayback({
    required String messageId,
    required String filePath,
  });

  Future<void> stop();
}
