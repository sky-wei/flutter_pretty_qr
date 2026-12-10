// ignore_for_file: avoid-unnecessary-local-late

import 'dart:async';
import 'dart:ui' as ui;
// ignore: unnecessary_import, backward compatibility for flutter 3.0.
import 'dart:typed_data';

import 'package:qr/qr.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_matrix.dart';

import 'package:pretty_qr_code/src/painting/pretty_qr_painter.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration.dart';

import 'package:pretty_qr_code/src/rendering/pretty_qr_painting_context.dart';
import 'package:pretty_qr_code/src/rendering/pretty_qr_render_capabilities.dart';

/// Extensions that apply to QR Image.
extension PrettyQrImageExtension on QrImage {
  /// Returns the QR code as image.
  ///
  /// Notes:
  /// Does not work with nested images on the Web until the stable Flutter 3.7.0
  /// version. See: https://github.com/flutter/flutter/issues/103803.
  Future<ui.Image> toImage({
    required int size,
    PrettyQrDecoration decoration = const PrettyQrDecoration(),
    ImageConfiguration configuration = ImageConfiguration.empty,
  }) {
    PrettyQrDecoration safeDecoration = decoration;
    final hasAnyImage = decoration.image != null ||
        decoration.backgroundImage != null ||
        decoration.foregroundImage != null;
    if (hasAnyImage && !_isNestedImagesSupported) {
      safeDecoration = PrettyQrDecoration(
        shape: decoration.shape,
        backdrop: decoration.backdrop,
        frame: decoration.frame,
        quietZone: decoration.quietZone,
        background: decoration.background,
      );
    }

    final frame = safeDecoration.frame;
    final outputSize = frame?.resolveOuterSize(size.toDouble()) ??
        Size.square(size.toDouble());
    final outerBounds = Offset.zero & outputSize;
    final qrBounds = frame?.resolveLayout(outerBounds).qrRect ?? outerBounds;
    final outputWidth = outputSize.width.round();
    final outputHeight = outputSize.height.round();

    final imageCompleter = Completer<ui.Image>();
    final imageConfiguration = configuration.copyWith(size: outputSize);
    final matrix = PrettyQrMatrix.fromQrImage(this);

    final decorationImages = [
      if (safeDecoration.image != null) safeDecoration.image!,
      if (safeDecoration.backgroundImage != null)
        safeDecoration.backgroundImage!,
      if (safeDecoration.foregroundImage != null)
        safeDecoration.foregroundImage!,
    ];

    late PrettyQrPainter decorationPainter;
    var pendingImages = decorationImages.length;

    void renderFinalImage() {
      final pictureRecorder = ui.PictureRecorder();
      final context = PrettyQrPaintingContext(
        Canvas(pictureRecorder),
        qrBounds,
        matrix: matrix,
        textDirection: configuration.textDirection,
      );
      decorationPainter.paint(
        context,
        imageConfiguration,
        outerBounds: outerBounds,
      );
      final picture = pictureRecorder.endRecording();
      if (!imageCompleter.isCompleted) {
        imageCompleter.complete(picture.toImage(outputWidth, outputHeight));
      }
    }

    try {
      decorationPainter = safeDecoration.createPainter(() {
        if (pendingImages == 0 && !imageCompleter.isCompleted) {
          renderFinalImage();
        }
      });

      final initialRecorder = ui.PictureRecorder();
      final initialContext = PrettyQrPaintingContext(
        Canvas(initialRecorder),
        qrBounds,
        matrix: matrix,
        textDirection: configuration.textDirection,
      );
      decorationPainter.paint(
        initialContext,
        imageConfiguration,
        outerBounds: outerBounds,
      );

      if (decorationImages.isEmpty) {
        final picture = initialRecorder.endRecording();
        imageCompleter.complete(picture.toImage(outputWidth, outputHeight));
      } else {
        initialRecorder.endRecording().dispose();
        for (final decorationImage in decorationImages) {
          final stream = decorationImage.image.resolve(configuration);
          late ImageStreamListener listener;
          listener = ImageStreamListener(
            (imageInfo, synchronous) {
              stream.removeListener(listener);
              imageInfo.dispose();
              pendingImages--;
              if (pendingImages == 0 && !imageCompleter.isCompleted) {
                renderFinalImage();
              }
            },
            onError: (error, stackTrace) {
              stream.removeListener(listener);
              if (!imageCompleter.isCompleted) {
                imageCompleter.completeError(error, stackTrace);
              }
            },
          );
          stream.addListener(listener);
        }
      }
    } catch (error, stackTrace) {
      if (!imageCompleter.isCompleted) {
        imageCompleter.completeError(error, stackTrace);
      }
    }

    return imageCompleter.future.whenComplete(() {
      decorationPainter.dispose();
    });
  }

  /// Returns the QR code image as a list of bytes.
  ///
  /// Notes:
  /// Does not work with nested images on the Web until the stable Flutter 3.7.0
  /// version. See: https://github.com/flutter/flutter/issues/103803.
  Future<ByteData?> toImageAsBytes({
    required int size,
    ui.ImageByteFormat format = ui.ImageByteFormat.png,
    PrettyQrDecoration decoration = const PrettyQrDecoration(),
    ImageConfiguration configuration = ImageConfiguration.empty,
  }) async {
    final image = await toImage(
      size: size,
      decoration: decoration,
      configuration: configuration,
    );
    return image.toByteData(format: format);
  }

  /// Checks if the current platform support `toImage` method.
  @protected
  bool get _isNestedImagesSupported {
    assert(() {
      if (!PrettyQrRenderCapabilities.enableExportNestedImage) {
        FlutterError.reportError(
          FlutterErrorDetails(
            silent: true,
            library: 'pretty qr code',
            context: ErrorDescription('while encoding qr code to image'),
            exception: FlutterError(
              'Image encoding does not work correctly on the web with HTML '
              'renderer and nested images. Try building your application with '
              '"--web-renderer canvaskit" command line option.',
            ),
          ),
        );
      }
      return true;
    }());
    return PrettyQrRenderCapabilities.enableExportNestedImage;
  }
}
