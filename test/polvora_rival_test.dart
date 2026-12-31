import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_sprites.dart';

/// Los rivales del tablero grande: quién toca, qué recuerdan y qué hacen con ello.
void main() {
  Partida acaba(Partida p, int gana, Ficha con) => p
    ..arena.ganador = gana
    ..marcas.remate = con.index;

  test('cada rival tiene cara, voz y un plan que casa con la semilla', () {
    for (final r in Adversario.values) {
      expect(iconos[r.dibujo]!.length, 16);
      expect(iconos[r.dibujo]!.every((x) => x.length == 16), isTrue);
      for (var n = 0; n < 20; n++) {
        final p = Partida.grande(personas: 1, semilla: r.semilla(Random(n)));
        expect((p.rival, p.estilo), (r, r.estilo));
      }
    }
    expect(Partida.grande(personas: 2, semilla: 1).rival, isNull);
  });

  test('se queda hasta que le ganas, y vuelve sabiendo cómo', () async {
    SharedPreferences.setMockInitialValues({});
    final m = Memoria(await SharedPreferences.getInstance());
    final r = rivalDe(m);
    expect(saludoDe(m, r), r.saluda);
    apuntaGrande(m, acaba(partidaGrande(m), 1, Ficha.peon));
    expect(rivalDe(m), r);
    expect(saludoDe(m, r), r.saluda, reason: 'sin jugadas no hay cuenta que echar');
    apuntaGrande(m, acaba(partidaGrande(m), 0, Ficha.dama));
    expect(rivalDe(m), r.siguiente);
    expect(partidaGrande(m).rencor, isNull);
    // Tras ganar a los demás, vuelve a tocarle.
    for (var n = 1; n < Adversario.values.length; n++) {
      apuntaGrande(m, acaba(partidaGrande(m), 0, Ficha.torre));
    }
    expect((rivalDe(m), rencorDe(m, r)), (r, Ficha.dama));
    expect(saludoDe(m, r), 'Me ganaste con la dama. Hoy voy a por ella.');
    final p = partidaGrande(m);
    expect((p.rencor, p.cabeza.rencor), (Ficha.dama, Ficha.dama));
    expect(Partida.deJson(p.aJson()).rencor, Ficha.dama);
  });

  test('con rencor, entre dos capturas iguales elige la que dijo', () {
    // La torre del móvil puede comerse un caballo o un alfil, que valen lo mismo.
    final a = Arena.dibujada(['.......r', '........', '........', '.C.t.A..', '........', '........', '........', 'R.......'], turno: 1, partes: Parte.grande(0));
    for (final (f, i) in [(Ficha.caballo, 25), (Ficha.alfil, 29)]) {
      for (var n = 0; n < 8; n++) {
        expect(piensa(a.copia(), Cabeza('', 1, 4000, 1, 0, null, null, f), Random(n)).$2, i);
      }
    }
  });
}
