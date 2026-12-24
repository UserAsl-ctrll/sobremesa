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

    test('las mañas: carta al primer muerto, mano larga, salto con premio y más mecha', () {
      final d = _sala(mano: [Truco.cuchillo, Truco.cuchillo], rivales: [Rival(1, Ficha.peon, 32), Rival(2, Ficha.peon, 31)]);
      d.juega(0, 32);
      expect(d.mano.length, 2);
      d.juega(0, 31);
      expect(d.mano.length, 1);
      expect(Mazmorra(1, 0, Maestro.estratega).mano.length, Mazmorra.enMano + 2);
      final j = Mazmorra(1, 0, Maestro.jinete)
        ..rey = 38
        ..muros = {}
        ..barriles = {}
        ..mano = [Truco.salto]
        ..rivales = [Rival(1, Ficha.peon, 25)];
      j.juega(0, 25);
      expect((j.rey, j.polvora), (25, Mazmorra.carga - 2 + 2));
      expect(Mazmorra(1, 0, Maestro.relojera).mecha, Mazmorra(1).mecha + 1);
      for (final x in Maestro.values) {
        expect(x.mazo.length, 12, reason: x.nombre);
      }
    });

    test('la reja cierra la trampilla hasta pisar el engranaje, y nadie la cruza', () {
      final m = _sala(mano: [Truco.carrera, Truco.paso], rivales: [Rival(1, Ficha.torre, 8)])
        ..rejas = {1, 3, 7, 8, 9}
        ..engranaje = 32
        ..rivales = [Rival(1, Ficha.torre, 14)];
      expect(m.destinos(Truco.carrera), isNot(contains(8)));
      expect(m.golpes(m.rivales.single), isNot(contains(8)));
      m.juega(1, 32);
      expect((m.rejas.length, m.engranaje), (0, -1));
    });

    test('un escudo del suelo aguanta hasta el primer golpe', () {
      final m = _sala(mano: [Truco.paso], rivales: [Rival(1, Ficha.torre, 36)])..escudos = {37};
      m.juega(0, 37);
      expect((m.escudo, m.escudos.length), (true, 0));
      m.acaba();
      expect((m.escudo, m.vida, m.rasgunos), (false, Mazmorra.vidas, 0));
    });

    test('el encargo cumplido da dos premios', () {
      for (final (golpes, premios) in const [(0, 2), (1, 1)]) {
        final m = _sala(mano: [Truco.paso])
          ..rey = 8
          ..llave = true
          ..encargo = Encargo.ileso
          ..rasgunos = golpes;
        m.juega(0, 2);
        expect((m.momento, m.premios), (Momento.premio, premios));
        for (var n = 0; n < premios; n++) {
          expect(m.momento, Momento.premio);
          m.elige(m.oferta.first);
        }
        expect((m.piso, m.momento), (1, Momento.juega));
      }
    });

    test('todos los sótanos se pueden acabar a pie, también con reja', () {
      for (var s = 1; s <= 60; s++) {
        final m = Mazmorra(s, s % 4);
        for (; m.piso < Mazmorra.sotanos - 1; m..momento = Momento.premio..premios = 1..elige(null)) {
          expect(m.rejas.isNotEmpty, m.conRejas);
          expect(m.rejas.contains(m.engranaje) || m.tapa(m.engranaje < 0 ? m.rey : m.engranaje), isFalse);
          expect(m.rivales.where((r) => m.tapa(r.en)), isEmpty);
        }
      }
    });

    test('lo que se marca en rojo es donde de verdad te dan', () {
      for (var s = 1; s <= 40; s++) {
        final m = Mazmorra(s, s % 4);
        if (s.isEven) {
          m
            ..momento = Momento.premio
            ..premios = 1
            ..elige(null);
        }
        final rojo = m.peligro;
        for (var i = 0; i < Mazmorra.casillas; i++) {
          if (m.tapa(i) || m.quien(i) != null) continue;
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
          expect({for (final r in m.rivales) r.en, m.rey, ...m.muros, ...m.barriles, ...m.rejas}.length, m.rivales.length + 1 + m.muros.length + m.barriles.length + m.rejas.length, reason: 'semilla $s');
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
    // Sin un rasguño: el encargo da para dos.
    await toca(t, 'oferta0');
    await toca(t, 'oferta0');
    final n = MazmorraPantalla.guardada(m2)!;
    expect((n.piso, n.cartas), (1, x.cartas + 2));
  });

  testWidgets('con el dedo: se lleva al rey y se gasta la carta barata; se lleva una carta y ataca', (t) async {
    final x = _sala(mano: [Truco.carrera, Truco.paso, Truco.cuchillo], rivales: [Rival(1, Ficha.peon, 27)]);
    SharedPreferences.setMockInitialValues({'polvora_mazmorra:a_medias': jsonEncode(x.aJson())});
    final m = await pon(t, (m) => MaterialApp(home: MazmorraPantalla(memoria: m)));
    await arrastra(t, 'c38', 'c32');
    var y = MazmorraPantalla.guardada(m)!;
    expect((y.rey, y.polvora, '${y.mano}'), (32, Mazmorra.carga - 1, '${[Truco.carrera, Truco.cuchillo]}'));
    // Donde no llega ninguna, vuelve a su sitio.
    await arrastra(t, 'c32', 'c0');
    expect(MazmorraPantalla.guardada(m)!.rey, 32);
    await arrastra(t, 'carta1', 'c27');
    y = MazmorraPantalla.guardada(m)!;
    expect((y.rey, y.rivales.length), (32, 0));
  });

  testWidgets('al llegar hondo se puede elegir quién baja', (t) async {
    SharedPreferences.setMockInitialValues({'polvora_mazmorra_mejor': 5});
    final m = await pon(t, (m) => MaterialApp(home: MazmorraPantalla(memoria: m)));
    expect(find.text('Llega al sótano 7 para que baje.'), findsOneWidget);
    await toca(t, 'quien_relojera');
    expect(MazmorraPantalla.guardada(m), isNull);
    await toca(t, 'quien_jinete');
    expect(MazmorraPantalla.guardada(m)!.maestro, Maestro.jinete);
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
