import 'package:flutter_test/flutter_test.dart';
import 'package:pesenhub_app/main.dart';
import 'package:pesenhub_app/widgets/kivo_splash_screen.dart';

void main() {
  testWidgets(
    'KivoApp launches in free offline mode without backend configuration',
    (WidgetTester tester) async {
      await tester.pumpWidget(const KivoApp());

      expect(find.textContaining('Backend belum dikonfigurasi'), findsNothing);
      expect(find.byType(KivoSplashScreen), findsOneWidget);
    },
  );
}
