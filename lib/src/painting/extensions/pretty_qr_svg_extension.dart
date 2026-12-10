import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:qr/qr.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_matrix.dart';
import 'package:pretty_qr_code/src/base/components/pretty_qr_component.dart';
import 'package:pretty_qr_code/src/base/extensions/pretty_qr_neighbour_direction_extensions.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_quiet_zone.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/clippers/pretty_qr_circle_clipper.dart';
import 'package:pretty_qr_code/src/painting/clippers/pretty_qr_rounded_rectangle_clipper.dart';
import 'package:pretty_qr_code/src/painting/clippers/pretty_qr_squircle_clipper.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_backdrop.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration_image.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_frame.dart';
import 'package:pretty_qr_code/src/painting/shapes/helpers/pretty_qr_shape_path_utils.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_bars_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_bevel_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_cross_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_diamond_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_dots_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_eye_shape.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_halftone_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_hexagon_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_liquid_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_rounded_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_smooth_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_squares_symbol.dart';
import 'package:pretty_qr_code/src/painting/shapes/pretty_qr_star_symbol.dart';
import 'package:pretty_qr_code/src/painting/svg/pretty_qr_svg_document.dart';

/// Vector SVG export extensions on [QrImage].
extension PrettyQrSvgExtension on QrImage {
  /// Renders this QR code with [decoration] into a scalable SVG XML string.
  ///
  /// When [embedImages] is `true`, any configured [PrettyQrDecoration.image],
  /// [PrettyQrDecoration.backgroundImage], or
  /// [PrettyQrDecoration.foregroundImage] is resolved, PNG-encoded, and
  /// embedded as Base64 `<image>` elements.
  Future<String> toSvgString({
    double size = 512,
    PrettyQrDecoration decoration = const PrettyQrDecoration(),
    bool embedImages = true,
    ImageConfiguration configuration = ImageConfiguration.empty,
  }) async {
    assert(size > 0);
    final frame = decoration.frame;
    final outerSize = frame?.resolveOuterSize(size) ?? Size.square(size);
    final outerBounds = Offset.zero & outerSize;
    final qrBounds = frame?.resolveLayout(outerBounds).qrRect ?? outerBounds;

    final document = PrettyQrSvgDocument(
      width: outerSize.width,
      height: outerSize.height,
    );

    if (frame != null) {
      _writeFrameToSvg(
        document: document,
        frame: frame,
        outerBounds: outerBounds,
        textDirection: configuration.textDirection,
      );
    }

    final background = decoration.background;
    if (background != null) {
      document.addRect(
        rect: qrBounds,
        color: background,
        brushBounds: qrBounds,
        textDirection: configuration.textDirection,
      );
    }

    final matrix = PrettyQrMatrix.fromQrImage(this);
    final quietZoneWidth = _resolveQuietZone(
      quietZone: decoration.quietZone,
      qrBounds: qrBounds,
      matrixDimension: matrix.dimension,
    );
    final innerQrBounds = qrBounds.deflate(quietZoneWidth);

    if (embedImages && decoration.backgroundImage != null) {
      await _writeDecorationImageToSvg(
        document: document,
        decorationImage: decoration.backgroundImage!,
        targetBounds:
            decoration.backgroundImage!.coverQuietZone ? qrBounds : innerQrBounds,
        configuration: configuration,
      );
    }

    final mainImage = decoration.image;
    if (embedImages &&
        mainImage != null &&
        mainImage.position == PrettyQrDecorationImagePosition.background) {
      await _writeDecorationImageToSvg(
        document: document,
        decorationImage: mainImage,
        targetBounds: mainImage.coverQuietZone ? qrBounds : innerQrBounds,
        configuration: configuration,
      );
    }

    final excludedPoints = mainImage != null &&
            mainImage.position == PrettyQrDecorationImagePosition.embedded
        ? _computeEmbeddedExcludedPoints(
            matrix: matrix,
            image: mainImage,
            shapeBounds: innerQrBounds,
            configuration: configuration,
          )
        : const <math.Point>{};

    final effectiveMatrix = excludedPoints.isEmpty
        ? matrix
        : PrettyQrMatrix.masked(matrix, excludePoints: excludedPoints);

    if (decoration.backdrop != null) {
      _writeBackdropToSvg(
        document: document,
        backdrop: decoration.backdrop!,
        matrix: matrix,
        excludedPoints: excludedPoints,
        qrBounds: innerQrBounds,
        textDirection: configuration.textDirection,
      );
    }

    _writeShapeToSvg(
      document: document,
      shape: decoration.shape,
      matrix: effectiveMatrix,
      qrBounds: innerQrBounds,
      textDirection: configuration.textDirection,
    );

    if (embedImages &&
        mainImage != null &&
        (mainImage.position == PrettyQrDecorationImagePosition.embedded ||
            mainImage.position == PrettyQrDecorationImagePosition.foreground)) {
      await _writeDecorationImageToSvg(
        document: document,
        decorationImage: mainImage,
        targetBounds:
            mainImage.position == PrettyQrDecorationImagePosition.foreground &&
                    mainImage.coverQuietZone
                ? qrBounds
                : innerQrBounds,
        configuration: configuration,
      );
    }

    if (embedImages && decoration.foregroundImage != null) {
      await _writeDecorationImageToSvg(
        document: document,
        decorationImage: decoration.foregroundImage!,
        targetBounds:
            decoration.foregroundImage!.coverQuietZone ? qrBounds : innerQrBounds,
        configuration: configuration,
      );
    }

    return document.toSvgString();
  }

  static double _resolveQuietZone({
    required PrettyQrQuietZone? quietZone,
    required Rect qrBounds,
    required int matrixDimension,
  }) {
    if (quietZone is PrettyQrPixelsQuietZone) {
      return quietZone.value.clamp(0.0, qrBounds.width / 4);
    }
    if (quietZone is PrettyQrModulesQuietZone) {
      final moduleSize = qrBounds.width / matrixDimension;
      return (quietZone.value * moduleSize).clamp(0.0, qrBounds.width / 4);
    }
    return 0.0;
  }

