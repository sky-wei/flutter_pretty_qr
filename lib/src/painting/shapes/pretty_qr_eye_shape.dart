import 'dart:math' as math;
import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/base/components/pretty_qr_component.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_rectangle_extensions.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// Outer 7x7 frame styles for [PrettyQrEyeShape].
enum PrettyQrEyeFrameShape {
  /// Sharp 90-degree square frame.
  square,

  /// Uniformly rounded rectangle frame.
  rounded,

  /// Continuous-curvature superellipse (iOS-style squircle) frame.
  squircle,

  /// Circular ring frame.
  circle,

  /// Diagonal leaf-shaped frame with two rounded and two sharp corners.
  leaf,

  /// Teardrop-shaped frame with three rounded corners and one sharp corner.
  teardrop,

  /// Octagonal 45-degree chamfered frame.
  chamfered,

  /// Perimeter frame composed of 24 discrete circular dots.
  dotted,
}

/// Inner 3x3 ball (pupil) styles for [PrettyQrEyeShape].
enum PrettyQrEyeBallShape {
  /// Sharp 90-degree square ball.
  square,

  /// Uniformly rounded square ball.
  rounded,

  /// Continuous-curvature squircle ball.
  squircle,

  /// Solid circle ball.
  circle,

  /// Rotated 45-degree diamond ball.
  diamond,

  /// Diagonal leaf-shaped ball.
  leaf,

  /// Teardrop-shaped ball.
  teardrop,

  /// Four-pointed star ball.
  star,

  /// Symmetric cross / plus ball.
  cross,

  /// Regular hexagon ball.
  hexagon,
}

/// Orientation symmetry mode across the three finder patterns.
enum PrettyQrEyeSymmetry {
  /// Keeps identical orientation across all three corners.
  uniform,

  /// Mirrors asymmetric shapes radially outward from the QR center.
  radialOutward,

  /// Mirrors asymmetric shapes radially inward toward the QR center.
  radialInward,
}

/// A dedicated shape for QR Code Finder Patterns (and optional Alignment Patterns)
/// supporting independent outer frame and inner ball styles and colors.
@sealed
class PrettyQrEyeShape extends PrettyQrShape {
  /// Default color used when [frameColor] or [ballColor] is omitted.
  @nonVirtual
  final Color color;

  /// Optional override color or brush for the outer 7x7 frame.
  @nonVirtual
  final Color? frameColor;

  /// Optional override color or brush for the inner 3x3 ball.
  @nonVirtual
  final Color? ballColor;

  /// Optional per-corner colors or brushes for the three 7x7 finder frames.
  @nonVirtual
  final Map<PrettyQrFinderPatternCorner, Color>? cornerFrameColors;

  /// Optional per-corner colors or brushes for the three 3x3 finder balls.
  @nonVirtual
  final Map<PrettyQrFinderPatternCorner, Color>? cornerBallColors;

  /// Style of the outer 7x7 frame.
  @nonVirtual
  final PrettyQrEyeFrameShape frameShape;

  /// Style of the inner 3x3 ball.
  @nonVirtual
  final PrettyQrEyeBallShape ballShape;

  /// Corner rounding/chamfer factor (`0.0`–`1.0`) applied to [frameShape].
  @nonVirtual
  final double frameRoundFactor;

  /// Corner rounding factor (`0.0`–`1.0`) applied to [ballShape].
  @nonVirtual
  final double ballRoundFactor;

  /// Multiplier (`0.6`–`1.2`) applied to the standard 1-module frame stroke width.
  @nonVirtual
  final double frameStrokeScale;

  /// Multiplier (`0.6`–`1.15`) applied to the standard 3x3 inner ball bounds.
  @nonVirtual
  final double ballScale;

  /// Corner symmetry behavior for directional shapes such as leaf/teardrop.
  @nonVirtual
  final PrettyQrEyeSymmetry symmetry;

