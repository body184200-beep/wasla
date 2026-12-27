import 'package:flutter/foundation.dart';

import '../../../core/ui.dart';
import '../../../core/export.dart';
import '../../products/presentation/products.dart';
import '../../products/data/photos.dart';
import '../logic/content.dart';
import 'category_picker.dart';
import '../data/compress.dart';

class Ads extends StatelessWidget {
  const Ads({super.key});
  @override
  Widget build(BuildContext c) {
    final draft = c.watch<Draft>(),
        d = draft.state,
        shop = c.watch<StoreCubit>().state.shop;
    final name = d['name'] ?? '', price = d['price'] ?? '';
    final categories = AdCategories(
      selected: d['types'] ?? const <String>{},
      custom: d['custom'] ?? '',
    );
    return Sheet([
      ChooseProduct((p) => draft.patch({...p, 'selected': id('')})),
      Field('name', 'اسم المنتج', key: ValueKey('n${d["selected"]}')),
      Field('price', 'السعر', key: ValueKey('p${d["selected"]}')),
      CategoryPicker(categories),
      if (d['photo'] == null)
        const Text('اختار منتج محفوظ بصورة عشان تعمل إعلان بالسعر واللوجو.'),
      if (d['photo'] != null && name != '' && price != '')
        Printable(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Image.memory(d['photo'], fit: BoxFit.contain),
              ),
              ColoredBox(
                color: ink,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (categories.label.isNotEmpty)
                        Text(
                          categories.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      Text(
                        '$price جنيه',
                        style: const TextStyle(
                          color: green,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    if (shop['photo'] != null) storeLogo(shop['photo'], 52),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        [
                          shop['name'],
                          shop['phone'],
                        ].whereType<String>().join('\n'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      heading('كابشن جاهز'),
      for (final text in captions(categories, name, price)) CopyCard(text),
    ]);
  }
}

class Compressor extends StatefulWidget {
  const Compressor({super.key});
  @override
  State<Compressor> createState() => _CompressorState();
}

class _CompressorState extends State<Compressor> {
  Uint8List? input, output;
  double quality = 75;
  bool busy = false;
  Future<void> process(bool pick) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (pick) {
        final next = await pickPhoto();
        if (next == null) return;
        input = next;
      }
      output = null;
      output = await compute(compress, (input!, quality.round()));
    } catch (_) {
      if (mounted) tell(context, 'جرّب صورة أصغر بصيغة JPG أو PNG.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => Sheet([
    action('اختار صورة', busy ? null : () => process(true), Icons.photo),
    const Text('هنعمل نسخة جديدة ونسيب الأصل زي ما هو.'),
    Text('الجودة ${quality.round()}%'),
    Slider(
      value: quality,
      min: 10,
      max: 100,
      divisions: 90,
      onChanged: busy ? null : (v) => setState(() => quality = v),
      onChangeEnd: (_) {
        if (input != null) process(false);
      },
    ),
    if (busy)
      const LinearProgressIndicator()
    else if (output != null) ...[
      Image.memory(output!, height: 220),
      Text(
        'قبل ${fmt(input!.length / 1024)} كيلوبايت • بعد ${fmt(output!.length / 1024)} كيلوبايت',
      ),
      Text(
        output!.length >= input!.length
            ? 'النسخة أكبر من الأصل. قلّل الجودة.'
            : 'وفّرت ${((1 - output!.length / input!.length) * 100).round()}% من الحجم',
      ),
      action(
        'حفظ النسخة',
        () => deliver(c, bytes: output, save: true, ext: 'jpg'),
      ),
      action('مشاركة', () => deliver(c, bytes: output, ext: 'jpg')),
    ],
  ]);
}
