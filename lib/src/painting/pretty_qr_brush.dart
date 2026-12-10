// ignore_for_file: avoid-referencing-subclasses, internal API.
// ignore_for_file: deprecated_member_use, TODO: migrate to new Color API after min flutter version upgrade.

import 'dart:ui' as ui;

import 'package:meta/meta.dart';
import 'package:flutter/rendering.dart';

import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_brush_extensions.dart';

/// {@template pretty_qr_code.painting.PrettyQrBrush}
/// A brush to use when filling the QR Code.
/// {@endtemplate}
@immutable
abstract class PrettyQrBrush extends Color {
  /// Creates a QR Code brush.
  @literal
  const PrettyQrBrush(super.color);

  /// The completely invisible brush.
  static const transparent = PrettyQrBrush.solid(0x00000000);

  /// Creates a brush from [color].
  factory PrettyQrBrush.from(Color color) {
    if (color is PrettyQrBrush) {
      return color;
    }
    return PrettyQrBrush.solid(color.value);
  }

  /// {@macro pretty_qr_code.painting.PrettyQrSolidBrush}
  @literal
  const factory PrettyQrBrush.solid(
    int value,
  ) = PrettyQrSolidBrush;

  /// {@macro pretty_qr_code.painting.PrettyQrGradientBrush}
  @literal
  const factory PrettyQrBrush.gradient({
    required Gradient gradient,
  }) = PrettyQrGradientBrush;

  /// {@macro pretty_qr_code.painting.PrettyQrImageBrush}
  @literal
  const factory PrettyQrBrush.image({
    required ui.Image image,
    BoxFit fit,
    AlignmentGeometry alignment,
    FilterQuality filterQuality,
  }) = PrettyQrImageBrush;

  /// Returns a [Paint] for this brush to fill the given [rect].
  Paint toPaint(Rect rect, {TextDirection? textDirection});

  /// Linearly interpolates between two [PrettyQrBrush]s.
  ///
  /// {@macro dart.ui.shadow.lerp}
  static Color? lerp(
    Color? a,
    Color? b,
    double t,
  ) {
    if (identical(a, b)) return a;

    if (t <= 0.0) return a;
    if (t >= 1.0) return b;

    if (b == null || a == null) {
      return t < 0.5 ? a : b;
    }

    if (a is PrettyQrImageBrush || b is PrettyQrImageBrush) {
      return t < 0.5 ? a : b;
    }

    if (b is PrettyQrGradientBrush) {
      return PrettyQrBrush.gradient(
        gradient: a is PrettyQrGradientBrush
            ? Gradient.lerp(a.gradient, b.gradient, t)!
            : a.lerpToGradient(b.gradient, t),
      );
    }

    if (a is! PrettyQrGradientBrush) {
      final lerpedColor = Color.lerp(a, b, t)!;
      return PrettyQrBrush.solid(lerpedColor.value);
    }

    return PrettyQrBrush.gradient(gradient: a.gradient.lerpToColor(b, t));
  }
}

/// A single color QR Code brush.
@sealed
@immutable
class PrettyQrSolidBrush extends PrettyQrBrush {
  /// {@template pretty_qr_code.painting.PrettyQrSolidBrush}
  /// Creates a solid brush.
  /// {@endtemplate}
  @literal
  const PrettyQrSolidBrush(super.value);

  @override
  Paint toPaint(Rect rect, {TextDirection? textDirection}) {
    return Paint()
      ..color = this
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;
  }

  @override
  int get hashCode {
    return value.hashCode;
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrSolidBrush && other.value == value;
  }
}

/// A gradient QR Code brush.
@sealed
@immutable
class PrettyQrGradientBrush extends PrettyQrBrush {
  /// A gradient to use when filling the QR Code shape.
  @nonVirtual
  final Gradient gradient;

  /// {@template pretty_qr_code.painting.PrettyQrGradientBrush}
  /// Creates a brush from [gradient].
  /// {@endtemplate}
  @literal
  const PrettyQrGradientBrush({
    required this.gradient,
  }) : super(0x00000000);

  @override
  int get value {
    final iterator = gradient.colors.iterator;
    if (iterator.moveNext()) return iterator.current.value;
    return super.value;
  }

  @override
  Paint toPaint(Rect rect, {TextDirection? textDirection}) {
    return Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..shader = gradient.createShader(rect, textDirection: textDirection);
  }

  @override
  int get hashCode {
    return gradient.hashCode;
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrGradientBrush && other.gradient == gradient;
  }
}

/// An image-textured QR Code brush powered by [ui.ImageShader].
@sealed
@immutable
class PrettyQrImageBrush extends PrettyQrBrush {
  /// The decoded image used to texture the QR Code modules.
  @nonVirtual
  final ui.Image image;

  /// How the image should be fitted into the target bounds.
  @nonVirtual
  final BoxFit fit;

  /// How the image should be aligned within the target bounds.
  @nonVirtual
  final AlignmentGeometry alignment;

  /// Filtering quality used when sampling [image].
  @nonVirtual
  final FilterQuality filterQuality;

  /// {@template pretty_qr_code.painting.PrettyQrImageBrush}
  /// Creates a brush textured with [image].
  /// {@endtemplate}
  @literal
  const PrettyQrImageBrush({
    required this.image,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.medium,
  }) : super(0xFF000000);

  @override
  Paint toPaint(Rect rect, {TextDirection? textDirection}) {
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    final fittedSizes = applyBoxFit(fit, imageSize, rect.size);
    final resolvedAlignment = alignment.resolve(textDirection);
    final destinationRect = resolvedAlignment.inscribe(
      fittedSizes.destination,
      rect,
    );
    final sourceRect = resolvedAlignment.inscribe(
      fittedSizes.source,
      Offset.zero & imageSize,
    );

    final scaleX =
        sourceRect.width > 0 ? destinationRect.width / sourceRect.width : 1.0;
    final scaleY =
        sourceRect.height > 0 ? destinationRect.height / sourceRect.height : 1.0;
    final translateX = destinationRect.left - sourceRect.left * scaleX;
    final translateY = destinationRect.top - sourceRect.top * scaleY;

    final shaderMatrix = Matrix4.identity()
      ..translateByDouble(translateX, translateY, 0.0, 1.0)
      ..scaleByDouble(scaleX, scaleY, 1.0, 1.0);

    return Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..shader = ui.ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        shaderMatrix.storage,
        filterQuality: filterQuality,
      );
  }

  @override
  int get hashCode {
    return Object.hash(image, fit, alignment, filterQuality);
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrImageBrush &&
        other.image == image &&
        other.fit == fit &&
        other.alignment == alignment &&
        other.filterQuality == filterQuality;
  }
}
