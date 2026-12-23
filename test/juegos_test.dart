import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/bocado.dart';
import 'package:sobremesa/bocado_reglas.dart';
import 'package:sobremesa/croqueta.dart';
import 'package:sobremesa/croqueta_reglas.dart';
import 'package:sobremesa/main.dart';
import 'package:sobremesa/picante.dart';
import 'package:sobremesa/picante_reglas.dart';

import '../herramientas/equilibrio.dart' show duelo, trucos;
import 'ayuda.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargaLetras);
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
    test('Picante: la app juega siempre legal y ningún truco simple le gana', () {
      final r = Random(2);
      for (var k = 0; k < 300; k++) {
        final m = Mesa([for (var p = 0; p < 2 + k % 4; p++) Jugador(p, humano: false)], r);
        while (m.ganador == null) {
          final c = m.piensa(cerebro);
          expect(c == null ? m.servido != null : c.isNotEmpty && c.length <= maxServidas && !m.obligado, isTrue);
          if (c != null) {
            m.sirve(c);
          } else {
            m.destapa();
            if (m.ganador == null) m.reparte();
          }
        }
      }
      trucos.forEach((nombre, truco) {
        for (var p = 0; p < 5; p++) {
          expect(duelo(cerebro, p, truco, 400), lessThan(50), reason: '$nombre contra $p');
        }
      });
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
      final m = await pon(t, (m) => MaterialApp(home: Bocado(retos, 0, m)), tam: tam, letra: letra);
      for (final (i, r) in retos.indexed) {
        for (final c in r.solucion) {
          await toca(t, 'c$c');
        }
        expect(m.estrellas('bocado', i), 3);
        if (i < 39) await toca(t, 'siguiente');
      }
    });
    testWidgets('Croqueta: los 40 casos seguidos a $tam x$letra', (t) async {
      final m = await pon(t, (m) => MaterialApp(home: Croqueta(planos, 0, m)), tam: tam, letra: letra);
      for (final (i, p) in planos.indexed) {
        for (var q = 0; q < 5; q++) {
          if (i.isEven) {
            await arrastra(t, 'figura$q', 'c${p.sitios[q]}');
          } else {
            await toca(t, 'figura$q');
            await toca(t, 'c${p.sitios[q]}');
          }
        }
        await toca(t, 'resolver');
        expect(m.estrellas('croqueta', i), 3);
        if (i < 39) await toca(t, 'siguiente');
      }
    });
    testWidgets('Picante: partidas enteras a $tam x$letra', (t) async {
      for (final (s, sillas) in [{0: true, 4: false}, {0: true, 1: true}, {0: true, 2: false, 3: false}, {0: true, 1: true, 2: false, 3: false, 4: false}].indexed) {
        final m = await pon(t, (m) => MaterialApp(key: ValueKey(s), home: Picante(sillas: sillas, memoria: m, cerebro: cerebro, azar: Random(s))), tam: tam, letra: letra);
        final antes = m.jugadas, r = Random(s);
        for (var k = 0; clave('otra').evaluate().isEmpty; k++) {
          expect(k, lessThan(900), reason: 'la partida no acaba');
          bool activo(String b) => clave(b).evaluate().isNotEmpty && (t.widget(clave(b)) as dynamic).alTocar != null;
          if (activo('soy')) {
            await toca(t, 'soy');
          } else if (activo('ronda')) {
            await toca(t, 'ronda');
          } else if (activo('destapar') && r.nextInt(3) == 0) {
            await toca(t, 'destapar');
          } else {
            if (clave('mano0').evaluate().isNotEmpty) await toca(t, 'mano0');
            if (activo('servir')) {
              await toca(t, 'servir');
            } else if (activo('destapar')) {
              await toca(t, 'destapar');
            } else {
              await t.pump(const Duration(milliseconds: 1400));
            }
          }
          await t.pump(const Duration(milliseconds: 100));
        }
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(m.jugadas - antes, sillas.containsValue(false) ? 1 : 0, reason: 'solo cuentan las partidas contra la app');
      }
    });
    testWidgets('Portada, niveles y sillas a $tam x$letra', (t) async {
      await pon(t, (m) => App(contenido, m), tam: tam, letra: letra);
      await toca(t, 'plato');
      expect(find.text('Resuelve antes el caso anterior'), findsWidgets);
      await toca(t, 'caso0');
      expect(clave('sigue'), findsOneWidget);
      await t.tap(find.byTooltip('Volver'));
      await t.pumpAndSettle();
      await toca(t, 'sueltos');
      await toca(t, 'nivel2');
      expect(clave('figura0'), findsOneWidget);
      for (var v = 0; v < 3; v++) {
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
      }
      await toca(t, 'bocado');
      await toca(t, 'mesa0');
      expect(find.textContaining('Hace horas'), findsOneWidget);
      Navigator.of(t.element(clave('sigue'))).pop();
      await t.pumpAndSettle();
      await toca(t, 'sueltos');
      await toca(t, 'nivel2');
      expect(clave('c0'), findsOneWidget);
      for (var k = 0; k < 3; k++) {
        Navigator.of(t.element(find.byType(Scaffold).last)).pop();
        await t.pumpAndSettle();
      }
      for (final (j, dentro) in [('migas', 'mitad0a'), ('ultimo', 'persona0')]) {
        await toca(t, j);
        await toca(t, 'nivel2');
        expect(clave(dentro), findsOneWidget);
        await t.tap(find.byTooltip('Cómo se juega'));
        await t.pumpAndSettle();
        await toca(t, 'entendido');
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
        await toca(t, 'nivel3');
        expect(clave(dentro), findsNothing, reason: 'el nivel 4 debe estar cerrado');
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
      }
      await toca(t, 'picante');
      await toca(t, 'rival4');
      expect(find.textContaining('miente lo justo'), findsOneWidget);
      await toca(t, 'modopersona');
      await toca(t, 'repartir');
      expect(clave('soy'), findsOneWidget, reason: 'entre personas, el móvil empieza tapado');
      expect(clave('mano0'), findsNothing);
      await t.tap(find.byTooltip('Volver'));
      await t.pumpAndSettle();
      await toca(t, 'modogrupo');
      await toca(t, 'silla0');
      expect(find.text('Falta al menos una persona'), findsOneWidget);
      await toca(t, 'silla0');
      expect((t.widget(clave('repartir')) as dynamic).alTocar, isNull);
    });
  }

  testWidgets('Ajedrez: deshacer es gratis y la pista cuesta una estrella', (t) async {
    final m = await pon(t, (m) => MaterialApp(home: Bocado(retos, 20, m)));
    final malo = Tablero.de(retos[20]).bocados.where((x) => x != retos[20].solucion.first).firstOrNull;
    if (malo != null) {
      await toca(t, 'c$malo');
      await toca(t, 'deshacer');
      await toca(t, 'c$malo');
    }
    await toca(t, 'pista');
    for (final c in retos[20].solucion) {
      await toca(t, 'c$c');
    }
    expect(m.estrellas('bocado', 20), 2);
  });

  testWidgets('Croqueta: no deja repetir fila, fallar señala fichas y las pistas resuelven', (t) async {
    final m = await pon(t, (m) => MaterialApp(home: Croqueta(planos, 5, m)));
    final p = planos[5], libres = [for (var x = 0; x < 25; x++) if (!p.cosas.containsKey(x)) x];
    await toca(t, 'figura0');
    await toca(t, 'c${libres.first}');
    final misma = libres.skip(1).firstWhere((x) => x ~/ 5 == libres.first ~/ 5);
    await toca(t, 'figura1');
    await toca(t, 'c$misma');
    expect(find.textContaining('ya ocupa esa fila'), findsOneWidget);
    await toca(t, 'figura1');
    await toca(t, 'c${libres.first}');
    for (var k = 0; k < 5; k++) {
      if ((t.widget(clave('resolver')) as dynamic).alTocar == null) await toca(t, 'pista');
    }
    await toca(t, 'resolver');
    expect(m.estrellas('croqueta', 5), 1);
  });

  testWidgets('Croqueta: una colocación falsa marca las fichas que no cuadran', (t) async {
    await pon(t, (m) => MaterialApp(home: Croqueta(planos, 5, m)));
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
      await toca(t, 'figura$q');
      await toca(t, 'c${malo![q]}');
    }
    await toca(t, 'resolver');
    expect(find.bySemanticsLabel('No cuadra'), findsNWidgets(p.fallos(malo!).length));
  });
}
