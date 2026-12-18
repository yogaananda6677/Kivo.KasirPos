import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pesenhub_app/data/remote/api_config.dart';
import 'package:pesenhub_app/data/remote/pesenhub_api_client.dart';
import 'package:pesenhub_app/menu/controllers/menu_controller.dart' as mc;
import 'package:pesenhub_app/menu/models/menu_category.dart';
import 'package:pesenhub_app/menu/models/menu_item.dart';
import 'package:pesenhub_app/navigation/app_destination.dart';
import 'package:pesenhub_app/shell/app_shell.dart';
import 'package:pesenhub_app/shell/destination_views.dart';
import 'package:pesenhub_app/theme/app_colors.dart';
import 'package:pesenhub_app/theme/app_theme.dart';
import 'package:pesenhub_app/widgets/brand_logo.dart';

void main() {
  group('TASK-003: Responsive App Shell Tests', () {
    testWidgets(
      'Mobile viewport (< 600dp) renders 4-item NavigationBar (Beranda, Kasir, Riwayat, Profil) without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const AppShell()),
        );

        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);

        final navigationBar = tester.widget<NavigationBar>(
          find.byKey(const Key('primary-bottom-navigation')),
        );
        expect(navigationBar.destinations, hasLength(4));

        expect(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Beranda'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Kasir'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Riwayat'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Profil'),
          ),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tablet viewport (>= 600dp) renders Brand-Navy NavigationRail with kivo_icon and 7 destinations',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const AppShell()),
        );

        final railFinder = find.byKey(const Key('desktop-navigation-rail'));
        expect(railFinder, findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        final rail = tester.widget<NavigationRail>(railFinder);
        expect(rail.backgroundColor, AppColors.brandNavy);
        expect(rail.destinations, hasLength(7));
        expect(
          find.descendant(of: railFinder, matching: find.byType(BrandLogo)),
          findsOneWidget,
        );

        for (final destination in AppDestination.values) {
          expect(
            find.descendant(
              of: railFinder,
              matching: find.text(destination.label),
            ),
            findsOneWidget,
          );
        }

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Changing orientation preserves active destination',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const AppShell()),
        );

        // Tap Riwayat in bottom navigation
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Riwayat'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Riwayat Transaksi'), findsOneWidget);

        // Rotate device to landscape (800 x 400)
        tester.view.physicalSize = const Size(800, 400);
        await tester.pumpAndSettle();

        expect(find.text('Riwayat Transaksi'), findsOneWidget);
        expect(find.byType(NavigationRail), findsOneWidget);
      },
    );

    testWidgets(
      'Input state is preserved when switching between mobile and tablet',
      (tester) async {
        tester.view.physicalSize = const Size(400, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AppShell(
              initialIndex: AppDestination.pos.index,
              menuController: mc.MenuController(
                initialCategories: const [
                  MenuCategory(id: 'egg-martabak', name: 'Martabak Telur'),
                ],
                initialMenus: const [
                  MenuItem(
                    id: 'special-egg-martabak',
                    categoryId: 'egg-martabak',
                    sku: 'MT-SPESIAL',
                    name: 'Martabak Telur Spesial',
                    priceAmount: 30000,
                  ),
                ],
              ),
            ),
          ),
        );

        final searchField = find.widgetWithText(
          TextField,
          'Cari produk...',
        );
        expect(searchField, findsOneWidget);
        await tester.enterText(searchField, 'Martabak');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(find.text('Martabak'), findsOneWidget);

        tester.view.physicalSize = const Size(900, 700);
        await tester.pumpAndSettle();

        expect(find.text('Martabak'), findsOneWidget);

        // Add product to cart on tablet and verify state persists back to mobile & tablet
        await tester.tap(
          find.byKey(const Key('offline-pos-product-special-egg-martabak')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Keranjang (1)'), findsOneWidget);

        tester.view.physicalSize = const Size(400, 700);
        await tester.pumpAndSettle();
        expect(find.text('Martabak'), findsOneWidget);
        expect(find.byKey(const Key('offline-mobile-cart-bar')), findsOneWidget);
        expect(
          tester
              .widget<Text>(find.byKey(const Key('offline-mobile-cart-count')))
              .data,
          '1',
        );

        tester.view.physicalSize = const Size(900, 700);
        await tester.pumpAndSettle();
        expect(find.text('Martabak'), findsOneWidget);
        expect(find.text('Keranjang (1)'), findsOneWidget);
      },
    );

    testWidgets(
      'Keyboard insets do not cause overflow and primary action remains scrollable',
      (tester) async {
        tester.view.physicalSize = const Size(400, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AppShell(
              initialIndex: AppDestination.pos.index,
              menuController: mc.MenuController(
                initialCategories: const [
                  MenuCategory(id: 'egg-martabak', name: 'Martabak Telur'),
                ],
                initialMenus: const [
                  MenuItem(
                    id: 'special-egg-martabak',
                    categoryId: 'egg-martabak',
                    sku: 'MT-SPESIAL',
                    name: 'Martabak Telur Spesial',
                    priceAmount: 30000,
                  ),
                ],
              ),
            ),
          ),
        );

        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final itemFinder = find.text('Martabak Telur Spesial');
        expect(itemFinder, findsOneWidget);

        await tester.scrollUntilVisible(
          itemFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(itemFinder, findsOneWidget);
      },
    );

    testWidgets(
      'Mobile navigation switching works across Beranda, Kasir, Riwayat, and direct Profil (Settings)',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const AppShell()),
        );

        // 1. Initially on Beranda
        expect(find.text('Selamat datang,'), findsOneWidget);

        // 2. Switch directly to Kasir from bottom nav
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Kasir'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(PosDestinationView), findsOneWidget);
        expect(find.text('Kasir — Buat Pesanan'), findsNothing);

        // 3. Switch to Riwayat
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Riwayat'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Riwayat Transaksi'), findsOneWidget);

        // 4. Switch directly to Profil -> SettingsDestinationView (no popup sheet)
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Profil'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SettingsDestinationView), findsOneWidget);
        expect(find.byKey(const Key('header-cloud-status')), findsOneWidget);
        expect(find.byKey(const Key('header-sync-dot')), findsOneWidget);
        expect(find.text('Offline'), findsNothing);
        expect(
          find.byKey(const Key('app-header-settings-button')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Server report summary syncs and updates Beranda hero sales card',
      (tester) async {
        final mockClient = MockClient((request) async {
          if (request.url.path.contains('reports/summary')) {
            return http.Response(
              jsonEncode({
                'summary': {
                  'total_revenue': 85000,
                  'total_orders': 3,
                  'average_order_value': 28333,
                  'orders_by_status': {'COMPLETED': 3, 'PENDING': 0},
                  'revenue_by_payment_method': {'CASH': 50000, 'QRIS': 35000},
                  'orders_by_payment_status': {'PAID': 3},
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('Not Found', 404);
        });

        final apiClient = PesenHubApiClient(
          config: ApiConfig(baseUri: Uri.parse('http://localhost:8080/api/v1')),
          accessToken: () async => 'test-token',
          client: mockClient,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AppShell(apiClient: apiClient),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Total Penjualan Hari Ini'), findsOneWidget);
        expect(find.text('Rp 85.000'), findsOneWidget);
      },
    );
  });
}
