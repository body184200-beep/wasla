import '../../../core/ui.dart';
import '../../products/presentation/products.dart';
import '../logic/pricing.dart';

const names = ['حاسبة الربح', 'حاسبة الخصم', 'أبيع بكام؟', 'حاسبة المقاسات'];
List<Widget> pricing(BuildContext c) => [
  for (final t in Tool.values)
    tile(
      names[t.index],
      [
        Icons.trending_up,
        Icons.percent,
        Icons.sell_outlined,
        Icons.straighten,
      ][t.index],
      () => open(c, names[t.index], Calculator(t)),
    ),
];

class Calculator extends StatelessWidget {
  final Tool tool;
  const Calculator(this.tool, {super.key});
  @override
  Widget build(BuildContext c) {
    final draft = c.watch<Draft>(), d = draft.state;
    Widget input(String key, String label) => Field(
      key,
      label,
      numeric: true,
      key: ValueKey('$key${d["selection"]}'),
    );
    return Sheet([
      if (tool == Tool.size) ...[
        Wrap(
          spacing: 10,
          children: [
            for (final f in [false, true])
              ChoiceChip(
                label: Text(f ? 'حريمي' : 'رجالي'),
                selected: (d['female'] ?? false) == f,
                onSelected: (_) => draft.set('female', f),
              ),
          ],
        ),
        input('height', 'الطول بالسم'),
        input('weight', 'الوزن بالكيلو'),
      ] else ...[
        ChooseProduct(
          (p) => draft.patch({
            'price': p['price'],
            'cost': p['cost'],
            'selection': id(''),
          }),
        ),
        if (tool != Tool.target)
          input('price', tool == Tool.discount ? 'السعر الأصلي' : 'سعر البيع'),
        if (tool != Tool.discount) input('cost', 'تكلفة المنتج'),
        if (tool == Tool.target) input('goal', 'الربح المطلوب بالجنيه'),
        input(
          'pct',
          tool == Tool.discount ? 'نسبة الخصم %' : 'عمولة من سعر البيع %',
        ),
        if (tool != Tool.discount) input('fixed', 'عمولة ثابتة (اختياري)'),
        input('ship', 'الشحن (اختياري)'),
      ],
      action('احسب', () => draft.set('show', true), Icons.calculate_outlined),
      if (d['show'] == true)
        calculate(tool, d).fold(
          (s) => Text(s),
          (result) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in result.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        '${item.key}    ${item.value}',
                        style: TextStyle(
                          fontSize: item.key == result.keys.first ? 20 : 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
    ]);
  }
}
