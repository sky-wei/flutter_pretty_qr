import 'dart:math' as math;

import 'package:qr/qr.dart';
import 'package:meta/meta.dart';
import 'package:flutter/painting.dart';

import 'package:pretty_qr_code/src/base/pretty_qr_matrix.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_brush.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_quiet_zone.dart';
import 'package:pretty_qr_code/src/painting/pretty_qr_shape.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration.dart';
import 'package:pretty_qr_code/src/painting/decoration/pretty_qr_decoration_image.dart';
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

/// Overall scannability confidence for a styled QR code.
enum PrettyQrScannabilityStatus {
  /// High contrast, safe occlusion, and clear quiet zone.
  optimal,

  /// Readable by most scanners, though visual styling reduces safety margin.
  caution,

  /// High likelihood of scan failure due to low contrast or excess occlusion.
  risky,
}

/// Specific risk category detected by [PrettyQrScannabilityAnalyzer].
enum PrettyQrScannabilityIssueType {
  /// Foreground-to-background contrast ratio is too low.
  lowContrast,

  /// Embedded or foreground image occludes more modules than ECC can recover.
  occlusionExceedsRecovery,

  /// Occluded module ratio is approaching the ECC limit.
  occlusionNearLimit,

  /// Complex background image lacks a protective [PrettyQrBackdrop].
  complexBackgroundWithoutBackdrop,

  /// Quiet zone is zero while a colored or image background is active.
  missingQuietZone,

  /// Module density is below recommended threshold.
  lowDensity,
}

/// A single actionable scannability diagnostic item.
@sealed
@immutable
class PrettyQrScannabilityIssue {
  /// The category of this issue.
  @nonVirtual
  final PrettyQrScannabilityIssueType type;

  /// Human-readable description and mitigation advice.
  @nonVirtual
  final String message;

  /// Whether this issue is critical enough to classify the QR code as risky.
  @nonVirtual
  final bool isCritical;

  /// Creates a scannability diagnostic item.
  @literal
  const PrettyQrScannabilityIssue({
    required this.type,
    required this.message,
    this.isCritical = false,
  });

  @override
  int get hashCode => Object.hash(runtimeType, type, message, isCritical);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PrettyQrScannabilityIssue &&
        other.type == type &&
        other.message == message &&
        other.isCritical == isCritical;
  }
}

/// Result of analyzing a QR code's visual scannability.
@sealed
@immutable
class PrettyQrScannabilityReport {
  /// Overall scannability rating.
  @nonVirtual
  final PrettyQrScannabilityStatus status;

  /// Minimum WCAG 2.1 contrast ratio (`1.0`–`21.0`) between modules and
  /// effective background.
  @nonVirtual
  final double contrastRatio;

  /// Fraction (`0.0`–`1.0`) of encoding region modules covered by embedded or
  /// opaque foreground images.
  @nonVirtual
  final double occludedModuleRatio;

  /// Error-correction recovery capacity (`0.07`, `0.15`, `0.25`, or `0.30`).
  @nonVirtual
  final double errorCorrectionCapacity;

  /// Detected issues and recommendations.
  @nonVirtual
  final List<PrettyQrScannabilityIssue> issues;

  /// Creates a scannability report.
  @literal
  const PrettyQrScannabilityReport({
    required this.status,
    required this.contrastRatio,
    required this.occludedModuleRatio,
    required this.errorCorrectionCapacity,
    required this.issues,
  });

  /// Returns `true` when [status] is not [PrettyQrScannabilityStatus.risky].
  bool get isScannable => status != PrettyQrScannabilityStatus.risky;
}

