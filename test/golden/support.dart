import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tg/data/store.dart';
import 'package:tg/theme/tg_theme.dart';

final fixedNow = DateTime(2026, 6, 15, 14, 30);

Future<void> loadFonts() async {
  final roboto = FontLoader('Roboto');
  for (final f in ['Regular', 'Medium', 'Bold', 'Italic']) {
    roboto.addFont(rootBundle.load('assets/fonts/Roboto-$f.ttf'));
  }
  await roboto.load();
  final root = Platform.environment['FLUTTER_ROOT']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytes()
        .then((b) => ByteData.sublistView(b)));
  await icons.load();
  // Present on the development image; goldens differ on machines without it.
  final emoji = File('/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf');
  if (emoji.existsSync()) {
    await (FontLoader('TgEmoji')..addFont(emoji.readAsBytes().then((b) => ByteData.sublistView(b)))).load();
  }
}

AppStore testStore() => AppStore(clock: () => fixedNow, simulate: false)..signedIn = true;

/// Pumps [child] on a 390x844 @2x phone inside the app's theme and store.
Future<void> pumpScreen(WidgetTester tester, Widget child,
    {AppStore? store, Brightness brightness = Brightness.light}) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(StoreScope(
    store: store ?? testStore(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: tgTheme(brightness),
      home: child,
    ),
  ));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> snapshot(String name) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('../../screenshots/$name.png'));
