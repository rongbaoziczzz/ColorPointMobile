import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/color_measurement.dart';

class CalibrationModel {
  const CalibrationModel({
    required this.name,
    required this.nameEn,
    required this.version,
    required this.unit,
    required this.status,
    required this.statusEn,
    required this.intercept,
    required this.coefficients,
    required this.minimum,
    required this.maximum,
  });

  final String name;
  final String nameEn;
  final String version;
  final String unit;
  final String status;
  final String statusEn;
  final double intercept;
  final List<double> coefficients;
  final double? minimum;
  final double? maximum;

  String displayName(bool english) => english ? nameEn : name;

  String displayStatus(bool english) => english ? statusEn : status;

  static Future<CalibrationModel> load() async {
    final source = await rootBundle.loadString('assets/model.json');
    return CalibrationModel.fromJson(
      jsonDecode(source) as Map<String, dynamic>,
    );
  }

  factory CalibrationModel.fromJson(Map<String, dynamic> json) {
    final coefficients = (json['coefficients'] as List<dynamic>)
        .map((value) => (value as num).toDouble())
        .toList(growable: false);

    if (coefficients.length != ColorFeatures.names.length) {
      throw const FormatException('模型系数必须与 18 个颜色特征一一对应');
    }

    return CalibrationModel(
      name: json['name'] as String,
      nameEn: json['nameEn'] as String? ?? json['name'] as String,
      version: json['version'] as String,
      unit: json['unit'] as String,
      status: json['status'] as String? ?? '已加载',
      statusEn: json['statusEn'] as String? ?? 'Loaded',
      intercept: (json['intercept'] as num).toDouble(),
      coefficients: coefficients,
      minimum: (json['minimum'] as num?)?.toDouble(),
      maximum: (json['maximum'] as num?)?.toDouble(),
    );
  }

  double predict(ColorFeatures features) {
    var value = intercept;
    for (var index = 0; index < coefficients.length; index++) {
      value += coefficients[index] * features.values[index];
    }
    if (minimum != null && value < minimum!) value = minimum!;
    if (maximum != null && value > maximum!) value = maximum!;
    return value;
  }
}
