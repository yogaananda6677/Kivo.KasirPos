import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/currency_formatter.dart';
import '../data/local/local_database.dart';
import '../data/local/topping_local_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/app_feedback.dart';
import 'models/topping_item.dart';

/// Dedicated management screen for the SQLite `toppings` table used by
/// **Topping Prasmanan** mode.
class ToppingManagementView extends StatefulWidget {
  final ToppingLocalRepository? toppingRepository;
  final LocalDatabase? localDatabase;

  const ToppingManagementView({
    super.key,
    this.toppingRepository,
    this.localDatabase,
  });

  @override
  State<ToppingManagementView> createState() => _ToppingManagementViewState();
}

class _ToppingManagementViewState extends State<ToppingManagementView> {
  final TextEditingController _searchController = TextEditingController();
  List<ToppingItem> _toppings = [];
  String _searchQuery = '';
  bool _showArchived = false;
  bool _isLoading = true;

  ToppingLocalRepository get _repo =>
      widget.toppingRepository ??
      ToppingLocalRepository(widget.localDatabase ?? LocalDatabase());

  @override
  void initState() {
    super.initState();
    unawaited(_loadToppings());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadToppings() async {
    setState(() => _isLoading = true);
    try {
      await _repo.ensureDefaultToppings();
      final items = await _repo.getToppings();
      if (!mounted) return;
      setState(() {
        _toppings = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppFeedback.show(
        context,
        message: 'Gagal memuat topping: $e',
        type: AppBannerType.error,
      );
    }
  }

  List<ToppingItem> get _filtered {
    final q = _searchQuery.trim().toLowerCase();
    return _toppings.where((item) {
      if (_showArchived ? item.isActive : !item.isActive) return false;
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.code.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openToppingForm({ToppingItem? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final categoryCtrl = TextEditingController(
      text: existing?.category ?? 'Umum',
    );
    final priceCtrl = TextEditingController(
      text: existing != null ? '${existing.priceIdr}' : '1000',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? '${existing.stockQty}' : '50',
    );
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'pcs');

    final saved = await showModalBottomSheet<ToppingItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Tambah Topping' : 'Edit Topping',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandNavy,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('topping-name-input'),
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Topping',
                    hintText: 'Contoh: Kerupuk, Dumpling Keju',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('topping-category-input'),
                  controller: categoryCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Topping',
                    hintText: 'Contoh: Kerupuk, Protein, Frozen Food',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('topping-price-input'),
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Harga (Rp)',
                          prefixText: 'Rp ',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        key: const Key('topping-stock-input'),
                        controller: stockCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Stok',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('topping-unit-input'),
                  controller: unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Satuan',
                    hintText: 'Contoh: pcs, sendok, porsi, butir',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    key: const Key('topping-save-button'),
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      final id =
                          existing?.id ??
                          'top-${DateTime.now().microsecondsSinceEpoch}';
                      Navigator.of(ctx).pop(
                        ToppingItem(
                          id: id,
                          code: existing?.code ?? '',
                          name: name,
                          category: categoryCtrl.text.trim().isEmpty
                              ? 'Umum'
                              : categoryCtrl.text.trim(),
                          priceIdr: int.tryParse(priceCtrl.text.trim()) ?? 0,
                          stockQty: int.tryParse(stockCtrl.text.trim()) ?? 0,
                          unit: unitCtrl.text.trim().isEmpty
                              ? 'pcs'
                              : unitCtrl.text.trim(),
                          isActive: existing?.isActive ?? true,
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Simpan Topping',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    nameCtrl.dispose();
    categoryCtrl.dispose();
    priceCtrl.dispose();
    stockCtrl.dispose();
    unitCtrl.dispose();

    if (saved == null) return;
    await _repo.upsertTopping(saved);
    await _loadToppings();
  }

  Future<void> _adjustStock(ToppingItem item, int delta) async {
    await _repo.adjustToppingStock(item.id, delta);
    await _loadToppings();
  }

  Future<void> _toggleArchive(ToppingItem item) async {
    await _repo.setToppingActive(item.id, !item.isActive);
    await _loadToppings();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Topping Prasmanan',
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('topping-search-field'),
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Cari topping prasmanan...',
                          hintStyle: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          filled: true,
                          fillColor: AppColors.surface,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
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
                    const SizedBox(width: 8),
                    Material(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        key: const Key('add-topping-button'),
                        onTap: () => _openToppingForm(),
                        borderRadius: BorderRadius.circular(12),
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
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('topping-filter-active'),
                      label: const Text('Aktif'),
                      selected: !_showArchived,
                      onSelected: (s) {
                        if (s) setState(() => _showArchived = false);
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
                      key: const Key('topping-filter-archived'),
                      label: const Text('Arsip'),
                      selected: _showArchived,
                      onSelected: (s) {
                        if (s) setState(() => _showArchived = true);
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
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                ? Center(
                    child: Text(
                      _showArchived
                          ? 'Belum ada topping yang diarsipkan.'
                          : 'Belum ada topping aktif.',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Container(
                        key: Key('topping-row-${item.id}'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.brandNavy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.category} • ${CurrencyFormatter.formatRupiah(item.priceIdr)}/${item.unit} • Stok: ${item.stockQty}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: Key('topping-stock-dec-${item.id}'),
                              tooltip: 'Kurangi stok',
                              onPressed: item.stockQty > 0
                                  ? () => _adjustStock(item, -1)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            IconButton(
                              key: Key('topping-stock-inc-${item.id}'),
                              tooltip: 'Tambah stok',
                              onPressed: () => _adjustStock(item, 1),
                              icon: const Icon(
                                Icons.add_circle_outline,
                                color: AppColors.primary,
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'edit') {
                                  _openToppingForm(existing: item);
                                } else if (v == 'archive') {
                                  _toggleArchive(item);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit Topping'),
                                ),
                                PopupMenuItem(
                                  value: 'archive',
                                  child: Text(
                                    item.isActive ? 'Arsipkan' : 'Pulihkan',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
