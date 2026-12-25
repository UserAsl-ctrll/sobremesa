import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_cuaderno.dart';
import 'package:sobremesa/polvora_hazanas.dart';
import 'package:sobremesa/polvora_escena.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_viaje.dart';

import 'ayuda.dart';

Set<Hazana> saca(Arena a, Jugada m) {
  final ev = <Evento>[], fin = a.juega(m, ev);
  return hazanas(a, m, ev, fin, a.turno);
}

/// Un combate con el tablero que se diga. Ramona es la torre y Curro el peón.
Partida monta1(List<String> filas, {int? partes}) {
  final c = Combate('Prueba', [Pistolero(0, Ficha.peon, '')], partes: partes ?? Parte.junta(const [Parte.barriles]));
  final p = Partida.suelta(c, [Pistolero(1, Ficha.torre, 'Ramona'), Pistolero(2, Ficha.peon, 'Curro')], const [], semilla: 3)..listo();
  p.arena = Arena.dibujada(filas, partes: c.partes);
  for (var i = 0; i < p.arena.tab.length; i++) {
    final x = p.arena.tab[i];
    if (esPieza(x) && bandoDe(x) == 0) p.arena.tab[i] = x | (fichaDe(x) == Ficha.torre ? 1 : 2) << 15;
  }
  return p;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });

  group('Hallazgos', () {
    final sencillo = Parte.junta(const [Parte.barriles]);
    test('cada uno salta con lo suyo, y no con una jugada cualquiera', () {
      Arena a(List<String> l, {int? partes}) => Arena.dibujada(l, partes: partes ?? sencillo);
      expect(saca(a(['p...', '....', '....', 'T..p']), (12, 8)), isEmpty);
      expect(saca(a(['.pp.', '.*p.', '....', '.T.p']), (13, 5)), {Hazana.tres});
      expect(saca(a(['.p..p', '.*.*.', '.....', '.T..p']), (16, 6)), isNot(contains(Hazana.domino)));
      expect(saca(a(['.p..p', '.**..', '.....', '.T..p']), (16, 6)), contains(Hazana.domino));
      expect(saca(a(['.d..p', '..P..', '.....', '.....']), (7, 1)), containsAll([Hazana.david]));
      expect(saca(a(['....p', '..P..', '.....', '.....']), (7, 2)), contains(Hazana.corona));
      expect(saca(a(['.p...', '.....', '.....', '.T...']), (16, 1)), {Hazana.sola});
      expect(saca(a(['.pp.', '.*P.', '....', '.T.p']), (13, 5)), contains(Hazana.propio));
      expect(saca(a(['....', 'pp..', '....', 'T..d'])..cosas.clear(), (12, 4)), isNot(contains(Hazana.david)));
      final f = a(['pp..', '....', '....', 'T..p'], partes: Parte.todas)..materiales[0] = [2, 2, 2];
      final j = f.jugadas.firstWhere((m) => m.$1 == forja + Receta.bastion.index);
      expect(saca(f, j), contains(Hazana.forja));
    });

    test('jugando de verdad salen casi todos, y ninguno se repite como nuevo', () {
      final z = Random(8), vistos = <Hazana>{};
      for (var s = 0; s < 60; s++) {
        final p = Partida.duelo(personas: 1, semilla: s);
        for (var n = 0; n < 3 && p.fase != Fase.fin; n++) {
          p.listo();
          while (p.arena.ganador == null) {
            final a = p.arena, ev = <Evento>[], m = piensa(a, const Cabeza('', 1, 120, 1.5, .1), z), fin = p.aplica(m, ev);
            vistos.addAll(hazanas(a, m, ev, fin, a.turno));
          }
          p.ronda++;
          p.prepara();
        }
      }
      expect(Hazana.values.toSet().difference(vistos), isEmpty);
    });
  });

  group('Decisiones que vuelven', () {
    Viaje en(int paso) => Viaje(semilla: 5)..cap = 1..paso = paso..elegida = 0;
    void gana(Viaje v) {
      final p = v.partida(v.parada!);
      for (var i = 0; i < p.arena.tab.length; i++) {
        if (esPieza(p.arena.tab[i]) && bandoDe(p.arena.tab[i]) == 1) p.arena.tab[i] = 0;
      }
      p.arena.ganador = 0;
      v.acaba(p);
    }

    for (final libre in [true, false]) {
      test(libre ? 'a quien dejas ir a casa vuelve a ayudar' : 'a quien haces pagar vuelve a vengarse', () {
        final v = en(0);
        gana(v);
        final antes = v.monedas, gente = v.banda.length;
        v.cobra(libre: libre);
        expect(v.monedas - antes, libre ? 0 : 3);
        final q = v.cuentas.single.quien;
        v.sigue();
        expect(v.visita, isNull);
        v
          ..paso = 2
          ..elegida = 0;
        // Se guarda y se recupera.
        final w = Viaje.deJson(jsonDecode(jsonEncode(v.aJson())) as Map<String, dynamic>);
        expect(w.visita!.quien.nombre, q.nombre);
        final p = w.partida(w.parada!), lado = p.ejercitos[libre ? 0 : 1];
        expect(lado.where((x) => x.nombre == q.nombre), hasLength(1));
        expect(p.arena.tab.where((c) => esPieza(c) && p.quienEs(c)?.nombre == q.nombre && bandoDe(c) == (libre ? 0 : 1)), hasLength(1));
        gana(w);
        expect(w.cuentas, isEmpty);
        expect(w.banda.length, gente + (libre ? 1 : 0));
        expect(w.cronica.any((t) => t.contains(q.nombre)), isTrue);
      });
    }

    test('se abre una aventura guardada antes de que existiera todo esto', () {
      final j = jsonDecode(jsonEncode(en(2).aJson())) as Map<String, dynamic>;
      ['vuelta', 'apuesta', 'cronica', 'cuentas'].forEach(j.remove);
      final v = Viaje.deJson(j);
      expect((v.vuelta, v.apuesta, v.cronica.length, v.cuentas.length), (0, false, 0, 0));
      gana(v);
    });

    test('la apuesta se cobra o se pierde, y solo si se ha hecho', () {
      for (final (apuesta, limpio, dif) in [(true, true, 6), (true, false, -3), (false, true, 0)]) {
        final v = en(0)..monedas = 5..apuesta = apuesta;
        v.cap = 1;
        final p = v.partida(v.parada!), r = v.encargo!;
        expect(p.reto, apuesta ? r : null);
        p.marcas = limpio ? Marcas(3, 0, 2, 1, 0) : Marcas(40, 4);
        p.arena.ganador = 0;
        final s = v.acaba(p);
        expect(v.monedas, 5 + s.monedas + dif);
        expect(s.apuesta, apuesta ? limpio : null);
        expect(v.apuesta, isFalse);
      }
    });

    test('la segunda vuelta trae ley en cada combate, todo abierto y a Ramona con lo suyo', () {
      final v = Viaje(semilla: 1)..tino = 8;
      v.banda.first
        ..rasgos.add(Rasgo.jinete)
        ..bajas = 12;
      final w = Viaje.otra(v, semilla: 2);
      expect((w.vuelta, w.banda.first.nombre, w.banda.first.rasgos.single), (1, 'Ramona', Rasgo.jinete));
      expect(w.partes, Parte.todas);
      for (w.cap = 0; w.cap < capitulos.length; w.cap++) {
        for (w.paso = 0; w.paso < w.capitulo.pasos.length; w.paso++) {
          w.elegida = 0;
          if (!w.parada!.pelea) continue;
          final p = w.partida(w.parada!);
          expect(p.destino.ley, isNotNull);
          expect([0, 1].every((b) => p.arena.cuantas(b) > 0), isTrue, reason: '${w.parada!.nombre} ${p.destino.ley}');
        }
      }
    });
  });

  test('el repaso encuentra la jugada que regaló la torre, y propone algo mejor', () {
    final a = Arena.dibujada(['..t..', '.....', '.....', '.....', 'T...P'], partes: sencillas), b = Arena.dibujada(['..t..', '.....', '.....', '.....', 'P...P'], partes: sencillas);
    final r = tropiezo([(a, (20, 22)), (b, (20, 15))], b)!;
    expect((r.n, r.hecha), (0, (20, 22)));
    expect(r.mejor, isNot((20, 22)));
    expect(r.coste, greaterThan(2));
    expect(tropiezo([], b), isNull);
  });

  test('el cuaderno responde a lo que importa', () async {
    late Cuaderno c;
    final m = Memoria(await SharedPreferences.getInstance());
    c = Cuaderno(m)..abre(DateTime(2026, 1, 1, 10));
    c
      ..mueve(DateTime(2026, 1, 1, 10, 0, 42))
      ..empieza('El taller')
      ..acaba('El taller', false, const Duration(seconds: 90));
    c = Cuaderno(m)..abre(DateTime(2026, 1, 2, 9));
    final t = c.resumen.join(' ');
    expect(t, contains('Tardó 42 s'));
    expect(t, contains('2 veces, en 2 días'));
    expect(t, contains('El taller (1)'));
    expect(t, contains('tras perder en El taller (1)'));
    expect(c.informe, contains('El taller: 1, 0, 1, 0, 1 min 30 s, 0'));
    c.borra();
    expect(Cuaderno(m).resumen.single, contains('Todavía'));
  });

  group('El dedo', () {
    testWidgets('arrastrar mueve; soltar donde no se puede la devuelve', (t) async {
      final p = monta1(['p...p', '.....', '.....', '.....', 'T...P']);
      await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'x')));
      Offset en(int i) => t.getCenter(clave('c$i'));
      Future<void> lleva(int de, int a) async {
        final g = await t.startGesture(en(de));
        await t.pump(const Duration(milliseconds: 20));
        for (var k = 1; k <= 6; k++) {
          await g.moveTo(Offset.lerp(en(de), en(a), k / 6)!);
          await t.pump(const Duration(milliseconds: 16));
        }
        await g.up();
        await t.pump();
      }

      await lleva(20, 11);
      await t.pumpAndSettle();
      expect(p.arena.hechas, 0);
      expect(fichaDe(p.arena.tab[20]), Ficha.torre);
      // Sigue elegida: basta tocar.
      expect(find.textContaining('Ramona'), findsWidgets);
      // Con una pieza rival no se arrastra nada.
      await lleva(0, 5);
      expect(p.arena.hechas, 0);
      await lleva(20, 0);
      await t.pumpAndSettle();
      expect(p.arena.bajas[0], 1);
      expect(t.takeException(), isNull);
    });

    test('el imán: gana la casilla buena que se roza, nunca la propia ni una lejana', () {
      int a(double x, double y) => Escena.apunta(x, y, 5, 5, 20, {15, 21});
      expect(a(.5, 3.5), 15);
      expect(a(.9, 2.95), 15);
      expect(a(.5, 4.1), 20);
      expect(a(2.5, 2.5), 12);
      expect(a(1.5, 5.1), 21);
      expect(a(4, 9), -1);
    });

    testWidgets('tras perder se ve dónde se torció y se puede volver', (t) async {
      final p = monta1(['t.t', '...', '...', 'T.P'], partes: Parte.junta(const [Parte.gracia]));
      await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'x')));
      // La peor jugada posible, hasta perder.
      while (clave('ronda').evaluate().isEmpty) {
        final q = t.state(find.byType(PolvoraJuego));
        expect(q.mounted, isTrue);
        final a = p.arena, m = valora(a, const Cabeza('', 2, 800, 9999), Random(1)).last.$2;
        await t.tap(clave('c${m.$1}'));
        await t.pump();
        final antes = p.arena;
        await t.tap(clave('c${m.$2}'));
        await t.pumpAndSettle();
        // Una explosión se enseña con el primer toque y se hace con el segundo.
        if (identical(p.arena, antes)) await toca(t, 'c${m.$2}');
        expect(a.hechas, lessThan(60));
      }
      expect(p.arena.ganador, 1);
      await toca(t, 'repaso');
      expect(find.text('Aquí se torció'), findsOneWidget);
      await toca(t, 'habia');
      await toca(t, 'volver_ahi');
      expect(clave('ronda'), findsNothing);
      // Vuelve a tocarte: sale tu turno o una pista.
      expect(clave('repaso'), findsNothing);
      expect(find.textContaining(RegExp('Te toca|Te amenazan|Pista')), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });

  group('Pantallas', () {
    for (final (tam, letra) in tamanos) {
      testWidgets('álbum, cuaderno, apuesta y visita caben en $tam', (t) async {
        final v = Viaje(semilla: 5)
          ..marcas.add('prologo')
          ..cap = 1
          ..paso = 2
          ..monedas = 9;
        v.cuentas.add(Cuenta(Pistolero(0, Ficha.alfil, 'Cuervo'), false, 1, 'La merienda de los muertos'));
        SharedPreferences.setMockInitialValues({'polvora_viaje:a_medias': jsonEncode(v.aJson()), 'polvora_album': 0x1fff});
        final m = await pon(t, (m) => MaterialApp(home: PolvoraPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'mas');
        for (final k in ['album', 'cuaderno']) {
          await toca(t, k);
          expect(t.takeException(), isNull);
          await t.tap(find.byTooltip('Volver'));
          await t.pumpAndSettle();
        }
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
        await toca(t, 'retos');
        await toca(t, 'aventura');
        await toca(t, 'parada0');
        while (clave('pelea').evaluate().isEmpty) {
          await toca(t, 'sigue');
        }
        expect(find.textContaining('Cuervo ha vuelto'), findsOneWidget);
        await toca(t, 'apuesta');
        expect(AventuraPantalla.guardada(m)!.apuesta, isTrue);
        await toca(t, 'pelea');
        expect(t.takeException(), isNull);
      });
    }
  });
}

final sencillas = Parte.junta(const [Parte.barriles]);
