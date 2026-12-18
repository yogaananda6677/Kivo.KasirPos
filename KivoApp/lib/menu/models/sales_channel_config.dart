import 'dart:convert';

/// Configurable sales channel for multi-channel product pricing.
class SalesChannelConfig {
  final String id;
  final String name;
  final bool isActive;
  final bool isDefault;

  const SalesChannelConfig({
    required this.id,
    required this.name,
    this.isActive = true,
    this.isDefault = false,
  });

  static const List<SalesChannelConfig> defaults = [
    SalesChannelConfig(
      id: 'whatsapp',
      name: 'WhatsApp',
      isActive: true,
      isDefault: true,
    ),
    SalesChannelConfig(
      id: 'shopeefood',
      name: 'ShopeeFood',
      isActive: true,
      isDefault: true,
    ),
    SalesChannelConfig(
      id: 'gofood',
      name: 'GoFood',
      isActive: true,
      isDefault: true,
    ),
    SalesChannelConfig(
      id: 'grabfood',
      name: 'GrabFood',
      isActive: true,
      isDefault: true,
    ),
    SalesChannelConfig(
      id: 'web',
      name: 'Web Order',
      isActive: true,
      isDefault: true,
    ),
  ];

  SalesChannelConfig copyWith({
    String? id,
    String? name,
    bool? isActive,
    bool? isDefault,
  }) {
    return SalesChannelConfig(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'is_active': isActive,
    'is_default': isDefault,
  };

  factory SalesChannelConfig.fromJson(Map<String, dynamic> json) {
    return SalesChannelConfig(
      id: (json['id'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim(),
      isActive: json['is_active'] as bool? ?? true,
      isDefault: json['is_default'] as bool? ?? false,
    );
  }

  static String encodeList(List<SalesChannelConfig> channels) {
    return jsonEncode(channels.map((c) => c.toJson()).toList());
  }

  static List<SalesChannelConfig> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return List<SalesChannelConfig>.from(defaults);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return List<SalesChannelConfig>.from(defaults);
      }
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(SalesChannelConfig.fromJson)
          .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
          .toList();
      if (items.isEmpty) {
        return List<SalesChannelConfig>.from(defaults);
      }
      return items;
    } catch (_) {
      return List<SalesChannelConfig>.from(defaults);
    }
  }
}
