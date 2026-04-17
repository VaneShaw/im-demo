import 'dart:async';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../domain/models/voice_attachment.dart';
import '../../domain/models/voice_recording_state.dart';
import '../../domain/services/voice_recorder_service.dart';

class DeviceVoiceRecorderService implements VoiceRecorderService {
  DeviceVoiceRecorderService({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  final StreamController<VoiceRecordingState> _stateController =
      StreamController<VoiceRecordingState>.broadcast();

  VoiceRecordingState _state = const VoiceRecordingState.idle();
  Stopwatch? _stopwatch;
  Timer? _ticker;
  String? _currentFileName;

  @override
  Stream<VoiceRecordingState> watchRecordingState() {
    Future<void>.microtask(() => _stateController.add(_state));
    return _stateController.stream;
  }

  @override
  Future<bool> startRecording() async {
    if (_state.isRecording) {
      return true;
    }

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      return false;
    }

    final directory = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'voice_$timestamp.m4a';
    final path = '${directory.path}/$fileName';

    _currentFileName = fileName;
    _stopwatch = Stopwatch()..start();
    _state = const VoiceRecordingState(
      isRecording: true,
      duration: Duration.zero,
    );
    _stateController.add(_state);

    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: path,
      );
    } catch (_) {
      _resetState();
      rethrow;
    }

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final duration = _stopwatch?.elapsed ?? Duration.zero;
      _state = VoiceRecordingState(isRecording: true, duration: duration);
      _stateController.add(_state);
    });

    return true;
  }

  @override
  Future<VoiceAttachment?> stopRecording() async {
    if (!_state.isRecording) {
      return null;
    }

    final duration = _stopwatch?.elapsed ?? Duration.zero;
    final fileName = _currentFileName ?? 'voice_message.m4a';
    final path = await _recorder.stop();
    _resetState();

    if (path == null || path.isEmpty) {
      return null;
    }

    return VoiceAttachment(
      fileName: fileName,
      filePath: path,
      duration: duration,
    );
  }

  @override
  Future<void> cancelRecording() async {
    if (!_state.isRecording) {
      return;
    }

    await _recorder.cancel();
    _resetState();
  }

  void _resetState() {
    _ticker?.cancel();
    _ticker = null;
    _stopwatch?.stop();
    _stopwatch = null;
    _currentFileName = null;
    _state = const VoiceRecordingState.idle();
    _stateController.add(_state);
  }
}
