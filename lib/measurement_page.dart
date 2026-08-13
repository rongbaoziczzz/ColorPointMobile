import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import 'l10n/app_localizations.dart';
import 'models/color_measurement.dart';
import 'services/calibration_model.dart';
import 'services/color_analysis_service.dart';

class MeasurementPage extends StatefulWidget {
  const MeasurementPage({super.key, required this.onLocaleChanged});

  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<MeasurementPage> createState() => _MeasurementPageState();
}

class _MeasurementPageState extends State<MeasurementPage> {
  final _picker = ImagePicker();
  final _analysis = const ColorAnalysisService();
  final _history = <MeasurementRecord>[];

  CalibrationModel? _model;
  PreparedPhoto? _photo;
  SamplePoint? _point;
  ColorFeatures? _features;
  double? _prediction;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      final model = await CalibrationModel.load();
      if (!mounted) return;
      setState(() {
        _model = model;
        if (_features != null) _prediction = model.predict(_features!);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AppLocalizations.of(context).modelLoadError);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 2400,
        maxHeight: 2400,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (file == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      final bytes = await file.readAsBytes();
      final photo = _analysis.prepare(bytes);
      final point = photo.initialPoint;
      final features = _analysis.analyze(photo.image, point);
      final prediction = _model?.predict(features);

      if (!mounted) return;
      setState(() {
        _photo = photo;
        _point = point;
        _features = features;
        _prediction = prediction;
        _busy = false;
      });
      _saveHistory(features, prediction);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppLocalizations.of(context).photoProcessError;
      });
    }
  }

  void _saveHistory(ColorFeatures features, double? prediction) {
    if (prediction == null) return;
    setState(() {
      _history.insert(
        0,
        MeasurementRecord(
          timestamp: DateTime.now(),
          result: prediction,
          unit: _model?.unit ?? '',
          features: features,
        ),
      );
      if (_history.length > 8) _history.removeLast();
    });
  }

  void _selectPoint(Offset localPosition, Size stageSize) {
    final photo = _photo;
    if (photo == null) return;
    final geometry = _ImageGeometry.fit(
      stageSize,
      photo.image.width,
      photo.image.height,
    );
    if (!geometry.destination.contains(localPosition)) return;

    final point = geometry.toPixel(localPosition, photo.image);
    try {
      final features = _analysis.analyze(photo.image, point);
      final prediction = _model?.predict(features);
      setState(() {
        _point = point;
        _features = features;
        _prediction = prediction;
        if (prediction != null && _history.isNotEmpty) {
          _history[0] = MeasurementRecord(
            timestamp: DateTime.now(),
            result: prediction,
            unit: _model?.unit ?? '',
            features: features,
          );
        }
      });
    } catch (_) {
      setState(() => _error = AppLocalizations.of(context).sampleError);
    }
  }

  void _showModelInfo() {
    final model = _model;
    final s = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFFFCFCFA),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.currentModel,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              _InfoLine(
                label: s.name,
                value: model?.displayName(s.isEnglish) ?? s.modelNotLoaded,
              ),
              _InfoLine(label: s.version, value: model?.version ?? '--'),
              _InfoLine(label: s.outputUnit, value: model?.unit ?? '--'),
              _InfoLine(label: s.inputLabel, value: s.inputValue),
              const SizedBox(height: 14),
              Text(
                model?.displayStatus(s.isEnglish) ?? s.modelUnavailable,
                style: const TextStyle(
                  color: Color(0xFF9B4D3C),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.modelNote,
                style: TextStyle(color: Color(0xFF69756D), height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.appTitle),
        actions: [
          IconButton(
            onPressed: _showModelInfo,
            tooltip: s.modelView,
            icon: const Icon(Icons.tune_rounded),
          ),
          PopupMenuButton<String>(
            tooltip: s.switchLanguage,
            icon: const Icon(Icons.language_rounded),
            onSelected: (value) => widget.onLocaleChanged(Locale(value)),
            itemBuilder: (context) => [
              CheckedPopupMenuItem(
                value: 'zh',
                checked: !s.isEnglish,
                child: Text(s.languageChinese),
              ),
              CheckedPopupMenuItem(
                value: 'en',
                checked: s.isEnglish,
                child: Text(s.languageEnglish),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildModelStrip(),
                    const SizedBox(height: 12),
                    _buildPhotoStage(),
                    const SizedBox(height: 12),
                    _buildResultCard(),
                    const SizedBox(height: 14),
                    _buildActions(constraints.maxWidth),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      _buildError(),
                    ],
                    if (_history.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _buildHistory(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModelStrip() {
    final model = _model;
    final s = AppLocalizations.of(context);
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFDDEDE6),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Color(0xFF216B55),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                model?.displayName(s.isEnglish) ?? s.loadingModel,
                style: const TextStyle(
                  color: Color(0xFF18332D),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                model == null ? s.localModel : 'v${model.version}',
                style: const TextStyle(color: Color(0xFF738078), fontSize: 12),
              ),
            ],
          ),
        ),
        if (model != null)
          Chip(
            label: Text(
              s.calibrated,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            avatar: Icon(
              Icons.verified_rounded,
              size: 16,
            ),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            backgroundColor: const Color(0xFFDDEDE6),
            side: BorderSide.none,
          ),
      ],
    );
  }

  Widget _buildPhotoStage() {
    final s = AppLocalizations.of(context);
    final photo = _photo;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 1.18,
        child: photo == null
            ? _buildEmptyStage()
            : LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  final geometry = _ImageGeometry.fit(
                    size,
                    photo.image.width,
                    photo.image.height,
                  );
                  final point = _point;
                  final pointOffset = point == null
                      ? null
                      : geometry.fromPixel(point, photo.image);

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: const Color(0xFFE7ECE8),
                        child: Image.memory(
                          photo.displayBytes,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) =>
                            _selectPoint(details.localPosition, size),
                        child: const SizedBox.expand(),
                      ),
                      if (pointOffset != null)
                        Positioned(
                          left: pointOffset.dx - 22,
                          top: pointOffset.dy - 22,
                          child: IgnorePointer(
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x66000000),
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 27,
                                shadows: [Shadow(blurRadius: 3)],
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xD918332D),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            child: Text(
                              s.movePoint,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _buildEmptyStage() {
    final s = AppLocalizations.of(context);
    return ColoredBox(
      color: const Color(0xFFE7E4DB),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .76),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.add_a_photo_outlined,
              color: Color(0xFF6E786E),
              size: 31,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.emptyPhotoTitle,
            style: TextStyle(
              color: Color(0xFF536056),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.emptyPhotoHint,
            style: TextStyle(color: Color(0xFF7B857D), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final s = AppLocalizations.of(context);
    final features = _features;
    final prediction = _prediction;
    final model = _model;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  s.result,
                  style: TextStyle(
                    color: Color(0xFF18332D),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (features != null)
                  Text(
                    s.pixelsSampled(features.pixelCount),
                    style: const TextStyle(
                      color: Color(0xFF758178),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  prediction == null ? '--' : prediction.toStringAsFixed(2),
                  style: const TextStyle(
                    color: Color(0xFF216B55),
                    fontSize: 36,
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 9),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    model?.unit ?? s.waitingForSample,
                    style: const TextStyle(
                      color: Color(0xFF65736B),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (features == null)
              Text(
                s.resultHint,
                style: TextStyle(color: Color(0xFF768179), fontSize: 13),
              )
            else ...[
              _buildRgbRow(features),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    features.hex,
                    style: const TextStyle(
                      color: Color(0xFF18332D),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.featuresGenerated,
                    style: const TextStyle(
                      color: Color(0xFF78847C),
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    s.stable((features.stability * 100).round()),
                    style: const TextStyle(
                      color: Color(0xFF216B55),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRgbRow(ColorFeatures features) {
    final channels = <({String name, int value, Color color})>[
      (name: 'R', value: features.rgb.r, color: const Color(0xFFE15F55)),
      (name: 'G', value: features.rgb.g, color: const Color(0xFF4BA36D)),
      (name: 'B', value: features.rgb.b, color: const Color(0xFF4C83C1)),
    ];

    return Row(
      children: channels
          .map(
            (channel) => Expanded(
              child: Container(
                margin: EdgeInsets.only(right: channel.name == 'B' ? 0 : 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F4F0),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: channel.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      channel.name,
                      style: const TextStyle(
                        color: Color(0xFF68746B),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${channel.value}',
                      style: const TextStyle(
                        color: Color(0xFF18332D),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildActions(double availableWidth) {
    final s = AppLocalizations.of(context);
    final narrow = availableWidth < 470;
    final camera = FilledButton.icon(
      onPressed: _busy ? null : () => _pickPhoto(ImageSource.camera),
      icon: _busy
          ? const SizedBox(
              width: 19,
              height: 19,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.camera_alt_rounded),
      label: Text(_photo == null ? s.capturePhoto : s.retakePhoto),
    );
    final gallery = OutlinedButton.icon(
      onPressed: _busy ? null : () => _pickPhoto(ImageSource.gallery),
      icon: const Icon(Icons.photo_library_outlined),
      label: Text(s.chooseFromGallery),
    );

    return narrow
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [camera, const SizedBox(height: 9), gallery],
          )
        : Row(
            children: [
              Expanded(child: camera),
              const SizedBox(width: 10),
              Expanded(child: gallery),
            ],
          );
  }

  Widget _buildError() {
    final s = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9E4),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 19,
            color: Color(0xFF9B4D3C),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFF8D4638), height: 1.35),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _error = null),
            icon: const Icon(Icons.close_rounded),
            iconSize: 18,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            color: const Color(0xFF9B4D3C),
            tooltip: s.close,
          ),
        ],
      ),
    );
  }

  Widget _buildHistory() {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              s.recentMeasurements,
              style: TextStyle(
                color: Color(0xFF18332D),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => setState(_history.clear),
              icon: const Icon(Icons.delete_outline_rounded, size: 17),
              label: Text(s.clear),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ..._history.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Card(
              child: ListTile(
                dense: true,
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Color.fromARGB(
                      255,
                      item.features.rgb.r,
                      item.features.rgb.g,
                      item.features.rgb.b,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                title: Text(
                  '${item.result.toStringAsFixed(2)} ${item.unit}',
                  style: const TextStyle(
                    color: Color(0xFF18332D),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  '${item.features.hex}  ·  ${_formatTime(item.timestamp)}',
                  style: const TextStyle(
                    color: Color(0xFF78847C),
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 58,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF758178)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF18332D),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageGeometry {
  const _ImageGeometry({required this.destination, required this.scale});

  final Rect destination;
  final double scale;

  static _ImageGeometry fit(Size box, int imageWidth, int imageHeight) {
    final scale = math.min(box.width / imageWidth, box.height / imageHeight);
    final width = imageWidth * scale;
    final height = imageHeight * scale;
    return _ImageGeometry(
      destination: Rect.fromLTWH(
        (box.width - width) / 2,
        (box.height - height) / 2,
        width,
        height,
      ),
      scale: scale,
    );
  }

  SamplePoint toPixel(Offset offset, img.Image image) {
    final x = ((offset.dx - destination.left) / scale)
        .round()
        .clamp(0, image.width - 1)
        .toInt();
    final y = ((offset.dy - destination.top) / scale)
        .round()
        .clamp(0, image.height - 1)
        .toInt();
    return SamplePoint(x, y);
  }

  Offset fromPixel(SamplePoint point, img.Image image) => Offset(
        destination.left + point.x * scale,
        destination.top + point.y * scale,
      );
}
