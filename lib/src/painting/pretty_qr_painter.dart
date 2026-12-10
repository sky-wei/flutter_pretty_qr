import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_matrix.dart';

import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_render_capabilities.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_backdrop.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration_image.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_module_extensions.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_quiet_zone_extension.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_rectangle_extensions.dart';

enum _PrettyQrImageSlot {
  main,
  background,
  foreground,
}

/// A stateful class that can paint a QR code.
///
/// To obtain a painter, call [PrettyQrDecoration.createPainter].
@internal
class PrettyQrPainter {
  /// Callback that is invoked if an asynchronously-loading resource used by the
  /// decoration finishes loading. For example, an image. When this is invoked,
  /// the [paint] method should be called again.
  @nonVirtual
  final VoidCallback onChanged;

  /// What decoration to paint.
  @nonVirtual
  final PrettyQrDecoration decoration;

  /// The QR code clipped matrix cache.
  @protected
  PrettyQrMatrix? _clippedMatrix;

  /// Cached points excluded by an embedded image.
  @protected
  Set<Point>? _excludedPoints;

  /// The painter for a [PrettyQrDecorationImage].
  @protected
  DecorationImagePainter? _decorationImagePainter;

  /// The painter for [PrettyQrDecoration.backgroundImage].
  @protected
  DecorationImagePainter? _backgroundImagePainter;

  /// The painter for [PrettyQrDecoration.foregroundImage].
  @protected
  DecorationImagePainter? _foregroundImagePainter;

  /// Creates a QR code painter.
  PrettyQrPainter({
    required this.onChanged,
    required this.decoration,
  });

  /// Draw the QR code image onto the given canvas.
  @nonVirtual
  void paint(
    PrettyQrPaintingContext context,
    ImageConfiguration configuration, {
    Rect? outerBounds,
  }) {
    final frame = decoration.frame;
    if (frame != null) {
      frame.paintBackground(
        context.canvas,
        outerBounds ?? context.estimatedBounds,
        context.textDirection,
      );
    }

    final background = decoration.background;
    if (background != null) {
      final backgroundBrush = PrettyQrBrush.from(background);
      context.canvas.drawRect(
        context.estimatedBounds,
        backgroundBrush.toPaint(
          context.estimatedBounds,
          textDirection: context.textDirection,
        ),
      );
    }

    final quietZone = decoration.quietZone.resolveWidth(context);
    final shapeBounds = decoration.shape.getBounds(context);
    final image = decoration.image;
    final backgroundImage = decoration.backgroundImage;
    final foregroundImage = decoration.foregroundImage;
    final backdrop = decoration.backdrop;
    final needsForegroundLayer =
        foregroundImage != null && foregroundImage.blendMode != BlendMode.srcOver;

    if (backgroundImage != null) {
      _paintSlotImage(
        context: context,
        decorationImage: backgroundImage,
        quietZone: quietZone,
        shapeBounds: shapeBounds,
        configuration: configuration,
        slot: _PrettyQrImageSlot.background,
      );
    }

    if (image != null &&
        image.position == PrettyQrDecorationImagePosition.background) {
      _paintSlotImage(
        context: context,
        decorationImage: image,
        quietZone: quietZone,
        shapeBounds: shapeBounds,
        configuration: configuration,
        slot: _PrettyQrImageSlot.main,
      );
    }

    if (needsForegroundLayer) {
      context.canvas.saveLayer(context.estimatedBounds, Paint());
    }

    context.canvas.save();
    _applyQuietZoneTransform(context, quietZone);

    final shapeMatrix = image != null &&
            image.position == PrettyQrDecorationImagePosition.embedded
        ? _resolveEmbeddedMatrix(
            context: context,
            image: image,
            shapeBounds: shapeBounds,
            configuration: configuration,
          )
        : context.matrix;

    if (backdrop != null) {
      _paintBackdrop(
        context: context,
        backdrop: backdrop,
      );
    }

    decoration.shape.paint(context.copyWith(matrix: shapeMatrix));
    context.canvas.restore();

    if (!needsForegroundLayer &&
        image != null &&
        (image.position == PrettyQrDecorationImagePosition.embedded ||
            image.position == PrettyQrDecorationImagePosition.foreground)) {
      _paintSlotImage(
        context: context,
        decorationImage: image,
        quietZone: quietZone,
        shapeBounds: shapeBounds,
        configuration: configuration,
        slot: _PrettyQrImageSlot.main,
      );
    }

    if (foregroundImage != null) {
      _paintSlotImage(
        context: context,
        decorationImage: foregroundImage,
        quietZone: quietZone,
        shapeBounds: shapeBounds,
        configuration: configuration,
        slot: _PrettyQrImageSlot.foreground,
      );
    }

    if (needsForegroundLayer) {
      context.canvas.restore();

      if (image != null &&
          (image.position == PrettyQrDecorationImagePosition.embedded ||
              image.position == PrettyQrDecorationImagePosition.foreground)) {
        _paintSlotImage(
          context: context,
          decorationImage: image,
          quietZone: quietZone,
          shapeBounds: shapeBounds,
          configuration: configuration,
          slot: _PrettyQrImageSlot.main,
        );
      }
    }
  }

