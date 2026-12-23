import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';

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
      expect(ev.map((e) => e.$1), [Suceso.dispara, Suceso.muere, Suceso.mueve]);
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
      expect(dibuja(['p..', '...', 'T..']).jugadas.any((m) => m.$1 >= poder && m != pasar), isFalse);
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
      expect(p.proeza, isNotNull);
      p.cierra();
      expect(p.caidos[0].length, muertas);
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
        if (m.$1 >= poder) {
          await t.tap(clave('poder${p.arena.turno}'));
          await t.pump();
        }
        await t.tap(clave(m.$1 < 0 ? 'refuerzo${p.arena.turno}${-1 - m.$1}' : 'c${m.$1 % poder}'));
        await t.pump();
        await t.tap(clave('c${m.$2}'));
        await t.pumpAndSettle();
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
        final m = await pon(t, (m) => app(PolvoraPantalla(memoria: m)), tam: tam, letra: letra);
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
        await pon(t, (m) => app(PolvoraPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'asalto');
        // Primero mal, para ver que se repite; después, bien.
        for (final l in [['c17', 'c16', 'c17', 'c2'], ['c12', 'c8'], ['c22', 'c12'], ['c0', 'c6'], ['poder0', 'c20', 'c10']]) {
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
        await toca(t, 'otra');
        expect(clave('listo'), findsOneWidget);
      });
    }

    testWidgets('se sale a mitad de partida y se sigue donde estaba', (t) async {
      late Memoria mem;
      mem = await pon(t, (m) => app(PolvoraPantalla(memoria: m)));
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
