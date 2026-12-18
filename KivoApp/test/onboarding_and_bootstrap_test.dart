import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/auth/login_view.dart';
import 'package:pesenhub_app/bootstrap/pesenhub_runtime.dart';
import 'package:pesenhub_app/core/plan_entitlement.dart';
import 'package:pesenhub_app/data/local/app_settings_repository.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/onboarding/kivo_intro_screen.dart';
import 'package:pesenhub_app/onboarding/store_setup_screen.dart';
import 'package:pesenhub_app/shell/app_shell.dart';
import 'package:pesenhub_app/theme/app_colors.dart';
import 'package:pesenhub_app/theme/app_theme.dart';
import 'package:pesenhub_app/widgets/locked_feature_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('LockedFeatureBadge & Upgrade Sheet', () {
    testWidgets('renders Pro Lite green badge and Pro amber badge', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Column(
              children: [
                LockedFeatureBadge(requiredTier: PlanTier.proLite),
                LockedFeatureBadge(requiredTier: PlanTier.pro),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Pro Lite'), findsOneWidget);
      expect(find.text('Pro'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNWidgets(2));

      final containers = tester
          .widgetList<Container>(find.byType(Container))
          .where((c) => c.decoration is BoxDecoration)
          .toList();
      expect(
        (containers[0].decoration! as BoxDecoration).color,
        AppColors.accentGreenBg,
      );
      expect(
        (containers[1].decoration! as BoxDecoration).color,
        AppColors.amberBg,
      );
    });

    testWidgets('showUpgradePlanSheet displays tier details and dismisses', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  showUpgradePlanSheet(
                    context,
                    title: 'Sinkronisasi Cloud',
                    requiredTier: PlanTier.proLite,
                    description:
                        'Sinkronkan data transaksi & produk antar perangkat.',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Fitur Paket Pro Lite'), findsOneWidget);
      expect(find.text('Sinkronisasi Cloud'), findsOneWidget);
      expect(
        find.text('Sinkronkan data transaksi & produk antar perangkat.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Mengerti (Tetap di Paket Free)'));
      await tester.pumpAndSettle();

      expect(find.text('Fitur Paket Pro Lite'), findsNothing);
    });
  });

  group('Onboarding Screens', () {
    testWidgets('KivoIntroScreen renders 3 highlight cards and triggers continue', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var continued = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: KivoIntroScreen(onContinue: () => continued = true),
        ),
      );

      expect(find.text('Tentang Kivo'), findsOneWidget);
      expect(find.text('Multi-Kanal & Harga Fleksibel'), findsOneWidget);
      expect(find.text('Support WhatsApp Bot Otomatis'), findsOneWidget);
      expect(find.text('Offline-First & Rekap Keuangan Instan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Lanjutkan'));
      await tester.pump();
      await tester.tap(find.text('Lanjutkan'));
      expect(continued, isTrue);
    });

    testWidgets('StoreSetupScreen submits custom or default Toko Kita without login fields', (
      tester,
    ) async {
      String? submittedName;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StoreSetupScreen(
            onSubmit: (name) => submittedName = name,
          ),
        ),
      );

      expect(find.text('Setup Toko'), findsOneWidget);
      expect(find.text('Nama Toko / Usaha'), findsOneWidget);
      expect(find.textContaining('Password'), findsNothing);
      expect(find.textContaining('Email'), findsNothing);

      await tester.ensureVisible(find.text('Mulai Gunakan Kivo'));
      await tester.tap(find.text('Mulai Gunakan Kivo'));
      await tester.pump();
      expect(submittedName, 'Toko Kita');

      await tester.enterText(find.byType(TextField), 'Kedai Nusantara');
      await tester.ensureVisible(find.text('Mulai Gunakan Kivo'));
      await tester.tap(find.text('Mulai Gunakan Kivo'));
      await tester.pump();
      expect(submittedName, 'Kedai Nusantara');
    });
  });

  group('KivoRuntime Zero-Login Free Bootstrap', () {
    late LocalDatabase localDb;
    late AppSettingsRepository settingsRepo;

    setUp(() {
      localDb = LocalDatabase(
        customPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      settingsRepo = AppSettingsRepository(localDb);
    });

    tearDown(() async {
      await localDb.close();
    });

    Future<void> pumpUntilFound(
      WidgetTester tester,
      Finder finder, {
      int maxAttempts = 40,
    }) async {
      for (var i = 0; i < maxAttempts; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
        if (finder.evaluate().isNotEmpty) return;
      }
    }

    testWidgets(
      'first launch runs Intro -> StoreSetup -> AppShell without login',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: KivoRuntime(
              database: localDb,
              settingsRepository: settingsRepo,
            ),
          ),
        );
        await pumpUntilFound(tester, find.byType(KivoIntroScreen));

        expect(find.byType(LoginView), findsNothing);
        expect(find.byType(KivoIntroScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Lanjutkan'));
        await tester.tap(find.text('Lanjutkan'));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Izin Akses Aplikasi'), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('permission-skip-button')));
        await tester.tap(find.byKey(const Key('permission-skip-button')));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(StoreSetupScreen), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Warung Kivo');
        await tester.ensureVisible(find.text('Mulai Gunakan Kivo'));
        await tester.tap(find.text('Mulai Gunakan Kivo'));
        await pumpUntilFound(tester, find.byType(AppShell));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 450)),
        );
        await tester.pump();

        expect(find.byType(AppShell), findsOneWidget);
        expect(find.byType(LoginView), findsNothing);
        final savedName = await tester.runAsync(
          () => settingsRepo.getOutletName(),
        );
        expect(savedName, 'Warung Kivo');
        await tester.pump(const Duration(seconds: 11));
        await tester.pump(const Duration(seconds: 11));
      },
    );

    testWidgets(
      'subsequent launch with saved outlet_name skips onboarding straight to AppShell',
      (tester) async {
        await tester.runAsync(() async {
          await settingsRepo.setPlanTier(PlanTier.free);
          await settingsRepo.setOutletName('Kopi Kivo');
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: KivoRuntime(
              database: localDb,
              settingsRepository: settingsRepo,
            ),
          ),
        );
        await pumpUntilFound(tester, find.byType(AppShell));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 450)),
        );
        await tester.pump();

        expect(find.byType(KivoIntroScreen), findsNothing);
        expect(find.byType(StoreSetupScreen), findsNothing);
        expect(find.byType(LoginView), findsNothing);
        expect(find.byType(AppShell), findsOneWidget);
        expect(find.textContaining('Kopi Kivo'), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
      },
    );
  });
}
