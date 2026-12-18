import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/utils/currency_formatter.dart';
import '../../data/local/local_database.dart';
import '../../data/local/transaction_local_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_feedback.dart';
import '../controllers/local_sales_report_controller.dart';
import '../widgets/cash_flow_entry_sheet.dart';
import '../widgets/sales_bar_chart_card.dart';

/// Offline `free`-plan Laporan Penjualan & Rekap Kas screen matching `design/index.html`.
class LocalSalesReportView extends StatefulWidget {
  const LocalSalesReportView({
    super.key,
    this.controller,
    this.transactionRepository,
    this.localDatabase,
    this.onCashFlowRecorded,
  });

  final LocalSalesReportController? controller;
  final TransactionLocalRepository? transactionRepository;
  final LocalDatabase? localDatabase;
  final VoidCallback? onCashFlowRecorded;

  @override
  State<LocalSalesReportView> createState() => _LocalSalesReportViewState();
}

class _LocalSalesReportViewState extends State<LocalSalesReportView> {
  late final LocalSalesReportController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      final repo =
          widget.transactionRepository ??
          TransactionLocalRepository(widget.localDatabase ?? LocalDatabase());
      _controller = LocalSalesReportController(repository: repo);
      _ownsController = true;
    }
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_controller.load());
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openCashFlowModal({String initialType = 'expense'}) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showCashFlowEntrySheet(
      context,
      initialType: initialType,
      onSubmit: ({
        required String type,
        required String category,
        required int amountIdr,
        String? note,
      }) async {
        await _controller.recordCashFlow(
          type: type,
          category: category,
          amountIdr: amountIdr,
          note: note,
        );
      },
    );
    if (saved == true && mounted) {
      widget.onCashFlowRecorded?.call();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Catatan kas berhasil disimpan.'),
          backgroundColor: AppColors.accentGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _controller.summary;

    return Container(
      color: AppColors.background,
      child: RefreshIndicator(
        onRefresh: () => _controller.load(),
        child: ListView(
          key: const PageStorageKey('local_sales_report_scroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: [
            _buildHeader(),
            const SizedBox(height: AppSpacing.md),
            _buildRangeSelector(),
            const SizedBox(height: AppSpacing.md),
            if (_controller.isLoading && summary.buckets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(
                  child: AppLoadingState(
                    message: 'Memuat laporan penjualan lokal...',
                  ),
                ),
              )
            else if (_controller.errorMessage != null)
              AppErrorState(
                message: _controller.errorMessage!,
                onRetry: () => _controller.load(),
              )
            else ...[
              SalesBarChartCard(summary: summary),
              const SizedBox(height: AppSpacing.md),
              _buildSalesMetricsCard(summary),
              const SizedBox(height: AppSpacing.md),
              _buildCashFlowRecapCard(summary),
              if (summary.recentCashFlows.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _buildRecentCashFlowsCard(summary.recentCashFlows),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        const Text(
          'Laporan Penjualan',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.brandNavy,
            letterSpacing: -0.3,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.iceBlue,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFDBEAFE)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.offline_pin_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              SizedBox(width: 5),
              Flexible(
                child: Text(
                  'Lokal Offline',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRangeSelector() {
    return Center(
      child: PopupMenuButton<ReportRange>(
        key: const Key('report-range-selector'),
        initialValue: _controller.range,
        onSelected: (range) => _controller.setRange(range),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        itemBuilder: (context) => ReportRange.values
            .map(
              (range) => PopupMenuItem<ReportRange>(
                key: Key('report-range-option-${range.name}'),
                value: range,
                child: Row(
                  children: [
                    Icon(
                      range == _controller.range
                          ? Icons.check_circle_rounded
                          : Icons.calendar_today_outlined,
                      size: 17,
                      color: range == _controller.range
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      range.label,
                      style: TextStyle(
                        fontWeight: range == _controller.range
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: AppColors.brandNavy,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08051336),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _controller.range.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandNavy,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSalesMetricsCard(SalesReportSummary summary) {
    final isPositive = summary.trendPercent >= 0;
    final trendColor = isPositive ? AppColors.accentGreen : AppColors.accentRed;
    final trendBg = isPositive
        ? AppColors.accentGreenBg
        : AppColors.accentRedBg;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.iceBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.bar_chart_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Penjualan',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.formatRupiah(summary.totalSalesIdr),
                        key: const Key('report-total-sales-value'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandNavy,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: trendBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.trending_up_rounded
                            : Icons.trending_down_rounded,
                        size: 14,
                        color: trendColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${summary.trendPercent.abs()}%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: trendColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.iceBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jumlah Transaksi',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${summary.transactionCount}',
                        key: const Key('report-tx-count-value'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandNavy,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashFlowRecapCard(SalesReportSummary summary) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              const Text(
                'Rekap Kas',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandNavy,
                ),
              ),
              TextButton.icon(
                key: const Key('add-cash-flow-btn'),
                onPressed: () => _openCashFlowModal(initialType: 'expense'),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('Catat Pengeluaran / Pemasukan'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _CashFlowMetricRow(
            label: 'Pemasukan',
            value: CurrencyFormatter.formatRupiah(summary.totalIncomeIdr),
            valueKey: const Key('report-income-value'),
            icon: Icons.arrow_upward_rounded,
            color: AppColors.accentGreen,
            bgColor: AppColors.accentGreenBg,
          ),
          const SizedBox(height: AppSpacing.xs),
          _CashFlowMetricRow(
            label: 'Pengeluaran',
            value: CurrencyFormatter.formatRupiah(summary.totalExpenseIdr),
            valueKey: const Key('report-expense-value'),
            icon: Icons.arrow_downward_rounded,
            color: AppColors.accentRed,
            bgColor: AppColors.accentRedBg,
          ),
          const Divider(height: AppSpacing.lg, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kas Bersih',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandNavy,
                ),
              ),
              Flexible(
                child: Text(
                  CurrencyFormatter.formatRupiah(summary.netCashFlowIdr),
                  key: const Key('report-net-cashflow-value'),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: summary.netCashFlowIdr >= 0
                        ? AppColors.primary
                        : AppColors.accentRed,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentCashFlowsCard(List<CashFlowEntry> entries) {
    final visible = entries.take(10).toList();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Riwayat Arus Kas',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.brandNavy,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...visible.map((entry) {
            final isIncome = entry.type == 'income';
            final color = isIncome
                ? AppColors.accentGreen
                : AppColors.accentRed;
            final prefix = isIncome ? '+' : '-';
            final timeStr =
                '${entry.createdAt.day.toString().padLeft(2, '0')}/${entry.createdAt.month.toString().padLeft(2, '0')} '
                '${entry.createdAt.hour.toString().padLeft(2, '0')}:${entry.createdAt.minute.toString().padLeft(2, '0')}';

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isIncome
                          ? AppColors.accentGreenBg
                          : AppColors.accentRedBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isIncome
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      size: 17,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandNavy,
                          ),
                        ),
                        Text(
                          entry.note != null && entry.note!.isNotEmpty
                              ? '${entry.note!} • $timeStr'
                              : timeStr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '$prefix${CurrencyFormatter.formatRupiah(entry.amountIdr)}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CashFlowMetricRow extends StatelessWidget {
  const _CashFlowMetricRow({
    required this.label,
    required this.value,
    required this.valueKey,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final String value;
  final Key valueKey;
  final IconData icon;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          key: valueKey,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
