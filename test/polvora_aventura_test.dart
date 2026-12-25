import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_viaje.dart';

import 'ayuda.dart';

/// Juega sola una aventura entera. `ve` mira cómo va después de cada paso.
Viaje recorre(int semilla, Cabeza yo, {Viaje Function(Viaje)? ve}) {
  final z = Random(semilla);
  var v = Viaje(semilla: semilla);
  void sube() {
    for (var x = v.sube; x != null; x = v.sube) {
      final l = v.opcionesDe(x);
      v.aprende(x, l[z.nextInt(l.length)]);
    }
  }

  while (!v.acabado) {
    v.elegida = z.nextInt(v.opciones.length);
    final p = v.parada!;
    if (p.pelea) {
      for (var n = 0;; n++) {
        expect(n, lessThan(40), reason: p.nombre);
        final g = v.partida(p)..listo();
        while (g.arena.ganador == null) {
          g.aplica(piensa(g.arena, g.arena.turno == 0 ? yo : g.cabeza, z));
        }
        g.cierra();
        expect(g.fase, Fase.fin);
        if (v.acaba(g).gana) break;
      }
      sube();
      v.cobra(cartucho: v.premio == 2 ? v.botin.firstOrNull : null, gente: z.nextBool());
    } else if (p.tipo == Tipo.tienda) {
      for (final x in v.genero) {
        if (x.$2 <= v.monedas) v.compra(x);
      }
    } else {
      p.opciones[z.nextInt(p.opciones.length)].hace(v);
      sube();
    }
    v.sigue();
    if (ve != null) v = ve(v);
  }
  return v;
}

