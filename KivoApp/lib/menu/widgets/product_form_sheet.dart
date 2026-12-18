import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_button.dart';
import '../models/menu_category.dart';
import '../models/menu_item.dart';
import '../models/menu_modifier_group.dart';
import '../models/menu_option.dart';
import '../models/sales_channel_config.dart';

/// Result returned when saving a product from [ProductFormSheet].
typedef ProductFormResult = ({MenuItem item, MenuCategory category});

class _DraftVariantOption {
  final String id;
  final TextEditingController nameController;
  final TextEditingController priceDeltaController;

  _DraftVariantOption({
    required this.id,
    String name = '',
    int priceDelta = 0,
  }) : nameController = TextEditingController(text: name),
       priceDeltaController = TextEditingController(
         text: priceDelta > 0 ? priceDelta.toString() : '',
       );

  void dispose() {
    nameController.dispose();
    priceDeltaController.dispose();
  }
}

/// Responsive bottom sheet (mobile) / dialog (tablet) for adding or editing a product.
class ProductFormSheet extends StatefulWidget {
  final MenuItem? initialItem;
  final List<MenuCategory> existingCategories;
  final List<SalesChannelConfig> activeChannels;
  final bool stockTrackingEnabled;
  final bool modifiersEnabled;

  const ProductFormSheet({
    super.key,
    this.initialItem,
    required this.existingCategories,
    this.activeChannels = SalesChannelConfig.defaults,
    required this.stockTrackingEnabled,
    required this.modifiersEnabled,
  });

