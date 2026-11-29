import 'package:flutter/material.dart';

import '../aprs/find.dart';
import '../dialogs/aprs_location_dialog.dart';
import '../l10n/app_localizations.dart';

class FindMessageBody extends StatelessWidget {
  final FindReply reply;

  const FindMessageBody({super.key, required this.reply});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTextStyle(
      style: const TextStyle(fontSize: 14, color: Colors.black),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.otaGridCenterTitle(reply.grid),
            onPressed: () => showAprsGridLocationDialog(
              context,
              reply.grid,
              zoomStorageKey: 'FindGridZoom',
            ),
            icon: const Icon(Icons.location_on_outlined, size: 18),
            style: IconButton.styleFrom(
              foregroundColor: const Color(0xFF0B57D0),
              backgroundColor: Colors.white.withValues(alpha: 0.45),
              minimumSize: const Size(32, 32),
              padding: const EdgeInsets.all(6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const CircleBorder(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reply.station,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${reply.lastHeard} ago',
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
                Text(
                  'Via ${reply.gateway}',
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    if (reply.speed != null) Text(reply.speed!),
                    Text('${reply.distance} away'),
                    Text(reply.grid),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