/// Analyzes contrast, error-correction occlusion, and background protection for
/// a [QrImage] and [PrettyQrDecoration].
@sealed
abstract final class PrettyQrScannabilityAnalyzer {
  /// Analyzes [qrImage] rendered with [decoration] and returns a
  /// [PrettyQrScannabilityReport].
  static PrettyQrScannabilityReport analyze({
    required QrImage qrImage,
    required PrettyQrDecoration decoration,
  }) {
    final matrix = PrettyQrMatrix.fromQrImage(qrImage);
    final issues = <PrettyQrScannabilityIssue>[];

    final contrastRatio = _computeContrastRatio(decoration);
    if (contrastRatio < 2.5) {
      issues.add(
        PrettyQrScannabilityIssue(
          type: PrettyQrScannabilityIssueType.lowContrast,
          message:
              'Contrast ratio (${contrastRatio.toStringAsFixed(1)}:1) is too low; darken modules or lighten background.',
          isCritical: true,
        ),
      );
    } else if (contrastRatio < 4.5) {
      issues.add(
        PrettyQrScannabilityIssue(
          type: PrettyQrScannabilityIssueType.lowContrast,
          message:
              'Moderate contrast (${contrastRatio.toStringAsFixed(1)}:1); increasing contrast improves reliability.',
        ),
      );
    }

    final capacity = qrImage.errorCorrectLevel.recoveryRate / 100.0;
    final occludedRatio = _computeOccludedRatio(matrix, decoration);
    if (occludedRatio > capacity) {
      issues.add(
        PrettyQrScannabilityIssue(
          type: PrettyQrScannabilityIssueType.occlusionExceedsRecovery,
          message:
              'Image covers ${(occludedRatio * 100).toStringAsFixed(0)}% of data modules, exceeding ${(capacity * 100).toStringAsFixed(0)}% ECC limit.',
          isCritical: true,
        ),
      );
    } else if (occludedRatio > capacity * 0.75 && occludedRatio > 0.0) {
      issues.add(
        PrettyQrScannabilityIssue(
          type: PrettyQrScannabilityIssueType.occlusionNearLimit,
          message:
              'Image occlusion (${(occludedRatio * 100).toStringAsFixed(0)}%) is near the ${(capacity * 100).toStringAsFixed(0)}% ECC limit.',
        ),
      );
    }

    final backgroundImage = decoration.backgroundImage;
    if (backgroundImage != null &&
        backgroundImage.opacity > 0.35 &&
        decoration.backdrop == null) {
      issues.add(
        const PrettyQrScannabilityIssue(
          type:
              PrettyQrScannabilityIssueType.complexBackgroundWithoutBackdrop,
          message:
              'High-opacity background image without a PrettyQrBackdrop may reduce scan reliability.',
        ),
      );
    }

    final quietZoneValue = _resolveQuietZoneValue(decoration.quietZone);
    final hasNonWhiteBackground = decoration.backgroundImage != null ||
        (decoration.background != null &&
            decoration.background != const Color(0xFFFFFFFF) &&
            decoration.background != const Color(0x00000000));
    if (quietZoneValue <= 0 && hasNonWhiteBackground) {
      issues.add(
        const PrettyQrScannabilityIssue(
          type: PrettyQrScannabilityIssueType.missingQuietZone,
          message:
              'Adding a QuietZone helps scanners isolate the QR code from busy or tinted backgrounds.',
        ),
      );
    }

    final minDensity = _extractMinimumDensity(decoration.shape);
    if (minDensity != null && minDensity < 0.55) {
      issues.add(
        PrettyQrScannabilityIssue(
          type: PrettyQrScannabilityIssueType.lowDensity,
          message:
              'Module density (${minDensity.toStringAsFixed(2)}) is low; consider >= 0.60 for reliable scanning.',
        ),
      );
    }

    final hasCritical = issues.any((issue) => issue.isCritical);
    final status = hasCritical
        ? PrettyQrScannabilityStatus.risky
        : (issues.isNotEmpty
            ? PrettyQrScannabilityStatus.caution
            : PrettyQrScannabilityStatus.optimal);

    return PrettyQrScannabilityReport(
      status: status,
      contrastRatio: contrastRatio,
      occludedModuleRatio: occludedRatio,
      errorCorrectionCapacity: capacity,
      issues: List.unmodifiable(issues),
    );
  }

  static double _resolveQuietZoneValue(PrettyQrQuietZone? quietZone) {
    if (quietZone is PrettyQrPixelsQuietZone) return quietZone.value;
    if (quietZone is PrettyQrModulesQuietZone) return quietZone.value;
    return 0.0;
  }

  static double _computeContrastRatio(PrettyQrDecoration decoration) {
    const fallbackWhite = Color(0xFFFFFFFF);
    var effectiveBackground = fallbackWhite;

    final background = decoration.background;
    if (background != null) {
      effectiveBackground = _extractRepresentativeBackgroundColor(
        background,
        fallbackWhite,
      );
    }

    final backdrop = decoration.backdrop;
    if (backdrop != null) {
      effectiveBackground = _extractRepresentativeBackgroundColor(
        backdrop.color,
        effectiveBackground,
      );
    }

    final bgLuminance = _relativeLuminance(effectiveBackground);
    final foregroundColors = _extractForegroundColors(decoration.shape);
    if (foregroundColors.isEmpty) {
      return _wcagRatio(0.0, bgLuminance);
    }

    var minRatio = 21.0;
    for (final fgColor in foregroundColors) {
      final blended = Color.alphaBlend(fgColor, effectiveBackground);
      final fgLuminance = _relativeLuminance(blended);
      minRatio = math.min(minRatio, _wcagRatio(fgLuminance, bgLuminance));
    }
    return minRatio;
  }

  static Color _extractRepresentativeBackgroundColor(
    Color color,
    Color base,
  ) {
    if (color is PrettyQrGradientBrush && color.gradient.colors.isNotEmpty) {
      return Color.alphaBlend(color.gradient.colors.first, base);
    }
    if (color is PrettyQrImageBrush) {
      return base;
    }
    return Color.alphaBlend(color, base);
  }

