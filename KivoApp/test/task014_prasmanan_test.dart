import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/cart/controllers/cart_controller.dart';
import 'package:pesenhub_app/data/local/app_settings_repository.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/data/local/menu_local_repository.dart';
import 'package:pesenhub_app/data/local/topping_local_repository.dart';
import 'package:pesenhub_app/data/local/transaction_local_repository.dart';
import 'package:pesenhub_app/menu/controllers/menu_controller.dart' as mc;
import 'package:pesenhub_app/menu/models/menu_category.dart';
import 'package:pesenhub_app/menu/models/menu_item.dart';
import 'package:pesenhub_app/menu/models/topping_item.dart';
import 'package:pesenhub_app/menu/topping_management_view.dart';
import 'package:pesenhub_app/pos/offline_pos_workspace.dart';
import 'package:pesenhub_app/settings/widgets/store_settings_card.dart';
import 'package:pesenhub_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
  });

  group('TASK-014 Topping Prasmanan', () {
    late LocalDatabase localDb;
    late ToppingLocalRepository toppingRepo;
    late AppSettingsRepository settingsRepo;
    late MenuLocalRepository menuRepo;
    late TransactionLocalRepository txRepo;

    setUp(() async {
      localDb = LocalDatabase(
        customPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfiNoIsolate,
      );
      await localDb.database;
      toppingRepo = ToppingLocalRepository(localDb);
      settingsRepo = AppSettingsRepository(localDb);
      menuRepo = MenuLocalRepository(localDb);
      txRepo = TransactionLocalRepository(localDb);

      await menuRepo.upsertCategory(
        const MenuCategory(id: 'cat-1', name: 'Minuman'),
      );
      await menuRepo.upsertProduct(
        const MenuItem(
          id: 'prod-1',
          categoryId: 'cat-1',
          sku: 'KOPI-1',
          name: 'Kopi Hitam',
          priceAmount: 10000,
          stockQty: 10,
          isAvailable: true,
        ),
      );
    });

    tearDown(() async {
      await localDb.close();
    });

    test('ToppingLocalRepository seeds, upserts, adjusts stock, and archives',
        () async {
      final seeded = await toppingRepo.ensureDefaultToppings();
      expect(seeded.length, 9);
      expect(seeded.any((t) => t.name == 'Kerupuk'), isTrue);

      const custom = ToppingItem(
        id: 'top-custom',
        code: 'TOP-99',
        name: 'Ceker Ayam',
        category: 'Protein',
        priceIdr: 5000,
        stockQty: 15,
        unit: 'pcs',
        isActive: true,
      );
      await toppingRepo.upsertTopping(custom);

      await toppingRepo.adjustToppingStock('top-custom', -3);
      var all = await toppingRepo.getToppings();
      expect(
        all.firstWhere((t) => t.id == 'top-custom').stockQty,
        12,
      );

      await toppingRepo.setToppingActive('top-custom', false);
      final activeOnly = await toppingRepo.getToppings(activeOnly: true);
      expect(activeOnly.any((t) => t.id == 'top-custom'), isFalse);

      all = await toppingRepo.getToppings();
      expect(
        all.firstWhere((t) => t.id == 'top-custom').isActive,
        isFalse,
      );
    });

    testWidgets('StoreSettingsCard toggles and persists buffet_prasmanan_enabled',
        (tester) async {
      expect(await settingsRepo.getBuffetPrasmananEnabled(), isFalse);
      bool? callbackValue;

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
                initialBuffetPrasmananEnabled: false,
                onBuffetPrasmananChanged: (v) => callbackValue = v,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final toggleFinder = find.byKey(const Key('toggle_buffet_prasmanan'));
      expect(toggleFinder, findsOneWidget);
      await tester.ensureVisible(toggleFinder);
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      expect(callbackValue, isTrue);
      expect(await settingsRepo.getBuffetPrasmananEnabled(), isTrue);
    });

    testWidgets('ToppingManagementView lists seeded toppings and adjusts stock',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ToppingManagementView(toppingRepository: toppingRepo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kerupuk'), findsOneWidget);
      expect(find.text('Dumpling Keju'), findsOneWidget);

      await tester.tap(find.byKey(const Key('topping-stock-inc-top-kerupuk')));
      await tester.pumpAndSettle();

      final list = await toppingRepo.getToppings();
      final kerupuk = list.firstWhere((t) => t.id == 'top-kerupuk');
      expect(kerupuk.stockQty, 121);
    });

    testWidgets(
        'OfflinePosWorkspace shows Prasmanan button only when enabled and adds bowl to cart',
        (tester) async {
      final menuController = mc.MenuController(
        initialCategories: const [MenuCategory(id: 'cat-1', name: 'Minuman')],
        initialMenus: const [
          MenuItem(
            id: 'prod-1',
            categoryId: 'cat-1',
            sku: 'KOPI-1',
            name: 'Kopi Hitam',
            priceAmount: 10000,
            stockQty: 10,
            isAvailable: true,
          ),
        ],
      );
      final cartController = CartController();

      // Hidden when buffetPrasmananEnabled is false
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: OfflinePosWorkspace(
              menuController: menuController,
              cartController: cartController,
              toppingRepository: toppingRepo,
              buffetPrasmananEnabled: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('offline-pos-prasmanan-button')),
        findsNothing,
      );

      // Visible when buffetPrasmananEnabled is true
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: OfflinePosWorkspace(
              menuController: menuController,
              cartController: cartController,
              toppingRepository: toppingRepo,
              buffetPrasmananEnabled: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final prasmananBtn = find.byKey(const Key('offline-pos-prasmanan-button'));
      expect(prasmananBtn, findsOneWidget);

      await tester.tap(prasmananBtn);
      await tester.pumpAndSettle();

      expect(find.text('Racik Prasmanan'), findsOneWidget);
      final plusBakso = find.byKey(const Key('buffet-topping-plus-top-bakso'));
      await tester.scrollUntilVisible(
        plusBakso,
        150,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(plusBakso);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('buffet-add-to-cart-button')));
      await tester.pumpAndSettle();

      expect(cartController.items.length, 1);
      final cartItem = cartController.items.first;
      expect(cartItem.menuItem.name, 'Prasmanan');
      expect(cartItem.toppingComponents.length, 1);
      expect(cartItem.toppingComponents.first.toppingId, 'top-bakso');

      // Checkout decrements toppings.stock_qty
      await txRepo.recordOfflineCheckout(
        items: cartController.items,
        paymentMethod: OfflinePaymentMethod.cash,
        subtotalIdr: cartController.totalAmount,
        totalIdr: cartController.totalAmount,
        paidIdr: cartController.totalAmount,
      );
      final afterToppings = await toppingRepo.getToppings();
      final baksoAfter = afterToppings.firstWhere((t) => t.id == 'top-bakso');
      expect(baksoAfter.stockQty, 99);
    });
  });
}
