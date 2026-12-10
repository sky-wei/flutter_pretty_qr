import 'dart:ui';

import 'package:meta/meta.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';

/// Configures a protective light backdrop behind QR light modules and
/// functional patterns when rendering over complex background images.
@sealed
@immutable
class PrettyQrBackdrop {
  /// The color or brush used to paint the protective backdrop.
  @nonVirtual
  final Color color;

  /// When `true`, paints protective backing only behind finder patterns,
  /// separators, and alignment patterns, leaving data area backgrounds open.
  @nonVirtual
  final bool functionPatternsOnly;

  /// Size ratio (`0.0`–`1.0`) of each light-module dot when
  /// [functionPatternsOnly] is `false`.
  @nonVirtual
  final double density;

  /// Corner rounding factor (`0.0`–`1.0`) applied to backdrop elements.
  @nonVirtual
  final double rounding;

  /// Creates a protective backdrop configuration for QR codes with image
  /// backgrounds.
  @literal
  const PrettyQrBackdrop({
    this.color = const Color(0xCCFFFFFF),
    this.functionPatternsOnly = false,
    this.density = 0.85,
    this.rounding = 0.5,
  })  : assert(density >= 0.0 && density <= 1.0),
        assert(rounding >= 0.0 && rounding <= 1.0);

  /// Creates a copy of this [PrettyQrBackdrop] with updated fields.
  @factory
  @useResult
  PrettyQrBackdrop copyWith({
    Color? color,
    bool? functionPatternsOnly,
    double? density,
    double? rounding,
  }) {
    return PrettyQrBackdrop(
      color: color ?? this.color,
      functionPatternsOnly: functionPatternsOnly ?? this.functionPatternsOnly,
      density: density ?? this.density,
      rounding: rounding ?? this.rounding,
    );
  }

  /// Linearly interpolates between two [PrettyQrBackdrop]s.
  static PrettyQrBackdrop? lerp(
    PrettyQrBackdrop? a,
    PrettyQrBackdrop? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null && b == null) return null;

    if (a == null) {
      return b!.copyWith(
        color: PrettyQrBrush.lerp(const Color(0x00FFFFFF), b.color, t),
        density: b.density * t,
      );
    }

    if (b == null) {
      return a.copyWith(
        color: PrettyQrBrush.lerp(a.color, const Color(0x00FFFFFF), t),
        density: a.density * (1.0 - t),
      );
    }

    if (t == 0.0) return a;
    if (t == 1.0) return b;

    return PrettyQrBackdrop(
      color: PrettyQrBrush.lerp(a.color, b.color, t)!,
      functionPatternsOnly:
          t < 0.5 ? a.functionPatternsOnly : b.functionPatternsOnly,
      density: lerpDouble(a.density, b.density, t)!,
      rounding: lerpDouble(a.rounding, b.rounding, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      color,
      functionPatternsOnly,
      density,
      rounding,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrBackdrop &&
        other.color == color &&
        other.functionPatternsOnly == functionPatternsOnly &&
        other.density == density &&
        other.rounding == rounding;
  }
}