  @protected
  void _applyQuietZoneTransform(
    PrettyQrPaintingContext context,
    double quietZone,
  ) {
    if (quietZone <= 0) return;
    final origin = context.estimatedBounds.topLeft;
    final scale = 1 - quietZone * 2 / context.boundsDimension;
    context.canvas
      ..translate(origin.dx + quietZone, origin.dy + quietZone)
      ..scale(scale)
      ..translate(-origin.dx, -origin.dy);
  }

  @protected
  PrettyQrMatrix _resolveEmbeddedMatrix({
    required PrettyQrPaintingContext context,
    required PrettyQrDecorationImage image,
    required Rect shapeBounds,
    required ImageConfiguration configuration,
  }) {
    final cached = _clippedMatrix;
    if (cached != null) return cached;

    final layout = _resolveImageLayout(
      decorationImage: image,
      targetBounds: shapeBounds,
      configuration: configuration,
    );

    try {
      final borderMargin = image.borderSide != null &&
              image.borderSide!.style != BorderStyle.none
          ? image.borderSide!.width / 2
          : 0.0;
      return _clippedMatrix = _prepareMatrix(
        context,
        clippedPath: layout.rawClipPath.shift(layout.scaledRect.topLeft),
        extraMargin: borderMargin,
      );
    } on Object catch (error, stackTrace) {
      assert(() {
        FlutterError.reportError(
          FlutterErrorDetails(
            silent: true,
            stack: stackTrace,
            exception: error,
            library: 'pretty qr code',
            context: ErrorDescription('while embedding image into qr code'),
          ),
        );
        return true;
      }());
      return context.matrix;
    }
  }

  @protected
  void _paintBackdrop({
    required PrettyQrPaintingContext context,
    required PrettyQrBackdrop backdrop,
  }) {
    final matrix = context.matrix;
    final dimension = matrix.dimension;
    final moduleDimension = context.moduleDimension;
    final excludedPoints = _excludedPoints;
    final halfModule = moduleDimension / 2;

    final fillPaint = PrettyQrBrush.from(backdrop.color).toPaint(
      context.estimatedBounds,
      textDirection: context.textDirection,
    )..style = PaintingStyle.fill;

    final backdropPath = Path();
    final patternCornerRadius = Radius.circular(
      moduleDimension * clampDouble(backdrop.rounding, 0.0, 1.0),
    );

    for (final pattern in matrix.positionDetectionPatterns) {
      final leftIndex = max(0, pattern.left - 1);
      final topIndex = max(0, pattern.top - 1);
      final rightIndex = min(dimension, pattern.left + 8);
      final bottomIndex = min(dimension, pattern.top + 8);

      final guardRect = Rect.fromLTRB(
        leftIndex * moduleDimension,
        topIndex * moduleDimension,
        rightIndex * moduleDimension,
        bottomIndex * moduleDimension,
      ).shift(context.estimatedBounds.topLeft);

      backdropPath.addRRect(
        RRect.fromRectAndRadius(guardRect, patternCornerRadius),
      );
    }

    for (final pattern in matrix.alignmentPatterns) {
      if (excludedPoints != null && excludedPoints.contains(pattern.center)) {
        continue;
      }
      backdropPath.addRRect(
        RRect.fromRectAndRadius(
          pattern.resolveRect(context),
          patternCornerRadius,
        ),
      );
    }

    if (!backdrop.functionPatternsOnly) {
      final effectiveHalf = clampDouble(
        halfModule * backdrop.density,
        1.0,
        halfModule,
      );
      final inset = halfModule - effectiveHalf;
      final moduleRadius = Radius.circular(effectiveHalf * backdrop.rounding);

      for (final module in matrix) {
        if (module.isDark) continue;
        if (module.isFinderPattern ||
            module.isSeparatorPattern ||
            module.isAlignmentPattern) {
          continue;
        }
        if (excludedPoints != null && excludedPoints.contains(module.position)) {
          continue;
        }

        final moduleRect = module.resolveRect(context).deflate(inset);
        backdropPath.addRRect(
          RRect.fromRectAndRadius(moduleRect, moduleRadius),
        );
      }
    }

    context.canvas.drawPath(backdropPath, fillPaint);
  }

