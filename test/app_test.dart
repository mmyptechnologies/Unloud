import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unloud/app/app.dart';
import 'package:unloud/shield_main.dart';

void main() {
  testWidgets('walks onboarding from Welcome to Today', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: UnloudApp()));
    await tester.pumpAndSettle();
    expect(find.text('Less phone, more life.'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Unloud needs Usage Access'), findsOneWidget);

    await tester.tap(find.text('Continue to settings'));
    await tester.pumpAndSettle();
    expect(find.text('Which apps distract you most?'), findsOneWidget);
    expect(find.text('3 apps selected'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now')); // overlay
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now')); // notifications
    await tester.pumpAndSettle();
    expect(find.text('Keep Unloud running'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Turn your phone down.'), findsOneWidget);

    await tester.tap(find.text('Start 3-day free trial'));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Go quiet'), findsOneWidget);
    expect(find.text('DISTRACTING TIME'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shield entrypoint renders the pause screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ShieldApp());
    await tester.pump();
    expect(find.text('Instagram is quiet for today.'), findsOneWidget);
    expect(find.text('Close Instagram'), findsOneWidget);
    expect(find.text('2 of 3 unlocks left today'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
