import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/bancales.dart';
import 'package:sobremesa/bancales_reglas.dart';
import 'package:sobremesa/bancales_subida.dart';
import 'package:sobremesa/memoria.dart';

import 'ayuda.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BancalesJuego.quieto = true;
  });

  testWidgets('se pone, el rival responde, y la partida se guarda', (t) async {
    final p = Partida(Modo.subida, tablero(subida[0], const [], 1), piensa: 10);
    final m = await pon(t, (m) => MaterialApp(home: BancalesJuego(partida: p, memoria: m)));
    await toca(t, 'b12');
    expect(p.monte.hechas, 0, reason: 'el primer toque solo enseña');
    await toca(t, 'b12');
    expect(p.monte.hechas, 2);
    expect(p.monte.turno, 0);
    final q = Partida.lee(m.aMedias('bancales'))!;
    expect(q.monte.tab, p.monte.tab);
    expect(q.modo, Modo.subida);
  });

  testWidgets('una carta se ve antes de usarla y luego toca poner piedra', (t) async {
    final p = Partida(Modo.subida, tablero(subida[2], const [Naipe(Carta.alzar)], 1), paso: 2, piensa: 10);
    await pon(t, (m) => MaterialApp(home: BancalesJuego(partida: p, memoria: m)));
    final antes = [...p.monte.alto];
    await toca(t, 'carta0');
    await toca(t, 'b14');
    expect(p.monte.alto, antes);
    await toca(t, 'haz');
    expect(p.monte.alto, isNot(antes));
    expect(p.monte.turno, 0);
    expect(p.monte.agua[0], aguaInicial - 2);
    expect(find.byKey(const ValueKey('carta0')), findsNothing);
  });

  testWidgets('la idea propone una jugada legal y se gasta', (t) async {
    final p = Partida(Modo.suelta, suelta(6, 3), piensa: 10);
    await pon(t, (m) => MaterialApp(home: BancalesJuego(partida: p, memoria: m)));
    await t.tap(find.byTooltip('Pedir una idea: quedan 3'));
    await t.pumpAndSettle();
    expect(p.ideas, 2);
    await toca(t, 'haz');
    expect(p.monte.hechas, greaterThan(0));
  });

  testWidgets('dos en el móvil: turnos, pasar los dos y recuento', (t) async {
    final p = Partida(Modo.duo, suelta(6, 3));
    final m = await pon(t, (m) => MaterialApp(home: BancalesJuego(partida: p, memoria: m)));
    await toca(t, 'b14');
    await toca(t, 'haz');
    expect(p.monte.turno, 1);
    await toca(t, 'pasar');
    await toca(t, 'pasar');
    expect(find.byKey(const ValueKey('fin')), findsOneWidget);
    expect(m.aMedias('bancales'), isNull);
    expect(nivelDe(m), 1, reason: 'entre dos no cambia nada');
    await toca(t, 'otra');
    expect(find.byKey(const ValueKey('fin')), findsNothing);
  });

  testWidgets('la subida entera: premios, cumbre y vuelta a empezar', (t) async {
    late Memoria m;
    await pon(t, (x) {
      m = x;
      return const SizedBox();
    });
    Partida en() => Partida(Modo.subida, tablero(subida[pasoDe(m)], manoDe(m), 1), paso: pasoDe(m));
    apunta(m, en(), false);
    expect(m.numero('bancales_derrotas', 0), 1);
    expect(pasoDe(m), 0);
    for (var k = 0; k < subida.length; k++) {
      expect(pasoDe(m), k);
      expect(premioPendiente(m), k >= pasoCartas, reason: 'paso $k');
      if (premioPendiente(m)) {
        expect([for (final x in premios(m)) x.codigo], [for (final x in premios(m)) x.codigo], reason: 'salir y entrar no cambia lo que se ofrece');
        cogePremio(m, premios(m).first);
        expect(manoDe(m).length, inInclusiveRange(1, maxCartas));
      }
      apunta(m, en(), true);
      expect(m.numero('bancales_derrotas', 0), 0);
    }
    expect(cumbresDe(m), 1);
    expect(pasoDe(m), pasoCartas);
    expect(manoDe(m), isEmpty);
    expect(premioPendiente(m), isTrue);
  });

  testWidgets('partida suelta: el nivel sube y baja', (t) async {
    late Memoria m;
    await pon(t, (x) {
      m = x;
      return const SizedBox();
    });
    final p = Partida(Modo.suelta, suelta(6, 1));
    apunta(m, p, false);
    expect(nivelDe(m), 1);
    apunta(m, p, true);
    expect(nivelDe(m), 2);
  });

  // Partidas enteras a dedo: nunca se queda colgada ni en un turno que no es.
  for (final semilla in [1, 2, 3, 4]) {
    testWidgets('partida entera $semilla', (t) async {
      final z = Random(semilla), p = Partida(Modo.subida, tablero(subida[3], [const Naipe(Carta.viento), Naipe(Carta.values[semilla])], semilla), paso: 3, piensa: 8);
      final m = await pon(t, (m) => MaterialApp(home: BancalesJuego(partida: p, memoria: m)));
      for (var k = 0; k < 160 && !p.monte.acabada; k++) {
        expect(p.monte.turno, 0);
        final (c, a, b) = Cabeza(p.monte, 30, z).piensa().jugada;
        if (c < 0 && a < 0) {
          await toca(t, 'pasar');
          continue;
        }
        if (c >= 0) await toca(t, 'carta$c');
        if (a >= 0) await toca(t, 'b$a');
        if (b >= 0) await toca(t, 'b$b');
        await toca(t, 'haz');
      }
      expect(p.monte.acabada, isTrue);
      expect(find.byKey(const ValueKey('fin')), findsOneWidget);
      expect(m.numero('bancales_derrotas', 0) == 1 || pasoDe(m) == 4, isTrue);
    });
  }
}