  static Set<math.Point> _computeEmbeddedExcludedPoints({
    required PrettyQrMatrix matrix,
    required PrettyQrDecorationImage image,
    required Rect shapeBounds,
    required ImageConfiguration configuration,
  }) {
    final imageScale = image.scale.clamp(0.0, 1.0);
    final resolvedAlignment = image.alignment.resolve(
      configuration.textDirection,
    );
    final scaledRect = resolvedAlignment.inscribe(
      shapeBounds.size * imageScale,
      shapeBounds,
    );
    final margin = image.borderSide != null &&
            image.borderSide!.style != BorderStyle.none
        ? image.borderSide!.width / 2
        : 0.0;
    final clipPath = image.clipper.getClip(scaledRect.size).shift(
          scaledRect.topLeft,
        );
    final clipBounds = clipPath.getBounds().inflate(margin);
    final moduleDimension = shapeBounds.longestSide / matrix.dimension;

    final excluded = <math.Point>{};
    for (final module in matrix) {
      final rect = PrettyQrSvgDocument.moduleRect(
        col: module.x,
        row: module.y,
        moduleDimension: moduleDimension,
        origin: shapeBounds.topLeft,
      );
      if (clipBounds.overlaps(rect)) {
        excluded.add(module.position);
      }
    }
    return excluded;
  }

  static void _writeFrameToSvg({
    required PrettyQrSvgDocument document,
    required PrettyQrFrame frame,
    required Rect outerBounds,
    TextDirection? textDirection,
  }) {
    final layout = frame.resolveLayout(outerBounds);

    if (frame.style == PrettyQrFrameStyle.bubbleBottom) {
      final qrCardRect = Rect.fromLTRB(
        outerBounds.left,
        outerBounds.top,
        outerBounds.right,
        layout.qrRect.bottom + outerBounds.width * frame.paddingRatio,
      );
      document.addRect(
        rect: qrCardRect,
        color: frame.backgroundColor,
        brushBounds: outerBounds,
        cornerRadius: layout.cornerRadius,
        textDirection: textDirection,
      );
      if (layout.strokeWidth > 0) {
        final insetRect = qrCardRect.deflate(layout.strokeWidth / 2);
        final borderTarget = PrettyQrSvgPathTarget()
          ..addRRect(
            RRect.fromRectAndRadius(
              insetRect,
              Radius.circular(math.max(0.0, layout.cornerRadius - layout.strokeWidth / 2)),
            ),
          );
        document.addPath(
          pathData: borderTarget.pathData,
          color: frame.color,
          brushBounds: outerBounds,
          isStroke: true,
          strokeWidth: layout.strokeWidth,
          textDirection: textDirection,
        );
      }
      if (frame.hasLabelBand) {
        final bubbleTarget = PrettyQrSvgPathTarget()
          ..addRRect(
            RRect.fromRectAndRadius(
              layout.labelRect,
              Radius.circular(layout.labelRect.height / 2),
            ),
          );
        final pointerHalf = layout.pointerHeight * 1.1;
        final centerX = layout.labelRect.center.dx;
        bubbleTarget
          ..moveTo(centerX - pointerHalf, layout.labelRect.top + 1)
          ..lineTo(centerX, layout.labelRect.top - layout.pointerHeight)
          ..lineTo(centerX + pointerHalf, layout.labelRect.top + 1)
          ..close();
        document.addPath(
          pathData: bubbleTarget.pathData,
          color: frame.color,
          brushBounds: outerBounds,
          textDirection: textDirection,
        );
      }
    } else {
      document.addRect(
        rect: outerBounds,
        color: frame.backgroundColor,
        brushBounds: outerBounds,
        cornerRadius: layout.cornerRadius,
        textDirection: textDirection,
      );

      if (frame.style == PrettyQrFrameStyle.bannerBottom && frame.hasLabelBand) {
        final radius = Radius.circular(layout.cornerRadius);
        final bannerTarget = PrettyQrSvgPathTarget()
          ..addRRect(
            RRect.fromRectAndCorners(
              layout.labelRect,
              bottomLeft: radius,
              bottomRight: radius,
            ),
          );
        document.addPath(
          pathData: bannerTarget.pathData,
          color: frame.color,
          brushBounds: outerBounds,
          textDirection: textDirection,
        );
      } else if (frame.style == PrettyQrFrameStyle.bannerTop &&
          frame.hasLabelBand) {
        final radius = Radius.circular(layout.cornerRadius);
        final bannerTarget = PrettyQrSvgPathTarget()
          ..addRRect(
            RRect.fromRectAndCorners(
              layout.labelRect,
              topLeft: radius,
              topRight: radius,
            ),
          );
        document.addPath(
          pathData: bannerTarget.pathData,
          color: frame.color,
          brushBounds: outerBounds,
          textDirection: textDirection,
        );
      }

      if (frame.style == PrettyQrFrameStyle.scanBrackets) {
        final bracketRect = layout.qrRect.inflate(
          outerBounds.width * frame.paddingRatio * 0.45,
        );
        final legLength = bracketRect.width * 0.16;
        final safeRadius = (layout.cornerRadius * 0.5).clamp(
          0.0,
          legLength * 0.7,
        );
        final target = PrettyQrSvgPathTarget()
          ..moveTo(bracketRect.left, bracketRect.top + legLength)
          ..lineTo(bracketRect.left, bracketRect.top + safeRadius)
          ..quadraticBezierTo(
            bracketRect.left,
            bracketRect.top,
            bracketRect.left + safeRadius,
            bracketRect.top,
          )
          ..lineTo(bracketRect.left + legLength, bracketRect.top)
          ..moveTo(bracketRect.right - legLength, bracketRect.top)
          ..lineTo(bracketRect.right - safeRadius, bracketRect.top)
          ..quadraticBezierTo(
            bracketRect.right,
            bracketRect.top,
            bracketRect.right,
            bracketRect.top + safeRadius,
          )
          ..lineTo(bracketRect.right, bracketRect.top + legLength)
          ..moveTo(bracketRect.right, bracketRect.bottom - legLength)
          ..lineTo(bracketRect.right, bracketRect.bottom - safeRadius)
          ..quadraticBezierTo(
            bracketRect.right,
            bracketRect.bottom,
            bracketRect.right - safeRadius,
            bracketRect.bottom,
          )
          ..lineTo(bracketRect.right - legLength, bracketRect.bottom)
          ..moveTo(bracketRect.left + legLength, bracketRect.bottom)
          ..lineTo(bracketRect.left + safeRadius, bracketRect.bottom)
          ..quadraticBezierTo(
            bracketRect.left,
            bracketRect.bottom,
            bracketRect.left,
            bracketRect.bottom - safeRadius,
          )
          ..lineTo(bracketRect.left, bracketRect.bottom - legLength);
        document.addPath(
          pathData: target.pathData,
          color: frame.color,
          brushBounds: outerBounds,
          isStroke: true,
          strokeWidth: layout.strokeWidth * 1.4,
          roundCap: true,
          textDirection: textDirection,
        );
      } else if (layout.strokeWidth > 0) {
        final insetRect = outerBounds.deflate(layout.strokeWidth / 2);
        final borderTarget = PrettyQrSvgPathTarget()
          ..addRRect(
            RRect.fromRectAndRadius(
              insetRect,
              Radius.circular(
                math.max(0.0, layout.cornerRadius - layout.strokeWidth / 2),
              ),
            ),
          );
        document.addPath(
          pathData: borderTarget.pathData,
          color: frame.color,
          brushBounds: outerBounds,
          isStroke: true,
          strokeWidth: layout.strokeWidth,
          textDirection: textDirection,
        );
      }
    }

    if (frame.hasLabelBand) {
      final isFilledAccentBand = frame.style == PrettyQrFrameStyle.bannerBottom ||
          frame.style == PrettyQrFrameStyle.bannerTop ||
          frame.style == PrettyQrFrameStyle.bubbleBottom;
      final textColor = frame.labelStyle?.color ??
          (isFilledAccentBand ? const Color(0xFFFFFFFF) : frame.color);
      document.addText(
        text: frame.label!,
        center: layout.labelRect.center,
        fontSize: frame.labelStyle?.fontSize ?? layout.fontSize,
        color: textColor,
        fontWeight: frame.labelStyle?.fontWeight ?? FontWeight.w700,
      );
    }
  }

