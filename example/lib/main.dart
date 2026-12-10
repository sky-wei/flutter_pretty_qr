// ignore_for_file: deprecated_member_use

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

import 'package:pretty_qr_code_example/features/save_image_io.dart'
    if (dart.library.js_interop) 'package:pretty_qr_code_example/features/save_image_web.dart';

void main() {
  runApp(const PrettyQrExampleApp());
}

class PrettyQrExampleApp extends StatelessWidget {
  const PrettyQrExampleApp({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.black,
        ),
      ),
      home: const PrettyQrHomePage(),
    );
  }
}

class PrettyQrHomePage extends StatefulWidget {
  const PrettyQrHomePage({
    super.key,
  });

  @override
  State<PrettyQrHomePage> createState() => _PrettyQrHomePageState();
}

class _PrettyQrHomePageState extends State<PrettyQrHomePage> {
  @protected
  late QrCode qrCode;

  @protected
  late QrImage qrImage;

  @protected
  late PrettyQrDecoration decoration;

  @override
  void initState() {
    super.initState();

    qrCode = QrCode(
      payload: QrPayload.fromString('https://pub.dev/packages/pretty_qr_code'),
      errorCorrectLevel: QrErrorCorrectLevel.high,
    );

    qrImage = QrImage(qrCode);

    decoration = const PrettyQrDecoration(
      shape: PrettyQrSmoothSymbol(
        color: _PrettyQrSettings.kDefaultQrDecorationBrush,
      ),
      image: _PrettyQrSettings.kDefaultQrDecorationImage,
      background: Colors.transparent,
      quietZone: PrettyQrQuietZone.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Pretty QR Code'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 1024,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final safePadding = MediaQuery.of(context).padding;
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (constraints.maxWidth >= 720)
                    Flexible(
                      flex: 3,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: safePadding.left + 24,
                          right: safePadding.right + 24,
                          bottom: 24,
                        ),
                        child: _PrettyQrAnimatedView(
                          qrImage: qrImage,
                          decoration: decoration,
                        ),
                      ),
                    ),
                  Flexible(
                    flex: 2,
                    child: Column(
                      children: [
                        if (constraints.maxWidth < 720)
                          Padding(
                            padding: safePadding.copyWith(
                              top: 0,
                              bottom: 0,
                            ),
                            child: _PrettyQrAnimatedView(
                              qrImage: qrImage,
                              decoration: decoration,
                            ),
                          ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: safePadding.copyWith(top: 0),
                            child: _PrettyQrSettings(
                              qrImage: qrImage,
                              decoration: decoration,
                              onChanged: (value) => setState(() {
                                decoration = value;
                              }),
                              onExportPressed: (size) {
                                return qrImage.exportAsImage(
                                  context,
                                  size: size,
                                  decoration: decoration,
                                );
                              },
                              onExportSvgPressed: (size) {
                                return qrImage.exportAsSvg(
                                  context,
                                  size: size.toDouble(),
                                  decoration: decoration,
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PrettyQrAnimatedView extends StatefulWidget {
  @protected
  final QrImage qrImage;

  @protected
  final PrettyQrDecoration decoration;

  const _PrettyQrAnimatedView({
    required this.qrImage,
    required this.decoration,
  });

  @override
  State<_PrettyQrAnimatedView> createState() => _PrettyQrAnimatedViewState();
}

class _PrettyQrAnimatedViewState extends State<_PrettyQrAnimatedView> {
  @protected
  late PrettyQrDecoration previosDecoration;

  @override
  void initState() {
    super.initState();

    previosDecoration = widget.decoration;
  }

  @override
  void didUpdateWidget(
    covariant _PrettyQrAnimatedView oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (widget.decoration != oldWidget.decoration) {
      previosDecoration = oldWidget.decoration;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TweenAnimationBuilder<PrettyQrDecoration>(
        tween: PrettyQrDecorationTween(
          begin: previosDecoration,
          end: widget.decoration,
        ),
        curve: Curves.ease,
        duration: const Duration(
          milliseconds: 240,
        ),
        builder: (context, decoration, child) {
          return PrettyQrView(
            qrImage: widget.qrImage,
            decoration: decoration,
          );
        },
      ),
    );
  }
}

class _PrettyQrSettings extends StatefulWidget {
  @protected
  final QrImage qrImage;

  @protected
  final PrettyQrDecoration decoration;

  @protected
  final Future<String?> Function(int)? onExportPressed;

  @protected
  final Future<String?> Function(int)? onExportSvgPressed;

  @protected
  final ValueChanged<PrettyQrDecoration>? onChanged;

  @visibleForTesting
  static const kDefaultQrDecorationImage = PrettyQrDecorationImage(
    image: AssetImage('images/flutter.png'),
    padding: EdgeInsets.all(8),
    clipper: PrettyQrFlutterLogoClipper(),
    position: PrettyQrDecorationImagePosition.embedded,
  );

  @visibleForTesting
  static const kDefaultQrDecorationBrush = Color(0xFF74565F);

  const _PrettyQrSettings({
    required this.qrImage,
    required this.decoration,
    this.onChanged,
    this.onExportPressed,
    this.onExportSvgPressed,
  });

  @override
  State<_PrettyQrSettings> createState() => _PrettyQrSettingsState();
}

enum _PrettyQrLogoClipperOption {
  flutterLogo('Flutter Logo'),
  rounded('Rounded'),
  squircle('Squircle'),
  circle('Circle'),
  rectangle('Rectangle');

  final String label;

  const _PrettyQrLogoClipperOption(this.label);

  PrettyQrClipper toClipper() => switch (this) {
        flutterLogo => const PrettyQrFlutterLogoClipper(),
        rounded => const PrettyQrRoundedRectangleClipper(
            borderRadius: BorderRadius.all(Radius.circular(18)),
          ),
        squircle => const PrettyQrSquircleClipper(
            borderRadius: BorderRadius.all(Radius.circular(28)),
          ),
        circle => const PrettyQrCircleClipper(),
        rectangle => const PrettyQrRectangleClipper(),
      };
}

enum _PrettyQrModuleStyle {
  dots('Dots'),
  smooth('Smooth'),
  squares('Squares'),
  barsHorizontal('Bars (Horizontal)'),
  barsVertical('Bars (Vertical)'),
  liquid('Liquid'),
  bevel('Bevel'),
  diamond('Diamond'),
  star('Star'),
  cross('Cross'),
  hexagon('Hexagon'),
  halftone('Halftone'),
  custom('Custom');

  final String label;

  const _PrettyQrModuleStyle(this.label);

  bool get supportsDensity => switch (this) {
        dots ||
        squares ||
        barsHorizontal ||
        barsVertical ||
        diamond ||
        star ||
        cross ||
        hexagon ||
        halftone =>
          true,
        smooth || liquid || bevel || custom => false,
      };
}

enum _PrettyQrShowcasePreset {
  smooth(
    label: 'Classic',
    moduleStyle: _PrettyQrModuleStyle.smooth,
    customEyeEnabled: false,
    eyeFrameShape: PrettyQrEyeFrameShape.rounded,
    eyeBallShape: PrettyQrEyeBallShape.rounded,
    eyeSymmetry: PrettyQrEyeSymmetry.radialOutward,
    eyeRoundFactor: 0.65,
    density: 0.9,
    isRounded: true,
    useAccentEyeColor: false,
    useGradient: false,
  ),
  liquidTeardrop(
    label: 'Liquid Drop',
    moduleStyle: _PrettyQrModuleStyle.liquid,
    customEyeEnabled: true,
    eyeFrameShape: PrettyQrEyeFrameShape.teardrop,
    eyeBallShape: PrettyQrEyeBallShape.teardrop,
    eyeSymmetry: PrettyQrEyeSymmetry.radialInward,
    eyeRoundFactor: 0.85,
    density: 1.0,
    isRounded: true,
    useAccentEyeColor: false,
    useGradient: false,
  ),
  cyberBevel(
    label: 'Cyber Bevel',
    moduleStyle: _PrettyQrModuleStyle.bevel,
    customEyeEnabled: true,
    eyeFrameShape: PrettyQrEyeFrameShape.chamfered,
    eyeBallShape: PrettyQrEyeBallShape.diamond,
    eyeSymmetry: PrettyQrEyeSymmetry.radialOutward,
    eyeRoundFactor: 0.8,
    density: 1.0,
    isRounded: true,
    useAccentEyeColor: true,
    useGradient: false,
  ),
  sparkleLeaf(
    label: 'Sparkle Leaf',
    moduleStyle: _PrettyQrModuleStyle.star,
    customEyeEnabled: true,
    eyeFrameShape: PrettyQrEyeFrameShape.leaf,
    eyeBallShape: PrettyQrEyeBallShape.star,
    eyeSymmetry: PrettyQrEyeSymmetry.radialOutward,
    eyeRoundFactor: 0.8,
    density: 1.0,
    isRounded: true,
    useAccentEyeColor: false,
    useGradient: true,
  ),
  barcodePill(
    label: 'Pill Bars',
    moduleStyle: _PrettyQrModuleStyle.barsHorizontal,
    customEyeEnabled: true,
    eyeFrameShape: PrettyQrEyeFrameShape.squircle,
    eyeBallShape: PrettyQrEyeBallShape.rounded,
    eyeSymmetry: PrettyQrEyeSymmetry.uniform,
    eyeRoundFactor: 0.6,
    density: 0.85,
    isRounded: true,
    useAccentEyeColor: false,
    useGradient: false,
  ),
  honeycombDots(
    label: 'Honeycomb',
    moduleStyle: _PrettyQrModuleStyle.hexagon,
    customEyeEnabled: true,
    eyeFrameShape: PrettyQrEyeFrameShape.dotted,
    eyeBallShape: PrettyQrEyeBallShape.hexagon,
    eyeSymmetry: PrettyQrEyeSymmetry.uniform,
    eyeRoundFactor: 0.4,
    density: 0.92,
    isRounded: true,
    useAccentEyeColor: true,
    useGradient: false,
  );

  final String label;
  final _PrettyQrModuleStyle moduleStyle;
  final bool customEyeEnabled;
  final PrettyQrEyeFrameShape eyeFrameShape;
  final PrettyQrEyeBallShape eyeBallShape;
  final PrettyQrEyeSymmetry eyeSymmetry;
  final double eyeRoundFactor;
  final double density;
  final bool isRounded;
  final bool useAccentEyeColor;
  final bool useGradient;

  const _PrettyQrShowcasePreset({
    required this.label,
    required this.moduleStyle,
    required this.customEyeEnabled,
    required this.eyeFrameShape,
    required this.eyeBallShape,
    required this.eyeSymmetry,
    required this.eyeRoundFactor,
    required this.density,
    required this.isRounded,
    required this.useAccentEyeColor,
    required this.useGradient,
  });
}

enum _PrettyQrForegroundMode {
  cornerBadge(
    label: 'Corner Badge',
    alignment: Alignment.bottomRight,
    scale: 0.22,
    opacity: 1.0,
    blendMode: BlendMode.srcOver,
    coverQuietZone: false,
  ),
  watermark(
    label: 'Watermark',
    alignment: Alignment.center,
    scale: 0.85,
    opacity: 0.28,
    blendMode: BlendMode.srcOver,
    coverQuietZone: true,
  ),
  textureMask(
    label: 'Texture Mask',
    alignment: Alignment.center,
    scale: 1.0,
    opacity: 1.0,
    blendMode: BlendMode.srcIn,
    coverQuietZone: false,
  );

  final String label;
  final Alignment alignment;
  final double scale;
  final double opacity;
  final BlendMode blendMode;
  final bool coverQuietZone;

  const _PrettyQrForegroundMode({
    required this.label,
    required this.alignment,
    required this.scale,
    required this.opacity,
    required this.blendMode,
    required this.coverQuietZone,
  });

  PrettyQrDecorationImage toDecorationImage() {
    return PrettyQrDecorationImage(
      image: const AssetImage('images/flutter.png'),
      alignment: alignment,
      scale: scale,
      opacity: opacity,
      fit: blendMode == BlendMode.srcIn ? BoxFit.cover : BoxFit.contain,
      padding: blendMode == BlendMode.srcIn
          ? EdgeInsets.zero
          : const EdgeInsets.all(6),
      blendMode: blendMode,
      coverQuietZone: coverQuietZone,
    );
  }
}

enum _PrettyQrBackgroundMode {
  softWatermark(
    label: 'Soft Watermark',
    opacity: 0.24,
    backdrop: null,
  ),
  posterBackdrop(
    label: 'Poster + Backdrop',
    opacity: 0.85,
    backdrop: PrettyQrBackdrop(
      color: Color(0xD9FFFFFF),
      functionPatternsOnly: false,
      density: 0.85,
      rounding: 0.6,
    ),
  ),
  posterEyeGuard(
    label: 'Poster + Eye Guard',
    opacity: 0.85,
    backdrop: PrettyQrBackdrop(
      color: Color(0xEBFFFFFF),
      functionPatternsOnly: true,
      rounding: 0.6,
    ),
  );

  final String label;
  final double opacity;
  final PrettyQrBackdrop? backdrop;

  const _PrettyQrBackgroundMode({
    required this.label,
    required this.opacity,
    required this.backdrop,
  });

  PrettyQrDecorationImage toDecorationImage() {
    return PrettyQrDecorationImage(
      image: const AssetImage('images/flutter.png'),
      scale: 1.0,
      opacity: opacity,
      fit: BoxFit.cover,
      coverQuietZone: true,
    );
  }
}

class _PrettyQrSettingsState extends State<_PrettyQrSettings> {
  @protected
  static final kDefaultGradientBrush = PrettyQrBrush.gradient(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.teal[300]!,
        Colors.blue[300]!,
        Colors.pink[300]!,
      ],
    ),
  );

  @protected
  Color brush = _PrettyQrSettings.kDefaultQrDecorationBrush;

  @protected
  _PrettyQrShowcasePreset? activePreset = _PrettyQrShowcasePreset.smooth;

  @protected
  _PrettyQrModuleStyle moduleStyle = _PrettyQrModuleStyle.smooth;

  @protected
  bool isRounded = true;

  @protected
  double moduleDensity = 0.9;

  @protected
  bool customEyeEnabled = false;

  @protected
  bool styleAlignmentPatterns = true;

  @protected
  PrettyQrEyeFrameShape eyeFrameShape = PrettyQrEyeFrameShape.rounded;

  @protected
  PrettyQrEyeBallShape eyeBallShape = PrettyQrEyeBallShape.rounded;

  @protected
  PrettyQrEyeSymmetry eyeSymmetry = PrettyQrEyeSymmetry.radialOutward;

  @protected
  double eyeRoundFactor = 0.65;

  @protected
  bool useAccentEyeColor = false;

  @protected
  bool useTriColorEyes = false;

  @protected
  _PrettyQrLogoClipperOption logoClipper =
      _PrettyQrLogoClipperOption.flutterLogo;

  @protected
  bool logoBorderEnabled = false;

  @protected
  bool frameEnabled = false;

  @protected
  PrettyQrFrameStyle frameStyle = PrettyQrFrameStyle.bannerBottom;

  @protected
  late final TextEditingController frameLabelController;

  @protected
  _PrettyQrForegroundMode foregroundMode = _PrettyQrForegroundMode.cornerBadge;

  @protected
  _PrettyQrBackgroundMode backgroundMode =
      _PrettyQrBackgroundMode.posterBackdrop;

  @protected
  PrettyQrShape? cachedRandomShape;

  @protected
  final random = Random(DateTime.now().microsecondsSinceEpoch);

  @protected
  late final TextEditingController imageSizeEditingController;

  @override
  void initState() {
    super.initState();

    imageSizeEditingController = TextEditingController(
      text: ' 512w',
    );
    frameLabelController = TextEditingController(
      text: 'SCAN ME',
    );
  }

  @protected
  int get imageSize {
    final rawValue = imageSizeEditingController.text;
    return int.parse(rawValue.replaceAll('w', '').replaceAll(' ', ''));
  }

  @protected
  bool? get isRoundedBorders {
    if (moduleStyle == _PrettyQrModuleStyle.dots ||
        moduleStyle == _PrettyQrModuleStyle.custom) {
      return null;
    }
    return isRounded;
  }

  @protected
  String get shapeName => moduleStyle.label;

  @protected
  void showExportPath(String? path) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(path == null ? 'Saved' : 'Saved to $path')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = PrettyQrScannabilityAnalyzer.analyze(
      qrImage: widget.qrImage,
      decoration: widget.decoration,
    );

    return Column(
      children: [
        buildScannabilityBanner(report),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in _PrettyQrShowcasePreset.values)
                  ChoiceChip(
                    label: Text(preset.label),
                    selected: activePreset == preset,
                    onSelected: (_) => applyPreset(preset),
                  ),
              ],
            ),
          ),
        ),
        const Divider(),
        SwitchListTile.adaptive(
          value: widget.decoration.quietZone != PrettyQrQuietZone.zero,
          onChanged: (value) => toggleQuietZone(),
          secondary: const Icon(Icons.border_outer),
          title: const Text('Quiet Zone'),
        ),
        const Divider(),
        LayoutBuilder(
          builder: (context, constraints) {
            return PopupMenuButton<_PrettyQrModuleStyle>(
              onSelected: changeStyle,
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth,
              ),
              initialValue: moduleStyle,
              itemBuilder: (context) {
                return [
                  for (final style in _PrettyQrModuleStyle.values)
                    PopupMenuItem(
                      value: style,
                      child: Text(style.label),
                    ),
                ];
              },
              child: ListTile(
                leading: const Icon(Icons.format_paint_outlined),
                title: const Text('Style'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (moduleStyle == _PrettyQrModuleStyle.custom) ...[
                      OutlinedButton(
                        onPressed: () {
                          changeStyle(_PrettyQrModuleStyle.custom);
                        },
                        child: Row(
                          children: [
                            Text(shapeName),
                            const SizedBox(width: 8),
                            const Icon(Icons.refresh),
                          ],
                        ),
                      ),
                    ] else
                      Text(
                        shapeName,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        if (moduleStyle.supportsDensity)
          ListTile(
            leading: const Icon(Icons.grain_outlined),
            title: const Text('Density'),
            subtitle: Slider(
              min: 0.5,
              max: 1.0,
              divisions: 10,
              value: moduleDensity,
              label: moduleDensity.toStringAsFixed(2),
              onChanged: (value) {
                activePreset = null;
                moduleDensity = value;
                applyShapeUpdate();
              },
            ),
            trailing: Text(
              moduleDensity.toStringAsFixed(2),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        if (moduleStyle != _PrettyQrModuleStyle.custom) ...[
          SwitchListTile.adaptive(
            value: customEyeEnabled,
            onChanged: (value) {
              activePreset = null;
              customEyeEnabled = value;
              applyShapeUpdate();
            },
            secondary: const Icon(Icons.center_focus_strong_outlined),
            title: const Text('Custom Eye'),
          ),
          if (customEyeEnabled) ...[
            buildPopupListTile<PrettyQrEyeFrameShape>(
              icon: Icons.crop_square_outlined,
              title: 'Eye Frame',
              currentValue: eyeFrameShape,
              values: PrettyQrEyeFrameShape.values,
              labelBuilder: (value) => formatEnumName(value.name),
              onSelected: (value) {
                activePreset = null;
                eyeFrameShape = value;
                applyShapeUpdate();
              },
            ),
            buildPopupListTile<PrettyQrEyeBallShape>(
              icon: Icons.adjust_outlined,
              title: 'Eye Ball',
              currentValue: eyeBallShape,
              values: PrettyQrEyeBallShape.values,
              labelBuilder: (value) => formatEnumName(value.name),
              onSelected: (value) {
                activePreset = null;
                eyeBallShape = value;
                applyShapeUpdate();
              },
            ),
            buildPopupListTile<PrettyQrEyeSymmetry>(
              icon: Icons.flip_outlined,
              title: 'Eye Symmetry',
              currentValue: eyeSymmetry,
              values: PrettyQrEyeSymmetry.values,
              labelBuilder: (value) => formatEnumName(value.name),
              onSelected: (value) {
                activePreset = null;
                eyeSymmetry = value;
                applyShapeUpdate();
              },
            ),
            ListTile(
              leading: const Icon(Icons.rounded_corner),
              title: const Text('Eye Rounding'),
              subtitle: Slider(
                min: 0.0,
                max: 1.0,
                divisions: 10,
                value: eyeRoundFactor,
                label: eyeRoundFactor.toStringAsFixed(2),
                onChanged: (value) {
                  activePreset = null;
                  eyeRoundFactor = value;
                  applyShapeUpdate();
                },
              ),
              trailing: Text(
                eyeRoundFactor.toStringAsFixed(2),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            SwitchListTile.adaptive(
              value: styleAlignmentPatterns,
              onChanged: (value) {
                activePreset = null;
                styleAlignmentPatterns = value;
                applyShapeUpdate();
              },
              secondary: const Icon(Icons.grid_on_outlined),
              title: const Text('Style Alignment Patterns'),
            ),
            SwitchListTile.adaptive(
              value: useAccentEyeColor,
              onChanged: (value) {
                activePreset = null;
                useAccentEyeColor = value;
                applyShapeUpdate();
              },
              secondary: const Icon(Icons.palette_outlined),
              title: const Text('Accent Eye Color'),
            ),
            SwitchListTile.adaptive(
              value: useTriColorEyes,
              onChanged: (value) {
                activePreset = null;
                useTriColorEyes = value;
                applyShapeUpdate();
              },
              secondary: const Icon(Icons.colorize_outlined),
              title: const Text('Tri-Color Eyes'),
            ),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              return PopupMenuButton(
                onSelected: toggleColor,
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth,
                ),
                initialValue:
                    brush == _PrettyQrSettings.kDefaultQrDecorationBrush,
                itemBuilder: (context) {
                  return [
                    const PopupMenuItem(
                      value: true,
                      child: Text('Color'),
                    ),
                    const PopupMenuItem(
                      value: false,
                      child: Text('Gradient'),
                    ),
                  ];
                },
                child: ListTile(
                  leading: const Icon(Icons.color_lens_outlined),
                  title: const Text('Brush'),
                  trailing: Text(
                    brush is! PrettyQrGradientBrush ? 'Color' : 'Gradient',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              );
            },
          ),
        ],
        SwitchListTile.adaptive(
          value: widget.decoration.background != Colors.transparent,
          onChanged: (value) => toggleBackground(),
          secondary: const Icon(Icons.format_color_fill),
          title: const Text('Background'),
        ),
        SwitchListTile.adaptive(
          value: widget.decoration.backgroundImage != null,
          onChanged: (value) => toggleBackgroundImage(),
          secondary: const Icon(Icons.wallpaper_outlined),
          title: const Text('Background image'),
        ),
        if (widget.decoration.backgroundImage != null)
          buildPopupListTile<_PrettyQrBackgroundMode>(
            icon: Icons.shield_outlined,
            title: 'Background mode',
            currentValue: backgroundMode,
            values: _PrettyQrBackgroundMode.values,
            labelBuilder: (value) => value.label,
            onSelected: changeBackgroundMode,
          ),
        if (isRoundedBorders != null)
          SwitchListTile.adaptive(
            value: isRoundedBorders ?? true,
            onChanged: isRoundedBorders == null
                ? null
                : (value) => toggleRoundedCorners(),
            secondary: const Icon(Icons.rounded_corner),
            title: const Text('Rounded corners'),
          ),
        const Divider(),
        SwitchListTile.adaptive(
          value: widget.decoration.image != null,
          onChanged: (value) => toggleImage(),
          secondary: Icon(
            widget.decoration.image != null
                ? Icons.image_outlined
                : Icons.hide_image_outlined,
          ),
          title: const Text('Image'),
        ),
        if (widget.decoration.image != null) ...[
          ListTile(
            enabled: widget.decoration.image != null,
            leading: const Icon(Icons.layers_outlined),
            title: const Text('Image position'),
            trailing: PopupMenuButton(
              onSelected: changeImagePosition,
              initialValue: widget.decoration.image?.position,
              itemBuilder: (context) {
                return [
                  const PopupMenuItem(
                    value: PrettyQrDecorationImagePosition.embedded,
                    child: Text('Embedded'),
                  ),
                  const PopupMenuItem(
                    value: PrettyQrDecorationImagePosition.foreground,
                    child: Text('Foreground'),
                  ),
                  const PopupMenuItem(
                    value: PrettyQrDecorationImagePosition.background,
                    child: Text('Background'),
                  ),
                ];
              },
            ),
          ),
          buildPopupListTile<Alignment>(
            icon: Icons.open_with_outlined,
            title: 'Image alignment',
            currentValue:
                widget.decoration.image?.alignment is Alignment
                    ? widget.decoration.image!.alignment as Alignment
                    : Alignment.center,
            values: const [
              Alignment.center,
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ],
            labelBuilder: formatAlignmentName,
            onSelected: changeImageAlignment,
          ),
          buildPopupListTile<_PrettyQrLogoClipperOption>(
            icon: Icons.crop_outlined,
            title: 'Logo clipper',
            currentValue: logoClipper,
            values: _PrettyQrLogoClipperOption.values,
            labelBuilder: (value) => value.label,
            onSelected: changeLogoClipper,
          ),
          SwitchListTile.adaptive(
            value: logoBorderEnabled,
            onChanged: (value) => toggleLogoBorder(),
            secondary: const Icon(Icons.border_all_outlined),
            title: const Text('Logo border'),
          ),
        ],
        SwitchListTile.adaptive(
          value: widget.decoration.foregroundImage != null,
          onChanged: (value) => toggleForegroundImage(),
          secondary: const Icon(Icons.flip_to_front_outlined),
          title: const Text('Foreground overlay'),
        ),
        if (widget.decoration.foregroundImage != null)
          buildPopupListTile<_PrettyQrForegroundMode>(
            icon: Icons.auto_awesome_outlined,
            title: 'Foreground mode',
            currentValue: foregroundMode,
            values: _PrettyQrForegroundMode.values,
            labelBuilder: (value) => value.label,
            onSelected: changeForegroundMode,
          ),
        const Divider(),
        SwitchListTile.adaptive(
          value: frameEnabled,
          onChanged: (value) => toggleFrame(value),
          secondary: const Icon(Icons.filter_frames_outlined),
          title: const Text('Frame & Label'),
        ),
        if (frameEnabled) ...[
          buildPopupListTile<PrettyQrFrameStyle>(
            icon: Icons.style_outlined,
            title: 'Frame style',
            currentValue: frameStyle,
            values: PrettyQrFrameStyle.values,
            labelBuilder: (value) => formatEnumName(value.name),
            onSelected: changeFrameStyle,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: frameLabelController,
              decoration: const InputDecoration(
                labelText: 'Frame label',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => applyFrameUpdate(),
            ),
          ),
        ],
        if (widget.onExportPressed != null) ...[
          const Divider(),
          ListTile(
            leading: const Icon(Icons.save_alt_outlined),
            title: const Text('Export'),
            onTap: () async {
              final path = await widget.onExportPressed?.call(imageSize);
              showExportPath(path);
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onExportSvgPressed != null) ...[
                  OutlinedButton(
                    onPressed: () async {
                      final path = await widget.onExportSvgPressed?.call(
                        imageSize,
                      );
                      showExportPath(path);
                    },
                    child: const Text('SVG'),
                  ),
                  const SizedBox(width: 8),
                ],
                PopupMenuButton(
                  initialValue: imageSize,
                  onSelected: (value) {
                    imageSizeEditingController.text = ' ${value}w';
                    setState(() {});
                  },
                  itemBuilder: (context) {
                    return [
                      const PopupMenuItem(
                        value: 256,
                        child: Text('256w'),
                      ),
                      const PopupMenuItem(
                        value: 512,
                        child: Text('512w'),
                      ),
                      const PopupMenuItem(
                        value: 1024,
                        child: Text('1024w'),
                      ),
                    ];
                  },
                  child: SizedBox(
                    width: 72,
                    height: 36,
                    child: TextField(
                      enabled: false,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                      controller: imageSizeEditingController,
                      decoration: InputDecoration(
                        filled: true,
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                        fillColor: Theme.of(context).colorScheme.surface,
                        disabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @protected
  Widget buildPopupListTile<T>({
    required IconData icon,
    required String title,
    required T currentValue,
    required List<T> values,
    required String Function(T value) labelBuilder,
    required ValueChanged<T> onSelected,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return PopupMenuButton<T>(
          onSelected: onSelected,
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
          ),
          initialValue: currentValue,
          itemBuilder: (context) {
            return [
              for (final value in values)
                PopupMenuItem<T>(
                  value: value,
                  child: Text(labelBuilder(value)),
                ),
            ];
          },
          child: ListTile(
            leading: Icon(icon),
            title: Text(title),
            trailing: Text(
              labelBuilder(currentValue),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        );
      },
    );
  }

  @protected
  void applyPreset(_PrettyQrShowcasePreset preset) {
    activePreset = preset;
    moduleStyle = preset.moduleStyle;
    customEyeEnabled = preset.customEyeEnabled;
    eyeFrameShape = preset.eyeFrameShape;
    eyeBallShape = preset.eyeBallShape;
    eyeSymmetry = preset.eyeSymmetry;
    eyeRoundFactor = preset.eyeRoundFactor;
    moduleDensity = preset.density;
    isRounded = preset.isRounded;
    useAccentEyeColor = preset.useAccentEyeColor;
    brush = preset.useGradient
        ? kDefaultGradientBrush
        : _PrettyQrSettings.kDefaultQrDecorationBrush;
    applyShapeUpdate();
  }

  @protected
  String formatEnumName(String rawName) {
    if (rawName.isEmpty) return rawName;
    return rawName[0].toUpperCase() + rawName.substring(1);
  }

  @protected
  void changeStyle(_PrettyQrModuleStyle style) {
    activePreset = null;
    moduleStyle = style;
    if (style == _PrettyQrModuleStyle.custom) {
      cachedRandomShape = randomShape();
    } else if (style == _PrettyQrModuleStyle.squares) {
      isRounded = true;
    }
    applyShapeUpdate();
  }

  @protected
  void applyShapeUpdate() {
    widget.onChanged?.call(widget.decoration.copyWith(shape: buildShape()));
  }

  @protected
  PrettyQrShape buildShape() {
    if (moduleStyle == _PrettyQrModuleStyle.custom) {
      return cachedRandomShape ??= randomShape();
    }

    final moduleShape = switch (moduleStyle) {
      _PrettyQrModuleStyle.dots => PrettyQrDotsSymbol(
          color: brush,
          density: moduleDensity,
        ),
      _PrettyQrModuleStyle.smooth => PrettyQrSmoothSymbol(
          color: brush,
          roundFactor: isRounded ? 1.0 : 0.0,
        ),
      _PrettyQrModuleStyle.squares => PrettyQrSquaresSymbol(
          color: brush,
          density: moduleDensity,
          rounding: isRounded ? 0.5 : 0.0,
        ),
      _PrettyQrModuleStyle.barsHorizontal => PrettyQrBarsSymbol(
          color: brush,
          axis: Axis.horizontal,
          density: moduleDensity,
          roundFactor: isRounded ? 1.0 : 0.0,
        ),
      _PrettyQrModuleStyle.barsVertical => PrettyQrBarsSymbol(
          color: brush,
          axis: Axis.vertical,
          density: moduleDensity,
          roundFactor: isRounded ? 1.0 : 0.0,
        ),
      _PrettyQrModuleStyle.liquid => PrettyQrLiquidSymbol(
          color: brush,
          roundFactor: isRounded ? 1.0 : 0.0,
        ),
      _PrettyQrModuleStyle.bevel => PrettyQrBevelSymbol(
          color: brush,
          bevelFactor: isRounded ? 0.75 : 0.0,
        ),
      _PrettyQrModuleStyle.diamond => PrettyQrDiamondSymbol(
          color: brush,
          density: moduleDensity,
          rounding: isRounded ? 0.4 : 0.0,
        ),
      _PrettyQrModuleStyle.star => PrettyQrStarSymbol(
          color: brush,
          density: moduleDensity,
          rounding: isRounded ? 0.4 : 0.0,
        ),
      _PrettyQrModuleStyle.cross => PrettyQrCrossSymbol(
          color: brush,
          density: moduleDensity,
          rounding: isRounded ? 0.4 : 0.0,
        ),
      _PrettyQrModuleStyle.hexagon => PrettyQrHexagonSymbol(
          color: brush,
          density: moduleDensity,
          rounding: isRounded ? 0.4 : 0.0,
        ),
      _PrettyQrModuleStyle.halftone => PrettyQrHalftoneSymbol(
          color: brush,
          accentColor: const Color(0xFFD81B60),
          minDensity: (moduleDensity * 0.6).clamp(0.2, 1.0),
          maxDensity: moduleDensity,
          rounding: isRounded ? 1.0 : 0.2,
        ),
      _PrettyQrModuleStyle.custom => randomShape(),
    };

    if (!customEyeEnabled) {
      return moduleShape;
    }

    final eyeShape = PrettyQrEyeShape(
      color: brush,
      frameColor: useAccentEyeColor ? const Color(0xFF8D3B56) : null,
      ballColor: useAccentEyeColor ? const Color(0xFFD81B60) : null,
      cornerFrameColors: useTriColorEyes
          ? const {
              PrettyQrFinderPatternCorner.topLeft: Color(0xFF3949AB),
              PrettyQrFinderPatternCorner.topRight: Color(0xFF00897B),
              PrettyQrFinderPatternCorner.bottomLeft: Color(0xFFD81B60),
            }
          : null,
      cornerBallColors: useTriColorEyes
          ? const {
              PrettyQrFinderPatternCorner.topLeft: Color(0xFF5E35B1),
              PrettyQrFinderPatternCorner.topRight: Color(0xFF00ACC1),
              PrettyQrFinderPatternCorner.bottomLeft: Color(0xFFE53935),
            }
          : null,
      frameShape: eyeFrameShape,
      ballShape: eyeBallShape,
      frameRoundFactor: eyeRoundFactor,
      ballRoundFactor: eyeRoundFactor,
      symmetry: eyeSymmetry,
    );

    return PrettyQrShape.custom(
      moduleShape,
      finderPattern: eyeShape,
      alignmentPatterns: styleAlignmentPatterns ? eyeShape : null,
    );
  }

  @protected
  void toggleColor(bool value) {
    activePreset = null;
    brush = value
        ? _PrettyQrSettings.kDefaultQrDecorationBrush
        : kDefaultGradientBrush;

    applyShapeUpdate();
  }

  @protected
  void toggleQuietZone() {
    widget.onChanged?.call(
      widget.decoration.copyWith(
        quietZone: widget.decoration.quietZone != PrettyQrQuietZone.zero
            ? PrettyQrQuietZone.zero
            : PrettyQrQuietZone.standart,
      ),
    );
  }

  @protected
  void toggleBackground() {
    widget.onChanged?.call(
      widget.decoration.copyWith(
        background: widget.decoration.background != Colors.transparent
            ? Colors.transparent
            : _PrettyQrSettings.kDefaultQrDecorationBrush.withOpacity(0.1),
      ),
    );
  }

  @protected
  void toggleRoundedCorners() {
    activePreset = null;
    isRounded = !isRounded;
    applyShapeUpdate();
  }

  @protected
  Widget buildScannabilityBanner(PrettyQrScannabilityReport report) {
    final (badgeColor, statusText) = switch (report.status) {
      PrettyQrScannabilityStatus.optimal => (
          const Color(0xFF2E7D32),
          'Optimal',
        ),
      PrettyQrScannabilityStatus.caution => (
          const Color(0xFFEF6C00),
          'Caution',
        ),
      PrettyQrScannabilityStatus.risky => (
          const Color(0xFFC62828),
          'Risky',
        ),
    };

    final contrastText = '${report.contrastRatio.toStringAsFixed(1)}:1';
    final occlusionText =
        '${(report.occludedModuleRatio * 100).toStringAsFixed(0)}%';
    final eccText =
        '${(report.errorCorrectionCapacity * 100).toStringAsFixed(0)}%';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: badgeColor.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.qr_code_scanner, size: 16, color: badgeColor),
              const SizedBox(width: 6),
              Text(
                'Scan: $statusText',
                style: TextStyle(
                  color: badgeColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                'Contrast $contrastText · Occ $occlusionText/$eccText',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          if (report.issues.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              report.issues.first.message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: badgeColor,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  @protected
  PrettyQrDecoration rebuildDecoration({
    PrettyQrDecorationImage? image,
    bool updateImage = false,
    PrettyQrDecorationImage? backgroundImage,
    bool updateBackgroundImage = false,
    PrettyQrDecorationImage? foregroundImage,
    bool updateForegroundImage = false,
    PrettyQrBackdrop? backdrop,
    bool updateBackdrop = false,
    PrettyQrFrame? frame,
    bool updateFrame = false,
    Color? background,
  }) {
    return PrettyQrDecoration(
      image: updateImage ? image : widget.decoration.image,
      backgroundImage: updateBackgroundImage
          ? backgroundImage
          : widget.decoration.backgroundImage,
      foregroundImage: updateForegroundImage
          ? foregroundImage
          : widget.decoration.foregroundImage,
      backdrop: updateBackdrop ? backdrop : widget.decoration.backdrop,
      frame: updateFrame ? frame : widget.decoration.frame,
      shape: widget.decoration.shape,
      quietZone: widget.decoration.quietZone,
      background: background ?? widget.decoration.background,
    );
  }

  @protected
  void toggleImage() {
    final nextImage = widget.decoration.image != null
        ? null
        : _PrettyQrSettings.kDefaultQrDecorationImage.copyWith(
            clipper: logoClipper.toClipper(),
            borderSide: logoBorderEnabled
                ? const BorderSide(color: Colors.white, width: 4)
                : null,
          );

    widget.onChanged?.call(
      rebuildDecoration(image: nextImage, updateImage: true),
    );
  }

  @protected
  void toggleBackgroundImage() {
    final enabled = widget.decoration.backgroundImage == null;
    widget.onChanged?.call(
      rebuildDecoration(
        backgroundImage: enabled ? backgroundMode.toDecorationImage() : null,
        updateBackgroundImage: true,
        backdrop: enabled ? backgroundMode.backdrop : null,
        updateBackdrop: true,
        background:
            enabled && widget.decoration.background == Colors.transparent
                ? Colors.white
                : widget.decoration.background,
      ),
    );
  }

  @protected
  void changeBackgroundMode(_PrettyQrBackgroundMode mode) {
    backgroundMode = mode;
    widget.onChanged?.call(
      rebuildDecoration(
        backgroundImage: mode.toDecorationImage(),
        updateBackgroundImage: true,
        backdrop: mode.backdrop,
        updateBackdrop: true,
        background: widget.decoration.background == Colors.transparent
            ? Colors.white
            : widget.decoration.background,
      ),
    );
  }

  @protected
  void changeImagePosition(
    PrettyQrDecorationImagePosition value,
  ) {
    final image = widget.decoration.image?.copyWith(position: value);
    widget.onChanged?.call(widget.decoration.copyWith(image: image));
  }

  @protected
  void changeImageAlignment(Alignment value) {
    final image = widget.decoration.image?.copyWith(alignment: value);
    widget.onChanged?.call(widget.decoration.copyWith(image: image));
  }

  @protected
  void changeLogoClipper(_PrettyQrLogoClipperOption option) {
    logoClipper = option;
    final image = widget.decoration.image?.copyWith(
      clipper: option.toClipper(),
    );
    widget.onChanged?.call(widget.decoration.copyWith(image: image));
  }

  @protected
  void toggleLogoBorder() {
    logoBorderEnabled = !logoBorderEnabled;
    final current = widget.decoration.image;
    if (current == null) return;
    final nextImage = PrettyQrDecorationImage(
      image: current.image,
      scale: current.scale,
      padding: current.padding,
      clipper: current.clipper,
      position: current.position,
      alignment: current.alignment,
      blendMode: current.blendMode,
      coverQuietZone: current.coverQuietZone,
      borderSide: logoBorderEnabled
          ? const BorderSide(color: Colors.white, width: 4)
          : null,
    );
    widget.onChanged?.call(rebuildDecoration(image: nextImage, updateImage: true));
  }

  @protected
  String formatAlignmentName(Alignment alignment) {
    if (alignment == Alignment.topLeft) return 'Top Left';
    if (alignment == Alignment.topRight) return 'Top Right';
    if (alignment == Alignment.bottomLeft) return 'Bottom Left';
    if (alignment == Alignment.bottomRight) return 'Bottom Right';
    return 'Center';
  }

  @protected
  void toggleForegroundImage() {
    final nextForeground = widget.decoration.foregroundImage != null
        ? null
        : foregroundMode.toDecorationImage();

    widget.onChanged?.call(
      rebuildDecoration(
        foregroundImage: nextForeground,
        updateForegroundImage: true,
      ),
    );
  }

  @protected
  void changeForegroundMode(_PrettyQrForegroundMode mode) {
    foregroundMode = mode;
    widget.onChanged?.call(
      widget.decoration.copyWith(
        foregroundImage: mode.toDecorationImage(),
      ),
    );
  }

  @protected
  void toggleFrame(bool enabled) {
    frameEnabled = enabled;
    applyFrameUpdate();
  }

  @protected
  void changeFrameStyle(PrettyQrFrameStyle style) {
    frameStyle = style;
    applyFrameUpdate();
  }

  @protected
  void applyFrameUpdate() {
    final nextFrame = frameEnabled
        ? PrettyQrFrame(
            style: frameStyle,
            label: frameLabelController.text,
            color: brush is PrettyQrGradientBrush
                ? _PrettyQrSettings.kDefaultQrDecorationBrush
                : brush,
          )
        : null;
    widget.onChanged?.call(
      rebuildDecoration(frame: nextFrame, updateFrame: true),
    );
  }

  @protected
  PrettyQrShape randomShape() {
    const colors = [
      Color(0xFF90CAF9),
      Color(0xFFEF9A9A),
      Color(0xFF8C9EFF),
      Color(0xFFB39DDB),
      Color(0xFF9FA8DA),
      Color(0xFF80CBC4),
      Color(0xFFF06292),
      Color(0xFF4DB6AC),
      PrettyQrBrush.gradient(
        gradient: LinearGradient(
          colors: [Color(0xFF90CAF9), Color(0xFF80CBC4)],
        ),
      ),
    ];

    final types = [
      PrettyQrDotsSymbol(
        color: colors[random.nextInt(colors.length)],
        unifiedFinderPattern: random.nextBool(),
        unifiedAlignmentPatterns: random.nextBool(),
      ),
      PrettyQrSmoothSymbol(
        color: colors[random.nextInt(colors.length)],
      ),
      PrettyQrSquaresSymbol(
        color: colors[random.nextInt(colors.length)],
        density: 0.86,
        unifiedFinderPattern: random.nextBool(),
      ),
      PrettyQrBarsSymbol(
        color: colors[random.nextInt(colors.length)],
        axis: random.nextBool() ? Axis.horizontal : Axis.vertical,
      ),
      PrettyQrLiquidSymbol(
        color: colors[random.nextInt(colors.length)],
      ),
      PrettyQrBevelSymbol(
        color: colors[random.nextInt(colors.length)],
      ),
      PrettyQrDiamondSymbol(
        color: colors[random.nextInt(colors.length)],
      ),
      PrettyQrStarSymbol(
        color: colors[random.nextInt(colors.length)],
      ),
      PrettyQrCrossSymbol(
        color: colors[random.nextInt(colors.length)],
      ),
      PrettyQrHexagonSymbol(
        color: colors[random.nextInt(colors.length)],
      ),
      PrettyQrHalftoneSymbol(
        color: colors[random.nextInt(colors.length)],
        accentColor: colors[random.nextInt(colors.length)],
      ),
    ];

    final randomEye = PrettyQrEyeShape(
      color: colors[random.nextInt(colors.length)],
      frameShape: PrettyQrEyeFrameShape
          .values[random.nextInt(PrettyQrEyeFrameShape.values.length)],
      ballShape: PrettyQrEyeBallShape
          .values[random.nextInt(PrettyQrEyeBallShape.values.length)],
      frameRoundFactor: 0.65,
      ballRoundFactor: 0.65,
    );

    return PrettyQrShape.custom(
      types[random.nextInt(types.length)],
      finderPattern: randomEye,
      alignmentPatterns: randomEye,
      timingPatterns: types[random.nextInt(types.length)],
    );
  }

  @override
  void dispose() {
    imageSizeEditingController.dispose();
    frameLabelController.dispose();

    super.dispose();
  }
}

class PrettyQrFlutterLogoClipper implements PrettyQrClipper {
  const PrettyQrFlutterLogoClipper();

  @override
  Path getClip(Size size) {
    final logoPath = Path()
      ..moveTo(0.566, 0.001)
      ..lineTo(0.004, 0.514)
      ..lineTo(0.525, 1.001)
      ..lineTo(0.986, 1.001)
      ..lineTo(0.681, 0.723)
      ..lineTo(0.986, 0.445)
      ..lineTo(0.577, 0.445)
      ..lineTo(0.546, 0.417)
      ..lineTo(1.004, 0.001)
      ..close();

    return logoPath.transform(
      (Matrix4.identity()..scale(size.width, size.height)).storage,
    );
  }
}
