import 'dart:async';

import 'package:flutter/material.dart';
import '../alerts/order_alert_controller.dart';
import '../cart/controllers/cart_controller.dart';
import '../cart/models/cart_order_draft.dart';
import '../connectivity/connectivity_controller.dart';
import '../core/plan_entitlement.dart';
import '../dashboard/dashboard_view.dart';
import '../dashboard/models/dashboard_state.dart';
import '../dashboard/models/operational_summary.dart';
import '../data/local/app_settings_repository.dart';
import '../data/local/local_database.dart';
import '../data/local/menu_local_repository.dart';
import '../data/local/transaction_local_repository.dart';
import '../data/remote/pesenhub_api_client.dart';
import '../finance/controllers/local_sales_report_controller.dart';
import '../finance/widgets/cash_flow_entry_sheet.dart';
import '../history/controllers/history_controller.dart';
import '../history/views/history_view.dart';
import '../menu/controllers/menu_availability_controller.dart';
import '../menu/controllers/menu_controller.dart' as mc;
import '../menu/stock_management_view.dart';
import '../navigation/app_destination.dart';
import '../onboarding/product_tour_overlay.dart';
import '../queue/controllers/queue_controller.dart';
import '../queue/models/queue_order.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/brand_logo.dart';
import '../widgets/order_heads_up_alert.dart';
import 'destination_views.dart';
import 'widgets/notification_sheet.dart';
import 'widgets/profile_sheet.dart';

/// AppShell provides an adaptive, state-preserving navigation framework
/// for Kivo.KasirPos (mobile 4-item bottom nav + tablet/desktop Brand-Navy rail).
class AppShell extends StatefulWidget {
  final int initialIndex;
  final DashboardState? initialDashboardState;
  final VoidCallback? onRefreshDashboard;
  final ConnectivityController? connectivityController;
  final OrderAlertController? alertController;
  final QueueController? queueController;
  final CartController? cartController;
  final Future<QueueOrder> Function(CartOrderDraft draft)? submitOrder;
  final Future<void> Function()? onSignOut;
  final mc.MenuController? menuController;
  final MenuAvailabilityController? menuManagementController;
  final bool isAdmin;
  final Future<String> Function(String email)? inviteCashier;
  final String? userName;
  final String? userEmail;
  final String? userRole;
  final String? branchName;
  final String? branchId;
  final List<Map<String, dynamic>>? availableBranches;
  final Future<void> Function(String? branchId)? onSwitchBranch;
  final FutureOr<void> Function(QueueOrder order, String newStatus)?
  onStatusChanged;
  final Future<void> Function()? onRefreshQueue;
  final PesenHubApiClient? apiClient;
  final Future<void> Function(String newName)? onUpdateDisplayName;
  final Future<int> Function()? getDailySequence;
  final PlanTier planTier;
  final MenuLocalRepository? menuRepository;
  final AppSettingsRepository? settingsRepository;
  final TransactionLocalRepository? transactionRepository;
  final LocalDatabase? localDatabase;
  final bool initialStockTrackingEnabled;
  final bool initialModifiersEnabled;
  final ValueChanged<String>? onOutletNameChanged;
  final VoidCallback? onReplayOnboarding;

  const AppShell({
    super.key,
    this.initialIndex = 0,
    this.initialDashboardState,
    this.onRefreshDashboard,
    this.connectivityController,
    this.alertController,
    this.queueController,
    this.cartController,
    this.submitOrder,
    this.onSignOut,
    this.menuController,
    this.menuManagementController,
    this.isAdmin = false,
    this.inviteCashier,
    this.userName,
    this.userEmail,
    this.userRole,
    this.branchName,
    this.branchId,
    this.availableBranches,
    this.onSwitchBranch,
    this.onStatusChanged,
    this.onRefreshQueue,
    this.apiClient,
    this.onUpdateDisplayName,
    this.getDailySequence,
    this.onPayOrder,
    this.planTier = PlanTier.free,
    this.menuRepository,
    this.settingsRepository,
    this.transactionRepository,
    this.localDatabase,
    this.initialStockTrackingEnabled = true,
    this.initialModifiersEnabled = false,
    this.onOutletNameChanged,
    this.onReplayOnboarding,
  });