  /// Creates a customizable QR Code eye shape.
  @literal
  const PrettyQrEyeShape({
    this.color = const Color(0xFF000000),
    this.frameColor,
    this.ballColor,
    this.cornerFrameColors,
    this.cornerBallColors,
    this.frameShape = PrettyQrEyeFrameShape.rounded,
    this.ballShape = PrettyQrEyeBallShape.rounded,
    this.frameRoundFactor = 0.5,
    this.ballRoundFactor = 0.5,
    this.frameStrokeScale = 1.0,
    this.ballScale = 1.0,
    this.symmetry = PrettyQrEyeSymmetry.radialOutward,
  })  : assert(frameRoundFactor >= 0.0 && frameRoundFactor <= 1.0),
        assert(ballRoundFactor >= 0.0 && ballRoundFactor <= 1.0),
        assert(frameStrokeScale >= 0.6 && frameStrokeScale <= 1.2),
        assert(ballScale >= 0.6 && ballScale <= 1.15);

  @override
  void paint(PrettyQrPaintingContext context) {
    final matrix = context.matrix;
    final canvasBounds = context.estimatedBounds;
    final moduleDimension = context.moduleDimension;

    final framePathsByColor = <Color, Path>{};
    final ballPathsByColor = <Color, Path>{};

    Path framePathFor(Color resolvedColor) {
      return framePathsByColor.putIfAbsent(
        resolvedColor,
        () => Path()..fillType = PathFillType.evenOdd,
      );
    }

    Path ballPathFor(Color resolvedColor) {
      return ballPathsByColor.putIfAbsent(resolvedColor, Path.new);
    }

    final defaultFrameColor = frameColor ?? color;
    final defaultBallColor = ballColor ?? color;

    for (final pattern in matrix.positionDetectionPatterns) {
      final corner = pattern.corner;
      final patternRect = pattern.resolveRect(context);
      final resolvedFrameColor =
          cornerFrameColors?[corner] ?? defaultFrameColor;
      final resolvedBallColor = cornerBallColors?[corner] ?? defaultBallColor;

      _appendFramePath(
        targetPath: framePathFor(resolvedFrameColor),
        patternRect: patternRect,
        moduleDimension: moduleDimension,
        corner: corner,
        textDirection: context.textDirection,
      );

      final baseBallRect = patternRect.deflate(moduleDimension * 2);
      final scaledBallRect = _scaleRectFromCenter(baseBallRect, ballScale);
      _appendBallPath(
        targetPath: ballPathFor(resolvedBallColor),
        ballRect: scaledBallRect,
        corner: corner,
        textDirection: context.textDirection,
      );
    }

    for (final pattern in matrix.alignmentPatterns) {
      final centerModule = matrix.moduleAtOrNull(
        pattern.center.x,
        pattern.center.y,
      );
      if (centerModule == null || !centerModule.isDark) continue;

      final patternRect = pattern.resolveRect(context);
      _appendFramePath(
        targetPath: framePathFor(defaultFrameColor),
        patternRect: patternRect,
        moduleDimension: moduleDimension,
        corner: PrettyQrFinderPatternCorner.topLeft,
        isAlignment: true,
        textDirection: context.textDirection,
      );

      final baseBallRect = patternRect.deflate(moduleDimension * 2);
      final scaledBallRect = _scaleRectFromCenter(baseBallRect, ballScale);
      _appendBallPath(
        targetPath: ballPathFor(defaultBallColor),
        ballRect: scaledBallRect,
        corner: PrettyQrFinderPatternCorner.topLeft,
        textDirection: context.textDirection,
      );
    }

    for (final entry in framePathsByColor.entries) {
      final framePaint = PrettyQrBrush.from(entry.key).toPaint(
        canvasBounds,
        textDirection: context.textDirection,
      )..style = PaintingStyle.fill;
      context.canvas.drawPath(entry.value, framePaint);
    }

    for (final entry in ballPathsByColor.entries) {
      final ballPaint = PrettyQrBrush.from(entry.key).toPaint(
        canvasBounds,
        textDirection: context.textDirection,
      )..style = PaintingStyle.fill;
      context.canvas.drawPath(entry.value, ballPaint);
    }
  }

