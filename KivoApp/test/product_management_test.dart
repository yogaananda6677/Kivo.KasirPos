import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/data/local/app_settings_repository.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/data/local/menu_local_repository.dart';
import 'package:pesenhub_app/menu/controllers/menu_controller.dart' as mc;
import 'package:pesenhub_app/menu/models/menu_category.dart';
import 'package:pesenhub_app/menu/models/menu_item.dart';
import 'package:pesenhub_app/menu/product_management_view.dart';
import 'package:pesenhub_app/settings/widgets/store_settings_card.dart';
import 'package:pesenhub_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('TASK-004: SQLite v12 Migration, Settings Toggles & Local CRUD', () {
    test('Migrates from v11 to v12 adding stock_qty and has_variants', () async {
      final tempDir = Directory.systemTemp.createTempSync('kivo_v12_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final dbPath = p.join(tempDir.path, 'kivo_upgrade.db');

      final v11LocalDb = LocalDatabase(
        customPath: dbPath,
        customFactory: databaseFactoryFfi,
      );

      final v11Db = await v11LocalDb.initDatabase(targetVersion: 11);
      await v11Db.insert('categories', {
        'id': 'cat-1',
        'name': 'Umum',
        'sort_order': 0,
        'is_active': 1,
        'version': 1,
      });
      await v11Db.insert('menus', {
        'id': 'prod-1',
        'category_id': 'cat-1',
        'sku': 'SKU-1',
        'name': 'Kopi Susu',
        'price_amount': 15000,
        'is_available': 1,
        'version': 1,
        'sort_order': 0,
        'is_drink': 1,
      });
      await v11Db.close();

      final v12LocalDb = LocalDatabase(
        customPath: dbPath,
        customFactory: databaseFactoryFfi,
      );
      final v12Db = await v12LocalDb.initDatabase(targetVersion: 12);
      final cols = await v12Db.rawQuery('PRAGMA table_info(menus)');
      final colNames = cols.map((r) => r['name'] as String).toSet();
      expect(colNames.contains('stock_qty'), isTrue);
      expect(colNames.contains('has_variants'), isTrue);

      final rows = await v12Db.query(
        'menus',
        where: 'id = ?',
        whereArgs: ['prod-1'],
      );
      expect(rows.single['stock_qty'], equals(50));
      expect(rows.single['has_variants'], equals(0));
      await v12Db.close();
    });

    test('AppSettingsRepository persists stock tracking and modifiers toggles', () async {
      final localDb = LocalDatabase(
        customPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      final settingsRepo = AppSettingsRepository(localDb);

      expect(await settingsRepo.getStockTrackingEnabled(), isTrue);
      expect(await settingsRepo.getModifiersEnabled(), isFalse);

      await settingsRepo.setStockTrackingEnabled(false);
      await settingsRepo.setModifiersEnabled(true);

      expect(await settingsRepo.getStockTrackingEnabled(), isFalse);
      expect(await settingsRepo.getModifiersEnabled(), isTrue);

      await localDb.close();
    });

    test('MenuLocalRepository supports offline product CRUD and stock adjustment', () async {
      final localDb = LocalDatabase(
        customPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      final menuRepo = MenuLocalRepository(localDb);

      const cat = MenuCategory(id: 'cat-umum', name: 'Umum', sortOrder: 0);
      await menuRepo.upsertCategory(cat);

      const item = MenuItem(
        id: 'prod-100',
        categoryId: 'cat-umum',
        sku: 'SKU-100',
        name: 'Roti Bakar',
        priceAmount: 18000,
        stockQty: 25,
        hasVariants: true,
      );
      await menuRepo.upsertProduct(item);

      var items = await menuRepo.getMenuItems();
      expect(items, hasLength(1));
      expect(items.first.name, equals('Roti Bakar'));
      expect(items.first.stockQty, equals(25));
      expect(items.first.hasVariants, isTrue);

      final afterSale = await menuRepo.adjustProductStock('prod-100', -5);
      expect(afterSale, equals(20));

      final clampedZero = await menuRepo.adjustProductStock('prod-100', -999);
      expect(clampedZero, equals(0));

      await menuRepo.updateProductStock('prod-100', 40);
      items = await menuRepo.getMenuItems();
      expect(items.first.stockQty, equals(40));

      await menuRepo.deleteProduct('prod-100');
      items = await menuRepo.getMenuItems();
      expect(items, isEmpty);

      await localDb.close();
    });
  });

  group('TASK-004: Kelola Produk & StoreSettingsCard Widget Tests', () {
    testWidgets('Kelola Produk renders search, add button, stock pill, and filters list', (
      tester,
    ) async {
      final controller = mc.MenuController(
        initialCategories: const [
          MenuCategory(id: 'cat-minuman', name: 'Minuman', sortOrder: 0),
          MenuCategory(id: 'cat-makanan', name: 'Makanan', sortOrder: 1),
        ],
        initialMenus: const [
          MenuItem(
            id: 'p-1',
            categoryId: 'cat-minuman',
            sku: 'SKU-1',
            name: 'Kopi Susu',
            priceAmount: 15000,
            stockQty: 50,
          ),
          MenuItem(
            id: 'p-2',
            categoryId: 'cat-makanan',
            sku: 'SKU-2',
            name: 'Nasi Goreng',
            priceAmount: 22000,
            stockQty: 5,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ProductManagementView(
              menuController: controller,
              initialStockTrackingEnabled: true,
              initialModifiersEnabled: false,
            ),
          ),
        ),
      );

      expect(find.text('Kelola Produk'), findsNothing);
      expect(find.byKey(const ValueKey('add_product_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('add_product_button')), findsOneWidget);
      expect(find.text('Kopi Susu'), findsOneWidget);
      expect(find.text('Nasi Goreng'), findsOneWidget);
      expect(find.text('Stok: 50'), findsOneWidget);
      expect(find.text('Stok: 5'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('product_search_field')),
        'Kopi',
      );
      await tester.pump();

      expect(find.text('Kopi Susu'), findsOneWidget);
      expect(find.text('Nasi Goreng'), findsNothing);
    });

    testWidgets('Adding a product via ProductFormSheet persists to SQLite and MenuController', (
      tester,
    ) async {
      late LocalDatabase localDb;
      late MenuLocalRepository menuRepo;
      late AppSettingsRepository settingsRepo;

      await tester.runAsync(() async {
        localDb = LocalDatabase(
          customPath: inMemoryDatabasePath,
          customFactory: databaseFactoryFfi,
        );
        await localDb.database;
        menuRepo = MenuLocalRepository(localDb);
        settingsRepo = AppSettingsRepository(localDb);
        await settingsRepo.setModifiersEnabled(true);
      });

      final controller = mc.MenuController(
        initialCategories: const [],
        initialMenus: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ProductManagementView(
              menuController: controller,
              menuRepository: menuRepo,
              initialStockTrackingEnabled: true,
              initialModifiersEnabled: true,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('add_product_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Varian & Topping (F&B)'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('product_name_field')),
        'Teh Tarik',
      );
      await tester.enterText(
        find.byKey(const ValueKey('product_price_field')),
        '12000',
      );
      await tester.tap(find.text('Simpan Produk'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Teh Tarik'), findsOneWidget);
      expect(find.text('Stok: 50'), findsOneWidget);

      final saved = await tester.runAsync(() => menuRepo.getMenuItems());
      expect(
        saved!.any(
          (item) => item.name == 'Teh Tarik' && item.priceAmount == 12000,
        ),
        isTrue,
      );

      await tester.runAsync(() => localDb.close());
    });

    testWidgets('StoreSettingsCard toggles persist to AppSettingsRepository', (
      tester,
    ) async {
      late LocalDatabase localDb;
      late AppSettingsRepository settingsRepo;

      await tester.runAsync(() async {
        localDb = LocalDatabase(
          customPath: inMemoryDatabasePath,
          customFactory: databaseFactoryFfi,
        );
        await localDb.database;
        settingsRepo = AppSettingsRepository(localDb);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StoreSettingsCard(
              settingsRepository: settingsRepo,
              initialStockTrackingEnabled: true,
              initialModifiersEnabled: false,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Lacak Stok Produk'), findsOneWidget);
      expect(find.text('Aktifkan Varian & Topping (Mode F&B)'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('toggle_stock_tracking')));
      await tester.tap(find.byKey(const ValueKey('toggle_modifiers_fnb')));
      await tester.tap(find.byKey(const ValueKey('toggle_kds_mode')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump();

      final stockEnabled = await tester.runAsync(
        () => settingsRepo.getStockTrackingEnabled(),
      );
      final modifiersEnabled = await tester.runAsync(
        () => settingsRepo.getModifiersEnabled(),
      );
      final kdsEnabled = await tester.runAsync(
        () => settingsRepo.getKdsModeEnabled(),
      );
      expect(stockEnabled, isFalse);
      expect(modifiersEnabled, isTrue);
      expect(kdsEnabled, isTrue);

      await tester.runAsync(() => localDb.close());
    });

    testWidgets(
      'TASK-011: ProductFormSheet persists HPP & multi-channel prices and Kelola Kategori / Kanal support add, edit, On/Off',
      (tester) async {
        final localDb = LocalDatabase(
          customPath: inMemoryDatabasePath,
          customFactory: databaseFactoryFfi,
        );
        final menuRepo = MenuLocalRepository(localDb);
        final settingsRepo = AppSettingsRepository(localDb);
        final menuCtrl = mc.MenuController(
          initialCategories: const [],
          initialMenus: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ProductManagementView(
                menuController: menuCtrl,
                menuRepository: menuRepo,
                settingsRepository: settingsRepo,
                initialStockTrackingEnabled: true,
                initialModifiersEnabled: false,
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();

        // 1. Add product with HPP and multi-channel prices
        await tester.tap(find.byKey(const ValueKey('add_product_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('product_name_field')),
          'Martabak Cokelat',
        );
        await tester.enterText(
          find.byKey(const ValueKey('product_price_field')),
          '25000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('product_hpp_field')),
          '14000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('product_channel_whatsapp')),
          '26000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('product_channel_shopeefood')),
          '30000',
        );
        final saveBtn = find.text('Simpan Produk');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();

        final items = await tester.runAsync(() => menuRepo.getMenuItems());
        expect(items, hasLength(1));
        expect(items!.first.hppAmount, 14000);
        expect(items.first.channelPrices['whatsapp'], 26000);
        expect(items.first.channelPrices['shopeefood'], 30000);

        // 2. Kelola Kategori: toggle 'cat-jasa' Off
        await tester.tap(find.byKey(const Key('manage-categories-button')));
        await tester.pumpAndSettle();
        final jasaToggle = find.byKey(const Key('toggle-category-cat-jasa'));
        await tester.ensureVisible(jasaToggle);
        await tester.tap(jasaToggle);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        final cats = await tester.runAsync(() => menuRepo.getCategories());
        final jasaCat = cats!.firstWhere((c) => c.id == 'cat-jasa');
        expect(jasaCat.isActive, isFalse);

        // Close category sheet
        Navigator.of(tester.element(find.text('Kelola Kategori Produk'))).pop();
        await tester.pumpAndSettle();

        // 3. Kelola Kanal: toggle 'gofood' Off
        await tester.tap(find.byKey(const Key('manage-channels-button')));
        await tester.pumpAndSettle();
        final gofoodToggle = find.byKey(const Key('toggle-channel-gofood'));
        await tester.ensureVisible(gofoodToggle);
        await tester.tap(gofoodToggle);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        final channels = await tester.runAsync(
          () => settingsRepo.getSalesChannels(),
        );
        final gofood = channels!.firstWhere((c) => c.id == 'gofood');
        expect(gofood.isActive, isFalse);

        await tester.runAsync(() => localDb.close());
      },
    );
  });
}
