/// Lo que Cencellada le pide al móvil. Las reglas del juego se prueban en `cencellada/`, con `npm test`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/cencellada.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/sonido.dart';

import 'ayuda.dart';
import 'ayuda_visor.dart';
import 'medidas.dart';

void main() {
  setUpAll(cargaLetras);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Visor.pon();
  });

  Future<Memoria> entra(WidgetTester t, {Size tam = const Size(740, 360), String? partida}) async {
    if (partida != null) SharedPreferences.setMockInitialValues({'cencellada:a_medias': partida});
    t.view.physicalSize = tam;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = Memoria(await SharedPreferences.getInstance());
    Sonido.activo = true;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => CencelladaPantalla(memoria: m))), child: const Text('abre')))));
    await t.tap(find.text('abre'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    return m;
  }

  testWidgets('abre la página, le da el turno y las marcas, y guarda lo que le manda', (t) async {
    final m = await entra(t, partida: '{"v":1,"x":"con \\"comillas\\""}');
    expect(Visor.ultimo.abierto, ['assets/cencellada/index.html']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    Visor.ultimo.dice('{"t":"ready"}');
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final x = Visor.ultimo.hecho.first, o = jsonDecode(x.substring('cencelladaStart('.length, x.length - 1)) as Map;
    expect(o['save'], '{"v":1,"x":"con \\"comillas\\""}');
    expect(o['marks'], null);
    expect(o['muted'], false);
    expect(Visor.ultimo.hecho.last, 'cencellada.bordes(0.0, 0.0, 0.0)');
    Visor.ultimo.dice(jsonEncode({'t': 'save', 's': 'nueva', 'day': 6}));
    expect(m.aMedias('cencellada'), 'nueva');
    expect(m.numero('cencellada_dia', 0), 6);
    Visor.ultimo.dice(jsonEncode({'t': 'marks', 's': '{"lago":41}'}));
    // Al llegar a un final no queda turno que seguir, pero sí las marcas.
    Visor.ultimo.dice(jsonEncode({'t': 'save', 's': null, 'day': 9}));
    expect(m.aMedias('cencellada'), null);
    expect(m.aMedias('cencellada_marcas'), '{"lago":41}');
    Visor.ultimo.dice('{"t":"buzz","v":40}');
    Visor.ultimo.dice('{"t":"mute","v":true}');
    expect(Sonido.activo, false);
  });

  testWidgets('atrás lo decide el juego, y la página puede salir', (t) async {
    await entra(t);
    Visor.ultimo.dice('{"t":"ready"}');
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(CencelladaPantalla), findsOneWidget);
    expect(Visor.ultimo.hecho.last, 'cencellada.back()');
    Visor.ultimo.dice('{"t":"exit"}');
    await t.pumpAndSettle();
    expect(find.byType(CencelladaPantalla), findsNothing);
  });

  testWidgets('pone el móvil en horizontal, avisa de la muesca y al salir lo deja en vertical', (t) async {
    final giros = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (x) async {
      if (x.method == 'SystemChrome.setPreferredOrientations') giros.add(x.arguments);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await entra(t);
    expect(giros.last, ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight']);
    Visor.ultimo.dice('{"t":"ready"}');
    await t.pump();
    t.view.viewPadding = const FakeViewPadding(left: 44, bottom: 21);
    await t.pump();
    expect(Visor.ultimo.hecho.last, 'cencellada.bordes(44.0, 0.0, 21.0)');
    Visor.ultimo.dice('{"t":"exit"}');
    await t.pumpAndSettle();
    expect(giros.last, ['DeviceOrientation.portraitUp']);
  });

  testWidgets('al dejar la app en segundo plano, guarda', (t) async {
    await entra(t);
    Visor.ultimo.dice('{"t":"ready"}');
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(Visor.ultimo.hecho.last, 'cencellada.keep()');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  for (final tam in const [Size(568, 320), Size(740, 360)]) {
    testWidgets('si la página no contesta, lo cuenta y se puede reintentar o volver, $tam', (t) async {
      await entra(t, tam: tam);
      await t.pump(const Duration(seconds: 13));
      expect(find.text('El juego no se ha abierto'), findsOneWidget);
      expect(mide(t), isEmpty);
      await t.tap(clave('otra'));
      await t.pump();
      expect(Visor.ultimo.abierto.length, 2);
      await t.pump(const Duration(seconds: 13));
      await t.tap(clave('vuelve'));
      await t.pumpAndSettle();
      expect(find.byType(CencelladaPantalla), findsNothing);
    });
  }

  test('la página va dentro de la app y no pide nada de fuera', () {
    final x = File('assets/cencellada/index.html').readAsStringSync();
    expect(x, contains('cencelladaStart'));
    expect(RegExp(r'(src|href)="https?:|fetch\(|import\(').hasMatch(x), false);
  });
}