  @protected
  void _appendFramePath({
    required Path targetPath,
    required Rect patternRect,
    required double moduleDimension,
    required PrettyQrFinderPatternCorner corner,
    bool isAlignment = false,
    TextDirection? textDirection,
  }) {
    final strokeWidth = moduleDimension * frameStrokeScale;
    final innerRect = patternRect.deflate(strokeWidth);

    if (frameShape == PrettyQrEyeFrameShape.dotted) {
      final gridCount = isAlignment
          ? PrettyQrAlignmentPattern.dimension
          : PrettyQrPositionDetectionPattern.dimension;
      final dotRadius = moduleDimension * 0.45 * frameStrokeScale;
      for (int row = 0; row < gridCount; row++) {
        for (int col = 0; col < gridCount; col++) {
          final isBorder =
              row == 0 || row == gridCount - 1 || col == 0 || col == gridCount - 1;
          if (!isBorder) continue;

          final dotCenter = Offset(
            patternRect.left + (col + 0.5) * moduleDimension,
            patternRect.top + (row + 0.5) * moduleDimension,
          );
          targetPath.addOval(
            Rect.fromCircle(center: dotCenter, radius: dotRadius),
          );
        }
      }
      return;
    }

    if (frameShape == PrettyQrEyeFrameShape.circle) {
      targetPath
        ..addOval(patternRect)
        ..addOval(innerRect);
      return;
    }

    if (frameShape == PrettyQrEyeFrameShape.chamfered) {
      final maxOuterCut = patternRect.shortestSide * 0.32;
      final outerCut = maxOuterCut * frameRoundFactor;
      final innerCut = math.max(
        0.0,
        outerCut - (2.0 - math.sqrt2) * strokeWidth,
      );
      targetPath
        ..addPath(
          PrettyQrShapePathUtils.buildChamferedRectPath(
            rect: patternRect,
            topLeft: outerCut,
            topRight: outerCut,
            bottomRight: outerCut,
            bottomLeft: outerCut,
          ),
          Offset.zero,
        )
        ..addPath(
          PrettyQrShapePathUtils.buildChamferedRectPath(
            rect: innerRect,
            topLeft: innerCut,
            topRight: innerCut,
            bottomRight: innerCut,
            bottomLeft: innerCut,
          ),
          Offset.zero,
        );
      return;
    }

    final maxOuterRadius = patternRect.shortestSide / 2;
    final outerRadius = switch (frameShape) {
      PrettyQrEyeFrameShape.square => 0.0,
      PrettyQrEyeFrameShape.rounded ||
      PrettyQrEyeFrameShape.squircle ||
      PrettyQrEyeFrameShape.leaf ||
      PrettyQrEyeFrameShape.teardrop =>
        maxOuterRadius * frameRoundFactor,
      PrettyQrEyeFrameShape.circle ||
      PrettyQrEyeFrameShape.chamfered ||
      PrettyQrEyeFrameShape.dotted =>
        0.0,
    };
    final innerRadius = math.max(0.0, outerRadius - strokeWidth);

    final useSquircle = frameShape == PrettyQrEyeFrameShape.squircle;
    final outerBorderRadius = _resolveBorderRadius(
      shapeKind: frameShape,
      radiusValue: outerRadius,
      corner: corner,
    );
    final innerBorderRadius = _resolveBorderRadius(
      shapeKind: frameShape,
      radiusValue: innerRadius,
      corner: corner,
    );

    targetPath
      ..addPath(
        PrettyQrShapePathUtils.buildRoundedRectPath(
          rect: patternRect,
          borderRadius: outerBorderRadius,
          useSquircle: useSquircle,
          textDirection: textDirection,
        ),
        Offset.zero,
      )
      ..addPath(
        PrettyQrShapePathUtils.buildRoundedRectPath(
          rect: innerRect,
          borderRadius: innerBorderRadius,
          useSquircle: useSquircle,
          textDirection: textDirection,
        ),
        Offset.zero,
      );
  }

