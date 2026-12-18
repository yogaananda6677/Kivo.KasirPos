import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/connectivity/connectivity_controller.dart';
import 'package:pesenhub_app/core/plan_entitlement.dart';
import 'package:pesenhub_app/data/local/app_settings_repository.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/data/local/transaction_local_repository.dart';
import 'package:pesenhub_app/menu/models/menu_item.dart';
import 'package:pesenhub_app/cart/models/cart_item.dart';
import 'package:pesenhub_app/settings/widgets/free_settings_view.dart';
import 'package:pesenhub_app/settings/widgets/store_settings_card.dart';
import 'package:pesenhub_app/shell/app_shell.dart';
import 'package:pesenhub_app/shell/destination_views.dart';
import 'package:pesenhub_app/theme/app_theme.dart';
import 'package:pesenhub_app/widgets/locked_feature_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('TASK-007: Free Plan SettingsScreen & Locked Feature Gates', () {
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

    testWidgets(
      'renders blue gradient outlet header with kivo_icon and free subtitle',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SettingsScreen(
              planTier: PlanTier.free,
              branchName: 'Warung Kopi Kivo',
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const Key('settings-free-outlet-header')),
          findsOneWidget,
        );
        expect(find.text('Warung Kopi Kivo'), findsNWidgets(2));
        expect(
          find.text('Paket Free • Mode Offline (Tanpa Login)'),
          findsOneWidget,
        );

        final images = tester.widgetList<Image>(find.byType(Image));
        expect(
          images.any(
            (img) =>
                img.image is AssetImage &&
                (img.image as AssetImage).assetName ==
                    'assets/images/kivo_icon.png',
          ),
          isTrue,
        );
        expect(find.byType(StoreSettingsCard), findsOneWidget);
      },
    );

    testWidgets(
      'all 4 locked feature rows render badges and open showUpgradePlanSheet on tap',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SettingsScreen(
              planTier: PlanTier.free,
              branchName: 'Toko Kita',
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(LockedFeatureBadge), findsNWidgets(4));
        expect(find.text('Pro Lite'), findsNWidgets(3));
        expect(find.text('Pro'), findsOneWidget);

        final lockedCases = <({String key, String title, String tierLabel})>[
          (
            key: 'locked-feature-cloud-sync',
            title: 'Sinkronisasi Cloud',
            tierLabel: 'Fitur Paket Pro Lite',
          ),
          (
            key: 'locked-feature-backup-restore',
            title: 'Backup & Restore',
            tierLabel: 'Fitur Paket Pro Lite',
          ),
          (
            key: 'locked-feature-pin-lock',
            title: 'Kunci PIN / Password',
            tierLabel: 'Fitur Paket Pro Lite',
          ),
          (
            key: 'locked-feature-omnichannel-pro',
            title: 'WA Bot & Web Order',
            tierLabel: 'Fitur Paket Pro',
          ),
        ];

        for (final item in lockedCases) {
          final rowFinder = find.byKey(Key(item.key));
          await tester.ensureVisible(rowFinder);
          await tester.tap(rowFinder);
          await tester.pumpAndSettle();

          expect(find.text(item.tierLabel), findsOneWidget);
          expect(find.text(item.title), findsNWidgets(2));
          expect(
            find.text('Mengerti (Tetap di Paket Free)'),
            findsOneWidget,
          );

          await tester.tap(find.text('Mengerti (Tetap di Paket Free)'));
          await tester.pumpAndSettle();
          expect(find.text(item.tierLabel), findsNothing);
        }
      },
    );

    testWidgets(
      'Ubah Nama Toko persists to AppSettingsRepository and updates AppShell immediately',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.runAsync(() async {
          await settingsRepo.setOutletName('Toko Lama');
        });

        final connectivity = ConnectivityController(
          monitor: _OfflineConnectivityMonitor(),
          initiallyOnline: false,
        );
        addTearDown(connectivity.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AppShell(
              planTier: PlanTier.free,
              branchName: 'Toko Lama',
              connectivityController: connectivity,
              settingsRepository: settingsRepo,
              localDatabase: localDb,
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Toko Lama'), findsWidgets);

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Profil'),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final editTile = find.byKey(const Key('settings-edit-outlet-name'));
        await tester.ensureVisible(editTile);
        await tester.tap(editTile);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.enterText(
          find.byKey(const Key('edit-outlet-name-input')),
          'Kopi Nusantara',
        );
        await tester.tap(find.byKey(const Key('save-outlet-name-button')));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Kopi Nusantara'), findsNWidgets(3));

        final persisted = await tester.runAsync(
          () => settingsRepo.getOutletName(),
        );
        expect(persisted, 'Kopi Nusantara');

        // Navigate back to Beranda and verify header & Beranda updated immediately.

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('primary-bottom-navigation')),
            matching: find.text('Beranda'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Kopi Nusantara'), findsWidgets);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump(const Duration(seconds: 11));
      },
    );

    testWidgets(
      'Tentang Kivo & Replay Intro opens dialog and triggers onReplayOnboarding',
      (tester) async {
        var replayed = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: SettingsScreen(
              planTier: PlanTier.free,
              branchName: 'Toko Kita',
              onReplayOnboarding: () => replayed = true,
            ),
          ),
        );
        await tester.pump();

        final aboutTile = find.byKey(const Key('settings-about-kivo'));
        await tester.ensureVisible(aboutTile);
        await tester.tap(aboutTile);
        await tester.pumpAndSettle();

        expect(find.text('Tentang Kivo.KasirPos'), findsOneWidget);
        expect(find.byKey(const Key('replay-onboarding-button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('replay-onboarding-button')));
        await tester.pumpAndSettle();

        expect(replayed, isTrue);
      },
    );

    const viewports = <String, Size>{
      'mobile-390x844': Size(390, 844),
      'tablet-1024x768': Size(1024, 768),
    };

    for (final entry in viewports.entries) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'SettingsScreen renders without overflow on ${entry.key} at ${scale}x text scale',
          (tester) async {
            tester.view.physicalSize = entry.value;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: entry.value,
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: const SettingsScreen(
                    planTier: PlanTier.free,
                    branchName: 'Toko Serba Ada Nusantara Jaya',
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'TASK-010: KDS toggle, Login Portal preview sheet, and Paket Kivo comparison sheet work without network calls',
      (tester) async {
        bool? latestKds;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: FreeSettingsView(
                outletName: 'Warung Kivo',
                initialKdsModeEnabled: false,
                onKdsModeChanged: (v) => latestKds = v,
              ),
            ),
          ),
        );

        // 1. Toggle Dapur (KDS)
        final kdsSwitch = find.byKey(const ValueKey('toggle_kds_mode'));
        await tester.ensureVisible(kdsSwitch);
        await tester.tap(kdsSwitch);
        await tester.pumpAndSettle();
        expect(latestKds, isTrue);

        // 2. Open Login Portal (UI Preview) bottom sheet
        final portalRow = find.byKey(const Key('settings-login-portal'));
        await tester.ensureVisible(portalRow);
        await tester.tap(portalRow);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('portal-login-email-input')), findsOneWidget);
        expect(find.byKey(const Key('portal-login-password-input')), findsOneWidget);
        await tester.tap(find.byKey(const Key('portal-login-submit-button')));
        await tester.pumpAndSettle();

        // 3. Open Paket Kivo comparison bottom sheet
        final planRow = find.byKey(const Key('settings-plan-comparison'));
        await tester.ensureVisible(planRow);
        await tester.tap(planRow);
        await tester.pumpAndSettle();
        expect(find.text('Paket Kivo.KasirPos'), findsOneWidget);
        expect(find.text('Paket Aktif'), findsOneWidget);
      },
    );

    testWidgets(
      'TASK-012: KDS toggle dynamically adds/removes KDS in mobile bottom nav',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final connectivity = ConnectivityController(
          monitor: _OfflineConnectivityMonitor(),
          initiallyOnline: false,
        );
        addTearDown(connectivity.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AppShell(
              planTier: PlanTier.free,
              connectivityController: connectivity,
              settingsRepository: settingsRepo,
              localDatabase: localDb,
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final navFinder = find.byKey(const Key('primary-bottom-navigation'));
        // Default: KDS is OFF -> 4 items (Beranda, Kasir, Riwayat, Profil)
        expect(
          tester.widget<NavigationBar>(navFinder).destinations,
          hasLength(4),
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('KDS')),
          findsNothing,
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('Riwayat')),
          findsOneWidget,
        );

        // Open Profil and toggle KDS ON
        await tester.tap(
          find.descendant(of: navFinder, matching: find.text('Profil')),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final kdsSwitch = find.byKey(const ValueKey('toggle_kds_mode'));
        await tester.ensureVisible(kdsSwitch);
        await tester.tap(kdsSwitch);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 300));

        // KDS is ON -> 5 items (Beranda, Kasir, KDS, Riwayat, Profil)
        expect(
          tester.widget<NavigationBar>(navFinder).destinations,
          hasLength(5),
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('KDS')),
          findsOneWidget,
        );

        // Tap KDS in bottom nav -> QueueDestinationView
        await tester.tap(
          find.descendant(of: navFinder, matching: find.text('KDS')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(QueueDestinationView), findsOneWidget);
        expect(find.text('Antrean Dapur'), findsOneWidget);

        // Toggle KDS OFF -> KDS disappears from bottom nav
        await tester.tap(
          find.descendant(of: navFinder, matching: find.text('Profil')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.ensureVisible(kdsSwitch);
        await tester.tap(kdsSwitch);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          tester.widget<NavigationBar>(navFinder).destinations,
          hasLength(4),
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('KDS')),
          findsNothing,
        );
        await tester.pump(const Duration(seconds: 11));
      },
    );

    test(
      'TASK-012: TransactionLocalRepository sets COMPLETED when kdsEnabled=false and PENDING when kdsEnabled=true',
      () async {
        final txRepo = TransactionLocalRepository(localDb);

        final directTx = await txRepo.recordOfflineCheckout(
          paymentMethod: 'CASH',
          subtotalIdr: 15000,
          discountIdr: 0,
          totalIdr: 15000,
          paidIdr: 20000,
          stockTrackingEnabled: false,
          kdsEnabled: false,
          items: [
            CartItem(
              id: 'cart-1',
              menuItem: const MenuItem(
                id: 'item-1',
                categoryId: 'cat-1',
                sku: 'KOP-1',
                name: 'Es Kopi Susu',
                priceAmount: 15000,
              ),
              selectedOptionIds: const {},
              modifierSummary: '',
              unitPrice: 15000,
              quantity: 1,
            ),
          ],
        );
        expect(directTx.kdsEnabled, isFalse);
        expect(directTx.orderStatus, 'COMPLETED');

        final kdsTx = await txRepo.recordOfflineCheckout(
          paymentMethod: 'CASH',
          subtotalIdr: 20000,
          discountIdr: 0,
          totalIdr: 20000,
          paidIdr: 20000,
          stockTrackingEnabled: false,
          kdsEnabled: true,
          items: [
            CartItem(
              id: 'cart-2',
              menuItem: const MenuItem(
                id: 'item-2',
                categoryId: 'cat-1',
                sku: 'MAT-1',
                name: 'Matcha Latte',
                priceAmount: 20000,
              ),
              selectedOptionIds: const {},
              modifierSummary: '',
              unitPrice: 20000,
              quantity: 1,
            ),
          ],
        );
        expect(kdsTx.kdsEnabled, isTrue);
        expect(kdsTx.orderStatus, 'PENDING');

        await txRepo.updateOrderStatus(kdsTx.id, 'PREPARING');
        final all = await txRepo.getTransactions();
        final updated = all.firstWhere((t) => t.id == kdsTx.id);
        expect(updated.orderStatus, 'PREPARING');
        expect(updated.toQueueOrder().orderStatus, 'PREPARING');
      },
    );
  });
}

class _OfflineConnectivityMonitor implements ConnectivityMonitor {
  @override
  Future<bool> isOnline() async => false;

  @override
  Stream<bool> get changes => const Stream.empty();
}
