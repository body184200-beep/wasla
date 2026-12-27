const types = ['هدوم', 'أحذية', 'إكسسوارات', 'عطور'];
const products = [
  ('👕', 'خامة مريحة وشكل شيك يليق عليك', '#هدوم #لبس #موضة #ستايل'),
  ('👟', 'خطوتك هتبقى أشيك ومريحة طول اليوم', '#أحذية #كوتشي #شوزات #ستايل'),
  ('✨', 'التفصيلة اللي هتكمل طقمك', '#إكسسوارات #هدايا #شياكة #ستايل'),
  ('🌸', 'ريحة تخلي حضورك مميز', '#عطور #برفيوم #هدايا #ريحة_حلوة'),
];

/// Named categories keep the printed ad, caption and hashtags in sync.
class AdCategories {
  final Set<String> selected;
  final String custom;

  const AdCategories({this.selected = const {}, this.custom = ''});

  Set<String> toggle(String name) {
    final next = {...selected};
    if (!next.remove(name)) next.add(name);
    return next;
  }

  List<String> get names {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in [...selected, ...custom.split(RegExp(r'[,،;؛\n]'))]) {
      final name = raw
          .trim()
          .replaceFirst(RegExp(r'^#+\s*'), '')
          .replaceAll(RegExp(r'\s+'), ' ');
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    return result;
  }

  String get label => names.join(' • ');

  (String, String, String) get copy {
    final all = names;
    final tags = <String>{};
    for (final name in all) {
      final index = types.indexOf(name);
      if (index >= 0) {
        tags.addAll(products[index].$3.split(' '));
      } else {
        final tag = name
            .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), '_')
            .replaceAll(RegExp(r'^_+|_+$'), '');
        if (tag.isNotEmpty) tags.add('#$tag');
      }
    }
    tags.add('#تسوق_اونلاين');
    final single = all.length == 1 ? types.indexOf(all.single) : -1;
    if (single >= 0) {
      return (products[single].$1, products[single].$2, tags.join(' '));
    }
    return (
      '✨',
      all.isEmpty ? 'ابعتلنا لو عايز تعرف تفاصيل أكتر' : all.join(' • '),
      tags.join(' '),
    );
  }
}

List<String> captions(AdCategories categories, String n, String price) {
  if (n.isEmpty || price.isEmpty) return [];
  final (emoji, line, tags) = categories.copy;
  return [
    '$emoji وصل حديثاً: $n\n$line\nالسعر: $price\nابعتلنا رسالة واطلب دلوقتي 📩',
    'بتدور على حاجة مميزة؟ $emoji\n$n بـ $price بس\n$line\nاكتب "تم" وهنكلمك 👇',
    '🔥 $n\n$line $emoji\n💰 $price\nللحجز كلمنا على الواتساب',
  ].map((s) => '$s\n\n$tags').toList();
}
