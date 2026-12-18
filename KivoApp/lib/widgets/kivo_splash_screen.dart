import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Reusable Kivo Splash & Brand screen matching `design/index.html`.
/// Displays the Kivo POS icon, wordmark, and tagline on a clean white-to-ice-blue
/// canvas with subtle soft-blue corner accents.
class KivoSplashScreen extends StatelessWidget {
  const KivoSplashScreen({
    super.key,
    this.showProgress = false,
    this.footer,
  });

  /// Whether to show a subtle loading indicator below the tagline.
  final bool showProgress;

  /// Optional footer widget (e.g., CTA button or version label).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.surface,
        ),
        child: Stack(
          children: [
            // Top-right soft-blue corner accent
            Positioned(
              top: -70,
              right: -70,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.06),
                  ),
                ),
              ),
            ),
            // Bottom-left soft-blue corner accent
            Positioned(
              bottom: -80,
              left: -60,
              child: IgnorePointer(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.05),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    const Spacer(),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/logo_transparent.png',
                            width: 104,
                            fit: BoxFit.contain,
                            semanticLabel: 'Ikon Kivo.KasirPos',
                          ),
                          const SizedBox(height: 14),
                          Image.asset(
                            'assets/images/kivo_wordmark.png',
                            height: 42,
                            fit: BoxFit.contain,
                            semanticLabel: 'Kivo',
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Business, made simple.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (showProgress) ...[
                            const SizedBox(height: 24),
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Spacer(),
                    ?footer,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