  static void _writeBackdropToSvg({
    required PrettyQrSvgDocument document,
    required PrettyQrBackdrop backdrop,
    required PrettyQrMatrix matrix,
    required Set<math.Point> excludedPoints,
    required Rect qrBounds,
    TextDirection? textDirection,
  }) {
    final dimension = matrix.dimension;
    final moduleDimension = qrBounds.longestSide / dimension;
    final halfModule = moduleDimension / 2.0;
    final patternRadius = Radius.circular(
      moduleDimension * PrettyQrSvgDocument.clampRatio(backdrop.rounding, 0.0, 1.0),
    );
    final target = PrettyQrSvgPathTarget();

    for (final pattern in matrix.positionDetectionPatterns) {
      final leftIndex = math.max(0, pattern.left - 1);
      final topIndex = math.max(0, pattern.top - 1);
      final rightIndex = math.min(dimension, pattern.left + 8);
      final bottomIndex = math.min(dimension, pattern.top + 8);
      final guardRect = Rect.fromLTRB(
        leftIndex * moduleDimension,
        topIndex * moduleDimension,
        rightIndex * moduleDimension,
        bottomIndex * moduleDimension,
      ).shift(qrBounds.topLeft);
      target.addRRect(RRect.fromRectAndRadius(guardRect, patternRadius));
    }

    for (final pattern in matrix.alignmentPatterns) {
      if (excludedPoints.contains(pattern.center)) continue;
      final alignmentRect = Rect.fromLTRB(
        pattern.left * moduleDimension,
        pattern.top * moduleDimension,
        (pattern.left + pattern.width + 1) * moduleDimension,
        (pattern.top + pattern.height + 1) * moduleDimension,
      ).shift(qrBounds.topLeft);
      target.addRRect(RRect.fromRectAndRadius(alignmentRect, patternRadius));
    }

    if (!backdrop.functionPatternsOnly) {
      final effectiveHalf = PrettyQrSvgDocument.clampRatio(
        halfModule * backdrop.density,
        1.0,
        halfModule,
      );
      final inset = halfModule - effectiveHalf;
      final moduleRadius = Radius.circular(effectiveHalf * backdrop.rounding);

      for (final module in matrix) {
        if (module.isDark ||
            module.isFinderPattern ||
            module.isSeparatorPattern ||
            module.isAlignmentPattern ||
            excludedPoints.contains(module.position)) {
          continue;
        }
        final moduleRect = PrettyQrSvgDocument.moduleRect(
          col: module.x,
          row: module.y,
          moduleDimension: moduleDimension,
          origin: qrBounds.topLeft,
        ).deflate(inset);
        target.addRRect(RRect.fromRectAndRadius(moduleRect, moduleRadius));
      }
    }

    document.addPath(
      pathData: target.pathData,
      color: backdrop.color,
      brushBounds: qrBounds,
      textDirection: textDirection,
    );
  }

