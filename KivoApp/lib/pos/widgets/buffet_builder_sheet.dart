import 'package:flutter/material.dart';

import '../../core/utils/currency_formatter.dart';
import '../../menu/models/topping_item.dart';
import '../../theme/app_colors.dart';
import '../models/buffet_selection.dart';

class SpicyLevelChoice {
  final String name;
  final int price;
  const SpicyLevelChoice(this.name, this.price);

  String get label => price == 0 ? name : '$name (+${CurrencyFormatter.formatRupiah(price)})';
}

/// Kivo-styled Prasmanan builder bottom sheet modeled after `seblak_kasir`'s
/// `_BuffetBuilderSheet`: lets the cashier pick toppings (`-`/`+`), portions,
/// spicy level, broth type, and notes, then adds the configured mix to cart.
class BuffetBuilderSheet extends StatefulWidget {
  final List<ToppingItem> toppings;
  final ValueChanged<BuffetSelection> onAdded;
  final bool showSpicyLevel;
  final bool showBrothType;
  final List<String> brothOptions;

  const BuffetBuilderSheet({
    super.key,
    required this.toppings,
    required this.onAdded,
    this.showSpicyLevel = true,
    this.showBrothType = true,
    this.brothOptions = const [
      'Kuah Nyemek',
      'Kuah Sedang',
      'Kuah Banjur',
      'Goreng / Kering',
    ],
  });

  static Future<void> show({
    required BuildContext context,
    required List<ToppingItem> toppings,
    required ValueChanged<BuffetSelection> onAdded,
    bool showSpicyLevel = true,
    bool showBrothType = true,
    List<String> brothOptions = const [
      'Kuah Nyemek',
      'Kuah Sedang',
      'Kuah Banjur',
      'Goreng / Kering',
    ],
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BuffetBuilderSheet(
        toppings: toppings,
        onAdded: onAdded,
        showSpicyLevel: showSpicyLevel,
        showBrothType: showBrothType,
        brothOptions: brothOptions,
      ),
    );
  }

  @override
  State<BuffetBuilderSheet> createState() => _BuffetBuilderSheetState();
}

class _BuffetBuilderSheetState extends State<BuffetBuilderSheet> {
  static const _spicyLevels = <SpicyLevelChoice>[
    SpicyLevelChoice('Level 0', 0),
    SpicyLevelChoice('Level 1', 0),
    SpicyLevelChoice('Level 2', 0),
    SpicyLevelChoice('Level 3', 0),
    SpicyLevelChoice('Level 4', 1000),
    SpicyLevelChoice('Level 5', 2000),
  ];

  static const _brothTypes = <String>[
    'Kuah Nyemek',
    'Kuah Sedang',
    'Kuah Banjur',
    'Goreng / Kering',
  ];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final Map<ToppingItem, int> _quantities = {};
  int _portions = 1;
  SpicyLevelChoice _spicyLevel = _spicyLevels.first;
  late String _brothType;
  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  List<String> get _effectiveBrothOptions =>
      widget.brothOptions.isNotEmpty ? widget.brothOptions : _brothTypes;

  @override
  void initState() {
    super.initState();
    _brothType = _effectiveBrothOptions.first;
    for (final t in widget.toppings) {
      _quantities[t] = 0;
    }
  }

