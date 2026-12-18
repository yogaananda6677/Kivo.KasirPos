import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/utils/currency_formatter.dart';
import '../../data/local/transaction_local_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

/// Rounded Electric Blue bar chart card matching `design/index.html` `.chart-card`.
class SalesBarChartCard extends StatefulWidget {
  const SalesBarChartCard({super.key, required this.summary});

  final SalesReportSummary summary;

  @override
  State<SalesBarChartCard> createState() => _SalesBarChartCardState();
}

class _SalesBarChartCardState extends State<SalesBarChartCard> {
  int? _selectedIndex;

  String get _chartTitle {
    switch (widget.summary.range) {
      case ReportRange.today:
        return 'Grafik Omzet Hari Ini';
      case ReportRange.last7Days:
        return 'Grafik Omzet Mingguan';
      case ReportRange.thisMonth:
        return 'Grafik Omzet Bulanan';
    }
  }

  @override
  Widget build(BuildContext context) {
    final buckets = widget.summary.buckets;
    final maxSales = buckets.fold<int>(
      0,
      (prev, b) => math.max(prev, b.salesIdr),
    );
    final selectedBucket =
        (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < buckets.length)
        ? buckets[_selectedIndex!]
        : null;

    return Container(
      key: const Key('sales-bar-chart-card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A051336),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              Text(
                _chartTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandNavy,
                ),
              ),
              Text(
                selectedBucket != null
                    ? '${selectedBucket.label}: ${CurrencyFormatter.formatRupiah(selectedBucket.salesIdr)}'
                    : 'Dalam Rupiah',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selectedBucket != null
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 152,
            child: buckets.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada data grafik penjualan',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(buckets.length, (index) {
                      final bucket = buckets[index];
                      final ratio = maxSales > 0
                          ? (bucket.salesIdr / maxSales).clamp(0.0, 1.0)
                          : 0.0;
                      final isSelected = _selectedIndex == index;
                      final barColor = bucket.salesIdr == 0
                          ? AppColors.iceBlue
                          : (isSelected
                                ? AppColors.primaryDark
                                : AppColors.primary);

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              setState(() {
                                _selectedIndex = isSelected ? null : index;
                              });
                            },
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        final maxBarHeight =
                                            constraints.maxHeight;
                                        final barHeight = bucket.salesIdr == 0
                                            ? 6.0
                                            : math.max(
                                                10.0,
                                                maxBarHeight * ratio,
                                              );
                                        return AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 260,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          width: double.infinity,
                                          height: barHeight,
                                          decoration: BoxDecoration(
                                            color: barColor,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                                  top: Radius.circular(8),
                                                  bottom: Radius.circular(4),
                                                ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  bucket.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
          ),
        ],
      ),
    );
  }
}
