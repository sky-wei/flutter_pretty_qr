import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_version.dart';
import 'package:pretty_qr_code/src/base/pretty_qr_module.dart';
import 'package:pretty_qr_code/src/base/pretty_qr_neighbour_direction.dart';
import 'package:pretty_qr_code/src/base/extensions/pretty_qr_neighbour_direction_extensions.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_module_extensions.dart';
import 'package:pretty_qr_code/src/painting/svg/pretty_qr_svg_document.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_render_capabilities.dart';

/// Shared geometry and painting utilities for QR symbol and eye shapes.
@internal
abstract final class PrettyQrShapePathUtils {
  /// Returns `true` when individual paths should be drawn directly to the
  /// canvas instead of merging all modules into a single complex [Path].
  static bool shouldAvoidComplexPaths(PrettyQrPaintingContext context) {
    if (PrettyQrRenderCapabilities.needsAvoidComplexPaths) return true;
    return context.matrix.version > PrettyQrVersion.version16;
  }

  /// Paints dark modules using [buildModulePath], merging paths when safe.
  static void paintDiscreteModules({
    required PrettyQrPaintingContext context,
    required Color color,
    required Path Function(Rect moduleRect) buildModulePath,
    bool Function(PrettyQrModule module)? shouldSkipModule,
  }) {
    final canvasBounds = context.estimatedBounds;
    final avoidComplex = shouldAvoidComplexPaths(context);

    final fillPaint = PrettyQrBrush.from(color).toPaint(
      canvasBounds,
      textDirection: context.textDirection,
    )..style = PaintingStyle.fill;

    final mergedPath = avoidComplex ? null : Path();

    for (final module in context.matrix) {
      if (!module.isDark) continue;
      if (shouldSkipModule != null && shouldSkipModule(module)) continue;

      final modulePath = buildModulePath(module.resolveRect(context));
      if (avoidComplex) {
        context.canvas.drawPath(modulePath, fillPaint);
      } else {
        mergedPath!.addPath(modulePath, Offset.zero);
      }
    }

    if (mergedPath != null) {
      context.canvas.drawPath(mergedPath, fillPaint);
    }
  }

  /// Builds a rounded rectangle or continuous squircle [Path] for [rect].
  static Path buildRoundedRectPath({
    required Rect rect,
    required BorderRadius borderRadius,
    bool useSquircle = false,
    TextDirection? textDirection,
  }) {
    if (useSquircle) {
      return ContinuousRectangleBorder(
        borderRadius: borderRadius,
      ).getOuterPath(rect, textDirection: textDirection);
    }

    return Path()
      ..addRRect(borderRadius.resolve(textDirection).toRRect(rect))
      ..close();
  }

  /// Builds a 45-degree chamfered rectangle [Path] with per-corner cut sizes.
  static Path buildChamferedRectPath({
    required Rect rect,
    double topLeft = 0.0,
    double topRight = 0.0,
    double bottomRight = 0.0,
    double bottomLeft = 0.0,
  }) {
    final path = Path();
    writeChamferedRect(
      target: PrettyQrFlutterPathTarget(path),
      rect: rect,
      topLeft: topLeft,
      topRight: topRight,
      bottomRight: bottomRight,
      bottomLeft: bottomLeft,
    );
    return path;
  }

  /// Writes a 45-degree chamfered rectangle into [target].
  static void writeChamferedRect({
    required PrettyQrPathTarget target,
    required Rect rect,
    double topLeft = 0.0,
    double topRight = 0.0,
    double bottomRight = 0.0,
    double bottomLeft = 0.0,
  }) {
    final maxCut = rect.shortestSide / 2;
    final cutTopLeft = topLeft.clamp(0.0, maxCut);
    final cutTopRight = topRight.clamp(0.0, maxCut);
    final cutBottomRight = bottomRight.clamp(0.0, maxCut);
    final cutBottomLeft = bottomLeft.clamp(0.0, maxCut);

    target
      ..moveTo(rect.left + cutTopLeft, rect.top)
      ..lineTo(rect.right - cutTopRight, rect.top)
      ..lineTo(rect.right, rect.top + cutTopRight)
      ..lineTo(rect.right, rect.bottom - cutBottomRight)
      ..lineTo(rect.right - cutBottomRight, rect.bottom)
      ..lineTo(rect.left + cutBottomLeft, rect.bottom)
      ..lineTo(rect.left, rect.bottom - cutBottomLeft)
      ..lineTo(rect.left, rect.top + cutTopLeft)
      ..close();
  }

