import 'dart:io';

import 'package:image/image.dart' as img;

void main() {
  final source = img
      .decodePng(File('assets/branding/wasla.png').readAsBytesSync())!
      .convert(numChannels: 3);
  void write(String path, int size) {
    final icon = img.copyResize(
      source,
      width: size,
      height: size,
      interpolation: img.Interpolation.average,
    );
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(img.encodePng(icon));
  }

  const res = 'android/app/src/main/res';
  for (final density in {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  }.entries) {
    write('$res/mipmap-${density.key}/ic_launcher.png', density.value);
  }
  write('$res/drawable-xxxhdpi/wasla_foreground.png', 432);
  for (final file in Directory(
    'ios/Runner/Assets.xcassets/AppIcon.appiconset',
  ).listSync()) {
    final match = RegExp(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png$')
        .firstMatch(file.path);
    if (match != null) {
      write(
        file.path,
        (double.parse(match[1]!) * int.parse(match[2]!)).round(),
      );
    }
  }
  for (final size in [192, 512]) {
    write('web/icons/Icon-$size.png', size);
    write('web/icons/Icon-maskable-$size.png', size);
  }
  write('web/favicon.png', 64);
}
