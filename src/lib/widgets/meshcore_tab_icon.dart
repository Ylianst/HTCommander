import 'package:flutter/material.dart';

/// Blue highlights and shading clipped to the original hub glyph.
class MeshCoreTabIcon extends StatelessWidget {
  const MeshCoreTabIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFCEEEFF),
          Color(0xFF78C5FA),
          Color(0xFF358DD8),
          Color(0xFF174B91),
          Color(0xFF438BCD),
        ],
        stops: [0, 0.25, 0.5, 0.8, 1],
      ).createShader(bounds),
      child: const Icon(Icons.hub, size: 32, color: Colors.white),
    );
  }
}
