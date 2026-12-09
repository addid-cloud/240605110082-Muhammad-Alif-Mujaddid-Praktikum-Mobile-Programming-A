import '../models/destination.dart';

class DestinationMaps {
  static String _query(Destination destination) => [
    destination.name,
    if (destination.address?.isNotEmpty ?? false)
      destination.address!
    else
      destination.region,
    'Indonesia',
  ].join(', ');

  static Uri location(Destination destination) {
    final original = Uri.tryParse(destination.mapUrl ?? '');
    if (original != null &&
        original.scheme == 'https' &&
        (original.host == 'maps.app.goo.gl' ||
            original.host == 'maps.google.com' ||
            ((original.host == 'www.google.com' ||
                    original.host == 'google.com') &&
                original.path.startsWith('/maps')))) {
      return original;
    }
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': _query(destination),
    });
  }

  static Uri directions(Destination destination) => Uri.https(
    'www.google.com',
    '/maps/dir/',
    {'api': '1', 'destination': _query(destination)},
  );
}
