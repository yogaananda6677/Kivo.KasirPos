import 'package:flutter/material.dart';

import '../cart/controllers/cart_controller.dart';
import '../cart/models/cart_item.dart';
import '../cart/widgets/offline_checkout_modal.dart';
import '../core/utils/currency_formatter.dart';
import '../data/local/app_settings_repository.dart';
import '../data/local/local_database.dart';
import '../data/local/menu_local_repository.dart';
import '../data/local/topping_local_repository.dart';
import '../data/local/transaction_local_repository.dart';
import '../menu/controllers/menu_controller.dart' as mc;
import '../menu/models/menu_item.dart';
import '../menu/widgets/menu_image_view.dart';
import '../menu/widgets/modifier_config_dialog.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_feedback.dart';
import 'widgets/buffet_builder_sheet.dart';

/// Offline Kasir POS workspace for `PlanTier.free`, aligned with
/// `design/index.html` and `FR-005`:
/// - Search bar (`Cari produk...`) + category filter chips
/// - Multi-column product grid (3 cols mobile, 4+ cols tablet/desktop)
/// - Sticky bottom Keranjang sheet on mobile / right-hand panel on tablet
/// - Offline Tunai & QRIS Statis checkout with local SQLite persistence
class OfflinePosWorkspace extends StatefulWidget {
  final mc.MenuController menuController;
  final CartController cartController;
  final MenuLocalRepository? menuRepository;
  final AppSettingsRepository? settingsRepository;
  final TransactionLocalRepository? transactionRepository;
  final ToppingLocalRepository? toppingRepository;
  final LocalDatabase? localDatabase;
  final bool initialStockTrackingEnabled;
  final bool initialModifiersEnabled;
  final bool kdsEnabled;
  final bool buffetPrasmananEnabled;
  final ValueChanged<LocalTransaction>? onCheckoutCompleted;
  final VoidCallback? onNavigateToTransactions;

  const OfflinePosWorkspace({
    super.key,
    required this.menuController,
    required this.cartController,
    this.menuRepository,
    this.settingsRepository,
    this.transactionRepository,
    this.toppingRepository,
    this.localDatabase,
    this.initialStockTrackingEnabled = true,
    this.initialModifiersEnabled = false,
    this.kdsEnabled = false,
    this.buffetPrasmananEnabled = false,
    this.onCheckoutCompleted,
    this.onNavigateToTransactions,
  });

  @override
  State<OfflinePosWorkspace> createState() => _OfflinePosWorkspaceState();
}

class _OfflinePosWorkspaceState extends State<OfflinePosWorkspace> {
  final TextEditingController _searchController = TextEditingController();
  late bool _stockTrackingEnabled;
  late bool _modifiersEnabled;
  bool _isRowLayout = false;