  @protected
  void _appendBallPath({
    required Path targetPath,
    required Rect ballRect,
    required PrettyQrFinderPatternCorner corner,
    TextDirection? textDirection,
  }) {
    final halfSide = ballRect.shortestSide / 2;
    final center = ballRect.center;

    switch (ballShape) {
      case PrettyQrEyeBallShape.square:
        targetPath.addRect(ballRect);
      case PrettyQrEyeBallShape.circle:
        targetPath.addOval(ballRect);
      case PrettyQrEyeBallShape.rounded:
      case PrettyQrEyeBallShape.squircle:
        final borderRadius = BorderRadius.all(
          Radius.circular(halfSide * ballRoundFactor),
        );
        targetPath.addPath(
          PrettyQrShapePathUtils.buildRoundedRectPath(
            rect: ballRect,
            borderRadius: borderRadius,
            useSquircle: ballShape == PrettyQrEyeBallShape.squircle,
            textDirection: textDirection,
          ),
          Offset.zero,
        );
      case PrettyQrEyeBallShape.leaf:
        final borderRadius = _resolveLeafBorderRadius(
          radiusValue: halfSide * ballRoundFactor,
          corner: corner,
        );
        targetPath.addPath(
          PrettyQrShapePathUtils.buildRoundedRectPath(
            rect: ballRect,
            borderRadius: borderRadius,
            textDirection: textDirection,
          ),
          Offset.zero,
        );
      case PrettyQrEyeBallShape.teardrop:
        final borderRadius = _resolveTeardropBorderRadius(
          radiusValue: halfSide * ballRoundFactor,
          corner: corner,
        );
        targetPath.addPath(
          PrettyQrShapePathUtils.buildRoundedRectPath(
            rect: ballRect,
            borderRadius: borderRadius,
            textDirection: textDirection,
          ),
          Offset.zero,
        );
      case PrettyQrEyeBallShape.diamond:
        final offsets = PrettyQrShapePathUtils.buildRegularPolygonOffsets(
          sides: 4,
          radius: halfSide,
        );
        targetPath.addPath(
          PrettyQrShapePathUtils.buildPolygonPath(
            center: center,
            offsets: offsets,
            rounding: ballRoundFactor,
          ),
          Offset.zero,
        );
      case PrettyQrEyeBallShape.star:
        final offsets = PrettyQrShapePathUtils.buildStarPolygonOffsets(
          points: 4,
          outerRadius: halfSide,
          innerRadiusRatio: 0.42,
        );
        targetPath.addPath(
          PrettyQrShapePathUtils.buildPolygonPath(
            center: center,
            offsets: offsets,
            rounding: ballRoundFactor * 0.5,
          ),
          Offset.zero,
        );
      case PrettyQrEyeBallShape.cross:
        final offsets = PrettyQrShapePathUtils.buildCrossPolygonOffsets(
          halfExtent: halfSide,
          thicknessRatio: 0.38,
        );
        targetPath.addPath(
          PrettyQrShapePathUtils.buildPolygonPath(
            center: center,
            offsets: offsets,
            rounding: ballRoundFactor * 0.5,
          ),
          Offset.zero,
        );
      case PrettyQrEyeBallShape.hexagon:
        final offsets = PrettyQrShapePathUtils.buildRegularPolygonOffsets(
          sides: 6,
          radius: halfSide,
        );
        targetPath.addPath(
          PrettyQrShapePathUtils.buildPolygonPath(
            center: center,
            offsets: offsets,
            rounding: ballRoundFactor,
          ),
          Offset.zero,
        );
    }
  }

