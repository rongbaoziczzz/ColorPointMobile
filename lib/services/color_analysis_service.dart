import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/color_measurement.dart';

class ColorAnalysisService {
  const ColorAnalysisService();

  static const int calibrationRadius = 20;
  static const double _matlabEpsilon = 2.220446049250313e-16;

  PreparedPhoto prepare(Uint8List bytes) {
    var decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('无法读取这张图片');
    }

    decoded = img.bakeOrientation(decoded);
    final longest = math.max(decoded.width, decoded.height);
    if (longest > 1600) {
      final scale = 1600 / longest;
      decoded = img.copyResize(
        decoded,
        width: (decoded.width * scale).round(),
        height: (decoded.height * scale).round(),
        interpolation: img.Interpolation.linear,
      );
    }

    final point = findColorPoint(decoded);
    final displayBytes = Uint8List.fromList(
      img.encodeJpg(decoded, quality: 92),
    );
    return PreparedPhoto(
      image: decoded,
      displayBytes: displayBytes,
      initialPoint: point,
    );
  }

  SamplePoint findColorPoint(img.Image image) {
    final step = math.max(1, math.max(image.width, image.height) ~/ 280);
    final minX = (image.width * .06).round();
    final maxX = (image.width * .94).round();
    final minY = (image.height * .06).round();
    final maxY = (image.height * .94).round();
    final centerX = image.width / 2;
    final centerY = image.height / 2;
    final diagonal = math.sqrt(
      image.width * image.width + image.height * image.height,
    );

    var bestScore = -double.infinity;
    var best = SamplePoint(image.width ~/ 2, image.height ~/ 2);
    for (var y = minY; y < maxY; y += step) {
      for (var x = minX; x < maxX; x += step) {
        final pixel = image.getPixel(x, y);
        final r = pixel.r.toDouble();
        final g = pixel.g.toDouble();
        final b = pixel.b.toDouble();
        final high = math.max(r, math.max(g, b));
        final low = math.min(r, math.min(g, b));
        final chroma = high - low;
        final brightness = (r + g + b) / 3;
        if (brightness < 18 || brightness > 250) continue;

        final saturation = high == 0 ? 0 : chroma / high;
        final distance = math.sqrt(
          math.pow(x - centerX, 2) + math.pow(y - centerY, 2),
        );
        final centerBias = 1 - (distance / diagonal).clamp(0, 1);
        final score = chroma * .75 + saturation * 75 + centerBias * 12;
        if (score > bestScore) {
          bestScore = score;
          best = SamplePoint(x, y);
        }
      }
    }
    return best;
  }

  ColorFeatures analyze(img.Image image, SamplePoint point) {
    // The calibration images were produced by the original MATLAB workflow:
    // a radius-20 circle inside a 41 x 41 crop, with pixels outside the circle
    // set to black. Keep this sampling geometry identical to the training data.
    const radius = calibrationRadius;
    final red = <double>[];
    final green = <double>[];
    final blue = <double>[];
    final hue = <double>[];
    final saturation = <double>[];
    final intensity = <double>[];
    final labL = <double>[];
    final labA = <double>[];
    final labB = <double>[];

    for (var y = point.y - radius; y <= point.y + radius; y++) {
      for (var x = point.x - radius; x <= point.x + radius; x++) {
        if (x < 0 || y < 0 || x >= image.width || y >= image.height) continue;
        final inCircle = math.pow(x - point.x, 2) + math.pow(y - point.y, 2) <=
            radius * radius;
        final pixel = image.getPixel(x, y);
        final r = inCircle ? pixel.r.toDouble() : 0.0;
        final g = inCircle ? pixel.g.toDouble() : 0.0;
        final b = inCircle ? pixel.b.toDouble() : 0.0;
        final hsi = _rgbToHsi(r, g, b);
        final lab = _rgbToLab(r, g, b);
        red.add(r);
        green.add(g);
        blue.add(b);
        hue.add(hsi.$1);
        saturation.add(hsi.$2);
        intensity.add(hsi.$3);
        labL.add(lab.$1);
        labA.add(lab.$2);
        labB.add(lab.$3);
      }
    }

    if (red.isEmpty) {
      throw const FormatException('选中的区域没有可分析的像素');
    }

    final meanR = _mean(red);
    final meanG = _mean(green);
    final meanB = _mean(blue);
    final stdR = _std(red);
    final stdG = _std(green);
    final stdB = _std(blue);
    final meanH = _mean(hue);
    final meanS = _mean(saturation);
    final meanI = _mean(intensity);
    final stdH = _std(hue);
    final stdS = _std(saturation);
    final stdI = _std(intensity);
    final meanL = _mean(labL);
    final meanA = _mean(labA);
    final meanLabB = _mean(labB);
    final stdL = _std(labL);
    final stdA = _std(labA);
    final stdLabB = _std(labB);

    final values = <double>[
      meanR,
      meanG,
      meanB,
      stdR,
      stdG,
      stdB,
      meanH,
      meanS,
      meanI,
      stdH,
      stdS,
      stdI,
      meanL,
      meanA,
      meanLabB,
      stdL,
      stdA,
      stdLabB,
    ];

    final stability = (1 - (stdR + stdG + stdB) / 360).clamp(0.0, 1.0);
    return ColorFeatures(
      values: values,
      rgb: (
        r: meanR.round().clamp(0, 255),
        g: meanG.round().clamp(0, 255),
        b: meanB.round().clamp(0, 255),
      ),
      hex: _hex(meanR, meanG, meanB),
      stability: stability.toDouble(),
      radius: radius,
      pixelCount: red.length,
    );
  }

  double _mean(List<double> values) =>
      values.reduce((left, right) => left + right) / values.length;

  double _std(List<double> values) {
    if (values.length < 2) return 0;
    final mean = _mean(values);
    final variance = values.fold<double>(
          0,
          (sum, value) => sum + math.pow(value - mean, 2),
        ) /
        (values.length - 1);
    return math.sqrt(variance);
  }

  String _hex(double r, double g, double b) {
    String channel(double value) =>
        value.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${channel(r)}${channel(g)}${channel(b)}'.toUpperCase();
  }

  (double, double, double) _rgbToHsi(double r, double g, double b) {
    final rn = r / 255;
    final gn = g / 255;
    final bn = b / 255;
    final numerator = .5 * ((rn - gn) + (rn - bn));
    final denominator = math.sqrt(math.pow(rn - gn, 2) + (rn - bn) * (gn - bn));
    final theta = math.acos(
      (numerator / (denominator + _matlabEpsilon)).clamp(-1, 1),
    );
    final h = (bn > gn ? 2 * math.pi - theta : theta) / (2 * math.pi);
    final low = math.min(rn, math.min(gn, bn));
    final sum = rn + gn + bn;
    // MATLAB replaces a zero denominator with eps, so black maps to S = 1.
    final s = sum == 0 ? 1.0 : 1 - 3 * low / sum;
    return (h, s.clamp(0, 1).toDouble(), (sum / 3).clamp(0, 1).toDouble());
  }

  (double, double, double) _rgbToLab(double r, double g, double b) {
    double linear(double value) {
      final normalized = value / 255;
      return normalized <= .04045
          ? normalized / 12.92
          : math.pow((normalized + .055) / 1.055, 2.4).toDouble();
    }

    final rl = linear(r);
    final gl = linear(g);
    final bl = linear(b);
    final x = (rl * .4124564 + gl * .3575761 + bl * .1804375) / .95047;
    final y = (rl * .2126729 + gl * .7151522 + bl * .0721750) / 1.0;
    final z = (rl * .0193339 + gl * .1191920 + bl * .9503041) / 1.08883;

    double pivot(double value) => value > .008856
        ? math.pow(value, 1 / 3).toDouble()
        : 7.787 * value + 16 / 116;

    final fx = pivot(x);
    final fy = pivot(y);
    final fz = pivot(z);
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
  }
}
