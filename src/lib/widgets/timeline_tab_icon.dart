import 'package:flutter/material.dart';

/// Timeline navigation icon tinted with the Comms, APRS and MeshCore colors.
class TimelineTabIcon extends StatelessWidget {
  const TimelineTabIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF42A5F5), Color(0xFFFFA726), Color(0xFFAB47BC)],
      ).createShader(bounds),
      child: const Icon(Icons.view_timeline, size: 32, color: Colors.white),
    );
  }
}
