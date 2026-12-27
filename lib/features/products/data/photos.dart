import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

Future<Uint8List?> pickPhoto({double? size}) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxHeight: size,
    maxWidth: size,
    imageQuality: size == null ? null : 90,
    requestFullMetadata: false,
  );
  return file?.readAsBytes();
}
