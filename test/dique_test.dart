/// Lo que Dique le pide al móvil. Las reglas del juego se prueban en `dique/`, con `npm test`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/dique.dart';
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

  Future<Memoria> entra(WidgetTester t, {Size tam = const Size(360, 740), String? partida}) async {
    if (partida != null) SharedPreferences.setMockInitialValues({'dique:a_medias': partida});
    t.view.physicalSize = tam;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = Memoria(await SharedPreferences.getInstance());
    Sonido.activo = true;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => DiquePantalla(memoria: m))), child: const Text('abre')))));
    await t.tap(find.text('abre'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    return m;
  }

  testWidgets('abre la página, le da la partida y guarda lo que le manda', (t) async {
    final m = await entra(t, partida: '{"tick":5,"x":"con \\"comillas\\""}');
    expect(Visor.ultimo.abierto, ['assets/dique/index.html']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    Visor.ultimo.dice('{"t":"ready"}');
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final x = Visor.ultimo.hecho.single, o = jsonDecode(x.substring('diqueStart('.length, x.length - 1)) as Map;
    expect(o['save'], '{"tick":5,"x":"con \\"comillas\\""}');
    expect(o['muted'], false);
    Visor.ultimo.dice(jsonEncode({'t': 'save', 's': 'nueva', 'day': 6}));
    expect(m.aMedias('dique'), 'nueva');
    expect(m.numero('dique_dias', 0), 6);
    // Si la colonia cae, no queda nada que seguir, pero sí la marca.
    Visor.ultimo.dice(jsonEncode({'t': 'save', 's': null, 'day': 4}));
    expect(m.aMedias('dique'), null);
    expect(m.numero('dique_dias', 0), 6);
    Visor.ultimo.dice('{"t":"mute","v":true}');
    expect(Sonido.activo, false);
    Visor.ultimo.dice('{"t":"mute","v":true}');
    expect(Sonido.activo, false);
  });

  testWidgets('atrás pregunta primero al juego, y la página puede salir', (t) async {
    await entra(t);
    Visor.ultimo.dice('{"t":"ready"}');
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(DiquePantalla), findsOneWidget);
    expect(Visor.ultimo.hecho.last, contains('dique.back()'));
    Visor.ultimo.dice('{"t":"exit"}');
    await t.pumpAndSettle();
    expect(find.byType(DiquePantalla), findsNothing);
  });

  testWidgets('al dejar la app en segundo plano, guarda', (t) async {
    await entra(t);
    Visor.ultimo.dice('{"t":"ready"}');
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(Visor.ultimo.hecho.last, 'dique.keep()');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  for (final tam in const [Size(320, 568), Size(360, 740)]) {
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
      expect(find.byType(DiquePantalla), findsNothing);
    });
  }

  test('la página va dentro de la app y no pide nada de fuera', () {
    final x = File('assets/dique/index.html').readAsStringSync();
    expect(x, contains('diqueStart'));
    expect(RegExp(r'(src|href)="https?:|fetch\(|import\(').hasMatch(x), false);
  });
}
