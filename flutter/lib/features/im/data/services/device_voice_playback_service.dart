import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../../domain/models/voice_playback_state.dart';
import '../../domain/services/voice_playback_service.dart';

class DeviceVoicePlaybackService implements VoicePlaybackService {
  DeviceVoicePlaybackService({AudioPlayer? player})
    : _player = player ?? AudioPlayer() {
    _player.playerStateStream.listen(_handlePlayerState);
    _player.positionStream.listen((position) {
      if (_state.messageId == null) {
        return;
      }

      _state = _state.copyWith(position: position);
      _stateController.add(_state);
    });
    _player.durationStream.listen((duration) {
      if (_state.messageId == null || duration == null) {
        return;
      }

      _state = _state.copyWith(duration: duration);
      _stateController.add(_state);
    });
  }

  final AudioPlayer _player;
  final StreamController<VoicePlaybackState> _stateController =
      StreamController<VoicePlaybackState>.broadcast();

  VoicePlaybackState _state = const VoicePlaybackState.idle();

  @override
  Stream<VoicePlaybackState> watchPlaybackState() {
    Future<void>.microtask(() => _stateController.add(_state));
    return _stateController.stream;
  }

  @override
  Future<void> togglePlayback({
    required String messageId,
    required String filePath,
  }) async {
    if (_state.messageId == messageId) {
      if (_state.isPlaying) {
        await _player.pause();
      } else {
        await _player.play();
      }
      return;
    }

    final duration = await _player.setFilePath(filePath);
    _state = VoicePlaybackState(
      messageId: messageId,
      isPlaying: false,
      position: Duration.zero,
      duration: duration ?? Duration.zero,
    );
    _stateController.add(_state);
    await _player.play();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    _state = const VoicePlaybackState.idle();
    _stateController.add(_state);
  }

  void _handlePlayerState(PlayerState playerState) {
    if (_state.messageId == null) {
      return;
    }

    if (playerState.processingState == ProcessingState.completed) {
      _state = const VoicePlaybackState.idle();
      _stateController.add(_state);
      unawaited(_player.stop());
      return;
    }

    _state = _state.copyWith(isPlaying: playerState.playing);
    _stateController.add(_state);
  }
}
