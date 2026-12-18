import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pesenhub_app/main.dart';
import 'package:pesenhub_app/theme/app_colors.dart';
import 'package:pesenhub_app/theme/app_theme.dart';
import 'package:pesenhub_app/widgets/brand_logo.dart';
import 'package:pesenhub_app/widgets/kivo_splash_screen.dart';

void main() {
  group('Kivo Brand & Theme System', () {
    test('AppColors and AppTheme use Kivo Electric Blue palette', () {
      expect(AppColors.primary, const Color(0xFF0B5CFF));
      expect(AppColors.primaryBright, const Color(0xFF1366FF));
      expect(AppColors.primaryDark, const Color(0xFF0744C8));
      expect(AppColors.brandNavy, const Color(0xFF051336));
      expect(AppColors.iceBlue, const Color(0xFFEEF4FF));
      expect(AppColors.inputFill, const Color(0xFFF3F6FA));
      expect(AppColors.background, const Color(0xFFF6F8FC));
      expect(AppColors.surface, const Color(0xFFFFFFFF));
      expect(AppColors.surfaceSecondary, const Color(0xFFF9FBFF));
      expect(AppColors.border, const Color(0xFFE2E8F0));
      expect(AppColors.textPrimary, const Color(0xFF0F172A));
      expect(AppColors.textSecondary, const Color(0xFF64748B));
      expect(AppColors.success, const Color(0xFF16A34A));
      expect(AppColors.successBg, const Color(0xFFDCFCE7));
      expect(AppColors.warning, const Color(0xFFF59E0B));
      expect(AppColors.warningBg, const Color(0xFFFEF3C7));
      expect(AppColors.error, const Color(0xFFEF4444));
      expect(AppColors.errorBg, const Color(0xFFFEE2E2));

      final theme = AppTheme.lightTheme;
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.navigationRailTheme.backgroundColor, AppColors.brandNavy);
      expect(theme.navigationRailTheme.indicatorColor, AppColors.iceBlue);
      expect(theme.inputDecorationTheme.fillColor, AppColors.inputFill);
    });

    testWidgets('KivoApp sets MaterialApp title to Kivo.KasirPos', (
      tester,
    ) async {
      await tester.pumpWidget(const KivoApp());
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.title, 'Kivo.KasirPos');
    });

    testWidgets(
      'KivoSplashScreen renders Kivo icon, wordmark, and tagline',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const KivoSplashScreen(),
          ),
        );

        expect(find.text('Business, made simple.'), findsOneWidget);

        final images = tester.widgetList<Image>(find.byType(Image)).toList();
        expect(images.length, 2);
        expect(
          (images[0].image as AssetImage).assetName,
          'assets/images/logo_transparent.png',
        );
        expect(
          (images[1].image as AssetImage).assetName,
          'assets/images/kivo_wordmark.png',
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );

    testWidgets('KivoSplashScreen renders progress indicator and footer', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const KivoSplashScreen(
            showProgress: true,
            footer: Text('Memuat data...'),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat data...'), findsOneWidget);
    });

    testWidgets('BrandLogo renders kivo_icon.png asset', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: BrandLogo(size: 40)),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/kivo_icon.png',
      );
      expect(image.semanticLabel, 'Logo Kivo.KasirPos');
    });
  });
}
