import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/pretty_qr_code.dart';

void main() {
  group('PrettyQrScannabilityAnalyzer', () {
    test('reports optimal status for high contrast clean QR code', () {
      final qrImage = QrImage(
        QrCode(
          payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
          errorCorrectLevel: QrErrorCorrectLevel.high,
        ),
      );

      final report = PrettyQrScannabilityAnalyzer.analyze(
        qrImage: qrImage,
        decoration: const PrettyQrDecoration(
          background: Colors.white,
          shape: PrettyQrSmoothSymbol(color: Colors.black),
        ),
      );

      expect(report.status, equals(PrettyQrScannabilityStatus.optimal));
      expect(report.isScannable, isTrue);
      expect(report.contrastRatio, closeTo(21.0, 0.1));
      expect(report.occludedModuleRatio, equals(0.0));
      expect(report.issues, isEmpty);
    });

    test('flags risky low contrast when module color matches background', () {
      final qrImage = QrImage(
        QrCode(
          payload: QrPayload.fromString('pretty_qr_code'),
          errorCorrectLevel: QrErrorCorrectLevel.medium,
        ),
      );

      final report = PrettyQrScannabilityAnalyzer.analyze(
        qrImage: qrImage,
        decoration: const PrettyQrDecoration(
          background: Colors.white,
          shape: PrettyQrDotsSymbol(color: Color(0xFFE0E0E0)),
        ),
      );

      expect(report.status, equals(PrettyQrScannabilityStatus.risky));
      expect(report.isScannable, isFalse);
      expect(
        report.issues.any(
          (issue) => issue.type == PrettyQrScannabilityIssueType.lowContrast,
        ),
        isTrue,
      );
    });

    test('flags risky occlusion when large embedded image exceeds ECC', () {
      final qrImage = QrImage(
        QrCode(
          payload: QrPayload.fromString('pretty_qr_code'),
          errorCorrectLevel: QrErrorCorrectLevel.low,
        ),
      );

      final report = PrettyQrScannabilityAnalyzer.analyze(
        qrImage: qrImage,
        decoration: const PrettyQrDecoration(
          image: PrettyQrDecorationImage(
            image: AssetImage('images/flutter.png'),
            scale: 0.45,
          ),
        ),
      );

      expect(report.status, equals(PrettyQrScannabilityStatus.risky));
      expect(report.occludedModuleRatio, greaterThan(0.07));
      expect(
        report.issues.any(
          (issue) =>
              issue.type ==
              PrettyQrScannabilityIssueType.occlusionExceedsRecovery,
        ),
        isTrue,
      );
    });

    test('flags complex background image without backdrop and missing quiet zone', () {
      final qrImage = QrImage(
        QrCode(
          payload: QrPayload.fromString('pretty_qr_code'),
          errorCorrectLevel: QrErrorCorrectLevel.high,
        ),
      );

      final report = PrettyQrScannabilityAnalyzer.analyze(
        qrImage: qrImage,
        decoration: const PrettyQrDecoration(
          backgroundImage: PrettyQrDecorationImage(
            image: AssetImage('images/flutter.png'),
            scale: 1.0,
            opacity: 0.8,
          ),
          shape: PrettyQrDiamondSymbol(density: 0.45),
        ),
      );

      expect(report.status, equals(PrettyQrScannabilityStatus.caution));
      final types = report.issues.map((issue) => issue.type).toSet();
      expect(
        types,
        containsAll({
          PrettyQrScannabilityIssueType.complexBackgroundWithoutBackdrop,
          PrettyQrScannabilityIssueType.missingQuietZone,
          PrettyQrScannabilityIssueType.lowDensity,
        }),
      );
    });
  });
}
