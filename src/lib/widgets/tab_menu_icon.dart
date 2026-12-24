// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:flutter/material.dart';

class TabMenuIcon extends StatelessWidget {
  const TabMenuIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Image.asset(
        'assets/images/MenuIcon.png',
        width: 24,
        height: 24,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        colorBlendMode: BlendMode.srcIn,
        errorBuilder: (_, _, _) => const Icon(Icons.menu, size: 24),
      ),
    );
  }
}
