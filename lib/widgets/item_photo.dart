import 'dart:convert';

import 'package:flutter/material.dart';

/// Renders an item photo whether [photoUrl] is a `data:` URL (photo stored
/// inside the Firestore document) or a remote `http(s)` URL.
class ItemPhoto extends StatelessWidget {
  final String? photoUrl;
  final BoxFit fit;
  final double placeholderIconSize;

  const ItemPhoto({
    super.key,
    required this.photoUrl,
    this.fit = BoxFit.cover,
    this.placeholderIconSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    if (url == null || url.isEmpty) {
      return ColoredBox(
        color: const Color(0xFF171717),
        child: Icon(Icons.inventory_2_outlined, size: placeholderIconSize),
      );
    }
    if (url.startsWith('data:')) {
      try {
        final bytes = base64Decode(url.split(',').last);
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: (_, __, ___) => ColoredBox(
            color: const Color(0xFF171717),
            child:
                Icon(Icons.broken_image_outlined, size: placeholderIconSize),
          ),
        );
      } catch (_) {
        return ColoredBox(
          color: const Color(0xFF171717),
          child: Icon(Icons.broken_image_outlined, size: placeholderIconSize),
        );
      }
    }
    return Image.network(
      url,
      fit: fit,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: frame != null
              ? child
              : ColoredBox(
                  color: const Color(0xFF171717),
                  child: Icon(Icons.inventory_2_outlined,
                      size: placeholderIconSize),
                ),
        );
      },
      errorBuilder: (_, __, ___) => ColoredBox(
        color: const Color(0xFF171717),
        child: Icon(Icons.broken_image_outlined, size: placeholderIconSize),
      ),
    );
  }
}
