import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/destination.dart';
import '../models/tourism_province.dart';

class TourismApiException implements Exception {
  const TourismApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TourismApi {
  TourismApi({
    http.Client? client,
    String? apiBaseUrl,
    Duration timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client(),
       _apiBaseUrl = (apiBaseUrl ?? baseUrl).replaceFirst(RegExp(r'/+$'), ''),
       _timeout = timeout;

  static const _configuredBaseUrl = String.fromEnvironment(
    'TOURISM_API_BASE_URL',
  );
  static final baseUrl = resolveBaseUrl(
    isWeb: kIsWeb,
    appUri: Uri.base,
    configured: _configuredBaseUrl,
  );

  /// Flutter's web development server has no /api route. Use the local
  /// proxy during development and same-origin /api on hosted web builds.
  static String resolveBaseUrl({
    required bool isWeb,
    required Uri appUri,
    String configured = '',
  }) {
    if (configured.trim().isNotEmpty) {
      return configured.trim().replaceFirst(RegExp(r'/+$'), '');
    }
    if (!isWeb) return 'https://public-api-wisata.vercel.app/api';
    if (appUri.scheme == 'http' &&
        const ['localhost', '127.0.0.1', '::1'].contains(appUri.host)) {
      if (appUri.port == 8080) return '/api';
      // The proxy binds to IPv4 loopback; localhost may resolve to IPv6.
      return 'http://127.0.0.1:8080/api';
    }
    return '/api';
  }

  final http.Client _client;
  final String _apiBaseUrl;
  final Duration _timeout;

  Future<List<TourismProvince>> fetchProvinces() async {
    final response = await _getJson(Uri.parse('$_apiBaseUrl/provinsi'));
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Daftar provinsi dari API tidak valid.');
    }
    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Format data provinsi tidak valid.');
          }
          return TourismProvince.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<List<Destination>> fetchDestinations(TourismProvince province) async {
    final uri = Uri.parse(
      '$_apiBaseUrl/wisata',
    ).replace(queryParameters: {'kodeProvinsi': province.id});
    final response = await _getJson(uri);
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Daftar wisata dari API tidak valid.');
    }
    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Format data wisata tidak valid.');
          }
          return Destination.fromTourismApi(
            item,
            provinceId: province.id,
            provinceName: province.name,
          );
        })
        .toList(growable: false);
  }

  Future<Destination> fetchDestinationDetail(
    TourismProvince province,
    Destination destination,
  ) async {
    final placeId = destination.placeId;
    if (placeId == null || placeId.isEmpty) {
      throw const TourismApiException('ID destinasi tidak tersedia.');
    }
    final uri = Uri.parse('$_apiBaseUrl/detail').replace(
      queryParameters: {'kodeProvinsi': province.id, 'place_id': placeId},
    );
    final response = await _getJson(uri);
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Detail wisata dari API tidak valid.');
    }
    return Destination.fromTourismApi(
      data,
      provinceId: province.id,
      provinceName: province.name,
    );
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    late http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      throw const TourismApiException(
        'Server wisata terlalu lama merespons. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw TourismApiException(
        kIsWeb
            ? 'Tidak dapat terhubung ke layanan wisata. Untuk Chrome lokal, jalankan python tool/run_web.py agar proxy API aktif.'
            : 'Tidak dapat terhubung ke layanan wisata. Periksa koneksi internet lalu coba lagi.',
      );
    }
    if (response.statusCode != 200) {
      if (response.statusCode == 502 || response.statusCode == 504) {
        throw const TourismApiException(
          'Layanan wisata sementara tidak dapat dijangkau. Silakan coba lagi.',
        );
      }
      throw TourismApiException(
        'Server wisata merespons dengan kode ${response.statusCode}.',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw TourismApiException(
        kIsWeb
            ? 'Layanan wisata mengembalikan halaman web, bukan data JSON. Jalankan aplikasi lewat python tool/run_web.py untuk mengaktifkan proxy API.'
            : 'Data dari server wisata belum dapat dibaca. Silakan coba lagi.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respons API wisata bukan objek JSON.');
    }
    if (decoded['status'].toString() != '200') {
      final message = decoded['message'];
      throw TourismApiException(
        message is String ? message : 'Permintaan ke API wisata gagal.',
      );
    }
    return decoded;
  }

  void close() => _client.close();
}
