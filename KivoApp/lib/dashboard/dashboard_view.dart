import 'package:flutter/material.dart';

import '../core/plan_entitlement.dart';
import '../core/utils/currency_formatter.dart';
import '../queue/controllers/queue_controller.dart';
import '../queue/models/queue_order.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_feedback.dart';
import '../widgets/kivo_guide_sheet.dart';
import 'models/dashboard_state.dart';
import 'models/operational_summary.dart';
import 'widgets/freshness_indicator.dart';
import 'widgets/hero_sales_card.dart';
import 'widgets/quick_menu_card.dart';

/// DashboardView renders the Beranda operational overview for Kivo.KasirPos
/// matching the approved `design/index.html` layout.
class DashboardView extends StatelessWidget {
  final DashboardState state;
  final VoidCallback? onRefresh;
  final VoidCallback? onNavigateToPos;
  final VoidCallback? onNavigateToQueue;
  final VoidCallback? onNavigateToTransactions;
  final VoidCallback? onNavigateToKds;
  final VoidCallback? onNavigateToMenu;
  final VoidCallback? onTapStok;
  final VoidCallback? onNavigateToReports;
  final VoidCallback? onTapPengeluaran;
  final VoidCallback? onNavigateToSettings;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenOutletSwitcher;
  final String? userName;
  final String? outletName;
  final bool isOnline;
  final bool kdsEnabled;
  final bool hasUnreadNotification;
  final PlanTier planTier;
  final int trendPercent;
  final List<double> sparklinePoints;
  final QueueController? queueController;
  final ValueChanged<QueueOrder>? onSelectOrder;

  const DashboardView({
    super.key,
    required this.state,
    this.onRefresh,
    this.onNavigateToPos,
    this.onNavigateToQueue,
    this.onNavigateToTransactions,
    this.onNavigateToKds,
    this.onNavigateToMenu,
    this.onTapStok,
    this.onNavigateToReports,
    this.onTapPengeluaran,
    this.onNavigateToSettings,
    this.onOpenNotifications,
    this.onOpenOutletSwitcher,
    this.userName,
    this.outletName,
    this.isOnline = true,
    this.kdsEnabled = false,
    this.hasUnreadNotification = true,
    this.planTier = PlanTier.free,
    this.trendPercent = 12,
    this.sparklinePoints = const [0.14, 0.42, 0.36, 0.68, 0.62, 0.88],
    this.queueController,
    this.onSelectOrder,
  });

