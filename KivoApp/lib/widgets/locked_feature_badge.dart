import 'package:flutter/material.dart';

import '../core/plan_entitlement.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_button.dart';

/// Pill badge indicating a feature requires upgrading to [requiredTier].
class LockedFeatureBadge extends StatelessWidget {
  const LockedFeatureBadge({
    super.key,
    required this.requiredTier,
  });

  final PlanTier requiredTier;

  @override
  Widget build(BuildContext context) {
    final (Color bgColor, Color fgColor) = switch (requiredTier) {
      PlanTier.proLite => (AppColors.accentGreenBg, AppColors.accentGreenDeep),
      PlanTier.pro => (AppColors.amberBg, AppColors.amberDeep),
      PlanTier.proMax => (AppColors.iceBlue, AppColors.primary),
      PlanTier.free => (AppColors.surfaceVariant, AppColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 12,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            requiredTier.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: fgColor,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows an informational bottom sheet explaining the [requiredTier] feature.
Future<void> showUpgradePlanSheet(
  BuildContext context, {
  required String title,
  required PlanTier requiredTier,
  required String description,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Fitur Paket ${requiredTier.label}',
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.brandNavy,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LockedFeatureBadge(requiredTier: requiredTier),
                  Text(
                    title,
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.brandNavy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                description,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Mengerti (Tetap di Paket Free)',
                isFullWidth: true,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}
