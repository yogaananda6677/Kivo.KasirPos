import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/plan_entitlement.dart';
import '../../menu/models/sales_channel_config.dart';
import 'local_database.dart';

/// Persists and reads local application settings from SQLite `app_settings`.
class AppSettingsRepository {
  AppSettingsRepository(this._database);

  static const String keyPlanTier = 'plan_tier';
  static const String keyOutletName = 'outlet_name';
  static const String keyStockTrackingEnabled = 'enable_stock_tracking';
  static const String keyModifiersEnabled = 'enable_variants_toppings';
  static const String keyKdsModeEnabled = 'enable_kds_mode';
  static const String keyBuffetPrasmananEnabled = 'buffet_prasmanan_enabled';
  static const String keyBuffetBrothEnabled = 'buffet_broth_enabled';
  static const String keyBuffetSpicyEnabled = 'buffet_spicy_enabled';
  static const String keyBuffetBrothOptions = 'buffet_broth_options_json';
  static const String keyProductTourCompleted = 'product_tour_completed';
  static const String keyBusinessPreset = 'business_preset';
  static const String keySalesChannels = 'sales_channels_json';
  static const String defaultOutletName = 'Toko Kita';
  static const List<String> defaultBuffetBrothOptions = <String>[
    'Kuah Nyemek',
    'Kuah Sedang',
    'Kuah Banjur',
    'Goreng / Kering',
  ];

  final LocalDatabase _database;

  Future<String?> getSetting(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      'app_settings',
      columns: const ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String? value) async {
    final db = await _database.database;
    await db.insert(
      'app_settings',
      {
        'key': key,
        'value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Returns the persisted [PlanTier], defaulting to [PlanTier.free].
  Future<PlanTier> getPlanTier() async {
    final raw = await getSetting(keyPlanTier);
    return PlanTier.fromStorageKey(raw);
  }

  Future<void> setPlanTier(PlanTier tier) async {
    await setSetting(keyPlanTier, tier.storageKey);
  }

  /// Returns the saved outlet name, or `null` if onboarding is not yet completed.
  Future<String?> getOutletName() async {
    final raw = await getSetting(keyOutletName);
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Persists the outlet name, falling back to [defaultOutletName] if blank.
  Future<String> setOutletName(String name) async {
    final trimmed = name.trim();
    final resolved = trimmed.isEmpty ? defaultOutletName : trimmed;
    await setSetting(keyOutletName, resolved);
    return resolved;
  }

  /// Whether stock tracking is enabled in Kelola Produk and Kasir (defaults to `true`).
  Future<bool> getStockTrackingEnabled() async {
    final raw = await getSetting(keyStockTrackingEnabled);
    if (raw == null) return true;
    return raw == 'true' || raw == '1';
  }

  /// Persists the stock tracking toggle in `app_settings`.
  Future<void> setStockTrackingEnabled(bool enabled) async {
    await setSetting(keyStockTrackingEnabled, enabled ? 'true' : 'false');
  }

  /// Whether F&B variants & toppings are enabled (defaults to `false`).
  Future<bool> getModifiersEnabled() async {
    final raw = await getSetting(keyModifiersEnabled);
    if (raw == null) return false;
    return raw == 'true' || raw == '1';
  }

  /// Persists the F&B variants & toppings toggle in `app_settings`.
  Future<void> setModifiersEnabled(bool enabled) async {
    await setSetting(keyModifiersEnabled, enabled ? 'true' : 'false');
  }

  /// Whether optional Dapur (KDS) mode is enabled (defaults to `false`).
  Future<bool> getKdsModeEnabled() async {
    final raw = await getSetting(keyKdsModeEnabled);
    if (raw == null) return false;
    return raw == 'true' || raw == '1';
  }

  /// Persists the optional Dapur (KDS) toggle in `app_settings`.
  Future<void> setKdsModeEnabled(bool enabled) async {
    await setSetting(keyKdsModeEnabled, enabled ? 'true' : 'false');
  }

  /// Whether Topping Prasmanan (buffet mode) is enabled (defaults to `false`).
  Future<bool> getBuffetPrasmananEnabled() async {
    final raw = await getSetting(keyBuffetPrasmananEnabled);
    if (raw == null) return false;
    return raw == 'true' || raw == '1';
  }

  /// Persists the Topping Prasmanan toggle in `app_settings`.
  Future<void> setBuffetPrasmananEnabled(bool enabled) async {
    await setSetting(keyBuffetPrasmananEnabled, enabled ? 'true' : 'false');
  }

  /// Whether Prasmanan broth selection is shown (defaults to `true`).
  Future<bool> getBuffetBrothEnabled() async {
    final raw = await getSetting(keyBuffetBrothEnabled);
    if (raw == null) return true;
    return raw == 'true' || raw == '1';
  }

  Future<void> setBuffetBrothEnabled(bool enabled) async {
    await setSetting(keyBuffetBrothEnabled, enabled ? 'true' : 'false');
  }

  /// Whether Prasmanan spicy level selection is shown (defaults to `true`).
  Future<bool> getBuffetSpicyEnabled() async {
    final raw = await getSetting(keyBuffetSpicyEnabled);
    if (raw == null) return true;
    return raw == 'true' || raw == '1';
  }

  Future<void> setBuffetSpicyEnabled(bool enabled) async {
    await setSetting(keyBuffetSpicyEnabled, enabled ? 'true' : 'false');
  }

  /// Custom broth options for Prasmanan builder.
  Future<List<String>> getBuffetBrothOptions() async {
    final raw = await getSetting(keyBuffetBrothOptions);
    if (raw == null || raw.trim().isEmpty) {
      return List<String>.from(defaultBuffetBrothOptions);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final list = decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return List<String>.from(defaultBuffetBrothOptions);
  }

  Future<void> setBuffetBrothOptions(List<String> options) async {
    final cleaned = options
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    await setSetting(keyBuffetBrothOptions, jsonEncode(cleaned));
  }

  /// Whether the first-time interactive App Walkthrough has been completed.
  Future<bool> getProductTourCompleted() async {
    final raw = await getSetting(keyProductTourCompleted);
    if (raw == null) return false;
    return raw == 'true' || raw == '1';
  }

  Future<void> setProductTourCompleted(bool completed) async {
    await setSetting(keyProductTourCompleted, completed ? 'true' : 'false');
  }

  /// Selected onboarding business preset (`general` or `prasmanan_fnb`).
  Future<String> getBusinessPreset() async {
    return (await getSetting(keyBusinessPreset)) ?? 'general';
  }

  Future<void> setBusinessPreset(String preset) async {
    await setSetting(keyBusinessPreset, preset);
  }

  /// Returns configured multi-channel pricing channels (seeded with defaults).
  Future<List<SalesChannelConfig>> getSalesChannels() async {
    final raw = await getSetting(keySalesChannels);
    return SalesChannelConfig.decodeList(raw);
  }

  /// Persists multi-channel pricing channels to SQLite `app_settings`.
  Future<void> saveSalesChannels(List<SalesChannelConfig> channels) async {
    await setSetting(keySalesChannels, SalesChannelConfig.encodeList(channels));
  }

  /// Loads initial bootstrap settings, ensuring `plan_tier` defaults to `'free'`.
  Future<({PlanTier planTier, String? outletName})> loadBootstrapSettings() async {
    final rawPlan = await getSetting(keyPlanTier);
    final planTier = PlanTier.fromStorageKey(rawPlan);
    if (rawPlan == null) {
      await setPlanTier(planTier);
    }
    final outletName = await getOutletName();
    return (planTier: planTier, outletName: outletName);
  }
}
