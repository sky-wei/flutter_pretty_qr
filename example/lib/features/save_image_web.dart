import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:web/web.dart' as web;

extension PrettyQrImageExportExtension on QrImage {
  Future<String?> exportAsImage(
    BuildContext context, {
    required int size,
    required PrettyQrDecoration decoration,
  }) async {
    final imageBytes = await toImageAsBytes(
      size: size,
      decoration: decoration,
      configuration: createLocalImageConfiguration(context),
    );
    if (imageBytes == null) return null;

    _downloadBytes(
      bytes: imageBytes.buffer.asUint8List(),
      fileName: 'qr-code.png',
      mimeType: 'image/png',
    );
    return null;
  }

  Future<String?> exportAsSvg(
    BuildContext context, {
    required double size,
    required PrettyQrDecoration decoration,
  }) async {
    final svgContent = await toSvgString(
      size: size,
      decoration: decoration,
      configuration: createLocalImageConfiguration(context),
    );

    _downloadBytes(
      bytes: Uint8List.fromList(utf8.encode(svgContent)),
      fileName: 'qr-code.svg',
      mimeType: 'image/svg+xml;charset=utf-8',
    );
    return null;
  }

  void _downloadBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) {
    final blob = web.Blob(
      <JSAny>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final objectUrl = web.URL.createObjectURL(blob);

    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = objectUrl
      ..style.display = 'none'
      ..download = fileName;

    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(objectUrl);
  }
}