  static void _writeShapeToSvg({
    required PrettyQrSvgDocument document,
    required PrettyQrShape shape,
    required PrettyQrMatrix matrix,
    required Rect qrBounds,
    TextDirection? textDirection,
  }) {
    if (shape is PrettyQrCustomShape) {
      final hasFinder = shape.finderPattern != null;
      final hasTiming = shape.timingPatterns != null;
      final hasAlignment = shape.alignmentPatterns != null;

      if (!hasFinder && !hasTiming && !hasAlignment) {
        _writeShapeToSvg(
          document: document,
          shape: shape.shape,
          matrix: matrix,
          qrBounds: qrBounds,
          textDirection: textDirection,
        );
        return;
      }

      final baseMatrix = PrettyQrMatrix.masked(
        matrix,
        excludeComponents: {
          if (hasFinder) PrettyQrComponentType.finderPattern,
          if (hasTiming) PrettyQrComponentType.timingPattern,
          if (hasAlignment) PrettyQrComponentType.alignmentPattern,
        },
      );
      _writeShapeToSvg(
        document: document,
        shape: shape.shape,
        matrix: baseMatrix,
        qrBounds: qrBounds,
        textDirection: textDirection,
      );

      void emitComponent(
        PrettyQrShape? componentShape,
        PrettyQrComponentType componentType,
      ) {
        if (componentShape == null) return;
        final componentMatrix = PrettyQrMatrix.masked(
          matrix,
          excludeComponents: {
            for (final item in PrettyQrComponentType.values)
              if (item != componentType) item,
          },
        );
        _writeShapeToSvg(
          document: document,
          shape: componentShape,
          matrix: componentMatrix,
          qrBounds: qrBounds,
          textDirection: textDirection,
        );
      }

      emitComponent(shape.finderPattern, PrettyQrComponentType.finderPattern);
      emitComponent(shape.timingPatterns, PrettyQrComponentType.timingPattern);
      emitComponent(
        shape.alignmentPatterns,
        PrettyQrComponentType.alignmentPattern,
      );
      return;
    }

    if (shape is PrettyQrEyeShape) {
      _writeEyeShapeToSvg(
        document: document,
        eyeShape: shape,
        matrix: matrix,
        qrBounds: qrBounds,
        textDirection: textDirection,
      );
      return;
    }

    final moduleDimension = qrBounds.longestSide / matrix.dimension;
    final halfModule = moduleDimension / 2.0;

    if (shape is PrettyQrBarsSymbol) {
      final effectiveHalf = PrettyQrSvgDocument.clampRatio(
        halfModule * shape.density,
        1.0,
        halfModule,
      );
      final inset = halfModule - effectiveHalf;
      final cornerRadius = Radius.circular(effectiveHalf * shape.roundFactor);
      final target = PrettyQrSvgPathTarget();
      final dimension = matrix.dimension;

      for (int outer = 0; outer < dimension; outer++) {
        int? runStart;
        for (int inner = 0; inner <= dimension; inner++) {
          final isDark = inner < dimension &&
              (shape.axis == Axis.horizontal
                  ? matrix.moduleAt(inner, outer).isDark
                  : matrix.moduleAt(outer, inner).isDark);
          if (isDark) {
            runStart ??= inner;
            continue;
          }
          if (runStart == null) continue;

          final startCol = shape.axis == Axis.horizontal ? runStart : outer;
          final startRow = shape.axis == Axis.horizontal ? outer : runStart;
          final endCol = shape.axis == Axis.horizontal ? inner - 1 : outer;
          final endRow = shape.axis == Axis.horizontal ? outer : inner - 1;

          final startRect = PrettyQrSvgDocument.moduleRect(
            col: startCol,
            row: startRow,
            moduleDimension: moduleDimension,
            origin: qrBounds.topLeft,
          );
          final endRect = PrettyQrSvgDocument.moduleRect(
            col: endCol,
            row: endRow,
            moduleDimension: moduleDimension,
            origin: qrBounds.topLeft,
          );
          final barRect = Rect.fromLTRB(
            startRect.left + inset,
            startRect.top + inset,
            endRect.right - inset,
            endRect.bottom - inset,
          );
          target.addRRect(RRect.fromRectAndRadius(barRect, cornerRadius));
          runStart = null;
        }
      }

      document.addPath(
        pathData: target.pathData,
        color: shape.color,
        brushBounds: qrBounds,
        textDirection: textDirection,
      );
      return;
    }

    if (shape is PrettyQrSmoothSymbol ||
        shape is PrettyQrLiquidSymbol ||
        shape is PrettyQrBevelSymbol) {
      final color = shape is PrettyQrSmoothSymbol
          ? shape.color
          : (shape is PrettyQrLiquidSymbol
              ? shape.color
              : (shape as PrettyQrBevelSymbol).color);
      final factor = shape is PrettyQrSmoothSymbol
          ? shape.roundFactor
          : (shape is PrettyQrLiquidSymbol
              ? shape.roundFactor
              : (shape as PrettyQrBevelSymbol).bevelFactor);
      final isBevel = shape is PrettyQrBevelSymbol;
      final isSmooth = shape is PrettyQrSmoothSymbol;
      final target = PrettyQrSvgPathTarget();
      final paddingRatio = (factor / 2).clamp(0.0, 0.5);

      for (final module in matrix) {
        final rect = PrettyQrSvgDocument.moduleRect(
          col: module.x,
          row: module.y,
          moduleDimension: moduleDimension,
          origin: qrBounds.topLeft,
        );
        final neighbours = matrix.getNeighboursDirections(module);

        if (module.isDark) {
          final radiusValue =
              (rect.shortestSide / 2) * factor.clamp(0.0, 1.0);
          if (isBevel) {
            if (!neighbours.hasClosest) {
              PrettyQrShapePathUtils.writeChamferedRect(
                target: target,
                rect: rect,
                topLeft: radiusValue,
                topRight: radiusValue,
                bottomRight: radiusValue,
                bottomLeft: radiusValue,
              );
            } else {
              PrettyQrShapePathUtils.writeChamferedRect(
                target: target,
                rect: rect,
                topLeft: neighbours.atTopOrLeft ? 0.0 : radiusValue,
                topRight: neighbours.atTopOrRight ? 0.0 : radiusValue,
                bottomRight: neighbours.atBottomOrRight ? 0.0 : radiusValue,
                bottomLeft: neighbours.atBottomOrLeft ? 0.0 : radiusValue,
              );
            }
          } else {
            final cornerRadius = Radius.circular(radiusValue);
            final rrect = !neighbours.hasClosest
                ? RRect.fromRectAndRadius(
                    rect,
                    isSmooth ? cornerRadius / 2 : cornerRadius,
                  )
                : RRect.fromRectAndCorners(
                    rect,
                    topLeft:
                        neighbours.atTopOrLeft ? Radius.zero : cornerRadius,
                    topRight:
                        neighbours.atTopOrRight ? Radius.zero : cornerRadius,
                    bottomLeft:
                        neighbours.atBottomOrLeft ? Radius.zero : cornerRadius,
                    bottomRight: neighbours.atBottomOrRight
                        ? Radius.zero
                        : cornerRadius,
                  );
            target.addRRect(rrect);
          }
        } else {
          PrettyQrShapePathUtils.writeInnerCornerBridges(
            target: target,
            moduleRect: rect,
            neighbours: neighbours,
            padding: paddingRatio * rect.longestSide,
            useBevel: isBevel,
          );
        }
      }

      document.addPath(
        pathData: target.pathData,
        color: color,
        brushBounds: qrBounds,
        textDirection: textDirection,
      );
      return;
    }

    if (shape is PrettyQrHalftoneSymbol) {
      final dimension = matrix.dimension;
      final centerCoord = dimension / 2.0;
      final maxDistance = centerCoord * math.sqrt2;
      final primaryTarget = PrettyQrSvgPathTarget();
      final accentTarget = PrettyQrSvgPathTarget();

      for (final module in matrix) {
        if (!module.isDark) continue;
        final isFinder = module.isFinderPattern;
        final double localDensity;
        if (isFinder) {
          localDensity = shape.maxDensity;
        } else {
          final offsetX = (module.x + 0.5) - centerCoord;
          final offsetY = (module.y + 0.5) - centerCoord;
          final distance = math.sqrt(offsetX * offsetX + offsetY * offsetY);
          final normalized = (distance / maxDistance).clamp(0.0, 1.0);
          final weight = shape.invertScale ? (1.0 - normalized) : normalized;
          localDensity =
              shape.minDensity + (shape.maxDensity - shape.minDensity) * weight;
        }
        final effectiveHalf = PrettyQrSvgDocument.clampRatio(
          halfModule * localDensity,
          1.0,
          halfModule,
        );
        final inset = halfModule - effectiveHalf;
        final rect = PrettyQrSvgDocument.moduleRect(
          col: module.x,
          row: module.y,
          moduleDimension: moduleDimension,
          origin: qrBounds.topLeft,
        ).deflate(inset);
        final rrect = RRect.fromRectAndRadius(
          rect,
          Radius.circular(effectiveHalf * shape.rounding),
        );
        final useAccent = shape.accentColor != null &&
            !isFinder &&
            shape.accentComponents.contains(module.type);
        (useAccent ? accentTarget : primaryTarget).addRRect(rrect);
      }

      document.addPath(
        pathData: primaryTarget.pathData,
        color: shape.color,
        brushBounds: qrBounds,
        textDirection: textDirection,
      );
      if (shape.accentColor != null) {
        document.addPath(
          pathData: accentTarget.pathData,
          color: shape.accentColor!,
          brushBounds: qrBounds,
          textDirection: textDirection,
        );
      }
      return;
    }

    if (shape is PrettyQrDotsSymbol) {
      final effectiveRadius = PrettyQrSvgDocument.clampRatio(
        halfModule * shape.density,
        1.0,
        halfModule,
      );
      final target = PrettyQrSvgPathTarget();

      for (final module in matrix) {
        if (!module.isDark) continue;
        if (shape.unifiedFinderPattern && module.isFinderPattern) continue;
        if (shape.unifiedAlignmentPatterns && module.isAlignmentPattern) {
          continue;
        }
        final rect = PrettyQrSvgDocument.moduleRect(
          col: module.x,
          row: module.y,
          moduleDimension: moduleDimension,
          origin: qrBounds.topLeft,
        );
        target.addOval(
          Rect.fromCircle(center: rect.center, radius: effectiveRadius),
        );
      }

      if (shape.unifiedFinderPattern) {
        for (final pattern in matrix.positionDetectionPatterns) {
          final center = _patternRect(pattern, moduleDimension, qrBounds.topLeft)
              .center;
          target.addOval(
            Rect.fromCircle(center: center, radius: moduleDimension * 1.5),
          );
          _addRingToTarget(
            target: target,
            center: center,
            outerRadius: moduleDimension * 3.0 + moduleDimension / 3.0,
            innerRadius: moduleDimension * 3.0 - moduleDimension / 3.0,
          );
        }
      }

      if (shape.unifiedAlignmentPatterns) {
        for (final pattern in matrix.alignmentPatterns) {
          final center = _patternRect(pattern, moduleDimension, qrBounds.topLeft)
              .center;
          target.addOval(Rect.fromCircle(center: center, radius: halfModule));
          _addRingToTarget(
            target: target,
            center: center,
            outerRadius: moduleDimension * 1.8 + moduleDimension / 3.0,
            innerRadius: moduleDimension * 1.8 - moduleDimension / 3.0,
          );
        }
      }

      document.addPath(
        pathData: target.pathData,
        color: shape.color,
        brushBounds: qrBounds,
        evenOdd: true,
        textDirection: textDirection,
      );
      return;
    }

    if (shape is PrettyQrSquaresSymbol) {
      final effectiveHalf = PrettyQrSvgDocument.clampRatio(
        halfModule * shape.density,
        1.0,
        halfModule,
      );
      final inset = halfModule - effectiveHalf;
      final cornerRadius = Radius.circular(
        PrettyQrSvgDocument.clampRatio(halfModule * shape.rounding, 0.0, halfModule),
      );
      final target = PrettyQrSvgPathTarget();

      if (shape.unifiedFinderPattern) {
        for (final pattern in matrix.positionDetectionPatterns) {
          final rect = _patternRect(pattern, moduleDimension, qrBounds.topLeft);
          final outerRadius = Radius.circular(
            moduleDimension * (shape.rounding * 3.5).clamp(0.0, 3.5),
          );
          final strokeWidth = moduleDimension / 1.5;
          target
            ..addRRect(RRect.fromRectAndRadius(rect, outerRadius))
            ..addRRect(
              RRect.fromRectAndRadius(rect, outerRadius).deflate(strokeWidth),
            )
            ..addRRect(
              RRect.fromRectAndRadius(
                rect.deflate(moduleDimension * 2.0),
                Radius.circular(
                  moduleDimension * (shape.rounding * 1.4).clamp(0.0, 1.4),
                ),
              ),
            );
        }
      }

      for (final module in matrix) {
        if (!module.isDark) continue;
        if (shape.unifiedFinderPattern && module.isFinderPattern) continue;
        final rect = PrettyQrSvgDocument.moduleRect(
          col: module.x,
          row: module.y,
          moduleDimension: moduleDimension,
          origin: qrBounds.topLeft,
        );
        target.addRRect(
          RRect.fromRectAndRadius(rect, cornerRadius).deflate(inset),
        );
      }

      document.addPath(
        pathData: target.pathData,
        color: shape.color,
        brushBounds: qrBounds,
        evenOdd: shape.unifiedFinderPattern,
        textDirection: textDirection,
      );
      return;
    }

    // ignore: deprecated_member_use_from_same_package, support legacy shape.
    if (shape is PrettyQrRoundedSymbol) {
      final radius = shape.borderRadius.resolve(textDirection);
      final target = PrettyQrSvgPathTarget();
      for (final module in matrix) {
        if (!module.isDark) continue;
        final rect = PrettyQrSvgDocument.moduleRect(
          col: module.x,
          row: module.y,
          moduleDimension: moduleDimension,
          origin: qrBounds.topLeft,
        );
        target.addRRect(radius.toRRect(rect));
      }
      document.addPath(
        pathData: target.pathData,
        color: shape.color,
        brushBounds: qrBounds,
        textDirection: textDirection,
      );
      return;
    }

    _writePolygonSymbolToSvg(
      document: document,
      shape: shape,
      matrix: matrix,
      qrBounds: qrBounds,
      moduleDimension: moduleDimension,
      textDirection: textDirection,
    );
  }