  static String formatIndonesianDate(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final dayName = days[date.weekday - 1];
    final monthName = months[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  static String getGreeting(DateTime date) {
    final hour = date.hour;
    if (hour >= 4 && hour < 11) return 'SELAMAT PAGI';
    if (hour >= 11 && hour < 15) return 'SELAMAT SIANG';
    if (hour >= 15 && hour < 18) return 'SELAMAT SORE';
    return 'SELAMAT MALAM';
  }

  String get _effectiveOutletName {
    final trimmed = outletName?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return 'Toko Kita';
  }

  VoidCallback? get _effectiveTransactionsCallback =>
      onNavigateToTransactions ?? onNavigateToQueue;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case DashboardStatus.loading:
        return const Center(
          child: AppLoadingState(
            message: 'Memuat ringkasan operasional kasir...',
          ),
        );

      case DashboardStatus.error:
        return Center(
          child: AppErrorState(
            message:
                state.errorMessage ?? 'Gagal memuat ringkasan operasional.',
            onRetry: onRefresh,
          ),
        );

      case DashboardStatus.empty:
        return Center(
          child: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Tidak Ada Pesanan Aktif',
            description:
                'Belum ada pesanan yang sedang diproses saat ini. Siap melayani pelanggan baru.',
            actionLabel: 'Buat Pesanan Baru',
            onAction: onNavigateToPos,
          ),
        );

      case DashboardStatus.success:
        final summary =
            state.summary ?? OperationalSummary(lastUpdatedAt: DateTime.now());
        return _buildSuccessContent(context, summary);
    }
  }

  Widget _buildSuccessContent(
    BuildContext context,
    OperationalSummary summary,
  ) {
    final orders = _recentOrders();

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        key: const PageStorageKey('cashier_dashboard_scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopHeader(context),
            if (summary.isStale || summary.isOffline) ...[
              const SizedBox(height: AppSpacing.sm),
              FreshnessIndicator(summary: summary, onRefresh: onRefresh),
            ],
            const SizedBox(height: AppSpacing.lg),
            HeroSalesCard(
              totalRevenue: summary.totalRevenue,
              trendPercent: trendPercent,
              sparklinePoints: sparklinePoints,
              onTap: onNavigateToReports,
            ),
            const SizedBox(height: AppSpacing.lg),
            QuickMenuCard(
              planTier: planTier,
              kdsEnabled: kdsEnabled,
              onTapKasir: onNavigateToPos,
              onTapTransaksi: _effectiveTransactionsCallback,
              onTapProduk: onNavigateToMenu,
              onTapLaporan: onNavigateToReports,
              onTapStok: onTapStok ?? onNavigateToMenu,
              onTapPengeluaran: onTapPengeluaran ?? onNavigateToReports,
              onTapKds: onNavigateToKds ?? _effectiveTransactionsCallback,
              onOpenSettings: onNavigateToSettings,
            ),
            const SizedBox(height: AppSpacing.xl),
            _buildRecentActivityHeader(),
            const SizedBox(height: AppSpacing.sm),
            _buildRecentActivityCard(orders),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Selamat datang,',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              InkWell(
                key: const Key('beranda-outlet-switcher'),
                onTap: onOpenOutletSwitcher ?? onNavigateToSettings,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _effectiveOutletName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandNavy,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppColors.brandNavy,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: IconButton(
            key: const Key('beranda-guide-button'),
            tooltip: 'Panduan Cepat',
            onPressed: () => KivoGuideSheet.show(context),
            constraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 48,
            ),
            icon: const Icon(
              Icons.help_outline_rounded,
              size: 22,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: IconButton(
                key: const Key('notification-permission-button'),
                tooltip: 'Notifikasi & Pengaturan',
                onPressed: onOpenNotifications ?? onNavigateToSettings,
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  size: 22,
                  color: AppColors.brandNavy,
                ),
              ),
            ),
            if (hasUnreadNotification)
              Positioned(
                top: 10,
                right: 11,
                child: Container(
                  key: const Key('beranda-bell-indicator'),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.accentRed,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentActivityHeader() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        const Text(
          'Aktivitas Terbaru',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.brandNavy,
            letterSpacing: -0.2,
          ),
        ),
        InkWell(
          key: const Key('beranda-lihat-semua'),
          onTap: _effectiveTransactionsCallback,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Lihat Semua',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<QueueOrder> _recentOrders() {
    final controller = queueController;
    if (controller == null || controller.allOrders.isEmpty) {
      return const [];
    }
    final sorted = List<QueueOrder>.from(controller.allOrders)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted.take(4).toList(growable: false);
  }

  Widget _buildRecentActivityCard(List<QueueOrder> orders) {
    return Container(
      key: const Key('recent-activity-card'),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: orders.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.iceBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Belum ada aktivitas transaksi',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brandNavy,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Transaksi yang dibuat dari Kasir akan tampil di sini.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (onNavigateToPos != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        onTap: onNavigateToPos,
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Text(
                            'Buka Kasir',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < orders.length; i++) ...[
                  _buildOrderRow(orders[i]),
                  if (i < orders.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.border,
                    ),
                ],
              ],
            ),
    );
  }

  Widget _buildOrderRow(QueueOrder order) {
    final hour = order.createdAt.hour.toString().padLeft(2, '0');
    final minute = order.createdAt.minute.toString().padLeft(2, '0');
    final methodLabel = (order.paymentMethod ?? '').trim();
    final subtitle = methodLabel.isNotEmpty
        ? '$hour:$minute • $methodLabel'
        : '$hour:$minute';

    return InkWell(
      onTap: onSelectOrder != null
          ? () => onSelectOrder!(order)
          : _effectiveTransactionsCallback,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.iceBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.point_of_sale_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Transaksi ${order.orderNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
              Text(
                CurrencyFormatter.formatRupiah(order.totalAmount),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brandNavy,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
