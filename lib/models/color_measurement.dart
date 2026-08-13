import 'dart:typed_data';

import 'package:image/image.dart' as img;

class SamplePoint {
  const SamplePoint(this.x, this.y);

  final int x;
  final int y;
}

class ColorFeatures {
  const ColorFeatures({
    required this.values,
    required this.rgb,
    required this.hex,
    required this.stability,
    required this.radius,
    required this.pixelCount,
  });

  static const names = <String>[
    'meanR',
    'meanG',
    'meanB',
    'stdR',
    'stdG',
    'stdB',
    'meanH',
    'meanS',
    'meanI',
    'stdH',
    'stdS',
    'stdI',
    'meanLabL',
    'meanLabA',
    'meanLabB',
    'stdLabL',
    'stdLabA',
    'stdLabB',
  ];

  final List<double> values;
  final ({int r, int g, int b}) rgb;
  final String hex;
  final double stability;
  final int radius;
  final int pixelCount;
}

class PreparedPhoto {
  const PreparedPhoto({
    required this.image,
    required this.displayBytes,
    required this.initialPoint,
  });

  final img.Image image;
  final Uint8List displayBytes;
  final SamplePoint initialPoint;
}

class MeasurementRecord {
  const MeasurementRecord({
    required this.timestamp,
    required this.result,
    required this.unit,
    required this.features,
  });

  final DateTime timestamp;
  final double result;
  final String unit;
  final ColorFeatures features;
}
