import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/local/local_database.dart';
import '../data/local/menu_local_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/app_feedback.dart';
import 'controllers/menu_controller.dart' as mc;
import 'models/menu_item.dart';

/// Focused stock-only management screen with quick `-` / `+` steppers and
/// tap-to-edit stock count (no category, channel, or full product editing).
class StockManagementView extends StatefulWidget {
  final mc.MenuController menuController;
  final MenuLocalRepository? menuRepository;
  final LocalDatabase? localDatabase;

  const StockManagementView({
    super.key,
    required this.menuController,
    this.menuRepository,
    this.localDatabase,
  });

  @override
  State<StockManagementView> createState() => _StockManagementViewState();
}

class _StockManagementViewState extends State<StockManagementView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isUpdating = false;

  MenuLocalRepository get _effectiveRepo =>
      widget.menuRepository ??
      MenuLocalRepository(widget.localDatabase ?? LocalDatabase());

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _adjustStock(MenuItem item, int delta) async {
    if (_isUpdating) return;
    final currentQty = item.stockQty ?? 0;
    final nextQty = (currentQty + delta).clamp(0, 999999);
    if (nextQty == currentQty) return;
    await _setExactStock(item, nextQty);
  }

  Future<void> _setExactStock(MenuItem item, int newQty) async {
    setState(() => _isUpdating = true);
    try {
      final currentQty = item.stockQty ?? 0;
      final delta = newQty - currentQty;
      if (delta != 0) {
        await _effectiveRepo.adjustProductStock(item.id, delta);
      }
      final snapshot = await _effectiveRepo.getCatalogWithFreshness();
      widget.menuController.setCatalog(
        snapshot.data.categories,
        snapshot.data.items,
      );
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdating = false);
        AppFeedback.show(
          context,
          message: 'Gagal memperbarui stok: $e',
          type: AppBannerType.error,
        );
      }
    }
  }

  Future<void> _showExactStockDialog(MenuItem item) async {
    final currentQty = item.stockQty ?? 0;
    final controller = TextEditingController(text: '$currentQty');
    final confirmed = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Atur Stok: ${item.name}'),
        content: TextField(
          key: Key('stock-exact-input-${item.id}'),
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Jumlah Stok',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim()) ?? currentQty;
              Navigator.of(ctx).pop(val.clamp(0, 999999));
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (confirmed != null && confirmed != currentQty) {
      await _setExactStock(item, confirmed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Kelola Stok',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.brandNavy,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: AnimatedBuilder(
        animation: widget.menuController,
        builder: (context, _) {
          final query = _searchQuery.trim().toLowerCase();
          final items = widget.menuController.allMenus.where((item) {
            if (!item.isAvailable) return false;
            if (query.isEmpty) return true;
            return item.name.toLowerCase().contains(query) ||
                item.sku.toLowerCase().contains(query);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  key: const Key('stock-search-field'),
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Cari produk untuk atur stok...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surface,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Text(
                          query.isEmpty
                              ? 'Belum ada produk aktif.'
                              : 'Produk "$query" tidak ditemukan.',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final qty = item.stockQty ?? 0;
                          final isLow = qty <= 5;
                          return Container(
                            key: Key('stock-row-${item.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                // Left: - [qty] + stepper
                                _StockStepperButton(
                                  key: Key('stock-minus-${item.id}'),
                                  icon: Icons.remove_rounded,
                                  enabled: !_isUpdating && qty > 0,
                                  onTap: () => _adjustStock(item, -1),
                                ),
                                InkWell(
                                  key: Key('stock-qty-${item.id}'),
                                  onTap: _isUpdating
                                      ? null
                                      : () => _showExactStockDialog(item),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 44,
                                      minHeight: 36,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$qty',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: isLow
                                            ? AppColors.warning
                                            : AppColors.brandNavy,
                                      ),
                                    ),
                                  ),
                                ),
                                _StockStepperButton(
                                  key: Key('stock-plus-${item.id}'),
                                  icon: Icons.add_rounded,
                                  enabled: !_isUpdating,
                                  isPrimary: true,
                                  onTap: () => _adjustStock(item, 1),
                                ),
                                const SizedBox(width: 12),
                                // Right: Product Name & Low Stock badge
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (isLow)
                                        const Text(
                                          'Stok menipis',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.warning,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StockStepperButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final bool isPrimary;
  final VoidCallback onTap;

  const _StockStepperButton({
    super.key,
    required this.icon,
    required this.enabled,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: !enabled
          ? AppColors.inputFill
          : (isPrimary ? AppColors.iceBlue : AppColors.inputFill),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 20,
            color: !enabled
                ? AppColors.textMuted
                : (isPrimary ? AppColors.primary : AppColors.brandNavy),
          ),
        ),
      ),
    );
  }
}
