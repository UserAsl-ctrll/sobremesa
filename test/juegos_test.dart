import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/bocado.dart';
import 'package:sobremesa/bocado_reglas.dart';
import 'package:sobremesa/croqueta.dart';
import 'package:sobremesa/croqueta_reglas.dart';
import 'package:sobremesa/main.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/picante.dart';
import 'package:sobremesa/picante_reglas.dart';
import 'package:sobremesa/sonido.dart';

final _n = jsonDecode(File('assets/niveles.json').readAsStringSync()) as Map<String, dynamic>;
final retos = leeRetos(_n), planos = leePlanos(_n);
const tamanos = [(Size(320, 568), 1.0), (Size(360, 740), 1.5), (Size(390, 844), 1.0), (Size(820, 1180), 1.0)];

Future<Memoria> _pon(WidgetTester t, Widget Function(Memoria) w, {Size tam = const Size(390, 844), double letra = 1}) async {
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

Finder _k(String k) => find.byKey(ValueKey(k));
Future<void> _toca(WidgetTester t, String k) async {
  await t.ensureVisible(_k(k));
  await t.pumpAndSettle();
  await t.tap(_k(k));
  await t.pumpAndSettle();
}

Future<void> _arrastra(WidgetTester t, String a, String b) async {
  await t.ensureVisible(_k(a));
  await t.pumpAndSettle();
  final g = await t.startGesture(t.getCenter(_k(a)));
  await g.moveBy(const Offset(0, -25));
  await t.pump();
  await g.moveTo(t.getCenter(_k(b)));
  await t.pump();
  await g.up();
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final f in ['Figtree', 'BagelFatOne']) {
      await (FontLoader(f)..addFont(Future.value(File('assets/fuentes/$f.ttf').readAsBytesSync().buffer.asByteData()))).load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Reglas', () {
    test('Cada reto de ajedrez tiene un único camino', () {
      expect(retos, hasLength(40));
      for (final r in retos) {
        expect(Tablero.de(r).explora().soluciones, [r.solucion]);
      }
    });
    test('Lo comido manda dos bocados después', () {
      const t = Tablero(0, Pieza.torre, Pieza.alfil, {4: Pieza.caballo, 12: Pieza.rey}, {});
      final a = t.come(4);
      expect((a.ahora, a.luego), (Pieza.alfil, Pieza.caballo));
      expect(t.bocados, {4});
      expect(a.bocados, {12});
    });
    test('Cada plano se resuelve razonando y con un culpable', () {
      expect(planos, hasLength(40));
      for (final p in planos) {
        final r = p.razona()!;
        expect({for (final s in r.pasos) s.quien: s.casilla}, {for (var q = 0; q < 5; q++) q: p.sitios[q]});
        expect(p.unCulpable(p.sitios) && p.fallos(p.sitios).isEmpty && !Plano.repite(p.sitios), isTrue);
      }
    });
    test('Picante: el picante se lo come quien toca y el doble pica dos veces', () {
      for (final (cartas, come, n) in [([(a: 0, b: 1)], 1, 1), ([(a: 0, b: 0)], 1, 2), ([(a: 2, b: 1)], 0, 1), ([(a: 0, b: 0), (a: 2, b: 2)], 0, 1)]) {
        final m = Mesa([Jugador(0, humano: true), Jugador(1, humano: true)], Random(1))..turno = 0..plato = 0;
        m.jugadores[0].mano = [...cartas, (a: 3, b: 3)];
        m.sirve(cartas);
        final d = m.destapa();
        expect((d.come, d.picantes, m.jugadores[come].picantes), (come, n, n));
      }
    });
  });

  for (final (tam, letra) in tamanos) {
    testWidgets('Ajedrez: los 40 niveles seguidos a $tam x$letra', (t) async {
      final m = await _pon(t, (m) => MaterialApp(home: Bocado(retos, 0, m)), tam: tam, letra: letra);
      for (final (i, r) in retos.indexed) {
        for (final c in r.solucion) {
          await _toca(t, 'c$c');
        }
        expect(m.estrellas('bocado', i), 3);
        if (i < 39) await _toca(t, 'siguiente');
      }
    });
    testWidgets('Croqueta: los 40 casos seguidos a $tam x$letra', (t) async {
      final m = await _pon(t, (m) => MaterialApp(home: Croqueta(planos, 0, m)), tam: tam, letra: letra);
      for (final (i, p) in planos.indexed) {
        for (var q = 0; q < 5; q++) {
          if (i.isEven) {
            await _arrastra(t, 'figura$q', 'c${p.sitios[q]}');
          } else {
            await _toca(t, 'figura$q');
            await _toca(t, 'c${p.sitios[q]}');
          }
        }
        await _toca(t, 'resolver');
        expect(m.estrellas('croqueta', i), 3);
        if (i < 39) await _toca(t, 'siguiente');
      }
    });
    testWidgets('Picante: partidas enteras a $tam x$letra', (t) async {
      for (final (s, sillas) in [{0: true, 2: false, 3: false}, {0: true, 1: true}, {0: true, 1: true, 2: false, 3: false, 4: false}].indexed) {
        final m = await _pon(t, (m) => MaterialApp(key: ValueKey(s), home: Picante(sillas: sillas, memoria: m, azar: Random(s))), tam: tam, letra: letra);
        final antes = m.jugadas, r = Random(s);
        for (var k = 0; m.jugadas == antes; k++) {
          expect(k, lessThan(900), reason: 'la partida no acaba');
          bool activo(String b) => _k(b).evaluate().isNotEmpty && (t.widget(_k(b)) as dynamic).alTocar != null;
          if (activo('soy')) {
            await _toca(t, 'soy');
          } else if (activo('ronda')) {
            await _toca(t, 'ronda');
          } else if (activo('destapar') && r.nextInt(3) == 0) {
            await _toca(t, 'destapar');
          } else {
            if (_k('mano0').evaluate().isNotEmpty) await _toca(t, 'mano0');
            if (activo('servir')) {
              await _toca(t, 'servir');
            } else if (activo('destapar')) {
              await _toca(t, 'destapar');
            } else {
              await t.pump(const Duration(milliseconds: 1400));
            }
          }
          await t.pump(const Duration(milliseconds: 100));
        }
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(_k('otra'), findsOneWidget);
      }
    });
    testWidgets('Portada, niveles y sillas a $tam x$letra', (t) async {
      await _pon(t, (m) => App(retos, planos, m), tam: tam, letra: letra);
      for (final (j, dentro) in [('bocado', 'c0'), ('croqueta', 'figura0')]) {
        await _toca(t, j);
        await _toca(t, 'nivel2');
        expect(_k(dentro), findsOneWidget);
        await t.tap(find.byTooltip('Cómo se juega'));
        await t.pumpAndSettle();
        await t.tapAt(const Offset(10, 10));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
        await _toca(t, 'nivel3');
        expect(_k(dentro), findsNothing, reason: 'el nivel 4 debe estar cerrado');
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
      }
      await _toca(t, 'picante');
      await _toca(t, 'silla0');
      expect(find.text('Falta al menos una persona'), findsOneWidget);
      await _toca(t, 'silla0');
      expect((t.widget(_k('repartir')) as dynamic).alTocar, isNull);
    });
  }

  testWidgets('Ajedrez: deshacer es gratis y la pista cuesta una estrella', (t) async {
    final m = await _pon(t, (m) => MaterialApp(home: Bocado(retos, 20, m)));
    final malo = Tablero.de(retos[20]).bocados.where((x) => x != retos[20].solucion.first).firstOrNull;
    if (malo != null) {
      await _toca(t, 'c$malo');
      await _toca(t, 'deshacer');
      await _toca(t, 'c$malo');
    }
    await _toca(t, 'pista');
    for (final c in retos[20].solucion) {
      await _toca(t, 'c$c');
    }
    expect(m.estrellas('bocado', 20), 2);
  });

  testWidgets('Croqueta: no deja repetir fila, fallar señala fichas y las pistas resuelven', (t) async {
    final m = await _pon(t, (m) => MaterialApp(home: Croqueta(planos, 5, m)));
    final p = planos[5], libres = [for (var x = 0; x < 25; x++) if (!p.cosas.containsKey(x)) x];
    await _toca(t, 'figura0');
    await _toca(t, 'c${libres.first}');
    final misma = libres.skip(1).firstWhere((x) => x ~/ 5 == libres.first ~/ 5);
    await _toca(t, 'figura1');
    await _toca(t, 'c$misma');
    expect(find.textContaining('ya ocupa esa fila'), findsOneWidget);
    await _toca(t, 'figura1');
    await _toca(t, 'c${libres.first}');
    for (var k = 0; k < 5; k++) {
      if ((t.widget(_k('resolver')) as dynamic).alTocar == null) await _toca(t, 'pista');
    }
    await _toca(t, 'resolver');
    expect(m.estrellas('croqueta', 5), 1);
  });

  testWidgets('Croqueta: una colocación falsa marca las fichas que no cuadran', (t) async {
    await _pon(t, (m) => MaterialApp(home: Croqueta(planos, 5, m)));
    final p = planos[5];
    List<int>? malo;
    void busca(List<int> h) {
      if (malo != null) return;
      if (h.length == 5) {
        if (p.fallos(h).isNotEmpty) malo = h;
        return;
      }
      for (var x = 0; x < 25; x++) {
        if (!p.cosas.containsKey(x) && !Plano.repite([...h, x])) busca([...h, x]);
      }
    }

    busca([]);
    for (var q = 0; q < 5; q++) {
      await _toca(t, 'figura$q');
      await _toca(t, 'c${malo![q]}');
    }
    await _toca(t, 'resolver');
    expect(find.bySemanticsLabel('No cuadra'), findsNWidgets(p.fallos(malo!).length));
  });
}
