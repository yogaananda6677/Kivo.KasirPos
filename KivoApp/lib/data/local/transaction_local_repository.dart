import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../cart/models/cart_item.dart';
import '../../queue/models/queue_order.dart';
import '../../queue/models/queue_order_item.dart';
import 'local_database.dart';
import 'menu_local_repository.dart';
import 'topping_local_repository.dart';

/// Offline payment method identifiers stored in SQLite `transactions`.
abstract final class OfflinePaymentMethod {
  static const String cash = 'cash';
  static const String staticQris = 'static_qris';
  static const String manualTransfer = 'manual_transfer';

  static String labelOf(String method) {
    switch (method) {
      case cash:
        return 'Tunai';
      case staticQris:
      case manualTransfer:
        return 'QRIS Statis';
      default:
        return method;
    }
  }
}

/// Line item belonging to a [LocalTransaction].
class LocalTransactionItem {
  final String id;
  final String transactionId;
  final String productId;
  final String productName;
  final int qty;
  final int unitPriceIdr;
  final String? modifiersJson;
  final String? notes;

  const LocalTransactionItem({
    required this.id,
    required this.transactionId,
    required this.productId,
    required this.productName,
    required this.qty,
    required this.unitPriceIdr,
    this.modifiersJson,
    this.notes,
  });

  int get lineTotalIdr => unitPriceIdr * qty;

  Map<String, Object?> toMap() => {
        'id': id,
        'transaction_id': transactionId,
        'product_id': productId,
        'product_name': productName,
        'qty': qty,
        'unit_price_idr': unitPriceIdr,
        'modifiers_json': modifiersJson,
        'notes': notes,
      };

  factory LocalTransactionItem.fromMap(Map<String, Object?> map) {
    return LocalTransactionItem(
      id: map['id'] as String,
      transactionId: map['transaction_id'] as String,
      productId: map['product_id'] as String,
      productName: map['product_name'] as String,
      qty: (map['qty'] as num).toInt(),
      unitPriceIdr: (map['unit_price_idr'] as num).toInt(),
      modifiersJson: map['modifiers_json'] as String?,
      notes: map['notes'] as String?,
    );
  }
}

/// Persisted offline POS transaction in SQLite `transactions`.
class LocalTransaction {
  final String id;
  final String localOrderNo;
  final String source;
  final String paymentMethod;
  final String paymentStatus;
  final int subtotalIdr;
  final int discountIdr;
  final int totalIdr;
  final int paidIdr;
  final int changeIdr;
  final String? customerName;
  final String? note;
  final DateTime createdAt;
  final String syncStatus;
  final bool kdsEnabled;
  final String orderStatus;
  final String? paymentProofPath;
  final List<LocalTransactionItem> items;

  const LocalTransaction({
    required this.id,
    required this.localOrderNo,
    this.source = 'kasir',
    required this.paymentMethod,
    this.paymentStatus = 'PAID',
    required this.subtotalIdr,
    this.discountIdr = 0,
    required this.totalIdr,
    required this.paidIdr,
    this.changeIdr = 0,
    this.customerName,
    this.note,
    required this.createdAt,
    this.syncStatus = 'local_only',
    this.kdsEnabled = false,
    this.orderStatus = 'COMPLETED',
    this.paymentProofPath,
    this.items = const [],
  });

  String get paymentMethodLabel =>
      OfflinePaymentMethod.labelOf(paymentMethod);

