@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:wasla/core/store.dart';
import 'package:wasla/main.dart';

void main() {
  testWidgets('Edge starts with IndexedDB and retains data after reopening', (
    t,
  ) async {
    final store = await t.runAsync(() async {
      final name = 'wasla_test_${DateTime.now().microsecondsSinceEpoch}';
      final db = await openStore(name: name);
      await db.write('shop', {'name': 'محل تجريبي'});
      await db.box.close();
      return openStore(name: name);
    });
    expect(store!.read().shop['name'], 'محل تجريبي');
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    expect(find.text('وصلة'), findsOneWidget);
    expect(find.text('محل تجريبي'), findsOneWidget);
    await t.runAsync(() => store.box.deleteFromDisk());
  });
}
