import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_mazmorra_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart' show Ficha;

import 'ayuda.dart';

/// Un sótano vacío con el rey en medio de la fila de abajo, y lo que se diga.
Mazmorra _sala({List<Truco> mano = const [], List<Rival> rivales = const [], Set<int> barriles = const {}, Set<int> muros = const {}}) => Mazmorra(1)
  ..rey = 38
  ..salida = 2
  ..llaveEn = 12
  ..mano = [...mano]
  ..rivales = [...rivales]
  ..barriles = {...barriles}
  ..muros = {...muros};

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Reglas de la mazmorra', () {
    test('cada carta mueve como su pieza y gasta su pólvora', () {
      final m = _sala(mano: [Truco.paso, Truco.salto, Truco.carrera], muros: {26});
      expect(m.destinos(Truco.paso), {31, 32, 33, 37, 39});
      expect(m.destinos(Truco.salto), {25, 27, 30, 34});
      expect(m.destinos(Truco.carrera), {32, 36, 37, 39, 40, 41});
      m.juega(1, 25);
      expect((m.rey, m.polvora, m.mano.length), (25, 0, 2));
      expect(m.puede(0), isFalse);
    });

    test('una baja devuelve pólvora, y limpiar el sótano, una vida', () {
      final m = _sala(mano: [Truco.paso], rivales: [Rival(1, Ficha.peon, 32)])..vida = 1;
      m.juega(0, 32);
      expect((m.rey, m.polvora, m.vida, m.bajas), (32, Mazmorra.carga, 2, 1));
    });

    test('quien aguanta dos golpes no se mueve del sitio con el primero, y suelta la llave al caer', () {
      final m = _sala(mano: [Truco.paso, Truco.cuchillo], rivales: [Rival(1, Ficha.torre, 32, vida: 2, llave: true)])..llaveEn = -1;
      m.juega(0, 32);
      expect((m.rey, m.rivales.single.vida), (38, 1));
      m.juega(0, 32);
      expect((m.rey, m.rivales.length, m.llaveEn, m.llave), (38, 0, 32, false));
    });

    test('el disparo a un barril alcanza a quien tenga pegado, también al rey', () {
      final m = _sala(mano: [Truco.disparo], barriles: {32}, rivales: [Rival(1, Ficha.peon, 27)]);
      m.juega(0, 32);
      expect((m.vida, m.rivales.length, m.barriles.length), (Mazmorra.vidas - 1 + 1, 0, 0));
    });

    test('sin llave la trampilla no se abre', () {
      final m = _sala(mano: [Truco.paso, Truco.paso])..rey = 8;
      m.juega(0, 2);
      expect(m.momento, Momento.juega);
      m
        ..llave = true
        ..rey = 8
        ..juega(0, 2);
      expect(m.momento, Momento.premio);
    });

    test('el chaleco para un golpe y la jaula deja quieto a quien sea', () {
      final m = _sala(mano: [Truco.chaleco, Truco.jaula], rivales: [Rival(1, Ficha.torre, 2), Rival(2, Ficha.torre, 36)]);
      expect((m.copia()..acaba()).vida, Mazmorra.vidas - 2);
      m.juega(0, 38);
      expect((m.copia()..acaba()).vida, Mazmorra.vidas - 1);
      m.juega(0, 2);
      expect((m..acaba()).vida, Mazmorra.vidas);
    });

    test('sin mecha, cada turno cuesta una vida', () {
      final m = _sala()..mecha = 1;
      expect((m..acaba()).vida, Mazmorra.vidas);
      expect((m..acaba()).vida, Mazmorra.vidas - 1);
    });

    test('lo que se marca en rojo es donde de verdad te dan', () {
      for (var s = 1; s <= 40; s++) {
        final m = Mazmorra(s, s % 4), rojo = m.peligro;
        for (var i = 0; i < Mazmorra.casillas; i++) {
          if (m.muros.contains(i) || m.barriles.contains(i) || m.quien(i) != null) continue;
          final n = m.copia()..rey = i;
          expect((n..acaba()).vida < Mazmorra.vidas, rojo.contains(i), reason: 'semilla $s, casilla $i');
        }
      }
    });

    test('jugando a lo loco nunca se pierde ni se duplica una carta, y lo guardado vuelve igual', () {
      for (var s = 1; s <= 60; s++) {
        final m = Mazmorra(s, s % 4), azar = Random(s);
        for (var n = 0; n < 300 && (m.momento == Momento.juega || m.momento == Momento.premio); n++) {
          final antes = m.cartas;
          if (m.momento == Momento.premio) {
            final quita = azar.nextBool() && m.puedeQuitar;
            quita ? m.quita(m.todas.first) : m.elige(m.oferta.first);
            expect(m.cartas, antes + (quita ? -1 : 1));
          } else {
            final l = [for (var i = 0; i < m.mano.length; i++) if (m.puede(i)) i];
            if (l.isEmpty || azar.nextInt(4) == 0) {
              m.acaba();
            } else {
              final i = l[azar.nextInt(l.length)], d = m.destinos(m.mano[i]).toList();
              m.juega(i, d[azar.nextInt(d.length)]);
            }
            expect(m.cartas, antes);
          }
          expect({for (final r in m.rivales) r.en, m.rey, ...m.muros, ...m.barriles}.length, m.rivales.length + 1 + m.muros.length + m.barriles.length, reason: 'semilla $s');
          final x = jsonEncode(m.aJson());
          expect(jsonEncode(Mazmorra.deJson(jsonDecode(x) as Map<String, dynamic>).aJson()), x);
        }
      }
    });
  });

  testWidgets('se juega una carta, se guarda, se baja y se elige premio', (t) async {
    final x = _sala(mano: [Truco.paso, Truco.salto])
      ..rey = 8
      ..llave = true
      ..llaveEn = -1;
    SharedPreferences.setMockInitialValues({'polvora_mazmorra:a_medias': jsonEncode(x.aJson())});
    final m = await pon(t, (m) => MaterialApp(home: MazmorraPantalla(memoria: m)));
    await toca(t, 'carta0');
    await toca(t, 'c9');
    expect(MazmorraPantalla.guardada(m)!.rey, 9);
    await toca(t, 'acaba');
    expect(MazmorraPantalla.guardada(m)!.turnos, 1);
    // Se rompe la pantalla y se vuelve: sigue donde estaba.
    SharedPreferences.setMockInitialValues({'polvora_mazmorra:a_medias': jsonEncode(x.aJson())});
    await t.pumpWidget(const SizedBox());
    final m2 = await pon(t, (m) => MaterialApp(home: MazmorraPantalla(memoria: m)));
    await toca(t, 'carta0');
    await toca(t, 'c2');
    expect(find.text('¿Qué te llevas?'), findsOneWidget);
    await toca(t, 'oferta0');
    final n = MazmorraPantalla.guardada(m2)!;
    expect((n.piso, n.cartas), (1, x.cartas + 1));
  });

  testWidgets('al caer se cuenta hasta dónde se ha llegado y se empieza otra', (t) async {
    final x = _sala(rivales: [Rival(1, Ficha.torre, 36)])..vida = 1;
    SharedPreferences.setMockInitialValues({'polvora_mazmorra:a_medias': jsonEncode(x.aJson())});
    final m = await pon(t, (m) => MaterialApp(home: MazmorraPantalla(memoria: m)));
    expect(find.text('Acabar turno: −1'), findsOneWidget);
    await toca(t, 'acaba');
    expect(find.text('Aquí te quedas'), findsOneWidget);
    expect(m.numero('polvora_mazmorra_mejor', 0), 1);
    expect(MazmorraPantalla.guardada(m), isNull);
    await toca(t, 'otra');
    expect(MazmorraPantalla.guardada(m)!.vida, Mazmorra.vidas);
  });
}
