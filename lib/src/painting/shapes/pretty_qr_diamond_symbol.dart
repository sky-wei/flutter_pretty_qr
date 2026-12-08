import 'dart:ui';

import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// A diamond-shaped QR Code style where each dark module is rotated 45 degrees.
@sealed
class PrettyQrDiamondSymbol extends PrettyQrShape {
  /// The color or brush to use when filling the QR Code.
  @nonVirtual
  final Color color;

  /// Ratio (`0.0`–`1.0`) controlling diamond size relative to the module cell.
  @nonVirtual
  final double density;

  /// Vertex rounding factor (`0.0`–`1.0`) for soft-cornered diamonds.
  @nonVirtual
  final double rounding;

  /// Creates a diamond-styled QR Code shape.
  @literal
  const PrettyQrDiamondSymbol({
    this.color = const Color(0xFF000000),
    this.density = 1.0,
    this.rounding = 0.0,
  })  : assert(density >= 0.0 && density <= 1.0),
        assert(rounding >= 0.0 && rounding <= 1.0);

  @override
  void paint(PrettyQrPaintingContext context) {
    final halfModule = context.moduleDimension / 2;
    final effectiveRadius = clampDouble(halfModule * density, 1.0, halfModule);
    final offsets = PrettyQrShapePathUtils.buildRegularPolygonOffsets(
      sides: 4,
      radius: effectiveRadius,
    );

    PrettyQrShapePathUtils.paintDiscreteModules(
      context: context,
      color: color,
      buildModulePath: (moduleRect) {
        return PrettyQrShapePathUtils.buildPolygonPath(
          center: moduleRect.center,
          offsets: offsets,
          rounding: rounding,
        );
      },
    );
  }

  @override
  PrettyQrDiamondSymbol? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrDiamondSymbol) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrDiamondSymbol(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      density: lerpDouble(a.density, density, t)!,
      rounding: lerpDouble(a.rounding, rounding, t)!,
    );
  }

  @override
  PrettyQrDiamondSymbol? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrDiamondSymbol) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrDiamondSymbol(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      density: lerpDouble(density, b.density, t)!,
      rounding: lerpDouble(rounding, b.rounding, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, color, density, rounding);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrDiamondSymbol &&
        other.color == color &&
        other.density == density &&
        other.rounding == rounding;
  }
}