  /// Converts this local transaction to a [QueueOrder] so Dashboard, KDS, and
  /// Riwayat views reflect offline `free` plan sales immediately.
  QueueOrder toQueueOrder() {
    return QueueOrder(
      id: id,
      orderNumber: localOrderNo,
      customerName: (customerName != null && customerName!.trim().isNotEmpty)
          ? customerName!.trim()
          : 'Pelanggan Umum',
      customerPhone: '',
      source: 'CASHIER_MANUAL',
      orderStatus: orderStatus,
      paymentStatus: paymentStatus,
      paymentMethod:
          paymentMethod == OfflinePaymentMethod.cash ? 'CASH' : 'QRIS',
      isTakeaway: true,
      takeawayNotes: note,
      paymentProofPath: paymentProofPath,
      subtotalAmount: subtotalIdr,
      discountAmount: discountIdr,
      items: items
          .map(
            (i) => QueueOrderItem(
              name: i.productName,
              quantity: i.qty,
              unitPrice: i.unitPriceIdr,
              notes: i.notes,
            ),
          )
          .toList(),
      createdAt: createdAt,
      version: 1,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'local_order_no': localOrderNo,
        'source': source,
        'payment_method': paymentMethod,
        'payment_status': paymentStatus,
        'subtotal_idr': subtotalIdr,
        'discount_idr': discountIdr,
        'total_idr': totalIdr,
        'paid_idr': paidIdr,
        'change_idr': changeIdr,
        'customer_name': customerName,
        'note': note,
        'created_at': createdAt.toIso8601String(),
        'sync_status': syncStatus,
        'kds_enabled': kdsEnabled ? 1 : 0,
        'order_status': orderStatus,
        'payment_proof_path': paymentProofPath,
      };

  factory LocalTransaction.fromMap(
    Map<String, Object?> map, {
    List<LocalTransactionItem> items = const [],
  }) {
    return LocalTransaction(
      id: map['id'] as String,
      localOrderNo: map['local_order_no'] as String,
      source: (map['source'] as String?) ?? 'kasir',
      paymentMethod: map['payment_method'] as String,
      paymentStatus: map['payment_status'] as String,
      subtotalIdr: (map['subtotal_idr'] as num).toInt(),
      discountIdr: (map['discount_idr'] as num?)?.toInt() ?? 0,
      totalIdr: (map['total_idr'] as num).toInt(),
      paidIdr: (map['paid_idr'] as num).toInt(),
      changeIdr: (map['change_idr'] as num?)?.toInt() ?? 0,
      customerName: map['customer_name'] as String?,
      note: map['note'] as String?,
      createdAt:
          DateTime.tryParse(map['created_at'] as String) ?? DateTime.now(),
      syncStatus: (map['sync_status'] as String?) ?? 'local_only',
      kdsEnabled: ((map['kds_enabled'] as num?)?.toInt() ?? 0) == 1,
      orderStatus: (map['order_status'] as String?) ?? 'COMPLETED',
      paymentProofPath: map['payment_proof_path'] as String?,
      items: items,
    );
  }
}

/// Income or expense record in SQLite `cash_flows`.
class CashFlowEntry {
  final String id;
  final String type; // 'income' | 'expense'
  final String category;
  final int amountIdr;
  final String? note;
  final String? referenceId;
  final DateTime createdAt;

  const CashFlowEntry({
    required this.id,
    required this.type,
    required this.category,
    required this.amountIdr,
    this.note,
    this.referenceId,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'type': type,
        'category': category,
        'amount_idr': amountIdr,
        'note': note,
        'reference_id': referenceId,
        'created_at': createdAt.toIso8601String(),
      };

  factory CashFlowEntry.fromMap(Map<String, Object?> map) {
    return CashFlowEntry(
      id: map['id'] as String,
      type: map['type'] as String,
      category: map['category'] as String,
      amountIdr: (map['amount_idr'] as num).toInt(),
      note: map['note'] as String?,
      referenceId: map['reference_id'] as String?,
      createdAt:
          DateTime.tryParse(map['created_at'] as String) ?? DateTime.now(),
    );
  }
}

/// Repository for offline `free`-plan checkout transactions and cash flow logs.
class TransactionLocalRepository {
  TransactionLocalRepository(
    this._localDb, {
    MenuLocalRepository? menuRepository,
  }) : _menuRepository = menuRepository ?? MenuLocalRepository(_localDb);

  final LocalDatabase _localDb;
  final MenuLocalRepository _menuRepository;

  /// Returns the next sequential customer counter for today (`count + 1`),
  /// used as the default customer name (`Customer 1`, `Customer 2`, ...).
  Future<int> getNextCustomerSequence() async {
    final db = await _localDb.database;
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM transactions WHERE created_at >= ?',
      [dayStart.toIso8601String()],
    );
    final count = (rows.first['cnt'] as num?)?.toInt() ?? 0;
    return count + 1;
  }

