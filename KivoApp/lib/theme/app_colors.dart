import 'package:flutter/material.dart';

/// AppColors defines the centralized color palette for Kivo.KasirPos.
/// Built for high visual contrast and fast scanning in cashier and operational environments.
abstract final class AppColors {
  // Brand Primary & Accent (Kivo Electric Blue & Brand Navy)
  static const Color primary = Color(0xFF0B5CFF);
  static const Color primaryBright = Color(0xFF1366FF);
  static const Color primaryDark = Color(0xFF0744C8);
  static const Color primaryHover = Color(0xFF0744C8);
  static const Color brandNavy = Color(0xFF051336);
  static const Color primaryContainer = Color(0xFFEEF4FF);
  static const Color iceBlue = Color(0xFFEEF4FF);
  static const Color inputFill = Color(0xFFF3F6FA);
  static const Color onPrimary = Color(0xFFFFFFFF);

  static const Color secondary = Color(0xFF3B82F6);
  static const Color secondaryContainer = Color(0xFFEEF4FF);
  static const Color onSecondary = Color(0xFFFFFFFF);

  // Legacy Terracotta Warm Palette Tokens (mapped to Kivo Blue/Ice for migration compatibility)
  static const Color terracottaDark = Color(0xFF051336);
  static const Color terracotta = Color(0xFF0B5CFF);
  static const Color terracottaLight = Color(0xFFEEF4FF);
  static const Color terracottaSoft = Color(0xFFEEF4FF);
  static const Color terracottaBorder = Color(0xFFDBEAFE);
  static const Color terracottaGradientStart = Color(0xFF1366FF);
  static const Color terracottaGradientEnd = Color(0xFF0B5CFF);

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF6F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFF9FBFF);
  static const Color surfaceVariant = Color(0xFFF3F6FA);
  static const Color border = Color(0xFFE2E8F0);
  static const Color outlineVariant = Color(0xFFE2E8F0);
  static const Color borderFocus = Color(0xFF0B5CFF);
  static const Color creamBg = Color(0xFFF6F8FC);
  static const Color warmSurface = Color(0xFFF9FBFF);
  static const Color surfaceWarm = Color(0xFFF9FBFF);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color cardBorderSubtle = Color(0xFFE2E8F0);
  static const Color cardBorderAlt = Color(0xFFE2E8F0);

  // Typography & Slate Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color slate = Color(0xFF64748B);
  static const Color slateLight = Color(0xFF94A3B8);
  static const Color slateDark = Color(0xFF475569);
  static const Color neutralText = Color(0xFF64748B);
  static const Color neutralTextLight = Color(0xFF94A3B8);
  static const Color neutralTextMuted = Color(0xFF94A3B8);

  // Distinct Accent Semantics
  static const Color accentBlue = Color(0xFF0B5CFF);
  static const Color accentBlueBg = Color(0xFFEEF4FF);
  static const Color accentGreen = Color(0xFF16A34A);
  static const Color accentGreenDeep = Color(0xFF15803D);
  static const Color accentGreenBg = Color(0xFFDCFCE7);
  static const Color accentGreenBorder = Color(0xFFBBF7D0);
  static const Color accentRed = Color(0xFFEF4444);
  static const Color accentRedBg = Color(0xFFFEE2E2);
  static const Color accentRedBorder = Color(0xFFFECACA);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentAmberBg = Color(0xFFFEF3C7);

  // Modern Minimalist Palette Tokens
  static const Color slateBg = Color(0xFFF6F8FC);
  static const Color obsidianDark = Color(0xFF0F172A);
  static const Color obsidianLight = Color(0xFF334155);
  static const Color cardBorderModern = Color(0xFFE2E8F0);

  // Modern Vibrancy Accents
  static const Color emerald = Color(0xFF16A34A);
  static const Color emeraldLight = Color(0xFF34D399);
  static const Color emeraldDeep = Color(0xFF15803D);
  static const Color emeraldBg = Color(0xFFDCFCE7);
  static const Color emeraldBorder = Color(0xFFA7F3D0);

  static const Color indigo = Color(0xFF0B5CFF);
  static const Color indigoDeep = Color(0xFF0744C8);
  static const Color indigoBg = Color(0xFFEEF4FF);
  static const Color indigoBorder = Color(0xFFBFDBFE);

  static const Color coral = Color(0xFFEF4444);
  static const Color coralDeep = Color(0xFFDC2626);
  static const Color coralBg = Color(0xFFFEE2E2);
  static const Color coralBorder = Color(0xFFFECACA);

  static const Color amberModern = Color(0xFFF59E0B);
  static const Color amberDeep = Color(0xFFD97706);
  static const Color amberBg = Color(0xFFFEF3C7);
  static const Color amberBorder = Color(0xFFFDE68A);
  static const Color amberBgModern = Color(0xFFFEF3C7);
  static const Color amberBorderModern = Color(0xFFFDE68A);

  static const Color sky = Color(0xFF3B82F6);
  static const Color skyBg = Color(0xFFEEF4FF);
  static const Color skyBorder = Color(0xFFBFDBFE);

  // Semantic Feedback Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorBg = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0B5CFF);
  static const Color infoBg = Color(0xFFEEF4FF);

  // Order Status Colors
  static const Color statusPending = Color(0xFFB45309);
  static const Color statusPendingBg = Color(0xFFFEF3C7);

  static const Color statusAccepted = Color(0xFF1D4ED8);
  static const Color statusAcceptedBg = Color(0xFFDBEAFE);

  static const Color statusPreparing = Color(0xFF4338CA);
  static const Color statusPreparingBg = Color(0xFFE0E7FF);

  static const Color statusReady = Color(0xFF15803D);
  static const Color statusReadyBg = Color(0xFFDCFCE7);

  static const Color statusCompleted = Color(0xFF475569);
  static const Color statusCompletedBg = Color(0xFFF1F5F9);

  static const Color statusRejected = Color(0xFF9F1239);
  static const Color statusRejectedBg = Color(0xFFFFE4E6);

  static const Color statusCancelled = Color(0xFF6B7280);
  static const Color statusCancelledBg = Color(0xFFF3F4F6);

  // Payment Status Colors
  static const Color paymentUnpaid = Color(0xFFB45309);
  static const Color paymentUnpaidBg = Color(0xFFFEF3C7);

  static const Color paymentPaid = Color(0xFF15803D);
  static const Color paymentPaidBg = Color(0xFFDCFCE7);

  static const Color paymentFailed = Color(0xFFB91C1C);
  static const Color paymentFailedBg = Color(0xFFFEE2E2);

  static const Color paymentExpired = Color(0xFF6B7280);
  static const Color paymentExpiredBg = Color(0xFFF3F4F6);

  static const Color paymentRefunded = Color(0xFF0E7490);
  static const Color paymentRefundedBg = Color(0xFFCFFAFE);

  // Order Source Colors
  static const Color sourceCashier = Color(0xFFC2410C);
  static const Color sourceCashierBg = Color(0xFFFFEDD5);

  static const Color sourceWeb = Color(0xFF6D28D9);
  static const Color sourceWebBg = Color(0xFFEDE9FE);

  static const Color sourceWhatsApp = Color(0xFF047857);
  static const Color sourceWhatsAppBg = Color(0xFFD1FAE5);

  static const Color sourceGrabFood = Color(0xFF00B14F);
  static const Color sourceGrabFoodBg = Color(0xFFE8F8EE);

  static const Color sourceGoFood = Color(0xFFEE2737);
  static const Color sourceGoFoodBg = Color(0xFFFEECEE);

  static const Color sourceShopeeFood = Color(0xFFEE4D2D);
  static const Color sourceShopeeFoodBg = Color(0xFFFEF0ED);
}
