import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';

/// Preset mode usaha yang dipilih saat onboarding pertama kali.
enum StoreBusinessPreset {
  general('general'),
  prasmananFnb('prasmanan_fnb');

  const StoreBusinessPreset(this.storageKey);
  final String storageKey;
}

/// Zero-login store name & business preset setup screen for offline `free` tier onboarding.
class StoreSetupScreen extends StatefulWidget {
  const StoreSetupScreen({
    super.key,
    required this.onSubmit,
    this.onPresetSelected,
    this.onBack,
    this.initialStoreName = '',
    this.initialPreset = StoreBusinessPreset.general,
  });

  final FutureOr<void> Function(String outletName) onSubmit;
  final FutureOr<void> Function(StoreBusinessPreset preset)? onPresetSelected;
  final VoidCallback? onBack;
  final String initialStoreName;
  final StoreBusinessPreset initialPreset;

  @override
  State<StoreSetupScreen> createState() => _StoreSetupScreenState();
}

class _StoreSetupScreenState extends State<StoreSetupScreen> {
  late final TextEditingController _controller;
  late StoreBusinessPreset _selectedPreset;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialStoreName);
    _selectedPreset = widget.initialPreset;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isSaving) return;
    final raw = _controller.text.trim();
    final outletName = raw.isEmpty ? 'Toko Kita' : raw;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await widget.onPresetSelected?.call(_selectedPreset);
      await widget.onSubmit(outletName);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal menyimpan nama toko. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.surface,
              Color(0xFFF4F8FF),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -70,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.06),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -80,
              left: -60,
              child: IgnorePointer(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.05),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.lg,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - AppSpacing.lg * 2,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: AppSpacing.sm),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/images/logo_transparent.png',
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.contain,
                                      semanticLabel: 'Ikon Kivo',
                                    ),
                                    const SizedBox(width: 10),
                                    Image.asset(
                                      'assets/images/kivo_wordmark.png',
                                      height: 24,
                                      fit: BoxFit.contain,
                                      semanticLabel: 'Kivo',
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.lg,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Setup Toko',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.headline.copyWith(
                                        color: AppColors.brandNavy,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 320,
                                        ),
                                        child: Text(
                                          'Atur identitas toko Anda untuk mulai mencatat transaksi.',
                                          textAlign: TextAlign.center,
                                          style: AppTypography.bodySmall.copyWith(
                                            color: AppColors.textSecondary,
                                            fontSize: 13,
                                            height: 1.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xl),
                                    AppTextField(
                                      controller: _controller,
                                      label: 'Nama Toko / Usaha',
                                      hintText: 'Toko Kita',
                                      textInputAction: TextInputAction.done,
                                      enabled: !_isSaving,
                                      errorText: _errorMessage,
                                      prefixIcon: const Icon(
                                        Icons.storefront_outlined,
                                        color: AppColors.textSecondary,
                                      ),
                                      onSubmitted: (_) => _handleSubmit(),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Nama toko akan tampil di Beranda dan struk transaksi. Semua data tersimpan aman secara offline di perangkat ini.',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                        fontSize: 12.5,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    const Text(
                                      'Pilih Arah / Mode Usaha',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.brandNavy,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _PresetOptionCard(
                                      key: const Key('preset-general'),
                                      icon: Icons.point_of_sale_rounded,
                                      title: 'Kasir Toko / Usaha Umum',
                                      subtitle:
                                          'Cocok untuk retail, kedai kopi, atau kasir cepat tanpa mode prasmanan.',
                                      selected: _selectedPreset ==
                                          StoreBusinessPreset.general,
                                      onTap: _isSaving
                                          ? null
                                          : () => setState(() {
                                              _selectedPreset =
                                                  StoreBusinessPreset.general;
                                            }),
                                    ),
                                    const SizedBox(height: 8),
                                    _PresetOptionCard(
                                      key: const Key('preset-prasmanan-fnb'),
                                      icon: Icons.ramen_dining_rounded,
                                      title: 'Kedai Seblak / Prasmanan F&B',
                                      subtitle:
                                          'Aktifkan mode racik prasmanan, tabel topping khusus, opsi kuah/pedas, dan Dapur KDS.',
                                      selected: _selectedPreset ==
                                          StoreBusinessPreset.prasmananFnb,
                                      onTap: _isSaving
                                          ? null
                                          : () => setState(() {
                                              _selectedPreset =
                                                  StoreBusinessPreset
                                                      .prasmananFnb;
                                            }),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AppButton(
                                    label: 'Mulai Gunakan Kivo',
                                    icon: Icons.arrow_forward_rounded,
                                    isFullWidth: true,
                                    isLoading: _isSaving,
                                    onPressed: _handleSubmit,
                                  ),
                                  if (widget.onBack != null) ...[
                                    const SizedBox(height: 6),
                                    TextButton(
                                      onPressed: _isSaving ? null : widget.onBack,
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size.fromHeight(
                                          AppSpacing.minTouchTarget,
                                        ),
                                        foregroundColor: AppColors.textSecondary,
                                      ),
                                      child: const Text('Kembali'),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  const _PresetOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.iceBlue : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.14)
                      : AppColors.inputFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 20,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
