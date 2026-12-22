import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/diseno.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/plato.dart';
import 'package:sobremesa/plato_reglas.dart';

import 'ayuda.dart';

String c(int x) => 'c$x';

/// Pasa las páginas de un relato hasta que se cierra.
Future<void> lee(WidgetTester t, int lineas) async {
  for (var i = 0; i < lineas; i++) {
    await toca(t, 'sigue');
  }
}

Future<void> registra(WidgetTester t, CasoPlato k) async {
  final vistas = <String>{};
  while (vistas.length < k.cosas.length) {
    for (final o in k.cosas) {
      if (vistas.contains(o.que) || o.cierra != null && !vistas.contains(o.cierra)) continue;
      await toca(t, c(o.en));
      await toca(t, 'cierra');
      vistas.add(o.que);
    }
  }
}

Future<void> sospecha(WidgetTester t, Estado e, Giro g) async {
  await toca(t, 'sospecho');
  await toca(t, 's_${g.tipo.name}');
  switch (g.tipo) {
    case TipoGiro.miente:
      await toca(t, 'd${g.dicho}');
      await toca(t, 'o_${e.caso.cosas.firstWhere((o) => e.desmiente(o, e.dichos[g.dicho!])).que}');
    case TipoGiro.misma:
      await toca(t, 'q_${g.b}');
      await toca(t, 'q_${g.a}');
    case TipoGiro.hueco:
      await toca(t, c(g.en!));
    case TipoGiro.victima:
      await toca(t, 'q_${g.a}');
  }
  expect(find.text('Volver al plano'), g.cuenta.length == 1 ? findsOneWidget : findsNothing);
  await lee(t, g.cuenta.length);
}

Future<void> coloca(WidgetTester t, Estado e) async {
  for (final q in e.gente) {
    await toca(t, 'p_$q');
    await toca(t, c(e.caso.sitios[q]!));
  }
}

