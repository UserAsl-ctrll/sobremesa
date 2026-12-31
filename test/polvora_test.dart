import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_escena.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';
import 'medidas.dart';

const dibuja = Arena.dibujada;

String mira(Arena a) => [for (var i = 0; i < a.tab.length; i++) a.tab[i] == 0 ? '.' : (a.tab[i] == barril ? '*' : (bandoDe(a.tab[i]) == 0 ? 'PCATDR' : 'pcatdr')[tipoDe(a.tab[i]) - 1])].join();
Set<int> van(Arena a, int i) => {for (final m in a.jugadas) if (m.$1 == i) m.$2};

Jugada enOtroHilo((Arena, Cabeza) x) => piensa(x.$1, x.$2, Random(1));

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.enHilo = false;
  });
  setUp(() => SharedPreferences.setMockInitialValues({'flutter.polvora_escuela': 1}));

  group('Reglas', () {
    test('las piezas se mueven como en el ajedrez y matar es ocupar la casilla', () {
      expect(van(dibuja(['...', 'p.p', '.P.', '...']), 7), {4, 3, 5});
      expect(van(dibuja(['...', '.p.', '.P.', '...']), 7), isEmpty, reason: 'de frente no dispara');
      expect(van(dibuja(['....', '....', 'C...']), 8), {1, 6});
      final ev = <Evento>[], a = dibuja(['t.p', '...', 'T..']).juega((6, 0), ev);
      expect(mira(a), 'T.p......');
      expect(ev.map((e) => e.$1), [Suceso.dispara, Suceso.muere, Suceso.alma, Suceso.mueve]);
      expect(a.ganador, isNull);
      expect(dibuja(['t..', '...', 'T..']).juega((6, 0)).ganador, 0);
    });
    test('un barril mata alrededor, encadena con otro y quien dispara no se mueve', () {
      final a = dibuja(['p*p.', '.*..', '....', '.T.p']).juega((13, 5));
      expect(mira(a), '.............T.p');
      expect(a.bajas[0], 2);
    });
    test('el suelo avisa, cae a los diez turnos sin bajas y una baja lo retrasa', () {
      var a = dibuja(['....', '....', '....', 'T..t'], mecha: 1);
      expect(a.agrietadas, [0, 1, 2]);
      a = a.juega((12, 8));
      expect([for (var i = 0; i < 4; i++) a.hueco(i)], [true, true, true, false]);
      expect(a.mecha, Arena.mechaCorta);
      expect(dibuja(['t...', '...p', '....', 'T...'], mecha: 1).juega((12, 0)).caidas, 0);
      expect(van(a..turno = 0, 8), isNot(contains(0)), reason: 'no se puede parar en un hueco');
    });
    test('sin jugadas se pasa turno', () => expect(dibuja(['p..', 'P..', '...', '...']).jugadas, [pasar]));
    test('un peón al fondo se hace dama', () => expect(mira(dibuja(['...', 'P..', '..p']).juega((3, 0))), 'D.......p'));
    test('cada cartucho hace lo que dice', () {
      Arena j(List<String> f, Jugada m, List<Cartucho> c, {List<Cartucho> c1 = const []}) => dibuja(f, c0: c, c1: c1).juega(m);
      expect(mira(j(['..p', '.p.', 'A..'], (6, 4), [Cartucho.mira])), '..p...A..');
      expect(van(dibuja(['...', '.p.', 'A..'], c0: [Cartucho.mira]), 6), {4, 3, 7});
      expect(mira(j(['p..', 'p..', 'T..'], (6, 3), [Cartucho.canon])), 'p.....T..');
      expect(mira(j(['p.p', 'p..', 'T..'], (6, 3), [Cartucho.perforante])), '..pT.....');
      expect(mira(j(['pp..', '....', 'C..t'], (8, 1), [Cartucho.perdigones])), '.C.........t');
      expect(j(['p.p', '...', 'T..'], (6, 0), [Cartucho.doble]).turno, 0);
      expect(mira(j(['p.p', '...', 'T.P'], (6, 0), const [], c1: [Cartucho.granada])), '..p.....P');
      expect(van(dibuja(['...', 'pP.', '...'], c0: [Cartucho.botas]), 4), {1, 3, 5});
      expect(van(dibuja(['...', '...', '...', 'P.p'], c0: [Cartucho.ascenso]), 9), {6, 3});
      expect(mira(j(['..p', '...', 'P..'], (6, 3), [Cartucho.ascenso])), '..pD.....');
      expect(van(dibuja(['...', '.p.', 'C..'], c0: [Cartucho.herradura]), 6), {1, 5, 3, 7});
      expect(dibuja(['p..', '...', '...', 'T..'], c0: [Cartucho.paracaidas], r0: [Ficha.peon]).jugadas.where((m) => m.$1 == -1).length, 10);
      expect(dibuja(['p..', '...', '...', 'T..'], r0: [Ficha.peon]).jugadas.where((m) => m.$1 == -1).length, 5);
      expect(van(dibuja(['..p', '...', 'R..'], c0: [Cartucho.pistolero]), 6), {3, 4, 7, 2});
      expect(mira(j(['p..', '*..', 'TT.'], (6, 3), [Cartucho.piromano])), '......TT.');
      expect(mira(j(['pt..', '....', 'C..t'], (8, 1), [Cartucho.perdigones])), '.C.........t');
      expect(mira(j(['d.p', '...', 'T..'], (6, 0), const [], c1: [Cartucho.matrioska])), 't.p...T..');
      expect(van(dibuja(['...', '.p.', '.P.'], c0: [Cartucho.bayoneta]), 7), {4});
      expect(van(dibuja(['...p', '....', 'P...'], c0: [Cartucho.ultimo]), 8), {4, 1, 6});
      final z = Random(1), con = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [Cartucho.chaleco.bit | Cartucho.reclutas.bit, 0], 0, z);
      expect(con.tab.where(conChaleco).length, 3);
      expect(con.reservas[0].length, 2);
      final i = con.tab.indexWhere(conChaleco);
      con.tab[i - 5] = codigo(1, Ficha.torre);
      final r = (con..turno = 1).juega((i - 5, i));
      expect([r.bajas, conChaleco(r.tab[i]), tipoDe(r.tab[i])], [[0, 0], false, 1]);
    });
    test('cada poder hace lo suyo, vacía la carga y no la recarga con sus propias bajas', () {
      Arena suelta(List<String> f, int i, int z) {
        final a = dibuja(f, carga: Arena.cargaLlena), m = (poder + i, z);
        expect(a.jugadas, contains(m), reason: '$f $i $z');
        final n = a.juega(m);
        expect(n.cargas[0], lessThan(3));
        return n;
      }

      expect(mira(suelta(['.p..', 'pp..', '....', 'P..t'], 12, 5)), '............P..t');
      expect(mira(suelta(['.p.p', 'p...', '....', 'C..t'], 12, 5)), '.p.p.C.........t'.replaceRange(1, 2, '.'), reason: 'cae en medio');
      expect(mira(suelta(['...p', '..p.', '.P..', 'A..t'], 12, 6)), '.........P..A..t');
      expect(mira(suelta(['p..', 'p..', 'T.t'], 6, 3)), '......T.t');
      final d = suelta(['p.p', '...', 'D..'], 6, 0);
      expect([mira(d), conChaleco(d.tab[6])], ['..p...D..', true]);
      final k = suelta(['p..', '...', 'R..'], 6, 7);
      expect([mira(k), conChaleco(k.tab[7]), k.turno], ['p.....RP.', true, 0]);
      expect(dibuja(['p..', '...', 'T..']).jugadas.any(esPoder), isFalse);
    });
    test('quien mata se queda con el alma de su última víctima y suma sus movimientos', () {
      var a = dibuja(['c..p', '....', '....', 'T..t']).juega((12, 0));
      expect([almaDe(a.tab[0]), fichaDe(a.tab[0])], [Ficha.caballo, Ficha.torre]);
      a.turno = 0;
      expect(van(a, 0), {1, 2, 3, 4, 8, 12, 6, 9}, reason: 'torre y caballo a la vez, sin repetir');
      expect(a.jugadas.where((m) => m.$1 == 0).length, 8);
      a = a.juega((0, 3));
      expect(almaDe(a.tab[3]), Ficha.peon, reason: 'la nueva sustituye a la anterior');
      // Las 42 formas: las casillas a las que llega son la unión de las dos piezas.
      for (final f in Ficha.values) {
        for (final alma in [null, ...Ficha.values]) {
          Set<int> desde(int c) => van(dibuja(['.....', '.....', '.....', '.....', '....p'])..tab[12] = c, 12);
          expect(desde(codigo(0, f, alma: alma)), {...desde(codigo(0, f)), if (alma != null) ...desde(codigo(0, alma))}, reason: '$f $alma');
        }
      }
    });
    test('el alma mejora el poder y se gasta: las 42 variantes', () {
      Arena suelta(Ficha f, Ficha? alma) {
        final a = dibuja(['p.p.p', 'pp.pp', '.....', 'P....', '...P.'], carga: Arena.cargaLlena)..tab[12] = codigo(0, f, alma: alma);
        for (final i in [5, 6, 8, 9]) {
          a.tab[i] |= 16;
        }
        final z = const [2, 7, 6, 7, 6, 7][f.index];
        // Con la dinamita y el cañonazo hace falta alguien con chaleco en medio.
        if (f == Ficha.torre || f == Ficha.peon) a.tab[7] = codigo(1, Ficha.peon, chaleco: true);
        final m = (poder + 12, z);
        expect(a.jugadas, contains(m), reason: '$f $alma');
        final n = a.juega(m), en = f == Ficha.caballo ? 7 : 12;
        expect(almaDe(n.tab[en]), isNull, reason: 'se gasta');
        return n;
      }

      for (final f in Ficha.values) {
        final base = suelta(f, null);
        for (final alma in Ficha.values) {
          final n = suelta(f, alma), en = f == Ficha.caballo ? 7 : 12;
          switch (alma) {
            case Ficha.peon:
              expect(n.tab.where((c) => c != 0 && bandoDe(c) == 1).fold<int>(0, (s, c) => s + (conChaleco(c) ? 2 : 1)), lessThan(base.tab.where((c) => c != 0 && bandoDe(c) == 1).fold<int>(0, (s, c) => s + (conChaleco(c) ? 2 : 1))), reason: '$f');
            case Ficha.caballo:
              expect(n.turno, 0);
              if (f == Ficha.rey) expect(fichaDe(n.tab[7]), Ficha.caballo);
            case Ficha.alfil:
              f == Ficha.rey ? expect(fichaDe(n.tab[7]), Ficha.alfil) : expect(n.bajas[0], greaterThan(base.bajas[0]), reason: '$f');
            case Ficha.torre:
              expect(conChaleco(n.tab[en]), isTrue, reason: "$f");
            case Ficha.dama:
              expect(n.cargas[0], 2);
            case Ficha.rey:
              expect(n.cuantas(0), base.cuantas(0) + 1);
          }
        }
      }
      expect(Mejora.de(Ficha.rey, Ficha.caballo), contains('caballo'));
    });
    test('hay una receta para cada tres materiales, y todas se pueden forjar', () {
      final vistas = <Receta>{};
      for (var x = 0; x < 3; x++) {
        for (var y = x; y < 3; y++) {
          for (var w = y; w < 3; w++) {
            final m = [for (final k in [x, y, w]) Resto.values[k]], a = dibuja(['p...', '....', '....', '....', 'T...'], m0: m);
            final r = a.recetas(0).toList();
            expect(r, hasLength(1), reason: '$m');
            vistas.add(r.first);
            final l = a.jugadas.where(esForja).toList();
            expect(l, isNotEmpty);
            final n = a.juega(l.first);
            expect(n.materiales[0], r.first.crea == null ? [Resto.polvora.index] : isEmpty, reason: 'se gastan; el bombardeo, al matar, devuelve una pólvora');
            if (r.first.crea case final f?) {
              final c = n.tab[l.first.$2];
              expect([fichaDe(c), almaDe(c), conChaleco(c), bandoDe(c), l.first.$2 ~/ 4 >= 3], [f, r.first.alma, r.first.chaleco, 0, true]);
              expect(n.cuantas(0), r.first == Receta.pareja ? 3 : 2);
            } else {
              expect(n.ganador, 0, reason: 'el bombardeo mata');
            }
            expect(n.ganador != null || (n.turno == 0) == (r.first.pide[2] > 1), isTrue, reason: 'con dos hierros no gasta turno');
          }
        }
      }
      expect(vistas, hasLength(Receta.values.length));
    });
    test('los materiales salen de cómo se juega, y caben cuatro', () {
      final a = dibuja(['p.pc', '....', 'T..T'], m0: [Resto.polvora, Resto.polvora, Resto.hierro, Resto.hierro]);
      final n = a.juega((8, 0));
      expect(n.materiales, [[1, 2, 2, 0], []], reason: 'el tiro da hueso y echa lo más antiguo; un peón no deja hierro');
      final o = (n..turno = 0).juega((11, 3));
      expect([o.materiales[0], o.materiales[1], o.rachas[0]], [[2, 0, 0, 1], [2], 2], reason: 'hueso, y pólvora por la racha');
      expect(dibuja(['pp.p', '.*..', '...T', '.T..']).juega((13, 5)).materiales[0], [1], reason: 'el barril da pólvora');
      final tres = (dibuja(['p.pt', '....', 'T..T'])..rachas[0] = 2).juega((8, 0));
      expect([tres.rachas[0], tres.cargas[0]], [3, Arena.cargaLlena]);
      expect((dibuja(['p..', '...', 'T..'])..rachas[0] = 2).juega((6, 7)).rachas[0], 0);
      final frio = (dibuja(['p..', '...', 'T..'], c0: [Cartucho.frio])..rachas[0] = 2).juega((6, 7));
      expect(frio.rachas[0], 2);
      expect((frio..turno = 0).juega((7, 6)).rachas[0], 0);
    });
    test('los cartuchos nuevos hacen lo que dicen', () {
      final z = Random(1), con = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [Cartucho.coleccionista.bit, 0], 0, z);
      expect(con.materiales, [[0, 2], []]);
      final y = dibuja(['p...', '....', '....', '....', '....', 'T...'], c0: [Cartucho.yunque], m0: [Resto.hueso, Resto.hueso, Resto.hueso]);
      expect({for (final m in y.jugadas) if (esForja(m)) m.$2 ~/ 4}, {2, 3, 4, 5});
      final r = (dibuja(['t..', '...', 'C.P'], c0: [Cartucho.relicario])..tab[6] = codigo(0, Ficha.caballo, alma: Ficha.dama)..turno = 1).juega((0, 6));
      expect([fichaDe(r.tab[6]), almaDe(r.tab[6]), bandoDe(r.tab[6]), r.bajas[1]], [Ficha.peon, null, 0, 1]);
    });
    test('pasada la medianoche nada enciende la mecha y ninguna ronda pasa de la cota', () {
      expect((dibuja(['p.p', '...', 'T..'], mecha: 2)..hechas = Arena.medianoche).juega((6, 0)).mecha, 1);
      final z = Random(4);
      for (var s = 0; s < 300; s++) {
        var a = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [z.nextInt(1 << 22), z.nextInt(1 << 22)], z.nextInt(3), z, tren: s.isEven);
        var n = 0;
        while (a.ganador == null) {
          final l = a.jugadas;
          a = a.juega(l[z.nextInt(l.length)]);
          expect(a.tab.every((c) => c == 0 || c == barril || (c & 7) < 7), isTrue);
          expect(++n, lessThanOrEqualTo(a.cota));
        }
      }
    });
    test('en el asalto, lo que se forja y sobrevive se queda en la banda con su nombre', () {
      final p = Partida.asalto(semilla: 5)..listo();
      p.arena = dibuja(['p....', '.....', '.....', '.....', 'T....'], m0: [Resto.hueso, Resto.hueso, Resto.polvora]);
      p.aplica(p.arena.jugadas.firstWhere(esForja));
      expect(p.forjados.single.f, Ficha.caballo);
      final n = Partida.deJson(jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>);
      expect(jsonEncode(n.aJson()), jsonEncode(p.aJson()));
      n
        ..arena.turno = 0
        ..aplica((20, 0))
        ..cierra();
      expect(n.ejercitos[0].map((x) => x.nombre), contains(p.forjados.single.nombre));
    });
    test('una baja carga un punto y perder una pieza, dos', () => expect(dibuja(['p.p', '...', 'T..']).juega((6, 0)).cargas, [1, 2]));
    test('el tren avisa, arrolla su fila entera y cambia de vía', () {
      final a = dibuja(['....', '....', 'p.Pp', '....', '....', 'T...'], via: 2, faltan: 1).juega((20, 21));
      expect(mira(a), '.....................T..');
      expect([a.via, a.faltan, a.ganador], [1, Arena.cadaTren, 0]);
    });
    test('las piezas conservan nombre y bajas, y las caídas pasan a la enfermería', () {
      final p = Partida.asalto(semilla: 9), todos = {for (final x in p.ejercitos[0]) x.nombre};
      expect(todos.length, 6);
      p.listo();
      while (p.arena.ganador == null) {
        p.aplica(piensa(p.arena, p.arena.turno == 0 ? cabezas[3] : cabezas[0], Random(1)));
      }
      final muertas = p.arena.bajas[1];
      expect([for (final x in p.ejercitos[0]) x.bajas].fold(0, (a, b) => a + b), greaterThan(0));
      expect(p.proezas, isNotEmpty);
      p.cierra();
      // El refuerzo de la ronda no tiene nombre: si cae, no va a la enfermería.
      expect(p.caidos[0].length, inInclusiveRange(muertas - 1, muertas));
      expect({for (final x in [...p.ejercitos[0], ...p.reservas[0], ...p.caidos[0]]) x.nombre}, todos);
    });
    test('la subasta la gana quien más pone, y en empate quien perdió', () {
      Partida nueva() {
        final p = Partida.duelo(personas: 2, semilla: 3)..fase = Fase.juega;
        p.arena = dibuja(['p...', '....', 'T...']);
        p.aplica((8, 0));
        p.cierra();
        return p;
      }

      // Pone primero quien perdió, el bando 1.
      for (final (uno, cero, gana) in [(5, 3, 1), (1, 3, 0), (2, 2, 1)]) {
        final p = nueva();
        expect([p.fase, p.fondos, p.quien], [Fase.subasta, [3, 5], 1]);
        final lote = p.lote!;
        p.puja(uno);
        expect(p.quien, 0);
        p.puja(cero);
        expect(p.ganaPuja, gana);
        p.adjudica();
        expect(p.cartuchos[gana], [lote]);
        expect(p.fondos, gana == 1 ? [3, 5 - uno] : [3 - cero, 5]);
        expect([p.fase, p.quien], [Fase.tienda, 1]);
      }
    });
    test('toda partida acaba, aunque se juegue al azar', () {
      final z = Random(5);
      for (var n = 0; n < 400; n++) {
        List<Cartucho> c() => ([...Cartucho.values]..shuffle(z)).take(5).toList();
        var a = monta(6, 7, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [anonimos([Ficha.dama]), anonimos([Ficha.rey])], [Partida.mascara(c()), Partida.mascara(c())], 4, z, tren: n.isEven), k = 0;
        while (a.ganador == null) {
          a = a.juega(a.jugadas[z.nextInt(a.jugadas.length)]);
          expect(++k, lessThan(900));
        }
      }
    });
    test('en cualquier dificultad la app remata si puede', () {
      for (final c in cabezas) {
        for (var s = 0; s < 10; s++) {
          final a = dibuja(['p....', '.....', '..A..', 'T...P', '.....']);
          expect(a.juega(piensa(a, c, Random(s))).ganador, 0, reason: c.nombre);
        }
      }
    });
    test('la app puede pensar en un hilo aparte, como hace en el móvil', () async {
      final a = Partida.asalto(nivel: 3, semilla: 4).arena;
      expect(a.jugadas, contains(await compute(enOtroHilo, (a, cabezas[3]))));
    });
    test('una partida guardada con las reglas de antes se rechaza', () {
      final j = Partida.asalto(semilla: 9).aJson();
      expect(() => Partida.deJson({...j, 'version': 2}), throwsA(anything));
    });
    test('la partida se guarda y se recupera igual, también a mitad de tienda', () {
      final p = Partida.asalto(semilla: 9), z = Random(2);
      p.listo();
      while (p.fase == Fase.juega) {
        p.aplica(piensa(p.arena, p.arena.turno == 0 ? cabezas[2] : cabezas[0], z));
        if (p.arena.ganador != null) p.cierra();
      }
      expect(p.fase, Fase.tienda);
      p.tira();
      final q = Partida.deJson(jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>);
      expect(jsonEncode(q.aJson()), jsonEncode(p.aJson()));
      for (final x in [p, q]) {
        x.elige(0);
        x.sigue();
      }
      expect(jsonEncode(q.aJson()), jsonEncode(p.aJson()));
    });
    test('la máquina siempre da algo y nunca se pasa de piezas', () {
      for (var s = 0; s < 300; s++) {
        final p = Partida.asalto(semilla: s)..dinero = 60;
        while (p.hayTirada) {
          final antes = p.ejercitos[0].length + p.reservas[0].length, lleno = p.lleno;
          p.tira();
          expect(p.salida.length, 3);
          p.elige(1);
          final ahora = p.ejercitos[0].length + p.reservas[0].length;
          expect(lleno ? ahora == antes : ahora > antes, isTrue);
          expect(ahora, lessThanOrEqualTo(Partida.maxTablero + maxReserva));
        }
        expect(p.dinero, greaterThanOrEqualTo(0));
      }
    });
  });

  group('Azar', () {
    /// La semilla con la que la máquina saca eso.
    int semilla(Suerte que, bool gordo) {
      for (var z = 1;; z++) {
        final ev = <Evento>[];
        dibuja(['....r', '.....', '..P..', '.....', '.....'], azar: z, cosas: [cosaEn(7, Cosa.ficha)]).juega((12, 7), ev);
        final x = ev.firstWhere((e) => e.$1 == Suceso.maquina).$4;
        if (x & 7 == que.index && (x & 8 != 0) == gordo) return z;
      }
    }

    (Arena, List<Evento>) saca(Suerte que, bool gordo, [List<String> filas = const ['pppcr', '.....', '..P..', '.....', 'PP..T']]) {
      final ev = <Evento>[];
      return (dibuja(filas, azar: semilla(que, gordo), cosas: [cosaEn(7, Cosa.ficha)]).juega((12, 7), ev), ev);
    }

    test('cada premio de la máquina hace lo que dice, en pequeño y a lo grande', () {
      int cuenta(Arena a, bool Function(int) f) => a.tab.where((c) => esPieza(c) && f(c)).length;
      expect(cuenta(saca(Suerte.manzana, false).$1, esForzudo), 1);
      expect(cuenta(saca(Suerte.manzana, true).$1, esForzudo), 3);
      expect(cuenta(saca(Suerte.arma, false).$1, (c) => armaDe(c) != null), 1);
      expect(cuenta(saca(Suerte.arma, true).$1, (c) => armaDe(c) != null), 3);
      expect([saca(Suerte.carga, false).$1.cargas[0], saca(Suerte.carga, false).$1.turno], [Arena.cargaLlena, 1]);
      expect([saca(Suerte.carga, true).$1.cargas[0], saca(Suerte.carga, true).$1.turno], [Arena.cargaLlena, 0]);
      expect(saca(Suerte.recluta, false).$1.cuantas(0), 5);
      expect(cuenta(saca(Suerte.recluta, true).$1, (c) => tipoDe(c) == 5 && bandoDe(c) == 0), 1);
      expect(saca(Suerte.tormenta, false).$1.cuantas(1), 4);
      expect(saca(Suerte.tormenta, true).$1.cuantas(1), 2);
      final (b, ev) = saca(Suerte.calavera, true);
      expect([b.cuantas(0), b.cuantas(1)], [4, 5]);
      expect(ev.where((e) => e.$1 == Suceso.peonza).length, 9);
      // La calavera encoge a quien tira: un caballo se queda en peón.
      final c = dibuja(['....r', '.....', '.....', '..C..', '.....'], azar: semilla(Suerte.calavera, false), cosas: [cosaEn(6, Cosa.ficha)]).juega((17, 6));
      expect(tipoDe(c.tab[6]), 1);
    });
    test('sale lo que dicen las probabilidades, y la calavera es más rara para quien pierde', () {
      final n = [for (final _ in Suerte.values) 0], malas = [0, 0];
      var gordas = 0;
      for (var z = 1; z <= 6000; z++) {
        for (final (k, filas) in const [['....r', '.....', '..P..', '.....', '.....'], ['ppprr', '.....', '..P..', '.....', '.....']].indexed) {
          final ev = <Evento>[];
          dibuja(filas, azar: z * 7919, cosas: [cosaEn(7, Cosa.ficha)]).juega((12, 7), ev);
          final x = ev.firstWhere((e) => e.$1 == Suceso.maquina).$4;
          if (x & 7 == Suerte.calavera.index) malas[k]++;
          if (k == 1) continue;
          n[x & 7]++;
          if (x & 8 != 0) gordas++;
        }
      }
      for (final x in Suerte.values) {
        expect(n[x.index] / 60, closeTo(x.peso, 2.5), reason: x.nombre);
      }
      expect(gordas / 60, closeTo(Arena.porGordo, 2.5));
      expect(malas[1], lessThan(malas[0] ~/ 2));
    });
    test('lo que hay en el suelo es de quien se para encima', () {
      final a = dibuja(['....r', '.....', '..P..', '.....', '.....'], cosas: [cosaEn(7, Cosa.manzana)]).juega((12, 7));
      expect([esForzudo(a.tab[7]), a.cosas.isEmpty], [true, true]);
      final b = dibuja(['....r', '.....', '..P..', '.....', '.....'], cosas: [cosaEn(7, Cosa.caja)]).juega((12, 7));
      expect(armaDe(b.tab[7]), isNotNull);
      // Quien ya es forzudo se lleva un chaleco.
      final c = dibuja(['....r', '.....', '..P..', '.....', '.....'], cosas: [cosaEn(7, Cosa.manzana)])..tab[12] = codigo(0, Ficha.peon, forzudo: true);
      expect(conChaleco(c.juega((12, 7)).tab[7]), isTrue);
    });
    test('quien está forzudo aguanta un golpe, y empuja al pararse', () {
      final a = dibuja(['....r', '..p..', '..T..', '.....', '.....'])..tab[7] = codigo(1, Ficha.peon, forzudo: true);
      final b = a.juega((12, 7));
      expect([esForzudo(b.tab[7]), tipoDe(b.tab[7]), b.bajas[0]], [false, 1, 0]);
      // Empuja en cruz y en diagonal; contra otra pieza o el borde, nada.
      final c = dibuja(['....r', '.pcp.', '.....', '..T..', '.....'])..tab[17] = codigo(0, Ficha.torre, forzudo: true);
      expect(mira(c.juega((17, 12))), 'p.c.r...p...T............');
      // A un barril, explota; a un agujero, cae.
      final d = dibuja(['..*.r', '..c..', '.....', '..T..', '.....'])..tab[17] = codigo(0, Ficha.torre, forzudo: true);
      expect(d.juega((17, 12)).bajas[0], 1);
      final e = Arena(5, 5, dibuja(['....r', '..c..', '.....', '..T..', '.....']).tab, [2, for (var i = 0; i < 25; i++) if (i != 2) i], caidas: 1)..tab[17] = codigo(0, Ficha.torre, forzudo: true);
      final f = e.juega((17, 12));
      expect([f.bajas[0], f.tab[2], f.tab[7]], [1, 0, 0]);
    });
    test('cada arma ataca como dice, sin moverse, y se gasta', () {
      Arena con(Arma x, List<String> filas, Jugada m) {
        final a = dibuja(filas);
        a.tab[m.$1] = conArma(a.tab[m.$1], x);
        expect(a.jugadas, contains(m), reason: x.nombre);
        return a.juega(m);
      }

      final a = con(Arma.escopeta, ['....r', '.....', '.ppp.', '..T..', '.....'], (17, 12));
      // Se gasta, pero con tres bajas se gana una pistola.
      expect([mira(a), armaDe(a.tab[17])], ['....r............T.......', Arma.pistola]);
      expect(con(Arma.rifle, ['...pr', '.....', '.....', '...P.', '.....'], (18, 3)).bajas[0], 1);
      final b = con(Arma.bazuca, ['.p..r', '.pT..', '.....', '.P...', '.....'], (16, 6));
      expect([b.bajas[0], b.bajas[1]], [2, 1]);
      final c = con(Arma.bumeran, ['....r', '.....', '.p...', '.....', '..T..'], (22, 11));
      expect([c.bajas[0], armaDe(c.tab[22])], [1, Arma.bumeran]);
      final d = con(Arma.metralleta, ['....r', '.....', '..p..', '.....', '..P..'], (22, 12));
      expect([d.bajas[0], d.turno], [1, 0]);
      final e = con(Arma.lanzallamas, ['....r', '..p..', '..p..', '..p..', '..P..'], (22, 17));
      expect(e.bajas[0], 3);
      for (final x in Arma.values) {
        if (x != Arma.bumeran) expect(armaDe({Arma.escopeta: a.tab[17], Arma.bazuca: b.tab[16], Arma.metralleta: d.tab[22], Arma.lanzallamas: e.tab[22]}[x] ?? 1), isNot(x));
      }
    });
    test('la pistola: por el suelo se ve, y cada tres bajas se gana una', () {
      final a = dibuja(['....r', '.....', '..P..', '.....', '.....'], cosas: [cosaEn(7, Cosa.pistola)]).juega((12, 7));
      expect([armaDe(a.tab[7]), a.cosas.isEmpty], [Arma.pistola, true]);
      for (final x in Arma.values) {
        expect(armaDe(dibuja(['....r', '.....', '..P..', '.....', '.....'], cosas: [cosaEn(7, Cosa.values.firstWhere((c) => c.arma == x))]).juega((12, 7)).tab[7]), x);
      }
      // Alcanza a tres casillas, no a cuatro, y a cuchillo no se llega.
      final b = dibuja(['p...r', '.....', '.....', 'P....', '.....']);
      expect(b.jugadas, isNot(contains((15, 0))));
      b.tab[15] = conArma(b.tab[15], Arma.pistola);
      expect(b.jugadas, contains((15, 0)));
      final c = b.juega((15, 0));
      expect([c.bajas[0], tipoDe(c.tab[15]), armaDe(c.tab[15])], [1, 1, null]);
      for (final (antes, sale) in [(0, null), (1, null), (2, Arma.pistola), (5, Arma.pistola)]) {
        final d = dibuja(['....r', '..p..', '.....', '..T..', '.....'])..bajas[0] = antes;
        expect(armaDe(d.juega((17, 7)).tab[7]), sale, reason: '$antes bajas antes');
      }
    });
    test('la cesta: quita un turno, no se puede lanzar dos veces y se sale sola', () {
      final a = dibuja(['r.d..', '.....', '..P..', '.....', '.....'])..tab[12] = codigo(0, Ficha.peon, arma: Arma.cesta);
      expect(a.jugadas, contains((12, 2)));
      final b = a.juega((12, 2));
      expect([b.turno, atrapada(b.tab[2]), armaDe(b.tab[12]), b.bajas[0]], [0, true, null, 0]);
      final c = b.juega((12, 7));
      expect([c.turno, atrapada(c.tab[2])], [1, true]);
      expect(c.jugadas.where((m) => m.$1 == 2), isEmpty);
      expect(c.blancos(2).isNotEmpty && c.jugadas.any((m) => m.$1 == poder + 2), isFalse);
      final d = c.juega(c.jugadas.first);
      expect([d.turno, atrapada(d.tab[2])], [0, false]);
      // Si se puede apuñalar, se apuñala y la cesta se guarda.
      final e = dibuja(['r....', '.p...', '..P..', '.....', '.....'])..tab[12] = codigo(0, Ficha.peon, arma: Arma.cesta);
      final f = e.juega((12, 6));
      expect([f.bajas[0], armaDe(f.tab[6])], [1, Arma.cesta]);
      // Si solo queda quien está debajo, pasa. No se cuelga ni se pierde.
      final g = dibuja(['..d..', '.....', '..P..', '.....', '.....'])..tab[12] = codigo(0, Ficha.peon, arma: Arma.cesta);
      final h = g.juega((12, 2)).juega((12, 11 - 4));
      expect(h.jugadas, [pasar]);
      expect(h.ganador, isNull);
    });
    test('las barreras cortan el paso, se rompen y salen en espejo', () {
      final a = dibuja(['....r', '..p..', '.....', '..T..', '.....'])..tab[12] = barrera;
      expect(van(a, 17), isNot(contains(7)));
      expect(a.jugadas, contains((17, 12)));
      final b = a.juega((17, 12));
      expect([b.tab[12], tipoDe(b.tab[17]), b.turno, b.bajas[0], b.mecha], [0, 4, 1, 0, a.mecha - 1]);
      expect([a.cuantas(0), a.cuantas(1)], [1, 2]);
      var vistas = 0;
      for (var z = 1; z < 90; z++) {
        final p = Partida.duelo(personas: 2, semilla: z)..listo()..listo();
        var x = p.arena;
        for (var n = 0; n < 14 && x.ganador == null; n++) {
          final ev = <Evento>[];
          x = x.juega(piensa(x, cabezas[0], Random(n)), ev);
          final l = [for (final e in ev) if (e.$1 == Suceso.barrera && e.$4 != 0) e.$2];
          if (l.isEmpty) continue;
          vistas++;
          expect(l.length, 2);
          expect(l[0] + l[1], x.tab.length - 1);
        }
      }
      expect(vistas, greaterThan(5));
    });
    test('matar hace evolucionar: alma, forzudo y leyenda', () {
      var a = dibuja(['p.p.r', '.....', 'p...p', '.....', 'T....']);
      a = a.juega((20, 10));
      expect([almaDe(a.tab[10]), esForzudo(a.tab[10]), esLeyenda(a.tab[10])], [Ficha.peon, false, false]);
      a = (a..turno = 0).juega((10, 0));
      expect([esForzudo(a.tab[0]), esLeyenda(a.tab[0])], [true, false]);
      a.tab[0] = conArma(a.tab[0], null);
      a = (a..turno = 0).juega((0, 2));
      expect([esForzudo(a.tab[2]), esLeyenda(a.tab[2])], [true, true]);
      // Su cuchillo alcanza a quien esté detrás. Un golpe la deja sin nada.
      final b = dibuja(['....r', '..p..', '..p..', '..T..', '.....'])..tab[17] = comoLeyenda(codigo(0, Ficha.torre));
      expect(b.juega((17, 12)).bajas[0], 2);
      final c = dibuja(['....r', '..P..', '.....', '..t..', '.....'])..tab[7] = comoLeyenda(codigo(0, Ficha.peon));
      final d = (c..turno = 1).juega((17, 7));
      expect([d.bajas[1], esForzudo(d.tab[7]), esLeyenda(d.tab[7])], [0, false, false]);
    });
    test('a cuchillo no hay armas ni poderes, en ninguna partida', () {
      for (var z = 1; z < 40; z++) {
        var a = monta(5, 6, [for (final _ in [0, 1]) [for (final (i, f) in const [Ficha.torre, Ficha.peon, Ficha.peon, Ficha.caballo].indexed) Pistolero(i + 1, f, '')]], [const [], const []], [0, 0], 0, Random(z), destino: (terreno: Terreno.values[z % Terreno.values.length], refuerzo: Ficha.peon, ley: Ley.cuchillo));
        for (var n = 0; n < 120 && a.ganador == null; n++) {
          expect(a.tab.every((c) => !esPieza(c) || armaDe(c) == null), isTrue);
          expect(a.jugadas.any(esPoder), isFalse);
          a = a.juega((a.jugadas..shuffle(Random(z * 200 + n))).first);
        }
      }
    });
    test('cada ley hace lo que dice', () {
      Arena con(Ley l, [int s = 4]) => monta(5, 6, [[for (final (i, f) in const [Ficha.torre, Ficha.peon, Ficha.peon, Ficha.caballo].indexed) Pistolero(i + 1, f, '')], [for (final (i, f) in const [Ficha.torre, Ficha.peon, Ficha.peon, Ficha.caballo].indexed) Pistolero(i + 9, f, '')]], const [[], []], [0, 0], 1, Random(s), destino: (terreno: Terreno.llano, refuerzo: Ficha.dama, ley: l));
      List<int> de(Arena a, int b) => [for (final c in a.tab) if (esPieza(c) && bandoDe(c) == b) c & 32759]..sort();
      for (final l in Ley.values) {
        final a = con(l);
        expect(de(a, 0), de(a, 1), reason: '${l.nombre}: los dos bandos empiezan igual');
        expect(a.cuantas(0), 5);
      }
      expect(con(Ley.armeria).tab.where((c) => c != barril && armaDe(c) != null).length, 2);
      expect(con(Ley.pistolas).tab.where((c) => armaDe(c) == Arma.pistola).length, 10);
      expect(con(Ley.cestas).tab.where((c) => armaDe(c) == Arma.cesta).length, con(Ley.cestas).tab.where((c) => tipoDe(c) == 1).length);
      expect(con(Ley.gimnasio).tab.where((c) => c != 0 && esForzudo(c)).length, 4);
      expect(con(Ley.gatillo).cargas, [Arena.cargaLlena, Arena.cargaLlena]);
      expect(con(Ley.animas).tab.where((c) => esPieza(c) && almaDe(c) != null).length, 10);
      expect(con(Ley.mercadillo).cadaCosa, lessThan(con(Ley.gimnasio).cadaCosa));
      // El mundo redondo: la torre da la vuelta, sin repetir ni quedarse dando vueltas.
      final r = dibuja(['....r', '.....', 'T....', '.....', '.....'], ley: Ley.redondo);
      expect(van(r, 10), {0, 5, 15, 20, 11, 12, 13, 14});
      expect([for (final m in r.jugadas) if (m.$1 == 10) m].length, 8);
      expect(van(dibuja(['....r', '.....', 'P....', '.....', '.....']), 10).contains(9), isFalse);
      expect(van(dibuja(['....r', '....p', 'P....', '.....', '.....'], ley: Ley.redondo), 10), {5, 9});
      // Nitroglicerina: quien muere alcanza a sus lados, pero no se encadena sin fin.
      final n = dibuja(['....r', '.....', 'T.pp.', '...p.', '...p.'], ley: Ley.nitro).juega((10, 12));
      expect([n.bajas[0], n.tab[18] != 0], [2, true]);
      // Trucada: siempre tres iguales.
      for (var z = 1; z < 60; z++) {
        final ev = <Evento>[];
        dibuja(['....r', '.....', '..P..', '.....', '.....'], azar: z, cosas: [cosaEn(7, Cosa.ficha)], ley: Ley.trucada).juega((12, 7), ev);
        expect(ev.firstWhere((e) => e.$1 == Suceso.maquina).$4 & 8, 8);
      }
    });
    test('la app no sabe lo que va a salir', () {
      // Con las mismas piezas y otra suerte, piensa exactamente lo mismo.
      for (var s = 0; s < 12; s++) {
        final a = (Partida.duelo(personas: 2, semilla: s)..listo()..listo()).arena;
        a.cosas.add(cosaEn(a.tab.indexOf(0), Cosa.ficha));
        a.materiales[a.turno].addAll([0, 1, 1]);
        final b = a.copia()..azar = a.azar ^ 0x55555;
        expect(valora(a, cabezas[1], Random(1)), valora(b, cabezas[1], Random(1)));
      }
    });
    test('no hay dos partidas iguales, y todas acaban', () {
      final salidas = <String>{}, finales = <int>{}, z = Random(4);
      for (var s = 0; s < 500; s++) {
        final p = Partida.duelo(personas: 2, semilla: z.nextInt(1 << 30))..listo()..listo();
        salidas.add('${p.arena.aJson()}');
        while (p.arena.ganador == null) {
          final l = p.arena.jugadas;
          p.aplica(l[z.nextInt(l.length)]);
          expect(p.arena.hechas, lessThanOrEqualTo(p.arena.cota));
        }
        finales.add(p.huella);
      }
      expect([salidas.length, finales.length], [500, 500]);
    });
    test('la misma semilla y las mismas jugadas dan lo mismo en los dos móviles', () {
      final p = Partida.duelo(personas: 2, semilla: 77)..listo()..listo(), q = Partida.duelo(personas: 2, semilla: 77)..listo()..listo(), z = Random(2);
      while (p.arena.ganador == null) {
        final l = p.arena.jugadas, m = l[z.nextInt(l.length)];
        p.aplica(m);
        q.aplica(m);
        expect(jsonEncode(q.arena.aJson()), jsonEncode(p.arena.aJson()));
      }
      expect(q.matricula, p.matricula);
    });
  });

  group('Pantallas', () {
    Widget app(Widget w) => MaterialApp(key: UniqueKey(), home: w);

    /// Elige con la app las jugadas de quien esté al mando y las hace tocando.
    Future<void> juegaRonda(WidgetTester t, Partida p, {Cabeza c = const Cabeza('prueba', 1, 300, 0)}) async {
      final z = Random(3);
      while (clave('listo').evaluate().isNotEmpty) {
        await toca(t, 'listo');
      }
      var n = 0;
      while (p.arena.ganador == null) {
        expect(++n, lessThan(300));
        final m = piensa(p.arena, c, z);
        if (m == pasar) {
          await t.pumpAndSettle();
          continue;
        }
        if (esPoder(m)) {
          await t.tap(clave('poder${p.arena.turno}'));
          await t.pump();
        }
        if (esTirada(m)) {
          await t.tap(clave('forja${p.arena.turno}'));
          await t.pumpAndSettle();
          await t.tap(clave('receta_palanca'));
          await t.pumpAndSettle();
        } else if (esForja(m)) {
          await t.tap(clave('forja${p.arena.turno}'));
          await t.pumpAndSettle();
          await t.tap(clave('receta_${Receta.values[m.$1 - forja].name}'));
          await t.pumpAndSettle();
        } else {
          await t.tap(clave(m.$1 < 0 ? 'refuerzo${p.arena.turno}${-1 - m.$1}' : 'c${m.$1 % poder}'));
        }
        await t.pump();
        final antes = p.arena;
        await t.tap(clave('c${m.$2}'));
        await t.pumpAndSettle();
        // Una explosión se enseña con el primer toque y se hace con el segundo.
        if (identical(p.arena, antes)) await toca(t, 'c${m.$2}');
        expect(identical(p.arena, antes), isFalse);
      }
      await toca(t, 'ronda');
    }

    Future<void> subasta(WidgetTester t, Partida p) async {
      while (!p.selladas) {
        if (clave('soy_yo').evaluate().isNotEmpty) await toca(t, 'soy_yo');
        await toca(t, 'mas');
        await toca(t, 'sellar');
      }
      await toca(t, 'cobrar');
    }

    Future<void> compra(WidgetTester t, Partida p) async {
      if (p.hayTirada) {
        await toca(t, 'palanca');
        if (p.salida.isNotEmpty) await toca(t, 'rodillo0');
        expect(p.salida, isEmpty);
      }
      if (p.oferta.isNotEmpty && p.hayCartucho(p.oferta.first)) await toca(t, 'compra_${p.oferta.first.name}');
      await toca(t, 'siguiente');
    }

    for (final (tam, letra) in tamanos) {
      testWidgets('el menú, un duelo entre dos y la tienda caben en $tam', (t) async {
        final m = await pon(t, (m) => app(DuelosPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'nivel3');
        expect(m.numero('polvora_nivel', 1), 3);
        final p = Partida.duelo(personas: 2, semilla: 4);
        await pon(t, (m) => app(PolvoraJuego(key: UniqueKey(), partida: p, memoria: m, clave: 'polvora_duo')), tam: tam, letra: letra);
        await juegaRonda(t, p);
        expect(p.fase, Fase.subasta);
        await subasta(t, p);
        await compra(t, p);
        await compra(t, p);
        expect(p.ronda, 1);
        await juegaRonda(t, p);
      });
      testWidgets('un asalto con jefe y tienda llena cabe en $tam', (t) async {
        final p = Partida.asalto(semilla: 1);
        p
          ..ronda = 8
          ..dinero = 40
          ..cartuchos[0] = [Cartucho.reclutas, Cartucho.perforante, Cartucho.paracaidas, Cartucho.chaleco]
          ..reservas[0] = [for (final f in [Ficha.dama, Ficha.torre, Ficha.rey]) p.ficha(f)]
          ..prepara();
        final m = await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_asalto')), tam: tam, letra: letra);
        expect(find.text('SE BUSCA'), findsOneWidget);
        await toca(t, 'que_venga');
        await toca(t, 'cartuchos0');
        await toca(t, 'entendido');
        await toca(t, 'listo');
        p.arena = dibuja(['....', '....', 'T..p'])..cartas[0] = p.arena.cartas[0];
        p.ronda = 7;
        p.fase = Fase.juega;
        await pon(t, (m) => app(PolvoraJuego(key: UniqueKey(), partida: p, memoria: m, clave: 'polvora_asalto')), tam: tam, letra: letra);
        await toca(t, 'c8');
        await toca(t, 'c11');
        await toca(t, 'ronda');
        expect(p.fase, Fase.tienda);
        expect(m.estrellas('polvora', 1), 8);
        await toca(t, 'palanca');
        await toca(t, 'rodillo1');
        await toca(t, 'cura0');
        await toca(t, 'vende_perforante');
        await toca(t, 'compra_${p.oferta.first.name}');
        await toca(t, 'rebaraja');
        await toca(t, 'e0');
        await toca(t, 'siguiente');
        expect(p.ronda, 8);
      });
    }

    testWidgets('un duelo entero contra la app llega al final y suma el marcador', (t) async {
      final p = Partida.duelo(personas: 1, nivel: 0, semilla: 8);
      final m = await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_contra')));
      while (p.fase != Fase.fin) {
        if (p.fase == Fase.subasta) {
          await subasta(t, p);
          continue;
        }
        p.fase == Fase.tienda ? await compra(t, p) : await juegaRonda(t, p, c: cabezas[1]);
      }
      expect(m.numero('polvora_v', 0) + m.numero('polvora_d', 0), 1);
      expect(m.aMedias('polvora_contra'), isNull);
      await toca(t, 'otra');
      expect(clave('listo'), findsOneWidget);
    });

    for (final (tam, letra) in tamanos) {
      testWidgets('la escuela, el final y el cementerio caben en $tam', (t) async {
        SharedPreferences.setMockInitialValues({});
        await pon(t, (m) => app(DuelosPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'asalto');
        // Primero mal, para ver que se repite; después, bien.
        for (final l in [['c17', 'c16', 'c17', 'c2'], ['c16', 'c4'], ['c20', 'c5'], ['c12', 'c1'], ['c12', 'c8'], ['c12', 'c8'], ['c18', 'c3'], ['c17', 'c2', 'c17', 'c2'], ['c22', 'c12'], ['c0', 'c6'], ['c17', 'c12'], ['c21', 'c12'], ['c12', 'c7'], ['c12', 'c2'], ['c20', 'c24'], ['poder0', 'c20', 'c10'], ['poder0', 'c20', 'c10'], ['forja0', 'receta_jinete', 'c22']]) {
          for (final k in l) {
            await toca(t, k);
          }
          await toca(t, 'leccion');
        }
        expect(clave('listo'), findsOneWidget);
        final p = Partida.asalto(semilla: 2)..listo();
        while (p.arena.ganador == null) {
          p.aplica(piensa(p.arena, p.arena.turno == 0 ? cabezas[0] : cabezas[3], Random(1)));
        }
        p.arena.ganador = 1;
        await pon(t, (m) => app(PolvoraJuego(key: UniqueKey(), partida: p, memoria: m, clave: 'x')), tam: tam, letra: letra);
        expect(find.text('Fin del asalto'), findsOneWidget);
        await comprueba(t, 'fin del asalto');
        await toca(t, 'otra');
        expect(clave('listo'), findsOneWidget);
      });
    }

    testWidgets('las animaciones nuevas acaban con cada pieza en su casilla', (t) async {
      Arena con(List<String> f, Map<int, int> c, [Ley l = Ley.mercadillo]) {
        final a = dibuja(f, ley: l);
        c.forEach((i, x) => a.tab[i] = x);
        return a;
      }

      for (final (n, (a, m)) in [
        // A cuchillo, con cada pieza; contra un chaleco, vuelve a su sitio.
        (con(['....r', '.p...', '..P..', '.....', '.....'], {}), (12, 6)),
        (con(['....r', '.p...', '.....', '..C..', '.....'], {}), (17, 6)),
        (con(['....r', '.p...', '.....', '...A.', '.....'], {}), (18, 6)),
        (con(['....r', '.....', '.....', '..R..', '.....'], {12: codigo(1, Ficha.peon, chaleco: true)}), (17, 12)),
        (con(['....r', '.....', '.....', 'D..p.', '.....'], {15: comoLeyenda(codigo(0, Ficha.dama, alma: Ficha.torre))}), (15, 18)),
        (con(['....r', '.....', 'T...p', '.....', '.....'], {}, Ley.redondo), (10, 14)),
        (con(['....r', '.....', '..*..', '.....', '..T..'], {}), (22, 12)),
        (con(['....r', '.....', '.....', '.....', '..T..'], {12: barrera}), (22, 12)),
        (con(['....r', '..d..', '.....', '..P..', '.....'], {17: codigo(0, Ficha.peon, arma: Arma.cesta)}), (17, 7)),
        (con(['....r', '..d..', '.....', '..P..', '.....'], {17: codigo(0, Ficha.peon, arma: Arma.pistola)}), (17, 7)),
      ].indexed) {
        expect(a.jugadas, contains(m), reason: 'caso $n');
        final e = Escena(t), ev = <Evento>[], fin = a.juega(m, ev);
        e.pon(a);
        var ya = false;
        unawaited(e.representa(ev, fin, 0).then((_) => ya = true));
        for (var k = 0; k < 400 && !ya; k++) {
          await t.pump(const Duration(milliseconds: 20));
        }
        expect(ya, isTrue, reason: 'caso $n');
        await t.pumpAndSettle();
        e.dispose();
      }
    });

    testWidgets('se tira de la palanca, se mira a un rival y se lee la ley', (t) async {
      final p = Partida.duelo(personas: 1, nivel: 0, semilla: 5)..listo();
      p.arena = dibuja(['r...p', '.....', '.....', '.....', 'T...P'], m0: [Resto.hueso, Resto.hierro, Resto.hierro], azar: 3);
      await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'x')));
      expect(find.textContaining('Pista.', findRichText: true), findsOneWidget);
      await toca(t, 'c0');
      expect(find.textContaining('Rey: llega hasta lo rojo'), findsOneWidget);
      await toca(t, 'ley');
      expect(find.textContaining(p.destino.ley!.texto), findsWidgets);
      await toca(t, 'entendido');
      await toca(t, 'forja0');
      await toca(t, 'receta_palanca');
      expect(find.text('Elige quién tira de la palanca'), findsOneWidget);
      await toca(t, 'c20');
      // No gasta el turno.
      expect([p.arena.hechas, p.arena.turno, p.arena.materiales[0].length], [1, 0, 0]);
      expect(t.takeException(), isNull);
    });

    testWidgets('se sale a mitad de partida y se sigue donde estaba', (t) async {
      late Memoria mem;
      mem = await pon(t, (m) => app(DuelosPantalla(memoria: m)));
      await toca(t, 'asalto');
      await toca(t, 'listo');
      final antes = mem.aMedias('polvora_asalto');
      expect(antes, isNotNull);
      await t.tap(find.byTooltip('Volver').last);
      await t.pumpAndSettle();
      await toca(t, 'asalto');
      await toca(t, 'seguir');
      expect(clave('listo'), findsNothing);
      expect(mem.aMedias('polvora_asalto'), antes);
    });

    testWidgets('colocar cambia dos casillas propias y no deja tocar las del rival', (t) async {
      final p = Partida.asalto(semilla: 3);
      await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'x')));
      final n = p.arena.tab.length, i = p.arena.tab.lastIndexWhere((c) => c != 0), v = p.arena.tab.lastIndexOf(0), pieza = p.arena.tab[i];
      await toca(t, 'c$i');
      await toca(t, 'c$v');
      expect([p.arena.tab[v], p.arena.tab[i], n], [pieza, 0, 25]);
      final r = p.arena.tab.indexWhere((c) => c != 0);
      await toca(t, 'c$v');
      await toca(t, 'c$r');
      expect(p.arena.tab[v], pieza);
    });
  });
}