  static List<Color> _extractForegroundColors(PrettyQrShape shape) {
    final collected = <Color>[];
    void addColor(Color? candidate) {
      if (candidate == null) return;
      if (candidate is PrettyQrGradientBrush) {
        collected.addAll(candidate.gradient.colors);
      } else if (candidate is! PrettyQrImageBrush) {
        collected.add(candidate);
      }
    }

    void collectShape(PrettyQrShape target) {
      if (target is PrettyQrCustomShape) {
        collectShape(target.shape);
        if (target.finderPattern != null) collectShape(target.finderPattern!);
        return;
      }
      if (target is PrettyQrSquaresSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrDotsSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrSmoothSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrBarsSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrLiquidSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrBevelSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrDiamondSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrStarSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrCrossSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrHexagonSymbol) {
        addColor(target.color);
      } else if (target is PrettyQrHalftoneSymbol) {
        addColor(target.color);
        addColor(target.accentColor);
      } else if (target is PrettyQrEyeShape) {
        addColor(target.frameColor ?? target.color);
        addColor(target.ballColor ?? target.color);
        if (target.cornerFrameColors != null) {
          for (final item in target.cornerFrameColors!.values) {
            addColor(item);
          }
        }
        if (target.cornerBallColors != null) {
          for (final item in target.cornerBallColors!.values) {
            addColor(item);
          }
        }
        // ignore: deprecated_member_use_from_same_package, support legacy shape.
      } else if (target is PrettyQrRoundedSymbol) {
        addColor(target.color);
      }
    }

    collectShape(shape);
    return collected;
  }

  static double _relativeLuminance(Color color) {
    double linearize(double channel) {
      return channel <= 0.03928
          ? channel / 12.92
          : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    }

    final red = linearize(color.r);
    final green = linearize(color.g);
    final blue = linearize(color.b);
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
  }

  static double _wcagRatio(double firstLuminance, double secondLuminance) {
    final lighter = math.max(firstLuminance, secondLuminance);
    final darker = math.min(firstLuminance, secondLuminance);
    return (lighter + 0.05) / (darker + 0.05);
  }

  static double _computeOccludedRatio(
    PrettyQrMatrix matrix,
    PrettyQrDecoration decoration,
  ) {
    final occluders = <Rect>[];

    void addOccluder(PrettyQrDecorationImage? item) {
      if (item == null || item.scale <= 0) return;
      final resolvedAlignment = item.alignment.resolve(null);
      final normalizedRect = resolvedAlignment.inscribe(
        Size.square(item.scale.clamp(0.0, 1.0)),
        const Rect.fromLTWH(0, 0, 1, 1),
      );
      occluders.add(normalizedRect);
    }

    final mainImage = decoration.image;
    if (mainImage != null &&
        (mainImage.position == PrettyQrDecorationImagePosition.embedded ||
            (mainImage.position == PrettyQrDecorationImagePosition.foreground &&
                mainImage.opacity >= 0.45))) {
      addOccluder(mainImage);
    }

    final foreground = decoration.foregroundImage;
    if (foreground != null &&
        foreground.blendMode == BlendMode.srcOver &&
        foreground.opacity >= 0.45) {
      addOccluder(foreground);
    }

    if (occluders.isEmpty) return 0.0;

    final dimension = matrix.dimension.toDouble();
    var totalEncoding = 0;
    var occludedEncoding = 0;

    for (final module in matrix) {
      if (!module.isEncodingRegion) continue;
      totalEncoding++;

      final centerX = (module.x + 0.5) / dimension;
      final centerY = (module.y + 0.5) / dimension;
      final centerOffset = Offset(centerX, centerY);

      for (final rect in occluders) {
        if (rect.contains(centerOffset)) {
          occludedEncoding++;
          break;
        }
      }
    }

    if (totalEncoding == 0) return 0.0;
    return occludedEncoding / totalEncoding;
  }

  static double? _extractMinimumDensity(PrettyQrShape shape) {
    if (shape is PrettyQrCustomShape) {
      return _extractMinimumDensity(shape.shape);
    }
    if (shape is PrettyQrSquaresSymbol) return shape.density;
    if (shape is PrettyQrDotsSymbol) return shape.density;
    if (shape is PrettyQrBarsSymbol) return shape.density;
    if (shape is PrettyQrDiamondSymbol) return shape.density;
    if (shape is PrettyQrStarSymbol) return shape.density;
    if (shape is PrettyQrCrossSymbol) return shape.density;
    if (shape is PrettyQrHexagonSymbol) return shape.density;
    if (shape is PrettyQrHalftoneSymbol) return shape.minDensity;
    return null;
  }
}
