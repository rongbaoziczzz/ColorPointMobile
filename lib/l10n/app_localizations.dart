import 'package:flutter/material.dart';

class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  bool get isEnglish => locale.languageCode == 'en';

  String get appTitle => isEnglish ? 'Color Quantification' : '颜色定量检测';
  String get modelView => isEnglish ? 'View model' : '查看模型';
  String get switchLanguage => isEnglish ? '切换至中文' : 'Switch to English';
  String get loadingModel => isEnglish ? 'Loading model...' : '正在加载模型…';
  String get localModel => isEnglish ? 'Local model' : '本地模型';
  String get calibrated => isEnglish ? 'Calibrated' : '已标定';
  String get demoModel => isEnglish ? 'Demo model' : '演示模型';
  String get emptyPhotoTitle =>
      isEnglish ? 'Capture or select a photo' : '拍摄或选择一张照片';
  String get emptyPhotoHint => isEnglish
      ? 'Use even lighting and keep the color point near the center'
      : '建议在自然光下，让颜色点位于画面中央';
  String get movePoint =>
      isEnglish ? 'Tap the photo to move the sampling point' : '点击照片移动取色点';
  String get result => isEnglish ? 'Measurement result' : '检测结果';
  String pixelsSampled(int count) =>
      isEnglish ? '$count pixels sampled' : '$count 像素取样';
  String get waitingForSample => isEnglish ? 'Waiting for a sample' : '等待取样';
  String get resultHint => isEnglish
      ? 'Capture a photo to calculate the concentration'
      : '完成拍照后，模型会自动计算结果';
  String get featuresGenerated =>
      isEnglish ? '18 features generated' : '18 维特征已生成';
  String stable(int percent) =>
      isEnglish ? 'Stability $percent%' : '稳定度 $percent%';
  String get capturePhoto => isEnglish ? 'Capture photo' : '拍摄照片';
  String get retakePhoto => isEnglish ? 'Retake photo' : '重新拍摄';
  String get chooseFromGallery => isEnglish ? 'Choose from gallery' : '从相册选择';
  String get close => isEnglish ? 'Close' : '关闭提示';
  String get recentMeasurements => isEnglish ? 'Recent measurements' : '最近记录';
  String get clear => isEnglish ? 'Clear' : '清空';
  String get currentModel => isEnglish ? 'Current model' : '当前模型';
  String get name => isEnglish ? 'Name' : '名称';
  String get version => isEnglish ? 'Version' : '版本';
  String get outputUnit => isEnglish ? 'Output unit' : '输出单位';
  String get inputLabel => isEnglish ? 'Input' : '输入';
  String get inputValue =>
      isEnglish ? 'RGB + HSI + Lab (18 features)' : 'RGB + HSI + Lab，共 18 个特征';
  String get modelUnavailable =>
      isEnglish ? 'Model file unavailable' : '模型文件不可用';
  String get modelNotLoaded => isEnglish ? 'Not loaded' : '未加载';
  String get modelNote => isEnglish
      ? 'Calibrated from 128 samples across 26 concentration levels. Results are limited to the validated range.'
      : '基于128条样本、26个浓度水平完成标定，结果限制在已验证范围内。';
  String get modelLoadError =>
      isEnglish ? 'Unable to load the calibration model.' : '模型文件加载失败。';
  String get photoProcessError =>
      isEnglish ? 'Unable to process this image.' : '图片处理失败。';
  String get sampleError =>
      isEnglish ? 'Unable to sample the selected point.' : '取色失败。';
  String get languageChinese => '中文';
  String get languageEnglish => 'English';

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  static const delegate = _AppLocalizationsDelegate();
  static const supportedLocales = [Locale('zh'), Locale('en')];
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
        (supported) => supported.languageCode == locale.languageCode,
      );

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