  /// Precomputes relative vertex offsets for a regular polygon centered at zero.
  static List<Offset> buildRegularPolygonOffsets({
    required int sides,
    required double radius,
    double rotationRadians = 0.0,
  }) {
    assert(sides >= 3);
    final step = (math.pi * 2) / sides;
    final startAngle = -math.pi / 2 + rotationRadians;

    return List<Offset>.generate(
      sides,
      (index) {
        final angle = startAngle + step * index;
        return Offset(
          math.cos(angle) * radius,
          math.sin(angle) * radius,
        );
      },
      growable: false,
    );
  }

  /// Precomputes relative vertex offsets for a star polygon centered at zero.
  static List<Offset> buildStarPolygonOffsets({
    required int points,
    required double outerRadius,
    required double innerRadiusRatio,
  }) {
    assert(points >= 3);
    final totalVertices = points * 2;
    final step = math.pi / points;
    final innerRadius = outerRadius * innerRadiusRatio;
    const startAngle = -math.pi / 2;

    return List<Offset>.generate(
      totalVertices,
      (index) {
        final angle = startAngle + step * index;
        final vertexRadius = index.isEven ? outerRadius : innerRadius;
        return Offset(
          math.cos(angle) * vertexRadius,
          math.sin(angle) * vertexRadius,
        );
      },
      growable: false,
    );
  }

  /// Precomputes relative vertex offsets for a symmetric cross centered at zero.
  static List<Offset> buildCrossPolygonOffsets({
    required double halfExtent,
    required double thicknessRatio,
  }) {
    final armHalf = halfExtent * thicknessRatio;
    return [
      Offset(-armHalf, -halfExtent),
      Offset(armHalf, -halfExtent),
      Offset(armHalf, -armHalf),
      Offset(halfExtent, -armHalf),
      Offset(halfExtent, armHalf),
      Offset(armHalf, armHalf),
      Offset(armHalf, halfExtent),
      Offset(-armHalf, halfExtent),
      Offset(-armHalf, armHalf),
      Offset(-halfExtent, armHalf),
      Offset(-halfExtent, -armHalf),
      Offset(-armHalf, -armHalf),
    ];
  }

  /// Builds a closed polygon [Path] centered at [center] from relative [offsets].
  ///
  /// When [rounding] > 0, rounds each vertex using quadratic Bezier curves.
  static Path buildPolygonPath({
    required Offset center,
    required List<Offset> offsets,
    double rounding = 0.0,
  }) {
    final path = Path();
    writePolygon(
      target: PrettyQrFlutterPathTarget(path),
      center: center,
      offsets: offsets,
      rounding: rounding,
    );
    return path;
  }

  /// Writes a closed polygon (optionally corner-rounded) into [target].
  static void writePolygon({
    required PrettyQrPathTarget target,
    required Offset center,
    required List<Offset> offsets,
    double rounding = 0.0,
  }) {
    final vertexCount = offsets.length;
    assert(vertexCount >= 3);

    if (rounding <= 0.001) {
      final first = center + offsets[0];
      target.moveTo(first.dx, first.dy);
      for (int index = 1; index < vertexCount; index++) {
        final vertex = center + offsets[index];
        target.lineTo(vertex.dx, vertex.dy);
      }
      target.close();
      return;
    }

    final clampedRounding = rounding.clamp(0.0, 1.0);
    for (int index = 0; index < vertexCount; index++) {
      final previous = center + offsets[(index - 1 + vertexCount) % vertexCount];
      final current = center + offsets[index];
      final next = center + offsets[(index + 1) % vertexCount];

      final toPrev = previous - current;
      final toNext = next - current;
      final prevLen = toPrev.distance;
      final nextLen = toNext.distance;

      if (prevLen <= 0.0001 || nextLen <= 0.0001) continue;

      final trimLength = math.min(prevLen, nextLen) * 0.45 * clampedRounding;
      final startPoint = current + (toPrev / prevLen) * trimLength;
      final endPoint = current + (toNext / nextLen) * trimLength;

      if (index == 0) {
        target.moveTo(startPoint.dx, startPoint.dy);
      } else {
        target.lineTo(startPoint.dx, startPoint.dy);
      }
      target.quadraticBezierTo(current.dx, current.dy, endPoint.dx, endPoint.dy);
    }

    target.close();
  }

