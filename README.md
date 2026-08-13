# ColorPointMobile / 颜色定量检测

面向 Android 的本地颜色定量科研应用。拍照或选择图片后，应用自动定位高色度区域，用户也可以点击照片重新选择颜色点。应用按照原 MATLAB 标定流程计算 RGB、HSI、Lab 共 18 项特征，并使用 `assets/model.json` 中的 Ridge 模型输出浓度结果，单位为 `ng/mL`。

The app provides a Chinese and English interface. Image analysis and model inference run entirely on the device; no measurement data is uploaded.

## 运行

```text
flutter pub get
flutter run
```

首次打开 Android 工程时，Flutter 或 Android Studio 会在本机生成 `android/local.properties`。该文件包含本机 Flutter/Android SDK 路径，已被 Git 忽略，不应手工提交。

Android 端的“拍摄照片”会调用系统相机，也可以从系统相册选择图片。

## 模型

当前模型使用 128 条主校准记录训练，覆盖 26 个浓度水平，验证范围为 `5-500 ng/mL`。详细数据清理、验证方法与指标见 `MODEL_TRAINING_REPORT.md`。

模型默认输入顺序为：

```text
meanR, meanG, meanB, stdR, stdG, stdB,
meanH, meanS, meanI, stdH, stdS, stdI,
meanLabL, meanLabA, meanLabB, stdLabL, stdLabA, stdLabB
```

注意：拍摄光照、相机白平衡、拍摄距离和样品制备条件会影响颜色特征。本项目适合科研方法验证，不等同于经过计量认证的检测仪器。

## Release 构建

正式发布需要在本机配置 `android/key.properties` 和对应密钥库。它们包含签名凭据，已被 Git 忽略。项目维护者应继续使用同一签名生成后续版本，避免 Android 拒绝覆盖升级。

```text
flutter build apk --release
```
