import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unloud/app/app.dart';
import 'package:unloud/shield_main.dart';

void main() {
  testWidgets('launches on Welcome and walks onboarding to Today', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: UnloudApp()));
    await tester.pumpAndSettle();
    expect(find.text('Less phone, more life.'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    // usage → apps → overlay → notifications → keep running → paywall → today
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Go quiet'), findsOneWidget);
  });

  testWidgets('starts on Welcome until onboarding is done', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: UnloudApp()));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('shield entrypoint renders the pause screen', (tester) async {
    await tester.pumpWidget(const ShieldApp());
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
  });
}
