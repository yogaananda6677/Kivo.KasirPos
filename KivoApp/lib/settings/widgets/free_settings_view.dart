import 'package:flutter/material.dart';

import '../../core/plan_entitlement.dart';
import '../../data/local/app_settings_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/kivo_guide_sheet.dart';
import '../../widgets/locked_feature_badge.dart';
import 'store_settings_card.dart';

/// Offline-first Settings / Drawer view for [PlanTier.free].
///
/// Displays the blue gradient outlet header, locked `Pro Lite` / `Pro`
/// feature rows opening [showUpgradePlanSheet], local [StoreSettingsCard]
/// toggles, outlet name editing, and About Kivo / replay intro actions.
class FreeSettingsView extends StatelessWidget {
  final String outletName;
  final AppSettingsRepository? settingsRepository;
  final bool? initialStockTrackingEnabled;
  final bool? initialModifiersEnabled;
  final bool? initialKdsModeEnabled;
  final bool? initialBuffetPrasmananEnabled;
  final VoidCallback? onStoreSettingsChanged;
  final ValueChanged<bool>? onKdsModeChanged;
  final ValueChanged<bool>? onBuffetPrasmananChanged;
  final ValueChanged<String>? onOutletNameChanged;
  final VoidCallback? onReplayOnboarding;

