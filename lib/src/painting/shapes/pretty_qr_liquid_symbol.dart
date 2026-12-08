import 'dart:ui';

import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_neighbour_direction.dart';
import 'package:pretty_qr_code/src/base/extensions/pretty_qr_neighbour_direction_extensions.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// A liquid / gooey QR Code style where isolated modules are full circles and
/// orthogonally adjacent modules flow smoothly together.
@sealed
class PrettyQrLiquidSymbol extends PrettyQrShape {
  /// The color or brush to use when filling the QR Code.
  @nonVirtual
  final Color color;

  /// Controls the corner roundness and liquid bridge intensity (`0.0`–`1.0`).
  @nonVirtual
  final double roundFactor;

  /// Creates a liquid QR Code shape.
  @literal
  const PrettyQrLiquidSymbol({
    this.color = const Color(0xFF000000),
    this.roundFactor = 1.0,
  }) : assert(roundFactor >= 0.0 && roundFactor <= 1.0);

  @override
  void paint(PrettyQrPaintingContext context) {
    PrettyQrShapePathUtils.paintNeighbourFlowModules(
      context: context,
      color: color,
      cornerPaddingRatio: (roundFactor / 2).clamp(0.0, 0.5),
      buildDarkModulePath: _buildDarkModulePath,
    );
  }

  @protected
  Path _buildDarkModulePath(
    Rect moduleRect,
    Set<PrettyQrNeighbourDirection> neighbours,
  ) {
    final cornerRadius = Radius.circular(
      (moduleRect.shortestSide / 2) * roundFactor.clamp(0.0, 1.0),
    );

    final rrect = !neighbours.hasClosest
        ? RRect.fromRectAndRadius(moduleRect, cornerRadius)
        : RRect.fromRectAndCorners(
            moduleRect,
            topLeft: neighbours.atTopOrLeft ? Radius.zero : cornerRadius,
            topRight: neighbours.atTopOrRight ? Radius.zero : cornerRadius,
            bottomLeft: neighbours.atBottomOrLeft ? Radius.zero : cornerRadius,
            bottomRight:
                neighbours.atBottomOrRight ? Radius.zero : cornerRadius,
          );

    return Path()
      ..addRRect(rrect)
      ..close();
  }

  @override
  PrettyQrLiquidSymbol? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrLiquidSymbol) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrLiquidSymbol(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      roundFactor: lerpDouble(a.roundFactor, roundFactor, t)!,
    );
  }

  @override
  PrettyQrLiquidSymbol? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrLiquidSymbol) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrLiquidSymbol(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      roundFactor: lerpDouble(roundFactor, b.roundFactor, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, color, roundFactor);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrLiquidSymbol &&
        other.color == color &&
        other.roundFactor == roundFactor;
  }
}
