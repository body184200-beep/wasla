import '../../../core/store.dart';

String? validate(RecordData d, bool shop) {
  if ((d['name'] ?? '').isEmpty) {
    return shop ? 'اكتب اسم المحل' : 'اكتب اسم المنتج';
  }
  if (!shop && !(number(d['cost']) >= 0 && number(d['price']) > 0)) {
    return 'اكتب التكلفة وسعر بيع أكبر من صفر';
  }
  return null;
}
