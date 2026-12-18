import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../widgets/app_button.dart';

/// First-run "Tentang Kivo" introduction screen matching `design/index.html`.
class KivoIntroScreen extends StatelessWidget {
  const KivoIntroScreen({
    super.key,
    required this.onContinue,
    this.onBack,
  });

  final VoidCallback onContinue;
  final VoidCallback? onBack;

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
                              Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        'assets/images/logo_transparent.png',
                                        width: 42,
                                        height: 42,
                                        fit: BoxFit.contain,
                                        semanticLabel: 'Ikon Kivo',
                                      ),
                                      const SizedBox(width: 10),
                                      Image.asset(
                                        'assets/images/kivo_wordmark.png',
                                        height: 26,
                                        fit: BoxFit.contain,
                                        semanticLabel: 'Kivo',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Tentang Kivo',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.headline.copyWith(
                                      color: AppColors.brandNavy,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 320),
                                    child: Text(
                                      'Satu aplikasi kasir & operasional modern untuk usaha yang berkembang.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              const Column(
                                children: [
                                  _IntroHighlightCard(
                                    icon: Icons.layers_outlined,
                                    title: 'Multi-Kanal & Harga Fleksibel',
                                    description:
                                        'Kelola penjualan dari Kasir, Web, hingga WhatsApp dalam satu aplikasi dengan pilihan paket harga fleksibel mulai dari Free offline hingga Pro.',
                                  ),
                                  SizedBox(height: 12),
                                  _IntroHighlightCard(
                                    icon: Icons.chat_bubble_outline_rounded,
                                    title: 'Support WhatsApp Bot Otomatis',
                                    description:
                                        'Terintegrasi dengan WhatsApp Bot (Hermes & GOWA) untuk menerima pesanan dan mengirim pembaruan status ke pelanggan secara otomatis.',
                                  ),
                                  SizedBox(height: 12),
                                  _IntroHighlightCard(
                                    icon: Icons.wifi_off_rounded,
                                    title: 'Offline-First & Rekap Keuangan Instan',
                                    description:
                                        'Tetap lancar bertransaksi tanpa koneksi internet di paket Free, lengkap dengan kontrol stok dan laporan penjualan harian.',
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AppButton(
                                    label: 'Lanjutkan',
                                    icon: Icons.arrow_forward_rounded,
                                    isFullWidth: true,
                                    onPressed: onContinue,
                                  ),
                                  if (onBack != null) ...[
                                    const SizedBox(height: 6),
                                    TextButton(
                                      onPressed: onBack,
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

class _IntroHighlightCard extends StatelessWidget {
  const _IntroHighlightCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.iceBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 22,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.brandNavy,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.48,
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
