import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../features/im/presentation/pages/chat_detail_page.dart';
import 'dependencies/app_dependencies.dart';
import 'dependencies/app_scope.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class App extends StatelessWidget {
  const App({super.key, required AppDependencies dependencies})
    : _dependencies = dependencies;

  final AppDependencies _dependencies;

  @override
  Widget build(BuildContext context) {
    final debugOpenConversationId =
        _dependencies.runtimeConfig.debugOpenConversationId;

    return AppScope(
      dependencies: _dependencies,
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: debugOpenConversationId == null
            ? null
            : ChatDetailPage(conversationId: debugOpenConversationId),
        initialRoute: debugOpenConversationId == null ? AppRouter.home : null,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
