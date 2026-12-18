import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/cart/controllers/cart_controller.dart';
import 'package:pesenhub_app/cart/models/cart_item.dart';
import 'package:pesenhub_app/core/plan_entitlement.dart';
import 'package:pesenhub_app/data/local/app_settings_repository.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/data/local/menu_local_repository.dart';
import 'package:pesenhub_app/data/local/transaction_local_repository.dart';
import 'package:pesenhub_app/menu/controllers/menu_controller.dart' as mc;
import 'package:pesenhub_app/menu/models/menu_category.dart';
import 'package:pesenhub_app/menu/models/menu_item.dart';
import 'package:pesenhub_app/menu/models/menu_modifier_group.dart';
import 'package:pesenhub_app/menu/models/menu_option.dart';
import 'package:pesenhub_app/pos/pos_view.dart';
import 'package:pesenhub_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  const catMinuman = MenuCategory(
    id: 'cat-minuman',
    name: 'Minuman',
    sortOrder: 0,
    isActive: true,
  );
  const catMakanan = MenuCategory(
    id: 'cat-makanan',
    name: 'Makanan',
    sortOrder: 1,
    isActive: true,
  );

  const itemKopi = MenuItem(
    id: 'prod-kopi',
    categoryId: 'cat-minuman',
    sku: 'KOPI-01',
    name: 'Kopi Susu Gula Aren',
    priceAmount: 18000,
    isAvailable: true,
    isDrink: true,
    stockQty: 12,
  );

  const itemEsTeh = MenuItem(
    id: 'prod-esteh',
    categoryId: 'cat-minuman',
    sku: 'TEH-01',
    name: 'Es Teh Manis',
    priceAmount: 6000,
    isAvailable: true,
    isDrink: true,
    stockQty: 20,
  );

  const itemNasi = MenuItem(
    id: 'prod-nasi',
    categoryId: 'cat-makanan',
    sku: 'NASI-01',
    name: 'Nasi Goreng Spesial',
    priceAmount: 24000,
    isAvailable: true,
    stockQty: 10,
    hasVariants: true,
    modifierGroups: [
      MenuModifierGroup(
        id: 'grp-pedas',
        code: 'spice_level',
        name: 'Level Pedas',
        minSelect: 0,
        maxSelect: 1,
        isActive: true,
        options: [
          MenuOption(
            id: 'opt-sedang',
            code: 'sedang',
            name: 'Sedang',
            priceDeltaAmount: 0,
          ),
          MenuOption(
            id: 'opt-pedas',
            code: 'pedas',
            name: 'Extra Pedas',
            priceDeltaAmount: 2000,
          ),
        ],
      ),
    ],
  );

  Future<({LocalDatabase db, Directory tempDir})> createTempDb() async {
    final tempDir = Directory.systemTemp.createTempSync('kivo_task005_');
    final dbPath = p.join(tempDir.path, 'kivo_pos.db');
    final db = LocalDatabase(
      customPath: dbPath,
      customFactory: databaseFactoryFfi,
    );
    await db.database;
    return (db: db, tempDir: tempDir);
  }

  group('TASK-005: TransactionLocalRepository & SQLite v13', () {
    test('Migrates from v12 to v13 and records cash checkout with stock decrement & cash_flows', () async {
      final tempDir = Directory.systemTemp.createTempSync('kivo_v13_mig_');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      final dbPath = p.join(tempDir.path, 'mig.db');

      final v12 = LocalDatabase(
        customPath: dbPath,
        customFactory: databaseFactoryFfi,
      );
      final v12Db = await v12.initDatabase(targetVersion: 12);
      await v12Db.close();

      final v13 = LocalDatabase(
        customPath: dbPath,
        customFactory: databaseFactoryFfi,
      );
      addTearDown(() async => v13.close());

      final menuRepo = MenuLocalRepository(v13);
      await menuRepo.saveCatalog(
        categories: const [catMinuman, catMakanan],
        items: const [itemKopi, itemEsTeh],
      );

      final txRepo = TransactionLocalRepository(v13, menuRepository: menuRepo);
      final cartItems = [
        CartItem(
          id: 'ci-1',
          menuItem: itemKopi,
          modifierSummary: '',
          selectedOptionIds: const {},
          quantity: 2,
          unitPrice: 18000,
        ),
        CartItem(
          id: 'ci-2',
          menuItem: itemEsTeh,
          modifierSummary: '',
          selectedOptionIds: const {},
          quantity: 1,
          unitPrice: 6000,
        ),
      ];

      final tx = await txRepo.recordOfflineCheckout(
        items: cartItems,
        paymentMethod: OfflinePaymentMethod.cash,
        subtotalIdr: 42000,
        totalIdr: 42000,
        paidIdr: 50000,
        stockTrackingEnabled: true,
      );

      expect(tx.paymentMethod, OfflinePaymentMethod.cash);
      expect(tx.paymentStatus, 'PAID');
      expect(tx.syncStatus, 'local_only');
      expect(tx.totalIdr, 42000);
      expect(tx.paidIdr, 50000);
      expect(tx.changeIdr, 8000);
      expect(tx.items.length, 2);

      final savedTx = await txRepo.getTransactionById(tx.id);
      expect(savedTx, isNotNull);
      expect(savedTx!.items.length, 2);

      final cashFlows = await txRepo.getCashFlows();
      expect(cashFlows.length, 1);
      expect(cashFlows.first.type, 'income');
      expect(cashFlows.first.amountIdr, 42000);
      expect(cashFlows.first.referenceId, tx.id);

      final updatedItems = await menuRepo.getMenuItems();
      final updatedKopi = updatedItems.firstWhere((e) => e.id == 'prod-kopi');
      final updatedTeh = updatedItems.firstWhere((e) => e.id == 'prod-esteh');
      expect(updatedKopi.stockQty, 10); // 12 - 2
      expect(updatedTeh.stockQty, 19); // 20 - 1
    });

    test('Records static QRIS checkout without decrementing stock when stockTrackingEnabled=false', () async {
      final setup = await createTempDb();
      addTearDown(() async {
        await setup.db.close();
        if (setup.tempDir.existsSync()) setup.tempDir.deleteSync(recursive: true);
      });

      final menuRepo = MenuLocalRepository(setup.db);
      await menuRepo.saveCatalog(
        categories: const [catMinuman],
        items: const [itemKopi],
      );

      final txRepo = TransactionLocalRepository(
        setup.db,
        menuRepository: menuRepo,
      );

      final tx = await txRepo.recordOfflineCheckout(
        items: [
          CartItem(
            id: 'ci-qris',
            menuItem: itemKopi,
            modifierSummary: '',
            selectedOptionIds: const {},
            quantity: 1,
            unitPrice: 18000,
          ),
        ],
        paymentMethod: OfflinePaymentMethod.staticQris,
        subtotalIdr: 18000,
        totalIdr: 18000,
        paidIdr: 18000,
        stockTrackingEnabled: false,
      );

      expect(tx.paymentMethod, OfflinePaymentMethod.staticQris);
      expect(tx.changeIdr, 0);
      expect(tx.syncStatus, 'local_only');

      final items = await menuRepo.getMenuItems();
      expect(items.first.stockQty, 12); // unchanged
    });

    test('Rejects cash checkout when paidIdr < totalIdr', () async {
      final setup = await createTempDb();
      addTearDown(() async {
        await setup.db.close();
        if (setup.tempDir.existsSync()) setup.tempDir.deleteSync(recursive: true);
      });

      final txRepo = TransactionLocalRepository(setup.db);
      expect(
        () => txRepo.recordOfflineCheckout(
          items: [
            CartItem(
              id: 'ci-low',
              menuItem: itemKopi,
              modifierSummary: '',
              selectedOptionIds: const {},
              quantity: 1,
              unitPrice: 18000,
            ),
          ],
          paymentMethod: OfflinePaymentMethod.cash,
          subtotalIdr: 18000,
          totalIdr: 18000,
          paidIdr: 10000,
        ),
        throwsArgumentError,
      );
    });
  });

  group('TASK-005: Offline Kasir POS & Checkout Widget Tests', () {
    testWidgets('Mobile: Search, category filter, sticky cart steppers & cash checkout with Kembalian + stock decrement', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late LocalDatabase localDb;
      late Directory tempDir;
      late MenuLocalRepository menuRepo;
      late TransactionLocalRepository txRepo;
      late AppSettingsRepository settingsRepo;

      await tester.runAsync(() async {
        final setup = await createTempDb();
        localDb = setup.db;
        tempDir = setup.tempDir;
        menuRepo = MenuLocalRepository(localDb);
        txRepo = TransactionLocalRepository(localDb, menuRepository: menuRepo);
        settingsRepo = AppSettingsRepository(localDb);
        await settingsRepo.setStockTrackingEnabled(true);
        await settingsRepo.setModifiersEnabled(false);
        await menuRepo.saveCatalog(
          categories: const [catMinuman, catMakanan],
          items: const [itemKopi, itemEsTeh, itemNasi],
        );
      });

      addTearDown(() async {
        await tester.runAsync(() async {
          await localDb.close();
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
      });

      final menuController = mc.MenuController(
        initialCategories: const [catMinuman, catMakanan],
        initialMenus: const [itemKopi, itemEsTeh, itemNasi],
      );
      final cartController = CartController();
      LocalTransaction? completedTx;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PosView(
              planTier: PlanTier.free,
              menuController: menuController,
              cartController: cartController,
              menuRepository: menuRepo,
              settingsRepository: settingsRepo,
              transactionRepository: txRepo,
              localDatabase: localDb,
              initialStockTrackingEnabled: true,
              initialModifiersEnabled: false,
              onOfflineCheckoutCompleted: (tx) => completedTx = tx,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Search bar & category chips visible
      expect(find.byKey(const Key('offline-pos-search-field')), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Minuman'), findsOneWidget);
      expect(find.text('Makanan'), findsOneWidget);
      expect(find.text('Stok: 12'), findsOneWidget);

      // Tap Kopi Susu Gula Aren (Rp 18.000) -> adds directly to cart
      await tester.tap(find.byKey(const Key('offline-pos-product-prod-kopi')));
      await tester.pump();

      expect(cartController.totalItemCount, 1);
      expect(find.byKey(const Key('offline-mobile-cart-bar')), findsOneWidget);

      // Open mobile cart bottom sheet -> Keranjang (1)
      await tester.tap(find.byKey(const Key('offline-mobile-cart-summary')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Keranjang (1)'), findsOneWidget);

      // Tap + stepper in cart sheet -> qty 2 (Rp 36.000)
      final itemId = cartController.items.first.id;
      await tester.tap(find.byKey(Key('offline-cart-inc-$itemId')));
      await tester.pump();
      expect(cartController.totalItemCount, 2);
      expect(cartController.totalAmount, 36000);

      // Tap Bayar > button inside cart sheet
      await tester.tap(find.byKey(const Key('offline-cart-pay-button')).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Pembayaran Offline'), findsOneWidget);
      expect(find.text('Tunai (Cash)'), findsOneWidget);
      expect(find.text('QRIS Statis / Transfer Manual'), findsOneWidget);

      // Tap quick-cash Rp50.000 -> Kembalian Rp 14.000
      await tester.tap(find.byKey(const Key('quick-cash-50000')));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('checkout-change-amount'))).data,
        'Rp 14.000',
      );

      // Confirm checkout
      await tester.ensureVisible(
        find.byKey(const Key('confirm-offline-checkout-button')),
      );
      await tester.tap(
        find.byKey(const Key('confirm-offline-checkout-button')),
      );
      await tester.pump();
      for (var i = 0; i < 30 && completedTx == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Transaksi Berhasil'), findsOneWidget);
      expect(completedTx, isNotNull);
      expect(completedTx!.paymentMethod, OfflinePaymentMethod.cash);
      expect(completedTx!.changeIdr, 14000);
      expect(cartController.isEmpty, isTrue);

      // Verify stock decremented in SQLite
      await tester.runAsync(() async {
        final dbItems = await menuRepo.getMenuItems();
        final kopi = dbItems.firstWhere((e) => e.id == 'prod-kopi');
        expect(kopi.stockQty, 10);
      });

      // Dismiss success dialog
      await tester.tap(find.byKey(const Key('offline-success-done-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.descendant(
          of: find.byKey(const Key('offline-pos-product-prod-kopi')),
          matching: find.text('Stok: 10'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Mobile: Static QRIS checkout persists local_only transaction', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late LocalDatabase localDb;
      late Directory tempDir;
      late MenuLocalRepository menuRepo;
      late TransactionLocalRepository txRepo;

      await tester.runAsync(() async {
        final setup = await createTempDb();
        localDb = setup.db;
        tempDir = setup.tempDir;
        menuRepo = MenuLocalRepository(localDb);
        txRepo = TransactionLocalRepository(localDb, menuRepository: menuRepo);
        await menuRepo.saveCatalog(
          categories: const [catMinuman],
          items: const [itemEsTeh],
        );
      });

      addTearDown(() async {
        await tester.runAsync(() async {
          await localDb.close();
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
      });

      final menuController = mc.MenuController(
        initialCategories: const [catMinuman],
        initialMenus: const [itemEsTeh],
      );
      final cartController = CartController();
      LocalTransaction? completedTx;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PosView(
              planTier: PlanTier.free,
              menuController: menuController,
              cartController: cartController,
              menuRepository: menuRepo,
              transactionRepository: txRepo,
              localDatabase: localDb,
              initialStockTrackingEnabled: true,
              initialModifiersEnabled: false,
              onOfflineCheckoutCompleted: (tx) => completedTx = tx,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('offline-pos-product-prod-esteh')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('offline-cart-pay-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const Key('payment-option-static-qris')));
      await tester.pump();
      expect(
        find.textContaining('Pastikan pelanggan sudah menunjukkan bukti transfer'),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('confirm-offline-checkout-button')),
      );
      await tester.tap(
        find.byKey(const Key('confirm-offline-checkout-button')),
      );
      await tester.pump();
      for (var i = 0;
          i < 60 && find.text('Transaksi Berhasil').evaluate().isEmpty;
          i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Transaksi Berhasil'), findsOneWidget);
      expect(completedTx, isNotNull);
      expect(completedTx!.paymentMethod, OfflinePaymentMethod.staticQris);
      expect(completedTx!.syncStatus, 'local_only');
      expect(completedTx!.paymentStatus, 'PAID');
    });

    testWidgets('Tablet: Side-by-side split view + modifiersEnabled opens ModifierConfigDialog', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final menuController = mc.MenuController(
        initialCategories: const [catMakanan],
        initialMenus: const [itemNasi],
      );
      final cartController = CartController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PosView(
              planTier: PlanTier.free,
              menuController: menuController,
              cartController: cartController,
              initialStockTrackingEnabled: true,
              initialModifiersEnabled: true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Keranjang (0)'), findsOneWidget);
      expect(find.text('Nasi Goreng Spesial'), findsOneWidget);

      await tester.tap(find.byKey(const Key('offline-pos-product-prod-nasi')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Level Pedas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