  static void _addRingToTarget({
    required PrettyQrSvgPathTarget target,
    required Offset center,
    required double outerRadius,
    required double innerRadius,
  }) {
    target
      ..addOval(Rect.fromCircle(center: center, radius: outerRadius))
      ..addOval(Rect.fromCircle(center: center, radius: innerRadius));
  }

  static void _writePolygonSymbolToSvg({
    required PrettyQrSvgDocument document,
    required PrettyQrShape shape,
    required PrettyQrMatrix matrix,
    required Rect qrBounds,
    required double moduleDimension,
    TextDirection? textDirection,
  }) {
    final halfModule = moduleDimension / 2.0;
    late final Color color;
    late final List<Offset> offsets;
    late final double rounding;

    if (shape is PrettyQrDiamondSymbol) {
      color = shape.color;
      rounding = shape.rounding;
      offsets = PrettyQrShapePathUtils.buildRegularPolygonOffsets(
        sides: 4,
        radius: PrettyQrSvgDocument.clampRatio(
          halfModule * shape.density,
          1.0,
          halfModule,
        ),
      );
    } else if (shape is PrettyQrStarSymbol) {
      color = shape.color;
      rounding = shape.rounding * 0.5;
      offsets = PrettyQrShapePathUtils.buildStarPolygonOffsets(
        points: shape.points,
        outerRadius: PrettyQrSvgDocument.clampRatio(
          halfModule * shape.density,
          1.0,
          halfModule,
        ),
        innerRadiusRatio: shape.innerRadiusRatio,
      );
    } else if (shape is PrettyQrCrossSymbol) {
      color = shape.color;
      rounding = shape.rounding * 0.5;
      offsets = PrettyQrShapePathUtils.buildCrossPolygonOffsets(
        halfExtent: PrettyQrSvgDocument.clampRatio(
          halfModule * shape.density,
          1.0,
          halfModule,
        ),
        thicknessRatio: shape.thicknessRatio,
      );
    } else if (shape is PrettyQrHexagonSymbol) {
      color = shape.color;
      rounding = shape.rounding;
      offsets = PrettyQrShapePathUtils.buildRegularPolygonOffsets(
        sides: 6,
        radius: PrettyQrSvgDocument.clampRatio(
          halfModule * shape.density,
          1.0,
          halfModule,
        ),
        rotationRadians: shape.pointyTop ? 0.0 : math.pi / 6,
      );
    } else {
      return;
    }

    final target = PrettyQrSvgPathTarget();
    for (final module in matrix) {
      if (!module.isDark) continue;
      final rect = PrettyQrSvgDocument.moduleRect(
        col: module.x,
        row: module.y,
        moduleDimension: moduleDimension,
        origin: qrBounds.topLeft,
      );
      PrettyQrShapePathUtils.writePolygon(
        target: target,
        center: rect.center,
        offsets: offsets,
        rounding: rounding,
      );
    }

    document.addPath(
      pathData: target.pathData,
      color: color,
      brushBounds: qrBounds,
      textDirection: textDirection,
    );
  }

