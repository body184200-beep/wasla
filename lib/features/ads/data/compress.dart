import 'dart:typed_data';

import 'package:image/image.dart' as img;

Uint8List compress((Uint8List, int) request) {
  final source = img.bakeOrientation(img.decodeImage(request.$1)!);
  final scaled = source.width > 4096 || source.height > 4096
      ? img.copyResize(
          source,
          width: source.width >= source.height ? 4096 : null,
          height: source.height > source.width ? 4096 : null,
        )
      : source;
  return img.encodeJpg(scaled, quality: request.$2);
}
