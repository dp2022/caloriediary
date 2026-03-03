import 'package:caloriediary/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App renders home screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: CalorieDiaryApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // App bar title
    expect(find.text('Calorie Diary'), findsOneWidget);

    // Statistics tab is default; allow loading or stats cards.
    final statsHeadline = find.textContaining("Today's calories");
    final loading = find.byType(CircularProgressIndicator);
    expect(
      statsHeadline.evaluate().isNotEmpty || loading.evaluate().isNotEmpty,
      isTrue,
      reason: 'Should show statistics content or a loading indicator',
    );

    // Navigation bar visible
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