  static void _writeEyeShapeToSvg({
    required PrettyQrSvgDocument document,
    required PrettyQrEyeShape eyeShape,
    required PrettyQrMatrix matrix,
    required Rect qrBounds,
    TextDirection? textDirection,
  }) {
    final moduleDimension = qrBounds.longestSide / matrix.dimension;
    final frameTargets = <Color, PrettyQrSvgPathTarget>{};
    final ballTargets = <Color, PrettyQrSvgPathTarget>{};

    PrettyQrSvgPathTarget frameTargetFor(Color color) {
      return frameTargets.putIfAbsent(color, PrettyQrSvgPathTarget.new);
    }

    PrettyQrSvgPathTarget ballTargetFor(Color color) {
      return ballTargets.putIfAbsent(color, PrettyQrSvgPathTarget.new);
    }

    final defaultFrameColor = eyeShape.frameColor ?? eyeShape.color;
    final defaultBallColor = eyeShape.ballColor ?? eyeShape.color;

    void writeEye({
      required Rect patternRect,
      required PrettyQrFinderPatternCorner corner,
      required Color frameColor,
      required Color ballColor,
      required bool isAlignment,
    }) {
      _appendEyeFrameToTarget(
        target: frameTargetFor(frameColor),
        eyeShape: eyeShape,
        patternRect: patternRect,
        moduleDimension: moduleDimension,
        corner: corner,
        isAlignment: isAlignment,
      );
      final baseBallRect = patternRect.deflate(moduleDimension * 2.0);
      final ballRect = eyeShape.ballScale == 1.0
          ? baseBallRect
          : Rect.fromCenter(
              center: baseBallRect.center,
              width: baseBallRect.width * eyeShape.ballScale,
              height: baseBallRect.height * eyeShape.ballScale,
            );
      _appendEyeBallToTarget(
        target: ballTargetFor(ballColor),
        eyeShape: eyeShape,
        ballRect: ballRect,
        corner: corner,
      );
    }

    for (final pattern in matrix.positionDetectionPatterns) {
      final corner = pattern.corner;
      writeEye(
        patternRect: _patternRect(pattern, moduleDimension, qrBounds.topLeft),
        corner: corner,
        frameColor: eyeShape.cornerFrameColors?[corner] ?? defaultFrameColor,
        ballColor: eyeShape.cornerBallColors?[corner] ?? defaultBallColor,
        isAlignment: false,
      );
    }

    for (final pattern in matrix.alignmentPatterns) {
      final centerModule = matrix.moduleAtOrNull(
        pattern.center.x,
        pattern.center.y,
      );
      if (centerModule == null || !centerModule.isDark) continue;
      writeEye(
        patternRect: _patternRect(pattern, moduleDimension, qrBounds.topLeft),
        corner: PrettyQrFinderPatternCorner.topLeft,
        frameColor: defaultFrameColor,
        ballColor: defaultBallColor,
        isAlignment: true,
      );
    }

    for (final entry in frameTargets.entries) {
      document.addPath(
        pathData: entry.value.pathData,
        color: entry.key,
        brushBounds: qrBounds,
        evenOdd: true,
        textDirection: textDirection,
      );
    }
    for (final entry in ballTargets.entries) {
      document.addPath(
        pathData: entry.value.pathData,
        color: entry.key,
        brushBounds: qrBounds,
        textDirection: textDirection,
      );
    }
  }

