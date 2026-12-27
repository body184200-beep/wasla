import 'package:flutter_test/flutter_test.dart';
import 'package:wasla/features/customers/logic/messages.dart';

void main() {
  test('country rules', () {
    expect(phone('٠١٠ ١٢٣٤٥٦٧٨', '20'), '201012345678');
    expect(phone('00966512345678', '966'), '966512345678');
    expect(phone('+971 (50) 123-4567', '971'), '971501234567');
    expect(phone('41234567', '965'), '96541234567');
    expect(phone('0791234567', '962'), '962791234567');
    expect(phone('+971501234567', '966'), isNull);
    expect(phone('11234567', '965'), isNull);
    expect(
      link({'phone': '01012345678', 'text': 'a & b'}),
      'https://wa.me/201012345678?text=a%20%26%20b',
    );
  });
  test('seller greeting stays out of the customer link', () {
    expect(
      storeGreeting({
        'shop': {'name': 'نور'},
      }),
      contains('أهلاً بيك في نور'),
    );
    expect(
      storeGreeting({
        'welcome': {'message': 'أهلاً بيك'},
      }),
      'أهلاً بيك',
    );
    final url = link({
      'phone': '01012345678',
      'text': 'عايز أطلب',
      'greeting': 'أهلاً بيك',
    });
    expect(Uri.parse(url!).queryParameters, {'text': 'عايز أطلب'});
  });
  test('shipping', () {
    expect(
      message({'kind': 1, 'num': '12', 'track': '55'}),
      contains('رقم التتبع: 55'),
    );
  });
}
