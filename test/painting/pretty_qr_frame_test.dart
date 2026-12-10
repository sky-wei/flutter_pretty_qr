import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/pretty_qr_code.dart';

void main() {
  group('PrettyQrFrame', () {
    test('supports copyWith, equality, hashCode, lerp, and proportional layout', () {
      const first = PrettyQrFrame(
        style: PrettyQrFrameStyle.bannerBottom,
        label: 'SCAN ME',
        color: Colors.indigo,
      );
      const second = PrettyQrFrame(
        style: PrettyQrFrameStyle.bannerTop,
        label: 'OPEN LINK',
        color: Colors.teal,
        labelScale: 1.2,
      );

      expect(first == second, isFalse);
      expect(first.hashCode == second.hashCode, isFalse);

      final copied = first.copyWith(label: 'PAY NOW');
      expect(copied.label, equals('PAY NOW'));
      expect(copied.style, equals(PrettyQrFrameStyle.bannerBottom));

      final lerped = PrettyQrFrame.lerp(first, second, 0.5)!;
      expect(lerped.labelScale, closeTo(1.1, 0.001));

      final outerSize = first.resolveOuterSize(200);
      expect(outerSize.width, equals(200));
      expect(outerSize.height, greaterThan(200));

      final layout = first.resolveLayout(Offset.zero & outerSize);
      expect(layout.qrRect.width, closeTo(layout.qrRect.height, 0.001));
      expect(layout.labelRect.height, greaterThan(0));
    });

    test('exports rectangular ui.Image when frame has a label', () async {
      final qrImage = QrImage(
        QrCode(
          payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
          errorCorrectLevel: QrErrorCorrectLevel.high,
        ),
      );

      for (final style in PrettyQrFrameStyle.values) {
        final decoration = PrettyQrDecoration(
          quietZone: const PrettyQrQuietZone.modules(2),
          frame: PrettyQrFrame(
            style: style,
            label: 'SCAN ME',
            color: Colors.deepPurple,
          ),
        );

        final exported = await qrImage.toImage(
          size: 200,
          decoration: decoration,
        );
        expect(exported.width, equals(200));
        expect(exported.height, greaterThan(200));
        exported.dispose();
      }
    });

    testWidgets('PrettyQrView sizes proportionally with PrettyQrFrame', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 220,
                child: PrettyQrView.data(
                  data: 'pretty_qr_code',
                  decoration: const PrettyQrDecoration(
                    frame: PrettyQrFrame(
                      style: PrettyQrFrameStyle.bubbleBottom,
                      label: 'SCAN ME',
                      color: Colors.indigo,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final renderSize = tester.getSize(find.byType(PrettyQrView));
      expect(renderSize.width, equals(220));
      expect(renderSize.height, greaterThan(220));
    });
  });
}
