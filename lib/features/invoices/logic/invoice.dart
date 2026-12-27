import '../../../core/store.dart';

RecordData newInvoice(Library library, [RecordData? source]) {
  final today = DateTime.now().toIso8601String().split('T').first;
  final shop = library.shop;
  final prefix = today.replaceAll('-', '').substring(2);
  final used = library.items('i:').map((e) => e.value['num']).toSet();
  int n = 1;
  while (used.contains('$prefix-$n')) {
    n++;
  }
  return {
    'store': shop['name'],
    'phone': shop['phone'],
    'logo': shop['photo'],
    'rows': <String>[],
    ...?source,
    'date': today,
    'num': '$prefix-$n',
  };
}

extension InvoiceDraft on Draft {
  void addLine([RecordData? product]) {
    final k = id('line');
    patch({
      'rows': [...state['rows'], k],
      '$k-name': product?['name'] ?? '',
      '$k-qty': '1',
      '$k-price': product?['price'] ?? '',
    });
  }

  void dropLine(String k) {
    final next = {...state, 'rows': List.of(state['rows'])..remove(k)};
    for (final field in ['name', 'qty', 'price']) {
      next.remove('$k-$field');
    }
    replace(next);
  }
}

class Line {
  final String key, name;
  final double qty, price;
  Line(RecordData d, String k)
    : key = k,
      name = d['$k-name'] ?? '',
      qty = number(d['$k-qty']),
      price = number(d['$k-price']);
  bool get valid => name.isNotEmpty && qty > 0 && price >= 0;
  double get total => qty * price;
}

class Invoice {
  final RecordData data;
  Invoice(this.data);
  List<Line> get lines => [for (final k in data['rows']) Line(data, k)];
  double get ship => number(data['ship']) > 0 ? number(data['ship']) : 0;
  double get subtotal => rounded(
    lines.where((l) => l.valid).fold<double>(0, (a, l) => a + l.total),
  );
  double get total => rounded(subtotal + ship);
  String? get error {
    if ((data['store'] ?? '') == '') {
      return 'اكتب اسم المحل الأول.';
    }
    if ((data['num'] ?? '') == '' || (data['date'] ?? '') == '') {
      return 'اكتب رقم الفاتورة والتاريخ.';
    }
    if (lines.isEmpty || lines.any((l) => !l.valid)) {
      return 'ضيف منتج وراجع الاسم والكمية والسعر.';
    }
    if ((data['ship'] ?? '') != '' && number(data['ship']).isNaN) {
      return 'راجع مصاريف الشحن.';
    }
    return null;
  }
}
