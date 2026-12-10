import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/pretty_qr_code.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PrettyQrSvgExtension.toSvgString', () {
    test('exports valid SVG for all built-in and new shapes, gradients, eyes, backdrop, and frame', () async {
      final qrImage = QrImage(
        QrCode(
          payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
          errorCorrectLevel: QrErrorCorrectLevel.high,
        ),
      );

      const gradient = PrettyQrBrush.gradient(
        gradient: LinearGradient(
          colors: [Colors.indigo, Colors.pink],
        ),
      );

      final shapes = <PrettyQrShape>[
        const PrettyQrSquaresSymbol(color: gradient, rounding: 0.4),
        const PrettyQrDotsSymbol(color: gradient),
        const PrettyQrSmoothSymbol(color: gradient),
        const PrettyQrBarsSymbol(color: gradient, axis: Axis.horizontal),
        const PrettyQrLiquidSymbol(color: gradient),
        const PrettyQrBevelSymbol(color: gradient),
        const PrettyQrDiamondSymbol(color: gradient, rounding: 0.3),
        const PrettyQrStarSymbol(color: gradient, rounding: 0.3),
        const PrettyQrCrossSymbol(color: gradient, rounding: 0.3),
        const PrettyQrHexagonSymbol(color: gradient, rounding: 0.3),
        const PrettyQrHalftoneSymbol(
          color: gradient,
          accentColor: Colors.amber,
        ),
        const PrettyQrShape.custom(
          PrettyQrHalftoneSymbol(color: Colors.indigo),
          finderPattern: PrettyQrEyeShape(
            frameShape: PrettyQrEyeFrameShape.teardrop,
            ballShape: PrettyQrEyeBallShape.star,
            cornerFrameColors: {
              PrettyQrFinderPatternCorner.topLeft: Colors.indigo,
              PrettyQrFinderPatternCorner.topRight: Colors.teal,
              PrettyQrFinderPatternCorner.bottomLeft: Colors.pink,
            },
          ),
        ),
      ];

      for (final shape in shapes) {
        final svg = await qrImage.toSvgString(
          size: 300,
          decoration: PrettyQrDecoration(
            quietZone: const PrettyQrQuietZone.modules(2),
            background: Colors.white,
            backdrop: const PrettyQrBackdrop(),
            frame: const PrettyQrFrame(
              style: PrettyQrFrameStyle.bannerBottom,
              label: 'SCAN & <GO>',
              color: Colors.indigo,
            ),
            shape: shape,
          ),
        );

        expect(svg, startsWith('<svg xmlns="http://www.w3.org/2000/svg"'));
        expect(svg, contains('</svg>'));
        expect(svg, contains('SCAN &amp; &lt;GO&gt;'));
        expect(svg, contains('<path '));
      }
    });

    test('embeds Base64 PNG image and clipPath when embedImages is true', () async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 8, 8),
        Paint()..color = Colors.teal,
      );
      final picture = recorder.endRecording();
      final uiImage = await picture.toImage(8, 8);
      final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      uiImage.dispose();

      final provider = MemoryImage(byteData!.buffer.asUint8List());
      final qrImage = QrImage(
        QrCode(
          payload: QrPayload.fromString('pretty_qr_code'),
          errorCorrectLevel: QrErrorCorrectLevel.high,
        ),
      );

      final svg = await qrImage.toSvgString(
        size: 256,
        decoration: PrettyQrDecoration(
          image: PrettyQrDecorationImage(
            image: provider,
            clipper: const PrettyQrRoundedRectangleClipper(),
            borderSide: const BorderSide(color: Colors.white, width: 3),
          ),
        ),
      );

      expect(svg, contains('data:image/png;base64,'));
      expect(svg, contains('<clipPath '));
      expect(svg, contains('stroke-width="3"'));
    });
  });
}
