import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pesenhub_app/core/plan_entitlement.dart';
import 'package:pesenhub_app/dashboard/dashboard_view.dart';
import 'package:pesenhub_app/dashboard/models/dashboard_state.dart';
import 'package:pesenhub_app/dashboard/models/operational_summary.dart';
import 'package:pesenhub_app/dashboard/widgets/hero_sales_card.dart';
import 'package:pesenhub_app/dashboard/widgets/quick_menu_card.dart';
import 'package:pesenhub_app/queue/controllers/queue_controller.dart';
import 'package:pesenhub_app/queue/models/queue_order.dart';
import 'package:pesenhub_app/shell/app_shell.dart';
import 'package:pesenhub_app/shell/destination_views.dart';
import 'package:pesenhub_app/theme/app_theme.dart';
import 'package:pesenhub_app/widgets/app_feedback.dart';
import 'package:pesenhub_app/widgets/locked_feature_badge.dart';

void main() {
  group('TASK-003: Beranda Dashboard Tests', () {
    final fixedTime = DateTime(2026, 9, 3, 14, 30);

    testWidgets(
      'Displays Beranda header, HeroSalesCard with sparkline, 8 quick menu items, and Aktivitas Terbaru',
      (tester) async {
        final summary = OperationalSummary(
          totalRevenue: 1250000,
          completedCount: 18,
          lastUpdatedAt: fixedTime,
        );
        final queueController = QueueController(
          initialOrders: [
            QueueOrder(
              id: 'ord-1',
              orderNumber: '#TRX-101',
              customerName: 'Budi',
              customerPhone: '081234567890',
              source: 'CASHIER_POS',
              orderStatus: 'COMPLETED',
              paymentStatus: 'PAID',
              paymentMethod: 'CASH',
              subtotalAmount: 55000,
              createdAt: fixedTime,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(
                state: DashboardState.success(summary),
                queueController: queueController,
              ),
            ),
          ),
        );

        // Header
        expect(find.text('Selamat datang,'), findsOneWidget);
        expect(find.text('Toko Kita'), findsOneWidget);
        expect(
          find.byKey(const Key('notification-permission-button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('beranda-bell-indicator')),
          findsOneWidget,
        );

        // Hero KPI Card + Sparkline
        expect(find.byType(HeroSalesCard), findsOneWidget);
        expect(find.text('Total Penjualan Hari Ini'), findsOneWidget);
        expect(find.text('Rp 1.250.000'), findsOneWidget);
        expect(find.text('12%'), findsOneWidget);
        expect(
          find.byKey(const Key('hero-sparkline-paint')),
          findsOneWidget,
        );

        // 4x2 Quick Menu Card
        expect(find.byType(QuickMenuCard), findsOneWidget);
        for (final label in const [
          'Kasir',
          'Transaksi',
          'Produk',
          'Laporan',
          'Stok',
          'Pengeluaran',
          'Dapur KDS',
          'WA Bot',
        ]) {
          expect(find.text(label), findsOneWidget);
        }

        // Pro badge on WA Bot in free plan (Dapur KDS is unlocked in free)
        expect(find.byType(LockedFeatureBadge), findsOneWidget);

        // Aktivitas Terbaru
        expect(find.text('Aktivitas Terbaru'), findsOneWidget);
        expect(find.text('Lihat Semua'), findsOneWidget);
        expect(find.text('Transaksi #TRX-101'), findsOneWidget);
        expect(find.text('Rp 55.000'), findsOneWidget);
      },
    );

    testWidgets(
      'Custom outletName is shown, Dapur KDS is unlocked, and tapping WA Bot in free plan opens upgrade sheet',
      (tester) async {
        bool kdsOpened = false;
        final summary = OperationalSummary(lastUpdatedAt: fixedTime);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(
                state: DashboardState.success(summary),
                outletName: 'Martabak Pusat',
                planTier: PlanTier.free,
                kdsEnabled: true,
                onNavigateToKds: () => kdsOpened = true,
              ),
            ),
          ),
        );

        expect(find.text('Martabak Pusat'), findsOneWidget);

        await tester.tap(find.byKey(const Key('quick-menu-kds')));
        await tester.pumpAndSettle();
        expect(kdsOpened, isTrue);

        await tester.tap(find.byKey(const Key('quick-menu-wa-bot')));
        await tester.pumpAndSettle();
        expect(find.text('WhatsApp Bot Otomatis'), findsOneWidget);
      },
    );

    testWidgets(
      'Unlocked Pro plan hides LockedFeatureBadge and triggers onNavigateToKds',
      (tester) async {
        bool kdsOpened = false;
        final summary = OperationalSummary(lastUpdatedAt: fixedTime);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(
                state: DashboardState.success(summary),
                planTier: PlanTier.pro,
                onNavigateToKds: () => kdsOpened = true,
              ),
            ),
          ),
        );

        expect(find.byType(LockedFeatureBadge), findsNothing);
        await tester.tap(find.byKey(const Key('quick-menu-kds')));
        await tester.pump();
        expect(kdsOpened, isTrue);
      },
    );

    testWidgets(
      'Stale and offline warnings are displayed when summary is stale or offline',
      (tester) async {
        final baseSummary = OperationalSummary(
          pendingCount: 1,
          lastUpdatedAt: fixedTime,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(
                state: DashboardState.success(baseSummary.copyWith(isStale: true)),
              ),
            ),
          ),
        );
        expect(find.textContaining('Data Usang:'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(
                state: DashboardState.success(baseSummary.copyWith(isOffline: true)),
              ),
            ),
          ),
        );
        expect(find.textContaining('Mode Offline:'), findsOneWidget);
        expect(find.text('Offline • Terakhir: 14:30'), findsOneWidget);
      },
    );

    testWidgets(
      'Quick menu navigation works inside AppShell',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const AppShell()),
        );

        expect(find.text('Selamat datang,'), findsOneWidget);

        // Tap Kasir quick menu tile
        await tester.tap(find.byKey(const Key('quick-menu-kasir')));
        await tester.pumpAndSettle();
        expect(find.byType(PosDestinationView), findsOneWidget);
        expect(find.text('Kasir — Buat Pesanan'), findsNothing);

        // Return to Beranda tab
        await tester.tap(find.text('Beranda'));
        await tester.pumpAndSettle();
        expect(find.text('Total Penjualan Hari Ini'), findsOneWidget);

        // Tap Lihat Semua -> Transaksi
        await tester.ensureVisible(find.byKey(const Key('beranda-lihat-semua')));
        await tester.tap(find.byKey(const Key('beranda-lihat-semua')));
        await tester.pumpAndSettle();
        expect(find.text('Antrean Dapur'), findsOneWidget);
      },
    );

    testWidgets('Loading state displays AppLoadingState', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: DashboardView(state: DashboardState.loading()),
          ),
        ),
      );

      expect(find.byType(AppLoadingState), findsOneWidget);
      expect(
        find.text('Memuat ringkasan operasional kasir...'),
        findsOneWidget,
      );
    });

    testWidgets(
      'Empty state displays AppEmptyState with action button',
      (tester) async {
        bool actionTriggered = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(
                state: const DashboardState.empty(),
                onNavigateToPos: () => actionTriggered = true,
              ),
            ),
          ),
        );

        expect(find.byType(AppEmptyState), findsOneWidget);
        expect(find.text('Tidak Ada Pesanan Aktif'), findsOneWidget);

        await tester.tap(find.text('Buat Pesanan Baru'));
        await tester.pump();
        expect(actionTriggered, isTrue);
      },
    );

    testWidgets(
      'Error state displays AppErrorState and retry works',
      (tester) async {
        bool retried = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(
                state: const DashboardState.error(
                  'Koneksi timeout ke server lokal',
                ),
                onRefresh: () => retried = true,
              ),
            ),
          ),
        );

        expect(find.byType(AppErrorState), findsOneWidget);
        expect(find.text('Koneksi timeout ke server lokal'), findsOneWidget);

        await tester.tap(find.text('Coba Lagi'));
        await tester.pump();
        expect(retried, isTrue);
      },
    );

    testWidgets(
      'Responsive layout on mobile and desktop without overflow',
      (tester) async {
        final summary = OperationalSummary(
          totalRevenue: 850000,
          lastUpdatedAt: fixedTime,
        );

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DashboardView(state: DashboardState.success(summary)),
            ),
          ),
        );
        expect(tester.takeException(), isNull);

        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
