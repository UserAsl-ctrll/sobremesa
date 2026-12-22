import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/migas.dart';
import 'package:sobremesa/migas_reglas.dart';

import '../herramientas/batallas.dart' show valor;
import 'ayuda.dart';

typedef Paso = ({int ficha, int media, int de, int a});

/// La mejor jugada del turno, con los toques que hacen falta.
List<Paso> planea(Campo c, List<Ficha> mano) {
  final nidos = [for (final e in c.piezas.entries) if (e.value.quien == reina) c.mapa.distancias(e.key)];
  var alto = double.negativeInfinity, plan = <Paso>[];
  for (final (i, f) in mano.indexed) {
    for (final m in [0, 1]) {
      final o = m == 0 ? f.a : f.b, z = m == 0 ? f.b : f.a;
      for (final x in c.opciones(o)) {
        final d = c.ordena(o, x.de, x.a), uno = (ficha: i, media: m, de: x.de, a: x.a);
        void prueba(Campo s, List<Paso> p) {
          final v = valor(s.ganado || s.perdido ? s : s.hormigas().campo, nidos);
          if (v > alto) (alto, plan) = (v, p);
        }

        prueba(d, [uno]);
        if (d.ganado || d.perdido) continue;
        for (final y in d.opciones(z)) {
          prueba(d.ordena(z, y.de, y.a), [uno, (ficha: i, media: 1 - m, de: y.de, a: y.a)]);
        }
      }
    }
  }
  return plan;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // Una fila: cesta 0 - 1 - 2 - reina 3.
  Campo fila(Map<int, (int, int)> p, {int cada = 9}) => Campo.de(Mapa([.1, .4, .6, .9], [.5, .5, .5, .5], [(0, 1), (1, 2), (2, 3)], 0, {for (final e in p.entries) e.key: (quien: e.value.$1, fuerza: e.value.$2, pegada: false)}, cada, [2], 0));

  test('Al chocar se restan y el empate tumba a los dos', () {
    final c = fila({1: (0, 5), 2: (hormiga, 3), 3: (reina, 6)}).ordena(Orden.atacar, 1, 2);
    expect((c.piezas[1]?.fuerza, c.piezas[2]), (2, null));
    final d = fila({1: (0, 3), 2: (hormiga, 3), 3: (reina, 6)}).ordena(Orden.atacar, 1, 2);
    expect(d.piezas.keys, [3]);
    expect(d.perdido, isTrue);
  });
  test('Las hormigas avanzan, chocan, comen y nacen', () {
    expect(fila({0: (0, 1), 2: (hormiga, 3), 3: (reina, 6)}).hormigas().sucesos, [(hace: Hace.avanza, de: 2, a: 1)]);
    final x = fila({1: (0, 1), 2: (hormiga, 3), 3: (reina, 6)}).hormigas();
    expect((x.sucesos.single.hace, x.campo.piezas[2]?.fuerza, x.campo.perdido), (Hace.ataca, 2, true));
    final y = fila({2: (0, 1), 1: (hormiga, 3), 3: (reina, 6)}).hormigas();
    expect((y.sucesos.single.hace, y.campo.quedan), (Hace.come, 2));
    expect(fila({1: (0, 1), 3: (reina, 6)}, cada: 1).hormigas().campo.piezas[2]?.fuerza, 2);
  });
  test('La miel para a una hormiga y a la reina, un solo turno', () {
    final c = fila({0: (0, 1), 1: (hormiga, 3), 3: (reina, 6)}, cada: 1).ordena(Orden.miel, 1, 1).ordena(Orden.miel, 3, 3).hormigas();
    expect(c.sucesos, isEmpty);
    expect(c.campo.piezas.values.any((p) => p.pegada), isFalse);
  });
  test('15 mapas conectados y de más fácil a más difícil dentro de cada capítulo', () {
    expect(mapas, hasLength(15));
    for (final (i, m) in mapas.indexed) {
      expect(m.lejos, everyElement(lessThan(99)));
      if (i % 5 > 0) expect(m.acierto, lessThanOrEqualTo(mapas[i - 1].acierto));
    }
  });
  test('La mano nunca repite ficha', () {
    final z = Mazo(Random(1));
    for (var k = 0; k < 200; k++) {
      z.gasta(k % 3);
      expect(z.mano.toSet(), hasLength(enMano));
    }
  });

  for (final (s, (tam, letra)) in tamanos.indexed) {
    testWidgets('Batallas ganadas a toques a $tam x$letra', (t) async {
      final suyas = [for (var i = s; i < 15; i += 4) i];
      for (final i in suyas) {
        final m = await pon(t, (m) => MaterialApp(key: ValueKey(i), home: Migas(mapas, i, m, azar: Random(7))), tam: tam, letra: letra);
        final e = t.state(find.byType(Migas)) as dynamic;
        for (var k = 0; k < 150 && m.estrellas('migas', i) == 0; k++) {
          final c = e.campo as Campo;
          if (c.perdido) {
            await toca(t, 'repite');
            continue;
          }
          var esperado = c;
          final mano = [...(e.mazo as Mazo).mano];
          for (final p in planea(c, mano)) {
            final f = mano[p.ficha];
            esperado = esperado.ordena(p.media == 0 ? f.a : f.b, p.de, p.a);
            await toca(t, 'mitad${p.ficha}${p.media == 0 ? 'a' : 'b'}');
            if (p.de != p.a && e.desde != p.de) await toca(t, 'c${p.de}');
            await toca(t, 'c${p.a}');
          }
          expect((e.campo as Campo).piezas, esperado.piezas);
          if (esperado.ganado || esperado.perdido) continue;
          if (e.ficha == null) await toca(t, 'mitad0a');
          final anunciado = esperado.hormigas().campo;
          await toca(t, 'acabar');
          await t.pump(const Duration(milliseconds: 600));
          await t.pumpAndSettle();
          expect((e.campo as Campo).piezas, anunciado.piezas, reason: 'las flechas mienten');
        }
        expect(m.estrellas('migas', i), greaterThan(0));
        await t.ensureVisible(clave('repite'));
        await toca(t, 'repite');
        expect((e.campo as Campo).turno, 1);
      }
    });
  }

  testWidgets('Deshacer devuelve el turno entero', (t) async {
    await pon(t, (m) => MaterialApp(home: Migas(mapas, 6, m, azar: Random(3))));
    final e = t.state(find.byType(Migas)) as dynamic, c = e.campo as Campo, mano = [...(e.mazo as Mazo).mano];
    final plan = planea(c, mano);
    for (final p in plan) {
      await toca(t, 'mitad${p.ficha}${p.media == 0 ? 'a' : 'b'}');
      if (p.de != p.a && e.desde != p.de) await toca(t, 'c${p.de}');
      await toca(t, 'c${p.a}');
    }
    for (final _ in plan) {
      await toca(t, 'deshacer');
    }
    expect((e.campo as Campo).piezas, c.piezas);
    expect((e.mazo as Mazo).mano, mano);
  });
}