  @override
  void initState() {
    super.initState();
    _stockTrackingEnabled = widget.initialStockTrackingEnabled;
    _modifiersEnabled = widget.initialModifiersEnabled;
    _searchController.text = widget.menuController.searchQuery;
    widget.menuController.addListener(_onChanged);
    widget.cartController.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant OfflinePosWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStockTrackingEnabled !=
        widget.initialStockTrackingEnabled) {
      _stockTrackingEnabled = widget.initialStockTrackingEnabled;
    }
    if (oldWidget.initialModifiersEnabled != widget.initialModifiersEnabled) {
      _modifiersEnabled = widget.initialModifiersEnabled;
    }
    if (oldWidget.menuController != widget.menuController) {
      oldWidget.menuController.removeListener(_onChanged);
      widget.menuController.addListener(_onChanged);
    }
    if (oldWidget.cartController != widget.cartController) {
      oldWidget.cartController.removeListener(_onChanged);
      widget.cartController.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.menuController.removeListener(_onChanged);
    widget.cartController.removeListener(_onChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  bool _isOutOfStock(MenuItem item) {
    if (!item.isAvailable) return true;
    if (_stockTrackingEnabled && item.stockQty != null && item.stockQty! <= 0) {
      return true;
    }
    return false;
  }

  Future<void> _openBuffetBuilder() async {
    final repo =
        widget.toppingRepository ??
        (widget.localDatabase != null
            ? ToppingLocalRepository(widget.localDatabase!)
            : null);
    if (repo == null) {
      AppFeedback.show(
        context,
        message: 'Penyimpanan topping belum tersedia.',
      );
      return;
    }
    await repo.ensureDefaultToppings();
    final toppings = await repo.getToppings(activeOnly: true);
    final showSpicy =
        await widget.settingsRepository?.getBuffetSpicyEnabled() ?? true;
    final showBroth =
        await widget.settingsRepository?.getBuffetBrothEnabled() ?? true;
    final brothOptions =
        await widget.settingsRepository?.getBuffetBrothOptions() ??
        AppSettingsRepository.defaultBuffetBrothOptions;
    if (!mounted) return;
    await BuffetBuilderSheet.show(
      context: context,
      toppings: toppings,
      showSpicyLevel: showSpicy,
      showBrothType: showBroth,
      brothOptions: brothOptions,
      onAdded: (selection) {
        final item = selection.toCartItem(
          id: 'prasmanan-${DateTime.now().microsecondsSinceEpoch}',
        );
        widget.cartController.addCustomCartItem(item);
        AppFeedback.show(
          context,
          message:
              'Prasmanan (${selection.portions} porsi) ditambahkan ke keranjang.',
        );
      },
    );
  }

  Future<void> _handleProductTap(MenuItem item) async {
    if (_isOutOfStock(item)) return;

    if (_stockTrackingEnabled && item.stockQty != null) {
      final inCart = widget.cartController.quantityForMenuItem(item.id);
      if (inCart >= item.stockQty!) {
        AppFeedback.show(
          context,
          message: 'Stok ${item.name} tidak mencukupi.',
          type: AppBannerType.warning,
        );
        return;
      }
    }

    if (_modifiersEnabled && item.hasModifiers) {
      final result = await ModifierConfigDialog.show(
        context: context,
        item: item,
      );
      if (result != null && mounted) {
        widget.cartController.addItemFromModifierState(item, result);
      }
      return;
    }

    widget.cartController.addOrIncrementItem(item);
  }

  void _incrementCartItem(CartItem cartItem) {
    if (_stockTrackingEnabled && cartItem.menuItem.stockQty != null) {
      final inCart = widget.cartController.quantityForMenuItem(
        cartItem.menuItem.id,
      );
      if (inCart >= cartItem.menuItem.stockQty!) {
        AppFeedback.show(
          context,
          message: 'Stok ${cartItem.menuItem.name} sudah maksimal.',
          type: AppBannerType.warning,
        );
        return;
      }
    }
    widget.cartController.updateQuantity(cartItem.id, cartItem.quantity + 1);
  }

  void _decrementCartItem(CartItem cartItem) {
    widget.cartController.updateQuantity(cartItem.id, cartItem.quantity - 1);
  }

  TransactionLocalRepository _resolveTransactionRepo() {
    if (widget.transactionRepository != null) {
      return widget.transactionRepository!;
    }
    final db = widget.localDatabase ?? LocalDatabase();
    final menuRepo = widget.menuRepository ?? MenuLocalRepository(db);
    return TransactionLocalRepository(db, menuRepository: menuRepo);
  }

  Future<void> _openCheckoutModal() async {
    if (widget.cartController.isEmpty) return;
    final txRepo = _resolveTransactionRepo();

    final createdTx = await OfflineCheckoutModal.show(
      context: context,
      cartController: widget.cartController,
      customerSequenceFuture: txRepo.getNextCustomerSequence(),
      onConfirmCheckout: ({
        required String paymentMethod,
        required int paidIdr,
        String? customerName,
        String? note,
        String? paymentProofPath,
      }) async {
        final tx = await txRepo.recordOfflineCheckout(
          items: widget.cartController.items,
          paymentMethod: paymentMethod,
          subtotalIdr: widget.cartController.subtotalAmount,
          discountIdr: widget.cartController.discountAmount,
          totalIdr: widget.cartController.totalAmount,
          paidIdr: paidIdr,
          customerName: customerName ?? widget.cartController.customerName,
          note: note,
          paymentProofPath: paymentProofPath,
          stockTrackingEnabled: _stockTrackingEnabled,
          kdsEnabled: widget.kdsEnabled,
        );
        return tx;
      },
    );

    if (createdTx == null || !mounted) return;

    widget.cartController.clearCart();

    // Refresh in-memory catalog so updated stock_qty is immediately visible.
    final menuRepo = widget.menuRepository;
    if (menuRepo != null) {
      try {
        final snapshot = await menuRepo.getCatalogWithFreshness();
        widget.menuController.setCatalog(
          snapshot.data.categories,
          snapshot.data.items,
        );
      } catch (_) {}
    }

    widget.onCheckoutCompleted?.call(createdTx);

    if (!mounted) return;
    await OfflineCheckoutSuccessDialog.show(
      context: context,
      transaction: createdTx,
      onViewHistory: widget.onNavigateToTransactions,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTabletOrDesktop =
            constraints.maxWidth >= AppSpacing.tabletBreakpoint;

        if (isTabletOrDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 6,
                child: _buildCatalogPane(isTabletOrDesktop: true),
              ),
              const VerticalDivider(width: 1, color: AppColors.border),
              Expanded(
                flex: 4,
                child: _buildCartSheet(isTabletOrDesktop: true),
              ),
            ],
          );
        }

        final totalCount = widget.cartController.totalItemCount;
        return Stack(
          children: [
            Positioned.fill(
              child: _buildCatalogPane(
                isTabletOrDesktop: false,
                bottomPadding: totalCount > 0 ? 96.0 : 16.0,
              ),
            ),
            if (totalCount > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildMobileBottomCartBar(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMobileBottomCartBar() {
    final totalCount = widget.cartController.totalItemCount;
    final totalAmount = widget.cartController.totalAmount;

    return Container(
      key: const Key('offline-mobile-cart-bar'),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                key: const Key('offline-mobile-cart-summary'),
                onTap: _showMobileCartModal,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$totalCount',
                          key: const Key('offline-mobile-cart-count'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Keranjang',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                SizedBox(width: 2),
                                Icon(
                                  Icons.keyboard_arrow_up_rounded,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                            Text(
                              CurrencyFormatter.formatRupiah(totalAmount),
                              key: const Key('offline-cart-total'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.brandNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                key: const Key('offline-cart-pay-button'),
                onPressed: totalAmount > 0 ? _openCheckoutModal : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Bayar',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showMobileCartModal() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return AnimatedBuilder(
          animation: widget.cartController,
          builder: (context, _) {
            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.72,
                ),
                child: _buildCartSheet(
                  isTabletOrDesktop: false,
                  onPayPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openCheckoutModal();
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCatalogPane({
    required bool isTabletOrDesktop,
    double bottomPadding = 16,
  }) {
    final items = widget.menuController.filteredMenus
        .where((item) => item.isAvailable)
        .toList();
    final categories = widget.menuController.categories;
    final selectedCatId = widget.menuController.selectedCategoryId;

    return Container(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search Bar + Layout Toggle & Category Chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('offline-pos-search-field'),
                        controller: _searchController,
                        onChanged: (val) {
                          widget.menuController.onSearchChanged(val);
                          setState(() {});
                        },
                        decoration: InputDecoration(
                          hintText: 'Cari produk...',
                          hintStyle: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13.5,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchController.clear();
                                    widget.menuController.onSearchChanged('');
                                    setState(() {});
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: _isRowLayout
                          ? 'Tampilan Grid'
                          : 'Tampilan Baris',
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: OutlinedButton(
                          key: const Key('offline-pos-layout-toggle'),
                          onPressed: () =>
                              setState(() => _isRowLayout = !_isRowLayout),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: _isRowLayout
                                ? AppColors.iceBlue
                                : AppColors.surface,
                            side: BorderSide(
                              color: _isRowLayout
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Icon(
                            _isRowLayout
                                ? Icons.grid_view_rounded
                                : Icons.view_list_rounded,
                            size: 22,
                            color: _isRowLayout
                                ? AppColors.primary
                                : AppColors.brandNavy,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _CategoryChip(
                        key: const Key('offline-pos-cat-ALL'),
                        label: 'Semua',
                        selected: selectedCatId == 'ALL',
                        onTap: () => widget.menuController.selectCategory('ALL'),
                      ),
                      if (widget.buffetPrasmananEnabled) ...[
                        const SizedBox(width: 8),
                        _PrasmananChip(
                          key: const Key('offline-pos-prasmanan-button'),
                          onTap: _openBuffetBuilder,
                        ),
                      ],
                      for (final cat in categories) ...[
                        const SizedBox(width: 8),
                        _CategoryChip(
                          key: Key('offline-pos-cat-${cat.id}'),
                          label: cat.name,
                          selected: selectedCatId == cat.id,
                          onTap: () =>
                              widget.menuController.selectCategory(cat.id),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Multi-column Product Grid
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 42,
                            color: AppColors.textMuted.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Produk tidak ditemukan',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandNavy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Coba ubah kata kunci atau pilih kategori lain.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : _isRowLayout
                ? ListView.separated(
                    key: const Key('offline-pos-row-list'),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      bottomPadding,
                    ),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final inCart = widget.cartController.quantityForMenuItem(
                        item.id,
                      );
                      final outOfStock = _isOutOfStock(item);
                      return Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          key: Key('offline-pos-product-${item.id}'),
                          onTap: outOfStock
                              ? null
                              : () => _handleProductTap(item),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: inCart > 0
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: inCart > 0 ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.iceBlue,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    item.isDrink
                                        ? Icons.local_cafe_rounded
                                        : Icons.restaurant_rounded,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Text(
                                            CurrencyFormatter.formatRupiah(
                                              item.priceAmount,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          if (_stockTrackingEnabled) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                              outOfStock
                                                  ? '• Stok Habis'
                                                  : '• Stok: ${item.stockQty}',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: outOfStock
                                                    ? AppColors.error
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (inCart > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${inCart}x',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: outOfStock
                                          ? AppColors.inputFill
                                          : AppColors.iceBlue,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                      color: outOfStock
                                          ? AppColors.textMuted
                                          : AppColors.primary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  )
                : LayoutBuilder(
                    builder: (context, gridConstraints) {
                      final textScale =
                          MediaQuery.textScalerOf(context).scale(1);
                      final highScale = textScale > 1.4;
                      final int crossAxisCount;
                      if (highScale) {
                        crossAxisCount = isTabletOrDesktop ? 3 : 2;
                      } else if (isTabletOrDesktop) {
                        crossAxisCount =
                            gridConstraints.maxWidth >= 780 ? 5 : 4;
                      } else {
                        crossAxisCount = 3;
                      }
                      final double mainAxisExtent = highScale ? 220 : 148;

                      return GridView.builder(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          bottomPadding,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          mainAxisExtent: mainAxisExtent,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final inCart = widget.cartController
                              .quantityForMenuItem(item.id);
                          return _OfflineProductTile(
                            key: Key('offline-pos-product-${item.id}'),
                            item: item,
                            isOutOfStock: _isOutOfStock(item),
                            stockTrackingEnabled: _stockTrackingEnabled,
                            quantityInCart: inCart,
                            onTap: () => _handleProductTap(item),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartSheet({
    required bool isTabletOrDesktop,
    VoidCallback? onPayPressed,
  }) {
    final items = widget.cartController.items;
    final totalCount = widget.cartController.totalItemCount;
    final totalAmount = widget.cartController.totalAmount;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: isTabletOrDesktop
            ? null
            : const BorderRadius.vertical(top: Radius.circular(24)),
        border: isTabletOrDesktop
            ? null
            : const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: isTabletOrDesktop
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            mainAxisSize:
                isTabletOrDesktop ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Keranjang Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Keranjang ($totalCount)',
                      key: const Key('offline-cart-header'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandNavy,
                      ),
                    ),
                  ),
                  if (items.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('offline-cart-clear-button'),
                      onPressed: widget.cartController.clearCart,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Hapus Semua',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),

              // Cart Items List
              if (isTabletOrDesktop)
                Expanded(child: _buildCartItemsList(items))
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 150),
                  child: _buildCartItemsList(items),
                ),

              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 10),

              // Total & Bayar > Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Total Tagihan',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatRupiah(totalAmount),
                          key: const Key('offline-cart-total'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      key: const Key('offline-cart-pay-button'),
                      onPressed: totalAmount > 0
                          ? (onPayPressed ?? _openCheckoutModal)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.border,
                        disabledForegroundColor: AppColors.textMuted,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Bayar',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartItemsList(List<CartItem> items) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Text(
          'Tap produk untuk menambahkan item ke keranjang.',
          style: TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      itemCount: items.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 12, color: AppColors.inputFill),
      itemBuilder: (context, index) {
        final item = items[index];
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.menuItem.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandNavy,
                    ),
                  ),
                  Text(
                    item.modifierSummary.isNotEmpty
                        ? '${CurrencyFormatter.formatRupiah(item.unitPrice)} • ${item.modifierSummary}'
                        : CurrencyFormatter.formatRupiah(item.unitPrice),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StepperIconButton(
                    key: Key('offline-cart-dec-${item.id}'),
                    icon: Icons.remove_rounded,
                    tooltip: 'Kurangi',
                    onTap: () => _decrementCartItem(item),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '${item.quantity}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandNavy,
                      ),
                    ),
                  ),
                  _StepperIconButton(
                    key: Key('offline-cart-inc-${item.id}'),
                    icon: Icons.add_rounded,
                    tooltip: 'Tambah',
                    onTap: () => _incrementCartItem(item),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineProductTile extends StatelessWidget {
  final MenuItem item;
  final bool isOutOfStock;
  final bool stockTrackingEnabled;
  final int quantityInCart;
  final VoidCallback onTap;

  const _OfflineProductTile({
    super.key,
    required this.item,
    required this.isOutOfStock,
    required this.stockTrackingEnabled,
    required this.quantityInCart,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage =
        (item.localImagePath != null && item.localImagePath!.isNotEmpty) ||
        (item.imageUrl != null && item.imageUrl!.isNotEmpty);

    return Material(
      color: isOutOfStock
          ? AppColors.surface.withValues(alpha: 0.65)
          : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isOutOfStock ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: quantityInCart > 0 ? AppColors.primary : AppColors.border,
              width: quantityInCart > 0 ? 1.5 : 1,
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Product Visual
                  Center(
                    child: hasImage
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: MenuImageView(
                              item: item,
                              width: 44,
                              height: 44,
                            ),
                          )
                        : Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: item.isDrink
                                  ? AppColors.iceBlue
                                  : AppColors.warningBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item.isDrink
                                  ? Icons.local_cafe_rounded
                                  : Icons.fastfood_rounded,
                              size: 22,
                              color: item.isDrink
                                  ? AppColors.primary
                                  : AppColors.amberDeep,
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: isOutOfStock
                            ? AppColors.textMuted
                            : AppColors.brandNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.formatRupiah(item.priceAmount),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: isOutOfStock
                          ? AppColors.textMuted
                          : AppColors.primary,
                    ),
                  ),
                  if (stockTrackingEnabled && item.stockQty != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      isOutOfStock ? 'Habis' : 'Stok: ${item.stockQty}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isOutOfStock
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                    ),
                  ] else if (!item.isAvailable) ...[
                    const SizedBox(height: 2),
                    const Text(
                      'Habis',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
              if (quantityInCart > 0)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${quantityInCart}x',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _StepperIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Tooltip(
        message: tooltip,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 16, color: AppColors.brandNavy),
        ),
      ),
    );
  }
}

class _PrasmananChip extends StatelessWidget {
  final VoidCallback onTap;

  const _PrasmananChip({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.4),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.ramen_dining_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              SizedBox(width: 6),
              Text(
                'Prasmanan',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
