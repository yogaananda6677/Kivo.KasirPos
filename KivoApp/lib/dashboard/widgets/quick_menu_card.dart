import 'package:flutter/material.dart';

import '../../core/plan_entitlement.dart';
import '../../theme/app_colors.dart';
import '../../widgets/locked_feature_badge.dart';

/// Compact 4-column x 2-row (or 8-column on wide desktop) SaaS POS Quick Menu.
class QuickMenuCard extends StatelessWidget {
  const QuickMenuCard({
    super.key,
    this.planTier = PlanTier.free,
    this.kdsEnabled = false,
    this.onTapKasir,
    this.onTapTransaksi,
    this.onTapProduk,
    this.onTapLaporan,
    this.onTapStok,
    this.onTapPengeluaran,
    this.onTapKds,
    this.onTapWaBot,
    this.onOpenSettings,
  });

  final PlanTier planTier;
  final bool kdsEnabled;
  final VoidCallback? onTapKasir;
  final VoidCallback? onTapTransaksi;
  final VoidCallback? onTapProduk;
  final VoidCallback? onTapLaporan;
  final VoidCallback? onTapStok;
  final VoidCallback? onTapPengeluaran;
  final VoidCallback? onTapKds;
  final VoidCallback? onTapWaBot;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final gate = FeatureGate(activePlan: planTier);
    final bool kdsLocked = !gate.isUnlocked(AppFeature.kdsMode);
    final bool waBotLocked = !gate.isUnlocked(AppFeature.waBot);

    final items = <_QuickMenuItemData>[
      _QuickMenuItemData(
        key: const Key('quick-menu-kasir'),
        label: 'Kasir',
        icon: Icons.point_of_sale_rounded,
        tileColor: AppColors.iceBlue,
        iconColor: AppColors.primary,
        onTap: onTapKasir,
      ),
      _QuickMenuItemData(
        key: const Key('quick-menu-transaksi'),
        label: 'Transaksi',
        icon: Icons.receipt_long_rounded,
        tileColor: AppColors.iceBlue,
        iconColor: AppColors.primary,
        onTap: onTapTransaksi,
      ),
      _QuickMenuItemData(
        key: const Key('quick-menu-produk'),
        label: 'Produk',
        icon: Icons.inventory_2_rounded,
        tileColor: AppColors.iceBlue,
        iconColor: AppColors.primary,
        onTap: onTapProduk,
      ),
      _QuickMenuItemData(
        key: const Key('quick-menu-laporan'),
        label: 'Laporan',
        icon: Icons.bar_chart_rounded,
        tileColor: AppColors.iceBlue,
        iconColor: AppColors.primary,
        onTap: onTapLaporan,
      ),
      _QuickMenuItemData(
        key: const Key('quick-menu-stok'),
        label: 'Stok',
        icon: Icons.layers_rounded,
        tileColor: const Color(0xFFECFDF5),
        iconColor: AppColors.accentGreen,
        onTap: onTapStok ?? onTapProduk,
      ),
      _QuickMenuItemData(
        key: const Key('quick-menu-pengeluaran'),
        label: 'Pengeluaran',
        icon: Icons.account_balance_wallet_rounded,
        tileColor: const Color(0xFFFFF7ED),
        iconColor: const Color(0xFFEA580C),
        onTap: onTapPengeluaran ?? onTapLaporan,
      ),
      _QuickMenuItemData(
        key: const Key('quick-menu-kds'),
        label: 'Dapur KDS',
        icon: Icons.soup_kitchen_rounded,
        tileColor: !kdsLocked && kdsEnabled
            ? AppColors.iceBlue
            : const Color(0xFFF8FAFC),
        iconColor: !kdsLocked && kdsEnabled
            ? AppColors.primary
            : AppColors.textSecondary,
        lockedTier: kdsLocked ? gate.requiredTier(AppFeature.kdsMode) : null,
        onTap: kdsLocked
            ? () => showUpgradePlanSheet(
                context,
                title: 'Mode Dapur (KDS)',
                requiredTier: PlanTier.pro,
                description:
                    'Pantau antrean masak dapur secara real-time. Dapat diaktifkan/nonaktifkan di Pengaturan.',
              )
            : (kdsEnabled
                ? onTapKds
                : (onOpenSettings ?? onTapKds)),
      ),
      _QuickMenuItemData(
        key: const Key('quick-menu-wa-bot'),
        label: 'WA Bot',
        icon: Icons.chat_bubble_outline_rounded,
        tileColor: const Color(0xFFF8FAFC),
        iconColor: AppColors.textSecondary,
        lockedTier: waBotLocked ? gate.requiredTier(AppFeature.waBot) : null,
        onTap: waBotLocked
            ? () => showUpgradePlanSheet(
                context,
                title: 'WhatsApp Bot Otomatis',
                requiredTier: PlanTier.pro,
                description:
                    'Terima pesanan dan kirim notifikasi status ke pelanggan otomatis via Hermes & GOWA.',
              )
            : onTapWaBot,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWideDesktop = constraints.maxWidth >= 820;

        return Container(
          key: const Key('quick-menu-card'),
          padding: EdgeInsets.symmetric(
            horizontal: isWideDesktop ? 14 : 10,
            vertical: isWideDesktop ? 16 : 14,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08051336),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: isWideDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      Expanded(child: _QuickMenuItemButton(data: items[i])),
                      if (i < items.length - 1) const SizedBox(width: 8),
                    ],
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < 4; i++) ...[
                          Expanded(child: _QuickMenuItemButton(data: items[i])),
                          if (i < 3) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 4; i < 8; i++) ...[
                          Expanded(child: _QuickMenuItemButton(data: items[i])),
                          if (i < 7) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _QuickMenuItemData {
  const _QuickMenuItemData({
    required this.key,
    required this.label,
    required this.icon,
    required this.tileColor,
    required this.iconColor,
    this.lockedTier,
    this.onTap,
  });

  final Key key;
  final String label;
  final IconData icon;
  final Color tileColor;
  final Color iconColor;
  final PlanTier? lockedTier;
  final VoidCallback? onTap;
}

class _QuickMenuItemButton extends StatelessWidget {
  const _QuickMenuItemButton({required this.data});

  final _QuickMenuItemData data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: data.key,
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: data.tileColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        data.icon,
                        size: 22,
                        color: data.iconColor,
                      ),
                    ),
                    if (data.lockedTier != null)
                      Positioned(
                        top: -6,
                        right: -12,
                        child: Transform.scale(
                          scale: 0.78,
                          alignment: Alignment.topRight,
                          child: LockedFeatureBadge(
                            requiredTier: data.lockedTier!,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  data.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.25,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
