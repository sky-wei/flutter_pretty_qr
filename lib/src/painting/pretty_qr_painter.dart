import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_matrix.dart';

import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_render_capabilities.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration_image.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_module_extensions.dart';
import 'package:pretty_qr_code/src/painting/extensions/pretty_qr_quiet_zone_extension.dart';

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

  /// The painter for a [PrettyQrDecorationImage].
  @protected
  DecorationImagePainter? _decorationImagePainter;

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
    ImageConfiguration configuration,
  ) {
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
    final foregroundImage = decoration.foregroundImage;
    final needsForegroundLayer =
        foregroundImage != null && foregroundImage.blendMode != BlendMode.srcOver;

    if (image != null &&
        image.position == PrettyQrDecorationImagePosition.background &&
        image.coverQuietZone) {
      _paintImage(
        context: context,
        decorationImage: image,
        targetBounds: context.estimatedBounds,
        configuration: configuration,
        isForegroundSlot: false,
      );
    }

    if (needsForegroundLayer) {
      context.canvas.saveLayer(context.estimatedBounds, Paint());
    }

    context.canvas.save();
    _applyQuietZoneTransform(context, quietZone);

    if (image == null) {
      decoration.shape.paint(context);
    } else {
      if (image.position == PrettyQrDecorationImagePosition.background &&
          !image.coverQuietZone) {
        _paintImage(
          context: context,
          decorationImage: image,
          targetBounds: shapeBounds,
          configuration: configuration,
          isForegroundSlot: false,
        );
      }

      if (image.position == PrettyQrDecorationImagePosition.foreground) {
        decoration.shape.paint(context);
      }

      if (image.position == PrettyQrDecorationImagePosition.embedded) {
        _paintEmbeddedShape(
          context: context,
          image: image,
          shapeBounds: shapeBounds,
          configuration: configuration,
        );
      } else if (image.position == PrettyQrDecorationImagePosition.background) {
        decoration.shape.paint(context);
      }
    }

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
        isForegroundSlot: false,
      );
    }

    if (foregroundImage != null) {
      _paintSlotImage(
        context: context,
        decorationImage: foregroundImage,
        quietZone: quietZone,
        shapeBounds: shapeBounds,
        configuration: configuration,
        isForegroundSlot: true,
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
          isForegroundSlot: false,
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
    context.canvas.translate(quietZone, quietZone);
    context.canvas.scale(1 - quietZone * 2 / context.boundsDimension);
  }

  @protected
  void _paintEmbeddedShape({
    required PrettyQrPaintingContext context,
    required PrettyQrDecorationImage image,
    required Rect shapeBounds,
    required ImageConfiguration configuration,
  }) {
    final layout = _resolveImageLayout(
      decorationImage: image,
      targetBounds: shapeBounds,
      configuration: configuration,
    );

    try {
      _clippedMatrix ??= _prepareMatrix(
        context,
        clippedPath: layout.rawClipPath.shift(layout.scaledRect.topLeft),
      );
      decoration.shape.paint(context.copyWith(matrix: _clippedMatrix));
    } on Object catch (error, stackTrace) {
      decoration.shape.paint(context);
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
    }
  }

  @protected
  void _paintSlotImage({
    required PrettyQrPaintingContext context,
    required PrettyQrDecorationImage decorationImage,
    required double quietZone,
    required Rect shapeBounds,
    required ImageConfiguration configuration,
    required bool isForegroundSlot,
  }) {
    if (decorationImage.coverQuietZone) {
      _paintImage(
        context: context,
        decorationImage: decorationImage,
        targetBounds: context.estimatedBounds,
        configuration: configuration,
        isForegroundSlot: isForegroundSlot,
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
      isForegroundSlot: isForegroundSlot,
    );
    context.canvas.restore();
  }

  @protected
  void _paintImage({
    required PrettyQrPaintingContext context,
    required PrettyQrDecorationImage decorationImage,
    required Rect targetBounds,
    required ImageConfiguration configuration,
    required bool isForegroundSlot,
  }) {
    final layout = _resolveImageLayout(
      decorationImage: decorationImage,
      targetBounds: targetBounds,
      configuration: configuration,
    );

    final painter = isForegroundSlot
        ? (_foregroundImagePainter ??= decorationImage.createPainter(onChanged))
        : (_decorationImagePainter ??= decorationImage.createPainter(onChanged));

    painter.paint(
      context.canvas,
      layout.deflatedRect,
      layout.transformedClipPath,
      configuration.copyWith(size: layout.deflatedRect.size),
      blendMode: decorationImage.blendMode,
    );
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
  }) {
    final clipBounds = clippedPath.getBounds();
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
        final intersectedModulePath = Path.combine(
          PathOperation.intersect,
          clippedPath,
          Path()..addRect(module.toRect(moduleDimension, shapeBounds.topLeft)),
        );
        if (intersectedModulePath.getBounds().isEmpty) continue;
      }

      // ignore: avoid-ignoring-return-values, doesn't matter.
      excludedPoints.add(module.position);
    }

    return PrettyQrMatrix.masked(
      context.matrix,
      excludePoints: excludedPoints,
    );
  }

  /// Discard any resources being held by the object.
  @mustCallSuper
  void dispose() {
    _clippedMatrix = null;
    _decorationImagePainter?.dispose();
    _decorationImagePainter = null;
    _foregroundImagePainter?.dispose();
    _foregroundImagePainter = null;
  }
}
