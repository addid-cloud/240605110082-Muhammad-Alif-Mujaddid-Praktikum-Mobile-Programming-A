import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/destination.dart';

void main() {
  for (final entry in <Object?, double>{
    4.6: 4.6,
    '4.7': 4.7,
    '-': 0,
    null: 0,
  }.entries) {
    test('API rating ${entry.key} is handled safely', () {
      final destination = Destination.fromTourismApi(
        {'rating': entry.key},
        provinceId: '2',
        provinceName: 'Bali',
      );
      expect(destination.rating, entry.value);
    });
  }
}
