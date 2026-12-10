import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';

/// Unified path sink that records geometry either into a Flutter [Path] or
/// into an SVG `d="..."` path buffer.
@internal
abstract class PrettyQrPathTarget {
  void moveTo(double x, double y);
  void lineTo(double x, double y);
  void quadraticBezierTo(
    double controlX,
    double controlY,
    double endX,
    double endY,
  );
  void arcToPoint(
    double endX,
    double endY, {
    required double radiusX,
    required double radiusY,
    bool clockwise = true,
  });
  void addRect(Rect rect);
  void addRRect(RRect rrect);
  void addOval(Rect rect);
  void close();
}

/// [PrettyQrPathTarget] backed by a Flutter [Path].
@internal
class PrettyQrFlutterPathTarget implements PrettyQrPathTarget {
  final Path path;

  PrettyQrFlutterPathTarget(this.path);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void quadraticBezierTo(
    double controlX,
    double controlY,
    double endX,
    double endY,
  ) {
    path.quadraticBezierTo(controlX, controlY, endX, endY);
  }

  @override
  void arcToPoint(
    double endX,
    double endY, {
    required double radiusX,
    required double radiusY,
    bool clockwise = true,
  }) {
    path.arcToPoint(
      Offset(endX, endY),
      radius: Radius.elliptical(radiusX, radiusY),
      clockwise: clockwise,
    );
  }

  @override
  void addRect(Rect rect) => path.addRect(rect);

  @override
  void addRRect(RRect rrect) => path.addRRect(rrect);

  @override
  void addOval(Rect rect) => path.addOval(rect);

  @override
  void close() => path.close();
}

/// [PrettyQrPathTarget] that emits compact SVG path commands (`M L Q A Z`).
@internal
class PrettyQrSvgPathTarget implements PrettyQrPathTarget {
  final StringBuffer buffer = StringBuffer();

  String get pathData => buffer.toString().trim();

  static String fmt(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  void moveTo(double x, double y) {
    buffer.write('M${fmt(x)} ${fmt(y)} ');
  }

  @override
  void lineTo(double x, double y) {
    buffer.write('L${fmt(x)} ${fmt(y)} ');
  }

  @override
  void quadraticBezierTo(
    double controlX,
    double controlY,
    double endX,
    double endY,
  ) {
    buffer.write(
      'Q${fmt(controlX)} ${fmt(controlY)} ${fmt(endX)} ${fmt(endY)} ',
    );
  }

  @override
  void arcToPoint(
    double endX,
    double endY, {
    required double radiusX,
    required double radiusY,
    bool clockwise = true,
  }) {
    final sweep = clockwise ? 1 : 0;
    buffer.write(
      'A${fmt(radiusX)} ${fmt(radiusY)} 0 0 $sweep ${fmt(endX)} ${fmt(endY)} ',
    );
  }

  @override
  void addRect(Rect rect) {
    moveTo(rect.left, rect.top);
    lineTo(rect.right, rect.top);
    lineTo(rect.right, rect.bottom);
    lineTo(rect.left, rect.bottom);
    close();
  }

  @override
  void addRRect(RRect rrect) {
    final topLeftX = rrect.tlRadiusX;
    final topLeftY = rrect.tlRadiusY;
    final topRightX = rrect.trRadiusX;
    final topRightY = rrect.trRadiusY;
    final bottomRightX = rrect.brRadiusX;
    final bottomRightY = rrect.brRadiusY;
    final bottomLeftX = rrect.blRadiusX;
    final bottomLeftY = rrect.blRadiusY;

    if (topLeftX <= 0 &&
        topLeftY <= 0 &&
        topRightX <= 0 &&
        topRightY <= 0 &&
        bottomRightX <= 0 &&
        bottomRightY <= 0 &&
        bottomLeftX <= 0 &&
        bottomLeftY <= 0) {
      addRect(rrect.outerRect);
      return;
    }

    moveTo(rrect.left + topLeftX, rrect.top);
    lineTo(rrect.right - topRightX, rrect.top);
    if (topRightX > 0 || topRightY > 0) {
      arcToPoint(
        rrect.right,
        rrect.top + topRightY,
        radiusX: topRightX,
        radiusY: topRightY,
      );
    }
    lineTo(rrect.right, rrect.bottom - bottomRightY);
    if (bottomRightX > 0 || bottomRightY > 0) {
      arcToPoint(
        rrect.right - bottomRightX,
        rrect.bottom,
        radiusX: bottomRightX,
        radiusY: bottomRightY,
      );
    }
    lineTo(rrect.left + bottomLeftX, rrect.bottom);
    if (bottomLeftX > 0 || bottomLeftY > 0) {
      arcToPoint(
        rrect.left,
        rrect.bottom - bottomLeftY,
        radiusX: bottomLeftX,
        radiusY: bottomLeftY,
      );
    }
    lineTo(rrect.left, rrect.top + topLeftY);
    if (topLeftX > 0 || topLeftY > 0) {
      arcToPoint(
        rrect.left + topLeftX,
        rrect.top,
        radiusX: topLeftX,
        radiusY: topLeftY,
      );
    }
    close();
  }

  @override
  void addOval(Rect rect) {
    final radiusX = rect.width / 2;
    final radiusY = rect.height / 2;
    final centerX = rect.center.dx;
    final centerY = rect.center.dy;
    moveTo(centerX - radiusX, centerY);
    arcToPoint(centerX + radiusX, centerY, radiusX: radiusX, radiusY: radiusY);
    arcToPoint(centerX - radiusX, centerY, radiusX: radiusX, radiusY: radiusY);
    close();
  }

  @override
  void close() {
    buffer.write('Z ');
  }
}

/// Collects SVG `<defs>` and body elements to serialize a QR code as SVG XML.
@internal
class PrettyQrSvgDocument {
  final double width;
  final double height;
  final StringBuffer _defs = StringBuffer();
  final StringBuffer _body = StringBuffer();
  int _gradientCounter = 0;
  int _clipCounter = 0;

