enum AppDataSource { mock, remote }

class AppRuntimeConfig {
  const AppRuntimeConfig({
    required this.dataSource,
    required this.apiBaseUrl,
    required this.wsUrl,
    required this.accessToken,
    required this.currentUserId,
    required this.debugOpenConversationId,
    required this.debugAutoSendText,
  });

  factory AppRuntimeConfig.fromEnvironment() {
    final source = switch (const String.fromEnvironment(
      'APP_DATA_SOURCE',
      defaultValue: 'mock',
    ).toLowerCase()) {
      'remote' => AppDataSource.remote,
      _ => AppDataSource.mock,
    };

    return AppRuntimeConfig(
      dataSource: source,
      apiBaseUrl: _normalizeHttpUrl(
        const String.fromEnvironment(
          'APP_API_BASE_URL',
          defaultValue: 'http://localhost:8080/api/v1',
        ),
      ),
      wsUrl: _normalizeWsUrl(
        const String.fromEnvironment(
          'APP_WS_URL',
          defaultValue: 'ws://localhost:8080/ws',
        ),
      ),
      accessToken: const String.fromEnvironment('APP_ACCESS_TOKEN'),
      currentUserId: const String.fromEnvironment(
        'APP_CURRENT_USER_ID',
        defaultValue: 'u_10001',
      ),
      debugOpenConversationId: _normalizeDebugValue(
        const String.fromEnvironment('APP_DEBUG_OPEN_CONVERSATION_ID'),
      ),
      debugAutoSendText: _normalizeDebugValue(
        const String.fromEnvironment('APP_DEBUG_AUTO_SEND_TEXT'),
      ),
    );
  }

  final AppDataSource dataSource;
  final String apiBaseUrl;
  final String wsUrl;
  final String accessToken;
  final String currentUserId;
  final String? debugOpenConversationId;
  final String? debugAutoSendText;

  bool get useRemoteBackend => dataSource == AppDataSource.remote;

  static String _normalizeHttpUrl(String value) {
    if (value.endsWith('/')) {
      return value.substring(0, value.length - 1);
    }
    return value;
  }

  static String _normalizeWsUrl(String value) {
    if (value.endsWith('/')) {
      return value.substring(0, value.length - 1);
    }
    return value;
  }

  static String? _normalizeDebugValue(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      return null;
    }
    return normalized;
  }
}
