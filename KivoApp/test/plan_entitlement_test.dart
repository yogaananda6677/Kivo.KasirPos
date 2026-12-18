import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pesenhub_app/core/plan_entitlement.dart';
import 'package:pesenhub_app/data/local/app_settings_repository.dart';
import 'package:pesenhub_app/data/local/local_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('FeatureGate & PlanTier', () {
    test('defaults to PlanTier.free and unlocks only local core features', () {
      const gate = FeatureGate();
      expect(gate.activePlan, PlanTier.free);

      expect(gate.isUnlocked(AppFeature.localPos), isTrue);
      expect(gate.isUnlocked(AppFeature.localProducts), isTrue);
      expect(gate.isUnlocked(AppFeature.localReports), isTrue);

      expect(gate.isUnlocked(AppFeature.cloudSync), isFalse);
      expect(gate.isUnlocked(AppFeature.backupRestore), isFalse);
      expect(gate.isUnlocked(AppFeature.pinPasswordLock), isFalse);
      expect(gate.isUnlocked(AppFeature.waBot), isFalse);
      expect(gate.isUnlocked(AppFeature.webCustomerOrder), isFalse);
      expect(gate.isUnlocked(AppFeature.midtransAuto), isFalse);
      expect(gate.isUnlocked(AppFeature.kdsMode), isTrue);
      expect(gate.isUnlocked(AppFeature.multiOutlet), isFalse);
    });

    test('PlanTier.proLite unlocks cloudSync, backupRestore, pinPasswordLock', () {
      const gate = FeatureGate(activePlan: PlanTier.proLite);

      expect(gate.isUnlocked(AppFeature.localPos), isTrue);
      expect(gate.isUnlocked(AppFeature.localProducts), isTrue);
      expect(gate.isUnlocked(AppFeature.localReports), isTrue);
      expect(gate.isUnlocked(AppFeature.cloudSync), isTrue);
      expect(gate.isUnlocked(AppFeature.backupRestore), isTrue);
      expect(gate.isUnlocked(AppFeature.pinPasswordLock), isTrue);

      expect(gate.isUnlocked(AppFeature.waBot), isFalse);
      expect(gate.isUnlocked(AppFeature.webCustomerOrder), isFalse);
      expect(gate.isUnlocked(AppFeature.midtransAuto), isFalse);
      expect(gate.isUnlocked(AppFeature.kdsMode), isTrue);
      expect(gate.isUnlocked(AppFeature.multiOutlet), isFalse);
    });

    test('PlanTier.pro unlocks multi-channel & KDS features', () {
      const gate = FeatureGate(activePlan: PlanTier.pro);

      expect(gate.isUnlocked(AppFeature.cloudSync), isTrue);
      expect(gate.isUnlocked(AppFeature.waBot), isTrue);
      expect(gate.isUnlocked(AppFeature.webCustomerOrder), isTrue);
      expect(gate.isUnlocked(AppFeature.midtransAuto), isTrue);
      expect(gate.isUnlocked(AppFeature.kdsMode), isTrue);
      expect(gate.isUnlocked(AppFeature.multiOutlet), isFalse);
    });

    test('PlanTier.proMax unlocks all features including multiOutlet', () {
      const gate = FeatureGate(activePlan: PlanTier.proMax);
      for (final feature in AppFeature.values) {
        expect(gate.isUnlocked(feature), isTrue);
      }
    });

    test('requiredTier returns minimum PlanTier for every feature', () {
      const gate = FeatureGate();
      expect(gate.requiredTier(AppFeature.localPos), PlanTier.free);
      expect(gate.requiredTier(AppFeature.localProducts), PlanTier.free);
      expect(gate.requiredTier(AppFeature.localReports), PlanTier.free);
      expect(gate.requiredTier(AppFeature.cloudSync), PlanTier.proLite);
      expect(gate.requiredTier(AppFeature.backupRestore), PlanTier.proLite);
      expect(gate.requiredTier(AppFeature.pinPasswordLock), PlanTier.proLite);
      expect(gate.requiredTier(AppFeature.waBot), PlanTier.pro);
      expect(gate.requiredTier(AppFeature.webCustomerOrder), PlanTier.pro);
      expect(gate.requiredTier(AppFeature.midtransAuto), PlanTier.pro);
      expect(gate.requiredTier(AppFeature.kdsMode), PlanTier.free);
      expect(gate.requiredTier(AppFeature.multiOutlet), PlanTier.proMax);
    });

    test('PlanTier.fromStorageKey safely parses known and unknown values', () {
      expect(PlanTier.fromStorageKey(null), PlanTier.free);
      expect(PlanTier.fromStorageKey(''), PlanTier.free);
      expect(PlanTier.fromStorageKey('unknown'), PlanTier.free);
      expect(PlanTier.fromStorageKey('free'), PlanTier.free);
      expect(PlanTier.fromStorageKey('pro_lite'), PlanTier.proLite);
      expect(PlanTier.fromStorageKey('proLite'), PlanTier.proLite);
      expect(PlanTier.fromStorageKey('pro'), PlanTier.pro);
      expect(PlanTier.fromStorageKey('pro_max'), PlanTier.proMax);
    });
  });

  group('AppSettingsRepository', () {
    late LocalDatabase localDb;
    late AppSettingsRepository repo;

    setUp(() {
      localDb = LocalDatabase(
        customPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      repo = AppSettingsRepository(localDb);
    });

    tearDown(() async {
      await localDb.close();
    });

    test('loadBootstrapSettings defaults to free plan and null outlet_name', () async {
      final settings = await repo.loadBootstrapSettings();
      expect(settings.planTier, PlanTier.free);
      expect(settings.outletName, isNull);
      expect(await repo.getSetting(AppSettingsRepository.keyPlanTier), 'free');
    });

    test('setOutletName trims value and falls back to Toko Kita when blank', () async {
      final saved = await repo.setOutletName('  Kopi Kivo  ');
      expect(saved, 'Kopi Kivo');
      expect(await repo.getOutletName(), 'Kopi Kivo');

      final fallback = await repo.setOutletName('   ');
      expect(fallback, 'Toko Kita');
      expect(await repo.getOutletName(), 'Toko Kita');
    });

    test('setPlanTier persists and restores PlanTier', () async {
      await repo.setPlanTier(PlanTier.proLite);
      expect(await repo.getPlanTier(), PlanTier.proLite);
    });
  });
}
