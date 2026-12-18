import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/core/plan_entitlement.dart';
import 'package:pesenhub_app/data/local/app_settings_repository.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/data/local/topping_local_repository.dart';
import 'package:pesenhub_app/onboarding/product_tour_overlay.dart';
import 'package:pesenhub_app/onboarding/store_setup_screen.dart';
import 'package:pesenhub_app/pos/models/buffet_selection.dart';
import 'package:pesenhub_app/pos/widgets/buffet_builder_sheet.dart';
import 'package:pesenhub_app/settings/widgets/store_settings_card.dart';
import 'package:pesenhub_app/shell/app_shell.dart';
import 'package:pesenhub_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
  });

  group('TASK-015 Flexible Prasmanan, Business Preset & Product Tour', () {
    late LocalDatabase localDb;
    late AppSettingsRepository settingsRepo;
    late ToppingLocalRepository toppingRepo;

    setUp(() async {
      localDb = LocalDatabase(
        customPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfiNoIsolate,
      );
      await localDb.database;
      settingsRepo = AppSettingsRepository(localDb);
      toppingRepo = ToppingLocalRepository(localDb);
    });

    tearDown(() async {
      await localDb.close();
    });

    testWidgets(
        'BuffetBuilderSheet hides broth/spicy dropdowns when disabled and supports custom broth options',
        (tester) async {
      final toppings = await toppingRepo.ensureDefaultToppings();
      BuffetSelection? captured;

      // 1. Both disabled
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: BuffetBuilderSheet(
              toppings: toppings,
              showSpicyLevel: false,
              showBrothType: false,
              onAdded: (s) => captured = s,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('buffet-spicy-dropdown')), findsNothing);
      expect(find.byKey(const Key('buffet-broth-dropdown')), findsNothing);

      // 2. Custom broth enabled, spicy disabled
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: BuffetBuilderSheet(
              toppings: toppings,
              showSpicyLevel: false,
              showBrothType: true,
              brothOptions: const ['Kuah Tomyam', 'Kuah Kaldu'],
              onAdded: (s) => captured = s,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('buffet-spicy-dropdown')), findsNothing);
      expect(find.byKey(const Key('buffet-broth-dropdown')), findsOneWidget);

      final plusBakso = find.byKey(const Key('buffet-topping-plus-top-bakso'));
      await tester.scrollUntilVisible(
        plusBakso,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(plusBakso);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('buffet-add-to-cart-button')));
      await tester.pumpAndSettle();

      expect(captured, isNotNull);
      expect(captured!.spicyLevel, isNull);
      expect(captured!.brothType, 'Kuah Tomyam');
    });

    testWidgets(
        'StoreSettingsCard manages broth/spicy toggles and custom broth options',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StoreSettingsCard(
                settingsRepository: settingsRepo,
                initialStockTrackingEnabled: true,
                initialModifiersEnabled: false,
                initialKdsModeEnabled: false,
                initialBuffetPrasmananEnabled: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('toggle_buffet_broth')), findsOneWidget);
      expect(find.byKey(const Key('toggle_buffet_spicy')), findsOneWidget);

      await tester.tap(find.byKey(const Key('add-broth-option-chip')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('add-broth-input')),
        'Kuah Tomyam',
      );
      await tester.tap(find.byKey(const Key('add-broth-confirm')));
      await tester.pumpAndSettle();

      final savedOptions = await settingsRepo.getBuffetBrothOptions();
      expect(savedOptions, contains('Kuah Tomyam'));

      await tester.tap(find.byKey(const Key('toggle_buffet_broth')));
      await tester.pumpAndSettle();
      expect(await settingsRepo.getBuffetBrothEnabled(), isFalse);
    });

    testWidgets(
        'StoreSetupScreen lets user pick Kedai Seblak / Prasmanan F&B preset',
        (tester) async {
      StoreBusinessPreset? selectedPreset;
      String? submittedName;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StoreSetupScreen(
            onPresetSelected: (p) => selectedPreset = p,
            onSubmit: (name) => submittedName = name,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Seblak Mantap');
      await tester.ensureVisible(
        find.byKey(const Key('preset-prasmanan-fnb')),
      );
      await tester.tap(find.byKey(const Key('preset-prasmanan-fnb')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Mulai Gunakan Kivo'));
      await tester.tap(find.text('Mulai Gunakan Kivo'));
      await tester.pumpAndSettle();

      expect(selectedPreset, StoreBusinessPreset.prasmananFnb);
      expect(submittedName, 'Seblak Mantap');
    });

    testWidgets(
        'AppShell displays interactive ProductTourOverlay on first free-tier entry and persists completion',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AppShell(
            planTier: PlanTier.free,
            settingsRepository: settingsRepo,
            localDatabase: localDb,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProductTourOverlay), findsOneWidget);
      expect(find.text('1 / 4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('product-tour-next')));
      await tester.pumpAndSettle();
      expect(find.text('2 / 4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('product-tour-next')));
      await tester.pumpAndSettle();
      expect(find.text('3 / 4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('product-tour-next')));
      await tester.pumpAndSettle();
      expect(find.text('4 / 4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('product-tour-next')));
      await tester.pumpAndSettle();

      expect(find.byType(ProductTourOverlay), findsNothing);
      expect(await settingsRepo.getProductTourCompleted(), isTrue);
      await tester.pump(const Duration(seconds: 11));
    });
  });
}
