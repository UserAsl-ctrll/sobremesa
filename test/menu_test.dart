import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/menu.dart';
import 'package:sobremesa/menu_piezas.dart';
import 'package:sobremesa/menu_reglas.dart';

import 'ayuda.dart';

Finder dice(String t) => find.textContaining(t);
Future<void> lee(WidgetTester t, dynamic l) async {
  for (var i = 0; i < (l as List).length; i++) {
    await toca(t, 'sigue');
  }
}

/// Juega una mesa entera por el camino más corto.
Future<void> resuelve(WidgetTester t, int i) async {
  for (final x in Estado.de(menu.mesas[i]).salida!) {
    await toca(t, 'c$x');
  }
}

Future<Memoria> abre(WidgetTester t, int i, {Size tam = const Size(390, 844), double letra = 1}) async {
  final m = await pon(t, (m) => MaterialApp(home: MesaPantalla(menu, i, m)), tam: tam, letra: letra);
  if (i % 4 == 0) await lee(t, menu.plato(i)['intro']);
  return m;
}

void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Menú, reglas:', () {
    Mesa mesa(List<Guardia> g, {int yo = 45, Pieza a = Pieza.torre, Pieza l = Pieza.peon, List<int> cosas = const [], bool mantel = false}) => Mesa(yo, a, l, g, cosas, mantel: mantel);
    test('Digestión: lo comido manda dos bocados después', () {
      final e = Estado.de(mesa(const [Guardia(Pieza.rey, Pieza.rey, [8]), Guardia(Pieza.alfil, Pieza.alfil, [31])])).juega(31)!;
      expect((e.ahora, e.luego), (Pieza.peon, Pieza.alfil));
    });
    test('Entre iguales no se muerde', () {
      final m = mesa(const [Guardia(Pieza.rey, Pieza.rey, [8]), Guardia(Pieza.torre, Pieza.torre, [29])]);
      expect(Estado.de(m).juega(31), isNotNull);
      expect(Estado.de(m, reglas: const Reglas(disfraz: false)).juega(31), isNull);
    });
    test('La pieza disfrazada muerde como lo que es', () {
      final e = Estado.de(mesa(const [Guardia(Pieza.rey, Pieza.rey, [8]), Guardia(Pieza.caballo, Pieza.alfil, [18])]));
      expect(e.juega(31), isNull);
      expect(e.mueve(31).mordisco, 1);
    });
    test('La ronda da un paso, y espera si el sitio está ocupado', () {
      final e = Estado.de(mesa(const [Guardia(Pieza.rey, Pieza.rey, [8]), Guardia(Pieza.peon, Pieza.peon, [15, 16])]));
      expect(e.juega(38)!.sitio(1), 16);
      final f = Estado.de(mesa(const [Guardia(Pieza.rey, Pieza.rey, [8]), Guardia(Pieza.peon, Pieza.peon, [37, 38])]));
      expect(f.juega(38)!.sitio(1), 37);
    });
    test('El mantel solo se pisa si la mesa lo permite', () {
      const g = [Guardia(Pieza.rey, Pieza.rey, [8])];
      expect(Estado.de(mesa(g)).jugadas.any(esMantel), isFalse);
      expect(Estado.de(mesa(g, mantel: true)).jugadas.any(esMantel), isTrue);
    });
    test('Las 24 mesas salen en las jugadas ideales, y la pista responde rápido', () {
      for (final (i, m) in menu.mesas.indexed) {
        final r = Stopwatch()..start();
        expect(Estado.de(m).salida!.length, m.par, reason: 'mesa $i');
        expect(r.elapsedMilliseconds, lessThan(1500), reason: 'mesa $i');
      }
    });
    test('Cada pieza que aparece tiene algo que decir', () {
      for (final (i, m) in menu.mesas.indexed) {
        for (final g in m.guardias) {
          expect((menu.plato(i)['dichos'] as Map)[g.parece.name], isNotNull, reason: 'mesa $i ${g.parece}');
        }
      }
    });
  });

  for (final (n, (tam, letra)) in tamanos.indexed) {
    testWidgets('Menú, historia entera $n: $tam x$letra', (t) async {
      final m = await pon(t, (m) => MaterialApp(home: MenuPantalla(menu: menu, memoria: m, sueltos: SizedBox.new)), tam: tam, letra: letra);
      await toca(t, 'mesa0');
      for (var i = 0; i < 24; i++) {
        if (i % 4 == 0) await lee(t, menu.plato(i)['intro']);
        await resuelve(t, i);
        expect(m.estrellas('menu', i), 3, reason: 'mesa $i');
        await toca(t, 'siguiente');
        await lee(t, menu.texto(i)['despues']);
        if (i == 22) {
          for (final q in ['torre', 'dama']) {
            await toca(t, 'quien_$q');
            expect(dice((menu.pregunta['respuestas'] as Map)[q] as String), findsOneWidget);
          }
          await toca(t, 'quien_tu');
          await lee(t, menu.pregunta['acierto']);
        }
      }
      await toca(t, 'decide${n % 2}');
      await lee(t, ((menu.decision['opciones'] as List)[n % 2] as Map)['final']);
      expect(clave('mesa23'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Menú, pistas: la primera es gratis y la segunda cuesta una estrella', (t) async {
    final m = await abre(t, 5);
    await toca(t, 'pista');
    expect(dice('Vas bien'), findsOneWidget);
    await toca(t, 'pista');
    expect(dice('casilla amarilla'), findsOneWidget);
    await resuelve(t, 5);
    expect(m.estrellas('menu', 5), 2);
  });

  testWidgets('Menú, te comen: se deshace y no cuesta nada', (t) async {
    // La primera mesa con una jugada mala de salida.
    final i = [for (var k = 0; k < 12; k++) k].firstWhere((k) => Estado.de(menu.mesas[k]).jugadas.any((x) => Estado.de(menu.mesas[k]).juega(x) == null));
    final m = await abre(t, i), e = Estado.de(menu.mesas[i]);
    await toca(t, 'c${e.jugadas.firstWhere((x) => e.juega(x) == null)}');
    expect(dice('Te ha comido'), findsOneWidget);
    await toca(t, 'pista');
    expect(dice('Vuelvo a la última jugada buena'), findsOneWidget);
    await resuelve(t, i);
    expect(m.estrellas('menu', i), 3);
  });

  testWidgets('Menú, dudar de una pieza cambia cómo se ve', (t) async {
    await abre(t, 12);
    final g = menu.mesas[12].guardias.indexWhere((g) => g.tipo != g.parece), s = menu.mesas[12].guardias[g].ruta.first;
    await t.longPress(clave('c$s'));
    await t.pumpAndSettle();
    await toca(t, 'dudar');
    await toca(t, 'es_caballo');
    expect(dice('Crees que es un caballo'), findsOneWidget);
    expect(t.widgetList<Peana>(find.descendant(of: clave('g$g'), matching: find.byType(Peana))).single.p, Pieza.caballo);
  });
}