  /// Records an offline Kasir checkout atomically in SQLite:
  /// - Inserts into `transactions` (`sync_status = 'local_only'`, `payment_status = 'PAID'`)
  /// - Inserts into `transaction_items`
  /// - Inserts an `income` entry into `cash_flows`
  /// - Decrements `stock_qty` via [MenuLocalRepository.adjustProductStock] when
  ///   [stockTrackingEnabled] is `true`.
  Future<LocalTransaction> recordOfflineCheckout({
    required List<CartItem> items,
    required String paymentMethod,
    required int subtotalIdr,
    int discountIdr = 0,
    required int totalIdr,
    required int paidIdr,
    String? customerName,
    String? note,
    String? paymentProofPath,
    bool stockTrackingEnabled = true,
    bool kdsEnabled = false,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Keranjang tidak boleh kosong saat checkout.');
    }
    if (paymentMethod == OfflinePaymentMethod.cash && paidIdr < totalIdr) {
      throw ArgumentError('Uang diterima kurang dari total tagihan.');
    }

    final db = await _localDb.database;
    final now = DateTime.now();
    final txId = _generateUuid();
    final changeIdr = paymentMethod == OfflinePaymentMethod.cash
        ? max(0, paidIdr - totalIdr)
        : 0;
    final effectivePaidIdr =
        paymentMethod == OfflinePaymentMethod.cash ? paidIdr : totalIdr;

    final tx = await db.transaction((txn) async {
      final countResult = await txn.rawQuery(
        'SELECT COUNT(*) AS cnt FROM transactions',
      );
      final existingCount =
          (countResult.first['cnt'] as num?)?.toInt() ?? 0;
      final localOrderNo = '#${1001 + existingCount}';

      final txItems = items.map((item) {
        final modifiersPayload = item.selectedOptionIds.isEmpty
            ? null
            : jsonEncode({
                'summary': item.modifierSummary,
                'option_ids': item.selectedOptionIds.map(
                  (k, v) => MapEntry(k, v.toList()),
                ),
                'option_quantities': item.selectedOptionQuantities,
              });
        final combinedNotes = [
          if (item.modifierSummary.trim().isNotEmpty)
            item.modifierSummary.trim(),
          if (item.notes.trim().isNotEmpty) item.notes.trim(),
        ].join(' • ');

        return LocalTransactionItem(
          id: _generateUuid(),
          transactionId: txId,
          productId: item.menuItem.id,
          productName: item.menuItem.name,
          qty: item.quantity,
          unitPriceIdr: item.unitPrice,
          modifiersJson: modifiersPayload,
          notes: combinedNotes.isEmpty ? null : combinedNotes,
        );
      }).toList();

      final transaction = LocalTransaction(
        id: txId,
        localOrderNo: localOrderNo,
        source: 'kasir',
        paymentMethod: paymentMethod,
        paymentStatus: 'PAID',
        subtotalIdr: subtotalIdr,
        discountIdr: discountIdr,
        totalIdr: totalIdr,
        paidIdr: effectivePaidIdr,
        changeIdr: changeIdr,
        customerName: customerName,
        note: note,
        createdAt: now,
        syncStatus: 'local_only',
        kdsEnabled: kdsEnabled,
        orderStatus: kdsEnabled ? 'PENDING' : 'COMPLETED',
        paymentProofPath: paymentProofPath,
        items: txItems,
      );

      await txn.insert(
        'transactions',
        transaction.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      for (final txItem in txItems) {
        await txn.insert(
          'transaction_items',
          txItem.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      final cashFlow = CashFlowEntry(
        id: _generateUuid(),
        type: 'income',
        category: 'Penjualan Kasir',
        amountIdr: totalIdr,
        note:
            'Pembayaran ${OfflinePaymentMethod.labelOf(paymentMethod)} $localOrderNo',
        referenceId: txId,
        createdAt: now,
      );

      await txn.insert(
        'cash_flows',
        cashFlow.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      return transaction;
    });

    if (stockTrackingEnabled) {
      for (final item in items) {
        if (item.toppingComponents.isNotEmpty) {
          final toppingRepo = ToppingLocalRepository(_localDb);
          for (final comp in item.toppingComponents) {
            await toppingRepo.adjustToppingStock(
              comp.toppingId,
              -(comp.quantity * item.quantity),
            );
          }
        } else {
          await _menuRepository.adjustProductStock(
            item.menuItem.id,
            -item.quantity,
          );
        }
      }
    }

    return tx;
  }

  /// Fetches persisted local transactions, optionally filtered by date range.
  Future<List<LocalTransaction>> getTransactions({
    DateTime? from,
    DateTime? to,
  }) async {
    final db = await _localDb.database;
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (from != null) {
      whereParts.add('created_at >= ?');
      whereArgs.add(from.toIso8601String());
    }
    if (to != null) {
      whereParts.add('created_at <= ?');
      whereArgs.add(to.toIso8601String());
    }

    final txRows = await db.query(
      'transactions',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'created_at DESC',
    );

    final result = <LocalTransaction>[];
    for (final row in txRows) {
      final txId = row['id'] as String;
      final itemRows = await db.query(
        'transaction_items',
        where: 'transaction_id = ?',
        whereArgs: [txId],
      );
      final items = itemRows.map(LocalTransactionItem.fromMap).toList();
      result.add(LocalTransaction.fromMap(row, items: items));
    }
    return result;
  }

  /// Fetches a single local transaction with its items by [id].
  Future<LocalTransaction?> getTransactionById(String id) async {
    final db = await _localDb.database;
    final rows = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final itemRows = await db.query(
      'transaction_items',
      where: 'transaction_id = ?',
      whereArgs: [id],
    );
    return LocalTransaction.fromMap(
      rows.first,
      items: itemRows.map(LocalTransactionItem.fromMap).toList(),
    );
  }

  /// Fetches cash flow entries, optionally filtered by date range.
  Future<List<CashFlowEntry>> getCashFlows({
    DateTime? from,
    DateTime? to,
  }) async {
    final db = await _localDb.database;
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (from != null) {
      whereParts.add('created_at >= ?');
      whereArgs.add(from.toIso8601String());
    }
    if (to != null) {
      whereParts.add('created_at <= ?');
      whereArgs.add(to.toIso8601String());
    }

    final rows = await db.query(
      'cash_flows',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'created_at DESC',
    );
    return rows.map(CashFlowEntry.fromMap).toList();
  }

  /// Records a manual income or expense entry into local SQLite `cash_flows`.
  Future<CashFlowEntry> recordCashFlow({
    required String type,
    required String category,
    required int amountIdr,
    String? note,
    DateTime? createdAt,
  }) async {
    if (type != 'income' && type != 'expense') {
      throw ArgumentError('Tipe arus kas harus income atau expense.');
    }
    final trimmedCategory = category.trim();
    if (trimmedCategory.isEmpty) {
      throw ArgumentError('Kategori tidak boleh kosong.');
    }
    if (amountIdr <= 0) {
      throw ArgumentError('Nominal harus lebih dari 0.');
    }

    final db = await _localDb.database;
    final entry = CashFlowEntry(
      id: _generateUuid(),
      type: type,
      category: trimmedCategory,
      amountIdr: amountIdr,
      note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
      createdAt: createdAt ?? DateTime.now(),
    );

    await db.insert(
      'cash_flows',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return entry;
  }

  /// Returns today's total PAID sales in IDR from local SQLite `transactions`.
  Future<int> getTodaySalesTotal({DateTime? now}) async {
    final ref = now ?? DateTime.now();
    final start = DateTime(ref.year, ref.month, ref.day);
    final end = DateTime(ref.year, ref.month, ref.day, 23, 59, 59, 999);
    final db = await _localDb.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(total_idr), 0) AS total '
      'FROM transactions '
      'WHERE payment_status = ? AND created_at >= ? AND created_at <= ?',
      ['PAID', start.toIso8601String(), end.toIso8601String()],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  /// Computes a local offline financial recap & sales report for [range].
  Future<SalesReportSummary> getSalesReportSummary(
    ReportRange range, {
    DateTime? now,
  }) async {
    final ref = now ?? DateTime.now();
    final endOfToday = DateTime(ref.year, ref.month, ref.day, 23, 59, 59, 999);
    final DateTime from;
    final DateTime to = endOfToday;
    final DateTime prevFrom;
    final DateTime prevTo;

    switch (range) {
      case ReportRange.today:
        from = DateTime(ref.year, ref.month, ref.day);
        prevFrom = from.subtract(const Duration(days: 1));
        prevTo = DateTime(
          prevFrom.year,
          prevFrom.month,
          prevFrom.day,
          23,
          59,
          59,
          999,
        );
        break;
      case ReportRange.last7Days:
        from = DateTime(ref.year, ref.month, ref.day).subtract(
          const Duration(days: 6),
        );
        prevFrom = from.subtract(const Duration(days: 7));
        prevTo = from.subtract(const Duration(milliseconds: 1));
        break;
      case ReportRange.thisMonth:
        from = DateTime(ref.year, ref.month, 1);
        prevFrom = DateTime(ref.year, ref.month - 1, 1);
        prevTo = from.subtract(const Duration(milliseconds: 1));
        break;
    }

    final db = await _localDb.database;
    final txRows = await db.query(
      'transactions',
      columns: ['id', 'total_idr', 'created_at'],
      where: 'payment_status = ? AND created_at >= ? AND created_at <= ?',
      whereArgs: ['PAID', from.toIso8601String(), to.toIso8601String()],
      orderBy: 'created_at ASC',
    );

    final prevRows = await db.rawQuery(
      'SELECT COALESCE(SUM(total_idr), 0) AS total '
      'FROM transactions '
      'WHERE payment_status = ? AND created_at >= ? AND created_at <= ?',
      ['PAID', prevFrom.toIso8601String(), prevTo.toIso8601String()],
    );
    final prevTotal = (prevRows.first['total'] as num?)?.toInt() ?? 0;

    int totalSalesIdr = 0;
    final txList = <({int totalIdr, DateTime createdAt})>[];
    for (final row in txRows) {
      final totalIdr = (row['total_idr'] as num?)?.toInt() ?? 0;
      final createdAt =
          DateTime.tryParse(row['created_at'] as String? ?? '') ?? ref;
      totalSalesIdr += totalIdr;
      txList.add((totalIdr: totalIdr, createdAt: createdAt));
    }

    final buckets = _buildBuckets(range, from, ref, txList);
    final int trendPercent;
    if (prevTotal > 0) {
      trendPercent = (((totalSalesIdr - prevTotal) * 100) / prevTotal).round();
    } else if (totalSalesIdr > 0) {
      trendPercent = 100;
    } else {
      trendPercent = 0;
    }

    final cashFlows = await getCashFlows(from: from, to: to);
    int totalIncomeIdr = 0;
    int totalExpenseIdr = 0;
    for (final cf in cashFlows) {
      if (cf.type == 'income') {
        totalIncomeIdr += cf.amountIdr;
      } else if (cf.type == 'expense') {
        totalExpenseIdr += cf.amountIdr;
      }
    }

    return SalesReportSummary(
      range: range,
      totalSalesIdr: totalSalesIdr,
      transactionCount: txList.length,
      trendPercent: trendPercent,
      buckets: buckets,
      totalIncomeIdr: totalIncomeIdr,
      totalExpenseIdr: totalExpenseIdr,
      recentCashFlows: cashFlows,
    );
  }

  static List<DailySalesBucket> _buildBuckets(
    ReportRange range,
    DateTime from,
    DateTime ref,
    List<({int totalIdr, DateTime createdAt})> txs,
  ) {
    const dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    switch (range) {
      case ReportRange.today:
        const labels = ['00-06', '06-12', '12-18', '18-24'];
        final totals = List<int>.filled(4, 0);
        final counts = List<int>.filled(4, 0);
        for (final tx in txs) {
          final slot = (tx.createdAt.hour ~/ 6).clamp(0, 3);
          totals[slot] += tx.totalIdr;
          counts[slot] += 1;
        }
        return List.generate(4, (i) {
          return DailySalesBucket(
            date: DateTime(ref.year, ref.month, ref.day, i * 6),
            label: labels[i],
            salesIdr: totals[i],
            transactionCount: counts[i],
          );
        });

      case ReportRange.last7Days:
        final totals = List<int>.filled(7, 0);
        final counts = List<int>.filled(7, 0);
        final startDay = DateTime(from.year, from.month, from.day);
        for (final tx in txs) {
          final txDay = DateTime(
            tx.createdAt.year,
            tx.createdAt.month,
            tx.createdAt.day,
          );
          final diff = txDay.difference(startDay).inDays;
          if (diff >= 0 && diff < 7) {
            totals[diff] += tx.totalIdr;
            counts[diff] += 1;
          }
        }
        return List.generate(7, (i) {
          final day = startDay.add(Duration(days: i));
          return DailySalesBucket(
            date: day,
            label: dayLabels[day.weekday - 1],
            salesIdr: totals[i],
            transactionCount: counts[i],
          );
        });

      case ReportRange.thisMonth:
        final daysInMonth = DateTime(ref.year, ref.month + 1, 0).day;
        final weekCount = ((daysInMonth - 1) ~/ 7) + 1;
        final totals = List<int>.filled(weekCount, 0);
        final counts = List<int>.filled(weekCount, 0);
        for (final tx in txs) {
          final weekIndex = ((tx.createdAt.day - 1) ~/ 7).clamp(
            0,
            weekCount - 1,
          );
          totals[weekIndex] += tx.totalIdr;
          counts[weekIndex] += 1;
        }
        return List.generate(weekCount, (i) {
          final dayNum = (i * 7) + 1;
          return DailySalesBucket(
            date: DateTime(ref.year, ref.month, dayNum),
            label: 'M${i + 1}',
            salesIdr: totals[i],
            transactionCount: counts[i],
          );
        });
    }
  }

  /// Updates the local KDS `order_status` for an offline transaction.
  Future<void> updateOrderStatus(String transactionId, String orderStatus) async {
    final db = await _localDb.database;
    await db.update(
      'transactions',
      {'order_status': orderStatus},
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  static String _generateUuid() {
    final random = Random();
    const hexDigits = '0123456789abcdef';
    final chars = List.generate(32, (_) => hexDigits[random.nextInt(16)]);
    chars[12] = '4';
    chars[16] = hexDigits[(random.nextInt(4)) + 8];
    return '${chars.sublist(0, 8).join()}-${chars.sublist(8, 12).join()}-${chars.sublist(12, 16).join()}-${chars.sublist(16, 20).join()}-${chars.sublist(20, 32).join()}';
  }
}

/// Supported date-range filters for offline `free`-plan sales reports.
enum ReportRange { today, last7Days, thisMonth }

extension ReportRangeExt on ReportRange {
  String get label {
    switch (this) {
      case ReportRange.today:
        return 'Hari Ini';
      case ReportRange.last7Days:
        return '7 Hari Terakhir';
      case ReportRange.thisMonth:
        return 'Bulan Ini';
    }
  }
}

/// Aggregated sales bucket for bar chart visualization.
class DailySalesBucket {
  final DateTime date;
  final String label;
  final int salesIdr;
  final int transactionCount;

  const DailySalesBucket({
    required this.date,
    required this.label,
    required this.salesIdr,
    this.transactionCount = 0,
  });
}

/// Local offline financial recap & sales report summary for a [ReportRange].
class SalesReportSummary {
  final ReportRange range;
  final int totalSalesIdr;
  final int transactionCount;
  final int trendPercent;
  final List<DailySalesBucket> buckets;
  final int totalIncomeIdr;
  final int totalExpenseIdr;
  final List<CashFlowEntry> recentCashFlows;

  const SalesReportSummary({
    required this.range,
    required this.totalSalesIdr,
    required this.transactionCount,
    this.trendPercent = 0,
    this.buckets = const [],
    this.totalIncomeIdr = 0,
    this.totalExpenseIdr = 0,
    this.recentCashFlows = const [],
  });

  const SalesReportSummary.empty({this.range = ReportRange.last7Days})
    : totalSalesIdr = 0,
      transactionCount = 0,
      trendPercent = 0,
      buckets = const [],
      totalIncomeIdr = 0,
      totalExpenseIdr = 0,
      recentCashFlows = const [];

  int get netCashFlowIdr => totalIncomeIdr - totalExpenseIdr;
}

