import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/currency_formatter.dart';
import '../data/local/app_settings_repository.dart';
import '../data/local/local_database.dart';
import '../data/local/menu_local_repository.dart';
import '../data/local/topping_local_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_button.dart';
import '../widgets/app_feedback.dart';
import 'controllers/menu_controller.dart' as mc;
import 'models/menu_category.dart';
import 'models/menu_item.dart';
import 'models/sales_channel_config.dart';
import 'topping_management_view.dart';
import 'widgets/menu_image_view.dart';
import 'widgets/product_form_sheet.dart';

/// ProductManagementView implements the Kivo **Kelola Produk** screen
/// for offline-first product, stock, and configurable modifier management.
class ProductManagementView extends StatefulWidget {
  final mc.MenuController menuController;
  final MenuLocalRepository? menuRepository;
  final ToppingLocalRepository? toppingRepository;
  final LocalDatabase? localDatabase;
  final AppSettingsRepository? settingsRepository;
  final bool? initialStockTrackingEnabled;
  final bool? initialModifiersEnabled;
  final bool? initialBuffetPrasmananEnabled;
  final VoidCallback? onBack;

  const ProductManagementView({
    super.key,
    required this.menuController,
    this.menuRepository,
    this.toppingRepository,
    this.localDatabase,
    this.settingsRepository,
    this.initialStockTrackingEnabled,
    this.initialModifiersEnabled,
    this.initialBuffetPrasmananEnabled,
    this.onBack,
  });

  @override
  State<ProductManagementView> createState() => _ProductManagementViewState();
}

