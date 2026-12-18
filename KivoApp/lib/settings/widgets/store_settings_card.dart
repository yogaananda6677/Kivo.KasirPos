import 'dart:async';
import 'package:flutter/material.dart';

import '../../data/local/app_settings_repository.dart';
import '../../theme/app_colors.dart';

/// Card widget for **Pengaturan Toko** feature toggles persisted in SQLite `app_settings`.
class StoreSettingsCard extends StatefulWidget {
  final AppSettingsRepository? settingsRepository;
  final bool? initialStockTrackingEnabled;
  final bool? initialModifiersEnabled;
  final bool? initialKdsModeEnabled;
  final bool? initialBuffetPrasmananEnabled;
  final VoidCallback? onSettingsChanged;
  final ValueChanged<bool>? onKdsModeChanged;
  final ValueChanged<bool>? onBuffetPrasmananChanged;

  const StoreSettingsCard({
    super.key,
    this.settingsRepository,
    this.initialStockTrackingEnabled,
    this.initialModifiersEnabled,
    this.initialKdsModeEnabled,
    this.initialBuffetPrasmananEnabled,
    this.onSettingsChanged,
    this.onKdsModeChanged,
    this.onBuffetPrasmananChanged,
  });

  @override
  State<StoreSettingsCard> createState() => _StoreSettingsCardState();
}

class _StoreSettingsCardState extends State<StoreSettingsCard> {
  bool _stockTrackingEnabled = true;
  bool _modifiersEnabled = false;
  bool _kdsModeEnabled = false;
  bool _buffetPrasmananEnabled = false;
  bool _buffetBrothEnabled = true;
  bool _buffetSpicyEnabled = true;
  List<String> _brothOptions = List<String>.from(
    AppSettingsRepository.defaultBuffetBrothOptions,
  );

  @override
  void initState() {
    super.initState();
    _stockTrackingEnabled = widget.initialStockTrackingEnabled ?? true;
    _modifiersEnabled = widget.initialModifiersEnabled ?? false;
    _kdsModeEnabled = widget.initialKdsModeEnabled ?? false;
    _buffetPrasmananEnabled = widget.initialBuffetPrasmananEnabled ?? false;
    unawaited(_load());
  }

  Future<void> _load() async {
    final repo = widget.settingsRepository;
    if (repo == null) return;
    try {
      final stock = widget.initialStockTrackingEnabled ??
          await repo.getStockTrackingEnabled();
      final modifiers = widget.initialModifiersEnabled ??
          await repo.getModifiersEnabled();
      final kds = widget.initialKdsModeEnabled ??
          await repo.getKdsModeEnabled();
      final buffet = widget.initialBuffetPrasmananEnabled ??
          await repo.getBuffetPrasmananEnabled();
      final brothEnabled = await repo.getBuffetBrothEnabled();
      final spicyEnabled = await repo.getBuffetSpicyEnabled();
      final brothOptions = await repo.getBuffetBrothOptions();
      if (!mounted) return;
      setState(() {
        _stockTrackingEnabled = stock;
        _modifiersEnabled = modifiers;
        _kdsModeEnabled = kds;
        _buffetPrasmananEnabled = buffet;
        _buffetBrothEnabled = brothEnabled;
        _buffetSpicyEnabled = spicyEnabled;
        _brothOptions = brothOptions;
      });
    } catch (_) {
      // Keep current defaults in environments without SQLite.
    }
  }

  Future<void> _toggleStockTracking(bool value) async {
    setState(() => _stockTrackingEnabled = value);
    await widget.settingsRepository?.setStockTrackingEnabled(value);
    widget.onSettingsChanged?.call();
  }

  Future<void> _toggleModifiers(bool value) async {
    setState(() => _modifiersEnabled = value);
    await widget.settingsRepository?.setModifiersEnabled(value);
    widget.onSettingsChanged?.call();
  }

  Future<void> _toggleKdsMode(bool value) async {
    setState(() => _kdsModeEnabled = value);
    await widget.settingsRepository?.setKdsModeEnabled(value);
    widget.onKdsModeChanged?.call(value);
    widget.onSettingsChanged?.call();
  }

  Future<void> _toggleBuffetPrasmanan(bool value) async {
    setState(() => _buffetPrasmananEnabled = value);
    await widget.settingsRepository?.setBuffetPrasmananEnabled(value);
    widget.onBuffetPrasmananChanged?.call(value);
    widget.onSettingsChanged?.call();
  }

  Future<void> _toggleBuffetBroth(bool value) async {
    setState(() => _buffetBrothEnabled = value);
    await widget.settingsRepository?.setBuffetBrothEnabled(value);
    widget.onSettingsChanged?.call();
  }

  Future<void> _toggleBuffetSpicy(bool value) async {
    setState(() => _buffetSpicyEnabled = value);
    await widget.settingsRepository?.setBuffetSpicyEnabled(value);
    widget.onSettingsChanged?.call();
  }

