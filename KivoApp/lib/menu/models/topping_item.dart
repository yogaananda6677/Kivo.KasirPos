/// Represents a Prasmanan topping item stored in the dedicated SQLite `toppings` table.
class ToppingItem {
  final String id;
  final String code;
  final String name;
  final String category;
  final int priceIdr;
  final int stockQty;
  final String unit;
  final bool isActive;
  final DateTime? updatedAt;

  const ToppingItem({
    required this.id,
    this.code = '',
    required this.name,
    this.category = 'Umum',
    required this.priceIdr,
    this.stockQty = 0,
    this.unit = 'pcs',
    this.isActive = true,
    this.updatedAt,
  });

  ToppingItem copyWith({
    String? id,
    String? code,
    String? name,
    String? category,
    int? priceIdr,
    int? stockQty,
    String? unit,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return ToppingItem(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      category: category ?? this.category,
      priceIdr: priceIdr ?? this.priceIdr,
      stockQty: stockQty ?? this.stockQty,
      unit: unit ?? this.unit,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'code': code,
    'name': name,
    'category': category,
    'price_idr': priceIdr,
    'stock_qty': stockQty,
    'unit': unit,
    'is_active': isActive ? 1 : 0,
    'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
  };

  factory ToppingItem.fromMap(Map<String, Object?> map) {
    return ToppingItem(
      id: map['id'] as String,
      code: (map['code'] as String?) ?? '',
      name: map['name'] as String,
      category: (map['category'] as String?) ?? 'Umum',
      priceIdr: (map['price_idr'] as num?)?.toInt() ?? 0,
      stockQty: (map['stock_qty'] as num?)?.toInt() ?? 0,
      unit: (map['unit'] as String?) ?? 'pcs',
      isActive: ((map['is_active'] as num?)?.toInt() ?? 1) == 1,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'] as String)
          : null,
    );
  }
}