  final FutureOr<void> Function(QueueOrder order)? onPayOrder;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  late int _selectedIndex;
  final GlobalKey _contentStackKey = GlobalKey();
  late DashboardState _dashboardState;
  late final ConnectivityController _connectivity;
  late final OrderAlertController _alerts;
  late final HistoryController _historyController;
  LocalSalesReportController? _localSalesReportController;
  late final bool _ownsConnectivity;
  late final bool _ownsAlerts;
  Map<String, dynamic>? _serverReportSummary;
  int _localTodaySalesIdr = 0;
  String? _outletNameOverride;
  bool _kdsModeEnabled = false;
  bool _buffetPrasmananEnabled = false;
  bool _showProductTour = false;
  final GlobalKey _tourBottomNavKey = GlobalKey();

  String? get _effectiveBranchName => _outletNameOverride ?? widget.branchName;

  void _handleOutletNameChanged(String newName) {
    setState(() => _outletNameOverride = newName);
    widget.onOutletNameChanged?.call(newName);
  }

  TransactionLocalRepository? get _effectiveTransactionRepository {
    if (widget.transactionRepository != null) {
      return widget.transactionRepository;
    }
    if (widget.localDatabase != null) {
      return TransactionLocalRepository(widget.localDatabase!);
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsConnectivity = widget.connectivityController == null;
    _ownsAlerts = widget.alertController == null;
    _connectivity = widget.connectivityController ?? ConnectivityController();
    _alerts = widget.alertController ?? OrderAlertController();
    _connectivity.start();
    _alerts.initialize();
    _selectedIndex =
        (widget.initialIndex >= 0 &&
            widget.initialIndex < AppDestination.values.length)
        ? widget.initialIndex
        : 0;
    final txRepo = _effectiveTransactionRepository;
    if (widget.planTier == PlanTier.free && txRepo != null) {
      _localSalesReportController = LocalSalesReportController(
        repository: txRepo,
      );
    }
    _dashboardState =
        widget.initialDashboardState ??
        DashboardState.success(_calculateSummary());
    _historyController = HistoryController(
      apiClient: widget.apiClient,
      transactionRepository: txRepo,
      branchId: widget.branchId,
      initialOrders: widget.queueController?.allOrders
          .where((o) => o.isCompleted)
          .toList(),
    );
    unawaited(_historyController.loadOrders());
    unawaited(_loadKdsModePreference());
    widget.queueController?.addListener(_onQueueChanged);
    _loadReportSummary();
  }

  Future<void> _loadKdsModePreference() async {
    final repo = widget.settingsRepository;
    if (repo == null) return;
    try {
      final enabled = await repo.getKdsModeEnabled();
      final buffetEnabled = await repo.getBuffetPrasmananEnabled();
      final tourCompleted = await repo.getProductTourCompleted();
      if (!mounted) return;
      setState(() {
        _kdsModeEnabled = enabled;
        _buffetPrasmananEnabled = buffetEnabled;
        if (!tourCompleted && widget.planTier == PlanTier.free) {
          _showProductTour = true;
        }
      });
    } catch (_) {
      // Keep default false when SQLite is unavailable.
    }
  }

  void _completeProductTour() {
    if (mounted) {
      setState(() => _showProductTour = false);
    }
    unawaited(widget.settingsRepository?.setProductTourCompleted(true));
  }

  List<ProductTourStep> _buildProductTourSteps() {
    final count = _mobileDestinations.length;
    return [
      ProductTourStep(
        targetKey: _tourBottomNavKey,
        segmentIndex: 0,
        segmentCount: count,
        icon: Icons.home_rounded,
        title: 'Beranda & Ringkasan Toko',
        description:
            'Pantau omzet harian, grafik penjualan 7 hari, serta akses cepat ke Stok dan Produk dari sini.',
      ),
      ProductTourStep(
        targetKey: _tourBottomNavKey,
        segmentIndex: 1,
        segmentCount: count,
        icon: _buffetPrasmananEnabled
            ? Icons.ramen_dining_rounded
            : Icons.point_of_sale_rounded,
        title: _buffetPrasmananEnabled
            ? 'Kasir & Racik Prasmanan'
            : 'Kasir Cepat & QRIS',
        description: _buffetPrasmananEnabled
            ? 'Buat pesanan reguler atau racik mangkuk Prasmanan (topping, kuah, level pedas) dengan pengurangan stok otomatis.'
            : 'Catat pesanan pelanggan, terima pembayaran Tunai atau QRIS Statis, dan cetak struk.',
      ),
      ProductTourStep(
        targetKey: _tourBottomNavKey,
        segmentIndex: 2,
        segmentCount: count,
        icon: _kdsModeEnabled
            ? Icons.soup_kitchen_rounded
            : Icons.receipt_long_rounded,
        title: _kdsModeEnabled ? 'Dapur KDS & Antrean' : 'Riwayat Transaksi',
        description: _kdsModeEnabled
            ? 'Pantau pesanan masuk di dapur secara berurutan dari Menunggu, Diproses, hingga Siap.'
            : 'Lihat seluruh nota transaksi selesai, status pembayaran, dan bukti foto QRIS.',
      ),
      ProductTourStep(
        targetKey: _tourBottomNavKey,
        segmentIndex: count - 1,
        segmentCount: count,
        icon: Icons.tune_rounded,
        title: 'Profil & Pengaturan Mode',
        description:
            'Ubah nama toko, aktifkan/nonaktifkan Mode Prasmanan, Opsi Kuah, Level Pedas, atau Dapur KDS kapan saja.',
        actionLabel: 'Mulai Sekarang!',
      ),
    ];
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.branchName != oldWidget.branchName) {
      _outletNameOverride = widget.branchName;
    }
    if (widget.branchId != oldWidget.branchId ||
        widget.apiClient != oldWidget.apiClient) {
      _loadReportSummary();
      _historyController.loadOrders();
    }
  }

