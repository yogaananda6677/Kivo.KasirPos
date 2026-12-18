import 'dart:async';

import 'package:flutter/material.dart';

import '../alerts/order_alert_controller.dart';
import '../auth/approval_locked_view.dart';
import '../auth/google_identity_client.dart';
import '../auth/login_view.dart';
import '../auth/session.dart';
import '../cart/controllers/cart_controller.dart';
import '../cart/models/cart_order_draft.dart';
import '../connectivity/connectivity_controller.dart';
import '../core/plan_entitlement.dart';
import '../data/local/app_settings_repository.dart';
import '../data/local/local_database.dart';
import '../data/local/menu_image_cache_repository.dart';
import '../data/local/menu_local_repository.dart';
import '../data/local/outbox_repository.dart';
import '../data/local/queue_local_repository.dart';
import '../data/local/transaction_local_repository.dart';
import '../data/remote/api_config.dart';
import '../data/remote/catalog_runtime_coordinator.dart';
import '../data/remote/pesenhub_api_client.dart';
import '../data/remote/queue_realtime_coordinator.dart';
import '../data/sync/menu_image_cache_worker.dart';
import '../data/sync/sync_service.dart';
import '../menu/controllers/menu_availability_controller.dart';
import '../menu/controllers/menu_controller.dart' as mc;
import '../menu/models/menu_category.dart';
import '../menu/models/menu_item.dart';
import '../onboarding/kivo_intro_screen.dart';
import '../onboarding/permission_onboarding_screen.dart';
import '../onboarding/store_setup_screen.dart';
import '../queue/controllers/queue_controller.dart';
import '../queue/models/queue_order.dart';
import '../shell/app_shell.dart';
import '../widgets/kivo_splash_screen.dart';

/// Backward-compatible alias during incremental Kivo migration.
typedef PesenHubRuntime = KivoRuntime;

enum _BootstrapStage { loading, intro, permissions, storeSetup, ready }

class _OfflineConnectivityMonitor implements ConnectivityMonitor {
  const _OfflineConnectivityMonitor();

  @override
  Future<bool> isOnline() async => false;

  @override
  Stream<bool> get changes => const Stream<bool>.empty();
}

/// Plan-aware runtime bootstrap for Kivo.KasirPos.
/// In [PlanTier.free], all remote auth/sync services are skipped and data
/// stays strictly local in SQLite.
class KivoRuntime extends StatefulWidget {
  const KivoRuntime({
    super.key,
    this.database,
    this.settingsRepository,
  });

  final LocalDatabase? database;
  final AppSettingsRepository? settingsRepository;

  @override
  State<KivoRuntime> createState() => _KivoRuntimeState();
}

