import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/bancales_escuela.dart';
import 'package:sobremesa/bancales_reglas.dart';
import 'package:sobremesa/bancales_subida.dart';

Monte _m(List<String> f, {List<String>? alto, List<List<Naipe>>? manos}) => Monte(f.length, alto == null ? List.filled(f.length * f.length, 1) : [for (final x in alto) for (final c in x.split('')) int.parse(c)],
    tab: [for (final x in f) for (final c in x.split('')) '.xo#'.indexOf(c)], manos: manos)
  ..agua = [9, 9];

void main() {
  test('es go: se captura sin aire, no hay suicidio, y el ko espera', () {
    final a = _m(['.xo..', 'x.xo.', '.xo..', '.....', '.....'])..turno = 1;
    // Las blancas capturan la del centro izquierda y las negras no pueden volver enseguida.
    expect(a.puede(poner(0)), isFalse, reason: 'sin aire');
    final k = _m(['.xo..', 'xo.o.', '.xo..', '.....', '.....']);
    expect(k.juega(poner(7)), {6});
    expect(k.agua[0], 10);
    expect(k.pega(poner(6)), contains('quitar'));
    k
      ..juega(poner(24))
      ..juega(poner(20));
    expect(k.puede(poner(6)), isTrue);
  });

  test('un cortado separa: ni aire ni grupo', () {
    final a = _m(['...', '.x.', '...'], alto: ['000', '121', '000']);
    expect(a.grupo(4).$2, {3, 5});
    expect(_m(['.x.', '.x.', '...'], alto: ['000', '121', '000']).grupo(4).$1, {4});
  });

  test('lo alto vale más, y lo vacío es de quien lo rodea', () {
    final a = _m(['.x.', 'xx.', '..o'], alto: ['211', '111', '111']);
    expect(a.dueno()[0], negra);
    expect(a.puntos(), [3 + 2 + 2 + 2, 2]);
  });

  test('cada carta hace lo que dice', () {
    List<List<Naipe>> con(Carta c, [bool mejor = false]) => [[Naipe(c, mejor)], [Naipe(c, mejor)]];
    final v = ['.....', '.....', '..o..', '.....', '.....'];
    var a = _m(v, manos: con(Carta.alzar))..juega((0, 12, -1));
    expect([for (final i in [12, 13, 17, 18, 11]) a.alto[i]], [2, 2, 2, 2, 1]);
    expect((a.turno, a.agua[0], a.manos[0].length), (0, 7, 0), reason: 'tras la carta se pone la piedra');
    a = _m(v, manos: con(Carta.hundir, true))..juega((0, 12, -1));
    expect(a.alto.where((x) => x == 0).length, 9);
    a = _m(v, manos: con(Carta.niebla))..juega((0, 6, -1))..juega(poner(24));
    expect((a.puede(poner(7)), a.puede(poner(3))), (false, true));
    a..juega(poner(3))..juega(poner(20));
    expect(a.puede(poner(7)), isTrue, reason: 'dura un turno');
    a = _m(v, manos: con(Carta.roca))..juega((0, 11, -1));
    expect(a.grupo(12).$2, {7, 13, 17});
    a = _m(v, manos: con(Carta.viento))..juega((0, 12, 13));
    expect((a.tab[12], a.tab[13]), (vacia, blanca));
    a = _m(v, manos: con(Carta.cambio))..juega((0, 12, -1));
    expect(a.tab[12], negra);
    a = _m(['.....', '..o..', '.oxo.', '.....', '.....'], manos: con(Carta.raiz))..juega((0, 12, -1))..juega(poner(24));
    expect(a.pega(poner(17)), contains('raíces'));
    a..juega(poner(20))..juega(poner(4));
    expect(a.puede(poner(17)), isTrue);
    a = _m(['.....', '..x..', '.xox.', '.....', '.....'], manos: con(Carta.doble))..juega((0, -1, -1))..juega(poner(24));
    expect(a.turno, 0);
    expect(a.pega(poner(17)), contains('segunda'));
    a.juega(poner(0));
    expect(a.turno, 1);
    expect(_m(v, manos: con(Carta.cambio)).pega((0, 0, -1)), isNotNull);
    expect((_m(v, manos: con(Carta.cambio))..agua = [0, 0]).pega((0, 12, -1)), contains('agua'));
  });

  test('mover el terreno puede capturar, pero no dejarte a ti sin aire', () {
    final l = lecciones.last, a = l.monte();
    expect(a.juega((0, 8, -1)), {7, 12});
    final mio = Monte(5, lecciones.last.monte().alto, tab: [for (final x in lecciones.last.monte().tab) x == 1 ? 2 : x == 2 ? 1 : 0], manos: [[const Naipe(Carta.alzar)], []]);
    expect(mio.pega((0, 8, -1)), contains('propias'));
  });

  test('cada lección se resuelve con lo suyo y con nada más', () {
    for (final l in lecciones) {
      for (final b in l.buenas) {
        final a = l.monte()..juega(l.carta == null ? poner(b) : (0, b, -1));
        if (l.titulo.contains('Salva')) expect(a.grupo(b).$2.length, 3);
        if (l.titulo.contains('Cierra')) expect([for (final i in [0, 1, 5, 6]) a.dueno()[i]], everyElement(negra));
        if (!l.titulo.contains('Salva') && !l.titulo.contains('Cierra')) expect(a.caidas, isNotEmpty, reason: l.titulo);
      }
    }
  });

  test('las montañas son iguales para los dos y nadie nace encerrado', () {
    for (var s = 0; s < 60; s++) {
      final p = subida[s % subida.length], m = tablero(p, const [], s);
      for (var i = 0; i < m.total; i++) {
        expect(m.alto[i], m.alto[m.total - 1 - i]);
        expect(m.vecinas(i).length, greaterThan(1));
        if (!p.cortados) expect(m.lados(i).any((j) => m.cortado(i, j)), isFalse);
      }
      expect(m.fuentes, {for (final i in m.fuentes) m.total - 1 - i});
    }
  });

  test('el rival captura lo que se le regala y salva lo suyo', () {
    for (var s = 0; s < 6; s++) {
      final a = _m(['.......', '..oo...', '.oxxo..', '..o....', '.......', '....x..', '.......'])..turno = 1;
      expect(Cabeza(a, 300, Random(s)).piensa().jugada, poner(24));
    }
  });

  test('las partidas acaban, todo lo que hace el rival se puede, y se guardan igual', () {
    for (var s = 0; s < 8; s++) {
      final z = Random(s);
      var m = suelta(s.isEven ? 7 : 6, s);
      for (var k = 0; !m.acabada; k++) {
        expect(k, lessThan(300));
        final j = Cabeza(m, 30, z).piensa().jugada;
        expect(m.pega(j), isNull);
        final otro = Monte.deJson(jsonDecode(jsonEncode(m.aJson())) as Map<String, dynamic>);
        m.juega(j);
        otro.juega(j);
        expect(jsonEncode(otro.aJson()), jsonEncode(m.aJson()));
        m = otro;
        for (var i = 0; i < m.total; i++) {
          if (m.tab[i] == negra || m.tab[i] == blanca) expect(m.grupo(i).$2, isNotEmpty);
        }
      }
      final d = finales(m, Cabeza.mapa(m, z)), p = m.puntos(d);
      expect(p[0] + p[1], lessThanOrEqualTo(m.alto.fold<double>(m.extra, (t, h) => t + vale(h))));
    }
  });

  test('ofertas: tres distintas, sin repetir lo que ya se lleva', () {
    var mano = <Naipe>[];
    for (var s = 0; s < 7; s++) {
      final o = ofertas(mano, Random(s));
      expect({for (final x in o) x.codigo}.length, 3);
      expect(o.any((x) => mano.any((y) => y.codigo == x.codigo)), isFalse);
      mano = conCarta(mano, o.first);
      expect(mano.length, lessThanOrEqualTo(maxCartas));
      expect({for (final x in mano) x.carta}.length, mano.length);
      if (mano.length == maxCartas && mano.where((x) => !x.mejor).length < 3) break;
    }
  });
}
