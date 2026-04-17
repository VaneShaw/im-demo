import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/models/chat_message.dart';
import '../domain/models/chat_user.dart';
import '../domain/models/conversation_summary.dart';
import '../domain/models/voice_playback_state.dart';
import '../domain/models/voice_recording_state.dart';
import '../domain/repositories/im_repository.dart';
import '../domain/services/image_picker_service.dart';
import '../domain/services/voice_playback_service.dart';
import '../domain/services/voice_recorder_service.dart';

class ChatSessionController extends ChangeNotifier {
  ChatSessionController({
    required this.conversationId,
    required ImRepository repository,
    required ImagePickerService imagePickerService,
    required VoiceRecorderService voiceRecorderService,
    required VoicePlaybackService voicePlaybackService,
  }) : _repository = repository,
       _imagePickerService = imagePickerService,
       _voiceRecorderService = voiceRecorderService,
       _voicePlaybackService = voicePlaybackService {
    _repository.setActiveConversation(conversationId);
    _conversationSubscription = _repository
        .watchConversation(conversationId)
        .listen((conversation) {
          _conversation = conversation;
          _isLoading = false;
          notifyListeners();
        });
    _messageSubscription = _repository.watchMessages(conversationId).listen((
      messages,
    ) {
      _messages = messages;
      _isLoading = false;
      notifyListeners();
    });
    _voiceRecordingSubscription = _voiceRecorderService
        .watchRecordingState()
        .listen((state) {
          _voiceRecordingState = state;
          notifyListeners();
        });
    _voicePlaybackSubscription = _voicePlaybackService
        .watchPlaybackState()
        .listen((state) {
          _voicePlaybackState = state;
          notifyListeners();
        });
    _repository.markConversationRead(conversationId);
  }

  final String conversationId;
  final ImRepository _repository;
  final ImagePickerService _imagePickerService;
  final VoiceRecorderService _voiceRecorderService;
  final VoicePlaybackService _voicePlaybackService;
  late final StreamSubscription<ConversationSummary?> _conversationSubscription;
  late final StreamSubscription<List<ChatMessage>> _messageSubscription;
  late final StreamSubscription<VoiceRecordingState>
  _voiceRecordingSubscription;
  late final StreamSubscription<VoicePlaybackState> _voicePlaybackSubscription;

  ConversationSummary? _conversation;
  List<ChatMessage> _messages = const <ChatMessage>[];
  bool _isLoading = true;
  VoiceRecordingState _voiceRecordingState = const VoiceRecordingState.idle();
  VoicePlaybackState _voicePlaybackState = const VoicePlaybackState.idle();

  bool get isLoading => _isLoading;

  ConversationSummary? get conversation => _conversation;

  List<ChatMessage> get messages => _messages;

  ChatUser get currentUser => _repository.currentUser;

  ChatUser? userFor(String userId) => _repository.getUser(userId);

  bool get isRecordingVoice => _voiceRecordingState.isRecording;

  Duration get recordingDuration => _voiceRecordingState.duration;

  bool isPlayingVoiceMessage(String messageId) {
    return _voicePlaybackState.messageId == messageId &&
        _voicePlaybackState.isPlaying;
  }

  Duration playbackPositionFor(String messageId) {
    if (_voicePlaybackState.messageId != messageId) {
      return Duration.zero;
    }
    return _voicePlaybackState.position;
  }

  Duration playbackDurationFor(ChatMessage message) {
    if (_voicePlaybackState.messageId != message.id ||
        _voicePlaybackState.duration == Duration.zero) {
      return message.voiceDuration;
    }
    return _voicePlaybackState.duration;
  }

