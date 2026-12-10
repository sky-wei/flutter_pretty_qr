import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';

/// Built-in decorative outer frame templates for QR codes.
enum PrettyQrFrameStyle {
  /// Clean rounded card container with optional label below the QR code.
  card,

  /// Rounded card with a colored bottom banner strip and centered label.
  bannerBottom,

  /// Rounded card with a colored top banner strip and centered label.
  bannerTop,

  /// QR card with a speech-bubble callout pill below pointing upward.
  bubbleBottom,

  /// Four L-shaped viewfinder corner brackets with optional label below.
  scanBrackets,
}

/// Layout geometry resolved by [PrettyQrFrame] inside an outer rectangle.
@internal
typedef PrettyQrFrameLayout = ({
  Rect qrRect,
  Rect labelRect,
  double cornerRadius,
  double strokeWidth,
  double fontSize,
  double pointerHeight,
});

/// Decorative outer frame and call-to-action label surrounding a QR code.
@sealed
@immutable
class PrettyQrFrame {
  /// Visual template style of the frame.
  @nonVirtual
  final PrettyQrFrameStyle style;

  /// Optional call-to-action text (for example, `'SCAN ME'`).
  @nonVirtual
  final String? label;

  /// Optional text style override for [label].
  @nonVirtual
  final TextStyle? labelStyle;

  /// Primary accent color or brush for borders, banners, bubbles, or brackets.
  @nonVirtual
  final Color color;

  /// Card background color behind the frame and QR area.
  @nonVirtual
  final Color backgroundColor;

  /// Padding ratio (`0.0`–`0.2`) relative to outer width.
  @nonVirtual
  final double paddingRatio;

  /// Corner radius ratio (`0.0`–`0.2`) relative to outer width.
  @nonVirtual
  final double borderRadiusRatio;

  /// Border stroke thickness ratio (`0.0`–`0.05`) relative to outer width.
  @nonVirtual
  final double borderWidthRatio;

  /// Multiplier (`0.5`–`2.0`) applied to the proportional label size.
  @nonVirtual
  final double labelScale;

  /// Creates a decorative frame configuration.
  @literal
  const PrettyQrFrame({
    this.style = PrettyQrFrameStyle.bannerBottom,
    this.label,
    this.labelStyle,
    this.color = const Color(0xFF000000),
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.paddingRatio = 0.06,
    this.borderRadiusRatio = 0.08,
    this.borderWidthRatio = 0.014,
    this.labelScale = 1.0,
  })  : assert(paddingRatio >= 0.0 && paddingRatio <= 0.2),
        assert(borderRadiusRatio >= 0.0 && borderRadiusRatio <= 0.2),
        assert(borderWidthRatio >= 0.0 && borderWidthRatio <= 0.05),
        assert(labelScale >= 0.5 && labelScale <= 2.0);

  /// Whether a label strip should be reserved by this frame.
  bool get hasLabelBand => label != null && label!.trim().isNotEmpty;

  /// Returns the aspect ratio (`height / width`) for this frame configuration.
  double get aspectRatio {
    if (!hasLabelBand) return 1.0;
    return switch (style) {
      PrettyQrFrameStyle.card => 1.15 + (labelScale - 1.0) * 0.08,
      PrettyQrFrameStyle.bannerBottom ||
      PrettyQrFrameStyle.bannerTop =>
        1.18 + (labelScale - 1.0) * 0.08,
      PrettyQrFrameStyle.bubbleBottom => 1.22 + (labelScale - 1.0) * 0.08,
      PrettyQrFrameStyle.scanBrackets => 1.16 + (labelScale - 1.0) * 0.08,
    };
  }

  /// Resolves the proportional outer size given a target [width].
  Size resolveOuterSize(double width) {
    return Size(width, width * aspectRatio);
  }