  @protected
  BorderRadius _resolveBorderRadius({
    required PrettyQrEyeFrameShape shapeKind,
    required double radiusValue,
    required PrettyQrFinderPatternCorner corner,
  }) {
    if (shapeKind == PrettyQrEyeFrameShape.leaf) {
      return _resolveLeafBorderRadius(radiusValue: radiusValue, corner: corner);
    }
    if (shapeKind == PrettyQrEyeFrameShape.teardrop) {
      return _resolveTeardropBorderRadius(
        radiusValue: radiusValue,
        corner: corner,
      );
    }
    return BorderRadius.all(Radius.circular(radiusValue));
  }

  @protected
  BorderRadius _resolveLeafBorderRadius({
    required double radiusValue,
    required PrettyQrFinderPatternCorner corner,
  }) {
    final circular = Radius.circular(radiusValue);
    final sharpTopLeftBottomRight = switch (symmetry) {
      PrettyQrEyeSymmetry.uniform => true,
      PrettyQrEyeSymmetry.radialOutward =>
        corner == PrettyQrFinderPatternCorner.topLeft,
      PrettyQrEyeSymmetry.radialInward =>
        corner != PrettyQrFinderPatternCorner.topLeft,
    };

    if (sharpTopLeftBottomRight) {
      return BorderRadius.only(
        topRight: circular,
        bottomLeft: circular,
      );
    }
    return BorderRadius.only(
      topLeft: circular,
      bottomRight: circular,
    );
  }

  @protected
  BorderRadius _resolveTeardropBorderRadius({
    required double radiusValue,
    required PrettyQrFinderPatternCorner corner,
  }) {
    final circular = Radius.circular(radiusValue);
    final sharpCorner = switch (symmetry) {
      PrettyQrEyeSymmetry.uniform => PrettyQrFinderPatternCorner.topLeft,
      PrettyQrEyeSymmetry.radialOutward => corner,
      PrettyQrEyeSymmetry.radialInward => switch (corner) {
        PrettyQrFinderPatternCorner.topLeft => null,
        PrettyQrFinderPatternCorner.topRight =>
          PrettyQrFinderPatternCorner.bottomLeft,
        PrettyQrFinderPatternCorner.bottomLeft =>
          PrettyQrFinderPatternCorner.topRight,
      },
    };

    return BorderRadius.only(
      topLeft: sharpCorner == PrettyQrFinderPatternCorner.topLeft
          ? Radius.zero
          : circular,
      topRight: sharpCorner == PrettyQrFinderPatternCorner.topRight
          ? Radius.zero
          : circular,
      bottomLeft: sharpCorner == PrettyQrFinderPatternCorner.bottomLeft
          ? Radius.zero
          : circular,
      bottomRight: sharpCorner == null ? Radius.zero : circular,
    );
  }

  @protected
  Rect _scaleRectFromCenter(Rect rect, double scale) {
    if (scale == 1.0) return rect;
    return Rect.fromCenter(
      center: rect.center,
      width: rect.width * scale,
      height: rect.height * scale,
    );
  }

