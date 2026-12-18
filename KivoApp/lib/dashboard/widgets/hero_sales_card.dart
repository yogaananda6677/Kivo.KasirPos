import 'package:flutter/material.dart';

import '../../core/utils/currency_formatter.dart';

/// Hero Blue Gradient KPI Card for Beranda Dashboard matching `design/index.html`.
class HeroSalesCard extends StatelessWidget {
  const HeroSalesCard({
    super.key,
    required this.totalRevenue,
    this.trendPercent = 12,
    this.sparklinePoints = const [0.14, 0.42, 0.36, 0.68, 0.62, 0.88],
    this.onTap,
  });

  final int totalRevenue;
  final int trendPercent;
  final List<double> sparklinePoints;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isPositive = trendPercent >= 0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1E74FF),
                Color(0xFF0B5CFF),
                Color(0xFF0744C8),
              ],
              stops: [0.0, 0.56, 1.0],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x380B5CFF),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Total Penjualan Hari Ini',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.92),
                        letterSpacing: 0.05,
                      ),
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.bar_chart_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                CurrencyFormatter.formatRupiah(totalRevenue),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                  height: 1.15,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPositive
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          size: 15,
                          color: isPositive
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFFFCA5A5),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${trendPercent.abs()}%',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 108,
                    height: 42,
                    child: CustomPaint(
                      key: const Key('hero-sparkline-paint'),
                      painter: _SparklinePainter(points: sparklinePoints),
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

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.points});

  final List<double> points;

  @override
  void paint(Canvas canvas, Size size) {
    final safePoints = points.length >= 2
        ? points
        : const [0.14, 0.42, 0.36, 0.68, 0.62, 0.88];

    const double padX = 4.0;
    const double padTop = 6.0;
    const double padBottom = 4.0;
    final double usableWidth = size.width - (padX * 2);
    final double usableHeight = size.height - padTop - padBottom;

    final List<Offset> coords = [];
    for (int i = 0; i < safePoints.length; i++) {
      final double t = i / (safePoints.length - 1);
      final double clamped = safePoints[i].clamp(0.0, 1.0);
      final double x = padX + (t * usableWidth);
      final double y = padTop + ((1.0 - clamped) * usableHeight);
      coords.add(Offset(x, y));
    }

    final Path linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final Offset current = coords[i];
      final Offset next = coords[i + 1];
      final double midX = (current.dx + next.dx) / 2;
      linePath.cubicTo(midX, current.dy, midX, next.dy, next.dx, next.dy);
    }

    final Path areaPath = Path.from(linePath)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();

    final Paint areaPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x6193C5FD),
          Color(0x0093C5FD),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(areaPath, areaPaint);

    final Paint strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(linePath, strokePaint);

    // Glowing terminal dot.
    final Offset last = coords.last;
    final Paint glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(last, 5, glowPaint);

    final Paint dotPaint = Paint()..color = Colors.white;
    canvas.drawCircle(last, 3.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    if (oldDelegate.points.length != points.length) return true;
    for (int i = 0; i < points.length; i++) {
      if (oldDelegate.points[i] != points[i]) return true;
    }
    return false;
  }
}
