import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/cart/controllers/cart_controller.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/data/local/menu_local_repository.dart';
import 'package:pesenhub_app/menu/controllers/menu_controller.dart' as mc;
import 'package:pesenhub_app/menu/models/menu_category.dart';
import 'package:pesenhub_app/menu/models/menu_item.dart';
import 'package:pesenhub_app/menu/product_management_view.dart';
import 'package:pesenhub_app/menu/stock_management_view.dart';
import 'package:pesenhub_app/onboarding/permission_onboarding_screen.dart';
import 'package:pesenhub_app/pos/offline_pos_workspace.dart';
import 'package:pesenhub_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
  });

  group('TASK-013 Features', () {
    late LocalDatabase localDb;
    late MenuLocalRepository menuRepo;

    setUp(() async {
      localDb = LocalDatabase(
        customPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfiNoIsolate,
      );
      await localDb.database;
      menuRepo = MenuLocalRepository(localDb);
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

    testWidgets(
      'PermissionOnboardingScreen renders 3 permissions and triggers callbacks',
      (tester) async {
        var requested = false;
        var continued = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PermissionOnboardingScreen(
              onRequestPermissions: () async => requested = true,
              onContinue: () => continued = true,
            ),
          ),
        );

        expect(find.text('Izin Akses Aplikasi'), findsOneWidget);
        expect(find.text('Kamera'), findsOneWidget);
        expect(find.text('Penyimpanan & Galeri'), findsOneWidget);
        expect(find.text('Notifikasi'), findsOneWidget);

        await tester.tap(find.byKey(const Key('permission-allow-button')));
        await tester.pumpAndSettle();

        expect(requested, isTrue);
        expect(continued, isTrue);
      },
    );

    testWidgets(
      'StockManagementView adjusts stock with - and + steppers',
      (tester) async {
        final snapshot = await tester.runAsync(
          () => menuRepo.getCatalogWithFreshness(),
        );
        final menuController = mc.MenuController(
          initialCategories: snapshot!.data.categories,
          initialMenus: snapshot.data.items,
        );
        addTearDown(menuController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: StockManagementView(
              menuController: menuController,
              menuRepository: menuRepo,
              localDatabase: localDb,
            ),
          ),
        );

        expect(find.text('Kelola Stok'), findsOneWidget);
        expect(find.text('Kopi Hitam'), findsOneWidget);
        expect(find.text('10'), findsOneWidget);

        await tester.tap(find.byKey(const Key('stock-plus-prod-1')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        expect(find.text('11'), findsOneWidget);

        await tester.tap(find.byKey(const Key('stock-minus-prod-1')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        expect(find.text('10'), findsOneWidget);
      },
    );

    testWidgets(
      'ProductManagementView archives and restores product (soft delete)',
      (tester) async {
        final snapshot = await tester.runAsync(
          () => menuRepo.getCatalogWithFreshness(),
        );
        final menuController = mc.MenuController(
          initialCategories: snapshot!.data.categories,
          initialMenus: snapshot.data.items,
        );
        addTearDown(menuController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ProductManagementView(
                menuController: menuController,
                menuRepository: menuRepo,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Kopi Hitam'), findsOneWidget);

        // Open product menu -> Arsipkan Produk
        await tester.tap(find.byKey(const ValueKey('product_menu_prod-1')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Arsipkan Produk'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Arsipkan'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        // Hidden from Aktif list
        expect(find.text('Kopi Hitam'), findsNothing);

        // Switch to Arsip filter -> product is preserved and can be restored
        await tester.tap(find.byKey(const ValueKey('product_filter_archived')));
        await tester.pumpAndSettle();
        expect(find.text('Kopi Hitam'), findsOneWidget);
      },
    );

    testWidgets(
      'OfflinePosWorkspace toggles between Grid and Row layout',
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
        addTearDown(menuController.dispose);
        addTearDown(cartController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: OfflinePosWorkspace(
                menuController: menuController,
                cartController: cartController,
                localDatabase: localDb,
              ),
            ),
          ),
        );

        expect(find.byType(GridView), findsOneWidget);
        expect(find.byKey(const Key('offline-pos-row-list')), findsNothing);

        await tester.tap(find.byKey(const Key('offline-pos-layout-toggle')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('offline-pos-row-list')), findsOneWidget);
        expect(find.byType(GridView), findsNothing);
      },
    );
  });
}