class _ProductManagementViewState extends State<ProductManagementView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _stockTrackingEnabled = true;
  bool _modifiersEnabled = false;
  bool _buffetPrasmananEnabled = false;
  bool _showArchived = false;
  List<SalesChannelConfig> _channels = List<SalesChannelConfig>.from(
    SalesChannelConfig.defaults,
  );

  @override
  void initState() {
    super.initState();
    _stockTrackingEnabled = widget.initialStockTrackingEnabled ?? true;
    _modifiersEnabled = widget.initialModifiersEnabled ?? false;
    _buffetPrasmananEnabled = widget.initialBuffetPrasmananEnabled ?? false;
    widget.menuController.addListener(_onMenuChanged);
    unawaited(_loadSettings());
  }

  @override
  void didUpdateWidget(covariant ProductManagementView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.menuController != widget.menuController) {
      oldWidget.menuController.removeListener(_onMenuChanged);
      widget.menuController.addListener(_onMenuChanged);
    }
    if (widget.initialStockTrackingEnabled != null &&
        widget.initialStockTrackingEnabled !=
            oldWidget.initialStockTrackingEnabled) {
      _stockTrackingEnabled = widget.initialStockTrackingEnabled!;
    }
    if (widget.initialModifiersEnabled != null &&
        widget.initialModifiersEnabled != oldWidget.initialModifiersEnabled) {
      _modifiersEnabled = widget.initialModifiersEnabled!;
    }
    unawaited(_loadSettings());
  }

  @override
  void dispose() {
    widget.menuController.removeListener(_onMenuChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onMenuChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadSettings() async {
    final settingsRepo = widget.settingsRepository;
    final menuRepo = widget.menuRepository;
    try {
      if (settingsRepo != null) {
        final stockEnabled = await settingsRepo.getStockTrackingEnabled();
        final modifiersEnabled = await settingsRepo.getModifiersEnabled();
        final buffetEnabled =
            widget.initialBuffetPrasmananEnabled ??
            await settingsRepo.getBuffetPrasmananEnabled();
        final channels = await settingsRepo.getSalesChannels();
        if (mounted) {
          setState(() {
            _stockTrackingEnabled = stockEnabled;
            _modifiersEnabled = modifiersEnabled;
            _buffetPrasmananEnabled = buffetEnabled;
            _channels = channels;
          });
        }
      }
      if (menuRepo != null && widget.menuController.categories.isEmpty) {
        final defaults = await menuRepo.ensureDefaultCategories();
        if (mounted && defaults.isNotEmpty) {
          widget.menuController.setCatalog(
            defaults,
            widget.menuController.allMenus,
          );
        }
      }
    } catch (_) {
      // Keep current defaults in environments without SQLite.
    }
  }

  String _categoryName(String categoryId) {
    for (final cat in widget.menuController.categories) {
      if (cat.id == categoryId) return cat.name;
    }
    return switch (categoryId) {
      'cat-makanan' => 'Makanan',
      'cat-minuman' => 'Minuman',
      'cat-snack' => 'Snack',
      'cat-jasa' => 'Jasa',
      _ => 'Umum',
    };
  }

  IconData _categoryIcon(MenuItem item) {
    if (item.isDrink || item.categoryId == 'cat-minuman') {
      return Icons.local_cafe_outlined;
    }
    if (item.categoryId == 'cat-makanan' || item.categoryId == 'cat-snack') {
      return Icons.restaurant_outlined;
    }
    if (item.categoryId == 'cat-jasa') {
      return Icons.handyman_outlined;
    }
    return Icons.inventory_2_outlined;
  }

  List<MenuItem> get _filteredItems {
    final q = _searchQuery.trim().toLowerCase();
    final items = widget.menuController.allMenus
        .where((item) => _showArchived ? !item.isAvailable : item.isAvailable)
        .toList();
    if (q.isEmpty) return items;
    return items.where((item) {
      final catName = _categoryName(item.categoryId).toLowerCase();
      return item.name.toLowerCase().contains(q) ||
          item.sku.toLowerCase().contains(q) ||
          catName.contains(q);
    }).toList();
  }

  Future<void> _openProductForm({MenuItem? existing}) async {
    final result = await ProductFormSheet.show(
      context: context,
      initialItem: existing,
      existingCategories: widget.menuController.categories,
      activeChannels: _channels,
      stockTrackingEnabled: _stockTrackingEnabled,
      modifiersEnabled: _modifiersEnabled,
    );
    if (result == null) return;

    await _saveProduct(result.item, result.category);
    if (!mounted) return;
    AppFeedback.show(
      context,
      message: existing == null
          ? '${result.item.name} berhasil ditambahkan.'
          : '${result.item.name} berhasil diperbarui.',
      type: AppBannerType.success,
    );
  }

  Future<void> _saveProduct(MenuItem item, MenuCategory category) async {
    widget.menuController.upsertCategory(category);
    widget.menuController.upsertMenu(item);
    final repo = widget.menuRepository;
    if (repo != null) {
      await repo.upsertCategory(category);
      await repo.upsertProduct(item);
    }
  }

  Future<void> _toggleAvailability(MenuItem item) async {
    final updated = item.copyWith(
      isAvailable: !item.isAvailable,
      version: item.version + 1,
    );
    widget.menuController.upsertMenu(updated);
    final repo = widget.menuRepository;
    if (repo != null) {
      await repo.updateMenuAvailability(
        updated.id,
        updated.isAvailable,
        updated.version,
      );
    }
    if (!mounted) return;
    AppFeedback.show(
      context,
      message: updated.isAvailable
          ? '${updated.name} diaktifkan.'
          : '${updated.name} dinonaktifkan.',
      type: AppBannerType.info,
    );
  }

  Future<void> _showAdjustStockDialog(MenuItem item) async {
    int stock = item.stockQty ?? 0;
    final ctrl = TextEditingController(text: stock.toString());

    final newStock = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Atur Stok: ${item.name}'),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Kurangi stok',
                onPressed: () {
                  final next = (stock - 1).clamp(0, 999999);
                  setDialogState(() {
                    stock = next;
                    ctrl.text = next.toString();
                  });
                },
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              Expanded(
                child: TextField(
                  controller: ctrl,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Stok',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (val) {
                    stock = int.tryParse(val) ?? 0;
                  },
                ),
              ),
              IconButton(
                tooltip: 'Tambah stok',
                onPressed: () {
                  final next = (stock + 1).clamp(0, 999999);
                  setDialogState(() {
                    stock = next;
                    ctrl.text = next.toString();
                  });
                },
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final parsed = int.tryParse(ctrl.text.trim()) ?? stock;
                Navigator.of(ctx).pop(parsed.clamp(0, 999999));
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();

    if (newStock == null) return;
    final repo = widget.menuRepository;
    if (repo != null) {
      await repo.updateProductStock(item.id, newStock);
    }
    widget.menuController.upsertMenu(item.copyWith(stockQty: newStock));
    if (!mounted) return;
    AppFeedback.show(
      context,
      message: 'Stok ${item.name} diperbarui menjadi $newStock.',
      type: AppBannerType.success,
    );
  }

  Future<void> _confirmArchiveOrRestore(MenuItem item) async {
    final isArchiving = item.isAvailable;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArchiving ? 'Arsipkan Produk' : 'Pulihkan Produk'),
        content: Text(
          isArchiving
              ? 'Arsipkan "${item.name}"? Produk tidak tampil di Kasir, tetapi riwayat transaksi tetap aman.'
              : 'Aktifkan kembali "${item.name}" agar tampil di Kasir dan daftar produk aktif?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isArchiving
                  ? AppColors.warning
                  : AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArchiving ? 'Arsipkan' : 'Pulihkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final updated = item.copyWith(isAvailable: !isArchiving);
    final repo = widget.menuRepository;
    if (repo != null) {
      await repo.upsertProduct(updated);
    }
    widget.menuController.upsertMenu(updated);
    if (!mounted) return;
    AppFeedback.show(
      context,
      message: isArchiving
          ? '${item.name} diarsipkan.'
          : '${item.name} dipulihkan ke produk aktif.',
      type: AppBannerType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;

    return Container(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onBack != null)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Kembali',
                onPressed: widget.onBack,
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: AppSpacing.sm),
                  _buildMasterDataActions(),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: const ValueKey('product_filter_active'),
                        label: const Text('Aktif'),
                        selected: !_showArchived,
                        onSelected: (selected) {
                          if (selected) setState(() => _showArchived = false);
                        },
                        selectedColor: AppColors.iceBlue,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: !_showArchived
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: !_showArchived
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        side: BorderSide(
                          color: !_showArchived
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      ChoiceChip(
                        key: const ValueKey('product_filter_archived'),
                        label: const Text('Arsip'),
                        selected: _showArchived,
                        onSelected: (selected) {
                          if (selected) setState(() => _showArchived = true);
                        },
                        selectedColor: AppColors.iceBlue,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: _showArchived
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _showArchived
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        side: BorderSide(
                          color: _showArchived
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (items.isEmpty)
                    _buildEmptyState()
                  else
                    _buildProductListCard(items),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              key: const ValueKey('product_search_field'),
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Cari produk...',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(
                          Icons.clear_rounded,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Tambah Produk',
          child: Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: const ValueKey('add_product_button'),
              onTap: () => _openProductForm(),
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final isSearching = _searchQuery.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.iceBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isSearching ? 'Produk tidak ditemukan' : 'Belum ada produk',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isSearching
                ? 'Coba kata kunci lain atau tambah produk baru.'
                : 'Tambahkan produk pertama Anda untuk mulai berjualan offline.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          if (!isSearching) ...[
            const SizedBox(height: 16),
            AppButton(
              label: 'Tambah Produk',
              icon: Icons.add_rounded,
              onPressed: () => _openProductForm(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProductListCard(List<MenuItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: AppColors.border),
        itemBuilder: (context, index) => _buildProductRow(items[index]),
      ),
    );
  }

  Widget _buildProductRow(MenuItem item) {
    final stock = item.stockQty;
    final isLowStock = stock != null && stock < 10;
    final hasImage =
        (item.localImagePath != null && item.localImagePath!.isNotEmpty) ||
        (item.imageUrl != null && item.imageUrl!.isNotEmpty);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          // Thumbnail
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.iceBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? MenuImageView(
                    item: item,
                    width: 44,
                    height: 44,
                  )
                : Icon(
                    _categoryIcon(item),
                    color: AppColors.primary,
                    size: 22,
                  ),
          ),
          const SizedBox(width: 12),
          // Name, category & price
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: item.isAvailable
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          decoration: item.isAvailable
                              ? null
                              : TextDecoration.lineThrough,
                        ),
                      ),
                    ),
                    if (!item.isAvailable) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.errorBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Nonaktif',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _categoryName(item.categoryId),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Text(
                      '•',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatRupiah(item.priceAmount),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (item.hppAmount != null || item.channelPrices.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (item.hppAmount case final hpp?)
                        'HPP ${CurrencyFormatter.formatRupiah(hpp)}',
                      if (item.channelPrices.isNotEmpty)
                        '${item.channelPrices.length} Harga Kanal',
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Soft-blue Stok pill
          if (_stockTrackingEnabled && stock != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isLowStock ? AppColors.amberBg : AppColors.iceBlue,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                'Stok: $stock',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isLowStock ? AppColors.amberDeep : AppColors.primary,
                ),
              ),
            ),
          // Overflow menu (48x48 tap target)
          PopupMenuButton<String>(
            key: ValueKey('product_menu_${item.id}'),
            tooltip: 'Aksi produk',
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.textSecondary,
            ),
            onSelected: (action) {
              switch (action) {
                case 'edit':
                  _openProductForm(existing: item);
                case 'stock':
                  _showAdjustStockDialog(item);
                case 'toggle':
                  _toggleAvailability(item);
                case 'archive':
                  _confirmArchiveOrRestore(item);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem<String>(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Edit Produk'),
                  ],
                ),
              ),
              if (_stockTrackingEnabled)
                const PopupMenuItem<String>(
                  value: 'stock',
                  child: Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Atur Stok'),
                    ],
                  ),
                ),
              PopupMenuItem<String>(
                value: 'archive',
                child: Row(
                  children: [
                    Icon(
                      item.isAvailable
                          ? Icons.archive_outlined
                          : Icons.unarchive_outlined,
                      size: 18,
                      color: item.isAvailable
                          ? AppColors.warning
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      item.isAvailable
                          ? 'Arsipkan Produk'
                          : 'Pulihkan Produk',
                      style: TextStyle(
                        color: item.isAvailable
                            ? AppColors.warning
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMasterDataActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('manage-categories-button'),
                onPressed: _openCategoryManagerSheet,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.category_outlined, size: 18),
                label: const Text(
                  'Kelola Kategori',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('manage-channels-button'),
                onPressed: _openChannelManagerSheet,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: const Text(
                  'Kelola Kanal',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        if (_buffetPrasmananEnabled) ...[
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const Key('manage-toppings-button'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ToppingManagementView(
                    toppingRepository: widget.toppingRepository,
                    localDatabase: widget.localDatabase,
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              backgroundColor: AppColors.iceBlue,
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.ramen_dining_outlined, size: 18),
            label: const Text(
              'Kelola Topping Prasmanan',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openCategoryManagerSheet() async {
    final mergedById = <String, MenuCategory>{
      for (final c in MenuLocalRepository.defaultCategories) c.id: c,
      for (final c in widget.menuController.categories) c.id: c,
    };
    var categories = mergedById.values.toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> saveCategory(MenuCategory updated) async {
              final idx = categories.indexWhere((c) => c.id == updated.id);
              setSheetState(() {
                if (idx >= 0) {
                  categories[idx] = updated;
                } else {
                  categories.add(updated);
                }
              });
              widget.menuController.upsertCategory(updated);
              await widget.menuRepository?.upsertCategory(updated);
            }

            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.8,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Kelola Kategori Produk',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.brandNavy,
                              ),
                            ),
                          ),
                          FilledButton.icon(
                            key: const Key('add-category-button'),
                            onPressed: () async {
                              final name = await _promptMasterItemName(
                                ctx,
                                title: 'Tambah Kategori',
                                label: 'Nama Kategori',
                              );
                              if (name == null || name.isEmpty) return;
                              final nowMs =
                                  DateTime.now().microsecondsSinceEpoch;
                              await saveCategory(
                                MenuCategory(
                                  id: 'cat_$nowMs',
                                  name: name,
                                  sortOrder: categories.length,
                                  isActive: true,
                                ),
                              );
                            },
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: categories.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (_, index) {
                            final cat = categories[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                cat.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: cat.isActive
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: Key('edit-category-${cat.id}'),
                                    tooltip: 'Edit Nama Kategori',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                    onPressed: () async {
                                      final newName =
                                          await _promptMasterItemName(
                                            ctx,
                                            title: 'Edit Kategori',
                                            label: 'Nama Kategori',
                                            initialValue: cat.name,
                                          );
                                      if (newName == null || newName.isEmpty) {
                                        return;
                                      }
                                      await saveCategory(
                                        MenuCategory(
                                          id: cat.id,
                                          name: newName,
                                          sortOrder: cat.sortOrder,
                                          isActive: cat.isActive,
                                          version: cat.version + 1,
                                        ),
                                      );
                                    },
                                  ),
                                  Switch(
                                    key: Key('toggle-category-${cat.id}'),
                                    value: cat.isActive,
                                    activeThumbColor: Colors.white,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: (val) => saveCategory(
                                      MenuCategory(
                                        id: cat.id,
                                        name: cat.name,
                                        sortOrder: cat.sortOrder,
                                        isActive: val,
                                        version: cat.version + 1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openChannelManagerSheet() async {
    var channels = List<SalesChannelConfig>.from(_channels);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> persistChannels() async {
              if (mounted) {
                setState(() => _channels = List<SalesChannelConfig>.from(channels));
              }
              await widget.settingsRepository?.saveSalesChannels(channels);
            }

            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.8,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Kelola Kanal Penjualan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.brandNavy,
                              ),
                            ),
                          ),
                          FilledButton.icon(
                            key: const Key('add-channel-button'),
                            onPressed: () async {
                              final name = await _promptMasterItemName(
                                ctx,
                                title: 'Tambah Kanal Penjualan',
                                label: 'Nama Kanal (mis. TikTok Shop)',
                              );
                              if (name == null || name.isEmpty) return;
                              final slug = name
                                  .toLowerCase()
                                  .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
                              final id =
                                  '${slug}_${DateTime.now().microsecondsSinceEpoch}';
                              setSheetState(() {
                                channels.add(
                                  SalesChannelConfig(
                                    id: id,
                                    name: name,
                                    isActive: true,
                                  ),
                                );
                              });
                              await persistChannels();
                            },
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: channels.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (_, index) {
                            final ch = channels[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                ch.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: ch.isActive
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: Key('edit-channel-${ch.id}'),
                                    tooltip: 'Edit Nama Kanal',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                    onPressed: () async {
                                      final newName =
                                          await _promptMasterItemName(
                                            ctx,
                                            title: 'Edit Kanal',
                                            label: 'Nama Kanal',
                                            initialValue: ch.name,
                                          );
                                      if (newName == null || newName.isEmpty) {
                                        return;
                                      }
                                      setSheetState(() {
                                        channels[index] = ch.copyWith(
                                          name: newName,
                                        );
                                      });
                                      await persistChannels();
                                    },
                                  ),
                                  Switch(
                                    key: Key('toggle-channel-${ch.id}'),
                                    value: ch.isActive,
                                    activeThumbColor: Colors.white,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: (val) async {
                                      setSheetState(() {
                                        channels[index] = ch.copyWith(
                                          isActive: val,
                                        );
                                      });
                                      await persistChannels();
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _promptMasterItemName(
    BuildContext context, {
    required String title,
    required String label,
    String initialValue = '',
  }) {
    final ctrl = TextEditingController(text: initialValue);
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandNavy,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('master-name-input'),
                  controller: ctrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: label,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('master-name-save-button'),
                        onPressed: () =>
                            Navigator.of(sheetCtx).pop(ctrl.text.trim()),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
