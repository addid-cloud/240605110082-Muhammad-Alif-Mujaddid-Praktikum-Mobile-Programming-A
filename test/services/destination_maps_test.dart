import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/destination.dart';
import 'package:flutter_application_1/services/destination_maps.dart';

Destination place({String? mapUrl}) => Destination.fromTourismApi(
  {'name': 'Pantai A & B', 'address': 'Bali, Indonesia', 'link': mapUrl},
  provinceId: '2',
  provinceName: 'Bali',
);

void main() {
  test('maps uses supplied Google Maps URL', () {
    const link = 'https://maps.app.goo.gl/example';
    expect(DestinationMaps.location(place(mapUrl: link)).toString(), link);
  });

  test('missing or untrusted URLs fall back to encoded location search', () {
    for (final link in [null, 'javascript:alert(1)', 'https://example.com']) {
      final uri = DestinationMaps.location(place(mapUrl: link));
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['query'], contains('Pantai A & B'));
      expect(uri.queryParameters['api'], '1');
    }
  });

  test(
    'directions contains destination and lets Maps choose starting point',
    () {
      final uri = DestinationMaps.directions(place());
      expect(uri.path, '/maps/dir/');
      expect(uri.queryParameters['destination'], contains('Pantai A & B'));
      expect(uri.queryParameters.containsKey('origin'), isFalse);
    },
  );
}
