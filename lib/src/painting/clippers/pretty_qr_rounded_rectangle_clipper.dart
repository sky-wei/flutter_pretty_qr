import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_clipper.dart';

/// A rounded-rectangle clipper for QR code embedded or foreground images.
@sealed
@immutable
class PrettyQrRoundedRectangleClipper implements PrettyQrClipper {
  /// The radius of each rounded corner.
  @nonVirtual
  final BorderRadiusGeometry borderRadius;

  /// Creates a rounded-rectangle clipper with the given [borderRadius].
  @literal
  const PrettyQrRoundedRectangleClipper({
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  /// Creates a clipper with uniform circular corner radius [radius].
  PrettyQrRoundedRectangleClipper.circular(double radius)
      : borderRadius = BorderRadius.all(Radius.circular(radius));

  @override
  Path getClip(Size size) {
    final resolved = borderRadius.resolve(null);
    return Path()
      ..addRRect(resolved.toRRect(Offset.zero & size))
      ..close();
  }

  @override
  int get hashCode => Object.hash(runtimeType, borderRadius);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;
    return other is PrettyQrRoundedRectangleClipper &&
        other.borderRadius == borderRadius;
  }
}
