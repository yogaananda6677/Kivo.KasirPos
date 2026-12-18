import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_button.dart';

/// Interactive step-by-step guide bottom sheet for Kivo.KasirPos (`Free` plan).
class KivoGuideSheet extends StatefulWidget {
  const KivoGuideSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const KivoGuideSheet(),
    );
  }

  @override
  State<KivoGuideSheet> createState() => _KivoGuideSheetState();
}

class _KivoGuideSheetState extends State<KivoGuideSheet> {
  int _stepIndex = 0;

  static const _steps = [
    (
      title: '1. Beranda — Ringkasan & Pintasan Cepat',
      icon: Icons.home_rounded,
      summary:
          'Pantau Total Penjualan Hari Ini dan Aktivitas Terbaru langsung dari Beranda.',
      bullets: [
        'Gunakan menu cepat 4 kolom (Kasir, Transaksi, Produk, Laporan, Stok, Pengeluaran) untuk berpindah fitur.',
        'Fitur berlabel Pro atau Pro Lite dapat diketuk untuk melihat detail paket.',
      ],
    ),
    (
      title: '2. Produk & Stok',
      icon: Icons.inventory_2_rounded,
      summary:
          'Kelola daftar menu/barang beserta harga dan stok di pintasan Produk pada Beranda.',
      bullets: [
        'Ketuk tombol + di kanan atas untuk menambah produk baru.',
        'Ketuk ikon titik tiga (⋮) pada produk untuk edit harga, atur stok, atau nonaktifkan produk.',
      ],
    ),
    (
      title: '3. Kasir & Transaksi',
      icon: Icons.point_of_sale_rounded,
      summary:
          'Buka tab Kasir di menu bawah untuk melayani pelanggan dengan cepat.',
      bullets: [
        'Ketuk produk untuk menambahkan ke keranjang; bar ringkas di bawah akan muncul otomatis.',
        'Ketuk "Keranjang" untuk ubah jumlah atau ketuk "Bayar" untuk memilih Tunai / QRIS Statis.',
        'Semua riwayat dan struk tersimpan di tab Transaksi secara offline.',
      ],
    ),
    (
      title: '4. Profil & Pengaturan Mode F&B',
      icon: Icons.tune_rounded,
      summary:
          'Buka tab Profil di kanan bawah untuk menyesuaikan fitur sesuai jenis usaha Anda.',
      bullets: [
        'Aktifkan "Lacak Stok Produk" agar stok otomatis berkurang saat transaksi selesai.',
        'Aktifkan "Varian & Topping (Mode F&B)" jika usaha Anda (martabak, kopi, kue, dll.) membutuhkan opsi rasa/topping.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final step = _steps[_stepIndex];
    final isFirst = _stepIndex == 0;
    final isLast = _stepIndex == _steps.length - 1;

    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SingleChildScrollView(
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
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.iceBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(step.icon, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Panduan Langkah ${_stepIndex + 1} dari ${_steps.length}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          step.title,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brandNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Tutup panduan',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < _steps.length; i++) ...[
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= _stepIndex
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    if (i < _steps.length - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Text(
                step.summary,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              for (final bullet in step.bullets) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          bullet,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  if (!isFirst) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _stepIndex -= 1),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Sebelumnya'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: isLast ? 'Selesai & Mulai' : 'Lanjut',
                      icon: isLast
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      isFullWidth: true,
                      onPressed: () {
                        if (isLast) {
                          Navigator.of(context).pop();
                        } else {
                          setState(() => _stepIndex += 1);
                        }
                      },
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
}
