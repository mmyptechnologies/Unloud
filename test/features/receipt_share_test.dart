import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unloud/core/theme/unloud_theme.dart';
import 'package:unloud/core/ui/data_widgets.dart';
import 'package:unloud/features/insights/receipt_share.dart';

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(rootBundle.load('assets/fonts/$f'));
  }
  await l.load();
}

void main() {
  const receipt = Receipt(
    title: "Today's receipt",
    date: 'Thu 3 Dec',
    lines: [
      ('Instagram', '42m'),
      ('YouTube', '21m'),
      ('X', '9m'),
      ('Opens blocked', '11'),
    ],
    totalLabel: 'Loud time',
    totalValue: '1h 12m',
  );

  testWidgets('share image is 1080 × 1350 with names, no icons', (
    tester,
  ) async {
    await _font('Geist', ['Geist-Regular.ttf', 'Geist-Medium.ttf']);
    await _font('GeistMono', ['GeistMono-Regular.ttf', 'GeistMono-Medium.ttf']);
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        theme: unloudLightTheme(),
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );

    List<int> png = const [];
    await tester.runAsync(() async {
      final future = renderReceiptPng(
        ctx,
        const ReceiptShareCard(receipt: receipt, url: 'unloud.app'),
      );
      // Let the overlay build, load the logo and paint.
      for (var i = 0; i < 20 && png.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        tester.binding.scheduleFrame();
        await tester.pump();
      }
      png = await future;
    });

    final codec = await tester.runAsync(
      () => ui.instantiateImageCodec(Uint8List.fromList(png)),
    );
    final frame = await tester.runAsync(codec!.getNextFrame);
    expect(frame!.image.width, 1080);
    expect(frame.image.height, 1350);

    // The card itself shows app names as text and no app icons.
    await tester.pumpWidget(
      MaterialApp(
        home: const ReceiptShareCard(receipt: receipt, url: 'unloud.app'),
      ),
    );
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('unloud.app'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget); // only the Unloud lockup

    final out = Platform.environment['RECEIPT_PNG'];
    if (out != null) File(out).writeAsBytesSync(png);
  });
}
