import 'package:flutter/material.dart';

/// Standard brand logo widget for Kivo.KasirPos.
class BrandLogo extends StatelessWidget {
  final double size;
  final BorderRadius? borderRadius;

  const BrandLogo({super.key, this.size = 32, this.borderRadius});

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      'assets/images/kivo_icon.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'Logo Kivo.KasirPos',
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }
}
