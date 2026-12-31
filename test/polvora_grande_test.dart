import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_sprites.dart';
import 'package:sobremesa/polvora_escena.dart';

import 'ayuda.dart';

final _partes = Parte.junta(const [Parte.rey, Parte.muros]);

/// Un tablero de 8 × 8 dibujado, con las barreras que se digan.
Arena _dibuja(List<String> filas, {int turno = 0, int muros = 3}) => Arena.dibujada(filas, turno: turno, partes: _partes)
  ..muros[0] = muros
  ..muros[1] = muros;

const _nada = '........';

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Reglas del 8 × 8', () {
    test('las piezas empiezan donde siempre, y empieza la persona', () {
      final p = Partida.grande(personas: 1, semilla: 3, partes: Parte.grande(0)), a = p.arena;
      expect((a.ancho, a.alto, p.fase, a.turno), (8, 8, Fase.juega, 0));
      const fondo = [Ficha.torre, Ficha.caballo, Ficha.alfil, Ficha.dama, Ficha.rey, Ficha.alfil, Ficha.caballo, Ficha.torre];
      for (var x = 0; x < 8; x++) {
        expect((fichaDe(a.tab[x]), bandoDe(a.tab[x])), (fondo[x], 1));
        expect((fichaDe(a.tab[8 + x]), fichaDe(a.tab[48 + x])), (Ficha.peon, Ficha.peon));
        expect((fichaDe(a.tab[56 + x]), bandoDe(a.tab[56 + x])), (fondo[x], 0));
      }
      expect(a.muros, [3, 3]);
      expect(conChaleco(a.tab[a.reyDe(0)]) && conChaleco(a.tab[a.reyDe(1)]), isTrue);
    });

    test('el peón puede salir con dos casillas, y solo desde su fila', () {
      final a = _dibuja(['r.......', _nada, _nada, _nada, _nada, 'P.......', '.P......', '.......R']);
      Set<int> van(int i) => {for (final m in a.jugadas) if (m.$1 == i) m.$2};
      expect(van(49), {41, 33});
      expect(van(40), {32});
    });

    test('cada ejército sale con sus piezas, sus pistolas y sus cartas, y se guarda', () {
      for (final x in Tropa.values) {
        expect(x.detras.length, 8);
        expect([for (var i = 0; i < 8; i++) if (x.detras[i] == Ficha.rey) i], [4], reason: 'un rey, y en su sitio');
        for (final c in x.cartas) {
          expect(Partida.sirve(c, x.formacion), isTrue, reason: '${x.nombre}: ${c.nombre}');
        }
      }
      final p = Partida.grande(personas: 1, semilla: 5, cartas: [[Cartucho.mula, Cartucho.doble], const []], tropas: const [Tropa.jinetes, Tropa.pistoleros]);
      expect([for (final b in [0, 1]) p.arena.tab.where((c) => esPieza(c) && bandoDe(c) == b && fichaDe(c) == Ficha.caballo).length], [4, 3]);
      expect([for (final b in [0, 1]) p.arena.tab.where((c) => esPieza(c) && bandoDe(c) == b && armaDe(c) == Arma.pistola).length], [0, 1]);
      // La carta repetida no cuenta dos veces.
      expect(p.cartuchos[0], [Cartucho.perdigones, Cartucho.mula, Cartucho.doble]);
      expect((p.arena.tiene(1, Cartucho.rebote), p.arena.tiene(0, Cartucho.rebote)), (true, false));
      final q = Partida.deJson(jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>);
      expect(q.tropas, p.tropas);
      expect(q.cartuchos, p.cartuchos);
      // Sin elegir, el de siempre y sin cartas.
      final n = Partida.grande(personas: 1, semilla: 5);
      expect((n.tropas, n.cartuchos[0].length + n.cartuchos[1].length), (null, 0));
    });

    test('se gana al caer el rey, aunque queden piezas', () {
      final b = _dibuja(['r..T....', _nada, 'pppp....', _nada, _nada, _nada, _nada, '.......R']);
      expect(b.jaque(1), isTrue);
      final n = b.juega((3, 0));
      expect(n.ganador, 0);
      expect(n.cuantas(1), 4);
    });

    test('con el chaleco el rey aguanta un golpe', () {
      final a = _dibuja(['r..T....', _nada, _nada, _nada, _nada, _nada, _nada, '.......R']);
      a.tab[0] = a.tab[0] | (conChaleco(a.tab[0]) ? 0 : Partida.grande(personas: 1, semilla: 1).arena.tab.firstWhere((c) => esPieza(c) && fichaDe(c) == Ficha.rey && bandoDe(c) == 1) & ~a.tab[0]);
      expect(conChaleco(a.tab[0]), isTrue);
      expect(a.jaque(1), isFalse);
      final n = a.juega((3, 0));
      expect(n.ganador, isNull);
      expect(n.reyDe(1), 0);
      expect(conChaleco(n.tab[0]), isFalse);
    });

    test('un poder que atraviesa las barreras también es jaque', () {
      final a = _dibuja(['...r....', '...p....', _nada, _nada, _nada, _nada, _nada, '...T...R']);
      final b = Arena.dibujada(['...r....', '...p....', _nada, _nada, _nada, _nada, _nada, '...T...R'], carga: Arena.cargaLlena, partes: _partes | 1 << Parte.poderes.index);
      expect(a.jaque(1), isFalse);
      expect(b.jaque(1), isTrue);
    });

    test('con otro rey en pie, perder uno no es jaque', () {
      expect(_dibuja(['r..T....', _nada, _nada, _nada, _nada, _nada, 'r.......', '.......R']).jaque(1), isFalse);
      expect(_dibuja(['r..T....', _nada, _nada, _nada, _nada, _nada, _nada, '.......R']).jaque(1), isTrue);
    });

    test('el jaque avisa siempre que el rey puede caer, y nunca de más', () {
      var avisos = 0;
      for (var s = 1; s <= 12; s++) {
        final azar = Random(s);
        var a = Partida.grande(personas: 1, semilla: s, partes: Parte.grande(99)).arena;
        for (var n = 0; n < 60 && a.ganador == null; n++) {
          for (final b in [0, 1]) {
            final x = a.copia()..turno = 1 - b..ciega = true;
            final cae = a.reyDe(b) >= 0 && x.jugadas.any((m) {
              // El móvil solo puede soltar el poder que ha anunciado.
              if (b == 0 && esPoder(m) && (m.$1 - poder, m.$2) != (a.quienApunta, a.blanco)) return false;
              final y = x.juega(m);
              return !esTirada(m) && y.ganador == 1 - b && y.reyDe(b) < 0;
            });
            expect(a.jaque(b), cae, reason: 'semilla $s, jugada $n, bando $b');
            if (cae) avisos++;
          }
          final l = a.jugadas;
          a = a.juega(l[azar.nextInt(l.length)]);
          if (a.turno == 0) a.preparaPoder(1);
        }
      }
      expect(avisos, greaterThan(20));
    });

    test('una barrera corta el paso, gasta el turno y se rompe de un golpe', () {
      final a = _dibuja(['...r....', _nada, _nada, _nada, _nada, _nada, _nada, '...T...R'], turno: 1);
      expect(a.jaque(1), isTrue);
      final n = a.juega((muro, 27));
      expect((n.turno, n.tab[27]), (0, barrera));
      expect(n.muros, [3, 2]);
      expect(n.jaque(1), isFalse);
      // La torre no pasa, pero puede romperla.
      final van = {for (final m in n.jugadas) if (m.$1 == 59) m.$2};
      expect(van.contains(27), isTrue);
      expect(van.contains(19), isFalse);
      expect(n.juega((59, 27)).tab[27], isNot(barrera));
    });

    test('no se levantan encima de nadie, ni en las dos filas del rival, ni sin barreras', () {
      final a = _dibuja(['r.......', _nada, _nada, '...p....', _nada, _nada, _nada, 'R.......']);
      final l = a.solares(0);
      expect(l.any((i) => i < 16 || a.tab[i] != 0), isFalse);
      expect(l, hasLength(64 - 16 - 2));
      expect(_dibuja(['r.......', _nada, _nada, _nada, _nada, _nada, _nada, 'R.......'], muros: 0).jugadas.any(esMuro), isFalse);
    });

    test('el aviso distingue lo que se pierde gratis de un cambio justo', () {
      // El peón de la izquierda no lo cubre nadie; al caballo de la derecha lo cubre una torre y lo ataca otra.
      final a = _dibuja(['r......t', _nada, _nada, 't.......', _nada, 'P......C', _nada, 'R......T'], muros: 0);
      expect(a.amenazadas(0), containsAll([40, 47]));
      expect(a.colgadas(0), contains(40));
      expect(a.colgadas(0), isNot(contains(47)));
    });

    test('ida y vuelta al guardado, con barreras puestas', () {
      final p = Partida.grande(personas: 2, semilla: 9, tino: 3.4, partes: Parte.grande(4));
      p
        ..aplica((52, 36))
        ..aplica((muro, 28));
      final q = Partida.deJson(p.aJson());
      expect(q.arena.tab, p.arena.tab);
      expect((q.grande, q.tino, q.partes), (true, 3.4, p.partes));
      expect(q.arena.muros, [3, 2]);
      expect(q.arena.jugadas, p.arena.jugadas);
    });

    test('por la red solo vale una barrera que se pueda poner', () {
      final p = Partida.red(semilla: 2, partes: Parte.grande(0));
      final b = p.arena.turno, sitio = p.arena.solares(b).first;
      expect(p.vale(b, ['mueve', muro, sitio]), isTrue);
      expect(p.vale(1 - b, ['mueve', muro, sitio]), isFalse);
      expect(p.vale(b, ['mueve', muro, p.arena.reyDe(b)]), isFalse);
    });

    test('el nivel sube al ganar y baja más al perder', () {
      expect(Partida.ajusta(3, true, 60), greaterThan(3));
      expect(3 - Partida.ajusta(3, false, 60), greaterThan(Partida.ajusta(3, true, 60) - 3));
      expect(Partida.ajusta(0, false, 10), 0);
      expect(Partida.ajusta(12, true, 10), 12);
    });

    test('cada partida estrena una cosa hasta tenerlas todas', () {
      int cuantas(int n) => Parte.values.where((x) => hayParte(Parte.grande(n), x)).length;
      for (var n = 1; n < Parte.estrenos.length - 1; n++) {
        expect(cuantas(n), cuantas(n - 1) + 1);
      }
      expect(cuantas(50), Parte.estrenos.length + 3);
    });

    test('doce partidas del móvil contra sí mismo acaban siempre', () {
      for (var s = 0; s < 12; s++) {
        final p = Partida.grande(personas: 1, semilla: s, partes: Parte.grande(s)), z = Random(s);
        while (p.arena.ganador == null) {
          p.aplica(piensa(p.arena, const Cabeza('', 1, 200, .6, .2), z));
        }
        expect(p.arena.hechas, lessThanOrEqualTo(p.arena.cota));
      }
    });
  });

  group('Pantallas del 8 × 8', () {
    Widget app(Widget w) => MaterialApp(key: UniqueKey(), home: w);
    Partida con(Arena a, {int personas = 2}) => Partida.grande(personas: personas, semilla: 1, partes: _partes)..arena = a;

    for (final (tam, letra) in tamanos) {
      testWidgets('del menú al tablero en $tam', (t) async {
        final m = await pon(t, (m) => app(PolvoraPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'nivel_movil');
        await toca(t, 'mas_nivel');
        await toca(t, 'mas_nivel');
        await toca(t, 'menos');
        expect(nivelDe(tinoDe(m)), 2);
        await toca(t, 'abre_todo');
        await toca(t, 'entendido');
        await toca(t, 'grande');
        expect(find.byType(PolvoraJuego), findsOneWidget);
        await toca(t, 'c52');
        await toca(t, 'c36');
        expect(m.aMedias('polvora_grande'), isNotNull);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('ganar sube el nivel, abre algo nuevo y se puede repetir', (t) async {
      final p = con(_dibuja(['r..T....', _nada, _nada, _nada, _nada, _nada, _nada, '.......R']), personas: 1);
      final m = await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_grande')));
      await toca(t, 'c3');
      await toca(t, 'c0');
      expect(find.text('¡Cayó su rey!'), findsOneWidget);
      await toca(t, 'ronda');
      expect(m.numero('polvora_grandes', 0), 1);
      expect(m.numero('polvora_gv', 0), 1);
      expect(tinoDe(m), greaterThan(0));
      expect(find.text('En la próxima estrenas'), findsOneWidget);
      expect(m.aMedias('polvora_grande'), isNull);
      await toca(t, 'otra');
      // Viene de ganar: primero, el trato.
      await toca(t, 'trato0');
      await toca(t, 'coge_carta');
      expect(clave('arsenal0'), findsOneWidget);
    });

    testWidgets('la cara de un forzudo cuenta su situación', (t) async {
      final g = Partida.grande(personas: 1, semilla: 1, partes: Parte.grande(0))..arena = Arena.dibujada(['r.......', _nada, _nada, _nada, _nada, 't..T....', _nada, 'P......R'], partes: Parte.grande(0));
      await pon(t, (m) => app(PolvoraJuego(partida: g, memoria: m, clave: 'polvora_grande')));
      TableroPintor pintor() => t.widget<TableroTactil>(find.byType(TableroTactil)).pintor;
      // Los dos se amenazan. Al elegir la torre, ella se enfada y la rival se asusta.
      expect((pintor().gesto(0), pintor().gesto(63)), (Gesto.normal, Gesto.normal));
      await toca(t, 'c43');
      expect((pintor().gesto(43), pintor().gesto(40)), (Gesto.fiero, Gesto.miedo));
      // La cara cabe en todas, con cualquier gesto.
      for (final f in Ficha.values) {
        for (final x in Gesto.values) {
          expect(Estampas.pieza(codigo(1, f), gesto: x).height, 20);
        }
      }
    });

    testWidgets('las casillas son cuadradas y el dedo cae donde toca', (t) async {
      final g = Partida.grande(personas: 1, semilla: 4, partes: Parte.grande(0));
      await pon(t, (m) => app(PolvoraJuego(partida: g, memoria: m, clave: 'polvora_grande')));
      final c = t.getSize(clave('c52'));
      expect(c.height, c.width);
      final e = t.widget<TableroTactil>(find.byType(TableroTactil)).escena, dedo = await t.startGesture(t.getCenter(clave('c52')));
      for (final i in [44, 36]) {
        await dedo.moveTo(t.getCenter(clave('c$i')));
        await t.pump(const Duration(milliseconds: 60));
        expect(e.sobre, i);
      }
      await dedo.moveTo(t.getCenter(clave('c52')));
      await t.pump(const Duration(milliseconds: 60));
      await dedo.up();
      await t.pumpAndSettle();
    });

    testWidgets('tras tres partidas se elige ejército, y se juega con él', (t) async {
      SharedPreferences.setMockInitialValues({'polvora_grandes': 2});
      var m = await pon(t, (m) => app(PolvoraPantalla(memoria: m)));
      expect(clave('tropa'), findsNothing);
      expect(partidaGrande(m).tropas, isNull);
      SharedPreferences.setMockInitialValues({'polvora_grandes': 3});
      m = await pon(t, (m) => app(PolvoraPantalla(key: UniqueKey(), memoria: m)));
      await toca(t, 'tropa');
      await toca(t, 'tropa_jinetes');
      expect(tropaDe(m), Tropa.jinetes);
      expect(find.text('La Caballada'), findsOneWidget);
      await toca(t, 'grande');
      final p = t.widget<PolvoraJuego>(find.byType(PolvoraJuego)).partida;
      expect(p.tropas!.first, Tropa.jinetes);
      // Enfrente se lee quién es; su ejército lo cuenta la pista.
      expect(find.text(p.rival!.nombre), findsOneWidget);
      expect(find.textContaining(p.nombreTropa(1)!), findsOneWidget);
      // Las cartas que salen a elegir nunca son las que ya trae el ejército.
      m.ponNumero('polvora_cartas', 0);
      for (var n = 3; n < 60; n++) {
        m.ponNumero('polvora_grandes', n);
        expect(tratosDe(m).any((x) => Tropa.jinetes.cartas.contains(x.tuya)), isFalse);
      }
    });

    testWidgets('si te van a comer el rey, avisa antes de mover', (t) async {
      // La torre está clavada: si se aparta, cae el rey.
      final p = con(_dibuja(['r..t....', _nada, _nada, _nada, _nada, '...T....', _nada, '...R....']));
      await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_duo')));
      await toca(t, 'c43');
      await toca(t, 'c44');
      expect(find.textContaining('Así te comen el rey'), findsOneWidget);
      expect(p.arena.turno, 0);
      await toca(t, 'c44');
      expect(p.arena.turno, 1);
    });

    testWidgets('se levanta una barrera desde el botón', (t) async {
      final p = con(_dibuja(['r.......', _nada, _nada, _nada, _nada, _nada, _nada, '...R....']));
      await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_duo')));
      await toca(t, 'muro0');
      expect(find.text('Elige dónde levantar la barrera'), findsOneWidget);
      await toca(t, 'c27');
      expect((p.arena.tab[27], p.arena.muros[0], p.arena.turno), (barrera, 2, 1));
    });

    testWidgets('contra el móvil se puede deshacer', (t) async {
      final p = Partida.grande(personas: 1, semilla: 6, partes: Parte.grande(0)), antes = [...p.arena.tab];
      final m = await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_grande')));
      await toca(t, 'c52');
      await toca(t, 'c36');
      await toca(t, 'moviola');
      final v = Partida.deJson(jsonDecode(m.aMedias('polvora_grande')!) as Map<String, dynamic>);
      expect(v.arena.tab, antes);
      expect(v.arena.hechas, 0);
    });
  });

  group('Dejar una partida a medias', () {
    Partida aMedias(int jugadas) {
      final p = Partida.grande(personas: 1, semilla: 4, partes: Parte.grande(0)), z = Random(2);
      while (p.arena.hechas < jugadas) {
        final l = [for (final m in p.arena.jugadas) if (p.arena.juega(m).ganador == null) m];
        p.aplica(l[z.nextInt(l.length)]);
      }
      return p;
    }

    for (final (n, pierde) in const [(abandonoDesde, true), (2, false)]) {
      testWidgets('con $n jugadas ${pierde ? 'cuenta como derrota y baja el nivel' : 'no pasa nada'}', (t) async {
        SharedPreferences.setMockInitialValues({'polvora_tino': 50, 'polvora_grandes': 4, 'polvora_grande:a_medias': jsonEncode(aMedias(n).aJson())});
        final m = await pon(t, (m) => MaterialApp(home: PolvoraPantalla(memoria: m)));
        await toca(t, 'grande');
        expect(find.text('Si empiezas otra, esta cuenta como perdida.'), pierde ? findsOneWidget : findsNothing);
        await toca(t, 'de_cero');
        expect(m.numero('polvora_gd', 0), pierde ? 1 : 0);
        expect(tinoDe(m), pierde ? lessThan(5) : 5);
        // No abre nada nuevo.
        expect(m.numero('polvora_grandes', 0), 4);
      });
    }
  });
}