class _KivoRuntimeState extends State<KivoRuntime>
    with WidgetsBindingObserver {
  LocalDatabase? _database;
  bool _ownsDatabase = false;
  AppSettingsRepository? _settingsRepository;
  PlanTier _planTier = PlanTier.free;
  FeatureGate _featureGate = const FeatureGate(activePlan: PlanTier.free);
  String? _outletName;
  bool _stockTrackingEnabled = true;
  bool _modifiersEnabled = false;
  _BootstrapStage _stage = _BootstrapStage.loading;

  PesenHubApiClient? _api;
  SyncService? _sync;
  QueueLocalRepository? _queueRepository;
  MenuLocalRepository? _menuRepository;
  TransactionLocalRepository? _transactionRepository;
  OutboxRepository? _outboxRepository;
  QueueController? _queueController;
  CartController? _cartController;
  QueueRealtimeCoordinator? _coordinator;
  OrderAlertController? _alerts;
  ApiConfig? _config;
  SessionController? _session;
  ConnectivityController? _connectivity;
  VoidCallback? _syncListener;
  mc.MenuController? _menuController;
  MenuAvailabilityController? _menuManagementController;
  CatalogRuntimeCoordinator? _catalogCoordinator;
  VoidCallback? _catalogConnectivityListener;
  List<Map<String, dynamic>> _branches = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    final db = widget.database ?? LocalDatabase();
    _ownsDatabase = widget.database == null;
    final settingsRepo =
        widget.settingsRepository ?? AppSettingsRepository(db);
    _database = db;
    _settingsRepository = settingsRepo;

    PlanTier planTier = PlanTier.free;
    String? outletName;
    try {
      final settings = await settingsRepo.loadBootstrapSettings();
      planTier = settings.planTier;
      outletName = settings.outletName;
    } catch (_) {
      planTier = PlanTier.free;
      outletName = null;
    }
    if (!mounted) return;

    _planTier = planTier;
    _featureGate = FeatureGate(activePlan: _planTier);
    _outletName = outletName;

    if (_planTier == PlanTier.free) {
      await _startOfflineFreeServices(db);
      if (!mounted) return;
      setState(() {
        _stage = _outletName == null
            ? _BootstrapStage.intro
            : _BootstrapStage.ready;
      });
      return;
    }

    _initAuthenticatedRuntime();
    if (mounted) {
      setState(() {
        _stage = _BootstrapStage.ready;
      });
    }
  }

  Future<void> _startOfflineFreeServices(LocalDatabase database) async {
    final queueRepository = QueueLocalRepository(database);
    final menuRepository = MenuLocalRepository(database);
    final transactionRepository = TransactionLocalRepository(
      database,
      menuRepository: menuRepository,
    );
    final alerts = OrderAlertController();
    final queueController = QueueController(alertController: alerts);
    final cartController = CartController();
    final menuController = mc.MenuController();
    final connectivity = ConnectivityController(
      monitor: const _OfflineConnectivityMonitor(),
      initiallyOnline: false,
      backendAware: false,
    );

    try {
      final cachedCatalog = await menuRepository.getCatalogWithFreshness();
      menuController.setCatalog(
        cachedCatalog.data.categories,
        cachedCatalog.data.items,
      );
      final savedTxs = await transactionRepository.getTransactions();
      for (final tx in savedTxs) {
        queueController.upsertOrder(tx.toQueueOrder());
      }
      final settingsRepo = _settingsRepository;
      if (settingsRepo != null) {
        _stockTrackingEnabled = await settingsRepo.getStockTrackingEnabled();
        _modifiersEnabled = await settingsRepo.getModifiersEnabled();
      }
    } catch (_) {}

    _queueRepository = queueRepository;
    _menuRepository = menuRepository;
    _transactionRepository = transactionRepository;
    _queueController = queueController;
    _cartController = cartController;
    _alerts = alerts;
    _menuController = menuController;
    _connectivity = connectivity;
  }

  void _initAuthenticatedRuntime() {
    final config = ApiConfig.fromEnvironment();
    if (config == null) return;

    late final SessionController session;
    final api = PesenHubApiClient(
      config: config,
      accessToken: () => session.accessToken(),
      activeBranchId: () async => session.activeBranchId,
    );
    session = SessionController(
      store: SecureSessionStore(),
      gateway: api,
      identityClient: PlatformGoogleIdentityClient(
        serverClientId: config.googleServerClientId,
      ),
    );
    session.addListener(_onSessionChanged);
    _config = config;
    _api = api;
    _session = session;
    unawaited(session.restore());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _featureGate.isUnlocked(AppFeature.cloudSync)) {
      unawaited(_catalogCoordinator?.refresh());
    }
  }

  void _onSessionChanged() {
    final session = _session;
    if (!mounted || session == null) return;
    if (session.status == SessionStatus.signedIn && _coordinator == null) {
      _startServices();
    } else if (session.status != SessionStatus.signedIn &&
        _coordinator != null) {
      _stopServices();
    }
    setState(() {});
  }

  void _startServices() {
    final config = _config;
    final api = _api;
    final session = _session;
    if (config == null || api == null || session == null) return;

    final database = _database ?? LocalDatabase();
    final queueRepository = QueueLocalRepository(database);
    final menuRepository = MenuLocalRepository(database);
    final menuImageWorker = MenuImageCacheWorker(
      repository: MenuImageCacheRepository(database),
    );
    final outboxRepository = OutboxRepository(database);
    final alerts = OrderAlertController();
    final queueController = QueueController(alertController: alerts);
    final cartController = CartController();
    late final QueueRealtimeCoordinator coordinator;
    late final CatalogRuntimeCoordinator catalogCoordinator;
    final sync = SyncService(
      outboxRepo: outboxRepository,
      queueRepo: queueRepository,
      gateway: api,
      onRetryDue: () => coordinator.retryNow(),
    );
    final connectivity = ConnectivityController(
      initiallyOnline: false,
      backendAware: true,
      onNetworkChanged: (available) =>
          coordinator.setNetworkAvailable(available),
      onRetryRequested: () => coordinator.retryNow(),
      onTransition: (from, to) {
        debugPrint('PesenHub connectivity ${from.name} -> ${to.name}');
        if (to == OperationalConnectionState.online) {
          unawaited(catalogCoordinator.refresh());
        }
      },
    );
    final menuController = mc.MenuController();
    late final MenuAvailabilityController menuManagementController;
    Future<void> persistCatalog(
      List<MenuCategory> categories,
      List<MenuItem> menus,
    ) async {
      try {
        await menuRepository.saveCatalog(categories: categories, items: menus);
      } catch (_) {
        if (_menuManagementController == menuManagementController) {
          menuManagementController.setBanner(
            'Perubahan tersimpan di Backend, tetapi cache offline belum dapat diperbarui.',
            isError: true,
          );
        }
      }
    }

    void publishCatalog(List<MenuCategory> categories, List<MenuItem> menus) {
      menuController.setCatalog(categories, menus);
      unawaited(persistCatalog(categories, menus));
    }

    menuManagementController = MenuAvailabilityController(
      role: session.user?.role ?? '',
      availabilityUpdateFn: api.updateMenuAvailability,
      createCategoryFn: api.createCategory,
      updateCategoryFn: api.updateCategory,
      createMenuFn: api.createMenu,
      updateMenuFn: api.updateMenu,
      bulkChannelPricesFn: api.bulkUpdateChannelPrices,
      uploadMenuImageFn: api.uploadMenuImage,
      canMutate: () =>
          connectivity.backendReachable && session.user?.role == 'ADMIN',
      onRefresh: () => catalogCoordinator.refresh(),
      onAvailabilityChanged: menuController.upsertMenu,
      onCatalogChanged: publishCatalog,
    );
    catalogCoordinator = CatalogRuntimeCoordinator(
      gateway: api,
      localRepository: menuRepository,
      menuController: menuController,
      managementController: menuManagementController,
      imageCacheWorker: menuImageWorker,
    );
    void catalogConnectivityListener() =>
        menuManagementController.connectivityChanged();
    connectivity.addListener(catalogConnectivityListener);
    coordinator = QueueRealtimeCoordinator(
      config: config,
      accessToken: session.accessToken,
      activeBranchId: () async => session.activeBranchId,
      gateway: api,
      localQueue: queueRepository,
      queueController: queueController,
      outboxRepo: outboxRepository,
      connectivity: connectivity,
      onSessionExpired: session.signOut,
      flushOutbox: () async {
        await sync.refreshState();
        if (sync.state.pendingCount == 0) return false;
        final result = await sync.syncPendingMutations();
        return result.syncedCount > 0;
      },
    );
    void syncListener() {
      final state = sync.state;
      connectivity.updateSyncState(
        isSyncing: state.isSyncing,
        pending: state.pendingCount,
        permanentFailures: state.permanentFailureCount,
        lastSyncedAt: state.lastSyncedAt,
        retryAt: state.nextRetryAt,
      );
    }

    sync.addListener(syncListener);

    _database = database;
    _sync = sync;
    _queueRepository = queueRepository;
    _outboxRepository = outboxRepository;
    _queueController = queueController;
    _cartController = cartController;
    _coordinator = coordinator;
    _alerts = alerts;
    _connectivity = connectivity;
    _syncListener = syncListener;
    _menuController = menuController;
    _menuManagementController = menuManagementController;
    _catalogCoordinator = catalogCoordinator;
    _catalogConnectivityListener = catalogConnectivityListener;
    unawaited(coordinator.start());
    unawaited(catalogCoordinator.start());
    if (session.canAccessAllBranches) {
      unawaited(_loadBranches());
    }
  }

  Future<void> _loadBranches() async {
    final api = _api;
    if (api == null) return;
    try {
      final branches = await api.fetchBranches();
      if (mounted) {
        setState(() {
          _branches = branches;
        });
        if (branches.isNotEmpty) {
          final defaultBranch = branches.firstWhere(
            (b) => b['is_default'] == true,
            orElse: () => branches.first,
          );
          final defaultId = defaultBranch['id'] as String?;
          if (_session?.activeBranchId != defaultId) {
            await _switchBranch(defaultId);
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _switchBranch(String? branchId) async {
    final session = _session;
    if (session == null) return;
    String? branchName;
    if (branchId != null) {
      final b = _branches.cast<Map<String, dynamic>?>().firstWhere(
        (el) => el?['id'] == branchId,
        orElse: () => null,
      );
      branchName = b?['name'] as String?;
      final recovered = await _outboxRepository?.recoverBranchScopeFailures(
        branchId,
      );
      if (recovered != null && recovered > 0) {
        unawaited(_sync?.syncPendingMutations());
      }
    }
    session.setActiveBranch(branchId: branchId, branchName: branchName);
    await _queueRepository?.clearQueueCache();
    _queueController?.setSnapshot([]);
    _coordinator?.retryNow();
    unawaited(_catalogCoordinator?.refresh());
    if (mounted) {
      setState(() {});
    }
  }

  void _stopServices() {
    final sync = _sync;
    final syncListener = _syncListener;
    if (sync != null && syncListener != null) {
      sync.removeListener(syncListener);
    }
    final connectivity = _connectivity;
    final catalogConnectivityListener = _catalogConnectivityListener;
    if (connectivity != null && catalogConnectivityListener != null) {
      connectivity.removeListener(catalogConnectivityListener);
    }
    _coordinator?.dispose();
    _sync?.dispose();
    _queueController?.dispose();
    _cartController?.dispose();
    _alerts?.dispose();
    _connectivity?.dispose();
    _catalogCoordinator?.dispose();
    _menuManagementController?.dispose();
    _menuController?.dispose();
    if (_ownsDatabase) {
      unawaited(_database?.close());
    }
    _database = null;
    _sync = null;
    _queueRepository = null;
    _outboxRepository = null;
    _queueController = null;
    _cartController = null;
    _coordinator = null;
    _alerts = null;
    _connectivity = null;
    _syncListener = null;
    _menuController = null;
    _menuManagementController = null;
    _catalogCoordinator = null;
    _catalogConnectivityListener = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session?.removeListener(_onSessionChanged);
    _session?.dispose();
    _stopServices();
    _api?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _BootstrapStage.loading) {
      return const KivoSplashScreen(showProgress: true);
    }

    if (_planTier == PlanTier.free) {
      if (_stage == _BootstrapStage.intro) {
        return KivoIntroScreen(
          onContinue: () {
            setState(() {
              _stage = _BootstrapStage.permissions;
            });
          },
        );
      }
      if (_stage == _BootstrapStage.permissions) {
        return PermissionOnboardingScreen(
          onBack: () {
            setState(() {
              _stage = _BootstrapStage.intro;
            });
          },
          onContinue: () {
            setState(() {
              _stage = _BootstrapStage.storeSetup;
            });
          },
        );
      }
      if (_stage == _BootstrapStage.storeSetup) {
        return StoreSetupScreen(
          onBack: () {
            setState(() {
              _stage = _BootstrapStage.permissions;
            });
          },
          onPresetSelected: (preset) async {
            final repo = _settingsRepository;
            if (repo == null) return;
            final isPrasmanan = preset == StoreBusinessPreset.prasmananFnb;
            await repo.setBusinessPreset(preset.storageKey);
            await repo.setBuffetPrasmananEnabled(isPrasmanan);
            await repo.setKdsModeEnabled(isPrasmanan);
            if (isPrasmanan) {
              await repo.setBuffetBrothEnabled(true);
              await repo.setBuffetSpicyEnabled(true);
            }
          },
          onSubmit: (outletName) async {
            final saved = await (_settingsRepository?.setOutletName(outletName) ??
                Future.value(outletName));
            if (!mounted) return;
            setState(() {
              _outletName = saved;
              _stage = _BootstrapStage.ready;
            });
          },
        );
      }
      return AppShell(
        queueController: _queueController,
        cartController: _cartController,
        alertController: _alerts,
        connectivityController: _connectivity,
        menuController: _menuController,
        menuRepository: _menuRepository,
        settingsRepository: _settingsRepository,
        transactionRepository: _transactionRepository,
        localDatabase: _database,
        initialStockTrackingEnabled: _stockTrackingEnabled,
        initialModifiersEnabled: _modifiersEnabled,
        isAdmin: true,
        branchName: _outletName ?? AppSettingsRepository.defaultOutletName,
        onOutletNameChanged: (newName) {
          if (!mounted) return;
          setState(() => _outletName = newName);
        },
        onReplayOnboarding: () {
          unawaited(_settingsRepository?.setProductTourCompleted(false));
          if (!mounted) return;
          setState(() => _stage = _BootstrapStage.intro);
        },
        getDailySequence: _queueRepository == null
            ? null
            : () => _queueRepository!.getNextDailySequence(),
      );
    }

    final session = _session;
    if (_config == null) {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Backend belum dikonfigurasi. Atur PESENHUB_API_BASE_URL untuk menjalankan aplikasi.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (session != null) {
      if (session.status == SessionStatus.restoring) {
        return const KivoSplashScreen(showProgress: true);
      }
      if (session.status == SessionStatus.signedOut ||
          session.status == SessionStatus.signingIn) {
        return LoginView(controller: session);
      }
      if (session.status != SessionStatus.signedIn) {
        return ApprovalLockedView(controller: session);
      }
    }
    return AppShell(
      queueController: _queueController,
      cartController: _cartController,
      submitOrder: _api == null ? null : _submitOrder,
      alertController: _alerts,
      connectivityController: _connectivity,
      onSignOut: session?.signOut,
      menuController: _menuController,
      menuManagementController: _menuManagementController,
      isAdmin: session?.user?.role == 'ADMIN',
      inviteCashier: _api?.inviteCashier,
      userName: session?.user?.displayName,
      userEmail: session?.user?.email,
      userRole: session?.user?.role,
      branchName: session?.activeBranchName,
      branchId: session?.activeBranchId,
      availableBranches: _branches,
      onSwitchBranch: session?.canAccessAllBranches == true
          ? _switchBranch
          : null,
      onStatusChanged: (order, targetStatus) async {
        await _coordinator?.transitionOrderStatus(
          order.id,
          targetStatus,
          order.version,
        );
      },
      onRefreshDashboard: () {
        unawaited(_coordinator?.refreshSnapshot());
        unawaited(_catalogCoordinator?.refresh());
      },
      onRefreshQueue: () async {
        await _coordinator?.refreshSnapshot();
      },
      onPayOrder: (order) async {
        await _coordinator?.recordPayment(order.id, order.totalAmount);
      },
      apiClient: _api,
      getDailySequence: _queueRepository == null
          ? null
          : () => _queueRepository!.getNextDailySequence(),
      onUpdateDisplayName: session != null
          ? (newName) async {
              await session.updateDisplayName(newName);
            }
          : null,
    );
  }

  Future<QueueOrder> _submitOrder(CartOrderDraft draft) async {
    final cart = _cartController;
    final queue = _queueController;
    final sync = _sync;
    final queueRepository = _queueRepository;
    final outboxRepository = _outboxRepository;
    if (cart == null ||
        queue == null ||
        sync == null ||
        queueRepository == null ||
        outboxRepository == null) {
      throw StateError('Backend runtime is not configured');
    }

    var branchId = _session?.activeBranchId;
    if (branchId == null && _branches.isNotEmpty) {
      final defaultBranch = _branches.firstWhere(
        (b) => b['is_default'] == true,
        orElse: () => _branches.first,
      );
      branchId = defaultBranch['id'] as String?;
    }

    final order = await cart.persistOfflineDraft(
      draft: draft,
      outboxRepo: outboxRepository,
      queueRepo: queueRepository,
      branchId: branchId,
    );
    queue.upsertOrder(order);
    await sync.refreshState();
    _coordinator?.retryNow();
    return order;
  }
}
