import '../models/voice_attachment.dart';
import '../models/voice_recording_state.dart';

abstract class VoiceRecorderService {
  Stream<VoiceRecordingState> watchRecordingState();

  Future<bool> startRecording();

  Future<VoiceAttachment?> stopRecording();

  Future<void> cancelRecording();
}