  static void _appendEyeFrameToTarget({
    required PrettyQrSvgPathTarget target,
    required PrettyQrEyeShape eyeShape,
    required Rect patternRect,
    required double moduleDimension,
    required PrettyQrFinderPatternCorner corner,
    required bool isAlignment,
  }) {
    final strokeWidth = moduleDimension * eyeShape.frameStrokeScale;
    final innerRect = patternRect.deflate(strokeWidth);

    if (eyeShape.frameShape == PrettyQrEyeFrameShape.dotted) {
      final gridCount = isAlignment
          ? PrettyQrAlignmentPattern.dimension
          : PrettyQrPositionDetectionPattern.dimension;
      final dotRadius = moduleDimension * 0.45 * eyeShape.frameStrokeScale;
      for (int row = 0; row < gridCount; row++) {
        for (int col = 0; col < gridCount; col++) {
          final isBorder = row == 0 ||
              row == gridCount - 1 ||
              col == 0 ||
              col == gridCount - 1;
          if (!isBorder) continue;
          final dotCenter = Offset(
            patternRect.left + (col + 0.5) * moduleDimension,
            patternRect.top + (row + 0.5) * moduleDimension,
          );
          target.addOval(Rect.fromCircle(center: dotCenter, radius: dotRadius));
        }
      }
      return;
    }

    if (eyeShape.frameShape == PrettyQrEyeFrameShape.circle) {
      target
        ..addOval(patternRect)
        ..addOval(innerRect);
      return;
    }

    if (eyeShape.frameShape == PrettyQrEyeFrameShape.chamfered) {
      final outerCut = patternRect.shortestSide * 0.32 * eyeShape.frameRoundFactor;
      final innerCut = math.max(
        0.0,
        outerCut - (2.0 - math.sqrt2) * strokeWidth,
      );
      PrettyQrShapePathUtils.writeChamferedRect(
        target: target,
        rect: patternRect,
        topLeft: outerCut,
        topRight: outerCut,
        bottomRight: outerCut,
        bottomLeft: outerCut,
      );
      PrettyQrShapePathUtils.writeChamferedRect(
        target: target,
        rect: innerRect,
        topLeft: innerCut,
        topRight: innerCut,
        bottomRight: innerCut,
        bottomLeft: innerCut,
      );
      return;
    }

    final maxOuterRadius = patternRect.shortestSide / 2;
    final outerRadius = eyeShape.frameShape == PrettyQrEyeFrameShape.square
        ? 0.0
        : maxOuterRadius * eyeShape.frameRoundFactor;
    final innerRadius = math.max(0.0, outerRadius - strokeWidth);

    final outerBorder = _resolveEyeBorderRadius(
      isLeaf: eyeShape.frameShape == PrettyQrEyeFrameShape.leaf,
      isTeardrop: eyeShape.frameShape == PrettyQrEyeFrameShape.teardrop,
      radiusValue: outerRadius,
      corner: corner,
      symmetry: eyeShape.symmetry,
    );
    final innerBorder = _resolveEyeBorderRadius(
      isLeaf: eyeShape.frameShape == PrettyQrEyeFrameShape.leaf,
      isTeardrop: eyeShape.frameShape == PrettyQrEyeFrameShape.teardrop,
      radiusValue: innerRadius,
      corner: corner,
      symmetry: eyeShape.symmetry,
    );

    target
      ..addRRect(outerBorder.toRRect(patternRect))
      ..addRRect(innerBorder.toRRect(innerRect));
  }

  static void _appendEyeBallToTarget({
    required PrettyQrSvgPathTarget target,
    required PrettyQrEyeShape eyeShape,
    required Rect ballRect,
    required PrettyQrFinderPatternCorner corner,
  }) {
    final halfSide = ballRect.shortestSide / 2.0;
    final center = ballRect.center;

    switch (eyeShape.ballShape) {
      case PrettyQrEyeBallShape.square:
        target.addRect(ballRect);
      case PrettyQrEyeBallShape.circle:
        target.addOval(ballRect);
      case PrettyQrEyeBallShape.rounded:
      case PrettyQrEyeBallShape.squircle:
        target.addRRect(
          RRect.fromRectAndRadius(
            ballRect,
            Radius.circular(halfSide * eyeShape.ballRoundFactor),
          ),
        );
      case PrettyQrEyeBallShape.leaf:
      case PrettyQrEyeBallShape.teardrop:
        final borderRadius = _resolveEyeBorderRadius(
          isLeaf: eyeShape.ballShape == PrettyQrEyeBallShape.leaf,
          isTeardrop: eyeShape.ballShape == PrettyQrEyeBallShape.teardrop,
          radiusValue: halfSide * eyeShape.ballRoundFactor,
          corner: corner,
          symmetry: eyeShape.symmetry,
        );
        target.addRRect(borderRadius.toRRect(ballRect));
      case PrettyQrEyeBallShape.diamond:
        PrettyQrShapePathUtils.writePolygon(
          target: target,
          center: center,
          offsets: PrettyQrShapePathUtils.buildRegularPolygonOffsets(
            sides: 4,
            radius: halfSide,
          ),
          rounding: eyeShape.ballRoundFactor,
        );
      case PrettyQrEyeBallShape.star:
        PrettyQrShapePathUtils.writePolygon(
          target: target,
          center: center,
          offsets: PrettyQrShapePathUtils.buildStarPolygonOffsets(
            points: 4,
            outerRadius: halfSide,
            innerRadiusRatio: 0.42,
          ),
          rounding: eyeShape.ballRoundFactor * 0.5,
        );
      case PrettyQrEyeBallShape.cross:
        PrettyQrShapePathUtils.writePolygon(
          target: target,
          center: center,
          offsets: PrettyQrShapePathUtils.buildCrossPolygonOffsets(
            halfExtent: halfSide,
            thicknessRatio: 0.38,
          ),
          rounding: eyeShape.ballRoundFactor * 0.5,
        );
      case PrettyQrEyeBallShape.hexagon:
        PrettyQrShapePathUtils.writePolygon(
          target: target,
          center: center,
          offsets: PrettyQrShapePathUtils.buildRegularPolygonOffsets(
            sides: 6,
            radius: halfSide,
          ),
          rounding: eyeShape.ballRoundFactor,
        );
    }
  }

