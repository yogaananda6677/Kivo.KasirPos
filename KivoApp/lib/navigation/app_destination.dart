import 'package:flutter/material.dart';

/// AppDestination defines the 6 primary operational navigation destinations
/// available in the Kivo.KasirPos App Shell.
enum AppDestination {
  dashboard,
  pos,
  transactions,
  history,
  products,
  reports,
  settings;

  String get label {
    switch (this) {
      case AppDestination.dashboard:
        return 'Beranda';
      case AppDestination.pos:
        return 'Kasir';
      case AppDestination.transactions:
        return 'KDS';
      case AppDestination.history:
        return 'Riwayat';
      case AppDestination.products:
        return 'Produk';
      case AppDestination.reports:
        return 'Laporan';
      case AppDestination.settings:
        return 'Pengaturan';
    }
  }

  String get title {
    switch (this) {
      case AppDestination.dashboard:
        return 'Beranda';
      case AppDestination.pos:
        return 'Kasir';
      case AppDestination.transactions:
        return 'Dapur KDS';
      case AppDestination.history:
        return 'Riwayat Transaksi';
      case AppDestination.products:
        return 'Produk';
      case AppDestination.reports:
        return 'Laporan';
      case AppDestination.settings:
        return 'Pengaturan';
    }
  }

  IconData get icon {
    switch (this) {
      case AppDestination.dashboard:
        return Icons.home_outlined;
      case AppDestination.pos:
        return Icons.point_of_sale_outlined;
      case AppDestination.transactions:
        return Icons.soup_kitchen_outlined;
      case AppDestination.history:
        return Icons.receipt_long_outlined;
      case AppDestination.products:
        return Icons.inventory_2_outlined;
      case AppDestination.reports:
        return Icons.bar_chart_outlined;
      case AppDestination.settings:
        return Icons.settings_outlined;
    }
  }

  IconData get selectedIcon {
    switch (this) {
      case AppDestination.dashboard:
        return Icons.home_rounded;
      case AppDestination.pos:
        return Icons.point_of_sale_rounded;
      case AppDestination.transactions:
        return Icons.soup_kitchen_rounded;
      case AppDestination.history:
        return Icons.receipt_long_rounded;
      case AppDestination.products:
        return Icons.inventory_2_rounded;
      case AppDestination.reports:
        return Icons.bar_chart_rounded;
      case AppDestination.settings:
        return Icons.settings_rounded;
    }
  }

  static AppDestination fromIndex(int index) {
    if (index < 0 || index >= AppDestination.values.length) {
      return AppDestination.dashboard;
    }
    return AppDestination.values[index];
  }
}
