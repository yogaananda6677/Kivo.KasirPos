import 'package:flutter/foundation.dart';

import '../../data/local/transaction_local_repository.dart';

/// Controller for offline `free`-plan Laporan Penjualan & Rekap Kas.
/// Reads and aggregates data strictly from local SQLite via [TransactionLocalRepository].
class LocalSalesReportController extends ChangeNotifier {
  LocalSalesReportController({
    required this.repository,
    ReportRange initialRange = ReportRange.last7Days,
  }) : _range = initialRange,
       _summary = SalesReportSummary.empty(range: initialRange);

  final TransactionLocalRepository repository;

  ReportRange _range;
  SalesReportSummary _summary;
  bool _isLoading = false;
  bool _disposed = false;
  String? _errorMessage;

  ReportRange get range => _range;
  SalesReportSummary get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      if (!_disposed) notifyListeners();
    }

    try {
      _summary = await repository.getSalesReportSummary(_range);
      _errorMessage = null;
    } catch (e) {
      if (e.toString().contains('databaseFactory')) {
        _summary = SalesReportSummary.empty(range: _range);
        _errorMessage = null;
      } else {
        _errorMessage = 'Gagal memuat laporan penjualan lokal: $e';
      }
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> setRange(ReportRange newRange) async {
    if (_range == newRange && _summary.buckets.isNotEmpty) return;
    _range = newRange;
    await load();
  }

  Future<CashFlowEntry> recordCashFlow({
    required String type,
    required String category,
    required int amountIdr,
    String? note,
  }) async {
    final entry = await repository.recordCashFlow(
      type: type,
      category: category,
      amountIdr: amountIdr,
      note: note,
    );
    await load(silent: true);
    return entry;
  }
}
