import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unloud/core/platform/blocker_channel.dart';
import 'package:unloud/shield_main.dart';

/// The pause screen closes itself once nothing is blocked (Go quiet ended),
/// instead of staying up as an empty dark screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('app.unloud/blocker');
  const shield = MethodChannel('app.unloud/shield');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  testWidgets('shows the pause screen, then closes when the block ends', (
    tester,
  ) async {
    final calls = <String>[];
    String? reason = 'focus';
    messenger.setMockMethodCallHandler(methods, (c) async {
      calls.add(c.method);
      return switch (c.method) {
        'shieldContext' => {
          'package': 'com.facebook.katana',
          'label': 'Facebook',
          'reason': reason,
          'usedMin': 0,
          'limitMin': 30,
          'untilMs': DateTime(2026, 12, 3, 20).millisecondsSinceEpoch,
          'unlocksLeft': 3,
          'maxUnlocks': 3,
          'strict': false,
        },
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(methods, null));

    await tester.pumpWidget(ShieldApp(channel: BlockerChannel()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Facebook'), findsWidgets);
    expect(calls, isNot(contains('dismissShield')));

    // Go quiet ends; the native side asks the screen to reload.
    reason = null;
    await messenger.handlePlatformMessage(
      shield.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('refresh')),
      (_) {},
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(calls, contains('dismissShield'));
    expect(find.textContaining('Facebook'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
