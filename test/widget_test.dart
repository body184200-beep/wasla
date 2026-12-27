import 'dart:io';

import 'package:image/image.dart' as img;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:wasla/core/ui.dart';
import 'package:wasla/main.dart';
import 'package:wasla/features/ads/logic/saved_categories.dart';

void main() {
  late Directory dir;
  late LocalStore store;
  setUp(() async {
    dir = Directory.systemTemp.createTempSync();
    Hive.init(dir.path);
    store = LocalStore(await Hive.openBox('test'));
  });
  tearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });
  testWidgets('Arabic home', (t) async {
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    expect(Directionality.of(t.element(find.text('وصلة'))), TextDirection.rtl);
    expect(find.text('المنتجات'), findsOneWidget);
  });
  testWidgets('save product locally', (t) async {
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    for (final s in ['المنتجات', 'ضيف منتج']) {
      await t.tap(find.text(s));
      await t.pumpAndSettle();
    }
    for (int i = 0; i < 3; i++) {
      await t.enterText(
        find.byType(TextFormField).at(i),
        ['قميص', '٢٥٠', '500'][i],
      );
    }
    await t.pumpAndSettle();
    expect(
      t.element(find.byType(TextFormField).last).read<Draft>().state["price"],
      "500",
    );
    await t.runAsync(() async {
      await t.tap(find.text('حفظ'));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await t.pumpAndSettle();
    expect(store.read().items('p:').single.value['cost'], '250');
    expect(find.text('قميص'), findsOneWidget);
  });
  Future<void> tap(WidgetTester t, String text) async {
    final f = find.text(text).last;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('RTL price from product', (t) async {
    await t.runAsync(
      () => store.write('p:1', {'name': 'قميص', 'cost': '250', 'price': '500'}),
    );
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'حاسبة الربح');
    await tap(t, 'اختار من منتجاتك');
    await tap(t, 'قميص');
    await t.enterText(find.byType(TextFormField).at(2), '5');
    await t.enterText(find.byType(TextFormField).last, '50');
    await tap(t, 'احسب');
    expect(find.textContaining('175 جنيه'), findsOneWidget);
  });
  testWidgets('invoice from saved product', (t) async {
    await t.runAsync(
      () => store.write('p:1', {'name': 'قميص', 'cost': '100', 'price': '150'}),
    );
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'الفواتير');
    await tap(t, 'فاتورة جديدة');
    await tap(t, 'اختار من منتجاتك');
    await tap(t, 'قميص');
    await t.enterText(find.byType(TextFormField).first, 'نور');
    await t.enterText(find.byType(TextFormField).at(5), '2');
    await t.enterText(find.byType(TextFormField).last, '50');
    await t.pumpAndSettle();
    expect(find.textContaining('350 جنيه'), findsOneWidget);
  });
  testWidgets('messages and link', (t) async {
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'رسايل واتساب جاهزة');
    await tap(t, 'إشعار شحن');
    await t.enterText(find.byType(TextFormField).first, 'منى');
    await t.pumpAndSettle();
    expect(find.textContaining('أهلاً منى'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await tap(t, 'لينك واتساب وكود QR');
    await t.enterText(find.byType(TextFormField).first, '01012345678');
    await t.pumpAndSettle();
    expect(find.text('https://wa.me/201012345678'), findsOneWidget);
  });
  testWidgets('small phone large font', (t) async {
    t.view.physicalSize = const Size(320, 600);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'الإعدادات');
    await t.ensureVisible(find.text('غامق'));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('غامق'));
      await store.box.flush();
    });
    await t.pumpAndSettle();
    expect(store.read()['prefs']?['mode'], 2);
    expect(t.takeException(), isNull);
  });
  test('Hive restart, independent invoices and erase', () async {
    await store.write('shop', {'name': 'نور'});
    await store.write('p:1', {'name': 'قميص', 'price': '150'});
    await store.write('i:1', {
      'store': 'نور',
      'rows': ['one'],
      'one-name': 'قميص',
      'one-qty': '2',
      'one-price': '150',
      'ship': '50',
    });
    await store.write('p:1', null);
    await Hive.close();
    final reload = LocalStore(await Hive.openBox('test'));
    expect(reload.read().shop['name'], 'نور');
    expect(reload.read().items('p:'), isEmpty);
    expect(reload.read()['i:1']?['one-price'], '150');
    expect((await reload.write(null, null)).isRight(), true);
    await Hive.close();
    expect(LocalStore(await Hive.openBox('test')).read(), isEmpty);
  });
  testWidgets('ad and captions from saved product', (t) async {
    await t.runAsync(
      () => store.write('p:1', {'name': 'قميص', 'cost': '250', 'price': '500'}),
    );
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'إعلان وكابشن');
    await tap(t, 'اختار من منتجاتك');
    await tap(t, 'قميص');
    expect(find.textContaining('#تسوق_اونلاين'), findsNWidgets(3));
    await tap(t, 'عطور');
    expect(find.textContaining('#عطور'), findsNWidgets(3));
    await tap(t, 'أحذية');
    await tap(t, 'هدوم');
    await t.enterText(find.byType(TextFormField).last, 'شنط يد، ساعات');
    await t.pumpAndSettle();
    expect(
      find.textContaining('عطور • أحذية • هدوم • شنط يد • ساعات'),
      findsNWidgets(3),
    );
    await tap(t, 'عطور');
    expect(find.textContaining('#عطور'), findsNothing);
    expect(find.textContaining('#شنط_يد'), findsNWidgets(3));
  });
  testWidgets('photo changes keep product fields in order', (t) async {
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'المنتجات');
    await tap(t, 'ضيف منتج');
    const values = ['قميص', '250', '500'];
    for (int i = 0; i < 3; i++) {
      await t.enterText(find.byType(TextFormField).at(i), values[i]);
      await t.pump();
    }
    final draft = t.element(find.byType(TextFormField).first).read<Draft>();
    for (final bytes in [
      img.encodePng(img.Image(width: 10, height: 10)),
      null,
    ]) {
      draft.set('photo', bytes);
      await t.pump();
      expect(
        t
            .widgetList<EditableText>(find.byType(EditableText))
            .map((f) => f.controller.text),
        values,
      );
    }
  });
  testWidgets('store welcome separate from customer draft', (t) async {
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'لينك واتساب وكود QR');
    await t.enterText(find.byType(TextFormField).first, '01012345678');
    await t.enterText(find.byType(TextFormField).last, 'طلب');
    await t.pumpAndSettle();
    await tap(t, 'ترحيب المحل التلقائي');
    await t.enterText(find.byType(TextFormField).first, 'أهلاً بيك في نور');
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('احفظ وانسخ الترحيب'));
      await store.box.flush();
    });
    await t.pumpAndSettle();
    expect(store.read()['welcome']?['message'], 'أهلاً بيك في نور');
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(
      find.text(
        'https://wa.me/201012345678?text=${Uri.encodeComponent("طلب")}',
      ),
      findsOneWidget,
    );
  });
  test('personal categories persist and rename safely', () async {
    final cubit = StoreCubit(store);
    final draft = Draft({'custom': 'شنط يد، هدوم، شنط  يد, Watches, watches'});
    final book = CategoryBook(cubit, draft);
    expect(await book.add(), isNull);
    expect(book.saved, ['شنط يد', 'Watches']);
    expect(draft.state['custom'], '');
    expect(await book.change('Watches', renameTo: 'هدوم'), isNotNull);
    expect(await book.change('Watches', renameTo: 'شنط يد'), isNotNull);
    expect(await book.change('Watches', renameTo: 'ساعات'), isNull);
    expect(draft.state['types'], {'شنط يد', 'هدوم', 'ساعات'});
    expect(await book.change('شنط يد'), isNull);
    expect(draft.state['types'], {'هدوم', 'ساعات'});
    await cubit.close();
    await draft.close();
    await Hive.close();
    final reopened = LocalStore(await Hive.openBox('test'));
    expect(reopened.read().savedCategories, ['ساعات']);
    await reopened.write(null, null);
    expect(reopened.read().savedCategories, isEmpty);
  });
  testWidgets('save, edit and delete a selected category', (t) async {
    await t.pumpWidget(Wasla(store));
    await t.pumpAndSettle();
    await tap(t, 'إعلان وكابشن');
    final fields = find.byType(TextFormField);
    await t.enterText(fields.first, 'بوكس');
    await t.enterText(fields.at(1), '200');
    await t.enterText(fields.last, 'هدايا، ورد');
    await t.pumpAndSettle();
    Future<void> save(String label) async {
      final target = find.text(label).last;
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(target);
        await store.box.flush();
      });
      await t.pumpAndSettle();
    }

    await save('احفظ الأصناف');
    expect(find.text('ورد'), findsOneWidget);
    await tap(t, 'إدارة أصنافي');
    await t.tap(find.byTooltip('تعديل ورد'));
    await t.pumpAndSettle();
    await t.enterText(fields.last, 'ورد طبيعي');
    await save('حفظ');
    expect(find.text('ورد طبيعي'), findsOneWidget);
    await t.tap(find.byTooltip('مسح هدايا'));
    await t.pumpAndSettle();
    await save('امسح');
    await t.tap(find.byType(CloseButton));
    await t.pumpAndSettle();
    expect(find.textContaining('#ورد_طبيعي'), findsNWidgets(3));
    expect(find.textContaining('#هدايا'), findsNothing);
    await t.enterText(fields.last, 'شوكولاتة');
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.byType(BackButton));
      await store.box.flush();
    });
    await t.pumpAndSettle();
    await tap(t, 'إعلان وكابشن');
    expect(find.text('شوكولاتة'), findsOneWidget);
    expect(find.text('ورد طبيعي'), findsOneWidget);
  });
}