  PrettyQrSvgDocument({
    required this.width,
    required this.height,
  });

  static String fmt(double value) => PrettyQrSvgPathTarget.fmt(value);

  static String escapeXml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static String colorToHex(Color color) {
    final red = (color.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final green =
        (color.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final blue =
        (color.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#$red$green$blue';
  }

  String _resolvePaintAttribute({
    required Color color,
    required Rect bounds,
    required bool isStroke,
    TextDirection? textDirection,
  }) {
    final attribute = isStroke ? 'stroke' : 'fill';
    final opacityAttr = isStroke ? 'stroke-opacity' : 'fill-opacity';

    if (color is PrettyQrGradientBrush) {
      final gradientId = _registerGradient(
        gradient: color.gradient,
        bounds: bounds,
        textDirection: textDirection,
      );
      if (gradientId != null) {
        return '$attribute="url(#$gradientId)"';
      }
      if (color.gradient.colors.isNotEmpty) {
        final fallback = color.gradient.colors.first;
        return '$attribute="${colorToHex(fallback)}"';
      }
    }

    final hex = colorToHex(color);
    if (color.a >= 0.999) {
      return '$attribute="$hex"';
    }
    return '$attribute="$hex" $opacityAttr="${fmt(color.a)}"';
  }

  String? _registerGradient({
    required Gradient gradient,
    required Rect bounds,
    TextDirection? textDirection,
  }) {
    final gradientId = 'grad_${_gradientCounter++}';
    final stops = _buildStops(gradient);

    if (gradient is LinearGradient) {
      final begin = gradient.begin.resolve(textDirection).withinRect(bounds);
      final end = gradient.end.resolve(textDirection).withinRect(bounds);
      _defs.writeln(
        '    <linearGradient id="$gradientId" gradientUnits="userSpaceOnUse" '
        'x1="${fmt(begin.dx)}" y1="${fmt(begin.dy)}" '
        'x2="${fmt(end.dx)}" y2="${fmt(end.dy)}">$stops</linearGradient>',
      );
      return gradientId;
    }

    if (gradient is RadialGradient) {
      final center = gradient.center.resolve(textDirection).withinRect(bounds);
      final radius = gradient.radius * bounds.shortestSide;
      _defs.writeln(
        '    <radialGradient id="$gradientId" gradientUnits="userSpaceOnUse" '
        'cx="${fmt(center.dx)}" cy="${fmt(center.dy)}" '
        'r="${fmt(radius)}">$stops</radialGradient>',
      );
      return gradientId;
    }

    return null;
  }

  String _buildStops(Gradient gradient) {
    final colors = gradient.colors;
    final rawStops = gradient.stops;
    final buffer = StringBuffer();
    for (int index = 0; index < colors.length; index++) {
      final stopOffset = rawStops != null && index < rawStops.length
          ? rawStops[index]
          : (colors.length > 1 ? index / (colors.length - 1) : 0.0);
      final stopColor = colors[index];
      final opacityAttr = stopColor.a < 0.999
          ? ' stop-opacity="${fmt(stopColor.a)}"'
          : '';
      buffer.write(
        '<stop offset="${fmt(stopOffset * 100)}%" '
        'stop-color="${colorToHex(stopColor)}"$opacityAttr/>',
      );
    }
    return buffer.toString();
  }

  void addPath({
    required String pathData,
    required Color color,
    required Rect brushBounds,
    bool evenOdd = false,
    bool isStroke = false,
    double strokeWidth = 1.0,
    bool roundCap = false,
    TextDirection? textDirection,
  }) {
    if (pathData.isEmpty) return;

    final paintAttr = _resolvePaintAttribute(
      color: color,
      bounds: brushBounds,
      isStroke: isStroke,
      textDirection: textDirection,
    );

    if (isStroke) {
      final capAttr = roundCap
          ? ' stroke-linecap="round" stroke-linejoin="round"'
          : '';
      _body.writeln(
        '  <path d="$pathData" fill="none" $paintAttr '
        'stroke-width="${fmt(strokeWidth)}"$capAttr/>',
      );
      return;
    }

    final ruleAttr = evenOdd ? ' fill-rule="evenodd"' : '';
    _body.writeln('  <path d="$pathData" $paintAttr$ruleAttr/>');
  }

  void addRect({
    required Rect rect,
    required Color color,
    required Rect brushBounds,
    double cornerRadius = 0.0,
    TextDirection? textDirection,
  }) {
    final paintAttr = _resolvePaintAttribute(
      color: color,
      bounds: brushBounds,
      isStroke: false,
      textDirection: textDirection,
    );
    final radiusAttr = cornerRadius > 0
        ? ' rx="${fmt(cornerRadius)}" ry="${fmt(cornerRadius)}"'
        : '';
    _body.writeln(
      '  <rect x="${fmt(rect.left)}" y="${fmt(rect.top)}" '
      'width="${fmt(rect.width)}" height="${fmt(rect.height)}"$radiusAttr $paintAttr/>',
    );
  }

  void addText({
    required String text,
    required Offset center,
    required double fontSize,
    required Color color,
    FontWeight fontWeight = FontWeight.w700,
  }) {
    final weightValue = fontWeight.value;
    _body.writeln(
      '  <text x="${fmt(center.dx)}" y="${fmt(center.dy)}" '
      'fill="${colorToHex(color)}" font-size="${fmt(fontSize)}" '
      'font-weight="$weightValue" font-family="sans-serif" '
      'text-anchor="middle" dominant-baseline="central">${escapeXml(text)}</text>',
    );
  }

  void addEmbeddedPngImage({
    required Uint8List pngBytes,
    required Rect destRect,
    required String clipPathData,
    double opacity = 1.0,
    BoxFit fit = BoxFit.contain,
  }) {
    final clipId = 'clip_${_clipCounter++}';
    _defs.writeln('    <clipPath id="$clipId"><path d="$clipPathData"/></clipPath>');

    final base64Data = base64Encode(pngBytes);
    final aspectAttr = fit == BoxFit.cover
        ? 'xMidYMid slice'
        : (fit == BoxFit.fill ? 'none' : 'xMidYMid meet');
    final opacityAttr = opacity < 0.999 ? ' opacity="${fmt(opacity)}"' : '';

    _body.writeln(
      '  <image href="data:image/png;base64,$base64Data" '
      'x="${fmt(destRect.left)}" y="${fmt(destRect.top)}" '
      'width="${fmt(destRect.width)}" height="${fmt(destRect.height)}" '
      'preserveAspectRatio="$aspectAttr"$opacityAttr clip-path="url(#$clipId)"/>',
    );
  }

  static Future<Uint8List?> encodeImageToPng(ui.Image image) async {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  String toSvgString() {
    final output = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'width="${fmt(width)}" height="${fmt(height)}" '
        'viewBox="0 0 ${fmt(width)} ${fmt(height)}">',
      );
    if (_defs.isNotEmpty) {
      output
        ..writeln('  <defs>')
        ..write(_defs)
        ..writeln('  </defs>');
    }
    output
      ..write(_body)
      ..writeln('</svg>');
    return output.toString();
  }

  /// Helper for translating a single module coordinate into a rect.
  static Rect moduleRect({
    required int col,
    required int row,
    required double moduleDimension,
    required Offset origin,
  }) {
    return Rect.fromLTWH(
      origin.dx + col * moduleDimension,
      origin.dy + row * moduleDimension,
      moduleDimension,
      moduleDimension,
    );
  }

  /// Clamps a double with exact double bounds.
  static double clampRatio(double value, double minValue, double maxValue) {
    return math.min(maxValue, math.max(minValue, value));
  }
}
