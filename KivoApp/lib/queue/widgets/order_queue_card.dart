import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/status_semantics.dart';
import '../models/queue_order.dart';

/// Compact transaction card optimized for a cashier's one-handed workflow.
class OrderQueueCard extends StatelessWidget {
  final QueueOrder order;
  final DateTime? now;
  final void Function(QueueOrder order, String newStatus)? onStatusChanged;
  final void Function(QueueOrder order)? onPayOrder;
  final VoidCallback? onTap;

  const OrderQueueCard({
    super.key,
    required this.order,
    this.now,
    this.onStatusChanged,
    this.onPayOrder,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final currentTime = now ?? DateTime.now();
    final elapsedMinutes = currentTime.difference(order.createdAt).inMinutes;
    final isOverdue = order.isOverdueAt(currentTime);

    return Semantics(
      label: '${order.displayQueueTitle}, ${order.customerName}',
      child: Material(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(elapsedMinutes, isOverdue),
                const SizedBox(height: 12),
                _buildOrderContent(),
                const SizedBox(height: 12),
                _buildActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String formatElapsed(int elapsedMinutes) {
    if (elapsedMinutes <= 0) return 'baru saja';
    if (elapsedMinutes < 60) return '$elapsedMinutes mnt';
    if (elapsedMinutes < 1440) {
      final hours = elapsedMinutes ~/ 60;
      final mins = elapsedMinutes % 60;
      return mins == 0 ? '${hours}j' : '${hours}j ${mins}m';
    }
    final days = elapsedMinutes ~/ 1440;
    final remHours = (elapsedMinutes % 1440) ~/ 60;
    return remHours == 0 ? '${days}h' : '${days}h ${remHours}j';
  }

  Widget _buildHeader(int elapsedMinutes, bool isOverdue) {
    final sourceLabel = StatusSemantics.forSource(order.source).label;
    final isPaid = order.paymentStatus == 'PAID';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: order.orderStatus == 'PREPARING'
                    ? AppColors.primary
                    : AppColors.brandNavy,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '#${order.displayQueueNumber.padLeft(2, '0')}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                order.customerName.isEmpty ? 'Pelanggan' : order.customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.brandNavy,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isOverdue ? AppColors.warningBg : AppColors.iceBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: isOverdue ? AppColors.warning : AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formatElapsed(elapsedMinutes),
                    style: TextStyle(
                      color: isOverdue ? AppColors.warning : AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 0, height: 0, child: Text(order.displayQueueTitle)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                '$sourceLabel  •  ${order.diningOptionLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPaid
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  size: 13,
                  color: isPaid ? AppColors.success : AppColors.error,
                ),
                const SizedBox(width: 4),
                Text(
                  isPaid ? 'Lunas' : 'Belum Bayar',
                  style: TextStyle(
                    color: isPaid ? AppColors.success : AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
      ],
    );
  }

  Widget _buildOrderContent() {
    final items = order.items;
    if (items.isEmpty) {
      return Text(
        '1x Pesanan ${order.customerName}',
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    final visibleItems = items.take(4).toList();
    final remainingCount = items.length - visibleItems.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < visibleItems.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 30),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.iceBlue,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${visibleItems[i].quantity}x',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visibleItems[i].name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    if (visibleItems[i].notes != null &&
                        visibleItems[i].notes!.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          visibleItems[i].notes!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
        if (remainingCount > 0) ...[
          const SizedBox(height: 8),
          Text(
            '+$remainingCount menu lainnya',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (order.takeawayNotes != null &&
            order.takeawayNotes!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Catatan: ${order.takeawayNotes!}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActions() {
    final isPendingWhatsApp =
        order.source == 'WHATSAPP' && order.orderStatus == 'PENDING';

    final (label, nextStatus, color) = isPendingWhatsApp
        ? ('Terima Pesanan', 'ACCEPTED', AppColors.accentGreen)
        : switch (order.orderStatus) {
            'PENDING' || 'ACCEPTED' => (
              'Mulai Proses',
              'PREPARING',
              AppColors.primary,
            ),
            'PREPARING' => (
              'Siap Diambil',
              'READY_FOR_PICKUP',
              AppColors.accentGreen,
            ),
            'READY_FOR_PICKUP' => (
              'Selesai',
              'COMPLETED',
              AppColors.brandNavy,
            ),
            _ => ('Pesanan Selesai', null, AppColors.textMuted),
          };

    final isUnpaidCompletion =
        nextStatus == 'COMPLETED' && order.paymentStatus != 'PAID';

    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        if (isPendingWhatsApp && onStatusChanged != null)
          OutlinedButton(
            onPressed: () => onStatusChanged!(order, 'REJECTED'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accentRed,
              side: const BorderSide(color: AppColors.accentRedBorder),
              backgroundColor: AppColors.accentRedBg,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Tolak',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        if (onTap != null)
          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.brandNavy,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Cek Detail',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        if (order.paymentStatus != 'PAID' && onPayOrder != null)
          OutlinedButton.icon(
            onPressed: () => onPayOrder!(order),
            icon: const Icon(Icons.payments_rounded, size: 15),
            label: const Text(
              'Bayar',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accentRed,
              side: const BorderSide(color: AppColors.accentRedBorder),
              backgroundColor: AppColors.accentRedBg,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ElevatedButton(
          onPressed:
              nextStatus != null &&
                  onStatusChanged != null &&
                  !isUnpaidCompletion
              ? () => onStatusChanged!(order, nextStatus)
              : null,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 40),
            backgroundColor: color,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.inputFill,
            disabledForegroundColor: AppColors.textMuted,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
