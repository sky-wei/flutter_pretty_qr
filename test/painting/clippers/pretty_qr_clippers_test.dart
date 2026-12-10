import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PrettyQrRoundedRectangleClipper', () {
    test('builds valid clip path and supports equality', () {
      const first = PrettyQrRoundedRectangleClipper(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      );
      final second = PrettyQrRoundedRectangleClipper.circular(16);
      const third = PrettyQrRoundedRectangleClipper(
        borderRadius: BorderRadius.all(Radius.circular(8)),
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
      expect(first == third, isFalse);

      final path = first.getClip(const Size(100, 100));
      expect(path.getBounds(), equals(const Rect.fromLTWH(0, 0, 100, 100)));
    });
  });

  group('PrettyQrSquircleClipper', () {
    test('builds valid squircle clip path and supports equality', () {
      const first = PrettyQrSquircleClipper();
      const second = PrettyQrSquircleClipper();
      const third = PrettyQrSquircleClipper(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
      expect(first == third, isFalse);

      final path = first.getClip(const Size(80, 80));
      expect(path.getBounds(), equals(const Rect.fromLTWH(0, 0, 80, 80)));
    });
  });

  group('PrettyQrDecorationImage borderSide', () {
    test('supports borderSide equality, lerp, and painter rendering', () async {
      const first = PrettyQrDecorationImage(
        image: AssetImage('images/flutter.png'),
        clipper: PrettyQrRoundedRectangleClipper(),
        borderSide: BorderSide(color: Colors.white, width: 4),
      );
      const second = PrettyQrDecorationImage(
        image: AssetImage('images/flutter.png'),
        clipper: PrettyQrSquircleClipper(),
        borderSide: BorderSide(color: Colors.black, width: 8),
      );

      final lerped = PrettyQrDecorationImage.lerp(first, second, 0.5)!;
      expect(lerped.borderSide, isNotNull);
      expect(lerped.borderSide!.width, closeTo(6.0, 0.001));

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 8, 8),
        Paint()..color = Colors.blue,
      );
      final picture = recorder.endRecording();
      final uiImage = await picture.toImage(8, 8);
      final bytes = await uiImage.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      uiImage.dispose();

      final qrImage = QrImage(
        QrCode(payload: QrPayload.fromString('pretty_qr_code')),
      );
      final decoration = PrettyQrDecoration(
        image: PrettyQrDecorationImage(
          image: MemoryImage(bytes!.buffer.asUint8List()),
          clipper: const PrettyQrRoundedRectangleClipper(),
          borderSide: const BorderSide(color: Colors.white, width: 4),
        ),
      );

      final exported = await qrImage.toImage(size: 128, decoration: decoration);
      expect(exported.width, equals(128));
      exported.dispose();

      final painter = PrettyQrPainter(onChanged: () {}, decoration: decoration);
      painter.dispose();
    });
  });
}