  static Future<ProductFormResult?> show({
    required BuildContext context,
    MenuItem? initialItem,
    required List<MenuCategory> existingCategories,
    List<SalesChannelConfig> activeChannels = SalesChannelConfig.defaults,
    required bool stockTrackingEnabled,
    required bool modifiersEnabled,
  }) {
    final isTablet =
        MediaQuery.sizeOf(context).width >= AppSpacing.tabletBreakpoint;

    if (isTablet) {
      return showDialog<ProductFormResult>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: ProductFormSheet(
                initialItem: initialItem,
                existingCategories: existingCategories,
                activeChannels: activeChannels,
                stockTrackingEnabled: stockTrackingEnabled,
                modifiersEnabled: modifiersEnabled,
              ),
            ),
          ),
        ),
      );
    }

    return showModalBottomSheet<ProductFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: ProductFormSheet(
              initialItem: initialItem,
              existingCategories: existingCategories,
              activeChannels: activeChannels,
              stockTrackingEnabled: stockTrackingEnabled,
              modifiersEnabled: modifiersEnabled,
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<ProductFormSheet> {
  static const List<MenuCategory> _defaultCategories = [
    MenuCategory(id: 'cat-umum', name: 'Umum', sortOrder: 0),
    MenuCategory(id: 'cat-makanan', name: 'Makanan', sortOrder: 1),
    MenuCategory(id: 'cat-minuman', name: 'Minuman', sortOrder: 2),
    MenuCategory(id: 'cat-snack', name: 'Snack', sortOrder: 3),
    MenuCategory(id: 'cat-jasa', name: 'Jasa', sortOrder: 4),
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _hppController;
  late final TextEditingController _stockController;
  late final Map<String, TextEditingController> _channelControllers;

  late List<MenuCategory> _categories;
  late String _selectedCategoryId;
  late bool _hasVariants;
  final List<_DraftVariantOption> _variants = [];

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameController = TextEditingController(text: item?.name ?? '');
    _priceController = TextEditingController(
      text: item != null ? item.priceAmount.toString() : '',
    );
    _hppController = TextEditingController(
      text: (item?.hppAmount != null && item!.hppAmount! > 0)
          ? item.hppAmount.toString()
          : '',
    );
    _stockController = TextEditingController(
      text: (item?.stockQty ?? 50).toString(),
    );
    _channelControllers = {
      for (final ch in widget.activeChannels.where((c) => c.isActive))
        ch.id: TextEditingController(
          text: item?.channelPrices[ch.id] != null
              ? item!.channelPrices[ch.id].toString()
              : '',
        ),
    };

    final sourceCategories = widget.existingCategories.isNotEmpty
        ? widget.existingCategories
        : _defaultCategories;
    _categories = sourceCategories
        .where((c) => c.isActive || c.id == item?.categoryId)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (_categories.isEmpty) {
      _categories = List<MenuCategory>.from(_defaultCategories);
    }

    _selectedCategoryId =
        item?.categoryId ??
        (_categories.isNotEmpty ? _categories.first.id : 'cat-umum');

    _hasVariants =
        item?.hasVariants ?? (item?.modifierGroups.isNotEmpty ?? false);
    if (item != null && item.modifierGroups.isNotEmpty) {
      for (final group in item.modifierGroups) {
        for (final opt in group.options) {
          _variants.add(
            _DraftVariantOption(
              id: opt.id,
              name: opt.name,
              priceDelta: opt.priceDeltaAmount,
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _hppController.dispose();
    _stockController.dispose();
    for (final c in _channelControllers.values) {
      c.dispose();
    }
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  void _addVariantRow() {
    setState(() {
      _hasVariants = true;
      _variants.add(
        _DraftVariantOption(
          id: 'opt_${DateTime.now().microsecondsSinceEpoch}_${_variants.length}',
        ),
      );
    });
  }

  void _removeVariantRow(int index) {
    setState(() {
      final removed = _variants.removeAt(index);
      removed.dispose();
      if (_variants.isEmpty) {
        _hasVariants = false;
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final nowMs = DateTime.now().microsecondsSinceEpoch;
    final name = _nameController.text.trim();
    final price = int.parse(_priceController.text.trim());
    final rawHpp = _hppController.text.trim();
    final hppAmount = rawHpp.isEmpty ? null : int.tryParse(rawHpp);
    final stock = widget.stockTrackingEnabled
        ? (int.tryParse(_stockController.text.trim()) ?? 50).clamp(0, 999999)
        : widget.initialItem?.stockQty;

    final channelPrices = <String, int>{
      ...?widget.initialItem?.channelPrices,
    };
    for (final entry in _channelControllers.entries) {
      final rawChannel = entry.value.text.trim();
      if (rawChannel.isEmpty) {
        channelPrices.remove(entry.key);
      } else {
        final parsed = int.tryParse(rawChannel);
        if (parsed != null && parsed > 0) {
          channelPrices[entry.key] = parsed;
        }
      }
    }

    final selectedCategory = _categories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => _categories.first,
    );

    List<MenuModifierGroup> modifierGroups =
        widget.initialItem?.modifierGroups ?? const [];
    bool hasVariants = widget.initialItem?.hasVariants ?? false;

    if (widget.modifiersEnabled) {
      final validOptions = <MenuOption>[];
      for (var i = 0; i < _variants.length; i++) {
        final v = _variants[i];
        final vName = v.nameController.text.trim();
        if (vName.isEmpty) continue;
        final delta = int.tryParse(v.priceDeltaController.text.trim()) ?? 0;
        validOptions.add(
          MenuOption(
            id: v.id,
            code: 'VAR_${i + 1}',
            name: vName,
            priceDeltaAmount: delta < 0 ? 0 : delta,
            isAvailable: true,
            sortOrder: i,
          ),
        );
      }

      hasVariants = _hasVariants && validOptions.isNotEmpty;
      modifierGroups = hasVariants
          ? [
              MenuModifierGroup(
                id: 'grp_$nowMs',
                code: 'variants',
                name: 'Varian & Topping',
                minSelect: 0,
                maxSelect: validOptions.length,
                sortOrder: 0,
                isActive: true,
                options: validOptions,
              ),
            ]
          : const [];
    }

    final existing = widget.initialItem;
    final item = MenuItem(
      id: existing?.id ?? 'prod_$nowMs',
      categoryId: selectedCategory.id,
      sku: existing?.sku ?? 'SKU-$nowMs',
      name: name,
      description: existing?.description,
      productType: existing?.productType ?? 'GENERAL',
      imageUrl: existing?.imageUrl,
      localImagePath: existing?.localImagePath,
      priceAmount: price,
      hppAmount: hppAmount,
      channelPrices: channelPrices,
      isAvailable: existing?.isAvailable ?? true,
      version: (existing?.version ?? 0) + 1,
      sortOrder: existing?.sortOrder ?? 0,
      modifierGroups: modifierGroups,
      isDrink: selectedCategory.id == 'cat-minuman',
      stockQty: stock,
      hasVariants: hasVariants,
    );

    Navigator.of(context).pop((item: item, category: selectedCategory));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialItem != null;

    return Container(
      color: AppColors.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.iceBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isEdit ? 'Edit Produk' : 'Tambah Produk',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const ValueKey('product_name_field'),
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Produk',
                        hintText: 'Contoh: Kopi Susu Gula Aren',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Nama produk wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      key: const ValueKey('product_price_field'),
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Harga Jual (Rp)',
                        hintText: '15000',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final parsed = int.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Masukkan harga yang valid (> 0)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      key: const ValueKey('product_hpp_field'),
                      controller: _hppController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Harga Modal / HPP (Rp) - Opsional',
                        hintText: 'Contoh: 9000',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('product_category_field'),
                      initialValue: _selectedCategoryId,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories
                          .map(
                            (cat) => DropdownMenuItem<String>(
                              value: cat.id,
                              child: Text(cat.name),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategoryId = val);
                        }
                      },
                    ),
                    if (_channelControllers.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        key: const Key('product_channel_pricing_section'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Harga Multi-Kanal (Opsional)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brandNavy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Kosongkan untuk memakai Harga Jual utama.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final ch in widget.activeChannels
                                .where((c) => c.isActive)) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TextFormField(
                                  key: ValueKey('product_channel_${ch.id}'),
                                  controller: _channelControllers[ch.id],
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: 'Harga ${ch.name}',
                                    hintText: 'Sama dengan harga jual',
                                    prefixText: 'Rp ',
                                    isDense: true,
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (widget.stockTrackingEnabled) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        key: const ValueKey('product_stock_field'),
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Stok Awal / Tersedia',
                          hintText: '50',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final parsed = int.tryParse(v?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Masukkan jumlah stok >= 0';
                          }
                          return null;
                        },
                      ),
                    ],
                    if (widget.modifiersEnabled) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Varian & Topping (F&B)',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Tambahkan opsi rasa, ukuran, atau topping.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _hasVariants,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: AppColors.primary,
                                  inactiveThumbColor: AppColors.textMuted,
                                  inactiveTrackColor: AppColors.inputFill,
                                  trackOutlineColor:
                                      WidgetStateProperty.resolveWith(
                                        (states) => states
                                                .contains(WidgetState.selected)
                                            ? AppColors.primary
                                            : AppColors.border,
                                      ),
                                  onChanged: (val) {
                                    setState(() {
                                      _hasVariants = val;
                                      if (val && _variants.isEmpty) {
                                        _variants.add(
                                          _DraftVariantOption(
                                            id: 'opt_${DateTime.now().microsecondsSinceEpoch}',
                                          ),
                                        );
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                            if (_hasVariants) ...[
                              const SizedBox(height: 10),
                              for (var i = 0; i < _variants.length; i++) ...[
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: TextFormField(
                                        controller:
                                            _variants[i].nameController,
                                        decoration: const InputDecoration(
                                          labelText: 'Nama Varian',
                                          hintText: 'Contoh: Extra Keju',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        controller:
                                            _variants[i].priceDeltaController,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        decoration: const InputDecoration(
                                          labelText: '+Harga',
                                          hintText: '0',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus Varian',
                                      onPressed: () => _removeVariantRow(i),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: _addVariantRow,
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Tambah Varian / Topping'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: AppButton.outlined(
                    label: 'Batal',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: isEdit ? 'Simpan Perubahan' : 'Simpan Produk',
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