/// Toca lo que haya en pantalla hasta pasar `pasos` paradas. Los combates se juegan tocando el tablero.
Future<void> juega(WidgetTester t, Memoria m, {required int pasos, Future<void> Function(String)? foto}) async {
  final z = Random(5);
  bool hay(String k) => clave(k).evaluate().isNotEmpty;
  for (var n = 0; n < 600; n++) {
    final v = AventuraPantalla.guardada(m)!;
    if (v.hecho >= pasos && hay('parada0') || hay('otra_vuelta')) return;
    if (find.byType(PolvoraJuego).evaluate().isNotEmpty) {
      final p = t.widget<PolvoraJuego>(find.byType(PolvoraJuego)).partida;
      if (hay('que_venga')) await toca(t, 'que_venga');
      if (hay('listo')) await toca(t, 'listo');
      await foto?.call('combate');
      while (p.arena.ganador == null) {
        final j = piensa(p.arena, const Cabeza('prueba', 3, 3000, 0), z);
        if (j == pasar) {
          await t.pumpAndSettle();
          continue;
        }
        if (esPoder(j)) await t.tap(clave('poder0'));
        if (esTirada(j) || esForja(j)) {
          await t.tap(clave('forja0'));
          await t.pumpAndSettle();
          await t.tap(clave(esTirada(j) ? 'receta_palanca' : 'receta_${Receta.values[j.$1 - forja].name}'));
          await t.pumpAndSettle();
        } else {
          await t.pump();
          await t.tap(clave(j.$1 < 0 ? 'refuerzo0${-1 - j.$1}' : 'c${j.$1 % poder}'));
        }
        await t.pump();
        final antes = p.arena;
        await t.tap(clave('c${j.$2}'));
        await t.pumpAndSettle();
        // Una explosión se enseña con el primer toque y se hace con el segundo.
        if (identical(p.arena, antes)) await toca(t, 'c${j.$2}');
      }
      await foto?.call('cartel');
      await toca(t, 'ronda');
      continue;
    }
    await foto?.call('pantalla');
    final premio = [for (final c in Cartucho.values) if (hay('premio_${c.name}')) 'premio_${c.name}'];
    await toca(t, hay('sigue') ? 'sigue' : hay('pelea') ? 'pelea' : hay('parada0') ? 'parada0' : premio.isNotEmpty ? premio.first : 'opcion0');
  }
  fail('no avanza');
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });

  group('Partes', () {
    Arena monta1(int partes) => monta(5, 6, [[for (final f in salidaDuelo) Pistolero(0, f, '')], [for (final f in salidaDuelo) Pistolero(0, f, '')]], const [[], []], const [0, 0], 3, Random(2), partes: partes, destino: (terreno: Terreno.feria, refuerzo: null, ley: null));

    test('lo que no se ha visto aún no aparece, ni carga, ni se queda', () {
      final z = Random(4);
      for (var n = 0; n < 12; n++) {
        var a = monta1(Parte.junta(const [Parte.gracia]));
        expect(a.tab, isNot(contains(barril)));
        while (a.ganador == null) {
          a = a.juega(piensa(a, const Cabeza('', 1, 200, 1, .4), z));
          expect(a.cosas, isEmpty);
          expect(a.materiales, [isEmpty, isEmpty]);
          for (final c in a.tab.where(esPieza)) {
            expect(almaDe(c), isNull);
            expect(armaDe(c), isNull);
          }
          expect(a.lista(0) || a.lista(1), isFalse);
          if (a.hechas < Arena.medianoche) expect(a.caidas, 0);
          expect(a.hechas, lessThan(a.cota));
        }
      }
    });

    test('una pieza sola contra tres está vendida, salvo que sea leyenda', () {
      final tres = Arena.dibujada(['p..t', '....', '..P.', 'T..T'], partes: Parte.todas), ev = <Evento>[];
      final fin = tres.juega((12, 0), ev);
      expect(fin.ganador, 0);
      expect(ev.map((e) => e.$1), contains(Suceso.gracia));
      expect(Arena.dibujada(['p..t', '....', '..P.', 'T..T']).juega((12, 0)).ganador, isNull);
    });

    test('en el duelo sencillo se gana a dos rondas, sin tienda ni subasta', () {
      final p = Partida.duelo(personas: 1, semilla: 3, partes: Parte.sencillas), z = Random(1);
      while (p.fase != Fase.fin) {
        p.listo();
        expect(p.destino.ley, isNull);
        while (p.arena.ganador == null) {
          p.aplica(piensa(p.arena, cabezas[0], z));
        }
        p.cierra();
        expect(p.fase, anyOf(Fase.coloca, Fase.fin));
      }
      expect(p.victorias.reduce(max), 2);
      expect(Partida.deJson(jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>).partes, Parte.sencillas);
    });
  });

  group('Aventura', () {
    test('cada combate estrena como mucho una cosa, y al final están todas', () {
      final v = Viaje(semilla: 1);
      var antes = Parte.junta(const [Parte.gracia]);
      for (final (i, c) in capitulos.indexed) {
        for (var n = 0; n < c.pasos.length; n++) {
          final x = v.partesHasta(i, n), nuevas = [for (final p in Parte.values) if (x & ~antes & 1 << p.index != 0) p];
          expect(nuevas.length, lessThan(2), reason: '${c.nombre} $n');
          antes = x;
        }
      }
      expect(antes, Parte.todas);
    });

    test('se llega al final jugando mal o bien, y se guarda y se recupera en cada paso', () {
      for (var s = 0; s < 6; s++) {
        final v = recorre(s, s.isEven ? const Cabeza('novato', 1, 200, 2.2, .4) : const Cabeza('normal', 2, 600, .8), ve: (v) {
          final j = jsonEncode(v.aJson()), w = Viaje.deJson(jsonDecode(j) as Map<String, dynamic>);
          expect(jsonEncode(w.aJson()), j);
          expect(w.vive('Ramona'), isTrue);
          expect({for (final p in w.banda) p.id}.length, w.banda.length);
          expect({for (final p in [...w.banda, ...w.caidos]) p.nombre}.length, w.banda.length + w.caidos.length);
          return w;
        });
        expect(v.tino, inInclusiveRange(0, 10));
      }
    });

    test('quien cae dos veces sin curarse no vuelve; perder no cuesta a nadie', () {
      final v = Viaje(semilla: 2)..elegida = 0;
      Partida g() => v.partida(v.parada!);
      Saldo acaba(int gana, List<String> vivos) {
        final p = g();
        p.arena.tab.fillRange(0, p.arena.tab.length, 0);
        for (final (i, n) in vivos.indexed) {
          p.arena.tab[i] = v.banda.firstWhere((x) => x.nombre == n).codigoDe(0);
        }
        p.arena.ganador = gana;
        return v.acaba(p);
      }

      expect(acaba(1, []).muertos, isEmpty);
      expect(v.banda.length, 3);
      expect(acaba(0, ['Curro']).heridos.map((x) => x.nombre), ['Ramona', 'Pipo']);
      final s = acaba(0, ['Curro']);
      expect(s.muertos.map((x) => x.nombre), ['Pipo']);
      expect(s.heridos.map((x) => x.nombre), ['Ramona']);
      expect(v.habla(const [('Pipo', 'Hola'), ('', 'Nada'), ('Curro', 'Sí')]).map((x) => x.$2), ['Nada', 'Sí']);
    });

    test('la app afloja al perder y espabila al ganar', () {
      final v = Viaje(semilla: 3)..tino = 5..elegida = 0..cap = 1;
      final p = v.partida(v.parada!), antes = v.valorRival(v.parada!);
      p.arena.ganador = 1;
      v.acaba(p);
      expect(v.tino, lessThan(5));
      expect(v.valorRival(v.parada!), lessThanOrEqualTo(antes));
    });

    test('el combate de un día es el mismo para todo el mundo', () {
      for (var d = 20000; d < 20030; d++) {
        final v = Viaje(semilla: d)..cap = d % 5, w = Viaje(semilla: 1)..cap = d % 5;
        expect(jsonEncode(Viaje.reto(d, v).$1.aJson()), jsonEncode(Viaje.reto(d, w).$1.aJson()));
        final (c, b) = Viaje.reto(d, v);
        expect(Partida.suelta(c, b, const [], semilla: d).arena.ganador, isNull);
      }
    });
  });

  group('Pantallas', () {
    for (final (tam, letra) in tamanos) {
      testWidgets('el primer capítulo se juega entero en $tam', (t) async {
        final m = await pon(t, (m) => MaterialApp(home: AventuraPantalla(memoria: m)), tam: tam, letra: letra);
        await juega(t, m, pasos: tam.width == 390 ? 13 : 7);
        expect(t.takeException(), isNull);
        await t.tap(clave('ficha1'));
        await t.pumpAndSettle();
        await toca(t, 'entendido');
      });

      testWidgets('los finales y la vuelta caben en $tam', (t) async {
        final v = recorre(tam.width.round(), const Cabeza('', 2, 600, .8));
        v.marcas.add('prologo');
        SharedPreferences.setMockInitialValues({'polvora_viaje:a_medias': jsonEncode(v.aJson())});
        final m = await pon(t, (m) => MaterialApp(home: AventuraPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'opcion1');
        while (clave('sigue').evaluate().isNotEmpty) {
          await toca(t, 'sigue');
        }
        await toca(t, 'otra_vuelta');
        expect(AventuraPantalla.guardada(m)!.hecho, 0);
      });
    }

    testWidgets('en el primer combate solo se ve lo que hace falta', (t) async {
      final m = await pon(t, (m) => MaterialApp(home: AventuraPantalla(memoria: m)));
      while (clave('pelea').evaluate().isEmpty) {
        await toca(t, clave('sigue').evaluate().isNotEmpty ? 'sigue' : 'parada0');
      }
      await toca(t, 'pelea');
      for (final k in ['listo', 'ley', 'forja0', 'poder0', 'moviola']) {
        expect(clave(k), findsNothing, reason: k);
      }
      expect(find.textContaining('Mecha'), findsNothing);
      expect(find.textContaining('Arrastra una de tus piezas'), findsOneWidget);
      // La moviola deja el tablero como estaba.
      final p = t.widget<PolvoraJuego>(find.byType(PolvoraJuego)).partida, antes = [...p.arena.tab], j = p.arena.jugadas.first;
      await t.tap(clave('c${j.$1}'));
      await t.pump();
      await t.tap(clave('c${j.$2}'));
      await t.pumpAndSettle();
      await toca(t, 'moviola');
      final v = jsonDecode(m.aMedias(AventuraPantalla.combate)!) as Map<String, dynamic>;
      expect(Partida.deJson(v).arena.tab, antes);
      expect(clave('moviola'), findsNothing);
    });

    testWidgets('al salir de la Caja aparece el combate de hoy', (t) async {
      final v = Viaje(semilla: 4)..marcas.add('prologo')..cap = 1;
      SharedPreferences.setMockInitialValues({'polvora_viaje:a_medias': jsonEncode(v.aJson())});
      await pon(t, (m) => MaterialApp(home: PolvoraPantalla(memoria: m)));
      await toca(t, 'retos');
      await toca(t, 'hoy');
      expect(find.byType(PolvoraJuego), findsOneWidget);
    });

    // El golpe final, con cada pieza; en el último caso, la ronda acaba por falta de rivales.
    const remates = [
      ('peón', ['.....', '..p..', '.P...', 'T...T', '.....'], 11),
      ('caballo', ['.....', '..p..', '.....', 'TC..T', '.....'], 16),
      ('alfil', ['.....', '..p..', '.....', 'T...A', '.....'], 19),
      ('torre', ['.....', '..p..', '.....', '..T.T', '.....'], 17),
      ('dama', ['.....', '..p..', '.....', '..D.T', '.....'], 17),
      ('rey', ['.....', '..p..', '..R..', '....T', '.....'], 12),
      ('dos menos', ['.....', 'p.p..', '.....', '..T.T', '.A...'], 17),
    ];
    for (final (i, (n, filas, de)) in remates.indexed) {
      testWidgets('remate: $n', (t) async {
        final c = Combate('Remate', [Pistolero(0, Ficha.peon, '')], lugar: i % 4, partes: Parte.junta(const [Parte.gracia]));
        final p = Partida.suelta(c, [Pistolero(1, Ficha.torre, 'Ramona')], const [], semilla: 3)..listo();
        p.arena = Arena.dibujada(filas, partes: c.partes);
        await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'x')));
        await t.tap(clave('c$de'));
        await t.pump();
        await t.tap(clave('c7'));
        for (var k = 0; k < 80; k++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        await t.pumpAndSettle();
        expect(p.arena.ganador, 0);
        expect(find.text('Seguir'), findsOneWidget);
      });
    }
  });
}