  @override
  void didUpdateWidget(covariant BuffetBuilderSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_effectiveBrothOptions.contains(_brothType)) {
      _brothType = _effectiveBrothOptions.first;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  BuffetSelection get _selection => BuffetSelection(
    items: _quantities,
    portions: _portions,
    spicyLevel: widget.showSpicyLevel ? _spicyLevel.name : null,
    spicyLevelPrice: widget.showSpicyLevel ? _spicyLevel.price : 0,
    brothType: widget.showBrothType ? _brothType : null,
    notes: _notesController.text,
  );

  List<String> get _categories {
    final cats = <String>{'Semua'};
    for (final t in widget.toppings) {
      if (t.category.trim().isNotEmpty) {
        cats.add(t.category.trim());
      }
    }
    return cats.toList();
  }

  List<ToppingItem> get _filteredToppings {
    final q = _searchQuery.trim().toLowerCase();
    return widget.toppings.where((t) {
      if (!t.isActive) return false;
      if (_selectedCategory != 'Semua' && t.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return t.name.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final selection = _selection;
    final filtered = _filteredToppings;
    final selectedTypes = _quantities.values.where((q) => q > 0).length;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.iceBlue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.ramen_dining_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Racik Prasmanan',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandNavy,
                            ),
                          ),
                          Text(
                            'Pilih topping, level pedas, kuah, dan porsi.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Level & Broth Row (flexible, each can be toggled off)
                    if (widget.showSpicyLevel || widget.showBrothType) ...[
                      Row(
                        children: [
                          if (widget.showSpicyLevel)
                            Expanded(
                              child: DropdownButtonFormField<SpicyLevelChoice>(
                                key: const Key('buffet-spicy-dropdown'),
                                isExpanded: true,
                                initialValue: _spicyLevel,
                                decoration: InputDecoration(
                                  labelText: 'Level Pedas',
                                  isDense: true,
                                  filled: true,
                                  fillColor: AppColors.inputFill,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                ),
                                items: [
                                  for (final lvl in _spicyLevels)
                                    DropdownMenuItem(
                                      value: lvl,
                                      child: Text(
                                        lvl.label,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _spicyLevel = v);
                                },
                              ),
                            ),
                          if (widget.showSpicyLevel && widget.showBrothType)
                            const SizedBox(width: 10),
                          if (widget.showBrothType)
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: const Key('buffet-broth-dropdown'),
                                isExpanded: true,
                                initialValue: _brothType,
                                decoration: InputDecoration(
                                  labelText: 'Tipe Kuah',
                                  isDense: true,
                                  filled: true,
                                  fillColor: AppColors.inputFill,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                ),
                                items: [
                                  for (final b in _effectiveBrothOptions)
                                    DropdownMenuItem(
                                      value: b,
                                      child: Text(
                                        b,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _brothType = v);
                                },
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    // Portions & Notes
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.inputFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Text(
                                'Porsi:',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.brandNavy,
                                ),
                              ),
                              IconButton(
                                key: const Key('buffet-portions-minus'),
                                visualDensity: VisualDensity.compact,
                                onPressed: _portions > 1
                                    ? () => setState(() => _portions--)
                                    : null,
                                icon: const Icon(Icons.remove_rounded, size: 18),
                              ),
                              Text(
                                '$_portions',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.brandNavy,
                                ),
                              ),
                              IconButton(
                                key: const Key('buffet-portions-plus'),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() => _portions++),
                                icon: const Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            key: const Key('buffet-notes-input'),
                            controller: _notesController,
                            decoration: InputDecoration(
                              hintText: 'Catatan racikan...',
                              hintStyle: const TextStyle(fontSize: 12.5),
                              isDense: true,
                              filled: true,
                              fillColor: AppColors.inputFill,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Search & Category filter for Toppings
                    TextField(
                      key: const Key('buffet-topping-search'),
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'Cari topping (kerupuk, bakso, sosis...)',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final cat in _categories) ...[
                            ChoiceChip(
                              label: Text(cat),
                              selected: _selectedCategory == cat,
                              onSelected: (s) {
                                if (s) setState(() => _selectedCategory = cat);
                              },
                              selectedColor: AppColors.iceBlue,
                              backgroundColor: AppColors.surface,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: _selectedCategory == cat
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _selectedCategory == cat
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              side: BorderSide(
                                color: _selectedCategory == cat
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'Tidak ada topping tersedia.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else
                      for (final topping in filtered) ...[
                        _ToppingPickerTile(
                          topping: topping,
                          quantity: _quantities[topping] ?? 0,
                          onChanged: (nextQty) {
                            setState(() {
                              _quantities[topping] = nextQty.clamp(0, 99);
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
              // Summary Footer
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  MediaQuery.of(context).padding.bottom + 12,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$selectedTypes topping • $_portions porsi',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatRupiah(selection.total),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      key: const Key('buffet-add-to-cart-button'),
                      onPressed: selection.isEmpty
                          ? null
                          : () {
                              widget.onAdded(selection);
                              Navigator.of(context).pop();
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                      label: const Text(
                        'Tambah',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ToppingPickerTile extends StatelessWidget {
  final ToppingItem topping;
  final int quantity;
  final ValueChanged<int> onChanged;

  const _ToppingPickerTile({
    required this.topping,
    required this.quantity,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = quantity > 0;
    return Container(
      key: Key('buffet-topping-tile-${topping.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.iceBlue : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topping.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${CurrencyFormatter.formatRupiah(topping.priceIdr)}/${topping.unit} • Stok: ${topping.stockQty}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('buffet-topping-minus-${topping.id}'),
            onPressed: quantity > 0 ? () => onChanged(quantity - 1) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            color: AppColors.brandNavy,
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.brandNavy,
              ),
            ),
          ),
          IconButton(
            key: Key('buffet-topping-plus-${topping.id}'),
            onPressed: () => onChanged(quantity + 1),
            icon: const Icon(Icons.add_circle_rounded),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
