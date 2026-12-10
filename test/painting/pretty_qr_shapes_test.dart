import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pretty_qr_code/pretty_qr_code.dart';

void main() {
  group('PrettyQrPositionDetectionPattern.corner', () {
    test('identifies topLeft, topRight, and bottomLeft corners', () {
      final patterns = const PrettyQrFinderPattern.of(PrettyQrVersion.version07)
          .positionDetectionPatterns;

      expect(
        patterns.map((pattern) => pattern.corner).toSet(),
        equals({
          PrettyQrFinderPatternCorner.topLeft,
          PrettyQrFinderPatternCorner.topRight,
          PrettyQrFinderPatternCorner.bottomLeft,
        }),
      );
    });
  });

  group('PrettyQrCustomShape.lerp', () {
    test('handles null optional pattern shapes without throwing', () {
      const source = PrettyQrCustomShape(
        PrettyQrDiamondSymbol(density: 0.6),
      );
      const target = PrettyQrCustomShape(
        PrettyQrDiamondSymbol(density: 1.0),
      );

      final lerped = PrettyQrShape.lerp(source, target, 0.5)
          as PrettyQrCustomShape?;

      expect(lerped, isNotNull);
      expect(lerped!.finderPattern, isNull);
      expect(lerped.timingPatterns, isNull);
      expect(lerped.alignmentPatterns, isNull);
      expect(
        (lerped.shape as PrettyQrDiamondSymbol).density,
        closeTo(0.8, 0.001),
      );
    });

    test('interpolates non-null finderPattern using PrettyQrEyeShape', () {
      const source = PrettyQrCustomShape(
        PrettyQrBarsSymbol(roundFactor: 0.0),
        finderPattern: PrettyQrEyeShape(
          frameRoundFactor: 0.2,
          ballRoundFactor: 0.2,
          frameStrokeScale: 0.8,
          ballScale: 0.8,
        ),
      );
      const target = PrettyQrCustomShape(
        PrettyQrBarsSymbol(roundFactor: 1.0),
        finderPattern: PrettyQrEyeShape(
          frameRoundFactor: 1.0,
          ballRoundFactor: 1.0,
          frameStrokeScale: 1.2,
          ballScale: 1.0,
        ),
      );

      final lerped = PrettyQrShape.lerp(source, target, 0.5)
          as PrettyQrCustomShape?;
      final lerpedEye = lerped!.finderPattern! as PrettyQrEyeShape;

      expect(lerpedEye.frameRoundFactor, closeTo(0.6, 0.001));
      expect(lerpedEye.ballRoundFactor, closeTo(0.6, 0.001));
      expect(lerpedEye.frameStrokeScale, closeTo(1.0, 0.001));
      expect(lerpedEye.ballScale, closeTo(0.9, 0.001));
    });
  });

  group('New symbol shapes equality and lerp', () {
    final shapePairs = <(PrettyQrShape, PrettyQrShape)>[
      (
        const PrettyQrEyeShape(
          color: Color(0xFF111111),
          frameShape: PrettyQrEyeFrameShape.leaf,
          ballShape: PrettyQrEyeBallShape.diamond,
          frameRoundFactor: 0.2,
          ballRoundFactor: 0.2,
        ),
        const PrettyQrEyeShape(
          color: Color(0xFF333333),
          frameShape: PrettyQrEyeFrameShape.teardrop,
          ballShape: PrettyQrEyeBallShape.star,
          frameRoundFactor: 0.8,
          ballRoundFactor: 0.8,
        ),
      ),
      (
        const PrettyQrBarsSymbol(
          color: Color(0xFF111111),
          axis: Axis.horizontal,
          density: 0.6,
          roundFactor: 0.0,
        ),
        const PrettyQrBarsSymbol(
          color: Color(0xFF333333),
          axis: Axis.vertical,
          density: 1.0,
          roundFactor: 1.0,
        ),
      ),
      (
        const PrettyQrLiquidSymbol(
          color: Color(0xFF111111),
          roundFactor: 0.2,
        ),
        const PrettyQrLiquidSymbol(
          color: Color(0xFF333333),
          roundFactor: 1.0,
        ),
      ),
      (
        const PrettyQrBevelSymbol(
          color: Color(0xFF111111),
          bevelFactor: 0.2,
        ),
        const PrettyQrBevelSymbol(
          color: Color(0xFF333333),
          bevelFactor: 0.8,
        ),
      ),
      (
        const PrettyQrDiamondSymbol(
          color: Color(0xFF111111),
          density: 0.6,
          rounding: 0.0,
        ),
        const PrettyQrDiamondSymbol(
          color: Color(0xFF333333),
          density: 1.0,
          rounding: 0.8,
        ),
      ),
      (
        const PrettyQrStarSymbol(
          color: Color(0xFF111111),
          density: 0.6,
          points: 4,
          innerRadiusRatio: 0.3,
          rounding: 0.0,
        ),
        const PrettyQrStarSymbol(
          color: Color(0xFF333333),
          density: 1.0,
          points: 5,
          innerRadiusRatio: 0.5,
          rounding: 0.6,
        ),
      ),
      (
        const PrettyQrCrossSymbol(
          color: Color(0xFF111111),
          density: 0.6,
          thicknessRatio: 0.3,
          rounding: 0.0,
        ),
        const PrettyQrCrossSymbol(
          color: Color(0xFF333333),
          density: 1.0,
          thicknessRatio: 0.5,
          rounding: 0.8,
        ),
      ),
      (
        const PrettyQrHexagonSymbol(
          color: Color(0xFF111111),
          density: 0.6,
          rounding: 0.0,
          pointyTop: true,
        ),
        const PrettyQrHexagonSymbol(
          color: Color(0xFF333333),
          density: 1.0,
          rounding: 0.6,
          pointyTop: false,
        ),
      ),
      (
        const PrettyQrHalftoneSymbol(
          color: Color(0xFF111111),
          accentColor: Color(0xFFD81B60),
          minDensity: 0.4,
          maxDensity: 0.9,
          rounding: 0.2,
          invertScale: true,
        ),
        const PrettyQrHalftoneSymbol(
          color: Color(0xFF333333),
          accentColor: Color(0xFF00897B),
          minDensity: 0.6,
          maxDensity: 1.0,
          rounding: 1.0,
          invertScale: false,
        ),
      ),
      (
        const PrettyQrEyeShape(
          color: Color(0xFF111111),
          cornerFrameColors: {
            PrettyQrFinderPatternCorner.topLeft: Colors.indigo,
            PrettyQrFinderPatternCorner.topRight: Colors.teal,
            PrettyQrFinderPatternCorner.bottomLeft: Colors.pink,
          },
          cornerBallColors: {
            PrettyQrFinderPatternCorner.topLeft: Colors.amber,
          },
        ),
        const PrettyQrEyeShape(
          color: Color(0xFF333333),
          cornerFrameColors: {
            PrettyQrFinderPatternCorner.topLeft: Colors.deepPurple,
            PrettyQrFinderPatternCorner.topRight: Colors.cyan,
            PrettyQrFinderPatternCorner.bottomLeft: Colors.orange,
          },
        ),
      ),
    ];

    test('supports ==, hashCode, and lerp endpoints', () {
      for (final (first, second) in shapePairs) {
        expect(first == second, isFalse);
        expect(first.hashCode == second.hashCode, isFalse);
        expect(identical(PrettyQrShape.lerp(first, first, 0.5), first), isTrue);
        expect(identical(PrettyQrShape.lerp(first, second, 0.0), first), isTrue);
        expect(
          identical(PrettyQrShape.lerp(first, second, 1.0), second),
          isTrue,
        );
        expect(PrettyQrShape.lerp(first, second, 0.5), isNotNull);
        expect(PrettyQrShape.lerp(null, second, 0.5), equals(second));
        expect(PrettyQrShape.lerp(first, null, 0.5), equals(first));
      }
    });
  });

  group('Painting smoke tests', () {
    test('renders all new module shapes and eye variants without errors', () {
      final smallCode = QrCode(
        payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
        errorCorrectLevel: QrErrorCorrectLevel.high,
      );
      final smallImage = QrImage(smallCode);
      final smallMatrix = PrettyQrMatrix.fromQrImage(smallImage);

      final largeCode = QrCode(
        payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
        errorCorrectLevel: QrErrorCorrectLevel.high,
        minTypeNumber: 18,
      );
      final largeMatrix = PrettyQrMatrix.fromQrImage(QrImage(largeCode));

      const gradientBrush = PrettyQrBrush.gradient(
        gradient: LinearGradient(
          colors: [Colors.indigo, Colors.pink],
        ),
      );

      final moduleShapes = <PrettyQrShape>[
        const PrettyQrBarsSymbol(color: gradientBrush, axis: Axis.horizontal),
        const PrettyQrBarsSymbol(color: gradientBrush, axis: Axis.vertical),
        const PrettyQrLiquidSymbol(color: gradientBrush),
        const PrettyQrBevelSymbol(color: gradientBrush),
        const PrettyQrDiamondSymbol(color: gradientBrush, rounding: 0.4),
        const PrettyQrStarSymbol(color: gradientBrush, rounding: 0.3),
        const PrettyQrCrossSymbol(color: gradientBrush, rounding: 0.4),
        const PrettyQrHexagonSymbol(color: gradientBrush, pointyTop: false),
        const PrettyQrHalftoneSymbol(
          color: gradientBrush,
          accentColor: Colors.pink,
        ),
        const PrettyQrShape.custom(
          PrettyQrHalftoneSymbol(
            color: Colors.indigo,
            accentColor: Colors.pink,
            invertScale: false,
          ),
          finderPattern: PrettyQrEyeShape(
            color: Colors.indigo,
            cornerFrameColors: {
              PrettyQrFinderPatternCorner.topLeft: Colors.indigo,
              PrettyQrFinderPatternCorner.topRight: Colors.teal,
              PrettyQrFinderPatternCorner.bottomLeft: Colors.deepOrange,
            },
            cornerBallColors: {
              PrettyQrFinderPatternCorner.topLeft: Colors.pink,
              PrettyQrFinderPatternCorner.topRight: Colors.amber,
              PrettyQrFinderPatternCorner.bottomLeft: Colors.purple,
            },
          ),
        ),
      ];

      for (final matrix in [smallMatrix, largeMatrix]) {
        for (final moduleShape in moduleShapes) {
          final recorder = ui.PictureRecorder();
          final context = PrettyQrPaintingContext(
            Canvas(recorder),
            const Rect.fromLTWH(0, 0, 240, 240),
            matrix: matrix,
          );
          moduleShape.paint(context);
          recorder.endRecording().dispose();
        }
      }

      for (final frameShape in PrettyQrEyeFrameShape.values) {
        for (final ballShape in PrettyQrEyeBallShape.values) {
          for (final symmetry in PrettyQrEyeSymmetry.values) {
            final recorder = ui.PictureRecorder();
            final context = PrettyQrPaintingContext(
              Canvas(recorder),
              const Rect.fromLTWH(0, 0, 240, 240),
              matrix: smallMatrix,
            );
            final customShape = PrettyQrShape.custom(
              const PrettyQrLiquidSymbol(color: gradientBrush),
              finderPattern: PrettyQrEyeShape(
                frameColor: Colors.deepPurple,
                ballColor: Colors.teal,
                frameShape: frameShape,
                ballShape: ballShape,
                symmetry: symmetry,
              ),
              alignmentPatterns: PrettyQrEyeShape(
                color: Colors.deepPurple,
                frameShape: frameShape,
                ballShape: ballShape,
                symmetry: symmetry,
              ),
            );
            customShape.paint(context);
            recorder.endRecording().dispose();
          }
        }
      }
    });

    testWidgets('PrettyQrView renders custom eye and module shapes', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox.square(
                dimension: 200,
                child: PrettyQrView.data(
                  data: 'pretty_qr_code',
                  errorCorrectLevel: QrErrorCorrectLevel.high,
                  decoration: const PrettyQrDecoration(
                    shape: PrettyQrShape.custom(
                      PrettyQrDiamondSymbol(rounding: 0.3),
                      finderPattern: PrettyQrEyeShape(
                        frameColor: Colors.indigo,
                        ballColor: Colors.pink,
                        frameShape: PrettyQrEyeFrameShape.teardrop,
                        ballShape: PrettyQrEyeBallShape.star,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(PrettyQrView), findsOneWidget);
    });
  });
}
