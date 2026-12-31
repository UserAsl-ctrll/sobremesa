import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';

/// «Sin suerte» se promete en la pantalla, así que se comprueba: el dado no se tira en toda la partida.
void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('sin suerte no se tira ni un dado, y el tablero es igual para los dos', () {
    var bajas = 0, armas = 0, almas = 0;
    for (var s = 0; s < 60; s++) {
      final p = Partida.grande(personas: 1, semilla: s, partes: Parte.sinSuerte), z = Random(s), t = p.arena.tab;
      for (var i = 0; i < t.length ~/ 2; i++) {
        // Del revés en columnas: cada rey tiene enfrente al otro.
        expect(tipoDe(t[i]) == 0, tipoDe(t[63 - i]) == 0, reason: 'semilla $s, casilla $i');
        expect(t[i] == barril || t[i] == barrera ? t[i] : 0, t[63 - i] == barril || t[63 - i] == barrera ? t[63 - i] : 0, reason: 'semilla $s, casilla $i');
      }
      expect(p.arena.ley, isNull);
      expect(p.arena.cosas, isEmpty);
      final dado = p.arena.azar;
      for (var n = 0; n < 160 && p.arena.ganador == null; n++) {
        final l = p.arena.jugadas.toList();
        if (l.isEmpty) break;
        // Mejor atacar que pasear: así salen armas, almas y poderes.
        final a = [for (final m in l) if (m.$2 >= 0 && m.$2 < 64 && m.$1 >= 0 && m.$1 < 64 && esPieza(p.arena.tab[m.$2])) m], de = a.isNotEmpty && z.nextInt(3) > 0 ? a : l;
        p.arena = p.arena.juega(de[z.nextInt(de.length)]);
        expect(p.arena.azar, dado, reason: 'semilla $s, jugada $n');
      }
      bajas += 32 - p.arena.cuantas(0) - p.arena.cuantas(1);
      armas += p.arena.tab.where((c) => esPieza(c) && armaDe(c) != null).length;
      almas += p.arena.tab.where((c) => esPieza(c) && almaDe(c) != null).length;
    }
    // Y no porque no pase nada.
    expect(bajas, greaterThan(300));
    expect(armas, greaterThan(0));
    expect(almas, greaterThan(0));
  });

  testWidgets('se elige junto al nivel, y no toca la racha ni los estrenos', (t) async {
    final m = await pon(t, (m) {
      m
        ..ponNumero('polvora_grandes', 4)
        ..ponNumero('polvora_racha', 2)
        ..ponNumero('polvora_elige', 1);
      return MaterialApp(home: PolvoraPantalla(memoria: m));
    });
    await toca(t, 'nivel_movil');
    await toca(t, 'suerte1');
    expect(sinSuerte(m), isTrue);
    await toca(t, 'entendido');
    expect(find.textContaining('Sin suerte'), findsOneWidget);
    await toca(t, 'grande');
    expect(find.byType(PolvoraJuego), findsOneWidget);
    final p = t.widget<PolvoraJuego>(find.byType(PolvoraJuego)).partida;
    expect(p.partes, Parte.sinSuerte);
    p.arena = Arena.dibujada(['r...R...', for (var i = 0; i < 7; i++) '........'], partes: Parte.sinSuerte);
    apuntaGrande(m, p);
    expect([m.numero('polvora_grandes', 0), m.numero('polvora_racha', 0), m.numero('polvora_elige', 0)], [4, 2, 1]);
  });
}
