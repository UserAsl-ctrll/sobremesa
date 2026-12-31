import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_centauro_reglas.dart';
import 'package:sobremesa/polvora_misiones_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_viaje.dart';

import 'ayuda.dart';

const _nada = '........';

/// Lo que pasa en el tablero tiene que tener causa y verse venir.
void main() {
  test('cada batalla trae una sola cosa especial, y no se repite la de antes', () {
    final especiales = {for (final b in Batalla.values) ...b.trae};
    for (var n = 0; n < 60; n++) {
      final b = Batalla.toca(n), partes = b.partes(n), hay = [for (final x in especiales) if (hayParte(partes, x)) x];
      expect(hay, isNotEmpty, reason: '$n');
      expect(b.trae, containsAll(hay));
      // La suerte, solo el día que se estrena.
      expect(b == Batalla.feria, n == 6);
      if (n > 10) expect(b, isNot(Batalla.toca(n - 1)));
    }
  });

  test('nada cae del cielo sin marcarse dos jugadas antes', () {
    var caen = 0;
    for (var s = 0; s < 20; s++) {
      final z = Random(s);
      var a = Partida.grande(personas: 2, semilla: s, partes: Batalla.values[s % 6].partes(99)).arena;
      for (var n = 0; n < 80 && a.ganador == null; n++) {
        final ev = <Evento>[], l = [for (final m in a.jugadas) if (!esEscoge(m)) m];
        final m = l.isEmpty ? a.jugadas.first : l[z.nextInt(l.length)], b = a.juega(m, ev);
        for (final (q, i, _, c) in ev) {
          if (q == Suceso.aparece) {
            caen++;
            expect(a.viene, i * 16 + c);
          }
          // Lo que matan los aviones, los drones y los tanques estaba marcado al empezar el turno.
          if (q == Suceso.bombardea) expect(a.bombas, isNotEmpty);
        }
        expect(Arena.deJson(jsonDecode(jsonEncode(b.aJson())) as Map<String, dynamic>).viene, b.viene);
        expect(b.vuelta().vuelta().viene, b.viene);
        a = b;
      }
    }
    expect(caen, greaterThan(50));
  });

  test('quien esté en la marca se queda lo que cae', () {
    final a = Arena.dibujada(['r.......', _nada, _nada, _nada, 'T.......', _nada, _nada, '.......R'], partes: Parte.junta(const [Parte.rey, Parte.cosas]))
      ..paraCosa = 1
      ..viene = 33 * 16 + Cosa.manzana.index;
    final b = a.juega((32, 33));
    expect((esForzudo(b.tab[33]), b.viene, b.cosas.length), (true, -1, 0));
  });

  test('un barril que puede reventar junto a alguien se avisa', () {
    final a = Arena.dibujada(['t......r', _nada, _nada, _nada, '*.......', '.C......', _nada, '.......R'], partes: Parte.junta(const [Parte.rey, Parte.barriles]));
    expect(a.amenazadas(0), isEmpty);
    expect(a.deRebote(0), {41});
  });

  test('en las misiones y en la aventura el poder también se anuncia', () {
    var sueltos = 0;
    final v = Viaje(semilla: 3);
    final (reto, banda) = Viaje.reto(9, v);
    final todas = Combate(reto.nombre, reto.ejercito, ancho: 6, alto: 6, partes: Parte.junta(const [Parte.poderes, Parte.almas]), tino: 5);
    for (var s = 0; s < 24; s++) {
      final p = s.isEven ? mision(Mision.values[s ~/ 2 % 3], 9, semilla: s) : (Partida.suelta(todas, banda, const [], semilla: s)..listo()), z = Random(s);
      for (var n = 0; n < 90 && p.arena.ganador == null; n++) {
        final a = p.arena, m = piensa(a, a.turno == 1 ? p.cabeza : const Cabeza('', 1, 200, .6), z);
        if (a.turno == 1 && esPoder(m)) {
          sueltos++;
          expect((m.$1 - poder, m.$2), (a.quienApunta, a.blanco));
        }
        p.aplica(m);
      }
    }
    expect(sueltos, greaterThan(3));
  });

  test('el móvil anuncia quién va a soltar su poder y contra quién, y solo suelta ese', () {
    var sueltos = 0, avisos = 0, veces = 0;
    for (var s = 0; s < 14; s++) {
      final p = Partida.grande(personas: 1, semilla: s, tino: 6, partes: Batalla.animas.partes(99)), z = Random(s);
      for (var n = 0; n < 120 && p.arena.ganador == null; n++) {
        final a = p.arena, m = piensa(a, a.turno == 1 ? p.cabeza : const Cabeza('', 1, 200, .6), z);
        if (a.turno == 1 && esPoder(m)) {
          sueltos++;
          expect((m.$1 - poder, m.$2), (a.quienApunta, a.blanco));
        }
        if (a.turno == 0 && a.apunta >= 0) {
          veces++;
          avisos += a.deRebote(0).length;
          expect(Arena.deJson(jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>).apunta, a.apunta);
        }
        p.aplica(m);
      }
    }
    expect(sueltos, greaterThan(3));
    // Avisar de todo es no avisar de nada.
    expect(avisos / veces, lessThan(5));
  });

  test('un poder que el móvil no ha anunciado no da jaque', () {
    final a = Arena.dibujada(['r..t....', _nada, _nada, _nada, _nada, '...P....', _nada, '...R....'], partes: Parte.junta(const [Parte.rey, Parte.poderes]))..cargas[1] = Arena.cargaLlena;
    expect(a.jaque(0), isTrue);
    expect((a.copia()..apunta = -2).jaque(0), isFalse);
    expect((a.copia()..preparaPoder(1)).quienApunta, 3);
  });

  group('entre dos personas', () {
    final partes = Parte.junta(const [Parte.rey, Parte.poderes, Parte.aviso]);
    Arena con(List<String> l) => Arena.dibujada(l, partes: partes)..cargas[0] = Arena.cargaLlena;
    // La torre blanca apunta a la dama por la columna.
    final l = ['r.......', '...d....', _nada, _nada, _nada, _nada, '...T....', 'R.......'];
    test('un poder se marca, se avisa y sale cuando el otro ya ha jugado', () {
      final ev = <Evento>[], a = con(l), m = a.jugadas.firstWhere((m) => esPoder(m) && m.$1 == poder + 51), b = a.juega(m, ev);
      expect(ev.map((e) => e.$1), [Suceso.apunta]);
      expect([b.turno, b.quienApunta, b.cargas[0], b.amago], [1, 51, 0, true]);
      expect(b.deRebote(1), contains(11));
      expect(Arena.deJson(jsonDecode(jsonEncode(b.aJson())) as Map<String, dynamic>).apunta, b.apunta);
      // Quien no se aparta, cae.
      final c = b.juega((0, 1));
      expect([c.tab[11], c.apunta, c.bajas[0], c.turno], [0, -1, 1, 0]);
      expect(c.cargas[0], 0, reason: 'lo que mata un poder no recarga a quien lo ha soltado');
      // Quien se aparta, no; y si se comen a quien apuntaba, no hay poder.
      final d = b.juega((11, 12)), e = b.juega((11, 51));
      expect([d.bajas[0], d.apunta], [0, -1]);
      expect([e.bajas[0], e.apunta, bandoDe(e.tab[51])], [0, -1, 1]);
    });
    test('el rey apuntado está en jaque, y puede salir', () {
      final a = con(['...r....', _nada, _nada, _nada, _nada, _nada, '...T....', 'R.......']), b = a.juega(a.jugadas.firstWhere((m) => esPoder(m) && m.$1 == poder + 51));
      expect(b.jaque(1), isTrue);
      expect(b.juega((3, 2)).ganador, isNull);
    });
    test('los dos pueden tener un poder a la vez y no se pisan', () {
      final a = con(['r......t', '...d....', _nada, _nada, _nada, _nada, '...T...P', 'R.......'])..cargas[1] = Arena.cargaLlena;
      final b = a.juega(a.jugadas.firstWhere((m) => esPoder(m) && m.$1 == poder + 51)), c = b.juega(b.jugadas.firstWhere((m) => esPoder(m) && m.$1 == poder + 7));
      expect(c.tab[11], 0);
      expect([c.quienApunta, c.turno, c.amago], [7, 0, true]);
      final d = c.juega((56, 57));
      expect([d.tab[55], d.apunta], [0, -1]);
    });
  });

  test('en el tablero pequeño, cada batalla trae solo lo suyo, a dos rondas y sin tienda', () {
    for (final b in Batalla.cortas) {
      final partes = b.partesCorta | Parte.junta(const [Parte.aviso]);
      expect(Batalla.de(partes), b);
      for (var s = 0; s < 6; s++) {
        final p = Partida.duelo(personas: 2, semilla: s, partes: partes), z = Random(s);
        expect([p.grande, p.sencilla, p.rondasDuelo], [false, true, 2]);
        while (p.fase != Fase.fin) {
          expect(p.fase, isIn([Fase.coloca, Fase.juega]));
          expect(p.destino.ley == null, b != Batalla.ley);
          if (b != Batalla.polvorin) expect(p.arena.tab, isNot(contains(barril)));
          if (p.fase == Fase.coloca) {
            p.listo();
            continue;
          }
          while (p.arena.ganador == null) {
            final a = p.arena, l = a.jugadas.where(esPoder).toList(), m = l.isNotEmpty && z.nextBool() ? l.first : piensa(a, cabezas[0], z);
            expect(porQue(a, m), isNotEmpty);
            p.aplica(m);
          }
          p.cierra();
        }
        expect(p.victorias, contains(2));
      }
    }
    final todo = Partida.duelo(personas: 2, semilla: 1, partes: Parte.todas | Parte.junta(const [Parte.aviso]));
    expect([todo.sencilla, todo.rondasDuelo], [false, 3]);
  });

  test('partidas cortas: cada tablero del asalto trae lo suyo, y el móvil solo suelta el poder que ha anunciado', () {
    var sueltos = 0;
    final vistas = <Batalla>{};
    void juega(Partida p, Random z) {
      while (p.arena.ganador == null) {
        final a = p.arena, m = a.turno == 1 ? piensa(a, p.cabeza, z) : piensa(a, cabezas[2], z);
        if (a.turno == 1 && esPoder(m)) {
          sueltos++;
          expect((m.$1 - poder, m.$2), (a.quienApunta, a.blanco));
        }
        expect(porQue(a, m), isNotEmpty);
        p.aplica(m);
      }
    }

    for (var s = 0; s < 4; s++) {
      final p = Partida.asalto(nivel: 0, semilla: s), z = Random(s);
      while (p.fase != Fase.fin) {
        final b = p.batalla!;
        vistas.add(b);
        expect(p.arena.partes, p.partesTablero);
        expect(p.destino.ley == null, b != Batalla.ley);
        if (b == Batalla.polvorin) expect(p.arena.tab, contains(barril));
        if (!p.esJefe) expect(p.partesTablero, b.partesCorta);
        p.listo();
        juega(p, z);
        p.cierra();
        if (p.fase != Fase.tienda) continue;
        p.compraSola(z);
        p.sigue();
      }
    }
    expect(vistas, {Batalla.polvorin, Batalla.animas, Batalla.fragua, Batalla.ley});
    for (var s = 0; s < 14; s++) {
      final p = Partida.duelo(personas: 1, nivel: 1, semilla: s, partes: Batalla.animas.partesCorta), z = Random(s);
      p.listo();
      juega(p, z);
    }
    expect(sueltos, greaterThan(3));
  });

  testWidgets('con tu amigo, una batalla cada vez, también en la revancha', (t) async {
    SharedPreferences.setMockInitialValues({'polvora_escuela': 1});
    final m = Memoria(await SharedPreferences.getInstance());
    await t.pumpWidget(MaterialApp(home: ConAlguienPantalla(memoria: m)));
    await t.pumpAndSettle();
    final vistas = <String>{};
    for (var n = 0; n < 5; n++) {
      m.ponNumero('polvora_duos', n);
      vistas.add(Batalla.entreDos(n).nombre);
    }
    expect(vistas.length, 5);
    m.ponNumero('polvora_duos', 0);
    expect(find.text('Batalla: ${Batalla.entreDos(0).nombre}'), findsOneWidget);
    Future<Partida> juega() async {
      await t.ensureVisible(find.byKey(const ValueKey('duo')));
      await t.tap(find.byKey(const ValueKey('duo')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      return t.widget<PolvoraJuego>(find.byType(PolvoraJuego)).partida;
    }

    final p = await juega();
    expect([Batalla.de(p.partes), hayParte(p.partes, Parte.aviso), m.numero('polvora_duos', 0)], [Batalla.entreDos(0), true, 1]);
    expect(m.numero('polvora_batalla_duo', 0), 0);
    // Y en el pequeño, igual. El bombardeo solo está en el grande: si estaba elegido, sale la que toque.
    m
      ..ponNumero('polvora_tablero', 1)
      ..ponNumero('polvora_batalla_duo', Batalla.guerra.index + 1);
    await t.pumpWidget(MaterialApp(key: UniqueKey(), home: ConAlguienPantalla(memoria: m)));
    await t.pumpAndSettle();
    final toca = Batalla.entreDos(1, corta: true);
    expect(find.text('Batalla: ${toca.nombre}'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('batalla')));
    await t.tap(find.byKey(const ValueKey('batalla')));
    await t.pumpAndSettle();
    expect(find.text('Bombardeo'), findsNothing);
  });

  test('una carta solo se usa si gana claramente a una jugada normal', () {
    var cartas = 0, turnos = 0;
    for (var s = 0; s < 4; s++) {
      var a = Partida.grande(personas: 1, semilla: s, partes: Batalla.guerra.partes(99)).arena..salida = [[], []];
      for (var n = 0; n < 24 && a.ganador == null; n++) {
        final m = piensa(a, const Cabeza('', 2, 600, 0), Random(n));
        turnos++;
        if (esGuerra(m)) cartas++;
        a = a.juega(m);
      }
    }
    expect(cartas / turnos, lessThan(.3));
  });

  test('el móvil cuenta por qué ha hecho lo que ha hecho', () {
    Arena con(List<String> f, [List<int>? monedas]) => Arena.dibujada(f, turno: 1, partes: Parte.junta(const [Parte.rey, Parte.arsenal, Parte.barriles]))..monedas = monedas ?? [0, 0];
    final a = con(['r......t', _nada, '.c......', _nada, _nada, _nada, _nada, 'R......T'], [0, 20]);
    expect(porQue(a, (7, 63)), 'Come tu torre');
    expect(porQue(a, (guerra + Ataque.dron.index, 63)), 'Un dron apunta a tu torre');
    expect(porQue(a, (17, 32), Estilo.cazador), 'Acerca su caballo a tu rey');
    expect(porQue(a, (17, 2), Estilo.muralla), 'Cubre a su rey con su caballo');
    // Siempre dice algo corto, en cualquier jugada de cualquier batalla.
    for (final b in Batalla.values) {
      final z = Random(b.index);
      var x = Partida.grande(personas: 1, semilla: 5, partes: b.partes(99)).arena;
      for (var n = 0; n < 60 && x.ganador == null; n++) {
        final m = x.jugadas[z.nextInt(x.jugadas.length)];
        if (!esEscoge(m)) expect(porQue(x, m, Estilo.values[n % 3]).length, inInclusiveRange(4, 62));
        x = x.juega(m);
      }
    }
  });

  testWidgets('la batalla se ve en el menú, se elige, y se juega con ella', (t) async {
    SharedPreferences.setMockInitialValues({'polvora_grandes': 40});
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
    late Memoria m;
    await pon(t, (x) => MaterialApp(home: PolvoraPantalla(memoria: m = x)));
    expect(find.text('Batalla: ${Batalla.toca(40).nombre}'), findsOneWidget);
    await toca(t, 'batalla');
    await toca(t, 'batalla_fragua');
    expect(find.text('Batalla: Fragua'), findsOneWidget);
    final p = partidaGrande(m);
    expect((hayParte(p.partes, Parte.forja), hayParte(p.partes, Parte.arsenal), hayParte(p.partes, Parte.almas)), (true, false, false));
    m.ponNumero('polvora_racha', 5);
    m.ponNumero('polvora_cartas', 0);
    expect(tratosDe(m).length, 3);
  });
}
