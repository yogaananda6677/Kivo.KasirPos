import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../menu/models/topping_item.dart';
import 'local_database.dart';

/// Repository managing the dedicated SQLite `toppings` table for Prasmanan mode.
class ToppingLocalRepository {
  ToppingLocalRepository(this._localDb);

  final LocalDatabase _localDb;

  static const List<ToppingItem> defaultToppings = [
    ToppingItem(
      id: 'top-kerupuk',
      code: 'PRS-001',
      name: 'Kerupuk',
      category: 'Kerupuk',
      priceIdr: 1000,
      stockQty: 120,
      unit: 'sendok',
    ),
    ToppingItem(
      id: 'top-makaroni',
      code: 'PRS-002',
      name: 'Makaroni',
      category: 'Kerupuk',
      priceIdr: 1000,
      stockQty: 120,
      unit: 'sendok',
    ),
    ToppingItem(
      id: 'top-sayur-sawi',
      code: 'PRS-003',
      name: 'Sayur Sawi',
      category: 'Sayuran',
      priceIdr: 1000,
      stockQty: 100,
      unit: 'porsi',
    ),
    ToppingItem(
      id: 'top-telur',
      code: 'PRS-004',
      name: 'Telur Ayam',
      category: 'Protein',
      priceIdr: 3000,
      stockQty: 50,
      unit: 'butir',
    ),
    ToppingItem(
      id: 'top-bakso',
      code: 'PRS-005',
      name: 'Bakso',
      category: 'Protein',
      priceIdr: 1500,
      stockQty: 100,
      unit: 'pcs',
    ),
    ToppingItem(
      id: 'top-sosis',
      code: 'PRS-006',
      name: 'Sosis',
      category: 'Frozen Food',
      priceIdr: 1500,
      stockQty: 100,
      unit: 'pcs',
    ),
    ToppingItem(
      id: 'top-dumpling-keju',
      code: 'PRS-007',
      name: 'Dumpling Keju',
      category: 'Frozen Food',
      priceIdr: 2000,
      stockQty: 80,
      unit: 'pcs',
    ),
    ToppingItem(
      id: 'top-chikuwa',
      code: 'PRS-008',
      name: 'Chikuwa',
      category: 'Frozen Food',
      priceIdr: 1500,
      stockQty: 80,
      unit: 'pcs',
    ),
    ToppingItem(
      id: 'top-mie-kuning',
      code: 'PRS-009',
      name: 'Mie Kuning',
      category: 'Mie',
      priceIdr: 1500,
      stockQty: 90,
      unit: 'porsi',
    ),
  ];

  /// Fetches toppings from SQLite. Set [activeOnly] to `true` for Kasir Prasmanan.
  Future<List<ToppingItem>> getToppings({bool activeOnly = false}) async {
    final db = await _localDb.database;
    final rows = await db.query(
      'toppings',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'category ASC, name ASC',
    );
    return rows.map(ToppingItem.fromMap).toList();
  }

  /// Seeds default Prasmanan toppings once if the `toppings` table is empty.
  Future<List<ToppingItem>> ensureDefaultToppings() async {
    final existing = await getToppings();
    if (existing.isNotEmpty) return existing;

    final db = await _localDb.database;
    await db.transaction((txn) async {
      for (final item in defaultToppings) {
        await txn.insert(
          'toppings',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
    return getToppings();
  }

  /// Inserts or updates a [ToppingItem].
  Future<void> upsertTopping(ToppingItem item) async {
    final db = await _localDb.database;
    await db.insert(
      'toppings',
      item.copyWith(updatedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Soft-archives or restores a topping (`is_active = 0` or `1`).
  Future<void> setToppingActive(String id, bool isActive) async {
    final db = await _localDb.database;
    await db.update(
      'toppings',
      {
        'is_active': isActive ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Adjusts topping stock by [delta] (clamped at 0) and returns the new quantity.
  Future<int?> adjustToppingStock(
    String id,
    int delta, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _localDb.database;
    final rows = await db.query(
      'toppings',
      columns: ['stock_qty'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final current = (rows.first['stock_qty'] as num?)?.toInt() ?? 0;
    final nextQty = max(0, current + delta);
    await db.update(
      'toppings',
      {
        'stock_qty': nextQty,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    return nextQty;
  }
}
