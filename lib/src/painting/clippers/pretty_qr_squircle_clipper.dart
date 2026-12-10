import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_clipper.dart';

/// A continuous-curvature squircle clipper for QR code images.
@sealed
@immutable
class PrettyQrSquircleClipper implements PrettyQrClipper {
  /// The corner radius used by [ContinuousRectangleBorder].
  @nonVirtual
  final BorderRadiusGeometry borderRadius;

  /// Creates a squircle clipper with the given [borderRadius].
  @literal
  const PrettyQrSquircleClipper({
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
  });

  @override
  Path getClip(Size size) {
    return ContinuousRectangleBorder(
      borderRadius: borderRadius,
    ).getOuterPath(Offset.zero & size);
  }

  @override
  int get hashCode => Object.hash(runtimeType, borderRadius);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;
    return other is PrettyQrSquircleClipper &&
        other.borderRadius == borderRadius;
  }
}
