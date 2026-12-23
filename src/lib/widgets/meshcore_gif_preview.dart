import 'package:flutter/material.dart';

final _meshCoreGifPattern = RegExp(r'^g:([A-Za-z0-9_-]+)$');

String? meshCoreGifId(String text) {
  final match = _meshCoreGifPattern.firstMatch(text.trim());
  return match?.group(1);
}

class MeshCoreGifPreview extends StatefulWidget {
  final String gifId;
  final String previewLabel;
  final String retryLabel;

  const MeshCoreGifPreview({
    super.key,
    required this.gifId,
    required this.previewLabel,
    required this.retryLabel,
  });

  @override
  State<MeshCoreGifPreview> createState() => _MeshCoreGifPreviewState();
}

class _MeshCoreGifPreviewState extends State<MeshCoreGifPreview> {
  bool _expanded = false;
  int _retryCount = 0;

  @override
  Widget build(BuildContext context) {
    if (!_expanded) {
      return Tooltip(
        message: widget.previewLabel,
        child: TextButton.icon(
          onPressed: () => setState(() => _expanded = true),
          icon: const Icon(Icons.play_arrow),
          label: const Text('GIF'),
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 240,
        height: 160,
        child: Image.network(
          'https://media.giphy.com/media/${widget.gifId}/giphy.gif',
          key: ValueKey(_retryCount),
          fit: BoxFit.contain,
          semanticLabel: 'GIF',
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _retryCount++),
              icon: const Icon(Icons.refresh),
              label: Text(widget.retryLabel),
            ),
          ),
        ),
      ),
    );
  }
}
