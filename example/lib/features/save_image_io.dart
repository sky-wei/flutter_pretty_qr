import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

extension PrettyQrImageExportExtension on QrImage {
  Future<String?> exportAsImage(
    BuildContext context, {
    required int size,
    required PrettyQrDecoration decoration,
  }) async {
    final configuration = createLocalImageConfiguration(context);
    final docDirectory = Platform.isIOS
        ? await getApplicationDocumentsDirectory()
        : await getExternalStorageDirectory();

    if (docDirectory == null) return null;

    final bytes = await toImageAsBytes(
      size: size,
      decoration: decoration,
      configuration: configuration,
    );

    final file = await File('${docDirectory.path}/qr.png').create();
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    return docDirectory.path;
  }

  Future<String?> exportAsSvg(
    BuildContext context, {
    required double size,
    required PrettyQrDecoration decoration,
  }) async {
    final configuration = createLocalImageConfiguration(context);
    final docDirectory = Platform.isIOS
        ? await getApplicationDocumentsDirectory()
        : await getExternalStorageDirectory();

    if (docDirectory == null) return null;

    final svg = await toSvgString(
      size: size,
      decoration: decoration,
      configuration: configuration,
    );

    final file = await File('${docDirectory.path}/qr.svg').create();
    await file.writeAsString(svg);
    return '${docDirectory.path}/qr.svg';
  }
}