  /// Computes inner QR square bounds and label bounds inside [outerBounds].
  @internal
  PrettyQrFrameLayout resolveLayout(Rect outerBounds) {
    final width = outerBounds.width;
    final padding = width * paddingRatio;
    final cornerRadius = width * borderRadiusRatio;
    final strokeWidth = width * borderWidthRatio;
    final fontSize = width * 0.082 * labelScale;
    final qrSide = width - padding * 2;
    final pointerHeight =
        style == PrettyQrFrameStyle.bubbleBottom && hasLabelBand
            ? width * 0.035
            : 0.0;

    if (!hasLabelBand) {
      return (
        qrRect: Rect.fromLTWH(
          outerBounds.left + padding,
          outerBounds.top + padding,
          qrSide,
          qrSide,
        ),
        labelRect: Rect.zero,
        cornerRadius: cornerRadius,
        strokeWidth: strokeWidth,
        fontSize: fontSize,
        pointerHeight: 0.0,
      );
    }

    final extraHeight = outerBounds.height - width;
    final bandHeight = (extraHeight + padding * 0.6).clamp(
      fontSize * 1.4,
      outerBounds.height * 0.35,
    );

    if (style == PrettyQrFrameStyle.bannerTop) {
      final labelRect = Rect.fromLTWH(
        outerBounds.left,
        outerBounds.top,
        width,
        bandHeight,
      );
      final qrTop = outerBounds.top +
          bandHeight +
          ((outerBounds.height - bandHeight - qrSide) / 2);
      return (
        qrRect: Rect.fromLTWH(
          outerBounds.left + padding,
          qrTop,
          qrSide,
          qrSide,
        ),
        labelRect: labelRect,
        cornerRadius: cornerRadius,
        strokeWidth: strokeWidth,
        fontSize: fontSize,
        pointerHeight: 0.0,
      );
    }

    if (style == PrettyQrFrameStyle.bannerBottom) {
      final labelRect = Rect.fromLTWH(
        outerBounds.left,
        outerBounds.bottom - bandHeight,
        width,
        bandHeight,
      );
      final qrTop = outerBounds.top +
          ((outerBounds.height - bandHeight - qrSide) / 2);
      return (
        qrRect: Rect.fromLTWH(
          outerBounds.left + padding,
          qrTop,
          qrSide,
          qrSide,
        ),
        labelRect: labelRect,
        cornerRadius: cornerRadius,
        strokeWidth: strokeWidth,
        fontSize: fontSize,
        pointerHeight: 0.0,
      );
    }

    if (style == PrettyQrFrameStyle.bubbleBottom) {
      final bubbleTop = outerBounds.top + padding + qrSide + pointerHeight;
      final labelRect = Rect.fromLTRB(
        outerBounds.left + padding,
        bubbleTop,
        outerBounds.right - padding,
        outerBounds.bottom - padding * 0.4,
      );
      return (
        qrRect: Rect.fromLTWH(
          outerBounds.left + padding,
          outerBounds.top + padding,
          qrSide,
          qrSide,
        ),
        labelRect: labelRect,
        cornerRadius: cornerRadius,
        strokeWidth: strokeWidth,
        fontSize: fontSize,
        pointerHeight: pointerHeight,
      );
    }

    final labelRect = Rect.fromLTRB(
      outerBounds.left + padding,
      outerBounds.top + padding + qrSide,
      outerBounds.right - padding,
      outerBounds.bottom - padding * 0.4,
    );
    return (
      qrRect: Rect.fromLTWH(
        outerBounds.left + padding,
        outerBounds.top + padding,
        qrSide,
        qrSide,
      ),
      labelRect: labelRect,
      cornerRadius: cornerRadius,
      strokeWidth: strokeWidth,
      fontSize: fontSize,
      pointerHeight: 0.0,
    );
  }

