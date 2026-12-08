import 'dart:ui';

import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// A star/sparkle QR Code style where each dark module is drawn as a star.
@sealed
class PrettyQrStarSymbol extends PrettyQrShape {
  /// The color or brush to use when filling the QR Code.
  @nonVirtual
  final Color color;

  /// Ratio (`0.0`–`1.0`) controlling star size relative to the module cell.
  @nonVirtual
  final double density;

  /// Number of outer star points (minimum `3`, defaults to `4`).
  @nonVirtual
  final int points;

  /// Inner valley radius ratio (`0.2`–`0.8`) relative to outer star radius.
  @nonVirtual
  final double innerRadiusRatio;

  /// Vertex rounding factor (`0.0`–`1.0`).
  @nonVirtual
  final double rounding;

  /// Creates a star-styled QR Code shape.
  @literal
  const PrettyQrStarSymbol({
    this.color = const Color(0xFF000000),
    this.density = 1.0,
    this.points = 4,
    this.innerRadiusRatio = 0.42,
    this.rounding = 0.0,
  })  : assert(density >= 0.0 && density <= 1.0),
        assert(points >= 3),
        assert(innerRadiusRatio >= 0.2 && innerRadiusRatio <= 0.8),
        assert(rounding >= 0.0 && rounding <= 1.0);

  @override
  void paint(PrettyQrPaintingContext context) {
    final halfModule = context.moduleDimension / 2;
    final effectiveRadius = clampDouble(halfModule * density, 1.0, halfModule);
    final offsets = PrettyQrShapePathUtils.buildStarPolygonOffsets(
      points: points,
      outerRadius: effectiveRadius,
      innerRadiusRatio: innerRadiusRatio,
    );

    PrettyQrShapePathUtils.paintDiscreteModules(
      context: context,
      color: color,
      buildModulePath: (moduleRect) {
        return PrettyQrShapePathUtils.buildPolygonPath(
          center: moduleRect.center,
          offsets: offsets,
          rounding: rounding * 0.5,
        );
      },
    );
  }

  @override
  PrettyQrStarSymbol? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrStarSymbol) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrStarSymbol(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      density: lerpDouble(a.density, density, t)!,
      points: t < 0.5 ? a.points : points,
      innerRadiusRatio: lerpDouble(a.innerRadiusRatio, innerRadiusRatio, t)!,
      rounding: lerpDouble(a.rounding, rounding, t)!,
    );
  }

  @override
  PrettyQrStarSymbol? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrStarSymbol) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrStarSymbol(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      density: lerpDouble(density, b.density, t)!,
      points: t < 0.5 ? points : b.points,
      innerRadiusRatio: lerpDouble(innerRadiusRatio, b.innerRadiusRatio, t)!,
      rounding: lerpDouble(rounding, b.rounding, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      color,
      density,
      points,
      innerRadiusRatio,
      rounding,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrStarSymbol &&
        other.color == color &&
        other.density == density &&
        other.points == points &&
        other.innerRadiusRatio == innerRadiusRatio &&
        other.rounding == rounding;
  }
}
