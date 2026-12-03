import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/analytics.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/data_widgets.dart';

/// Size of the shared image in logical pixels; rendered at 3× it is
/// 1080 × 1350 (4:5, fits Instagram and WhatsApp without cropping).
const receiptShareSize = Size(360, 450);
const receiptSharePixelRatio = 3.0;

const _lockup = AssetImage('assets/logo/png/unloud-lockup-1200.png');

/// The image people share: paper background, the receipt, and the Unloud
/// lockup with the site at the bottom. App names only, never app icons.
class ReceiptShareCard extends StatelessWidget {
  const ReceiptShareCard({super.key, required this.receipt, required this.url});

  final Receipt receipt;
  final String url;

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      // Same image whatever the phone's text size.
      data: const MediaQueryData(size: receiptShareSize),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox.fromSize(
          size: receiptShareSize,
          // Material: the overlay has no Scaffold, and text needs one for its
          // default style (no debug underlines).
          child: Material(
            color: UColors.paper,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  receipt,
                  const Spacer(),
                  const Center(
                    child: Image(
                      image: _lockup,
                      height: 26,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  const SizedBox(height: USpace.sm),
                  Text(
                    url,
                    textAlign: TextAlign.center,
                    style: UText.mono11.copyWith(color: UColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders [card] off screen and returns PNG bytes (1080 × 1350).
Future<List<int>> renderReceiptPng(BuildContext context, Widget card) async {
  await precacheImage(_lockup, context);
  if (!context.mounted) return const [];
  final key = GlobalKey();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      // Laid out and painted, but outside the visible screen.
      left: -receiptShareSize.width * 4,
      top: 0,
      child: RepaintBoundary(key: key, child: card),
    ),
  );
  Overlay.of(context).insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: receiptSharePixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  } finally {
    entry.remove();
  }
}

/// Renders the receipt and opens the system share sheet.
Future<void> shareReceipt(
  BuildContext context, {
  required Receipt receipt,
  required String url,
  Rect? origin,
}) async {
  final png = await renderReceiptPng(
    context,
    ReceiptShareCard(receipt: receipt, url: url),
  );
  if (png.isEmpty) return;
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/unloud-receipt.png');
  await file.writeAsBytes(png, flush: true);
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'image/png')],
      fileNameOverrides: const ['unloud-receipt.png'],
      sharePositionOrigin: origin,
    ),
  );
  if (result.status != ShareResultStatus.dismissed) {
    Analytics.log('receipt_shared');
  }
}
