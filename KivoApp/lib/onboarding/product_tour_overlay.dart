import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Descriptor for a single step in [ProductTourOverlay].
class ProductTourStep {
  final GlobalKey targetKey;
  final int? segmentIndex;
  final int? segmentCount;
  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;

  const ProductTourStep({
    required this.targetKey,
    this.segmentIndex,
    this.segmentCount,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel = 'Lanjut',
  });
}

/// Interactive coach-mark / spotlight walkthrough overlay modeled after classic
/// product-tour callouts: dark translucent backdrop, spotlight cutout around the
/// target widget, and a pointer-arrow callout card with step counter & actions.
class ProductTourOverlay extends StatefulWidget {
  final List<ProductTourStep> steps;
  final VoidCallback onComplete;
  final VoidCallback onSkip;

  const ProductTourOverlay({
    super.key,
    required this.steps,
    required this.onComplete,
    required this.onSkip,
  });

  @override
  State<ProductTourOverlay> createState() => _ProductTourOverlayState();
}

class _ProductTourOverlayState extends State<ProductTourOverlay> {
  int _currentIndex = 0;

  Rect? _resolveTargetRect(ProductTourStep step) {
    final ctx = step.targetKey.currentContext;
    if (ctx == null) return null;
    final renderObj = ctx.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return null;
    final overlayBox = context.findRenderObject();
    if (overlayBox is! RenderBox) return null;
    final topLeft = renderObj.localToGlobal(Offset.zero, ancestor: overlayBox);
    final baseRect = topLeft & renderObj.size;
    final idx = step.segmentIndex;
    final count = step.segmentCount;
    if (idx != null && count != null && count > 0) {
      final segWidth = baseRect.width / count;
      return Rect.fromLTWH(
        baseRect.left + idx * segWidth + 8,
        baseRect.top + 6,
        (segWidth - 16).clamp(24.0, baseRect.width),
        (baseRect.height - 12).clamp(24.0, baseRect.height),
      );
    }
    return baseRect;
  }

  void _next() {
    if (_currentIndex + 1 < widget.steps.length) {
      setState(() => _currentIndex++);
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();
    final step = widget.steps[_currentIndex];
    final screenSize = MediaQuery.sizeOf(context);
    final rawRect = _resolveTargetRect(step);
    final spotlightRect = rawRect?.inflate(6);

    const double cardWidth = 296;
    const double arrowHeight = 10;

    // Decide whether the callout sits above or below the spotlight.
    final bool placeAbove;
    final double cardTop;
    final double cardLeft;
    final double arrowCenterX;

    if (spotlightRect != null) {
      final spaceBelow = screenSize.height - spotlightRect.bottom;
      final spaceAbove = spotlightRect.top;
      placeAbove = spaceBelow < 230 && spaceAbove > spaceBelow;
      final clampedLeft = (spotlightRect.center.dx - cardWidth / 2).clamp(
        16.0,
        (screenSize.width - cardWidth - 16.0).clamp(16.0, double.infinity),
      );
      cardLeft = clampedLeft;
      arrowCenterX = (spotlightRect.center.dx - cardLeft).clamp(
        24.0,
        cardWidth - 24.0,
      );
      if (placeAbove) {
        cardTop = (spotlightRect.top - arrowHeight - 210).clamp(
          48.0,
          screenSize.height - 230.0,
        );
      } else {
        cardTop = (spotlightRect.bottom + arrowHeight).clamp(
          48.0,
          screenSize.height - 230.0,
        );
      }
    } else {
      placeAbove = false;
      cardLeft = ((screenSize.width - cardWidth) / 2).clamp(16.0, double.infinity);
      cardTop = (screenSize.height * 0.28).clamp(48.0, screenSize.height - 240.0);
      arrowCenterX = cardWidth / 2;
    }

    final isLast = _currentIndex == widget.steps.length - 1;

    return Material(
      key: const Key('product-tour-overlay'),
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Dark translucent backdrop with spotlight cutout
          Positioned.fill(
            child: GestureDetector(
              onTap: () {}, // Absorb background taps during walkthrough
              child: CustomPaint(
                painter: _SpotlightBackdropPainter(
                  spotlightRect: spotlightRect,
                ),
              ),
            ),
          ),

          // Callout card with pointer triangle
          Positioned(
            left: cardLeft,
            top: cardTop,
            width: cardWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (spotlightRect != null && !placeAbove)
                  Padding(
                    padding: EdgeInsets.only(left: arrowCenterX - 9),
                    child: const CustomPaint(
                      size: Size(18, arrowHeight),
                      painter: _TrianglePointerPainter(
                        color: AppColors.primary,
                        pointingUp: true,
                      ),
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Colored top section matching reference callout style
                      Container(
                        width: double.infinity,
                        color: AppColors.primary,
                        padding: const EdgeInsets.fromLTRB(16, 12, 10, 16),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${_currentIndex + 1} / ${widget.steps.length}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  key: const Key('product-tour-close'),
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 28,
                                    minHeight: 28,
                                  ),
                                  onPressed: widget.onSkip,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  tooltip: 'Lewati tur',
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.18),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Icon(
                                step.icon,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              step.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.description,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Crisp white footer with CTA button
                      Container(
                        width: double.infinity,
                        color: AppColors.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              key: const Key('product-tour-skip'),
                              onPressed: widget.onSkip,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              child: const Text(
                                'Lewati',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            FilledButton(
                              key: const Key('product-tour-next'),
                              onPressed: _next,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                isLast ? 'Selesai!' : step.actionLabel,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (spotlightRect != null && placeAbove)
                  Padding(
                    padding: EdgeInsets.only(left: arrowCenterX - 9),
                    child: const CustomPaint(
                      size: Size(18, arrowHeight),
                      painter: _TrianglePointerPainter(
                        color: AppColors.surface,
                        pointingUp: false,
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

class _SpotlightBackdropPainter extends CustomPainter {
  final Rect? spotlightRect;

  const _SpotlightBackdropPainter({required this.spotlightRect});

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.68);

    if (spotlightRect == null) {
      canvas.drawPath(fullPath, paint);
      return;
    }

    final cutoutRRect = RRect.fromRectAndRadius(
      spotlightRect!,
      const Radius.circular(14),
    );
    final cutoutPath = Path()..addRRect(cutoutRRect);
    final combined = Path.combine(
      PathOperation.difference,
      fullPath,
      cutoutPath,
    );
    canvas.drawPath(combined, paint);

    // Subtle highlight ring around spotlighted target
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(cutoutRRect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightBackdropPainter oldDelegate) {
    return oldDelegate.spotlightRect != spotlightRect;
  }
}

class _TrianglePointerPainter extends CustomPainter {
  final Color color;
  final bool pointingUp;

  const _TrianglePointerPainter({
    required this.color,
    required this.pointingUp,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    if (pointingUp) {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0)
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TrianglePointerPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.pointingUp != pointingUp;
  }
}
