import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/destination.dart';
import 'package:flutter_application_1/models/tourism_province.dart';
import 'package:flutter_application_1/services/tourism_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Chrome development resolves to local proxy, hosted web stays same-origin',
    () {
      expect(
        TourismApi.resolveBaseUrl(
          isWeb: true,
          appUri: Uri.parse('http://localhost:53218/'),
        ),
        'http://127.0.0.1:8080/api',
      );
      expect(
        TourismApi.resolveBaseUrl(
          isWeb: true,
          appUri: Uri.parse('http://127.0.0.1:8080/'),
        ),
        '/api',
      );
      expect(
        TourismApi.resolveBaseUrl(
          isWeb: true,
          appUri: Uri.parse('https://jelajah.example/'),
        ),
        '/api',
      );
      expect(
        TourismApi.resolveBaseUrl(
          isWeb: false,
          appUri: Uri.parse('file:///app'),
        ),
        'https://public-api-wisata.vercel.app/api',
      );
      expect(
        TourismApi.resolveBaseUrl(
          isWeb: true,
          appUri: Uri.parse('http://localhost:5000/'),
          configured: 'http://127.0.0.1:9000/api/',
        ),
        'http://127.0.0.1:9000/api',
      );
    },
  );

  test('configured proxy URL and UTF-8 data work', () async {
    final api = TourismApi(
      apiBaseUrl: 'http://127.0.0.1:9000/api/',
      client: MockClient((request) async {
        expect(request.url.toString(), 'http://127.0.0.1:9000/api/provinsi');
        expect(request.headers['Accept'], 'application/json');
        return http.Response.bytes(
          utf8.encode(
            '{"status":"200","data":[{"id":"1","name":"Daerah Café"}]}',
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    expect((await api.fetchProvinces()).single.name, 'Daerah Café');
  });

  test('HTML from a missing API route produces a readable error', () async {
    final api = TourismApi(
      client: MockClient(
        (_) async => http.Response('<!doctype html><html>Flutter</html>', 200),
      ),
    );
    addTearDown(api.close);
    await expectLater(
      api.fetchProvinces(),
      throwsA(isA<TourismApiException>()),
    );
  });

  test('connection errors, timeouts, and gateway errors are handled', () async {
    final clients = [
      MockClient((_) async => throw http.ClientException('Failed to fetch')),
      MockClient((_) => Completer<http.Response>().future),
      MockClient((_) async => http.Response('unavailable', 502)),
    ];
    for (final client in clients) {
      final api = TourismApi(
        client: client,
        timeout: const Duration(milliseconds: 10),
      );
      addTearDown(api.close);
      await expectLater(
        api.fetchProvinces(),
        throwsA(isA<TourismApiException>()),
      );
    }
  });

  test(
    'fetchDestinations parses tourism fields and province address',
    () async {
      late Uri requestedUri;
      final api = TourismApi(
        client: MockClient((request) async {
          requestedUri = request.url;
          return http.Response('''
          {
            "status": 200,
            "data": [
              {
                "place_id": "tanah-lot-id",
                "name": "Tanah Lot",
                "link": "https://maps.example/tanah-lot",
                "main_category": "Pemandangan",
                "categories": ["Pemandangan", "Wisata"],
                "image": "https://images.example/tanah-lot.jpg",
                "rating": 4.6,
                "about": "Pura di tepi laut.",
                "address": "Tabanan, Bali"
              }
            ]
          }
          ''', 200);
        }),
      );

      final destinations = await api.fetchDestinations(
        const TourismProvince(id: '2', name: 'Bali'),
      );

      expect(requestedUri.path, '/api/wisata');
      expect(requestedUri.queryParameters['kodeProvinsi'], '2');
      expect(destinations, hasLength(1));
      expect(destinations.single.name, 'Tanah Lot');
      expect(destinations.single.address, 'Tabanan, Bali');
      expect(
        destinations.single.imageUrl,
        'https://images.example/tanah-lot.jpg',
      );
      expect(destinations.single.rating, 4.6);
      expect(destinations.single.provinceId, '2');
    },
  );

  test('fetchDestinationDetail sends province and place IDs', () async {
    late Uri requestedUri;
    final api = TourismApi(
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response('''
          {
            "status": 200,
            "data": {
              "place_id": "tanah-lot-id",
              "name": "Tanah Lot",
              "main_category": "Pemandangan",
              "categories": ["Pemandangan"],
              "rating": 4.6,
              "about": "Pura di tepi laut.",
              "address": "Tabanan, Bali"
            }
          }
          ''', 200);
      }),
    );
    const province = TourismProvince(id: '2', name: 'Bali');
    final destination = await api.fetchDestinationDetail(
      province,
      const Destination(
        id: '2:tanah-lot-id',
        name: 'Tanah Lot',
        region: 'Bali',
        category: 'Pemandangan',
        description: 'Ringkasan destinasi.',
        rating: 4.6,
        price: 'Cek informasi di lokasi',
        duration: 'Atur perjalananmu',
        emoji: '🏝️',
        colorValue: 0xFF47745C,
        tags: ['Pemandangan'],
        placeId: 'tanah-lot-id',
        provinceId: '2',
      ),
    );

    expect(requestedUri.path, '/api/detail');
    expect(requestedUri.queryParameters['kodeProvinsi'], '2');
    expect(requestedUri.queryParameters['place_id'], 'tanah-lot-id');
    expect(destination.address, 'Tabanan, Bali');
    expect(destination.name, 'Tanah Lot');
  });
}
