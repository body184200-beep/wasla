import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import 'ui.dart';

Future<void> deliver(
  BuildContext c, {
  String? text,
  Uint8List? bytes,
  bool save = false,
  String ext = 'png',
}) async {
  try {
    if (save && kIsWeb) {
      final name = '${id("wasla-")}.$ext';
      await XFile.fromData(
        bytes!,
        name: name,
        mimeType: ext == 'png' ? 'image/png' : 'image/jpeg',
      ).saveTo(name);
      if (c.mounted) tell(c, 'طلبنا تنزيل الصورة من المتصفح');
      return;
    }
    if (save) {
      await Gal.putImageBytes(bytes!, name: id('wasla-'));
      if (c.mounted) tell(c, 'اتحفظت في المعرض');
      return;
    }
    final box = c.findRenderObject() as RenderBox;
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        files: bytes == null
            ? null
            : [
                XFile.fromData(
                  bytes,
                  mimeType: ext == 'png' ? 'image/png' : 'image/jpeg',
                ),
              ],
        fileNameOverrides: bytes == null ? null : ['wasla.$ext'],
      ),
    );
  } catch (_) {
    if (c.mounted) tell(c, 'معرفناش نكمّل. راجع الصلاحيات وجرب تاني.');
  }
}

class CopyCard extends StatelessWidget {
  final String text;
  final String? error;
  const CopyCard(this.text, {this.error, super.key});
  @override
  Widget build(BuildContext c) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            children: [
              action('نسخ', () async {
                if (error != null) {
                  tell(c, error!);
                  return;
                }
                await Clipboard.setData(ClipboardData(text: text));
                if (c.mounted) tell(c, 'اتنسخ');
              }, Icons.copy),
              TextButton.icon(
                onPressed: () =>
                    error == null ? deliver(c, text: text) : tell(c, error!),
                icon: const Icon(Icons.share),
                label: const Text('مشاركة'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class Printable extends StatefulWidget {
  final Widget child;
  final String? error;
  const Printable(this.child, {this.error, super.key});
  @override
  State<Printable> createState() => _PrintableState();
}

class _PrintableState extends State<Printable> {
  final boundary = GlobalKey();
  Future<void> export(bool save) async {
    if (widget.error != null) {
      tell(context, widget.error!);
      return;
    }
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final box =
          boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await box.toImage(
        pixelRatio: (1080 / box.size.width).clamp(0.1, 8000 / box.size.height),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (mounted) {
        await deliver(context, bytes: data!.buffer.asUint8List(), save: save);
      }
    } catch (_) {
      if (mounted) {
        tell(context, 'معرفناش نجهز الصورة. حاول تاني.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RepaintBoundary(
        key: boundary,
        child: Material(
          color: Colors.white,
          child: DefaultTextStyle(
            style: const TextStyle(
              fontFamily: 'Cairo',
              color: ink,
              fontSize: 15,
            ),
            child: widget.child,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          action('مشاركة', () => export(false), Icons.share),
          OutlinedButton.icon(
            onPressed: () => export(true),
            icon: const Icon(Icons.download),
            label: const Text('حفظ الصورة'),
          ),
        ],
      ),
    ],
  );
}
