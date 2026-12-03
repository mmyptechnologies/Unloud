import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unloud/app/app.dart';
import 'package:unloud/app/onboarding_state.dart';
import 'package:unloud/app/router.dart';
import 'package:unloud/data/providers.dart';
import 'package:unloud/features/gallery/gallery_screen.dart';

/// Every screen in the design gallery renders without overflow on small
/// and large phones, at normal and 1.3× text.
void main() {
  const sizes = [Size(360, 740), Size(390, 844), Size(412, 915)];
  const scales = [1.0, 1.3];

  for (final (name, route) in GalleryScreen.entries) {
    for (final size in sizes) {
      for (final scale in scales) {
        testWidgets('$name at ${size.width.toInt()}dp, text ×$scale', (
          tester,
        ) async {
          tester.view.physicalSize = size * 3;
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          final container = ProviderContainer();
          addTearDown(container.dispose);
          container.read(onboardingDoneProvider.notifier).complete();
          container
              .read(focusProvider.notifier)
              .start(
                label: 'Deep work',
                minutes: 50,
                strict: true,
                startedAt: DateTime.now().subtract(const Duration(minutes: 26)),
              );

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const UnloudApp(),
            ),
          );
          await tester.pump();
          final GoRouter router = container.read(routerProvider);
          router.go(route);
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(tester.takeException(), isNull);
          expect(router.state.matchedLocation, route);

          // Leave no timers running.
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
