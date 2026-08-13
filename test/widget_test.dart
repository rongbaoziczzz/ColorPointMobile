import 'package:color_point_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the color measurement home screen', (tester) async {
    await tester.pumpWidget(const ColorPointApp());
    await tester.pumpAndSettle();

    expect(find.text('颜色定量检测'), findsOneWidget);
    expect(find.text('拍摄照片'), findsOneWidget);
    expect(find.text('检测结果'), findsOneWidget);
  });

  testWidgets('switches the measurement screen to English', (tester) async {
    await tester.pumpWidget(const ColorPointApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Switch to English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Color Quantification'), findsOneWidget);
    expect(find.text('Measurement result'), findsOneWidget);
    expect(find.text('Capture photo'), findsOneWidget);
  });
}
