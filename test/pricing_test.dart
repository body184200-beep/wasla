import 'package:flutter_test/flutter_test.dart';
import 'package:wasla/features/pricing/logic/pricing.dart';

void main() {
  const d = {'price': 500, 'cost': 250, 'pct': 5, 'ship': 50, 'goal': 175};
  Results run(Tool t, [Map<String, dynamic> extra = const {}]) =>
      calculate(t, {...d, ...extra}).getOrElse(() => throw StateError('bad'));
  test('discount', () {
    expect(run(Tool.discount, {'pct': 20}).values, [
      '400 جنيه',
      '100 جنيه',
      '450 جنيه',
    ]);
  });
  test('profit', () {
    expect(run(Tool.profit)['صافي الربح'], '175 جنيه');
    expect(run(Tool.profit)['العمولة'], '25 جنيه');
  });
  test('target', () {
    expect(run(Tool.target).values.first, '500 جنيه');
    expect(run(Tool.target, {'fixed': 19}).values.first, '520 جنيه');
    expect(calculate(Tool.target, {...d, 'pct': 100}).isLeft(), true);
  });
  test('sizes', () {
    for (final f in [true, false]) {
      expect(
        run(Tool.size, {'height': 170, 'weight': 70, 'female': f}).values.first,
        f ? 'L' : 'M',
      );
    }
  });
}