  @override
  PrettyQrEyeShape? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrEyeShape) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrEyeShape(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      frameColor: PrettyQrBrush.lerp(a.frameColor, frameColor, t),
      ballColor: PrettyQrBrush.lerp(a.ballColor, ballColor, t),
      cornerFrameColors: _lerpCornerColors(
        sourceMap: a.cornerFrameColors,
        targetMap: cornerFrameColors,
        sourceFallback: a.frameColor ?? a.color,
        targetFallback: frameColor ?? color,
        progress: t,
      ),
      cornerBallColors: _lerpCornerColors(
        sourceMap: a.cornerBallColors,
        targetMap: cornerBallColors,
        sourceFallback: a.ballColor ?? a.color,
        targetFallback: ballColor ?? color,
        progress: t,
      ),
      frameShape: t < 0.5 ? a.frameShape : frameShape,
      ballShape: t < 0.5 ? a.ballShape : ballShape,
      frameRoundFactor: lerpDouble(a.frameRoundFactor, frameRoundFactor, t)!,
      ballRoundFactor: lerpDouble(a.ballRoundFactor, ballRoundFactor, t)!,
      frameStrokeScale: lerpDouble(a.frameStrokeScale, frameStrokeScale, t)!,
      ballScale: lerpDouble(a.ballScale, ballScale, t)!,
      symmetry: t < 0.5 ? a.symmetry : symmetry,
    );
  }

  @override
  PrettyQrEyeShape? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrEyeShape) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrEyeShape(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      frameColor: PrettyQrBrush.lerp(frameColor, b.frameColor, t),
      ballColor: PrettyQrBrush.lerp(ballColor, b.ballColor, t),
      cornerFrameColors: _lerpCornerColors(
        sourceMap: cornerFrameColors,
        targetMap: b.cornerFrameColors,
        sourceFallback: frameColor ?? color,
        targetFallback: b.frameColor ?? b.color,
        progress: t,
      ),
      cornerBallColors: _lerpCornerColors(
        sourceMap: cornerBallColors,
        targetMap: b.cornerBallColors,
        sourceFallback: ballColor ?? color,
        targetFallback: b.ballColor ?? b.color,
        progress: t,
      ),
      frameShape: t < 0.5 ? frameShape : b.frameShape,
      ballShape: t < 0.5 ? ballShape : b.ballShape,
      frameRoundFactor: lerpDouble(frameRoundFactor, b.frameRoundFactor, t)!,
      ballRoundFactor: lerpDouble(ballRoundFactor, b.ballRoundFactor, t)!,
      frameStrokeScale: lerpDouble(frameStrokeScale, b.frameStrokeScale, t)!,
      ballScale: lerpDouble(ballScale, b.ballScale, t)!,
      symmetry: t < 0.5 ? symmetry : b.symmetry,
    );
  }

  @protected
  static Map<PrettyQrFinderPatternCorner, Color>? _lerpCornerColors({
    required Map<PrettyQrFinderPatternCorner, Color>? sourceMap,
    required Map<PrettyQrFinderPatternCorner, Color>? targetMap,
    required Color sourceFallback,
    required Color targetFallback,
    required double progress,
  }) {
    if (sourceMap == null && targetMap == null) return null;
    return {
      for (final corner in PrettyQrFinderPatternCorner.values)
        corner: PrettyQrBrush.lerp(
          sourceMap?[corner] ?? sourceFallback,
          targetMap?[corner] ?? targetFallback,
          progress,
        )!,
    };
  }

  @protected
  static int _cornerMapHash(Map<PrettyQrFinderPatternCorner, Color>? map) {
    if (map == null) return 0;
    return Object.hashAll([
      for (final corner in PrettyQrFinderPatternCorner.values) map[corner],
    ]);
  }

  @protected
  static bool _cornerMapsEqual(
    Map<PrettyQrFinderPatternCorner, Color>? first,
    Map<PrettyQrFinderPatternCorner, Color>? second,
  ) {
    if (identical(first, second)) return true;
    if (first == null || second == null) return false;
    for (final corner in PrettyQrFinderPatternCorner.values) {
      if (first[corner] != second[corner]) return false;
    }
    return true;
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      color,
      frameColor,
      ballColor,
      _cornerMapHash(cornerFrameColors),
      _cornerMapHash(cornerBallColors),
      frameShape,
      ballShape,
      frameRoundFactor,
      ballRoundFactor,
      frameStrokeScale,
      ballScale,
      symmetry,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrEyeShape &&
        other.color == color &&
        other.frameColor == frameColor &&
        other.ballColor == ballColor &&
        _cornerMapsEqual(other.cornerFrameColors, cornerFrameColors) &&
        _cornerMapsEqual(other.cornerBallColors, cornerBallColors) &&
        other.frameShape == frameShape &&
        other.ballShape == ballShape &&
        other.frameRoundFactor == frameRoundFactor &&
        other.ballRoundFactor == ballRoundFactor &&
        other.frameStrokeScale == frameStrokeScale &&
        other.ballScale == ballScale &&
        other.symmetry == symmetry;
  }
}
