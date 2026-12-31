import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_centauro_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart';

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
