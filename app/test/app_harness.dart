import 'package:litopys/api/api.dart';
import 'package:litopys/api/providers.dart';
import 'package:litopys/main.dart';
import 'package:litopys/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

const _screen = Size(1080, 2340);
const _pixelRatio = 2.625;
const Connection _connection = (url: 'http://litopys.test', token: 'token');

/// Loads the bundled fonts, so text takes the width it has on a phone.
Future<void> loadFonts() async {
  for (final MapEntry(key: family, value: files) in {
    'Inter': [
      '400',
      '500',
      '600',
      '700',
    ].map((w) => 'assets/fonts/Inter-$w.ttf'),
    'Literata': [
      '500',
      '600',
      '700',
    ].map((w) => 'assets/fonts/Literata-$w.ttf'),
    'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
  }.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();
  }
}

/// Opens [location] of the whole app on a Galaxy M31 sized screen.
Future<void> openApp(
  WidgetTester tester,
  String location, {
  Map<String, Object>? routes,
  String? language,
  Map<String, Object> saved = const {},
  bool connected = true,
  FlutterAppAuth? appAuth,
}) async {
  tester.view.physicalSize = _screen;
  tester.view.devicePixelRatio = _pixelRatio;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    if (connected) ...{
      'serverUrl': _connection.url,
      'apiToken': _connection.token,
    },
    'language': ?language,
    ...saved,
  });
  final server = FakeServer(routes ?? library);
  final container = ProviderContainer.test(
    retry: (_, _) => null,
    overrides: [
      prefsProvider.overrideWithValue(await SharedPreferences.getInstance()),
      apiProvider.overrideWithValue(Api(_connection, adapter: server)),
      httpAdapterProvider.overrideWithValue(server),
      if (appAuth != null) appAuthProvider.overrideWithValue(appAuth),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      key: UniqueKey(),
      container: container,
      child: const LitopysApp(),
    ),
  );
  container.read(routerProvider).go(location);
  await tester.pumpAndSettle();
}
