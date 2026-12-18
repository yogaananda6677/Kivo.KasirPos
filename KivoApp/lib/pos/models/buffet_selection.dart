import '../../cart/models/cart_item.dart';
import '../../menu/models/menu_item.dart';
import '../../menu/models/topping_item.dart';

/// Represents a configured Prasmanan bowl/portion built from [ToppingItem]s,
/// modeled after `seblak_kasir`'s `BuffetSelection`.
class BuffetSelection {
  final Map<ToppingItem, int> items;
  final int portions;
  final String? spicyLevel;
  final int spicyLevelPrice;
  final String? brothType;
  final String notes;

  const BuffetSelection({
    required this.items,
    required this.portions,
    this.spicyLevel,
    this.spicyLevelPrice = 0,
    this.brothType,
    this.notes = '',
  });

  int get totalPerPortion {
    final itemsTotal = items.entries.fold<int>(
      0,
      (sum, entry) => sum + (entry.key.priceIdr * entry.value),
    );
    return itemsTotal + spicyLevelPrice;
  }

  int get total => totalPerPortion * portions;

  bool get isEmpty => items.values.every((qty) => qty <= 0);

  CartItem toCartItem({required String id}) {
    final activeEntries = items.entries.where((e) => e.value > 0).toList();
    final toppingNames = activeEntries
        .map((e) => '${e.key.name} (${e.value})')
        .join(', ');
    final summaryParts = <String>[
      if (toppingNames.isNotEmpty) toppingNames,
      if (spicyLevel != null && spicyLevel!.trim().isNotEmpty)
        spicyLevel!.trim(),
      if (brothType != null && brothType!.trim().isNotEmpty) brothType!.trim(),
    ];
    final noteParts = <String>[
      if (spicyLevel != null && spicyLevel!.trim().isNotEmpty)
        spicyLevel!.trim(),
      if (brothType != null && brothType!.trim().isNotEmpty) brothType!.trim(),
      if (notes.trim().isNotEmpty) notes.trim(),
    ];
    final combinedNotes = noteParts.join(' • ');

    return CartItem(
      id: id,
      menuItem: MenuItem(
        id: 'prasmanan-$id',
        categoryId: 'cat-prasmanan',
        sku: 'PRS-MIX',
        name: 'Prasmanan',
        priceAmount: totalPerPortion,
        isAvailable: true,
        stockQty: 999,
      ),
      modifierSummary: summaryParts.join(' • '),
      selectedOptionIds: const {},
      quantity: portions,
      unitPrice: totalPerPortion,
      notes: combinedNotes,
      toppingComponents: activeEntries
          .map(
            (e) => CartToppingComponent(
              toppingId: e.key.id,
              name: e.key.name,
              quantity: e.value,
              unitPrice: e.key.priceIdr,
              unit: e.key.unit,
            ),
          )
          .toList(),
    );
  }
}