  Future<void> _addBrothOption() async {
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => const _AddBrothDialog(),
    );
    if (added == null || added.isEmpty) return;
    if (_brothOptions.any((e) => e.toLowerCase() == added.toLowerCase())) {
      return;
    }
    final next = [..._brothOptions, added];
    setState(() => _brothOptions = next);
    await widget.settingsRepository?.setBuffetBrothOptions(next);
    widget.onSettingsChanged?.call();
  }

  Future<void> _removeBrothOption(String option) async {
    if (_brothOptions.length <= 1) return;
    final next = _brothOptions.where((e) => e != option).toList();
    setState(() => _brothOptions = next);
    await widget.settingsRepository?.setBuffetBrothOptions(next);
    widget.onSettingsChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildToggleTile(
            tileKey: const ValueKey('toggle_stock_tracking'),
            icon: Icons.inventory_2_outlined,
            title: 'Lacak Stok Produk',
            subtitle:
                'Tampilkan jumlah stok dan kurangi otomatis saat transaksi selesai.',
            value: _stockTrackingEnabled,
            onChanged: _toggleStockTracking,
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildToggleTile(
            tileKey: const ValueKey('toggle_modifiers_fnb'),
            icon: Icons.tune_rounded,
            title: 'Aktifkan Varian & Topping (Mode F&B)',
            subtitle:
                'Tampilkan opsi varian rasa, ukuran, atau topping pada form produk.',
            value: _modifiersEnabled,
            onChanged: _toggleModifiers,
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildToggleTile(
            tileKey: const ValueKey('toggle_kds_mode'),
            icon: Icons.soup_kitchen_outlined,
            title: 'Aktifkan Dapur (KDS)',
            subtitle:
                'Tampilkan antrean dapur untuk pesanan makanan & minuman (opsional).',
            value: _kdsModeEnabled,
            onChanged: _toggleKdsMode,
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildToggleTile(
            tileKey: const ValueKey('toggle_buffet_prasmanan'),
            icon: Icons.ramen_dining_outlined,
            title: 'Topping Prasmanan (Mode F&B)',
            subtitle:
                'Aktifkan tabel topping khusus dan mode racik prasmanan di Kasir.',
            value: _buffetPrasmananEnabled,
            onChanged: _toggleBuffetPrasmanan,
          ),
          if (_buffetPrasmananEnabled) ...[
            const Divider(height: 1, indent: 64, color: AppColors.border),
            _buildToggleTile(
              tileKey: const ValueKey('toggle_buffet_broth'),
              icon: Icons.soup_kitchen_rounded,
              title: 'Opsi Tipe Kuah',
              subtitle:
                  'Tampilkan pilihan kuah pada racik prasmanan (bisa dimatikan).',
              value: _buffetBrothEnabled,
              onChanged: _toggleBuffetBroth,
            ),
            if (_buffetBrothEnabled)
              Padding(
                padding: const EdgeInsets.fromLTRB(64, 0, 16, 12),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final opt in _brothOptions)
                      InputChip(
                        label: Text(
                          opt,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onDeleted: _brothOptions.length > 1
                            ? () => _removeBrothOption(opt)
                            : null,
                        visualDensity: VisualDensity.compact,
                        backgroundColor: AppColors.inputFill,
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ActionChip(
                      key: const Key('add-broth-option-chip'),
                      avatar: const Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      label: const Text(
                        'Tambah Kuah',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      onPressed: _addBrothOption,
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppColors.iceBlue,
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 1, indent: 64, color: AppColors.border),
            _buildToggleTile(
              tileKey: const ValueKey('toggle_buffet_spicy'),
              icon: Icons.local_fire_department_outlined,
              title: 'Opsi Level Pedas',
              subtitle:
                  'Tampilkan pilihan Level 0–5 pada racik prasmanan.',
              value: _buffetSpicyEnabled,
              onChanged: _toggleBuffetSpicy,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildToggleTile({
    required Key tileKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      key: tileKey,
      secondary: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.iceBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: AppColors.primary,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      value: value,
      activeThumbColor: Colors.white,
      activeTrackColor: AppColors.primary,
      inactiveThumbColor: AppColors.textMuted,
      inactiveTrackColor: AppColors.inputFill,
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.border,
      ),
      onChanged: onChanged,
    );
  }
}

class _AddBrothDialog extends StatefulWidget {
  const _AddBrothDialog();

  @override
  State<_AddBrothDialog> createState() => _AddBrothDialogState();
}

class _AddBrothDialogState extends State<_AddBrothDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Pilihan Kuah'),
      content: TextField(
        key: const Key('add-broth-input'),
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Contoh: Kuah Tomyam / Kuah Kaldu',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('add-broth-confirm'),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
