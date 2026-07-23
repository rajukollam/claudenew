// Basic smoke test: verifies the app boots to the splash screen without
// throwing, without requiring a live Supabase connection.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_app/features/splash/splash_screen.dart';

void main() {
  testWidgets('SplashScreen renders the app name', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(),
      ),
    );

    expect(find.text('SoulSync'), findsOneWidget);
  });
}
