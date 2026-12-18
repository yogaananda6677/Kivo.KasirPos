import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Clean Kivo-styled onboarding step requesting Camera, Storage/Gallery, and
/// Notification permissions before Store Setup.
class PermissionOnboardingScreen extends StatefulWidget {
  final VoidCallback onContinue;
  final VoidCallback? onBack;
  final Future<void> Function()? onRequestPermissions;

  const PermissionOnboardingScreen({
    super.key,
    required this.onContinue,
    this.onBack,
    this.onRequestPermissions,
  });

  @override
  State<PermissionOnboardingScreen> createState() =>
      _PermissionOnboardingScreenState();
}

class _PermissionOnboardingScreenState
    extends State<PermissionOnboardingScreen> {
  bool _isRequesting = false;

  Future<void> _handleAllowAll() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);
    try {
      if (widget.onRequestPermissions != null) {
        await widget.onRequestPermissions!();
      } else {
        await [
          Permission.camera,
          Permission.notification,
          Permission.photos,
          Permission.storage,
        ].request();
      }
    } catch (_) {
      // Gracefully continue on unsupported/test platforms without platform channels.
    } finally {
      if (mounted) {
        setState(() => _isRequesting = false);
        widget.onContinue();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.lg * 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'assets/images/logo_transparent.png',
                              width: 38,
                              height: 38,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 10),
                            Image.asset(
                              'assets/images/kivo_wordmark.png',
                              height: 24,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Izin Akses Aplikasi',
                          textAlign: TextAlign.center,
                          style: AppTypography.headline.copyWith(
                            color: AppColors.brandNavy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Aktifkan izin berikut agar fitur foto produk, bukti QRIS, dan peringatan stok berjalan lancar.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Column(
                      children: const [
                        _PermissionItemCard(
                          icon: Icons.camera_alt_rounded,
                          title: 'Kamera',
                          description:
                              'Mengambil foto bukti transfer/QRIS pelanggan dan foto produk langsung dari kamera.',
                        ),
                        SizedBox(height: 12),
                        _PermissionItemCard(
                          icon: Icons.photo_library_rounded,
                          title: 'Penyimpanan & Galeri',
                          description:
                              'Menyimpan foto bukti transaksi dan memilih gambar produk dari galeri perangkat.',
                        ),
                        SizedBox(height: 12),
                        _PermissionItemCard(
                          icon: Icons.notifications_active_rounded,
                          title: 'Notifikasi',
                          description:
                              'Memberi tahu pesanan masuk dapur (KDS) dan peringatan saat stok produk menipis.',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            key: const Key('permission-allow-button'),
                            onPressed: _isRequesting ? null : _handleAllowAll,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: _isRequesting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.verified_user_rounded),
                            label: const Text(
                              'Izinkan Akses & Lanjutkan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 46,
                          child: TextButton(
                            key: const Key('permission-skip-button'),
                            onPressed: _isRequesting ? null : widget.onContinue,
                            child: const Text(
                              'Lewati untuk Sekarang',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        if (widget.onBack != null)
                          TextButton(
                            onPressed: _isRequesting ? null : widget.onBack,
                            child: const Text(
                              'Kembali',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PermissionItemCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _PermissionItemCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.iceBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textSecondary,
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
