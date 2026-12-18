/// Subscription tiers for Kivo.KasirPos.
enum PlanTier {
  free,
  proLite,
  pro,
  proMax;

  /// Human-readable label shown in badges, settings, and upgrade prompts.
  String get label {
    switch (this) {
      case PlanTier.free:
        return 'Free';
      case PlanTier.proLite:
        return 'Pro Lite';
      case PlanTier.pro:
        return 'Pro';
      case PlanTier.proMax:
        return 'Pro Max';
    }
  }

  /// Canonical persistence key stored in SQLite `app_settings`.
  String get storageKey {
    switch (this) {
      case PlanTier.free:
        return 'free';
      case PlanTier.proLite:
        return 'pro_lite';
      case PlanTier.pro:
        return 'pro';
      case PlanTier.proMax:
        return 'pro_max';
    }
  }

  /// Parses a persisted plan string, defaulting safely to [PlanTier.free].
  static PlanTier fromStorageKey(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'pro_lite':
      case 'prolite':
        return PlanTier.proLite;
      case 'pro':
        return PlanTier.pro;
      case 'pro_max':
      case 'promax':
        return PlanTier.proMax;
      case 'free':
      default:
        return PlanTier.free;
    }
  }
}

/// Capabilities gated by [PlanTier].
enum AppFeature {
  localPos,
  localProducts,
  localReports,
  cloudSync,
  backupRestore,
  pinPasswordLock,
  waBot,
  webCustomerOrder,
  midtransAuto,
  kdsMode,
  multiOutlet,
}

/// Evaluates whether an [AppFeature] is unlocked for the [activePlan].
class FeatureGate {
  const FeatureGate({this.activePlan = PlanTier.free});

  final PlanTier activePlan;

  /// Returns `true` when [activePlan] meets or exceeds [requiredTier].
  bool isUnlocked(AppFeature feature) {
    return activePlan.index >= requiredTier(feature).index;
  }

  /// Returns the minimum [PlanTier] required to unlock [feature].
  PlanTier requiredTier(AppFeature feature) {
    switch (feature) {
      case AppFeature.localPos:
      case AppFeature.localProducts:
      case AppFeature.localReports:
      case AppFeature.kdsMode:
        return PlanTier.free;
      case AppFeature.cloudSync:
      case AppFeature.backupRestore:
      case AppFeature.pinPasswordLock:
        return PlanTier.proLite;
      case AppFeature.waBot:
      case AppFeature.webCustomerOrder:
      case AppFeature.midtransAuto:
        return PlanTier.pro;
      case AppFeature.multiOutlet:
        return PlanTier.proMax;
    }
  }
}
