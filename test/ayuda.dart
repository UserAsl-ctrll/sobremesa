import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea_pincel.dart' show Texturas;
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/sonido.dart';

const tamanos = [(Size(320, 568), 1.0), (Size(360, 740), 1.5), (Size(390, 844), 1.0), (Size(820, 1180), 1.0)];

Future<Memoria> pon(WidgetTester t, Widget Function(Memoria) w, {Size tam = const Size(390, 844), double letra = 1}) async {
  t.view.physicalSize = tam;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final m = Memoria(await SharedPreferences.getInstance());
  Sonido.activo = false;
  await t.pumpWidget(w(m));
  await t.pumpAndSettle();
  return m;
}

Finder clave(String x) => find.byKey(ValueKey(x));
Future<void> toca(WidgetTester t, String k) async {
  // En una lista larga, lo que no se ve aún no existe: hay que bajar hasta ello.
  if (clave(k).evaluate().isEmpty) await t.scrollUntilVisible(clave(k), 120, scrollable: find.byType(Scrollable).last);
  await t.ensureVisible(clave(k));
  await t.pumpAndSettle();
  await t.tap(clave(k));
  await t.pumpAndSettle();
}

Future<void> arrastra(WidgetTester t, String a, String b) async {
  await t.ensureVisible(clave(a));
  await t.pumpAndSettle();
  final g = await t.startGesture(t.getCenter(clave(a)));
  await g.moveBy(const Offset(0, -25));
  await t.pump();
  await g.moveTo(t.getCenter(clave(b)));
  await t.pump();
  await g.up();
  await t.pumpAndSettle();
}

Future<void> cargaLetras() async {
  for (final (f, a) in [('Jersey15', 'Jersey15'), ('Inter', 'Inter'), ('Delineante', 'Delineante'), ('Nunito', 'Nunito')]) {
    await (FontLoader(f)..addFont(Future.value(File('assets/fuentes/$a.ttf').readAsBytesSync().buffer.asByteData()))).load();
  }
  if (Platform.environment['FOTOS'] == null) return;
  // Para las fotos hacen falta también los trazos y los dibujos del mapa.
  TestWidgetsFlutterBinding.ensureInitialized();
  await Texturas.carga();
  final f = File('/opt/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (f.existsSync()) await (FontLoader('MaterialIcons')..addFont(Future.value(f.readAsBytesSync().buffer.asByteData()))).load();
}
