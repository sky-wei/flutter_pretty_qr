import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_painter.dart';

Future<ui.Image> _createTestUiImage({
  int width = 16,
  int height = 16,
  Color color = Colors.teal,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = color,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

Future<Uint8List> _createTestPngBytes() async {
  final image = await _createTestUiImage(width: 8, height: 8);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return byteData!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PrettyQrImageBrush', () {
    test('creates ImageShader paint and supports equality and lerp', () async {
      final firstImage = await _createTestUiImage(color: Colors.red);
      final secondImage = await _createTestUiImage(color: Colors.blue);

      final firstBrush = PrettyQrBrush.image(
        image: firstImage,
        fit: BoxFit.cover,
        alignment: Alignment.center,
      );
      final sameBrush = PrettyQrImageBrush(
        image: firstImage,
        fit: BoxFit.cover,
        alignment: Alignment.center,
      );
      final secondBrush = PrettyQrBrush.image(
        image: secondImage,
        fit: BoxFit.contain,
        alignment: Alignment.bottomRight,
      );

      expect(firstBrush, equals(sameBrush));
      expect(firstBrush.hashCode, equals(sameBrush.hashCode));
      expect(firstBrush == secondBrush, isFalse);

      final paint = firstBrush.toPaint(const Rect.fromLTWH(0, 0, 120, 120));
      expect(paint.shader, isNotNull);

      expect(identical(PrettyQrBrush.lerp(firstBrush, secondBrush, 0.2), firstBrush), isTrue);
      expect(identical(PrettyQrBrush.lerp(firstBrush, secondBrush, 0.8), secondBrush), isTrue);

      firstImage.dispose();
      secondImage.dispose();
    });

    test('renders QR shape with PrettyQrImageBrush', () async {
      final texture = await _createTestUiImage(width: 32, height: 32);
      final qrCode = QrCode(
        payload: QrPayload.fromString('pretty_qr_code'),
        errorCorrectLevel: QrErrorCorrectLevel.high,
      );
      final matrix = PrettyQrMatrix.fromQrImage(QrImage(qrCode));

      final shape = PrettyQrDiamondSymbol(
        color: PrettyQrBrush.image(image: texture),
        rounding: 0.3,
      );

      final recorder = ui.PictureRecorder();
      shape.paint(
        PrettyQrPaintingContext(
          Canvas(recorder),
          const Rect.fromLTWH(0, 0, 200, 200),
          matrix: matrix,
        ),
      );
      recorder.endRecording().dispose();
      texture.dispose();
    });
  });

  group('PrettyQrDecorationImage & PrettyQrDecoration foregroundImage', () {
    test('supports alignment, blendMode, coverQuietZone, copyWith and lerp', () {
      const firstImage = PrettyQrDecorationImage(
        image: AssetImage('images/flutter.png'),
        alignment: Alignment.topLeft,
        blendMode: BlendMode.srcOver,
        coverQuietZone: false,
        scale: 0.2,
        opacity: 0.5,
      );
      const secondImage = PrettyQrDecorationImage(
        image: AssetImage('images/flutter.png'),
        alignment: Alignment.bottomRight,
        blendMode: BlendMode.srcIn,
        coverQuietZone: true,
        scale: 0.8,
        opacity: 1.0,
      );

      expect(firstImage == secondImage, isFalse);
      expect(firstImage.hashCode == secondImage.hashCode, isFalse);

      final copied = firstImage.copyWith(
        alignment: Alignment.topRight,
        blendMode: BlendMode.srcATop,
        coverQuietZone: true,
      );
      expect(copied.alignment, equals(Alignment.topRight));
      expect(copied.blendMode, equals(BlendMode.srcATop));
      expect(copied.coverQuietZone, isTrue);

      final lerped = PrettyQrDecorationImage.lerp(firstImage, secondImage, 0.5)!;
      expect(lerped.scale, closeTo(0.5, 0.001));
      expect(lerped.opacity, closeTo(0.75, 0.001));
      expect(lerped.alignment, equals(Alignment.center));
    });

    test('PrettyQrDecoration preserves foregroundImage in copyWith, lerp and theme', () {
      const overlay = PrettyQrDecorationImage(
        image: AssetImage('images/flutter.png'),
        alignment: Alignment.bottomRight,
        blendMode: BlendMode.srcOver,
        coverQuietZone: true,
      );
      const decoration = PrettyQrDecoration(
        foregroundImage: overlay,
      );
      const theme = PrettyQrTheme(
        decoration: PrettyQrDecoration(
          quietZone: PrettyQrQuietZone.standard,
        ),
      );

      final merged = decoration.applyDefaults(theme);
      expect(merged.foregroundImage, equals(overlay));
      expect(merged.quietZone, equals(PrettyQrQuietZone.standard));

      final lerped = PrettyQrDecoration.lerp(null, decoration, 0.5)!;
      expect(lerped.foregroundImage, isNotNull);
      expect(lerped.foregroundImage!.opacity, closeTo(0.5, 0.001));
    });
  });

  group('PrettyQrPainter & toImage with foregroundImage', () {
    test('paints and exports QR image with both embedded image and foregroundImage', () async {
      final pngBytes = await _createTestPngBytes();
      final provider = MemoryImage(pngBytes);

      final qrCode = QrCode(
        payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
        errorCorrectLevel: QrErrorCorrectLevel.high,
      );
      final qrImage = QrImage(qrCode);

      for (final blendMode in [BlendMode.srcOver, BlendMode.srcIn]) {
        for (final coverQuietZone in [false, true]) {
          final decoration = PrettyQrDecoration(
            quietZone: const PrettyQrQuietZone.modules(2),
            background: Colors.white,
            image: PrettyQrDecorationImage(
              image: provider,
              position: PrettyQrDecorationImagePosition.embedded,
              alignment: Alignment.topLeft,
              scale: 0.2,
            ),
            foregroundImage: PrettyQrDecorationImage(
              image: provider,
              alignment: Alignment.bottomRight,
              scale: 0.8,
              opacity: 0.5,
              blendMode: blendMode,
              coverQuietZone: coverQuietZone,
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
              const Rect.fromLTWH(0, 0, 160, 160),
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
