import 'package:flutter/material.dart';

/// SDR navigation icon tinted with the waterfall's inferno-style palette.
class SdrTabIcon extends StatelessWidget {
  const SdrTabIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFCFFA4),
          Color(0xFFF9A52C),
          Color(0xFFE35933),
          Color(0xFFA52C60),
          Color(0xFF6A176E),
        ],
        stops: [0, 0.25, 0.5, 0.8, 1],
      ).createShader(bounds),
      child: const Icon(Icons.graphic_eq, size: 32, color: Colors.white),
    );
  }
}
