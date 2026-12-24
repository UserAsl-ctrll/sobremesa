import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_cadena_reglas.dart';
import 'package:sobremesa/polvora_escena.dart';
import 'package:sobremesa/polvora_reglas.dart' show Ficha;

import 'ayuda.dart';

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('los primeros 400 niveles y un año de los diarios tienen una sola solución, y el mismo número da el mismo', () {
    String cara(Cadena x) => '${x.yo}${x.f}${x.quedan}${x.muros}';
    final vistos = <String>{};
    for (var n = 1; n <= 400; n++) {
      final x = Cadena.nivel(n);
      expect(x.soluciones(2), 1, reason: 'nivel $n');
      expect(cara(Cadena.nivel(n)), cara(x));
      vistos.add(cara(x));
      final l = x.solucion!;
      expect(x.quedan[l.last], Ficha.rey);
      l.forEach(x.come);
      expect(x.hecha, isTrue);
    }
    expect(vistos.length, 400);
    for (var d = 20000; d < 20365; d++) {
      expect(Cadena.dia(d).soluciones(2), 1, reason: 'día $d');
    }
  });

  test('cada vez son más largos y con más sitios donde equivocarse', () {
    double media(int de, int Function(Cadena) f) => [for (var n = de; n < de + 10; n++) f(Cadena.nivel(n))].reduce((a, b) => a + b) / 10;
    expect(media(1, (x) => x.quedan.length), lessThan(5));
    expect(media(30, (x) => x.quedan.length), 9);
    expect(media(30, (x) => x.trampas), greaterThan(media(1, (x) => x.trampas) + 3));
  });

  testWidgets('se resuelve con el dedo y tocando, se guarda el nivel, y la pista siempre lleva al final', (t) async {
    SharedPreferences.setMockInitialValues({'polvora_cadena': 8});
    final m = await pon(t, (m) => MaterialApp(home: CadenaPantalla(memoria: m)));
    await toca(t, 'serie');
    final x = Cadena.nivel(8), l = x.solucion!;
    await arrastra(t, 'c${x.yo}', 'c${l.first}');
    for (final c in l.skip(1)) {
      await toca(t, 'c$c');
    }
    expect(find.text('¡Cadena completa, y sin pistas!'), findsOneWidget);
    expect(m.numero('polvora_cadena', 0), 9);
    await toca(t, 'siguiente');
    // Un paso cualquiera, y desde ahí solo con pistas.
    final y = Cadena.nivel(9), mal = y.destinos.last;
    await toca(t, 'c$mal');
    for (var n = 0; n < 12 && clave('siguiente').evaluate().isEmpty; n++) {
      await toca(t, 'pista');
      final p = t.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter).whereType<TableroPintor>().first;
      await toca(t, 'c${p.ultima!.$2}');
    }
    expect(find.text('¡Cadena completa!'), findsOneWidget);
  });

  testWidgets('el de hoy suma días seguidos una sola vez', (t) async {
    final hoy = diaDeHoy();
    SharedPreferences.setMockInitialValues({'polvora_cadena_dia': hoy - 1, 'polvora_cadena_seguidos': 4});
    final m = await pon(t, (m) => MaterialApp(home: CadenaPantalla(memoria: m)));
    for (var n = 0; n < 2; n++) {
      await toca(t, 'dia');
      for (final c in Cadena.dia(hoy).solucion!) {
        await toca(t, 'c$c');
      }
      await toca(t, 'siguiente');
      expect(CadenaPantalla.seguidos(m), 5);
    }
  });

  testWidgets('contrarreloj: se acaba el tiempo y queda el récord', (t) async {
    final m = await pon(t, (m) => const MaterialApp(home: SizedBox()));
    await t.pumpWidget(MaterialApp(home: CadenaJuego(memoria: m, modo: ModoCadena.crono, segundos: 5)));
    // Se come lo primero que haya hasta el final: si se atasca, vuelve a empezar solo.
    for (var n = 0; n < 60; n++) {
      final p = t.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter).whereType<TableroPintor>().firstOrNull;
      if (p != null && p.destinos.isNotEmpty) await t.tap(clave('c${p.destinos.keys.last}'), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    expect(clave('otra'), findsOneWidget);
    expect(find.textContaining('récord'), findsOneWidget);
    await t.tap(clave('otra'));
    await t.pump(const Duration(milliseconds: 100));
    expect(clave('c0'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
