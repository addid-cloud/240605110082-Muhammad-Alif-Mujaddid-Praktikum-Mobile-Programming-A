// Generate phone previews with: flutter test tool/preview_test.dart
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/data/destinations.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/destination.dart';
import 'package:flutter_application_1/models/tourism_province.dart';
import 'package:flutter_application_1/services/local_auth.dart';
import 'package:flutter_application_1/services/tourism_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../test/support/memory_store.dart';

class _PreviewApi extends TourismApi {
  _PreviewApi()
    : super(client: MockClient((_) async => http.Response('{}', 200)));
  @override
  Future<List<TourismProvince>> fetchProvinces() async => [
    const TourismProvince(id: '2', name: 'Bali'),
  ];
  @override
  Future<List<Destination>> fetchDestinations(TourismProvince province) async =>
      destinations;
}

void main() {
  testWidgets('capture phone previews', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      final config =
          jsonDecode(
                await File('.dart_tool/package_config.json').readAsString(),
              )
              as Map<String, dynamic>;
      final root = Directory.fromUri(
        Uri.parse(config['flutterRoot'] as String),
      );
      final fonts = '${root.path}/bin/cache/artifacts/material_fonts';
      await (FontLoader('Roboto')
            ..addFont(
              File(
                '$fonts/roboto-regular.ttf',
              ).readAsBytes().then(ByteData.sublistView),
            )
            ..addFont(
              File(
                '$fonts/roboto-bold.ttf',
              ).readAsBytes().then(ByteData.sublistView),
            ))
          .load();
      await (FontLoader('MaterialIcons')..addFont(
            File(
              '$fonts/materialicons-regular.otf',
            ).readAsBytes().then(ByteData.sublistView),
          ))
          .load();
    });
    final boundary = GlobalKey();
    final auth = LocalAuth(store: MemoryStore(), iterations: 10);
    Widget app() => RepaintBoundary(
      key: boundary,
      child: Theme(
        data: ThemeData(fontFamily: 'Roboto'),
        child: JelajahApp(auth: auth, tourismApi: _PreviewApi()),
      ),
    );
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        for (final asset in ['raja-ampat', 'bromo', 'ubud']) {
          await precacheImage(
            AssetImage('assets/images/$asset.jpg'),
            boundary.currentContext!,
          );
        }
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final output = File('build/previews/$name.png');
        await output.parent.create(recursive: true);
        await output.writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await tester.pumpWidget(app());
    await capture('login');
    await tester.ensureVisible(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, 1000),
    );
    await capture('register');

    await tester.runAsync(
      () => auth.register('Budi Santoso', 'budi@example.com', 'password123'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await capture('home');
    await tester.drag(
      find.byKey(const PageStorageKey('home-scroll')),
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Raja Ampat').first);
    await capture('detail');
    await tester.scrollUntilVisible(
      find.byKey(const Key('comment-input')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await capture('comments');
  });
}