  const FreeSettingsView({
    super.key,
    required this.outletName,
    this.settingsRepository,
    this.initialStockTrackingEnabled,
    this.initialModifiersEnabled,
    this.initialKdsModeEnabled,
    this.initialBuffetPrasmananEnabled,
    this.onStoreSettingsChanged,
    this.onKdsModeChanged,
    this.onBuffetPrasmananChanged,
    this.onOutletNameChanged,
    this.onReplayOnboarding,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedOutlet = outletName.trim().isNotEmpty
        ? outletName.trim()
        : AppSettingsRepository.defaultOutletName;

    return SingleChildScrollView(
      key: const PageStorageKey('settings_view_scroll'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildOutletHeader(resolvedOutlet),
          const SizedBox(height: AppSpacing.lg),
          _buildSectionHeader('PORTAL & PAKET KIVO'),
          _buildPortalAndPlanCard(context),
          const SizedBox(height: AppSpacing.lg),
          _buildSectionHeader('FITUR UPGRADE'),
          _buildLockedFeaturesCard(context),
          const SizedBox(height: AppSpacing.lg),
          _buildSectionHeader('PENGATURAN TOKO'),
          StoreSettingsCard(
            settingsRepository: settingsRepository,
            initialStockTrackingEnabled: initialStockTrackingEnabled,
            initialModifiersEnabled: initialModifiersEnabled,
            initialKdsModeEnabled: initialKdsModeEnabled,
            initialBuffetPrasmananEnabled: initialBuffetPrasmananEnabled,
            onSettingsChanged: onStoreSettingsChanged,
            onKdsModeChanged: onKdsModeChanged,
            onBuffetPrasmananChanged: onBuffetPrasmananChanged,
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildSectionHeader('OUTLET & APLIKASI'),
          _buildOutletAndAppCard(context, resolvedOutlet),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildOutletHeader(String resolvedOutlet) {
    return Container(
      key: const Key('settings-free-outlet-header'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E74FF), Color(0xFF0B5CFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Image.asset(
              'assets/images/kivo_icon.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resolvedOutlet,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Paket Free • Mode Offline (Tanpa Login)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildPortalAndPlanCard(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildInfoNavRow(
            context,
            rowKey: const Key('settings-login-portal'),
            icon: Icons.login_rounded,
            title: 'Login Portal Kivo',
            subtitle: 'Masuk akun untuk sinkronisasi & portal web (Preview UI)',
            onTap: () => _showLoginPortalSheet(context),
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildInfoNavRow(
            context,
            rowKey: const Key('settings-plan-comparison'),
            icon: Icons.workspace_premium_outlined,
            title: 'Paket Kivo',
            subtitle: 'Paket aktif: Free • Lihat perbandingan Free, Pro Lite & Pro',
            onTap: () => _showPlanComparisonSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedFeaturesCard(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildLockedRow(
            context,
            rowKey: const Key('locked-feature-cloud-sync'),
            icon: Icons.sync_rounded,
            title: 'Sinkronisasi Cloud',
            requiredTier: PlanTier.proLite,
            description:
                'Sinkronkan data transaksi & produk antar perangkat secara otomatis dengan login opsional.',
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildLockedRow(
            context,
            rowKey: const Key('locked-feature-backup-restore'),
            icon: Icons.cloud_upload_outlined,
            title: 'Backup & Restore',
            requiredTier: PlanTier.proLite,
            description:
                'Simpan cadangan database toko Anda ke cloud agar aman saat ganti perangkat.',
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildLockedRow(
            context,
            rowKey: const Key('locked-feature-pin-lock'),
            icon: Icons.lock_outline_rounded,
            title: 'Kunci PIN / Password',
            requiredTier: PlanTier.proLite,
            description:
                'Lindungi akses kasir dan rekap keuangan dengan PIN atau password opsional.',
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildLockedRow(
            context,
            rowKey: const Key('locked-feature-omnichannel-pro'),
            icon: Icons.chat_bubble_outline_rounded,
            title: 'WA Bot & Web Order',
            requiredTier: PlanTier.pro,
            description:
                'Terima pesanan otomatis via WhatsApp Bot (Hermes/GOWA), Web Customer, dan Midtrans.',
          ),
        ],
      ),
    );
  }

  Widget _buildLockedRow(
    BuildContext context, {
    required Key rowKey,
    required IconData icon,
    required String title,
    required PlanTier requiredTier,
    required String description,
  }) {
    return InkWell(
      key: rowKey,
      onTap: () => showUpgradePlanSheet(
        context,
        title: title,
        requiredTier: requiredTier,
        description: description,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _buildIconBox(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            LockedFeatureBadge(requiredTier: requiredTier),
          ],
        ),
      ),
    );
  }

  Widget _buildOutletAndAppCard(BuildContext context, String resolvedOutlet) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            key: const Key('settings-edit-outlet-name'),
            onTap: () => _showEditOutletNameDialog(context, resolvedOutlet),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  _buildIconBox(Icons.storefront_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ubah Nama Toko',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          resolvedOutlet,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          InkWell(
            key: const Key('settings-about-kivo'),
            onTap: () => _showAboutKivoDialog(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  _buildIconBox(Icons.info_outline_rounded),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tentang Kivo & Replay Intro',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Versi 1.0 • Paket Free (Offline)',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildInfoNavRow(
            context,
            rowKey: const Key('settings-quick-guide'),
            icon: Icons.route_rounded,
            title: 'Panduan Cepat (Step-by-Step)',
            subtitle: 'Alur Beranda, Produk, Kasir & Mode F&B',
            onTap: () => KivoGuideSheet.show(context),
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildInfoNavRow(
            context,
            rowKey: const Key('settings-help-faq'),
            icon: Icons.help_outline_rounded,
            title: 'Pusat Bantuan & FAQ',
            subtitle: 'Panduan penggunaan kasir, stok & paket',
            onTap: () => _showInfoDocumentDialog(
              context,
              title: 'Pusat Bantuan & FAQ',
              sections: const [
                (
                  'Bagaimana cara menambah produk & stok?',
                  'Buka menu Produk, tekan tombol + di kanan atas, lalu isi nama produk, harga, dan stok awal. Stok akan berkurang otomatis setiap transaksi selesai (jika Lacak Stok aktif).'
                ),
                (
                  'Metode pembayaran apa saja yang tersedia di Paket Free?',
                  'Paket Free mendukung Tunai (dengan hitung kembalian otomatis) dan QRIS Statis / Transfer Manual secara 100% offline tanpa koneksi server.'
                ),
                (
                  'Bagaimana cara mengaktifkan varian, topping, atau mode F&B?',
                  'Aktifkan toggle "Aktifkan Varian & Topping (Mode F&B)" atau "Aktifkan Dapur (KDS)" pada bagian Pengaturan Toko di halaman ini.'
                ),
                (
                  'Bagaimana cara upgrade ke Pro Lite atau Pro?',
                  'Ketuk fitur berlabel Pro Lite (Sync Cloud, Backup, Kunci PIN) atau Pro (WA Bot & Web Order) untuk melihat detail fitur dan opsi peningkatan paket.'
                ),
              ],
            ),
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildInfoNavRow(
            context,
            rowKey: const Key('settings-privacy-policy'),
            icon: Icons.privacy_tip_outlined,
            title: 'Kebijakan Privasi',
            subtitle: 'Kedaulatan data lokal & perlindungan UU PDP',
            onTap: () => _showInfoDocumentDialog(
              context,
              title: 'Kebijakan Privasi Kivo',
              sections: const [
                (
                  '1. Penyimpanan Data Lokal (Paket Free)',
                  'Pada Paket Free, seluruh data toko, daftar produk, transaksi, dan rekap keuangan disimpan secara lokal di perangkat Anda (SQLite). Kivo tidak mengirim atau mengunggah data usaha Anda ke server mana pun.'
                ),
                (
                  '2. Penggunaan Data Saat Upgrade (Pro Lite / Pro)',
                  'Jika Anda memilih untuk menggunakan layanan Cloud Sync, Backup & Restore, atau WhatsApp Bot pada paket berbayar, data akan disinkronkan secara terenkripsi hanya atas persetujuan Anda.'
                ),
                (
                  '3. Kepatuhan & Hak Pengguna',
                  'Kivo berkomitmen menjaga kerahasiaan data pelaku UMKM sesuai prinsip perlindungan data pribadi (UU PDP No. 27 Tahun 2022). Anda memiliki kendali penuh atas data toko di perangkat Anda.'
                ),
              ],
            ),
          ),
          const Divider(height: 1, indent: 64, color: AppColors.border),
          _buildInfoNavRow(
            context,
            rowKey: const Key('settings-terms-conditions'),
            icon: Icons.description_outlined,
            title: 'Syarat & Ketentuan',
            subtitle: 'Ketentuan layanan aplikasi Kivo.KasirPos',
            onTap: () => _showInfoDocumentDialog(
              context,
              title: 'Syarat & Ketentuan',
              sections: const [
                (
                  '1. Ruang Lingkup Layanan',
                  'Kivo.KasirPos menyediakan aplikasi kasir dan pembukuan usaha. Paket Free dapat digunakan gratis secara offline tanpa batas waktu.'
                ),
                (
                  '2. Tanggung Jawab Data & Perangkat',
                  'Pada mode offline (Paket Free), pencadangan perangkat menjadi tanggung jawab pengguna. Pelaku usaha bertanggung jawab atas keakuratan harga produk, stok, serta kewajiban perpajakan usahanya.'
                ),
                (
                  '3. Fitur Paket Berbayar',
                  'Fitur lanjutan seperti Sinkronisasi Cloud, Backup & Restore, Kunci PIN/Password, WhatsApp Bot, Web Order, serta sinkronisasi KDS real-time tersedia pada paket Pro Lite dan Pro sesuai ketentuan berlangganan.'
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoNavRow(
    BuildContext context, {
    required Key rowKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: rowKey,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _buildIconBox(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showInfoDocumentDialog(
    BuildContext context, {
    required String title,
    required List<(String, String)> sections,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.of(sheetContext).size.height * 0.78;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandNavy,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.textMuted,
                        tooltip: 'Tutup',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (heading, body) in sections) ...[
                            Text(
                              heading,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brandNavy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              body,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildIconBox(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.iceBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        color: AppColors.primary,
        size: 20,
      ),
    );
  }

  Future<void> _showEditOutletNameDialog(
    BuildContext context,
    String currentName,
  ) async {
    final savedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _EditOutletNameSheet(
        initialName: currentName,
      ),
    );

    if (savedName == null) return;
    final persisted = await (settingsRepository?.setOutletName(savedName) ??
        Future.value(savedName));
    onOutletNameChanged?.call(persisted);
  }

  Future<void> _showAboutKivoDialog(BuildContext context) async {
    final rootNavigator = Navigator.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.iceBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Image.asset(
                      'assets/images/kivo_icon.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Tentang Kivo.KasirPos',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brandNavy,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textMuted,
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Kivo.KasirPos v1.0 (Paket Free • Mode Offline).\n\n'
                'Semua data produk, stok, transaksi kasir, dan laporan keuangan '
                'tersimpan lokal di perangkat Anda tanpa memerlukan koneksi internet '
                'atau login.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (onReplayOnboarding != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('replay-onboarding-button'),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          if (rootNavigator.canPop()) {
                            rootNavigator.pop();
                          }
                          onReplayOnboarding?.call();
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Putar Ulang Intro'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Tutup'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLoginPortalSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.iceBlue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.asset(
                        'assets/images/kivo_icon.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Login Portal Kivo',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandNavy,
                            ),
                          ),
                          Text(
                            'Tampilan Portal Akun (Preview UI)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                      color: AppColors.textMuted,
                      tooltip: 'Tutup',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.iceBlue,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Paket Free berjalan 100% offline tanpa login. Login Portal akan aktif saat Anda menghubungkan akun Pro Lite / Pro untuk sinkronisasi cloud.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.brandNavy,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const TextField(
                  key: Key('portal-login-email-input'),
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Portal',
                    hintText: 'pemilik@tokoanda.com',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const TextField(
                  key: Key('portal-login-password-input'),
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Kata Sandi',
                    hintText: 'Masukkan kata sandi',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  key: const Key('portal-login-submit-button'),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Preview UI: Login Portal aktif pada paket Pro Lite / Pro.',
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Masuk ke Portal'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showPlanComparisonSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.of(sheetContext).size.height * 0.82;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Paket Kivo.KasirPos',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandNavy,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.textMuted,
                        tooltip: 'Tutup',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _buildPlanTierCard(
                            title: 'Free',
                            badge: 'Paket Aktif',
                            badgeColor: AppColors.primary,
                            badgeBg: AppColors.iceBlue,
                            features: const [
                              '100% Offline di perangkat (tanpa login)',
                              'Kasir POS, Produk, Stok & Varian F&B',
                              'Dapur (KDS) opsional bisa aktif/nonaktif',
                              'Laporan penjualan & rekap keuangan lokal',
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildPlanTierCard(
                            title: 'Pro Lite',
                            badge: 'Cloud & Keamanan',
                            badgeColor: AppColors.accentGreenDeep,
                            badgeBg: AppColors.accentGreenBg,
                            features: const [
                              'Semua fitur Paket Free',
                              'Login Portal & Sinkronisasi Cloud',
                              'Backup & Restore database otomatis',
                              'Kunci PIN / Password per kasir',
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildPlanTierCard(
                            title: 'Pro',
                            badge: 'Omnichannel',
                            badgeColor: const Color(0xFFB45309),
                            badgeBg: const Color(0xFFFEF3C7),
                            features: const [
                              'Semua fitur Paket Pro Lite',
                              'WhatsApp Bot Otomatis (GOWA & Hermes)',
                              'Web Customer Order & QRIS Midtrans',
                              'Sinkronisasi Dapur KDS real-time',
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlanTierCard({
    required String title,
    required String badge,
    required Color badgeColor,
    required Color badgeBg,
    required List<String> features,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brandNavy,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in features)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_rounded, size: 15, color: badgeColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _EditOutletNameSheet extends StatefulWidget {
  final String initialName;

  const _EditOutletNameSheet({required this.initialName});

  @override
  State<_EditOutletNameSheet> createState() => _EditOutletNameSheetState();
}

class _EditOutletNameSheetState extends State<_EditOutletNameSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ubah Nama Toko',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brandNavy,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.textMuted,
                  tooltip: 'Batal',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('edit-outlet-name-input'),
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Toko / Outlet',
                hintText: 'Contoh: Toko Kita',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('save-outlet-name-button'),
                    onPressed: () {
                      final raw = _controller.text.trim();
                      final resolved = raw.isEmpty
                          ? AppSettingsRepository.defaultOutletName
                          : raw;
                      Navigator.of(context).pop(resolved);
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Simpan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
