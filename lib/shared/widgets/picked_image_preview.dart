import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// A single preview for picker paths and browser blobs in all builds.
class PickedImagePreview extends StatefulWidget {
  const PickedImagePreview({
    super.key,
    required this.file,
    this.width,
    this.height,
    this.cacheWidth = 160,
  });

  final XFile file;
  final double? width;
  final double? height;
  final int cacheWidth;

  @override
  State<PickedImagePreview> createState() => _PickedImagePreviewState();
}

class _PickedImagePreviewState extends State<PickedImagePreview> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.file.readAsBytes();
  }

  @override
  void didUpdateWidget(covariant PickedImagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.file, widget.file)) {
      _bytes = widget.file.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes == null) {
        return SizedBox(width: widget.width, height: widget.height);
      }
      return Image.memory(
        bytes,
        width: widget.width,
        height: widget.height,
        cacheWidth: widget.cacheWidth,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      );
    },
  );
}
