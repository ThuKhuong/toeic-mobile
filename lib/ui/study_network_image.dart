import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Browser image elements avoid depending on the CanvasKit image fetch path.
class StudyNetworkImage extends StatefulWidget {
  final String url;
  final double? width;
  final BoxFit fit;
  const StudyNetworkImage({
    super.key,
    required this.url,
    this.width = double.infinity,
    this.fit = BoxFit.contain,
  });

  @override
  State<StudyNetworkImage> createState() => _StudyNetworkImageState();
}

class _StudyNetworkImageState extends State<StudyNetworkImage> {
  int retry = 0;
  Future<void> _retry() async {
    await NetworkImage(
      widget.url,
      webHtmlElementStrategy: kIsWeb
          ? WebHtmlElementStrategy.prefer
          : WebHtmlElementStrategy.never,
    ).evict();
    if (mounted) setState(() => retry++);
  }

  @override
  Widget build(BuildContext context) => Image.network(
    widget.url,
    key: ValueKey('${widget.url}:$retry'),
    width: widget.width,
    fit: widget.fit,
    webHtmlElementStrategy: kIsWeb
        ? WebHtmlElementStrategy.prefer
        : WebHtmlElementStrategy.never,
    errorBuilder: (context, error, stack) {
      debugPrint('Image failed: ${widget.url}: $error');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Không tải được ảnh của câu hỏi.'),
          TextButton.icon(
            onPressed: _retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại ảnh'),
          ),
        ],
      );
    },
  );
}
