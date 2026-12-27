import '../../../core/store.dart';

import 'package:dartz/dartz.dart';

enum Tool { profit, discount, target, size }

typedef Results = Map<String, String>;
Either<String, Results> calculate(Tool tool, RecordData d) {
  double val(String key, [bool optional = false]) =>
      number(optional && (d[key] ?? '') == '' ? '0' : d[key]);
  final price = val('price'),
      cost = val('cost'),
      ship = val('ship', true),
      fixed = val('fixed', true),
      pct = val('pct', tool != Tool.discount),
      goal = val('goal');
  if (tool == Tool.size) {
    final h = val('height'), w = val('weight'), female = d['female'] == true;
    if (!(h >= 130 && h <= 220 && w >= 35 && w <= 200)) {
      return left('اكتب طول من 130 لـ 220 سم ووزن من 35 لـ 200 كجم.');
    }
    final limits = female ? [55, 65, 75, 85] : [62, 72, 82, 92];
    var i = limits.where((x) => w > x).length;
    final tall = h > (female ? 172 : 185) && i < 4;
    return right({
      'المقاس المقترح': ['S', 'M', 'L', 'XL', 'XXL'][tall ? i + 1 : i],
      'ملحوظة':
          '${tall ? "زودنا مقاس عشان طولك. " : ""}لو بتحب الواسع خد مقاس أكبر.${w > (female ? 100 : 110) ? " ممكن تحتاج أكبر من XXL." : ""}',
    });
  }
  if (!(ship >= 0 && fixed >= 0 && pct >= 0 && pct <= 100)) {
    return left('راجع الشحن والعمولة والنسبة من 0 لـ 100.');
  }
  if (tool != Tool.target && !(price > 0)) {
    return left('اكتب سعر أكبر من صفر.');
  }
  String cash(num n) => '${fmt(n)} جنيه';
  if (tool == Tool.discount) {
    final saved = rounded(price * pct / 100), after = rounded(price - saved);
    return right({
      'بعد الخصم': cash(after),
      'وفّرت': cash(saved),
      'بالشحن': cash(rounded(after + ship)),
    });
  }
  if (!(cost >= 0)) {
    return left('اكتب تكلفة المنتج.');
  }
  if (tool == Tool.target && (!(goal >= 0) || pct == 100)) {
    return left('اكتب الربح المطلوب وخلي العمولة أقل من 100%.');
  }
  final sale = tool == Tool.target
      ? rounded((cost + goal + ship + fixed) / (1 - pct / 100))
      : price;
  final fee = rounded(sale * pct / 100 + fixed),
      total = rounded(cost + ship + fee),
      net = rounded(sale - total);
  return right({
    if (tool == Tool.target) 'سعر البيع': cash(sale),
    'صافي الربح': cash(net),
    'العمولة': cash(fee),
    'إجمالي التكلفة': cash(total),
    if (sale > 0) 'هامش الربح': '${fmt(rounded(net / sale * 100))}%',
  });
}
