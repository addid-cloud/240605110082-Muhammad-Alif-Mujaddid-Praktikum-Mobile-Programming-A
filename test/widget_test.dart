import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/destination.dart';
import 'package:flutter_application_1/models/tourism_province.dart';
import 'package:flutter_application_1/services/tourism_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:flutter_application_1/services/local_auth.dart';

import 'support/memory_store.dart';

class _FakeLauncher extends UrlLauncherPlatform {
  String? lastUrl;
  bool succeeds = true;
  @override
  Null get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    lastUrl = url;
    return succeeds;
  }
}

class _FakeTourismApi extends TourismApi {
  _FakeTourismApi()
    : super(client: MockClient((request) async => http.Response('{}', 200)));

  static const province = TourismProvince(id: '2', name: 'Bali');

  static const places = [
    Destination(
      id: '2:tanah-lot',
      name: 'Tanah Lot',
      region: 'Bali',
      category: 'Titik Pemandangan',
      description: 'Pura di tepi laut.',
      rating: 4.6,
      price: 'Cek informasi di lokasi',
      duration: 'Atur perjalananmu',
      emoji: '🏝️',
      colorValue: 0xFF47745C,
      tags: ['Titik Pemandangan'],
      placeId: 'tanah-lot',
      provinceId: '2',
      address: 'Kabupaten Tabanan, Bali',
    ),
    Destination(
      id: '2:ulun-danu',
      name: 'Pura Ulun Danu',
      region: 'Bali',
      category: 'Pura',
      description: 'Pura di tepi danau.',
      rating: 4.7,
      price: 'Cek informasi di lokasi',
      duration: 'Atur perjalananmu',
      emoji: '🏛️',
      colorValue: 0xFF47745C,
      tags: ['Pura'],
      placeId: 'ulun-danu',
      provinceId: '2',
      address: 'Bedugul, Bali',
    ),
  ];

  @override
  Future<List<TourismProvince>> fetchProvinces() async => [province];

  @override
  Future<List<Destination>> fetchDestinations(TourismProvince province) async =>
      places;

  @override
  Future<Destination> fetchDestinationDetail(
    TourismProvince province,
    Destination destination,
  ) async => destination;
}

void main() {
  late _FakeLauncher launcher;
  late UrlLauncherPlatform originalLauncher;
  setUp(() {
    originalLauncher = UrlLauncherPlatform.instance;
    launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
  });
  tearDown(() => UrlLauncherPlatform.instance = originalLauncher);

  testWidgets('Beranda membuka detail destinasi dan menyimpan favorit', (
    tester,
  ) async {
    await tester.pumpWidget(
      JelajahApp(
        tourismApi: _FakeTourismApi(),
        auth: LocalAuth(store: MemoryStore(), iterations: 10),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Jelajahi sebagai tamu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jelajahi sebagai tamu'));
    await tester.pumpAndSettle();

    expect(find.text('Waktunya menjelajah,'), findsOneWidget);
    await tester.drag(
      find.byKey(const PageStorageKey('home-scroll')),
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Raja Ampat').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Raja Ampat').first);
    await tester.pumpAndSettle();

    expect(find.text('Papua Barat Daya'), findsOneWidget);
    expect(find.text('Buka Maps'), findsOneWidget);
    expect(find.text('Petunjuk arah'), findsOneWidget);

    await tester.ensureVisible(find.text('Buka Maps'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Maps'));
    await tester.pumpAndSettle();
    expect(
      Uri.parse(launcher.lastUrl!).queryParameters['query'],
      contains('Raja Ampat'),
    );
    await tester.tap(find.text('Petunjuk arah'));
    await tester.pumpAndSettle();
    expect(Uri.parse(launcher.lastUrl!).path, '/maps/dir/');
    launcher.succeeds = false;
    await tester.tap(find.text('Buka Maps'));
    await tester.pumpAndSettle();
    expect(
      find.text('Google Maps belum dapat dibuka. Coba lagi.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Simpan ke koleksi'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Disimpan'));
    await tester.pumpAndSettle();
    expect(find.text('Raja Ampat'), findsOneWidget);
  });

  testWidgets('Jelajah menampilkan pencarian dan kategori', (tester) async {
    await tester.pumpWidget(
      JelajahApp(
        tourismApi: _FakeTourismApi(),
        auth: LocalAuth(store: MemoryStore(), iterations: 10),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Jelajahi sebagai tamu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jelajahi sebagai tamu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jelajah'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.widgetWithText(ChoiceChip, 'Titik Pemandangan'),
      findsOneWidget,
    );
    expect(find.text('2 destinasi ditemukan'), findsOneWidget);
    expect(find.text('Tanah Lot'), findsOneWidget);

    await tester.tap(find.text('Tanah Lot'));
    await tester.pumpAndSettle();
    expect(find.text('Kabupaten Tabanan, Bali'), findsWidgets);
    expect(find.text('Buka Maps'), findsOneWidget);
  });

  testWidgets(
    'session restores, logout works, and saved collections stay per account',
    (tester) async {
      final store = MemoryStore();
      final auth = LocalAuth(store: store, iterations: 10);
      await tester.runAsync(() async {
        await auth.register('Budi', 'budi@example.com', 'password123');
        await auth.register('Sari', 'sari@example.com', 'password123');
        await auth.login('budi@example.com', 'password123');
      });
      Widget app() => JelajahApp(
        key: UniqueKey(),
        tourismApi: _FakeTourismApi(),
        auth: auth,
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const PageStorageKey('home-scroll')),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Raja Ampat').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Raja Ampat').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan ke koleksi'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      expect(find.text('Budi'), findsOneWidget);
      await tester.ensureVisible(find.text('Keluar akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar akun'));
      await tester.pumpAndSettle();
      expect(find.text('Selamat datang kembali'), findsOneWidget);
      expect(await auth.restoreSession(), isNull);

      await tester.runAsync(
        () => auth.login('sari@example.com', 'password123'),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Disimpan'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada yang disimpan'), findsOneWidget);

      await tester.runAsync(
        () => auth.login('budi@example.com', 'password123'),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Disimpan'));
      await tester.pumpAndSettle();
      expect(find.text('Raja Ampat'), findsOneWidget);
    },
  );
}
