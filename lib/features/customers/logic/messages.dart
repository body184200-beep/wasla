import '../../../core/store.dart';

const rules = {
  '20': ('مصر', 10, r'^1\d{9}$', '11 رقم يبدأ بـ 01'),
  '966': ('السعودية', 9, r'^5\d{8}$', '9 أرقام يبدأ بـ 5'),
  '971': ('الإمارات', 9, r'^5\d{8}$', '9 أرقام يبدأ بـ 5'),
  '965': ('الكويت', 8, r'^[4569]\d{7}$', '8 أرقام تبدأ بـ 4 أو 5 أو 6 أو 9'),
  '962': ('الأردن', 9, r'^7\d{8}$', '9 أرقام تبدأ بـ 7'),
};
String? phone(String raw, String code) {
  var n = western(raw).replaceAll(RegExp(r'[\s\-().\u200e\u200f]'), '');
  final rule = rules[code]!,
      prefix = RegExp(r'^(\+|00)'),
      international = prefix.hasMatch(n);
  n = n.replaceFirst(prefix, '');
  if (!RegExp(r'^\d+$').hasMatch(n)) {
    return null;
  }
  if (n.startsWith(code) && (international || n.length > rule.$2 + 1)) {
    n = n.substring(code.length);
  } else if (international) {
    return null;
  }
  n = n.replaceFirst(RegExp('^0'), '');
  return RegExp(rule.$3).hasMatch(n) ? code + n : null;
}

String? link(RecordData d) {
  final num = phone(d['phone'] ?? '', d['code'] ?? '20'),
      text = d['text'] ?? '';
  if (num == null) {
    return null;
  }
  return 'https://wa.me/$num${text == "" ? "" : "?text=${Uri.encodeComponent(text)}"}';
}

String storeGreeting(Library library) {
  final saved = library['welcome']?['message'] as String?;
  if (saved != null && saved.isNotEmpty) return saved;
  final name = library.shop['name'] as String?;
  final intro = name == null || name.isEmpty
      ? 'أهلاً بيك'
      : 'أهلاً بيك في $name';
  return '$intro 👋\nشكراً إنك كلّمتنا. ابعتلنا اسم المنتج أو صورته وهنرد عليك بالسعر والتفاصيل 🌿';
}

const kinds = ['تأكيد أوردر', 'إشعار شحن', 'متابعة'];
String message(RecordData d) {
  String get(String k) => d[k] ?? '';
  final name = get('customer'), num = get('num'), kind = d['kind'] ?? 0;
  final order = num.isEmpty ? 'أوردرك' : 'أوردرك رقم $num';
  return [
    'أهلاً${name.isEmpty ? "" : " $name"} 👋',
    if (kind == 0)
      'تم تأكيد $order ✅'
    else if (kind == 1)
      '$order اتحرك النهاردة 🚚'
    else
      'عايز أطمن على $order',
    if (kind != 1 && get('name').isNotEmpty) 'المنتج: ${get("name")}',
    if (kind == 0) ...[
      if (get('price').isNotEmpty) 'الإجمالي: ${get("price")}',
      'هنبدأ نجهزه ونبلغك أول ما يتشحن.',
      'شكراً لثقتك فينا 🌿',
    ],
    if (kind == 1) ...[
      if (get('courier').isNotEmpty) 'شركة الشحن: ${get("courier")}',
      if (get('track').isNotEmpty) 'رقم التتبع: ${get("track")}',
      if (get('when').isNotEmpty) 'متوقع يوصلك ${get("when")}.',
      'لو في أي استفسار كلمني على طول.',
    ],
    if (kind == 2) ...[
      'وصل معاك تمام؟ وعاجبك؟',
      'لو في أي مشكلة أو عايز تغيير، قولي وأنا أحلها على طول 🙏',
    ],
  ].join('\n');
}
