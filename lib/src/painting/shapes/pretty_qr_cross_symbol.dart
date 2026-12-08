import 'dart:ui';

import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// A cross / plus QR Code style where each dark module is drawn as a plus sign.
@sealed
class PrettyQrCrossSymbol extends PrettyQrShape {
  /// The color or brush to use when filling the QR Code.
  @nonVirtual
  final Color color;

  /// Ratio (`0.0`–`1.0`) controlling overall cross size in the module cell.
  @nonVirtual
  final double density;

  /// Arm width ratio (`0.2`–`0.8`) relative to cross span.
  @nonVirtual
  final double thicknessRatio;

  /// Corner rounding factor (`0.0`–`1.0`).
  @nonVirtual
  final double rounding;

  /// Creates a cross-styled QR Code shape.
  @literal
  const PrettyQrCrossSymbol({
    this.color = const Color(0xFF000000),
    this.density = 1.0,
    this.thicknessRatio = 0.38,
    this.rounding = 0.0,
  })  : assert(density >= 0.0 && density <= 1.0),
        assert(thicknessRatio >= 0.2 && thicknessRatio <= 0.8),
        assert(rounding >= 0.0 && rounding <= 1.0);

  @override
  void paint(PrettyQrPaintingContext context) {
    final halfModule = context.moduleDimension / 2;
    final effectiveHalf = clampDouble(halfModule * density, 1.0, halfModule);
    final offsets = PrettyQrShapePathUtils.buildCrossPolygonOffsets(
      halfExtent: effectiveHalf,
      thicknessRatio: thicknessRatio,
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
  PrettyQrCrossSymbol? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrCrossSymbol) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrCrossSymbol(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      density: lerpDouble(a.density, density, t)!,
      thicknessRatio: lerpDouble(a.thicknessRatio, thicknessRatio, t)!,
      rounding: lerpDouble(a.rounding, rounding, t)!,
    );
  }

  @override
  PrettyQrCrossSymbol? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrCrossSymbol) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrCrossSymbol(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      density: lerpDouble(density, b.density, t)!,
      thicknessRatio: lerpDouble(thicknessRatio, b.thicknessRatio, t)!,
      rounding: lerpDouble(rounding, b.rounding, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      color,
      density,
      thicknessRatio,
      rounding,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrCrossSymbol &&
        other.color == color &&
        other.density == density &&
        other.thicknessRatio == thicknessRatio &&
        other.rounding == rounding;
  }
}
