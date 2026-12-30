import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_escena.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_sprites.dart';

import 'ayuda.dart';

/// De 1 (iguales) a 21 (negro sobre blanco), como lo mide la norma de accesibilidad.
double contraste(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + .05) / (min(x, y) + .05);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'polvora_primeras_g': 0xFFFFFF, 'polvora_pistas': 0xFFFFFF});
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });

  testWidgets('una carta de guerra que deja al rey a tiro avisa antes', (t) async {
    // El peón rival tapa a su propia torre: quitarlo de en medio con el dron abre la columna del rey.
    final partes = Parte.junta(const [Parte.rey, Parte.arsenal]);
    final a = Arena.dibujada(['t......r', '........', '........', 'p.......', '........', '........', '........', 'R......T'], partes: partes)..mano[0].add(Ataque.dron.index);
    final p = Partida.grande(personas: 1, semilla: 1, partes: partes)..arena = a;
    expect(a.jaque(0), isFalse);
    await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'x')));
    await toca(t, 'arsenal0');
    await toca(t, 'carta_dron');
    await toca(t, 'c24');
    expect(p.arena.hechas, 0);
    expect(find.textContaining('Así te comen el rey'), findsOneWidget);
    await toca(t, 'c24');
    expect(p.arena.hechas, greaterThan(0));
  });

  test('cada pieza se separa de las dos casillas, y las cajas del fondo', () {
    final blanca = colorDe('l', 0)!, negra = colorDe('l', 1)!;
    expect(contraste(blanca, arena), greaterThan(1.5));
    expect(contraste(blanca, pizarra), greaterThan(3));
    expect(contraste(negra, arena), greaterThan(7));
    expect(contraste(negra, pizarra), greaterThan(3));
    expect(contraste(arena, pizarra), greaterThan(2));
    expect(contraste(borde, noche2), greaterThan(3));
    for (final x in [hueso, cian]) {
      expect(contraste(x, noche2), greaterThan(4.5));
    }
  });

  testWidgets('se toca cualquier cosa del tablero y se lee qué es', (t) async {
    final partes = Parte.junta(Parte.values), nada = '........';
    final p = Partida.grande(personas: 1, semilla: 1, partes: partes)..arena = Arena.dibujada(['r.......', nada, nada, '...*....', nada, nada, nada, 'T......R'], partes: partes);
    p.arena.cosas.add(20 * 16 + Cosa.rifle.index);
    p.arena.tab[24] = barrera;
    p.arena.minas = [33 * 2 + 1, 34 * 2];
    final hay = p.arena.tab.indexed.where((x) => x.$2 != 0 && !esPieza(x.$2)).toList();
    await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'polvora_grande')));
    for (final (i, que) in [for (final (i, c) in hay) (i, c == barrera ? 'Barrera' : 'Barril'), (20, 'Rifle'), (33, 'Mina rival'), (34, 'Tu mina')]) {
      await toca(t, 'c$i');
      expect(find.text(que), findsOneWidget, reason: que);
    }
    await toca(t, 'c45');
    expect(find.text('Tu mina'), findsNothing);
    for (final x in ['Arsenal', 'Forja', 'Poder']) {
      expect(find.text(x), findsWidgets);
    }
  });
}
