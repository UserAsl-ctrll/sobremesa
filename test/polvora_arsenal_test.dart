import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/polvora_reglas.dart';

const _nada = '........';
final _partes = Parte.junta(const [Parte.rey, Parte.muros, Parte.arsenal, Parte.barriles]);
Arena _dibuja(List<String> filas, {int turno = 0, int monedas = 20}) => Arena.dibujada(filas, turno: turno, partes: _partes)..monedas = [monedas, monedas];
Jugada _usa(Ataque x, int z) => (guerra + x.index, z);

void main() {
  group('arsenal', () {
    test('las bombas caen después del turno del rival, y quien se aparta se salva', () {
      final a = _dibuja(['...t...r', '...c....', _nada, _nada, _nada, _nada, _nada, 'R.......']), m = _usa(Ataque.aereo, 11);
      expect(a.jugadas, contains(m));
      final b = a.juega(m);
      expect('${(b.monedas[0], b.turno, b.bombas)}', '(13, 1, [22])');
      expect((b.tab[3] != 0, b.tab[11] != 0), (true, true));
      final ev = <Evento>[], c = b.juega((3, 0), ev);
      expect(c.tab[0] != 0 && c.tab[11] == 0 && c.bombas.isEmpty, isTrue);
      expect(ev.map((e) => e.$1), containsAllInOrder([Suceso.mueve, Suceso.bombardea, Suceso.muere]));
    });

    test('el dron no puede con la dama ni con el rey', () {
      final a = _dibuja(['d..t...r', _nada, _nada, _nada, _nada, _nada, _nada, 'R.......']);
      expect(a.blancosDe(Ataque.dron, 0), [3]);
      final b = a.juega(_usa(Ataque.dron, 3));
      expect('${(b.tab[3] != 0, b.zonaMarcada(b.bombas.single))}', '(true, {3})');
      // Quien se queda, cae; quien se aparta, se salva.
      expect(b.juega((7, 15)).tab[3], 0);
      expect(b.juega((3, 11)).cuantas(1), 3);
    });

    test('el tanque aparta a los suyos, atraviesa barreras, aplasta con chaleco y se queda', () {
      final a = _dibuja(['.......r', '...d....', '...p....', _nada, _nada, _nada, '...P....', 'R.......'])
        ..tab[18] = 0
        ..tab[19] |= 16
        ..tab[35] = barrera;
      expect(a.blancosDe(Ataque.tanque, 0), [19]);
      final n = a.juega(_usa(Ataque.tanque, 19)).juega((7, 6));
      expect((n.tab[19], n.tab[35], n.tab[51] != 0, n.tab[11] != 0, n.bajas[0]), (barrera, 0, true, true, 1));
      // Si todos se quitan, pasa de largo.
      final solo = _dibuja(['.......r', _nada, '...t....', _nada, _nada, _nada, _nada, 'R.......']).juega(_usa(Ataque.tanque, 19)).juega((19, 20));
      expect((solo.cuantas(1), solo.tab[19], solo.bombas.length), (2, 0, 0));
      // Con el rey delante no hay a quién aplastar.
      expect(_dibuja(['r.......', _nada, _nada, _nada, _nada, _nada, _nada, 'R.......']).blancosDe(Ataque.tanque, 0), isEmpty);
    });

    test('la nube deja sin moverse a quien empieza su turno dentro, de los dos bandos, y se va', () {
      var a = _dibuja(['.......r', '..c.....', '...T....', _nada, _nada, _nada, _nada, 'R......P']).juega(_usa(Ataque.gas, 18));
      expect(a.jugadas.where((m) => m.$1 == 10), isEmpty);
      a = a.juega((7, 6));
      expect(a.jugadas.where((m) => m.$1 == 19), isEmpty);
      a = a.juega((56, 57)).juega((6, 7));
      expect(a.nubes, isEmpty);
      expect(a.jugadas.where((m) => m.$1 == 19), isNotEmpty);
    });

    test('la mina salta bajo un rival, no bajo los suyos, y el rey la desactiva', () {
      final a = _dibuja(['t......r', _nada, _nada, _nada, _nada, _nada, _nada, 'R......T']).juega(_usa(Ataque.mina, 16));
      final n = a.juega((0, 16));
      expect('${(n.tab[16], n.minas, n.bajas[0])}', '(0, [], 1)');
      final b = a.juega((7, 6)).juega((63, 23)).juega((6, 7)).juega((23, 16));
      expect('${(b.tab[16] != 0, b.minas)}', '(true, [32])');
      final c = (_dibuja(['.......r', _nada, _nada, _nada, _nada, _nada, _nada, 'R.......'], turno: 1)..minas = [15 * 2]).juega((7, 15));
      expect('${(c.reyDe(1), c.minas, c.ganador)}', '(15, [], null)');
    });

    test('el muro pone tres barreras y no gasta el turno', () {
      final n = _dibuja(['.......r', _nada, _nada, _nada, _nada, _nada, _nada, 'R.......']).juega(_usa(Ataque.muro, 35));
      expect(([34, 35, 36].every((i) => n.tab[i] == barrera), n.turno, n.muros[0]), (true, 0, 0));
    });

    test('ninguna carta tumba a un rey, ni con un barril al lado', () {
      final a = _dibuja(['...cr...', '...*....', _nada, _nada, _nada, _nada, _nada, 'R.......']);
      for (final x in Ataque.values) {
        for (final z in a.blancosDe(x, 0)) {
          var n = a.juega(_usa(x, z));
          if (n.turno == 1) n = n.juega(n.jugadas.first);
          expect(n.reyDe(1), greaterThanOrEqualTo(0), reason: '${x.nombre} en $z');
        }
      }
    });

    test('la carta en la mano no se paga y la de salida se elige una vez', () {
      final a = _dibuja(['t......r', _nada, _nada, _nada, _nada, _nada, _nada, 'R.......'], monedas: 0)..salida = [[1, 2, 5], []];
      expect(a.jugadas.any(esGuerra), isFalse);
      final b = a.juega((escoge + 1, 0));
      expect('${(b.salida[0], b.mano[0], b.turno, b.hechas)}', '([], [1], 0, 0)');
      final c = b.juega(_usa(Ataque.dron, 0));
      expect('${(c.monedas[0], c.mano[0], c.tab[0])}', '(0, [], ${codigo(1, Ficha.torre)})');
    });

    test('perder una pieza paga dos monedas y comer, una', () {
      final n = _dibuja(['t......r', _nada, _nada, _nada, _nada, _nada, _nada, 'T..R....'], monedas: 0).juega((56, 0));
      expect(n.monedas, [1, 2]);
    });

    test('la puja: gana quien más pone, solo paga quien gana y sigue la batalla', () {
      final p = Partida.grande(personas: 2, semilla: 3, partes: Parte.grande(99))
        ..arena.monedas = [5, 8]
        ..arena.hechas = Arsenal.cadaPuja - 1;
      p.aplica(p.arena.jugadas.first);
      expect((p.fase, p.premio != null, p.quien), (Fase.subasta, true, 0));
      p.puja(4);
      expect(p.selladas, isFalse);
      final q = Partida.deJson(jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>)..puja(6);
      final carta = q.premio!.index;
      expect(q.ganaPuja, 1);
      q.adjudica();
      expect((q.fase, q.premio, q.arena.mano[1].last), (Fase.juega, null, carta));
      expect(q.arena.monedas, [5, 2]);
    });

    test('guardar, dar la vuelta y jugar al azar no rompen nada', () {
      for (var s = 0; s < 6; s++) {
        final p = Partida.grande(personas: 2, semilla: s, partes: Parte.grande(99)), z = Random(s);
        for (var n = 0; n < 400 && p.arena.ganador == null; n++) {
          if (p.fase == Fase.subasta) {
            p.puja(z.nextInt(p.dinero + 1));
            p.puja(z.nextInt(p.dinero + 1));
            p.adjudica();
          }
          final cartas = [for (final m in p.arena.jugadas) if (esGuerra(m)) m], l = cartas.isNotEmpty && z.nextInt(3) == 0 ? cartas : p.arena.jugadas;
          p.aplica(l[z.nextInt(l.length)]);
          final a = p.arena;
          expect(jsonEncode(Arena.deJson(jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>).aJson()), jsonEncode(a.aJson()));
          expect(a.vuelta().vuelta().minas, a.minas);
          expect(a.monedas.every((x) => x >= 0 && x <= Arsenal.maxMonedas), isTrue);
        }
      }
    });
  });
}