  Future<void> sendText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) {
      return;
    }

    await _repository.sendTextMessage(conversationId, text);
  }

  Future<void> retryFailedTextMessage(ChatMessage message) async {
    if (message.status != ChatMessageDeliveryStatus.failed ||
        message.type != ChatMessageType.text) {
      return;
    }

    await _repository.retryTextMessage(message);
  }

  Future<String?> pickAndSendImage() async {
    try {
      final attachment = await _imagePickerService.pickImageFromGallery();
      if (attachment == null) {
        return null;
      }

      await _repository.sendImageMessage(
        conversationId,
        attachment: attachment,
      );
      return null;
    } catch (error, stackTrace) {
      debugPrint('pickAndSendImage failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return _formatMediaError(
        error,
        fallback: '选择图片失败，请重试。',
        iosSimulatorHint:
            '如果你现在跑在 iOS 模拟器上，系统相册里的 HEIC 图片可能无法被当前插件正确读取，优先改用真机，或先导入 JPG/PNG 到模拟器再试。',
      );
    }
  }

  Future<String?> toggleVoiceRecording() async {
    try {
      if (_voiceRecordingState.isRecording) {
        final attachment = await _voiceRecorderService.stopRecording();
        if (attachment == null) {
          return '录音已取消。';
        }

        await _repository.sendVoiceMessage(
          conversationId,
          attachment: attachment,
        );
        return null;
      }

      final hasPermission = await _voiceRecorderService.startRecording();
      if (!hasPermission) {
        return '未获得麦克风权限。请在系统设置里允许麦克风访问。';
      }

      return '录音已开始，再点一次麦克风即可发送。';
    } catch (error, stackTrace) {
      debugPrint('toggleVoiceRecording failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return _formatMediaError(
        error,
        fallback: _voiceRecordingState.isRecording ? '发送语音失败。' : '开始录音失败。',
        iosSimulatorHint: '如果你现在跑在 iOS 模拟器上，录音能力通常不稳定，优先用真机验证。',
      );
    }
  }

  Future<void> toggleReadReceipts(bool enabled) {
    return _repository.toggleReadReceipts(conversationId, enabled);
  }

  Future<String?> toggleVoicePlayback(ChatMessage message) async {
    final filePath = message.mediaPath;
    if (filePath == null || filePath.isEmpty) {
      return '这条语音还没有可播放的本地文件。';
    }

    try {
      await _voicePlaybackService.togglePlayback(
        messageId: message.id,
        filePath: filePath,
      );
      return null;
    } catch (error, stackTrace) {
      debugPrint('toggleVoicePlayback failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (error is MissingPluginException) {
        return '语音播放插件未加载。先彻底停止当前 App，再重新执行 flutter run。';
      }
      if (error is PlatformException &&
          (error.message ?? '').trim().isNotEmpty) {
        return '语音播放失败。\n${error.message}';
      }
      return '语音播放失败，请重试。';
    }
  }

  @override
  void dispose() {
    _repository.setActiveConversation(null);
    _conversationSubscription.cancel();
    _messageSubscription.cancel();
    _voiceRecordingSubscription.cancel();
    _voicePlaybackSubscription.cancel();
    if (_voiceRecordingState.isRecording) {
      unawaited(_voiceRecorderService.cancelRecording());
    }
    if (_voicePlaybackState.messageId != null) {
      unawaited(_voicePlaybackService.stop());
    }
    super.dispose();
  }

  String _formatMediaError(
    Object error, {
    required String fallback,
    required String iosSimulatorHint,
  }) {
    if (error is MissingPluginException) {
      return '原生插件未加载。先彻底停止当前 App，再重新执行 flutter run。';
    }

    if (error is PlatformException) {
      final code = error.code.toLowerCase();
      final message = (error.message ?? '').trim();
      final details =
          '${error.code} ${error.message ?? ''} ${error.details ?? ''}'
              .toLowerCase();

      if (code.contains('access_denied') ||
          code.contains('permission') ||
          details.contains('permission') ||
          details.contains('denied')) {
        return '系统权限被拒绝。请到系统设置里允许相册或麦克风权限后重试。';
      }

      if (Platform.isIOS &&
          (details.contains('heic') ||
              details.contains('simulator') ||
              details.contains('phpicker'))) {
        return iosSimulatorHint;
      }

      if (message.isNotEmpty) {
        return '$fallback\n$message';
      }
    }

    if (Platform.isIOS) {
      return '$fallback\n$iosSimulatorHint';
    }

    return fallback;
  }
}