  static BorderRadius _resolveEyeBorderRadius({
    required bool isLeaf,
    required bool isTeardrop,
    required double radiusValue,
    required PrettyQrFinderPatternCorner corner,
    required PrettyQrEyeSymmetry symmetry,
  }) {
    final circular = Radius.circular(radiusValue);
    if (isLeaf) {
      final sharpTopLeftBottomRight = switch (symmetry) {
        PrettyQrEyeSymmetry.uniform => true,
        PrettyQrEyeSymmetry.radialOutward =>
          corner == PrettyQrFinderPatternCorner.topLeft,
        PrettyQrEyeSymmetry.radialInward =>
          corner != PrettyQrFinderPatternCorner.topLeft,
      };
      return sharpTopLeftBottomRight
          ? BorderRadius.only(topRight: circular, bottomLeft: circular)
          : BorderRadius.only(topLeft: circular, bottomRight: circular);
    }

    if (isTeardrop) {
      final sharpCorner = switch (symmetry) {
        PrettyQrEyeSymmetry.uniform => PrettyQrFinderPatternCorner.topLeft,
        PrettyQrEyeSymmetry.radialOutward => corner,
        PrettyQrEyeSymmetry.radialInward => switch (corner) {
          PrettyQrFinderPatternCorner.topLeft => null,
          PrettyQrFinderPatternCorner.topRight =>
            PrettyQrFinderPatternCorner.bottomLeft,
          PrettyQrFinderPatternCorner.bottomLeft =>
            PrettyQrFinderPatternCorner.topRight,
        },
      };
      return BorderRadius.only(
        topLeft: sharpCorner == PrettyQrFinderPatternCorner.topLeft
            ? Radius.zero
            : circular,
        topRight: sharpCorner == PrettyQrFinderPatternCorner.topRight
            ? Radius.zero
            : circular,
        bottomLeft: sharpCorner == PrettyQrFinderPatternCorner.bottomLeft
            ? Radius.zero
            : circular,
        bottomRight: sharpCorner == null ? Radius.zero : circular,
      );
    }

    return BorderRadius.all(circular);
  }

  static Rect _patternRect(
    math.Rectangle<int> pattern,
    double moduleDimension,
    Offset origin,
  ) {
    return Rect.fromLTRB(
      pattern.left * moduleDimension,
      pattern.top * moduleDimension,
      (pattern.left + pattern.width + 1) * moduleDimension,
      (pattern.top + pattern.height + 1) * moduleDimension,
    ).shift(origin);
  }

  static Future<void> _writeDecorationImageToSvg({
    required PrettyQrSvgDocument document,
    required PrettyQrDecorationImage decorationImage,
    required Rect targetBounds,
    required ImageConfiguration configuration,
  }) async {
    final pngBytes = await _resolveImageAsPng(
      decorationImage.image,
      configuration,
    );
    if (pngBytes == null) return;

    final imageScale = decorationImage.scale.clamp(0.0, 1.0);
    final imagePadding = (decorationImage.padding * imageScale).resolve(
      configuration.textDirection,
    );
    final resolvedAlignment = decorationImage.alignment.resolve(
      configuration.textDirection,
    );
    final scaledRect = resolvedAlignment.inscribe(
      targetBounds.size * imageScale,
      targetBounds,
    );
    final deflatedRect = imagePadding.deflateRect(scaledRect);
    final clipTarget = PrettyQrSvgPathTarget();

    final clipper = decorationImage.clipper;
    if (clipper is PrettyQrCircleClipper) {
      clipTarget.addOval(deflatedRect);
    } else if (clipper is PrettyQrRoundedRectangleClipper) {
      final radius = clipper.borderRadius.resolve(configuration.textDirection);
      clipTarget.addRRect(radius.toRRect(deflatedRect));
    } else if (clipper is PrettyQrSquircleClipper) {
      final radius = clipper.borderRadius.resolve(configuration.textDirection);
      clipTarget.addRRect(radius.toRRect(deflatedRect));
    } else {
      clipTarget.addRect(deflatedRect);
    }

    document.addEmbeddedPngImage(
      pngBytes: pngBytes,
      destRect: deflatedRect,
      clipPathData: clipTarget.pathData,
      opacity: decorationImage.opacity,
      fit: decorationImage.fit ?? BoxFit.contain,
    );

    final borderSide = decorationImage.borderSide;
    if (borderSide != null &&
        borderSide.style != BorderStyle.none &&
        borderSide.width > 0) {
      document.addPath(
        pathData: clipTarget.pathData,
        color: borderSide.color,
        brushBounds: deflatedRect,
        isStroke: true,
        strokeWidth: borderSide.width,
        roundCap: true,
        textDirection: configuration.textDirection,
      );
    }
  }

  static Future<Uint8List?> _resolveImageAsPng(
    ImageProvider provider,
    ImageConfiguration configuration,
  ) {
    final completer = Completer<Uint8List?>();
    final stream = provider.resolve(configuration);
    late ImageStreamListener listener;

    listener = ImageStreamListener(
      (imageInfo, synchronous) async {
        stream.removeListener(listener);
        try {
          final bytes = await PrettyQrSvgDocument.encodeImageToPng(
            imageInfo.image,
          );
          if (!completer.isCompleted) {
            completer.complete(bytes);
          }
        } catch (_) {
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        } finally {
          imageInfo.dispose();
        }
      },
      onError: (error, stackTrace) {
        stream.removeListener(listener);
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );

    stream.addListener(listener);
    return completer.future;
  }
}