Future<void> acusa(WidgetTester t, CasoPlato k) async {
  for (final (i, p) in k.preguntas.indexed) {
    await toca(t, 'r$i${p.buena}');
  }
  await toca(t, 'acusa');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Plato, reglas', () {
    test('Cada caso tiene una solución, se razona sin adivinar y el giro es necesario', () {
      expect(plato.casos, hasLength(6));
      for (final k in plato.casos) {
        for (var n = 0; n <= k.giros.length; n++) {
          final e = Estado(plato, k, n), s = e.soluciones(e.datos);
          // El hueco del último caso no cambia las cuentas: cambia a quién se acusa.
          final sale = n == k.giros.length || k.ano == 1953 && n == 1;
          expect(s, sale ? [k.sitios] : isEmpty, reason: '${k.ano} con $n giros');
          if (!sale) continue;
          expect(e.tacha(e.datos).map((q, d) => MapEntry(q, d.single)), k.sitios);
          final muerto = k.sitios[e.muerto]!, solos = [for (final q in e.gente) if (q != e.muerto && e.sala(k.sitios[q]!) == e.sala(muerto)) q];
          expect(solos, hasLength(k.ano == 1953 ? 0 : 1), reason: '${k.ano}: a solas con la víctima');
        }
      }
    });
    // En 1941, Quim choca con las huellas porque el plano no enseña el hueco.
    test('Solo una mentira se puede desmentir', () {
      for (final k in plato.casos) {
        final e = Estado(plato, k, 0);
        expect({for (final o in k.cosas) for (final (i, d) in k.dichos.indexed) if (e.desmiente(o, d)) i}, {for (final g in k.giros) if (g.dicho != null) g.dicho, if (k.ano == 1941) 3});
      }
    });
    test('La fila y la columna que sobran se cruzan siempre dentro de un muro', () {
      for (final k in plato.casos) {
        expect(plato.casa[k.cruce], '#', reason: '${k.ano}');
      }
      expect({for (final k in plato.casos) k.cruce}, hasLength(3));
    });
  });

  for (final (i, (tam, letra)) in tamanos.indexed) {
    testWidgets('Plato, historia entera $i a $tam x$letra', (t) async {
      final m = await pon(t, (m) => MaterialApp(home: CasoPantalla(plato, 0, m)), tam: tam, letra: letra);
      for (final (i, k) in plato.casos.indexed) {
        await lee(t, k.intro.length);
        await registra(t, k);
        var e = Estado(plato, k, 0);
        final antes = k.ano == 1953 ? 1 : k.giros.length;
        for (var n = 0; n < antes; n++) {
          await sospecha(t, e, k.giros[n]);
          e = Estado(plato, k, n + 1);
        }
        await coloca(t, e);
        await toca(t, 'comprobar');
        if (e.pendiente case final g?) {
          expect(find.textContaining('nadie estaba con Quim'), findsOneWidget);
          await sospecha(t, e, g);
          await toca(t, 'comprobar');
        }
        await acusa(t, k);
        await lee(t, k.fin.length);
        if (k.decision case final d?) {
          await toca(t, 'decide${i.isEven ? 0 : 1}');
          await lee(t, d.opciones[i.isEven ? 0 : 1].$2.length);
        }
        expect(m.estrellas('plato', i), 3, reason: '${k.ano}');
      }
    });
  }

  testWidgets('Plato, solo con pistas se resuelven los seis', (t) async {
    final m = await pon(t, (m) => MaterialApp(home: CasoPantalla(plato, 0, m)));
    for (final (i, k) in plato.casos.indexed) {
      await lee(t, k.intro.length);
      await toca(t, 'pista');
      expect(find.textContaining('algo por registrar'), findsOneWidget);
      await registra(t, k);
      for (var n = 0; n <= k.giros.length; n++) {
        final e = Estado(plato, k, n);
        for (var v = 0; v < 14; v++) {
          await toca(t, 'pista');
        }
        if (e.pendiente case final g?) {
          expect(find.text(g.pista), findsOneWidget);
          await sospecha(t, e, g);
        }
      }
      expect(find.textContaining('Pulsa «Comprobar»'), findsOneWidget);
      await toca(t, 'comprobar');
      await acusa(t, k);
      expect(m.estrellas('plato', i), 0);
      await lee(t, k.fin.length);
      if (k.decision case final d?) {
        await toca(t, 'decide1');
        await lee(t, d.opciones[1].$2.length);
      }
      expect(m.estrellas('plato', i), 1);
    }
  });

  testWidgets('Plato, errores, llave y partida a medias', (t) async {
    final m = await pon(t, (m) => MaterialApp(home: CasoPantalla(plato, 1, m)));
    final k = plato.casos[1];
    int quedan() => t.widget<Estrellas>(find.byType(Estrellas)).n;
    await lee(t, k.intro.length);
    await toca(t, c(casilla('01')));
    expect(find.textContaining('cerrado con llave'), findsOneWidget);
    await toca(t, 'cierra');
    // Una mentira sin prueba que la desmienta no vale.
    await toca(t, c(casilla('04')));
    await toca(t, 'cierra');
    await toca(t, 'sospecho');
    await toca(t, 's_miente');
    await toca(t, 'd3');
    await toca(t, 'o_piano');
    expect(quedan(), 2);
    await toca(t, 'sospecho');
    await toca(t, 's_hueco');
    await toca(t, c(casilla('12')));
    expect(find.textContaining('macizo'), findsOneWidget);
    expect(quedan(), 1);
    // Fila repetida, y comprobar señala lo que no cuadra sin quitar estrellas.
    await toca(t, 'p_ines');
    await toca(t, c(casilla('00')));
    await toca(t, 'p_reme');
    await toca(t, c(casilla('02')));
    expect(find.textContaining('ya ocupa'), findsOneWidget);
    await toca(t, c(casilla('51')));
    await toca(t, 'p_ibarra');
    await toca(t, c(casilla('14')));
    await toca(t, 'comprobar');
    expect(find.textContaining('no cuadra'), findsOneWidget);
    expect(m.aMedias('plato1'), isNotNull);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(home: CasoPantalla(plato, 1, Memoria(await SharedPreferences.getInstance()))));
    await t.pumpAndSettle();
    expect(quedan(), 1);
    expect(find.bySemanticsLabel(RegExp('Fila 1, columna 1,.*Inés')), findsOneWidget);
  });

  testWidgets('Plato, sospechar de Quim es lógico y no cuesta estrella', (t) async {
    await pon(t, (m) => MaterialApp(home: CasoPantalla(plato, 3, m)));
    await lee(t, plato.casos[3].intro.length);
    await registra(t, plato.casos[3]);
    for (final x in ['sospecho', 's_miente', 'd3', 'o_libreria']) {
      await toca(t, x);
    }
    expect(find.textContaining('Es cierto, chocan'), findsOneWidget);
    expect(t.widget<Estrellas>(find.byType(Estrellas)).n, 3);
  });

  testWidgets('Plato, en el último caso el muro no vale antes que la mentira', (t) async {
    await pon(t, (m) => MaterialApp(home: CasoPantalla(plato, 5, m)));
    await lee(t, plato.casos[5].intro.length);
    await toca(t, 'sospecho');
    await toca(t, 's_hueco');
    await toca(t, c(casilla('42')));
    expect(find.textContaining('te ha contado una mentira'), findsOneWidget);
    await toca(t, c(casilla('31')));
    expect(find.textContaining('Siempre sobra una de cada'), findsOneWidget);
  });
}