  /// Builds inner concave corner bridges for a light module surrounded by dark
  /// neighbors. When [useBevel] is `true`, uses 45-degree straight chamfers
  /// instead of quadratic curves.
  static Path buildInnerCornerBridges({
    required Rect moduleRect,
    required Set<PrettyQrNeighbourDirection> neighbours,
    required double padding,
    bool useBevel = false,
  }) {
    final path = Path();
    writeInnerCornerBridges(
      target: PrettyQrFlutterPathTarget(path),
      moduleRect: moduleRect,
      neighbours: neighbours,
      padding: padding,
      useBevel: useBevel,
    );
    return path;
  }

  /// Writes inner concave corner bridges into [target].
  static void writeInnerCornerBridges({
    required PrettyQrPathTarget target,
    required Rect moduleRect,
    required Set<PrettyQrNeighbourDirection> neighbours,
    required double padding,
    bool useBevel = false,
  }) {
    if (padding <= 0.0001) return;

    void addCorner(Offset firstPoint, Offset centerPoint, Offset lastPoint) {
      target.moveTo(firstPoint.dx, firstPoint.dy);
      if (useBevel) {
        target.lineTo(lastPoint.dx, lastPoint.dy);
      } else {
        target.quadraticBezierTo(
          centerPoint.dx,
          centerPoint.dy,
          lastPoint.dx,
          lastPoint.dy,
        );
      }
      target
        ..lineTo(centerPoint.dx, centerPoint.dy)
        ..close();
    }

    if (neighbours.atTopAndLeft && neighbours.atToptLeft) {
      addCorner(
        moduleRect.topLeft.translate(0, padding),
        moduleRect.topLeft,
        moduleRect.topLeft.translate(padding, 0),
      );
    }

    if (neighbours.atTopAndRight && neighbours.atToptRight) {
      addCorner(
        moduleRect.topRight.translate(-padding, 0),
        moduleRect.topRight,
        moduleRect.topRight.translate(0, padding),
      );
    }

    if (neighbours.atBottomAndLeft && neighbours.atBottomLeft) {
      addCorner(
        moduleRect.bottomLeft.translate(0, -padding),
        moduleRect.bottomLeft,
        moduleRect.bottomLeft.translate(padding, 0),
      );
    }

    if (neighbours.atBottomAndRight && neighbours.atBottomRight) {
      addCorner(
        moduleRect.bottomRight.translate(-padding, 0),
        moduleRect.bottomRight,
        moduleRect.bottomRight.translate(0, -padding),
      );
    }
  }

  /// Paints dark and light modules using neighbour-aware path builders.
  static void paintNeighbourFlowModules({
    required PrettyQrPaintingContext context,
    required Color color,
    required double cornerPaddingRatio,
    required Path Function(
      Rect moduleRect,
      Set<PrettyQrNeighbourDirection> neighbours,
    ) buildDarkModulePath,
    bool useBevel = false,
  }) {
    final avoidComplex = shouldAvoidComplexPaths(context);
    final fillPaint = PrettyQrBrush.from(color).toPaint(
      context.estimatedBounds,
      textDirection: context.textDirection,
    )..style = PaintingStyle.fill;

    final mergedPath = avoidComplex ? null : Path();

    for (final module in context.matrix) {
      final moduleRect = module.resolveRect(context);
      final neighbours = context.matrix.getNeighboursDirections(module);

      final modulePath = module.isDark
          ? buildDarkModulePath(moduleRect, neighbours)
          : buildInnerCornerBridges(
              moduleRect: moduleRect,
              neighbours: neighbours,
              padding: cornerPaddingRatio * moduleRect.longestSide,
              useBevel: useBevel,
            );

      if (avoidComplex) {
        context.canvas.drawPath(modulePath, fillPaint);
      } else {
        mergedPath!.addPath(modulePath, Offset.zero);
      }
    }

    if (mergedPath != null) {
      context.canvas.drawPath(mergedPath, fillPaint);
    }
  }
}
