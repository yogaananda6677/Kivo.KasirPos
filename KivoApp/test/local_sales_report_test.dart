import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/cart/models/cart_item.dart';
import 'package:pesenhub_app/connectivity/connectivity_controller.dart';
import 'package:pesenhub_app/core/plan_entitlement.dart';
import 'package:pesenhub_app/data/local/local_database.dart';
import 'package:pesenhub_app/data/local/transaction_local_repository.dart';
import 'package:pesenhub_app/finance/views/local_sales_report_view.dart';
import 'package:pesenhub_app/menu/models/menu_item.dart';
import 'package:pesenhub_app/shell/app_shell.dart';
import 'package:pesenhub_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<({LocalDatabase db, Directory tempDir})> createTempDb() async {
    final tempDir = await Directory.systemTemp.createTemp(
      'kivo_sales_report_test_',
    );
    final db = LocalDatabase(
      customPath: p.join(tempDir.path, 'test_sales_report.db'),
      customFactory: databaseFactoryFfi,
    );
    await db.database;
    return (db: db, tempDir: tempDir);
  }

  Future<void> insertTx(
    LocalDatabase localDb, {
    required String id,
    required int totalIdr,
    required DateTime createdAt,
    String paymentStatus = 'PAID',
  }) async {
    final db = await localDb.database;
    await db.insert('transactions', {
      'id': id,
      'local_order_no': '#$id',
      'source': 'kasir',
      'payment_method': 'cash',
      'payment_status': paymentStatus,
      'subtotal_idr': totalIdr,
      'discount_idr': 0,
      'total_idr': totalIdr,
      'paid_idr': totalIdr,
      'change_idr': 0,
      'created_at': createdAt.toIso8601String(),
      'sync_status': 'local_only',
    });
  }

  group('TransactionLocalRepository financial recap queries', () {
    late Directory tempDir;
    late LocalDatabase localDb;
    late TransactionLocalRepository repo;

    setUp(() async {
      final setup = await createTempDb();
      localDb = setup.db;
      tempDir = setup.tempDir;
      repo = TransactionLocalRepository(localDb);
    });

    tearDown(() async {
      final db = await localDb.database;
      await db.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('getTodaySalesTotal sums only today PAID transactions', () async {
      final now = DateTime(2026, 11, 27, 14, 30);
      await insertTx(
        localDb,
        id: 't1',
        totalIdr: 25000,
        createdAt: DateTime(2026, 11, 27, 9, 0),
      );
      await insertTx(
        localDb,
        id: 't2',
        totalIdr: 45000,
        createdAt: DateTime(2026, 11, 27, 13, 15),
      );
      await insertTx(
        localDb,
        id: 't3',
        totalIdr: 99000,
        createdAt: DateTime(2026, 11, 27, 11, 0),
        paymentStatus: 'UNPAID',
      );
      await insertTx(
        localDb,
        id: 't4',
        totalIdr: 60000,
        createdAt: DateTime(2026, 11, 26, 20, 0),
      );

      final total = await repo.getTodaySalesTotal(now: now);
      expect(total, 70000);
    });

    test(
      'getSalesReportSummary aggregates today, last7Days, and thisMonth',
      () async {
        final now = DateTime(2026, 11, 27, 15, 0);
        await insertTx(
          localDb,
          id: 'today-1',
          totalIdr: 30000,
          createdAt: DateTime(2026, 11, 27, 10, 0),
        );
        await insertTx(
          localDb,
          id: 'week-1',
          totalIdr: 50000,
          createdAt: DateTime(2026, 11, 24, 16, 0),
        );
        await insertTx(
          localDb,
          id: 'month-1',
          totalIdr: 120000,
          createdAt: DateTime(2026, 11, 2, 12, 0),
        );

        final todaySummary = await repo.getSalesReportSummary(
          ReportRange.today,
          now: now,
        );
        expect(todaySummary.totalSalesIdr, 30000);
        expect(todaySummary.transactionCount, 1);
        expect(todaySummary.buckets.length, 4);
        expect(todaySummary.buckets[1].salesIdr, 30000);

        final weekSummary = await repo.getSalesReportSummary(
          ReportRange.last7Days,
          now: now,
        );
        expect(weekSummary.totalSalesIdr, 80000);
        expect(weekSummary.transactionCount, 2);
        expect(weekSummary.buckets.length, 7);
        expect(weekSummary.buckets.last.salesIdr, 30000);

        final monthSummary = await repo.getSalesReportSummary(
          ReportRange.thisMonth,
          now: now,
        );
        expect(monthSummary.totalSalesIdr, 200000);
        expect(monthSummary.transactionCount, 3);
        expect(monthSummary.buckets.length, 5);
        expect(monthSummary.buckets.first.salesIdr, 120000);
      },
    );

    test(
      'recordCashFlow records income & expense and updates netCashFlowIdr',
      () async {
        final now = DateTime.now();
        await repo.recordCashFlow(
          type: 'income',
          category: 'Penjualan Kasir',
          amountIdr: 150000,
          note: 'Shift pagi',
          createdAt: now,
        );
        await repo.recordCashFlow(
          type: 'expense',
          category: 'Bahan Baku',
          amountIdr: 40000,
          note: 'Beli es batu',
          createdAt: now,
        );

        final summary = await repo.getSalesReportSummary(
          ReportRange.today,
          now: now,
        );
        expect(summary.totalIncomeIdr, 150000);
        expect(summary.totalExpenseIdr, 40000);
        expect(summary.netCashFlowIdr, 110000);
        expect(summary.recentCashFlows.length, 2);
      },
    );
  });

  Future<void> pumpForDb(WidgetTester tester, {int steps = 15}) async {
    await tester.pump();
    for (var i = 0; i < steps; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  group('LocalSalesReportView widget tests', () {
    testWidgets(
      'renders chart, metrics, range switch, and manual cash flow recording',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        late LocalDatabase localDb;
        late Directory tempDir;
        late TransactionLocalRepository repo;

        const kopi = MenuItem(
          id: 'prod-1',
          categoryId: 'cat-1',
          sku: 'K-01',
          name: 'Kopi Susu',
          priceAmount: 20000,
          isAvailable: true,
        );

        await tester.runAsync(() async {
          final setup = await createTempDb();
          localDb = setup.db;
          tempDir = setup.tempDir;
          repo = TransactionLocalRepository(localDb);
          await repo.recordOfflineCheckout(
            items: const [
              CartItem(
                id: 'ci-1',
                menuItem: kopi,
                modifierSummary: '',
                selectedOptionIds: {},
                quantity: 2,
                unitPrice: 20000,
              ),
            ],
            paymentMethod: OfflinePaymentMethod.cash,
            subtotalIdr: 40000,
            totalIdr: 40000,
            paidIdr: 50000,
            stockTrackingEnabled: false,
          );
        });

        addTearDown(() async {
          await tester.runAsync(() async {
            final db = await localDb.database;
            await db.close();
            if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
          });
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: LocalSalesReportView(transactionRepository: repo),
            ),
          ),
        );
        await pumpForDb(tester);

        expect(find.text('Laporan Penjualan'), findsOneWidget);
        expect(find.text('Lokal Offline'), findsOneWidget);
        expect(find.byKey(const Key('sales-bar-chart-card')), findsOneWidget);
        expect(find.text('Rp 40.000'), findsWidgets);
        expect(find.text('1'), findsOneWidget);

        // Switch range to Hari Ini
        await tester.tap(find.byKey(const Key('report-range-selector')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.byKey(const Key('report-range-option-today')));
        await pumpForDb(tester);
        expect(find.text('Grafik Omzet Hari Ini'), findsOneWidget);

        // Open manual cash flow modal and record an expense
        await tester.ensureVisible(
          find.byKey(const Key('add-cash-flow-btn')),
        );
        await tester.tap(find.byKey(const Key('add-cash-flow-btn')));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));

        await tester.enterText(
          find.byKey(const Key('cash-flow-amount-input')),
          '15000',
        );
        await tester.enterText(
          find.byKey(const Key('cash-flow-note-input')),
          'Beli gula aren',
        );
        await tester.ensureVisible(
          find.byKey(const Key('cash-flow-save-btn')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('cash-flow-save-btn')));
        for (var i = 0; i < 60; i++) {
          await pumpForDb(tester, steps: 2);
          final finder = find.byKey(const Key('report-expense-value'));
          if (finder.evaluate().isNotEmpty &&
              tester.widget<Text>(finder).data == 'Rp 15.000') {
            break;
          }
        }
        await tester.pump(const Duration(milliseconds: 350));

        // Net cash flow = 40.000 (income from checkout) - 15.000 = 25.000
        expect(
          tester
              .widget<Text>(find.byKey(const Key('report-expense-value')))
              .data,
          'Rp 15.000',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('report-net-cashflow-value')))
              .data,
          'Rp 25.000',
        );
        expect(find.textContaining('Beli gula aren'), findsOneWidget);
      },
    );

    testWidgets(
      'AppShell free plan shows real local today sales on Beranda HeroSalesCard',
      (tester) async {
        late LocalDatabase localDb;
        late Directory tempDir;
        late TransactionLocalRepository repo;

        await tester.runAsync(() async {
          final setup = await createTempDb();
          localDb = setup.db;
          tempDir = setup.tempDir;
          repo = TransactionLocalRepository(localDb);
          await insertTx(
            localDb,
            id: 'hero-1',
            totalIdr: 85000,
            createdAt: DateTime.now(),
          );
        });

        addTearDown(() async {
          await tester.runAsync(() async {
            final db = await localDb.database;
            await db.close();
            if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
          });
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
              connectivityController: connectivity,
              transactionRepository: repo,
              localDatabase: localDb,
            ),
          ),
        );
        await pumpForDb(tester);

        expect(find.text('Total Penjualan Hari Ini'), findsOneWidget);
        expect(find.text('Rp 85.000'), findsOneWidget);
      },
    );
  });
}

class _OfflineConnectivityMonitor implements ConnectivityMonitor {
  @override
  Stream<bool> get changes => const Stream<bool>.empty();

  @override
  Future<bool> isOnline() async => false;
}
