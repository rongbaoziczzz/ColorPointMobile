import 'package:color_point_mobile/models/color_measurement.dart';
import 'package:color_point_mobile/services/calibration_model.dart';
import 'package:color_point_mobile/services/color_analysis_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('predicts from all 18 ordered features', () {
    final model = CalibrationModel.fromJson({
      'name': 'test',
      'version': '1',
      'unit': 'u',
      'intercept': 1,
      'coefficients': List<double>.filled(18, 0)..[0] = 2,
      'minimum': 0,
      'maximum': 100,
    });
    final features = ColorFeatures(
      values: [1, ...List<double>.filled(17, 0)],
      rgb: (r: 1, g: 0, b: 0),
      hex: '#010000',
      stability: 1,
      radius: 5,
      pixelCount: 1,
    );

    expect(model.predict(features), 3);
  });

  test('uses the same radius-20 black-mask sampling as MATLAB', () {
    final image = img.Image(width: 100, height: 100);
    img.fill(image, color: img.ColorRgb8(255, 0, 0));

    const service = ColorAnalysisService();
    final features = service.analyze(image, const SamplePoint(50, 50));
    const circlePixels = 1257;
    const cropPixels = 41 * 41;

    expect(features.radius, 20);
    expect(features.pixelCount, cropPixels);
    expect(features.values[0], closeTo(255 * circlePixels / cropPixels, 1e-9));
    expect(features.values[1], 0);
    expect(features.values[6],
        closeTo(.25 * (cropPixels - circlePixels) / cropPixels, 1e-8));
    expect(features.values[7], 1);
  });
}
