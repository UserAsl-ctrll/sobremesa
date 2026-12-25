/// La patada, la carambola, las llamas y la cadena que se enseña antes de hacerla.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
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
