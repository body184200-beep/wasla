import 'package:flutter_test/flutter_test.dart';
import 'package:wasla/core/store.dart';
import 'package:wasla/features/invoices/logic/invoice.dart';

void main() {
  test('invoice snapshot, total and duplicate', () {
    final draft = Draft(
      newInvoice({
        'shop': {'name': 'نور'},
      }),
    );
    draft.addLine({'name': 'قميص', 'price': '150'});
    final line = Invoice(draft.state).lines.first;
    draft.patch({'${line.key}-qty': '2', 'ship': '50'});
    final saved = Invoice(draft.state);
    expect(saved.error, isNull);
    expect(saved.total, 350);
    final copy = newInvoice({'i:1': saved.data}, saved.data);
    expect(copy['num'], isNot(saved.data['num']));
    draft.dropLine(line.key);
    expect(Invoice(draft.state).error, isNotNull);
    expect(Invoice(copy).total, 350);
  });
}
