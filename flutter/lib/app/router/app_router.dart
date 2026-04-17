import 'package:flutter/material.dart';

import '../../features/home/presentation/pages/main_tab_page.dart';
import '../../features/im/presentation/pages/chat_detail_page.dart';

class AppRouter {
  const AppRouter._();

  static const String home = '/';
  static const String chatDetail = '/chat/detail';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute<void>(
          builder: (_) => const MainTabPage(),
          settings: settings,
        );
      case chatDetail:
        final args = settings.arguments;
        if (args is ChatDetailPageArgs) {
          return MaterialPageRoute<void>(
            builder: (_) => ChatDetailPage(conversationId: args.conversationId),
            settings: settings,
          );
        }
        return MaterialPageRoute<void>(
          builder: (_) => const _RouteErrorPage(
            message: 'Chat detail route requires a conversation id.',
          ),
          settings: settings,
        );
      default:
        return MaterialPageRoute<void>(
          builder: (_) => const _NotFoundPage(),
          settings: settings,
        );
    }
  }
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: const Center(child: Text('The page you requested does not exist.')),
    );
  }
}

class _RouteErrorPage extends StatelessWidget {
  const _RouteErrorPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Route error')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
