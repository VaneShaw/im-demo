import 'package:flutter/material.dart';
import 'package:flutter_im_demo/app/app.dart';
import 'package:flutter_im_demo/app/dependencies/app_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app renders message home and can open chat detail', (
    tester,
  ) async {
    await tester.pumpWidget(App(dependencies: AppDependencies.preview()));
    await tester.pumpAndSettle();

    expect(find.text('耳语'), findsOneWidget);
    expect(find.text('Marcus Thorne'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);

    await tester.tap(find.text('Marcus Thorne'));
    await tester.pumpAndSettle();

    expect(find.text('消息...'), findsOneWidget);
    expect(find.text('Marcus Thorne'), findsAtLeastNWidgets(1));
  });
}
