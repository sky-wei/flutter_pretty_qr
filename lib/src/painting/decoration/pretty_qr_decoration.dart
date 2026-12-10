import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:flutter/foundation.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_painter.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_quiet_zone.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_smooth_symbol.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_backdrop.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration_image.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_frame.dart';

/// {@template pretty_qr_code.painting.PrettyQrDecoration}
/// An immutable description of how to paint a QR image.
/// {@endtemplate}
@sealed
@immutable
class PrettyQrDecoration with Diagnosticable {
  /// The color or brush to fill in the background of the QR code.
  @nonVirtual
  final Color? background;

  /// The QR modules shape.
  @nonVirtual
  final PrettyQrShape shape;

  /// {@macro pretty_qr_code.painting.PrettyQrQuietZone}
  ///
  /// {@macro pretty_qr_code.painting.PrettyQrQuietZone.standard}
  @nonVirtual
  final PrettyQrQuietZone? quietZone;

  /// The image will be embed to the center of the QR code.
  @nonVirtual
  final PrettyQrDecorationImage? image;

  /// An optional background image painted behind the QR code (independent of
  /// [image] and [foregroundImage]).
  @nonVirtual
  final PrettyQrDecorationImage? backgroundImage;

  /// An optional foreground image painted over the QR code (independent of
  /// [image]), suitable for watermarks, frames, corner badges, or texture masks.
  @nonVirtual
  final PrettyQrDecorationImage? foregroundImage;

  /// Optional protective light backdrop painted behind light modules and
  /// functional patterns to keep QR codes scannable over complex backgrounds.
  @nonVirtual
  final PrettyQrBackdrop? backdrop;

  /// Optional outer frame and call-to-action label surrounding the QR code.
  @nonVirtual
  final PrettyQrFrame? frame;

  /// The default QR code shape.
  ///
  /// This value is used by default to paint QR codes.
  @Deprecated(
    'Please use `PrettyQrTheme.fallback` instead. '
    'This feature was deprecated after v3.3.0.',
  )
  static const kDefaultDecorationShape = PrettyQrSmoothSymbol();

  /// Creates a QR image decoration.
  @literal
  const PrettyQrDecoration({
    this.image,
    this.backgroundImage,
    this.foregroundImage,
    this.backdrop,
    this.frame,
    this.quietZone,
    this.background,
    // ignore: deprecated_member_use_from_same_package, backward compatibility.
    this.shape = kDefaultDecorationShape,
  });

  @override
  String toStringShort() {
    return objectRuntimeType(this, 'PrettyQrDecoration');
  }

  /// Creates a copy of this [PrettyQrDecoration] but with the given fields
  /// replaced with the new values.
  @factory
  @useResult
  PrettyQrDecoration copyWith({
    PrettyQrDecorationImage? image,
    PrettyQrDecorationImage? backgroundImage,
    PrettyQrDecorationImage? foregroundImage,
    PrettyQrBackdrop? backdrop,
    PrettyQrFrame? frame,
    PrettyQrQuietZone? quietZone,
    Color? background,
    PrettyQrShape? shape,
  }) {
    return PrettyQrDecoration(
      image: image ?? this.image,
      backgroundImage: backgroundImage ?? this.backgroundImage,
      foregroundImage: foregroundImage ?? this.foregroundImage,
      backdrop: backdrop ?? this.backdrop,
      frame: frame ?? this.frame,
      quietZone: quietZone ?? this.quietZone,
      background: background ?? this.background,
      shape: shape ?? this.shape,
    );
  }

  /// Returns a [PrettyQrPainter] that will paint QR code with this decoration.
  @nonVirtual
  PrettyQrPainter createPainter(VoidCallback onChanged) {
    return PrettyQrPainter(decoration: this, onChanged: onChanged);
  }

  /// Linearly interpolates between two [PrettyQrDecoration]s.
  ///
  /// {@macro dart.ui.shadow.lerp}
  @factory
  static PrettyQrDecoration? lerp(
    PrettyQrDecoration? a,
    PrettyQrDecoration? b,
    double t,
  ) {
    if (identical(a, b)) {
      return a;
    }

    if (a != null && b != null) {
      if (t == 0.0) return a;
      if (t == 1.0) return b;
    }

    return PrettyQrDecoration(
      image: PrettyQrDecorationImage.lerp(a?.image, b?.image, t),
      backgroundImage: PrettyQrDecorationImage.lerp(
        a?.backgroundImage,
        b?.backgroundImage,
        t,
      ),
      foregroundImage: PrettyQrDecorationImage.lerp(
        a?.foregroundImage,
        b?.foregroundImage,
        t,
      ),
      backdrop: PrettyQrBackdrop.lerp(a?.backdrop, b?.backdrop, t),
      frame: PrettyQrFrame.lerp(a?.frame, b?.frame, t),
      quietZone: PrettyQrQuietZone.lerp(a?.quietZone, b?.quietZone, t),
      background: PrettyQrBrush.lerp(a?.background, b?.background, t),
      shape: PrettyQrShape.lerp(a?.shape, b?.shape, t)!,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('image', image, defaultValue: null))
      ..add(
        DiagnosticsProperty(
          'backgroundImage',
          backgroundImage,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty(
          'foregroundImage',
          foregroundImage,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty('backdrop', backdrop, defaultValue: null))
      ..add(DiagnosticsProperty('frame', frame, defaultValue: null))
      ..add(DiagnosticsProperty('quietZone', quietZone, defaultValue: null))
      ..add(DiagnosticsProperty('background', background, defaultValue: null))
      ..add(DiagnosticsProperty('shape', shape));
  }

  @override
  int get hashCode {
    return Object.hash(
      image,
      backgroundImage,
      foregroundImage,
      backdrop,
      frame,
      background,
      shape,
      quietZone,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) {
      return true;
    }

    return other is PrettyQrDecoration &&
        other.image == image &&
        other.backgroundImage == backgroundImage &&
        other.foregroundImage == foregroundImage &&
        other.backdrop == backdrop &&
        other.frame == frame &&
        other.quietZone == quietZone &&
        other.background == background &&
        other.shape == shape;
  }
}
