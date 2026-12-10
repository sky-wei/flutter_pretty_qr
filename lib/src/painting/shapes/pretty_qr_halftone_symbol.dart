import 'dart:math' as math;
import 'dart:ui';

import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/base/components/pretty_qr_component.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_module_extensions.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';

/// A halftone-inspired artistic QR Code style whose module sizes vary radially
/// with distance from the center and optionally highlight specific components.
@sealed
class PrettyQrHalftoneSymbol extends PrettyQrShape {
  /// Primary color or brush used for data modules.
  @nonVirtual
  final Color color;

  /// Optional secondary color or brush applied to [accentComponents].
  @nonVirtual
  final Color? accentColor;

  /// Matrix components painted with [accentColor] when [accentColor] is set.
  @nonVirtual
  final Set<PrettyQrComponentType> accentComponents;

  /// Minimum module size ratio (`0.2`–`1.0`).
  @nonVirtual
  final double minDensity;

  /// Maximum module size ratio (`0.2`–`1.0`).
  @nonVirtual
  final double maxDensity;

  /// Corner rounding factor (`0.0`–`1.0`, where `1.0` renders circular dots).
  @nonVirtual
  final double rounding;

  /// When `true` (default), modules are larger near the center and taper toward
  /// the edges; when `false`, modules grow larger toward the edges.
  @nonVirtual
  final bool invertScale;

  /// Creates an artistic halftone QR Code shape.
  @literal
  const PrettyQrHalftoneSymbol({
    this.color = const Color(0xFF000000),
    this.accentColor,
    this.accentComponents = const {
      PrettyQrComponentType.alignmentPattern,
      PrettyQrComponentType.timingPattern,
    },
    this.minDensity = 0.55,
    this.maxDensity = 1.0,
    this.rounding = 1.0,
    this.invertScale = true,
  })  : assert(minDensity >= 0.2 && minDensity <= 1.0),
        assert(maxDensity >= 0.2 && maxDensity <= 1.0),
        assert(minDensity <= maxDensity),
        assert(rounding >= 0.0 && rounding <= 1.0);

  @override
  void paint(PrettyQrPaintingContext context) {
    final matrix = context.matrix;
    final dimension = matrix.dimension;
    final centerCoord = dimension / 2.0;
    final maxDistance = centerCoord * math.sqrt2;
    final moduleDimension = context.moduleDimension;
    final halfModule = moduleDimension / 2.0;
    final avoidComplex = PrettyQrShapePathUtils.shouldAvoidComplexPaths(
      context,
    );

    final primaryPaint = PrettyQrBrush.from(color).toPaint(
      context.estimatedBounds,
      textDirection: context.textDirection,
    )..style = PaintingStyle.fill;

    final accentPaint = accentColor == null
        ? null
        : (PrettyQrBrush.from(accentColor!).toPaint(
            context.estimatedBounds,
            textDirection: context.textDirection,
          )..style = PaintingStyle.fill);

    final primaryPath = avoidComplex ? null : Path();
    final accentPath = avoidComplex || accentPaint == null ? null : Path();

    for (final module in matrix) {
      if (!module.isDark) continue;

      final isFinder = module.isFinderPattern;
      final double localDensity;
      if (isFinder) {
        localDensity = maxDensity;
      } else {
        final offsetX = (module.x + 0.5) - centerCoord;
        final offsetY = (module.y + 0.5) - centerCoord;
        final distance = math.sqrt(offsetX * offsetX + offsetY * offsetY);
        final normalized = (distance / maxDistance).clamp(0.0, 1.0);
        final weight = invertScale ? (1.0 - normalized) : normalized;
        localDensity = minDensity + (maxDensity - minDensity) * weight;
      }

      final effectiveHalf = clampDouble(
        halfModule * localDensity,
        1.0,
        halfModule,
      );
      final inset = halfModule - effectiveHalf;
      final moduleRect = module.resolveRect(context).deflate(inset);
      final moduleRRect = RRect.fromRectAndRadius(
        moduleRect,
        Radius.circular(effectiveHalf * rounding),
      );

      final useAccent = accentPaint != null &&
          !isFinder &&
          accentComponents.contains(module.type);

      if (avoidComplex) {
        context.canvas.drawRRect(
          moduleRRect,
          useAccent ? accentPaint : primaryPaint,
        );
      } else {
        (useAccent ? accentPath! : primaryPath!).addRRect(moduleRRect);
      }
    }

    if (primaryPath != null) {
      context.canvas.drawPath(primaryPath, primaryPaint);
    }
    if (accentPath != null && accentPaint != null) {
      context.canvas.drawPath(accentPath, accentPaint);
    }
  }

  @override
  PrettyQrHalftoneSymbol? lerpFrom(PrettyQrShape? a, double t) {
    if (identical(a, this)) return this;
    if (a == null) return this;
    if (a is! PrettyQrHalftoneSymbol) return null;
    if (t == 0.0) return a;
    if (t == 1.0) return this;

    return PrettyQrHalftoneSymbol(
      color: PrettyQrBrush.lerp(a.color, color, t)!,
      accentColor: PrettyQrBrush.lerp(a.accentColor, accentColor, t),
      accentComponents: t < 0.5 ? a.accentComponents : accentComponents,
      minDensity: lerpDouble(a.minDensity, minDensity, t)!,
      maxDensity: lerpDouble(a.maxDensity, maxDensity, t)!,
      rounding: lerpDouble(a.rounding, rounding, t)!,
      invertScale: t < 0.5 ? a.invertScale : invertScale,
    );
  }

  @override
  PrettyQrHalftoneSymbol? lerpTo(PrettyQrShape? b, double t) {
    if (identical(this, b)) return this;
    if (b == null) return this;
    if (b is! PrettyQrHalftoneSymbol) return null;
    if (t == 0.0) return this;
    if (t == 1.0) return b;

    return PrettyQrHalftoneSymbol(
      color: PrettyQrBrush.lerp(color, b.color, t)!,
      accentColor: PrettyQrBrush.lerp(accentColor, b.accentColor, t),
      accentComponents: t < 0.5 ? accentComponents : b.accentComponents,
      minDensity: lerpDouble(minDensity, b.minDensity, t)!,
      maxDensity: lerpDouble(maxDensity, b.maxDensity, t)!,
      rounding: lerpDouble(rounding, b.rounding, t)!,
      invertScale: t < 0.5 ? invertScale : b.invertScale,
    );
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      color,
      accentColor,
      Object.hashAll([
        for (final type in PrettyQrComponentType.values)
          if (accentComponents.contains(type)) type,
      ]),
      minDensity,
      maxDensity,
      rounding,
      invertScale,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    if (other is! PrettyQrHalftoneSymbol) return false;
    if (other.accentComponents.length != accentComponents.length) return false;
    for (final component in accentComponents) {
      if (!other.accentComponents.contains(component)) return false;
    }

    return other.color == color &&
        other.accentColor == accentColor &&
        other.minDensity == minDensity &&
        other.maxDensity == maxDensity &&
        other.rounding == rounding &&
        other.invertScale == invertScale;
  }
}
