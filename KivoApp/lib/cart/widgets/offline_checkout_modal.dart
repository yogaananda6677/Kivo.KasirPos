import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/currency_formatter.dart';
import '../../data/local/transaction_local_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../controllers/cart_controller.dart';

/// Modal bottom sheet / dialog for offline `free`-plan checkout supporting
/// **Tunai (Cash)** with live change calculation and **QRIS Statis / Transfer Manual**.
class OfflineCheckoutModal extends StatefulWidget {
  final CartController cartController;
  final int defaultCustomerSequence;
  final Future<int>? customerSequenceFuture;
  final Future<LocalTransaction> Function({
    required String paymentMethod,
    required int paidIdr,
    String? customerName,
    String? note,
    String? paymentProofPath,
  }) onConfirmCheckout;

  const OfflineCheckoutModal({
    super.key,
    required this.cartController,
    this.defaultCustomerSequence = 1,
    this.customerSequenceFuture,
    required this.onConfirmCheckout,
  });

  /// Displays [OfflineCheckoutModal] responsively (dialog on tablet, bottom sheet on mobile).
  static Future<LocalTransaction?> show({
    required BuildContext context,
    required CartController cartController,
    int defaultCustomerSequence = 1,
    Future<int>? customerSequenceFuture,
    required Future<LocalTransaction> Function({
      required String paymentMethod,
      required int paidIdr,
      String? customerName,
      String? note,
      String? paymentProofPath,
    }) onConfirmCheckout,
  }) {
    final isTablet =
        MediaQuery.sizeOf(context).width >= AppSpacing.tabletBreakpoint;

    if (isTablet) {
      return showDialog<LocalTransaction>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: OfflineCheckoutModal(
                cartController: cartController,
                defaultCustomerSequence: defaultCustomerSequence,
                customerSequenceFuture: customerSequenceFuture,
                onConfirmCheckout: onConfirmCheckout,
              ),
            ),
          ),
        ),
      );
    }

    return showModalBottomSheet<LocalTransaction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: OfflineCheckoutModal(
            cartController: cartController,
            defaultCustomerSequence: defaultCustomerSequence,
            customerSequenceFuture: customerSequenceFuture,
            onConfirmCheckout: onConfirmCheckout,
          ),
        ),
      ),
    );
  }

  @override
  State<OfflineCheckoutModal> createState() => _OfflineCheckoutModalState();
}

