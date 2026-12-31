/// La patada, la carambola, las llamas y la cadena que se enseña antes de hacerla.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';

Arena _a(List<String> f, [Map<int, int> pone = const {}]) {
  final a = Arena.dibujada(f);
  pone.forEach((i, c) => a.tab[i] = c);
  return a;
}

String _ve(Arena a) => [for (final c in a.tab) c == 0 ? '.' : c == barril ? '*' : c == barrera ? '#' : (bandoDe(c) == 0 ? 'PCATDR' : 'pcatdr')[tipoDe(c) - 1]].join();
int _duro(int b, Ficha f) => codigo(b, f, chaleco: true);

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('La patada', () {
    test('el barril pegado rueda, explota contra lo primero que encuentra y quien le da no se mueve', () {
      final ev = <Evento>[], a = _a(['..p.r', '.....', '.....', '..*..', '..T..']).juega((22, 17), ev);
      expect(_ve(a), '....r.................T..');
      expect(ev.map((e) => e.$1), containsAllInOrder([Suceso.dispara, Suceso.rueda, Suceso.explota, Suceso.muere, Suceso.arde]));
      expect(a.arde(7), isTrue);
    });
    test('en el borde se para, y por un agujero se pierde', () {
      expect(_ve(_a(['....r', '.....', '..*..', '..T..']).juega((17, 12))), '..*.r............T..');
      final h = Arena(5, 4, _a(['....r', '.....', '..*..', '..T..']).tab, [7, for (var i = 0; i < 20; i++) if (i != 7) i], caidas: 1);
      expect(_ve(h.juega((17, 12))), '....r............T..');
    });
    test('si el suelo cae en la misma jugada, los agujeros nuevos cuentan', () {
      final a = Arena.dibujada(['.....', '....r', '..*..', '..T..'], mecha: 1).juega((17, 12));
      expect([a.hueco(0), a.hueco(1), a.hueco(2), a.hueco(3)], [true, true, true, false]);
    });
    test('de lejos, o sin sitio para rodar, explota donde está', () {
      expect(_ve(_a(['p..r', '.*..', '....', '.T..']).juega((13, 5))), '...r.........T..');
      expect(_ve(_a(['.p.r', '.*..', '.T..']).juega((9, 5))), '...r........', reason: 'pegado y sin sitio, también a quien le da');
    });
  });

  group('La carambola', () {
    final pistola = codigo(0, Ficha.torre, arma: Arma.pistola);
    test('quien aguanta la bala sale despedido', () {
      final a = _a(['....r', '.....', '..c..', '.....', '..T..'], {22: pistola, 12: _duro(1, Ficha.caballo)}).juega((22, 12));
      expect(_ve(a), '....r..c..............T..');
      expect(conChaleco(a.tab[7]), isFalse);
      expect(armaDe(a.tab[22]), isNull);
    });
    test('si tiene a alguien detrás, el golpe se lo lleva ese, y sigue la cadena', () {
      final a = _a(['....r', '..p..', '..c..', '.....', '..T..'], {22: pistola, 12: _duro(1, Ficha.caballo)}).juega((22, 12));
      expect(_ve(a), '....r.......c.........T..');
      final b = _a(['..t.r', '..p..', '..c..', '.....', '..T..'], {22: pistola, 12: _duro(1, Ficha.caballo), 7: _duro(1, Ficha.peon)}).juega((22, 12));
      expect(_ve(b), '....r..p....c.........T..');
    });
    test('contra un barril, lo revienta; contra el borde, nada', () {
      final a = _a(['r....', '..*..', '..c..', '.....', '..T..'], {22: pistola, 12: _duro(1, Ficha.caballo)}).juega((22, 12));
      expect(a.tab[12], 0);
      final b = _a(['..c.r', '.....', '..T..'], {12: pistola, 2: _duro(1, Ficha.caballo)}).juega((12, 2));
      expect(_ve(b), '..c.r.......T..');
    });
    test('el cuchillo no empuja', () => expect(_ve(_a(['....r', '..c..', '.....', '..T..'], {7: _duro(1, Ficha.caballo)}).juega((17, 7))), '....r..c.........T..'));
  });

  group('Las llamas', () {
    Arena quema(List<String> f, int i, [Map<int, int> pone = const {}]) => _a(f, pone)..fuegos.add(i * 16 + 2);
    test('duran tres jugadas, se guardan y se ven igual del revés', () {
      var a = _a(['p...r', '..*..', '.....', '..T..']).juega((17, 7));
      expect(a.fuegos, [7 * 16 + Arena.llamas]);
      expect(Arena.deJson(jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>).fuegos, a.fuegos);
      expect(a.vuelta().arde(12), isTrue);
      expect(a.vuelta().vuelta().fuegos, a.fuegos);
      for (final m in [(4, 3), (17, 16), (3, 4)]) {
        expect(a.arde(7), isTrue);
        a = a.juega(m);
      }
      expect(a.fuegos, isEmpty);
    });
    test('quien entra se quema, andando o de un empujón, y el chaleco aguanta', () {
      expect(quema(['....r', '.....', '..T..'], 7).juega((12, 7)).tab[7], 0);
      expect(quema(['....r', '.....', '..T..'], 7, {12: _duro(0, Ficha.torre)}).juega((12, 7)).tab[7], codigo(0, Ficha.torre));
      final a = quema(['....r', '.....', '..c..', '.....', '..T..'], 7, {22: codigo(0, Ficha.torre, arma: Arma.pistola), 12: _duro(1, Ficha.caballo)}).juega((22, 12));
      expect(_ve(a), '....r.................T..');
    });
  });

  test('la traca prevista es la que pasa, y no toca el tablero', () {
    final z = Random(5);
    var vistas = 0;
    for (var n = 0; n < 60; n++) {
      var a = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [0, 0], 3, z, destino: destinoAl(z));
      for (var k = 0; k < 40 && a.ganador == null; k++) {
        final m = a.jugadas[z.nextInt(a.jugadas.length)], antes = jsonEncode(a.aJson()), x = a.cadena(m), b = a.juega(m);
        expect(jsonEncode(a.aJson()), antes);
        expect(b.fuegos.every((x) => x % 16 > 0 && x % 16 <= Arena.llamas), isTrue);
        // Sin suelo que caiga ni suerte por medio, las cuentas cuadran.
        if (x != null && b.caidas == a.caidas && b.ganador == null && a.cosas.isEmpty && !esTirada(m)) {
          vistas++;
          expect((x.suyas, x.mias), (b.bajas[a.turno] - a.bajas[a.turno], b.bajas[1 - a.turno] - a.bajas[1 - a.turno]));
        }
        a = b;
      }
    }
    expect(vistas, greaterThan(30));
  });

  group('Las cartas locas', () {
    Arena con(List<String> f, List<Cartucho> c, [Map<int, int> pone = const {}, List<Cartucho> c1 = const []]) {
      final a = Arena.dibujada(f, c0: c, c1: c1);
      pone.forEach((i, x) => a.tab[i] = x);
      return a;
    }

    final pistola = codigo(0, Ficha.torre, arma: Arma.pistola);
    test('Rebote: la bala va al rival más cercano, a tres casillas o menos', () {
      const f = ['....r', '..c.a', '.....', '..T..'];
      expect(_ve(con(f, [], {17: pistola}).juega((17, 7))), '....r....a.......T..');
      expect(_ve(con(f, [Cartucho.rebote], {17: pistola}).juega((17, 7))), '....r............T..');
      expect(_ve(con(['c.....r', '.......', 'T......'], [Cartucho.rebote], {14: pistola}).juega((14, 0))), '......r.......T......');
    });
    test('Dinamita en el pecho: el peón se lleva a los rivales de sus lados', () {
      final a = con(['p.t.r', '.....', '.cP..', '.....'], [Cartucho.kamikaze])..turno = 1;
      expect(_ve(a.juega((2, 12))), 'p...r.......t.......');
    });
    test('A navajazo limpio: matar a cuchillo da una pistola', () {
      final a = con(['c...r', '.....', 'T....'], [Cartucho.recarga]).juega((10, 0));
      expect(armaDe(a.tab[0]), Arma.pistola);
      expect(armaDe(con(['c...r', '.....', 'T....'], []).juega((10, 0)).tab[0]), isNull);
    });
    test('Reguero: llamas también en los cuatro lados libres', () {
      final a = con(['....r', '.....', '..*..', '.....', '.....', '..T..'], [Cartucho.reguero]).juega((27, 12));
      expect({for (final x in a.fuegos) x ~/ 16}, {12, 7, 17, 11, 13});
    });
    test('Patada de mula: el cuchillo empuja a quien lo aguanta', () {
      expect(_ve(con(['....r', '.....', '..c..', '..T..'], [Cartucho.mula], {12: _duro(1, Ficha.caballo)}).juega((17, 12))), '....r..c.........T..');
    });
    test('Rey a la desesperada: si mata, repite; si anda, no', () {
      expect(con(['t...r', 'R....'], [Cartucho.corona]).juega((5, 0)).turno, 0);
      expect(con(['t...r', 'R....'], [Cartucho.corona]).juega((5, 6)).turno, 1);
    });

    test('cada carta loca tiene pareja, y cada pareja hace lo que dice', () {
      expect({for (final x in Duo.values) ...[x.a, x.b]}, Cartucho.locas.toSet());
      List<Cartucho> l(Duo x) => [x.a, x.b];
      // Balas de goma: la segunda víctima del rebote.
      const goma = ['c.....r', '.......', 'T.a....', '.......', '..p....'];
      expect(_ve(con(goma, [Cartucho.rebote], {14: pistola}).juega((14, 0))), '......r.......T...............p....');
      expect(_ve(con(goma, l(Duo.goma), {14: pistola}).juega((14, 0))), '......r.......T....................');
      // Carga suicida: en diagonal también.
      expect(_ve((con(['p.t.r', '.....', '.cP..', '...a.'], l(Duo.carga))..turno = 1).juega((2, 12))), 'p...r.......t.......');
      // Ariete: la torre atraviesa el chaleco; el caballo, no.
      const ariete = ['c...r', '.....', 'T....'];
      final chaleco = {0: codigo(1, Ficha.caballo, chaleco: true)};
      expect(_ve(con(ariete, l(Duo.ariete), chaleco).juega((10, 0))), 'T...r..........');
      expect(_ve(con(ariete, [Cartucho.perforante], chaleco).juega((10, 0))), 'c...r.....T....');
      // Rey matón: chaleco.
      expect(conChaleco(con(['t...r', 'R....'], l(Duo.maton)).juega((5, 0)).tab[0]), isTrue);
      expect(conChaleco(con(['t...r', 'R....'], [Cartucho.corona]).juega((5, 0)).tab[0]), isFalse);
      // Viuda armada: la torre, con chaleco.
      final viuda = (con(['t...r', '.....', 'D...R'], l(Duo.viuda))..turno = 1).juega((0, 10));
      expect(viuda.tab[10], codigo(0, Ficha.torre, chaleco: true));
      // Postas gemelas: dos de los de al lado.
      const gemelas = ['.p.a.', '..t..', '....r', '.C...'];
      expect(_ve(con(gemelas, [Cartucho.perdigones]).juega((16, 7))).split('').where('pat'.contains).length, 1);
      expect(_ve(con(gemelas, l(Duo.gemelas)).juega((16, 7))).split('').where('pat'.contains).length, 0);
      // Tierra quemada: el fuego dura más.
      int dura(List<Cartucho> c) => con(['....r', '.....', '..*..', '.....', '.....', '..T..'], c).juega((27, 12)).fuegos.map((x) => x % 16).reduce(max);
      expect(dura(l(Duo.quemada)) - dura([Cartucho.reguero]), 2);
      // Pulso de hielo: a la tercera seguida vuelve el turno de regalo.
      final pulso = con(['c...r', '.....', 'T....'], l(Duo.pulso))..rachas[0] = 2;
      expect(pulso.juega((10, 0)).juega((0, 4)).turno, isNotNull);
      expect(pulso.juega((10, 0)).usados & con(['c...r', '.....', 'T....'], [Cartucho.doble]).juega((10, 0)).usados, 0);
    });
  });

  test('los tres golpes más brutos: del mejor al peor, solo los de personas, y se guardan', () {
    final p = Partida.grande(personas: 1, semilla: 3, partes: Parte.grande(3));
    void golpe(List<String> f, Jugada m, [int turno = 0]) {
      p.arena = Arena.dibujada(f, turno: turno, partes: Parte.grande(3));
      p.aplica(m);
    }

    const peon = ['p...r', '.....', 'T...R'], dama = ['d...r', '.....', 'T...R'], torre = ['t...r', '.....', 'T...R'], caballo = ['c...r', '.....', 'T...R'];
    golpe(peon, (10, 0));
    golpe(dama, (10, 0));
    golpe(torre, (10, 0));
    golpe(['t...r', '.....', 'D...R'], (0, 10), 1);
    expect([for (final x in p.proezas) x.puntos], [120, 80, 40]);
    golpe(caballo, (10, 0));
    expect([for (final x in p.proezas) x.puntos], [120, 80, 60]);
    expect(p.proezas.first.relato, '1 baja');
    final q = Partida.deJson(jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>);
    expect([for (final x in q.proezas) (x.puntos, x.jugada, x.relato)], [for (final x in p.proezas) (x.puntos, x.jugada, x.relato)]);
    // Una partida guardada antes de que hubiera tres se puede seguir.
    expect(Partida.deJson((jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>)..remove('proezas')).proezas, isEmpty);
    p.proezas = [];
    golpe(['....r', '.....', '..*..', '.....', '.....', 'R.T..'], (27, 12));
    expect(p.proezas, isEmpty, reason: 'sin bajas no hay golpe');
  });

  testWidgets('los golpes pasan solos hasta el último, y al elegir uno se quedan en él', (t) async {
    Partida con() {
      final p = Partida.grande(personas: 1, semilla: 3, partes: Parte.grande(3));
      for (final x in ['d', 't', 'p']) {
        p.arena = Arena.dibujada(['$x...r', '.....', 'T...R'], partes: Parte.grande(3));
        p.aplica((10, 0));
      }
      p.arena.ganador = 0;
      return p
        ..victorias = [1, 0]
        ..fase = Fase.fin;
    }

    final era = PolvoraJuego.quieto;
    addTearDown(() => PolvoraJuego.quieto = era);
    Future<void> pasa(int s) async {
      for (var i = 0; i < s * 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Finder golpe(int n) => find.byKey(ValueKey('golpe$n'));
    PolvoraJuego.quieto = false;
    final m = Memoria(await SharedPreferences.getInstance());
    await t.pumpWidget(MaterialApp(home: PolvoraJuego(partida: con(), memoria: m, clave: 'x')));
    expect(golpe(0), findsOneWidget);
    await pasa(20);
    expect(golpe(2), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('ver_golpe0')));
    await t.tap(find.byKey(const ValueKey('ver_golpe0')));
    await pasa(12);
    expect(golpe(0), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await pasa(3);
  });

  testWidgets('la racha: ganar da a elegir un trato, se juega con él y al perder se va', (t) async {
    Partida con(List<String> f, Memoria m) => partidaGrande(m)..arena = Arena.dibujada(f, partes: Parte.grande(3));
    late Memoria m;
    const gana = ['r..T....', '........', '........', '........', '........', '........', '........', '.......R'];
    await pon(t, (x) => MaterialApp(home: PolvoraJuego(partida: con(gana, m = x), memoria: x, clave: 'polvora_grande')));
    await toca(t, 'c3');
    await toca(t, 'c0');
    await toca(t, 'ronda');
    expect((rachaDe(m), tocaCarta(m)), (1, true));
    final hay = tratosDe(m);
    await toca(t, 'otra');
    // Echarse atrás no la gasta ni cambia los tratos.
    await t.tap(find.byTooltip('Volver').last);
    await t.pumpAndSettle();
    expect(tocaCarta(m), isTrue);
    expect(tratosDe(m), hay);
    await toca(t, 'otra');
    await toca(t, 'trato1');
    await toca(t, 'coge_carta');
    expect((cartasDe(m).single, tocaCarta(m)), (hay[1].tuya, false));
    final p = t.widget<PolvoraJuego>(find.byType(PolvoraJuego)).partida;
    expect(p.arena.tiene(0, hay[1].tuya), isTrue);
    expect(p.arena.tiene(1, hay[1].suya), isTrue);
    await toca(t, 'cartuchos0');
    expect(find.text(hay[1].tuya.nombre), findsOneWidget);
    apuntaGrande(m, p..arena.ganador = 1);
    expect((rachaDe(m), cartasDe(m).length, tocaCarta(m), m.numero('polvora_racha_mejor', 0)), (0, 0, false, 1));
    expect(suyasDe(m), isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('el primer toque enseña la traca y el segundo la hace', (t) async {
    final a = Arena.dibujada(['..pp...r', '........', '........', '........', '........', '..*.....', '..T.....', '.......R'], partes: Parte.junta(const [Parte.rey, Parte.barriles]));
    final p = Partida.deJson({...Partida.grande(personas: 2, semilla: 1).aJson(), 'arena': a.aJson()});
    await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'polvora_duo')));
    await toca(t, 'c50');
    await toca(t, 'c42');
    expect(find.text('Caen 2 rivales. Toca otra vez'), findsOneWidget);
    expect(p.arena.turno, 0);
    await toca(t, 'c42');
    expect((p.arena.turno, p.arena.tab[2], p.arena.tab[3], p.arena.arde(10)), (1, 0, 0, true));
    expect(t.takeException(), isNull);
  });
}
