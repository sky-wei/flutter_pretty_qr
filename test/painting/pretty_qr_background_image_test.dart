import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_painter.dart';

Future<Uint8List> _createTestPngBytes() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 8, 8),
    Paint()..color = Colors.indigo,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(8, 8);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  return byteData!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PrettyQrBackdrop', () {
    test('supports copyWith, equality, hashCode, and lerp', () {
      const first = PrettyQrBackdrop(
        color: Color(0xCCFFFFFF),
        functionPatternsOnly: false,
        density: 0.6,
        rounding: 0.2,
      );
      const second = PrettyQrBackdrop(
        color: Color(0xFFFFFFFF),
        functionPatternsOnly: true,
        density: 1.0,
        rounding: 0.8,
      );

      expect(first == second, isFalse);
      expect(first.hashCode == second.hashCode, isFalse);

      final copied = first.copyWith(functionPatternsOnly: true, density: 0.9);
      expect(copied.functionPatternsOnly, isTrue);
      expect(copied.density, equals(0.9));

      expect(identical(PrettyQrBackdrop.lerp(first, first, 0.5), first), isTrue);
      expect(identical(PrettyQrBackdrop.lerp(first, second, 0.0), first), isTrue);
      expect(identical(PrettyQrBackdrop.lerp(first, second, 1.0), second), isTrue);

      final mid = PrettyQrBackdrop.lerp(first, second, 0.5)!;
      expect(mid.density, closeTo(0.8, 0.001));
      expect(mid.rounding, closeTo(0.5, 0.001));
      expect(mid.functionPatternsOnly, isTrue);

      final fromNull = PrettyQrBackdrop.lerp(null, second, 0.5)!;
      expect(fromNull.density, closeTo(0.5, 0.001));

      final toNull = PrettyQrBackdrop.lerp(second, null, 0.5)!;
      expect(toNull.density, closeTo(0.5, 0.001));
    });
  });

  group('PrettyQrDecoration backgroundImage & theme', () {
    test('preserves backgroundImage and backdrop in copyWith, lerp, and theme', () {
      const bgImage = PrettyQrDecorationImage(
        image: AssetImage('images/flutter.png'),
        fit: BoxFit.cover,
        scale: 1.0,
        coverQuietZone: true,
      );
      const backdrop = PrettyQrBackdrop();
      const decoration = PrettyQrDecoration(
        backgroundImage: bgImage,
        backdrop: backdrop,
      );
      const theme = PrettyQrTheme(
        decoration: PrettyQrDecoration(
          quietZone: PrettyQrQuietZone.standard,
        ),
      );

      final merged = decoration.applyDefaults(theme);
      expect(merged.backgroundImage, equals(bgImage));
      expect(merged.backdrop, equals(backdrop));
      expect(merged.quietZone, equals(PrettyQrQuietZone.standard));

      final lerped = PrettyQrDecoration.lerp(null, decoration, 0.5)!;
      expect(lerped.backgroundImage, isNotNull);
      expect(lerped.backdrop, isNotNull);
    });
  });

  group('PrettyQrPainter & toImage with backgroundImage and backdrop', () {
    test('paints and exports QR image with backgroundImage, embedded image, and foregroundImage', () async {
      final pngBytes = await _createTestPngBytes();
      final provider = MemoryImage(pngBytes);

      final qrCode = QrCode(
        payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
        errorCorrectLevel: QrErrorCorrectLevel.high,
        minTypeNumber: 4,
      );
      final qrImage = QrImage(qrCode);

      for (final functionPatternsOnly in [false, true]) {
        for (final coverQuietZone in [false, true]) {
          final decoration = PrettyQrDecoration(
            quietZone: const PrettyQrQuietZone.modules(2),
            background: Colors.white,
            backgroundImage: PrettyQrDecorationImage(
              image: provider,
              fit: BoxFit.cover,
              scale: 1.0,
              opacity: 0.8,
              coverQuietZone: coverQuietZone,
            ),
            backdrop: PrettyQrBackdrop(
              functionPatternsOnly: functionPatternsOnly,
            ),
            image: PrettyQrDecorationImage(
              image: provider,
              position: PrettyQrDecorationImagePosition.embedded,
              scale: 0.2,
            ),
            foregroundImage: PrettyQrDecorationImage(
              image: provider,
              alignment: Alignment.bottomRight,
              scale: 0.2,
            ),
          );

          final painter = PrettyQrPainter(
            onChanged: () {},
            decoration: decoration,
          );
          final recorder = ui.PictureRecorder();
          painter.paint(
            PrettyQrPaintingContext(
              Canvas(recorder),
              const Rect.fromLTWH(0, 0, 180, 180),
              matrix: PrettyQrMatrix.fromQrImage(qrImage),
            ),
            ImageConfiguration.empty,
          );
          recorder.endRecording().dispose();
          painter.dispose();

          final exported = await qrImage.toImage(
            size: 128,
            decoration: decoration,
          );
          expect(exported.width, equals(128));
          expect(exported.height, equals(128));
          exported.dispose();
        }
      }
    });
  });
}