class _OfflineCheckoutModalState extends State<OfflineCheckoutModal> {
  String _paymentMethod = OfflinePaymentMethod.cash;
  late final TextEditingController _cashController;
  late final TextEditingController _customerNameController;
  late final TextEditingController _noteController;
  int _cashReceived = 0;
  late int _customerSequence;
  String? _paymentProofPath;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _customerSequence = widget.defaultCustomerSequence;
    _cashReceived = widget.cartController.totalAmount;
    _cashController = TextEditingController(text: '$_cashReceived');
    _customerNameController = TextEditingController(
      text: widget.cartController.customerName,
    );
    _noteController = TextEditingController();
    widget.customerSequenceFuture?.then((seq) {
      if (mounted && seq > 0) {
        setState(() => _customerSequence = seq);
      }
    });
  }

  @override
  void dispose() {
    _cashController.dispose();
    _customerNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int get _totalAmount => widget.cartController.totalAmount;
  int get _changeAmount => max(0, _cashReceived - _totalAmount);
  bool get _isCash => _paymentMethod == OfflinePaymentMethod.cash;
  String get _defaultCustomerName => 'Customer $_customerSequence';
  bool get _canSubmit =>
      !_isSubmitting &&
      _totalAmount > 0 &&
      (!_isCash || _cashReceived >= _totalAmount);

  void _setCashAmount(int amount) {
    setState(() {
      _cashReceived = amount;
      _cashController.text = '$amount';
      _cashController.selection = TextSelection.collapsed(
        offset: _cashController.text.length,
      );
      _errorMessage = null;
    });
  }

  void _onCashChanged(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    setState(() {
      _cashReceived = int.tryParse(digits) ?? 0;
      _errorMessage = null;
    });
  }

  Future<void> _pickPaymentProof(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1280,
      );
      if (picked != null && mounted) {
        setState(() {
          _paymentProofPath = picked.path;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mengambil foto bukti: $e';
        });
      }
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final typedName = _customerNameController.text.trim();
    final effectiveCustomerName =
        typedName.isEmpty ? _defaultCustomerName : typedName;
    final typedNote = _noteController.text.trim();
    final effectiveNote = typedNote.isEmpty ? null : typedNote;

    try {
      final tx = await widget.onConfirmCheckout(
        paymentMethod: _paymentMethod,
        paidIdr: _isCash ? _cashReceived : _totalAmount,
        customerName: effectiveCustomerName,
        note: effectiveNote,
        paymentProofPath: _isCash ? null : _paymentProofPath,
      );
      if (mounted) {
        Navigator.of(context).pop(tx);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'Gagal menyimpan transaksi: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pembayaran Offline',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandNavy,
                  ),
                ),
              ),
              IconButton(
                key: const Key('close-offline-checkout-button'),
                onPressed: _isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Tutup',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.inputFill,
                  foregroundColor: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Total Tagihan Summary Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.iceBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'Total Tagihan',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyFormatter.formatRupiah(_totalAmount),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandNavy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Customer Name (Optional, defaults to Customer 1, 2, 3...) & Note
          TextField(
            key: const Key('checkout-customer-name-input'),
            controller: _customerNameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Nama Pelanggan (Opsional)',
              hintText: 'Default: $_defaultCustomerName',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.person_outline_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
              filled: true,
              fillColor: AppColors.inputFill,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('checkout-note-input'),
            controller: _noteController,
            maxLines: 2,
            minLines: 1,
            decoration: InputDecoration(
              labelText: 'Catatan Pesanan (Opsional)',
              hintText: 'Contoh: Tanpa es, pedas sedang...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.sticky_note_2_outlined,
                size: 20,
                color: AppColors.textSecondary,
              ),
              filled: true,
              fillColor: AppColors.inputFill,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Payment Method Options
          _PaymentOptionTile(
            key: const Key('payment-option-cash'),
            icon: Icons.payments_outlined,
            label: 'Tunai (Cash)',
            selected: _paymentMethod == OfflinePaymentMethod.cash,
            onTap: () => setState(() {
              _paymentMethod = OfflinePaymentMethod.cash;
              _errorMessage = null;
            }),
          ),
          const SizedBox(height: 8),
          _PaymentOptionTile(
            key: const Key('payment-option-static-qris'),
            icon: Icons.qr_code_2_rounded,
            label: 'QRIS Statis / Transfer Manual',
            selected: _paymentMethod == OfflinePaymentMethod.staticQris,
            onTap: () => setState(() {
              _paymentMethod = OfflinePaymentMethod.staticQris;
              _errorMessage = null;
            }),
          ),
          const SizedBox(height: 14),

          if (_isCash) ...[
            const Text(
              'Uang Diterima',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('checkout-cash-input'),
              controller: _cashController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: _onCashChanged,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.brandNavy,
              ),
              decoration: InputDecoration(
                prefixText: 'Rp ',
                filled: true,
                fillColor: AppColors.inputFill,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _QuickCashChip(
                  key: const Key('quick-cash-exact'),
                  label: 'Uang Pas',
                  selected: _cashReceived == _totalAmount,
                  onTap: () => _setCashAmount(_totalAmount),
                ),
                _QuickCashChip(
                  key: const Key('quick-cash-50000'),
                  label: 'Rp50.000',
                  selected: _cashReceived == 50000,
                  onTap: () => _setCashAmount(50000),
                ),
                _QuickCashChip(
                  key: const Key('quick-cash-100000'),
                  label: 'Rp100.000',
                  selected: _cashReceived == 100000,
                  onTap: () => _setCashAmount(100000),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'Kembalian',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyFormatter.formatRupiah(_changeAmount),
                  key: const Key('checkout-change-amount'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
            if (_cashReceived < _totalAmount) ...[
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.error,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Uang diterima kurang dari total tagihan.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ] else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.iceBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pastikan pelanggan sudah menunjukkan bukti transfer atau hasil scan QRIS statis toko sebelum konfirmasi.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: AppColors.brandNavy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Bukti Transfer / QRIS (Opsional)',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            if (_paymentProofPath != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_paymentProofPath!),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 100,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.inputFill,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text('Foto bukti tersimpan'),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: AppColors.brandNavy.withValues(alpha: 0.78),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _paymentProofPath = null),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('qris-proof-camera-button'),
                    onPressed: _isSubmitting
                        ? null
                        : () => _pickPaymentProof(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(
                      _paymentProofPath == null ? 'Kamera' : 'Foto Ulang',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('qris-proof-gallery-button'),
                    onPressed: _isSubmitting
                        ? null
                        : () => _pickPaymentProof(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: const Text(
                      'Galeri',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brandNavy,
                      side: const BorderSide(color: AppColors.border),
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Confirm button
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              key: const Key('confirm-offline-checkout-button'),
              onPressed: _canSubmit ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.border,
                disabledForegroundColor: AppColors.textMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 20),
              label: Text(
                _isSubmitting ? 'Menyimpan...' : 'Selesaikan Transaksi',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOptionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.iceBlue : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? AppColors.primary : AppColors.brandNavy,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.primary : AppColors.brandNavy,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickCashChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _QuickCashChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: selected ? AppColors.primary : AppColors.brandNavy,
        ),
      ),
      backgroundColor: selected ? AppColors.iceBlue : AppColors.inputFill,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onPressed: onTap,
    );
  }
}

/// Success dialog shown after completing an offline `free`-plan checkout.
class OfflineCheckoutSuccessDialog extends StatelessWidget {
  final LocalTransaction transaction;
  final VoidCallback? onViewHistory;

  const OfflineCheckoutSuccessDialog({
    super.key,
    required this.transaction,
    this.onViewHistory,
  });

  static Future<void> show({
    required BuildContext context,
    required LocalTransaction transaction,
    VoidCallback? onViewHistory,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: OfflineCheckoutSuccessDialog(
            transaction: transaction,
            onViewHistory: onViewHistory,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCash = transaction.paymentMethod == OfflinePaymentMethod.cash;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 32,
                color: AppColors.success,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Transaksi Berhasil',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.brandNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Struk ${transaction.localOrderNo} tersimpan di riwayat transaksi.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _ReceiptRow(
                  label: 'Metode',
                  value: transaction.paymentMethodLabel,
                ),
                const SizedBox(height: 6),
                _ReceiptRow(
                  label: 'Total Bayar',
                  value: CurrencyFormatter.formatRupiah(transaction.totalIdr),
                ),
                if (isCash) ...[
                  const SizedBox(height: 6),
                  _ReceiptRow(
                    label: 'Kembalian',
                    value: CurrencyFormatter.formatRupiah(
                      transaction.changeIdr,
                    ),
                    valueColor: AppColors.success,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 46,
            child: ElevatedButton(
              key: const Key('offline-success-done-button'),
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Selesai',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (onViewHistory != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onViewHistory!();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brandNavy,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Lihat Riwayat Transaksi',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.brandNavy,
          ),
        ),
      ],
    );
  }
}