  Future<void> _loadReportSummary() async {
    final txRepo = _effectiveTransactionRepository;
    if (txRepo != null) {
      try {
        final todayTotal = await txRepo.getTodaySalesTotal();
        await _localSalesReportController?.load(silent: true);
        if (mounted) {
          setState(() {
            _localTodaySalesIdr = todayTotal;
            if (widget.initialDashboardState == null) {
              _dashboardState = DashboardState.success(_calculateSummary());
            }
          });
        }
      } catch (_) {
        // Ignore if SQLite is unavailable in isolated widget tests.
      }
    }

    final client = widget.apiClient;
    if (client == null) return;
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
      final report = await client.fetchReportSummary(
        branchId: widget.branchId,
        from: startOfDay,
        to: endOfDay,
      );
      if (mounted) {
        setState(() {
          _serverReportSummary = report;
          if (widget.initialDashboardState == null) {
            _dashboardState = DashboardState.success(_calculateSummary());
          }
        });
      }
    } catch (_) {
      // Offline fallback: keep existing metrics
    }
  }

  OperationalSummary _calculateSummary() {
    final queue = widget.queueController;
    int pending = 0;
    int preparing = 0;
    int ready = 0;
    int overdue = 0;
    int completed = 0;
    int totalRev = 0;
    int qrisFromOrders = 0;
    int cashFromOrders = 0;
    final now = DateTime.now();

    if (queue != null) {
      for (final order in queue.allOrders) {
        if (order.orderStatus == 'COMPLETED' || order.paymentStatus == 'PAID') {
          totalRev += order.totalAmount;
          final method = (order.paymentMethod ?? '').toUpperCase();
          if (method.contains('QRIS')) {
            qrisFromOrders += order.totalAmount;
          } else if (method == 'CASH' || method.isEmpty) {
            cashFromOrders += order.totalAmount;
          } else {
            qrisFromOrders += order.totalAmount;
          }
        }
        switch (order.orderStatus) {
          case 'PENDING':
          case 'ACCEPTED':
            pending++;
            if (now.difference(order.createdAt).inMinutes > 15) {
              overdue++;
            }
            break;
          case 'PREPARING':
            preparing++;
            if (now.difference(order.createdAt).inMinutes > 20) {
              overdue++;
            }
            break;
          case 'READY_FOR_PICKUP':
          case 'READY':
            ready++;
            break;
          case 'COMPLETED':
            completed++;
            break;
        }
      }
    }

    int sRev = 0;
    int sCompleted = 0;
    int sQris = 0;
    int sCash = 0;
    int sAov = 0;

    if (_serverReportSummary != null) {
      final s = _serverReportSummary!;
      sRev = (s['total_revenue'] as num?)?.toInt() ?? 0;
      final statusMap = s['orders_by_status'];
      if (statusMap is Map) {
        sCompleted = (statusMap['COMPLETED'] as num?)?.toInt() ?? 0;
      }
      final paymentRevMap = s['revenue_by_payment_method'];
      if (paymentRevMap is Map) {
        sQris = (paymentRevMap['QRIS'] as num?)?.toInt() ?? 0;
        sCash = (paymentRevMap['CASH'] as num?)?.toInt() ?? 0;
      }
      sAov = (s['average_order_value'] as num?)?.toInt() ?? 0;
    }

    final queueOrServerRev = sRev > totalRev ? sRev : totalRev;
    final effectiveTotalRev = _localTodaySalesIdr > queueOrServerRev
        ? _localTodaySalesIdr
        : queueOrServerRev;
    final effectiveCompleted = sCompleted > completed ? sCompleted : completed;
    final effectiveQris = sQris > 0 ? sQris : qrisFromOrders;
    final effectiveCash = sCash > 0 ? sCash : cashFromOrders;

    return OperationalSummary(
      pendingCount: pending,
      preparingCount: preparing,
      readyCount: ready,
      overdueCount: overdue,
      completedCount: effectiveCompleted,
      totalRevenue: effectiveTotalRev,
      qrisRevenue: effectiveQris,
      cashRevenue: effectiveCash,
      averageOrderValue: sAov > 0
          ? sAov
          : (effectiveCompleted > 0
                ? (effectiveTotalRev ~/ effectiveCompleted)
                : 0),
      lastUpdatedAt: now,
    );
  }

  void _onQueueChanged() {
    if (widget.initialDashboardState == null && mounted) {
      setState(() {
        _dashboardState = DashboardState.success(_calculateSummary());
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _alerts.setLifecycle(state);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.queueController?.removeListener(_onQueueChanged);
    _historyController.dispose();
    _localSalesReportController?.dispose();
    if (_ownsConnectivity) _connectivity.dispose();
    if (_ownsAlerts) _alerts.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (index >= 0 && index < AppDestination.values.length) {
      setState(() {
        _selectedIndex = index;
      });
      if (AppDestination.fromIndex(index) == AppDestination.transactions) {
        _historyController.loadOrders();
      }
    }
  }

  List<AppDestination> get _mobileDestinations => _kdsModeEnabled
      ? const [
          AppDestination.dashboard,
          AppDestination.pos,
          AppDestination.transactions,
          AppDestination.history,
          AppDestination.settings,
        ]
      : const [
          AppDestination.dashboard,
          AppDestination.pos,
          AppDestination.history,
          AppDestination.settings,
        ];

  int get _mobileSelectedIndex {
    final dest = AppDestination.fromIndex(_selectedIndex);
    final idx = _mobileDestinations.indexOf(dest);
    return idx >= 0 ? idx : 0;
  }

  void _onMobileNavSelected(int mobileIndex) {
    if (mobileIndex < 0 || mobileIndex >= _mobileDestinations.length) return;
    _onDestinationSelected(_mobileDestinations[mobileIndex].index);
  }

  void _handleRefreshDashboard() {
    _loadReportSummary();
    if (widget.onRefreshDashboard != null) {
      widget.onRefreshDashboard!();
    } else {
      setState(() {
        _dashboardState = DashboardState.success(_calculateSummary());
      });
    }
  }

  void _openNotificationsSheet() {
    if (_alerts.permission != AlertPermission.granted) {
      _alerts.requestPermission();
    }
    NotificationSheet.show(
      context,
      alertController: _alerts,
      activeOrders: widget.queueController?.allOrders,
    );
  }

  void _openSettingsScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          onSignOut: widget.onSignOut,
          isAdmin: widget.isAdmin,
          inviteCashier: widget.inviteCashier,
          userName: widget.userName,
          userEmail: widget.userEmail,
          userRole: widget.userRole,
          branchName: _effectiveBranchName,
          branchId: widget.branchId,
          availableBranches: widget.availableBranches,
          connectivityController: _connectivity,
          apiClient: widget.apiClient,
          onUpdateDisplayName: widget.onUpdateDisplayName,
          settingsRepository: widget.settingsRepository,
          planTier: widget.planTier,
          initialStockTrackingEnabled: widget.initialStockTrackingEnabled,
          initialModifiersEnabled: widget.initialModifiersEnabled,
          onOutletNameChanged: _handleOutletNameChanged,
          onReplayOnboarding: widget.onReplayOnboarding,
        ),
      ),
    );
  }

  void _openStockManagement() {
    if (widget.menuController == null) {
      _onDestinationSelected(AppDestination.products.index);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StockManagementView(
          menuController: widget.menuController!,
          menuRepository: widget.menuRepository,
          localDatabase: widget.localDatabase,
        ),
      ),
    );
  }

  Future<void> _openPengeluaranModal() async {
    final txRepo = _effectiveTransactionRepository;
    if (txRepo == null) {
      _onDestinationSelected(AppDestination.reports.index);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showCashFlowEntrySheet(
      context,
      initialType: 'expense',
      onSubmit: ({
        required String type,
        required String category,
        required int amountIdr,
        String? note,
      }) async {
        if (_localSalesReportController != null) {
          await _localSalesReportController!.recordCashFlow(
            type: type,
            category: category,
            amountIdr: amountIdr,
            note: note,
          );
        } else {
          await txRepo.recordCashFlow(
            type: type,
            category: category,
            amountIdr: amountIdr,
            note: note,
          );
        }
      },
    );
    if (saved == true && mounted) {
      unawaited(_loadReportSummary());
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Catatan kas berhasil disimpan.'),
          backgroundColor: AppColors.accentGreen,
        ),
      );
    }
  }

  List<Widget> _buildViews() {
    return [
      DashboardView(
        state: _dashboardState,
        onRefresh: _handleRefreshDashboard,
        onNavigateToPos: () => _onDestinationSelected(AppDestination.pos.index),
        onNavigateToQueue: () =>
            _onDestinationSelected(AppDestination.transactions.index),
        onNavigateToTransactions: () =>
            _onDestinationSelected(AppDestination.transactions.index),
        onNavigateToMenu: () =>
            _onDestinationSelected(AppDestination.products.index),
        onTapStok: _openStockManagement,
        onNavigateToReports: () =>
            _onDestinationSelected(AppDestination.reports.index),
        onTapPengeluaran: _openPengeluaranModal,
        onNavigateToSettings: () =>
            _onDestinationSelected(AppDestination.settings.index),
        onOpenNotifications: _openNotificationsSheet,
        onOpenOutletSwitcher: (widget.isAdmin && widget.onSwitchBranch != null)
            ? () => _showBranchSwitcherBottomSheet(context)
            : () => _onDestinationSelected(AppDestination.settings.index),
        isOnline: _connectivity.state != OperationalConnectionState.offline,
        kdsEnabled: _kdsModeEnabled,
        userName: widget.userName,
        outletName: _effectiveBranchName,
        planTier: widget.planTier,
        hasUnreadNotification: true,
        queueController: widget.queueController,
      ),
      PosDestinationView(
        menuController: widget.menuController,
        cartController: widget.cartController,
        submitOrder: widget.submitOrder,
        connectivityController: _connectivity,
        onNavigateToQueue: () =>
            _onDestinationSelected(AppDestination.transactions.index),
        apiClient: widget.apiClient,
        getDailySequence: widget.getDailySequence,
        planTier: widget.planTier,
        menuRepository: widget.menuRepository,
        settingsRepository: widget.settingsRepository,
        transactionRepository: widget.transactionRepository,
        localDatabase: widget.localDatabase,
        initialStockTrackingEnabled: widget.initialStockTrackingEnabled,
        initialModifiersEnabled: widget.initialModifiersEnabled,
        kdsEnabled: _kdsModeEnabled,
        buffetPrasmananEnabled: _buffetPrasmananEnabled,
        onOfflineCheckoutCompleted: (tx) {
          widget.queueController?.upsertOrder(tx.toQueueOrder());
          unawaited(_historyController.loadOrders());
          unawaited(_loadReportSummary());
        },
      ),
      QueueDestinationView(
        controller: widget.queueController,
        alertController: _alerts,
        onStatusChanged: (order, status) async {
          await _effectiveTransactionRepository?.updateOrderStatus(
            order.id,
            status,
          );
          if (widget.onStatusChanged != null) {
            await widget.onStatusChanged!.call(order, status);
          } else {
            widget.queueController?.updateOrderStatus(order.id, status);
          }
          unawaited(_historyController.loadOrders());
          if (status == 'COMPLETED') {
            unawaited(_loadReportSummary());
          }
        },
        onPayOrder: widget.onPayOrder,
        onRefresh: widget.onRefreshQueue,
      ),
      HistoryView(
        controller: _historyController,
        apiClient: widget.apiClient,
        branchId: widget.branchId,
      ),
      MenuDestinationView(
        menuController: widget.menuController,
        availabilityController: widget.menuManagementController,
        menuRepository: widget.menuRepository,
        settingsRepository: widget.settingsRepository,
        initialStockTrackingEnabled: widget.initialStockTrackingEnabled,
        initialModifiersEnabled: widget.initialModifiersEnabled,
        initialBuffetPrasmananEnabled: _buffetPrasmananEnabled,
        onRefresh: () => widget.menuManagementController?.onRefresh?.call(),
      ),
      FinanceDestinationView(
        apiClient: widget.apiClient,
        branchId: widget.branchId,
        onRefresh: _loadReportSummary,
        planTier: widget.planTier,
        transactionRepository: widget.transactionRepository,
        localDatabase: widget.localDatabase,
        localSalesReportController: _localSalesReportController,
        onCashFlowRecorded: _loadReportSummary,
      ),
      SettingsDestinationView(
        onSignOut: widget.onSignOut,
        isAdmin: widget.isAdmin,
        inviteCashier: widget.inviteCashier,
        userName: widget.userName,
        userEmail: widget.userEmail,
        userRole: widget.userRole,
        branchName: _effectiveBranchName,
        branchId: widget.branchId,
        availableBranches: widget.availableBranches,
        connectivityController: _connectivity,
        apiClient: widget.apiClient,
        onUpdateDisplayName: widget.onUpdateDisplayName,
        settingsRepository: widget.settingsRepository,
        initialStockTrackingEnabled: widget.initialStockTrackingEnabled,
        initialModifiersEnabled: widget.initialModifiersEnabled,
        initialKdsModeEnabled: _kdsModeEnabled,
        initialBuffetPrasmananEnabled: _buffetPrasmananEnabled,
        onKdsModeChanged: (enabled) =>
            setState(() => _kdsModeEnabled = enabled),
        onBuffetPrasmananChanged: (enabled) =>
            setState(() => _buffetPrasmananEnabled = enabled),
        planTier: widget.planTier,
        onOutletNameChanged: _handleOutletNameChanged,
        onReplayOnboarding: widget.onReplayOnboarding,
      ),
    ];
  }

  Widget _buildRailIcon(
    AppDestination destination, {
    required bool isSelected,
  }) {
    final icon = Icon(
      isSelected ? destination.selectedIcon : destination.icon,
      color: isSelected ? Colors.white : const Color(0xFFCBD5E1),
    );
    if (destination == AppDestination.transactions) {
      final activeCount = widget.queueController?.activeOrders.length ?? 0;
      if (activeCount > 0) {
        return Badge.count(
          count: activeCount,
          backgroundColor: AppColors.accentRed,
          textColor: Colors.white,
          child: icon,
        );
      }
    }
    return icon;
  }

  Widget _buildMobileNavIcon(
    IconData iconData, {
    required bool isSelected,
    int badgeCount = 0,
  }) {
    final icon = Icon(
      iconData,
      color: isSelected ? AppColors.primary : AppColors.textSecondary,
    );
    if (badgeCount > 0) {
      return Badge.count(
        count: badgeCount,
        backgroundColor: AppColors.accentRed,
        textColor: Colors.white,
        child: icon,
      );
    }
    return icon;
  }

  @override
  Widget build(BuildContext context) {
    final destination = AppDestination.fromIndex(_selectedIndex);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isTablet =
            constraints.maxWidth >= AppSpacing.tabletBreakpoint;

        return Stack(
          children: [
            Scaffold(
              backgroundColor: AppColors.background,
              resizeToAvoidBottomInset: true,
              body: Stack(
                children: [
                  Row(
                    children: [
                      if (isTablet) _buildNavigationRail(),
                      Expanded(
                        child: Column(
                          children: [
                            if (destination != AppDestination.dashboard)
                              _buildHeader(destination: destination),
                            Expanded(
                              child: IndexedStack(
                                key: _contentStackKey,
                                index: _selectedIndex,
                                children: _buildViews(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  AnimatedBuilder(
                    animation: _alerts,
                    builder: (context, _) {
                      final alert = _alerts.activeAlert;
                      if (alert == null) return const SizedBox.shrink();
                      return Positioned(
                        top: 8,
                        left: isTablet ? 96 : 12,
                        right: 12,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: OrderHeadsUpAlert(
                            alert: alert,
                            onDismiss: _alerts.dismiss,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              bottomNavigationBar: isTablet
                  ? null
                  : KeyedSubtree(
                      key: _tourBottomNavKey,
                      child: NavigationBar(
                        key: const Key('primary-bottom-navigation'),
                        backgroundColor: AppColors.surface,
                        indicatorColor: AppColors.iceBlue,
                        selectedIndex: _mobileSelectedIndex,
                        onDestinationSelected: _onMobileNavSelected,
                        destinations: _mobileDestinations.map((dest) {
                          final isKds = dest == AppDestination.transactions;
                          final badgeCount = isKds
                              ? (widget.queueController?.activeOrders.length ??
                                    0)
                              : 0;
                          final label = dest == AppDestination.settings
                              ? 'Profil'
                              : dest.label;
                          final iconData = dest == AppDestination.settings
                              ? Icons.person_outline_rounded
                              : dest.icon;
                          final selectedIconData =
                              dest == AppDestination.settings
                              ? Icons.person_rounded
                              : dest.selectedIcon;
                          return NavigationDestination(
                            icon: _buildMobileNavIcon(
                              iconData,
                              isSelected: false,
                              badgeCount: badgeCount,
                            ),
                            selectedIcon: _buildMobileNavIcon(
                              selectedIconData,
                              isSelected: true,
                              badgeCount: badgeCount,
                            ),
                            label: label,
                          );
                        }).toList(),
                      ),
                    ),
            ),
            if (_showProductTour)
              Positioned.fill(
                child: ProductTourOverlay(
                  steps: _buildProductTourSteps(),
                  onComplete: _completeProductTour,
                  onSkip: _completeProductTour,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildNavigationRail() {
    final effectiveOnline =
        _connectivity.state != OperationalConnectionState.offline;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          color: AppColors.brandNavy,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: NavigationRail(
                  key: const Key('desktop-navigation-rail'),
                  backgroundColor: AppColors.brandNavy,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  extended: false,
                  minWidth: 88,
                  labelType: NavigationRailLabelType.all,
                  indicatorColor: AppColors.primary,
                  indicatorShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selectedIconTheme: const IconThemeData(color: Colors.white),
                  unselectedIconTheme: const IconThemeData(
                    color: Color(0xFFCBD5E1),
                  ),
                  selectedLabelTextStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelTextStyle: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const BrandLogo(size: 34),
                    ),
                  ),
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Tooltip(
                          message: effectiveOnline
                              ? 'Sistem Online'
                              : 'Mode Offline',
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              effectiveOnline
                                  ? Icons.cloud_done_rounded
                                  : Icons.cloud_off_rounded,
                              color: effectiveOnline
                                  ? const Color(0xFF4ADE80)
                                  : AppColors.accentAmber,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  destinations: AppDestination.values.map((d) {
                    return NavigationRailDestination(
                      icon: _buildRailIcon(d, isSelected: false),
                      selectedIcon: _buildRailIcon(d, isSelected: true),
                      label: Text(d.label),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader({required AppDestination destination}) {
    final effectiveOnline =
        _connectivity.state != OperationalConnectionState.offline;
    final displayName = widget.userName?.trim().isNotEmpty == true
        ? widget.userName!.trim()
        : 'Kasir';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'K';
    final hasUnreadAlert = _alerts.activeAlert != null;
    final outletTitle = _effectiveBranchName?.trim().isNotEmpty == true
        ? _effectiveBranchName!.trim()
        : 'Toko Kita';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      Text(
                        destination.title,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandNavy,
                          letterSpacing: -0.3,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Tooltip(
                        message: effectiveOnline
                            ? 'Online / Siap Sinkron'
                            : 'Offline',
                        child: Row(
                          key: const Key('header-cloud-status'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              effectiveOnline
                                  ? Icons.cloud_done_outlined
                                  : Icons.cloud_off_outlined,
                              size: 16,
                              color: effectiveOnline
                                  ? AppColors.accentGreenDeep
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            _PulsingStatusDot(
                              key: const Key('header-sync-dot'),
                              isOnline: effectiveOnline,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    outletTitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: _alerts,
              builder: (context, _) => Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceVariant,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      key: const Key('notification-permission-button'),
                      tooltip: 'Pusat Notifikasi & Alert Operasional',
                      onPressed: _openNotificationsSheet,
                      icon: Icon(
                        _alerts.permission == AlertPermission.granted ||
                                hasUnreadAlert
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        color: hasUnreadAlert
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        size: 19,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                  if (hasUnreadAlert)
                    Positioned(
                      top: 1,
                      right: 1,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.accentRed,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.planTier != PlanTier.free) ...[
              const SizedBox(width: 8),
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  key: const Key('app-header-settings-button'),
                  tooltip: 'Pengaturan Outlet',
                  onPressed: _openSettingsScreen,
                  icon: const Icon(
                    Icons.settings_outlined,
                    color: AppColors.textPrimary,
                    size: 19,
                  ),
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    ProfileSheet.show(
                      context,
                      displayName: widget.userName,
                      email: widget.userEmail,
                      role: widget.isAdmin
                          ? 'Admin'
                          : (widget.userRole ?? 'Kasir Utama'),
                      branchName: _effectiveBranchName,
                      onSignOut: widget.onSignOut,
                      onOpenSettings: _openSettingsScreen,
                    );
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Tooltip(
                    message: 'Profil Kasir & Informasi Gerai',
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.border,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showBranchSwitcherBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        final branches = widget.availableBranches ?? [];
        final currentId = widget.branchId;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Pilih Cabang Operasional',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilih cabang untuk memfilter antrean pesanan dan katalog ketersediaan.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    key: const Key('branch-option-all'),
                    leading: const Icon(
                      Icons.dashboard_customize_outlined,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      'Semua Cabang',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Tampilkan data gabungan seluruh cabang',
                    ),
                    trailing: currentId == null || currentId.isEmpty
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primary,
                          )
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    selected: currentId == null || currentId.isEmpty,
                    selectedTileColor: AppColors.primaryContainer.withValues(
                      alpha: 0.3,
                    ),
                    onTap: () {
                      Navigator.pop(bottomSheetContext);
                      widget.onSwitchBranch?.call(null);
                    },
                  ),
                  const Divider(),
                  ...branches.map((b) {
                    final id = b['id']?.toString() ?? '';
                    final name = b['name']?.toString() ?? 'Cabang';
                    final code = b['code']?.toString() ?? '';
                    final isSelected = currentId == id;

                    return ListTile(
                      key: Key('branch-option-$id'),
                      leading: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('Kode: $code'),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.primary,
                            )
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      selected: isSelected,
                      selectedTileColor: AppColors.primaryContainer.withValues(
                        alpha: 0.3,
                      ),
                      onTap: () {
                        Navigator.pop(bottomSheetContext);
                        widget.onSwitchBranch?.call(id);
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PulsingStatusDot extends StatefulWidget {
  final bool isOnline;

  const _PulsingStatusDot({super.key, required this.isOnline});

  @override
  State<_PulsingStatusDot> createState() => _PulsingStatusDotState();
}

class _PulsingStatusDotState extends State<_PulsingStatusDot> {
  Timer? _pulseTimer;
  bool _bright = true;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _PulsingStatusDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOnline != widget.isOnline) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _pulseTimer?.cancel();
    _pulseTimer = null;
    if (widget.isOnline) {
      _pulseTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
        if (!mounted) return;
        setState(() => _bright = !_bright);
      });
    } else {
      _bright = true;
    }
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isOnline
        ? AppColors.accentGreenDeep
        : AppColors.textMuted;
    return Tooltip(
      message: widget.isOnline ? 'Online / Siap Sinkron' : 'Offline',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: widget.isOnline
              ? (_bright ? color : color.withValues(alpha: 0.4))
              : color,
          shape: BoxShape.circle,
          boxShadow: widget.isOnline && _bright
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.45),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}
