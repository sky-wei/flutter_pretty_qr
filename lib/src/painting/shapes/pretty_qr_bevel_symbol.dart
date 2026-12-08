import 'dart:ui';

import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_neighbour_direction.dart';
import 'package:pretty_qr_code/src/base/extensions/pretty_qr_neighbour_direction_extensions.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// A neighbour-connected QR Code style with crisp 45-degree chamfered corners.
@sealed
class PrettyQrBevelSymbol extends PrettyQrShape {
  /// The color or brush to use when filling the QR Code.
  @nonVirtual
  final Color color;

  /// Chamfer size ratio (`0.0`–`1.0`) for exposed outer and inner corners.
  @nonVirtual
  final double bevelFactor;

  /// Creates a chamfered / beveled QR Code shape.
  @literal
  const PrettyQrBevelSymbol({
    this.color = const Color(0xFF000000),
    this.bevelFactor = 0.75,
  }) : assert(bevelFactor >= 0.0 && bevelFactor <= 1.0);

  @override
  void paint(PrettyQrPaintingContext context) {
    PrettyQrShapePathUtils.paintNeighbourFlowModules(
      context: context,
      color: color,
      cornerPaddingRatio: (bevelFactor / 2).clamp(0.0, 0.5),
      buildDarkModulePath: _buildDarkModulePath,
      useBevel: true,
    );
  }

  @protected
  Path _buildDarkModulePath(
    Rect moduleRect,
    Set<PrettyQrNeighbourDirection> neighbours,
  ) {
    final cutSize =
        (moduleRect.shortestSide / 2) * bevelFactor.clamp(0.0, 1.0);

    if (!neighbours.hasClosest) {
      return PrettyQrShapePathUtils.buildChamferedRectPath(
        rect: moduleRect,
        topLeft: cutSize,
        topRight: cutSize,
        bottomRight: cutSize,
        bottomLeft: cutSize,
      );
    }

    return PrettyQrShapePathUtils.buildChamferedRectPath(
      rect: moduleRect,
      topLeft: neighbours.atTopOrLeft ? 0.0 : cutSize,
      topRight: neighbours.atTopOrRight ? 0.0 : cutSize,
      bottomRight: neighbours.atBottomOrRight ? 0.0 : cutSize,
      bottomLeft: neighbours.atBottomOrLeft ? 0.0 : cutSize,
    );
  }

  @override
  PrettyQrBevelSymbol? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrBevelSymbol) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrBevelSymbol(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      bevelFactor: lerpDouble(a.bevelFactor, bevelFactor, t)!,
    );
  }

  @override
  PrettyQrBevelSymbol? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrBevelSymbol) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrBevelSymbol(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      bevelFactor: lerpDouble(bevelFactor, b.bevelFactor, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, color, bevelFactor);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrBevelSymbol &&
        other.color == color &&
        other.bevelFactor == bevelFactor;
  }
}
