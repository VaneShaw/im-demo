import '../../../core/network/app_api_client.dart';
import '../../features/contacts/data/mock_contacts_repository.dart';
import '../../features/contacts/data/repositories/remote_contacts_repository.dart';
import '../../features/contacts/domain/repositories/contacts_repository.dart';
import '../../features/discover/data/mock_discover_repository.dart';
import '../../features/discover/data/repositories/remote_discover_repository.dart';
import '../../features/discover/domain/repositories/discover_repository.dart';
import '../../features/im/data/repositories/local_im_repository.dart';
import '../../features/im/data/repositories/remote_im_repository.dart';
import '../../features/im/data/services/device_image_picker_service.dart';
import '../../features/im/data/services/device_voice_playback_service.dart';
import '../../features/im/data/services/device_voice_recorder_service.dart';
import '../../features/im/data/services/local_im_media_store.dart';
import '../../features/im/data/services/local_im_persistence_store.dart';
import '../../features/im/domain/models/image_attachment.dart';
import '../../features/im/domain/models/voice_attachment.dart';
import '../../features/im/domain/models/voice_playback_state.dart';
import '../../features/im/domain/models/voice_recording_state.dart';
import '../../features/im/domain/repositories/im_repository.dart';
import '../../features/im/domain/services/image_picker_service.dart';
import '../../features/im/domain/services/voice_playback_service.dart';
import '../../features/im/domain/services/voice_recorder_service.dart';
import '../../features/profile/data/mock_profile_repository.dart';
import '../../features/profile/data/repositories/remote_profile_repository.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';

import 'app_runtime_config.dart';

class AppDependencies {
  AppDependencies._({
    required this.runtimeConfig,
    required this.imRepository,
    required this.contactsRepository,
    required this.discoverRepository,
    required this.profileRepository,
    required this.imagePickerService,
    required this.voiceRecorderService,
    required this.voicePlaybackService,
  });

  static Future<AppDependencies> bootstrap() async {
    final runtimeConfig = AppRuntimeConfig.fromEnvironment();
    final apiClient = runtimeConfig.useRemoteBackend
        ? AppApiClient(
            baseUrl: runtimeConfig.apiBaseUrl,
            accessToken: runtimeConfig.accessToken,
          )
        : null;
    final repository = runtimeConfig.useRemoteBackend && apiClient != null
        ? await RemoteImRepository.bootstrap(
            apiClient: apiClient,
            runtimeConfig: runtimeConfig,
          )
        : await LocalImRepository.bootstrap(
            persistenceStore: LocalImPersistenceStore(),
            mediaStore: LocalImMediaStore(),
          );
    final contactsRepository =
        runtimeConfig.useRemoteBackend && apiClient != null
        ? RemoteContactsRepository(apiClient: apiClient)
        : const MockContactsRepository();
    final discoverRepository =
        runtimeConfig.useRemoteBackend && apiClient != null
        ? RemoteDiscoverRepository(apiClient: apiClient)
        : const MockDiscoverRepository();
    final profileRepository =
        runtimeConfig.useRemoteBackend && apiClient != null
        ? RemoteProfileRepository(apiClient: apiClient)
        : const MockProfileRepository();

    return AppDependencies._(
      runtimeConfig: runtimeConfig,
      imRepository: repository,
      contactsRepository: contactsRepository,
      discoverRepository: discoverRepository,
      profileRepository: profileRepository,
      imagePickerService: DeviceImagePickerService(),
      voiceRecorderService: DeviceVoiceRecorderService(),
      voicePlaybackService: DeviceVoicePlaybackService(),
    );
  }

  factory AppDependencies.preview() {
    return AppDependencies._(
      runtimeConfig: AppRuntimeConfig.fromEnvironment(),
      imRepository: LocalImRepository.seeded(),
      contactsRepository: const MockContactsRepository(),
      discoverRepository: const MockDiscoverRepository(),
      profileRepository: const MockProfileRepository(),
      imagePickerService: const _UnavailableImagePickerService(),
      voiceRecorderService: const _UnavailableVoiceRecorderService(),
      voicePlaybackService: const _UnavailableVoicePlaybackService(),
    );
  }

  final AppRuntimeConfig runtimeConfig;
  final ImRepository imRepository;
  final ContactsRepository contactsRepository;
  final DiscoverRepository discoverRepository;
  final ProfileRepository profileRepository;
  final ImagePickerService imagePickerService;
  final VoiceRecorderService voiceRecorderService;
  final VoicePlaybackService voicePlaybackService;
}

class _UnavailableImagePickerService implements ImagePickerService {
  const _UnavailableImagePickerService();

  @override
  Future<ImageAttachment?> pickImageFromGallery() async => null;
}

class _UnavailableVoiceRecorderService implements VoiceRecorderService {
  const _UnavailableVoiceRecorderService();

  @override
  Future<void> cancelRecording() async {}

  @override
  Future<bool> startRecording() async => false;

  @override
  Future<VoiceAttachment?> stopRecording() async => null;

  @override
  Stream<VoiceRecordingState> watchRecordingState() async* {
    yield const VoiceRecordingState.idle();
  }
}

class _UnavailableVoicePlaybackService implements VoicePlaybackService {
  const _UnavailableVoicePlaybackService();

  @override
  Future<void> stop() async {}

  @override
  Future<void> togglePlayback({
    required String messageId,
    required String filePath,
  }) async {}

  @override
  Stream<VoicePlaybackState> watchPlaybackState() async* {
    yield const VoicePlaybackState.idle();
  }
}
