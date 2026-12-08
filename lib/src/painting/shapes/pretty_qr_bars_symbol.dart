import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_module_extensions.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// A QR Code style that merges adjacent dark modules into continuous
/// horizontal or vertical capsule bars.
@sealed
class PrettyQrBarsSymbol extends PrettyQrShape {
  /// The color or brush to use when filling the QR Code.
  @nonVirtual
  final Color color;

  /// The orientation along which adjacent dark modules are merged.
  @nonVirtual
  final Axis axis;

  /// Ratio (`0.0`–`1.0`) controlling bar thickness relative to module size.
  @nonVirtual
  final double density;

  /// Corner rounding factor (`0.0`–`1.0`) for bar ends.
  @nonVirtual
  final double roundFactor;

  /// Creates a bar-styled QR Code shape.
  @literal
  const PrettyQrBarsSymbol({
    this.color = const Color(0xFF000000),
    this.axis = Axis.horizontal,
    this.density = 0.85,
    this.roundFactor = 1.0,
  })  : assert(density >= 0.0 && density <= 1.0),
        assert(roundFactor >= 0.0 && roundFactor <= 1.0);

  @override
  void paint(PrettyQrPaintingContext context) {
    final matrix = context.matrix;
    final dimension = matrix.dimension;
    final moduleDimension = context.moduleDimension;
    final avoidComplex = PrettyQrShapePathUtils.shouldAvoidComplexPaths(
      context,
    );

    final halfModule = moduleDimension / 2;
    final effectiveHalf = clampDouble(halfModule * density, 1.0, halfModule);
    final inset = halfModule - effectiveHalf;
    final cornerRadius = Radius.circular(effectiveHalf * roundFactor);

    final fillPaint = PrettyQrBrush.from(color).toPaint(
      context.estimatedBounds,
      textDirection: context.textDirection,
    )..style = PaintingStyle.fill;

    final mergedPath = avoidComplex ? null : Path();

    for (int outer = 0; outer < dimension; outer++) {
      int? runStart;
      for (int inner = 0; inner <= dimension; inner++) {
        final isDark = inner < dimension &&
            (axis == Axis.horizontal
                ? matrix.moduleAt(inner, outer).isDark
                : matrix.moduleAt(outer, inner).isDark);

        if (isDark) {
          runStart ??= inner;
          continue;
        }

        if (runStart == null) continue;

        final startModule = axis == Axis.horizontal
            ? matrix.moduleAt(runStart, outer)
            : matrix.moduleAt(outer, runStart);
        final endModule = axis == Axis.horizontal
            ? matrix.moduleAt(inner - 1, outer)
            : matrix.moduleAt(outer, inner - 1);

        final startRect = startModule.resolveRect(context);
        final endRect = endModule.resolveRect(context);
        final barRect = Rect.fromLTRB(
          startRect.left + inset,
          startRect.top + inset,
          endRect.right - inset,
          endRect.bottom - inset,
        );
        final barRRect = RRect.fromRectAndRadius(barRect, cornerRadius);

        if (avoidComplex) {
          context.canvas.drawRRect(barRRect, fillPaint);
        } else {
          mergedPath!.addRRect(barRRect);
        }
        runStart = null;
      }
    }

    if (mergedPath != null) {
      context.canvas.drawPath(mergedPath, fillPaint);
    }
  }

  @override
  PrettyQrBarsSymbol? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrBarsSymbol) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrBarsSymbol(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      axis: t < 0.5 ? a.axis : axis,
      density: lerpDouble(a.density, density, t)!,
      roundFactor: lerpDouble(a.roundFactor, roundFactor, t)!,
    );
  }

  @override
  PrettyQrBarsSymbol? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrBarsSymbol) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrBarsSymbol(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      axis: t < 0.5 ? axis : b.axis,
      density: lerpDouble(density, b.density, t)!,
      roundFactor: lerpDouble(roundFactor, b.roundFactor, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, color, axis, density, roundFactor);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrBarsSymbol &&
        other.color == color &&
        other.axis == axis &&
        other.density == density &&
        other.roundFactor == roundFactor;
  }
}
