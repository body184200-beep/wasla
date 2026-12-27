import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:wasla/features/ads/data/compress.dart';
import 'package:wasla/features/ads/logic/content.dart';

void main() {
  test('three captions per category', () {
    for (int i = 0; i < 4; i++) {
      expect(
        captions(AdCategories(selected: {types[i]}), 'منتج', '500'),
        everyElement(contains('500')),
      );
      expect(
        captions(AdCategories(selected: {types[i]}), 'منتج', '500').length,
        3,
      );
    }
  });
  test('merge custom and preset categories without duplicate hashtags', () {
    const choices = AdCategories(
      selected: {'هدوم', 'أحذية', 'عطور'},
      custom: 'عطور، شنط يد, شنط  يد، #هدايا',
    );
    expect(choices.names, ['هدوم', 'أحذية', 'عطور', 'شنط يد', 'هدايا']);
    for (final text in captions(choices, 'طقم', '600')) {
      expect(text, contains('#شنط_يد'));
      expect('#ستايل'.allMatches(text).length, 1);
      expect('#هدايا'.allMatches(text).length, 1);
      expect(text, contains(choices.label));
    }
  });
  test('free text works alone and no implicit clothes category', () {
    const custom = AdCategories(custom: 'كيك عيد ميلاد');
    expect(
      captions(custom, 'تورتة', '350'),
      everyElement(contains('#كيك_عيد_ميلاد')),
    );
    expect(
      captions(const AdCategories(), 'منتج', '30'),
      everyElement(isNot(contains('#هدوم'))),
    );
  });
  test('JPEG keeps original untouched', () {
    final bytes = img.encodePng(img.Image(width: 60, height: 80));
    final copy = bytes.toList();
    expect(img.decodeJpg(compress((bytes, 70)))!.width, 60);
    expect(bytes, copy);
  });
}