  @protected
  void _paintSlotImage({
    required PrettyQrPaintingContext context,
    required PrettyQrDecorationImage decorationImage,
    required double quietZone,
    required Rect shapeBounds,
    required ImageConfiguration configuration,
    required _PrettyQrImageSlot slot,
  }) {
    if (decorationImage.coverQuietZone) {
      _paintImage(
        context: context,
        decorationImage: decorationImage,
        targetBounds: context.estimatedBounds,
        configuration: configuration,
        slot: slot,
      );
      return;
    }

    context.canvas.save();
    _applyQuietZoneTransform(context, quietZone);
    _paintImage(
      context: context,
      decorationImage: decorationImage,
      targetBounds: shapeBounds,
      configuration: configuration,
      slot: slot,
    );
    context.canvas.restore();
  }

  @protected
  void _paintImage({
    required PrettyQrPaintingContext context,
    required PrettyQrDecorationImage decorationImage,
    required Rect targetBounds,
    required ImageConfiguration configuration,
    required _PrettyQrImageSlot slot,
  }) {
    final layout = _resolveImageLayout(
      decorationImage: decorationImage,
      targetBounds: targetBounds,
      configuration: configuration,
    );

    final painter = switch (slot) {
      _PrettyQrImageSlot.main =>
        _decorationImagePainter ??= decorationImage.createPainter(onChanged),
      _PrettyQrImageSlot.background =>
        _backgroundImagePainter ??= decorationImage.createPainter(onChanged),
      _PrettyQrImageSlot.foreground =>
        _foregroundImagePainter ??= decorationImage.createPainter(onChanged),
    };

    painter.paint(
      context.canvas,
      layout.deflatedRect,
      layout.transformedClipPath,
      configuration.copyWith(size: layout.deflatedRect.size),
      blendMode: decorationImage.blendMode,
    );

    final borderSide = decorationImage.borderSide;
    if (borderSide != null &&
        borderSide.style != BorderStyle.none &&
        borderSide.width > 0) {
      context.canvas.drawPath(
        layout.transformedClipPath,
        borderSide.toPaint()..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @protected
  ({
    Rect scaledRect,
    Rect deflatedRect,
    Path rawClipPath,
    Path transformedClipPath,
  }) _resolveImageLayout({
    required PrettyQrDecorationImage decorationImage,
    required Rect targetBounds,
    required ImageConfiguration configuration,
  }) {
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
    final rawClipPath = decorationImage.clipper.getClip(scaledRect.size);

    final scaleX =
        scaledRect.width > 0 ? deflatedRect.width / scaledRect.width : 1.0;
    final scaleY =
        scaledRect.height > 0 ? deflatedRect.height / scaledRect.height : 1.0;

    final clipTransform = Matrix4.identity()
      ..translateByDouble(
        deflatedRect.topLeft.dx,
        deflatedRect.topLeft.dy,
        0.0,
        1.0,
      )
      ..scaleByDouble(scaleX, scaleY, 1.0, 1.0);

    return (
      scaledRect: scaledRect,
      deflatedRect: deflatedRect,
      rawClipPath: rawClipPath,
      transformedClipPath: rawClipPath.transform(clipTransform.storage),
    );
  }

  @protected
  PrettyQrMatrix _prepareMatrix(
    PrettyQrPaintingContext context, {
    required Path clippedPath,
    double extraMargin = 0.0,
  }) {
    final clipBounds = clippedPath.getBounds().inflate(extraMargin);
    final shapeBounds = decoration.shape.getBounds(context);

    final matrixDimension = context.matrix.dimension;
    final moduleDimension = shapeBounds.longestSide / matrixDimension;
    final clipMatrixBounds = Rectangle(
      ((clipBounds.left - shapeBounds.left) / moduleDimension).floor(),
      ((clipBounds.top - shapeBounds.top) / moduleDimension).floor(),
      (clipBounds.width / moduleDimension).ceil() + 1,
      (clipBounds.height / moduleDimension).ceil() + 1,
    );

    final excludedPoints = <Point>{};
    for (final module in context.matrix) {
      if (!clipMatrixBounds.containsPoint(module)) {
        continue;
      }

      if (PrettyQrRenderCapabilities.enableClippersForNestedImage) {
        final moduleRect = module
            .toRect(moduleDimension, shapeBounds.topLeft)
            .inflate(extraMargin);
        final intersectedModulePath = Path.combine(
          PathOperation.intersect,
          clippedPath,
          Path()..addRect(moduleRect),
        );
        if (intersectedModulePath.getBounds().isEmpty) continue;
      }

      // ignore: avoid-ignoring-return-values, doesn't matter.
      excludedPoints.add(module.position);
    }

    _excludedPoints = excludedPoints;
    return PrettyQrMatrix.masked(
      context.matrix,
      excludePoints: excludedPoints,
    );
  }

  /// Discard any resources being held by the object.
  @mustCallSuper
  void dispose() {
    _clippedMatrix = null;
    _excludedPoints = null;
    _decorationImagePainter?.dispose();
    _decorationImagePainter = null;
    _backgroundImagePainter?.dispose();
    _backgroundImagePainter = null;
    _foregroundImagePainter?.dispose();
    _foregroundImagePainter = null;
  }
}
