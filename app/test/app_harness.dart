import 'package:litopys/api/api.dart';
import 'package:litopys/api/providers.dart';
import 'package:litopys/main.dart';
import 'package:litopys/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

const _screen = Size(1080, 2340);
const _pixelRatio = 2.625;
const Connection _connection = (url: 'http://litopys.test', token: 'token');

/// Opens [location] of the whole app on a Galaxy M31 sized screen.
Future<void> openApp(
  WidgetTester tester,
  String location, {
  Map<String, Object>? routes,
}) async {
  tester.view.physicalSize = _screen;
  tester.view.devicePixelRatio = _pixelRatio;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'serverUrl': _connection.url,
    'apiToken': _connection.token,
  });
  final container = ProviderContainer.test(
    retry: (_, _) => null,
    overrides: [
      prefsProvider.overrideWithValue(await SharedPreferences.getInstance()),
      apiProvider.overrideWithValue(
        Api(_connection, adapter: FakeServer(routes ?? library)),
      ),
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
