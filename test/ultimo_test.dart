import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/diseno.dart';
import 'package:sobremesa/ultimo.dart';
import 'package:sobremesa/ultimo_reglas.dart';

import 'ayuda.dart';

Future<void> _resuelve(WidgetTester t) async {
  await toca(t, 'resolver');
  for (var i = 0; i < 60; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('20 casos con una sola solución y sin repetir combinación de frases', () {
    expect(casos, hasLength(20));
    for (final c in casos) {
      expect([for (final o in ordenes(c.n)) if (c.fallos(o).isEmpty) o], [c.orden]);
    }
    expect({for (final c in casos) '${[for (final f in c.frases) f.tipo.name]..sort()}'}, hasLength(20));
  });

  for (final (tam, letra) in tamanos) {
    testWidgets('Los 20 casos seguidos a $tam x$letra', (t) async {
      final m = await pon(t, (m) => MaterialApp(home: Ultimo(casos, 0, m)), tam: tam, letra: letra);
      for (final (i, c) in casos.indexed) {
        for (var p = 0; p < c.n; p++) {
          await toca(t, 'persona$p');
          await toca(t, 'carta${c.orden[p]}');
        }
        await _resuelve(t);
        expect(find.text('Culpable: ${nombres[c.quienes[c.culpable]]}'), findsOneWidget);
        expect(m.estrellas('ultimo', i), 3);
        if (i < 19) await toca(t, 'siguiente');
      }
    });
  }

  testWidgets('Arrastrar coloca, fallar señala las frases y cuesta una estrella', (t) async {
    final m = await pon(t, (m) => MaterialApp(home: Ultimo(casos, 0, m)));
    final c = casos[0];
    for (var p = 0; p < c.n; p++) {
      await t.ensureVisible(clave('persona$p'));
      final g = await t.startGesture(t.getRect(clave('persona$p')).centerLeft + const Offset(28, 0));
      await g.moveBy(const Offset(0, -25));
      await t.pump();
      await g.moveTo(t.getCenter(clave('carta${c.n - 1 - c.orden[p]}')));
      await t.pump();
      await g.up();
      await t.pumpAndSettle();
    }
    await _resuelve(t);
    expect(find.byIcon(Icons.close_rounded), findsWidgets);
    for (var p = 0; p < c.n; p++) {
      await toca(t, 'persona$p');
      await toca(t, 'carta${c.orden[p]}');
    }
    await _resuelve(t);
    expect(m.estrellas('ultimo', 0), 2);
  });

  testWidgets('Destapar pide confirmar y nunca enseña al culpable', (t) async {
    await pon(t, (m) => MaterialApp(home: Ultimo(casos, 0, m)));
    for (final n in [0, 1, 1, 2, 2, 2]) {
      await toca(t, 'destapar');
      expect(find.byIcon(Icons.lock), findsNWidgets(n));
    }
  });
}