  /// Paints the outer frame shell behind the QR code.
  @internal
  void paintBackground(
    Canvas canvas,
    Rect outerBounds,
    TextDirection? textDirection,
  ) {
    final layout = resolveLayout(outerBounds);
    final accentPaint = PrettyQrBrush.from(color).toPaint(
      outerBounds,
      textDirection: textDirection,
    );
    final backgroundPaint = PrettyQrBrush.from(backgroundColor).toPaint(
      outerBounds,
      textDirection: textDirection,
    )..style = PaintingStyle.fill;

    switch (style) {
      case PrettyQrFrameStyle.card:
      case PrettyQrFrameStyle.bannerBottom:
      case PrettyQrFrameStyle.bannerTop:
        final cardRRect = RRect.fromRectAndRadius(
          outerBounds,
          Radius.circular(layout.cornerRadius),
        );
        canvas.drawRRect(cardRRect, backgroundPaint);

        if (style == PrettyQrFrameStyle.bannerBottom && hasLabelBand) {
          final radius = Radius.circular(layout.cornerRadius);
          final bannerRRect = RRect.fromRectAndCorners(
            layout.labelRect,
            bottomLeft: radius,
            bottomRight: radius,
          );
          canvas.drawRRect(bannerRRect, accentPaint..style = PaintingStyle.fill);
        } else if (style == PrettyQrFrameStyle.bannerTop && hasLabelBand) {
          final radius = Radius.circular(layout.cornerRadius);
          final bannerRRect = RRect.fromRectAndCorners(
            layout.labelRect,
            topLeft: radius,
            topRight: radius,
          );
          canvas.drawRRect(bannerRRect, accentPaint..style = PaintingStyle.fill);
        }

        if (layout.strokeWidth > 0) {
          canvas.drawRRect(
            cardRRect.deflate(layout.strokeWidth / 2),
            accentPaint
              ..style = PaintingStyle.stroke
              ..strokeWidth = layout.strokeWidth,
          );
        }
      case PrettyQrFrameStyle.bubbleBottom:
        final qrCardRect = Rect.fromLTRB(
          outerBounds.left,
          outerBounds.top,
          outerBounds.right,
          layout.qrRect.bottom + outerBounds.width * paddingRatio,
        );
        final cardRRect = RRect.fromRectAndRadius(
          qrCardRect,
          Radius.circular(layout.cornerRadius),
        );
        canvas.drawRRect(cardRRect, backgroundPaint);
        if (layout.strokeWidth > 0) {
          canvas.drawRRect(
            cardRRect.deflate(layout.strokeWidth / 2),
            accentPaint
              ..style = PaintingStyle.stroke
              ..strokeWidth = layout.strokeWidth,
          );
        }

        if (hasLabelBand) {
          final pillRRect = RRect.fromRectAndRadius(
            layout.labelRect,
            Radius.circular(layout.labelRect.height / 2),
          );
          final bubblePath = Path()..addRRect(pillRRect);
          final pointerHalfWidth = layout.pointerHeight * 1.1;
          final centerX = layout.labelRect.center.dx;
          bubblePath
            ..moveTo(centerX - pointerHalfWidth, layout.labelRect.top + 1)
            ..lineTo(centerX, layout.labelRect.top - layout.pointerHeight)
            ..lineTo(centerX + pointerHalfWidth, layout.labelRect.top + 1)
            ..close();
          canvas.drawPath(bubblePath, accentPaint..style = PaintingStyle.fill);
        }
      case PrettyQrFrameStyle.scanBrackets:
        final cardRRect = RRect.fromRectAndRadius(
          outerBounds,
          Radius.circular(layout.cornerRadius),
        );
        canvas.drawRRect(cardRRect, backgroundPaint);

        final bracketRect = layout.qrRect.inflate(
          outerBounds.width * paddingRatio * 0.45,
        );
        final legLength = bracketRect.width * 0.16;
        final bracketPath = _buildBracketsPath(
          rect: bracketRect,
          legLength: legLength,
          radius: layout.cornerRadius * 0.5,
        );
        canvas.drawPath(
          bracketPath,
          accentPaint
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = layout.strokeWidth * 1.4,
        );
    }

    _paintLabel(canvas, outerBounds, layout, textDirection);
  }

