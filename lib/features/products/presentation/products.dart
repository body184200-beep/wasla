import 'dart:ui' show instantiateImageCodec;

import '../../../core/ui.dart';
import '../data/photos.dart';
import '../logic/catalog.dart';

Widget thumb(RecordData d) => d['photo'] == null
    ? const CircleAvatar(child: Icon(Icons.shopping_bag_outlined))
    : CircleAvatar(backgroundImage: MemoryImage(d['photo']));
Future<bool> persist(BuildContext c, String? key, [RecordData? d]) async {
  final error = await c.read<StoreCubit>().save(key, d);
  if (!c.mounted) return false;
  if (error != null) {
    tell(c, error);
    return false;
  }
  return true;
}

Future<void> remove(BuildContext c, String? key, {bool pop = false}) async {
  final ok = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(
        key == null
            ? 'تمسح كل بيانات المحل والمنتجات والفواتير؟'
            : 'متأكد إنك عايز تمسح؟',
      ),
      content: const Text('مش هتقدر ترجع البيانات دي.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('رجوع'),
        ),
        action('امسح', () => Navigator.pop(ctx, true)),
      ],
    ),
  );
  if (ok == true && c.mounted && await persist(c, key) && pop && c.mounted) {
    Navigator.pop(c);
  }
}

void editProduct(BuildContext c, [MapEntry<String, RecordData>? p]) =>
    open(c, p == null ? 'منتج جديد' : 'تعديل المنتج', Editor(p?.key), p?.value);

class Products extends StatelessWidget {
  const Products({super.key});
  @override
  Widget build(BuildContext c) {
    final items = c.watch<StoreCubit>().state.items('p:');
    return Sheet([
      heading('منتجاتي'),
      action('ضيف منتج', () => editProduct(c), Icons.add),
      if (items.isEmpty)
        const Text('سجّل المنتج مرة واستخدمه في التسعير والإعلانات والفواتير.'),
      for (final p in items)
        tile(
          p.value['name'],
          Icons.shop,
          () => editProduct(c, p),
          leading: thumb(p.value),
          subtitle: '${p.value["price"]} جنيه • التكلفة ${p.value["cost"]}',
        ),
    ]);
  }
}

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext c) {
    final lib = c.watch<StoreCubit>().state;
    const modes = ['زي الموبايل', 'فاتح', 'غامق'];
    return Sheet([
      heading('الإعدادات'),
      tile(
        lib.shop['name'] ?? 'بيانات المحل',
        Icons.store,
        () => open(c, 'بيانات المحل', const Editor('shop'), lib.shop),
        subtitle: lib.shop['phone'] ?? 'اسم المحل واللوجو ورقم واتساب',
        leading: lib.shop['photo'] == null
            ? null
            : SizedBox(width: 44, child: storeLogo(lib.shop['photo'], 44)),
      ),
      heading('المظهر'),
      Wrap(
        spacing: 8,
        children: [
          for (int i = 0; i < 3; i++)
            ChoiceChip(
              label: Text(modes[i]),
              selected: (lib['prefs']?['mode'] ?? 0) == i,
              onSelected: (_) => persist(c, 'prefs', {'mode': i}),
            ),
        ],
      ),
      const Divider(),
      const Text(
        'بياناتك محفوظة على الموبايل ده بس. الصور اللي حفظتها في المعرض هتفضل هناك حتى لو مسحت بيانات التطبيق.',
      ),
      TextButton(
        onPressed: () => remove(c, null),
        child: Text(
          'امسح كل البيانات',
          style: TextStyle(color: Theme.of(c).colorScheme.error),
        ),
      ),
    ]);
  }
}

class Editor extends StatelessWidget {
  final String? record;
  const Editor(this.record, {super.key});
  @override
  Widget build(BuildContext c) {
    final draft = c.watch<Draft>(), shop = record == 'shop';
    final d = draft.state;
    return Sheet([
      if (d['photo'] != null) ...[
        if (shop)
          storeLogo(d['photo'], 180)
        else
          Image.memory(d['photo'], height: 180),
        TextButton(
          onPressed: () => draft.set('photo', null),
          child: const Text('شيل الصورة'),
        ),
      ],
      action(shop ? 'اختار اللوجو' : 'اختار صورة المنتج', () async {
        try {
          final photo = await pickPhoto(size: shop ? 420 : 1440);
          if (photo != null && c.mounted) {
            (await instantiateImageCodec(photo)).dispose();
            if (c.mounted) draft.set('photo', photo);
          }
        } catch (_) {
          if (c.mounted) tell(c, 'جرّب صورة تانية');
        }
      }, Icons.photo_outlined),
      Field('name', shop ? 'اسم المحل' : 'اسم المنتج'),
      if (shop)
        const Field('phone', 'رقم واتساب')
      else ...[
        const Field('cost', 'التكلفة بالجنيه', numeric: true),
        const Field('price', 'سعر البيع بالجنيه', numeric: true),
      ],
      action('حفظ', () async {
        final d = draft.state;
        final error = validate(d, shop);
        if (error != null) {
          tell(c, error);
          return;
        }
        if (await persist(c, record ?? id('p:'), d) && c.mounted) {
          Navigator.pop(c);
        }
      }),
      if (record != null && !shop)
        TextButton(
          onPressed: () => remove(c, record, pop: true),
          child: const Text('امسح المنتج'),
        ),
    ]);
  }
}

class ChooseProduct extends StatefulWidget {
  final ValueChanged<RecordData> onPick;
  const ChooseProduct(this.onPick, {super.key});
  @override
  State<ChooseProduct> createState() => _ChooseProductState();
}

class _ChooseProductState extends State<ChooseProduct> {
  final buttonFocus = FocusNode();
  @override
  void dispose() {
    buttonFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final items = c.watch<StoreCubit>().state.items('p:');
    return OutlinedButton.icon(
      focusNode: buttonFocus,
      icon: const Icon(Icons.inventory_2_outlined),
      label: const Text('اختار من منتجاتك'),
      onPressed: () {
        buttonFocus.requestFocus();
        if (items.isEmpty) {
          editProduct(c);
          return;
        }
        showModalBottomSheet(
          context: c,
          useSafeArea: true,
          builder: (ctx) => Sheet([
            heading('منتجاتي'),
            for (final p in items)
              tile(
                p.value['name'],
                Icons.shop,
                () {
                  Navigator.pop(ctx);
                  widget.onPick(p.value);
                },
                leading: thumb(p.value),
                subtitle: '${p.value["price"]} جنيه',
              ),
          ]),
        );
      },
    );
  }
}