  Path _buildBracketsPath({
    required Rect rect,
    required double legLength,
    required double radius,
  }) {
    final safeRadius = radius.clamp(0.0, legLength * 0.7);
    final path = Path()
      // Top-left
      ..moveTo(rect.left, rect.top + legLength)
      ..lineTo(rect.left, rect.top + safeRadius)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + safeRadius, rect.top)
      ..lineTo(rect.left + legLength, rect.top)
      // Top-right
      ..moveTo(rect.right - legLength, rect.top)
      ..lineTo(rect.right - safeRadius, rect.top)
      ..quadraticBezierTo(
        rect.right,
        rect.top,
        rect.right,
        rect.top + safeRadius,
      )
      ..lineTo(rect.right, rect.top + legLength)
      // Bottom-right
      ..moveTo(rect.right, rect.bottom - legLength)
      ..lineTo(rect.right, rect.bottom - safeRadius)
      ..quadraticBezierTo(
        rect.right,
        rect.bottom,
        rect.right - safeRadius,
        rect.bottom,
      )
      ..lineTo(rect.right - legLength, rect.bottom)
      // Bottom-left
      ..moveTo(rect.left + legLength, rect.bottom)
      ..lineTo(rect.left + safeRadius, rect.bottom)
      ..quadraticBezierTo(
        rect.left,
        rect.bottom,
        rect.left,
        rect.bottom - safeRadius,
      )
      ..lineTo(rect.left, rect.bottom - legLength);
    return path;
  }

  void _paintLabel(
    Canvas canvas,
    Rect outerBounds,
    PrettyQrFrameLayout layout,
    TextDirection? textDirection,
  ) {
    if (!hasLabelBand) return;

    final isFilledAccentBand = style == PrettyQrFrameStyle.bannerBottom ||
        style == PrettyQrFrameStyle.bannerTop ||
        style == PrettyQrFrameStyle.bubbleBottom;
    final defaultTextColor =
        isFilledAccentBand ? const Color(0xFFFFFFFF) : color;

    final effectiveStyle = TextStyle(
      color: defaultTextColor,
      fontSize: layout.fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.0,
    ).merge(labelStyle);

    final painter = TextPainter(
      text: TextSpan(text: label, style: effectiveStyle),
      textAlign: TextAlign.center,
      textDirection: textDirection ?? TextDirection.ltr,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: (layout.labelRect.width - 8).clamp(1.0, outerBounds.width));

    final offset = Offset(
      layout.labelRect.center.dx - painter.width / 2,
      layout.labelRect.center.dy - painter.height / 2,
    );
    painter.paint(canvas, offset);
  }

  /// Creates a copy of this [PrettyQrFrame] with updated properties.
  @factory
  @useResult
  PrettyQrFrame copyWith({
    PrettyQrFrameStyle? style,
    String? label,
    TextStyle? labelStyle,
    Color? color,
    Color? backgroundColor,
    double? paddingRatio,
    double? borderRadiusRatio,
    double? borderWidthRatio,
    double? labelScale,
  }) {
    return PrettyQrFrame(
      style: style ?? this.style,
      label: label ?? this.label,
      labelStyle: labelStyle ?? this.labelStyle,
      color: color ?? this.color,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      paddingRatio: paddingRatio ?? this.paddingRatio,
      borderRadiusRatio: borderRadiusRatio ?? this.borderRadiusRatio,
      borderWidthRatio: borderWidthRatio ?? this.borderWidthRatio,
      labelScale: labelScale ?? this.labelScale,
    );
  }

  /// Linearly interpolates between two [PrettyQrFrame]s.
  static PrettyQrFrame? lerp(
    PrettyQrFrame? a,
    PrettyQrFrame? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null && b == null) return null;
    if (a == null) return b;
    if (b == null) return a;
    if (t == 0.0) return a;
    if (t == 1.0) return b;

    return PrettyQrFrame(
      style: t < 0.5 ? a.style : b.style,
      label: t < 0.5 ? a.label : b.label,
      labelStyle: TextStyle.lerp(a.labelStyle, b.labelStyle, t),
      color: PrettyQrBrush.lerp(a.color, b.color, t)!,
      backgroundColor:
          PrettyQrBrush.lerp(a.backgroundColor, b.backgroundColor, t)!,
      paddingRatio: lerpDouble(a.paddingRatio, b.paddingRatio, t)!,
      borderRadiusRatio:
          lerpDouble(a.borderRadiusRatio, b.borderRadiusRatio, t)!,
      borderWidthRatio: lerpDouble(a.borderWidthRatio, b.borderWidthRatio, t)!,
      labelScale: lerpDouble(a.labelScale, b.labelScale, t)!,
    );
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      style,
      label,
      labelStyle,
      color,
      backgroundColor,
      paddingRatio,
      borderRadiusRatio,
      borderWidthRatio,
      labelScale,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    if (other.runtimeType != runtimeType) return false;

    return other is PrettyQrFrame &&
        other.style == style &&
        other.label == label &&
        other.labelStyle == labelStyle &&
        other.color == color &&
        other.backgroundColor == backgroundColor &&
        other.paddingRatio == paddingRatio &&
        other.borderRadiusRatio == borderRadiusRatio &&
        other.borderWidthRatio == borderWidthRatio &&
        other.labelScale == labelScale;
  }
}
