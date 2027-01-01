/// Lo que explica el juego: que cada lección tenga salida, que la ayuda diga solo lo que toca y que el consejo valga.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/bancales.dart' show BancalesPantalla;
import 'package:sobremesa/main.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/portada.dart';

import 'ayuda.dart';

const _nada = '........';

void main() {
  setUpAll(cargaLetras);
  setUp(() {
    PolvoraJuego.enHilo = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget app(Widget w) => MaterialApp(key: UniqueKey(), home: w);
  Partida con(List<String> f, {int hechas = 4}) => Partida.grande(personas: 1, semilla: 1, partes: Parte.grande(0))..arena = (Arena.dibujada(f, partes: Parte.grande(0))..hechas = hechas);

  testWidgets('la app se abre en la portada, lleva a cada juego y no toca lo guardado de los que ya no están', (t) async {
    SharedPreferences.setMockInitialValues({'dique:a_medias': 'mi ciudad'});
    await pon(t, App.new);
    for (final (k, x) in [('polvora', PolvoraPantalla), ('bancales', BancalesPantalla)]) {
      await toca(t, 'juego_$k');
      expect(find.byType(x), findsOneWidget);
      await t.tap(find.byTooltip('Volver'));
      await t.pumpAndSettle();
      expect(find.byType(Portada), findsOneWidget);
    }
    expect((await SharedPreferences.getInstance()).getString('dique:a_medias'), 'mi ciudad');
  });

  test('todas las lecciones se pueden resolver, y se sabe señalar cómo', () => expect(leccionesSinSalida(), isEmpty));

  testWidgets('la primera vez pregunta, enseña desde cero y después se juega', (t) async {
    final m = await pon(t, (m) => app(PolvoraPantalla(memoria: m)));
    await toca(t, 'grande');
    await toca(t, 'de_nuevas');
    expect(find.text('Lo básico · 1 de 8'), findsOneWidget);
    for (final l in const [['c17', 'c2'], ['c16', 'c4'], ['c20', 'c5'], ['c12', 'c1'], ['c12', 'c8'], ['c12', 'c8'], ['c18', 'c3'], ['c17', 'c2', 'c17', 'c2']]) {
      for (final k in l) {
        await toca(t, k);
      }
      if (l.length < 4) await toca(t, 'leccion');
    }
    await toca(t, 'a_jugar');
    expect(find.byType(PolvoraJuego), findsOneWidget);
    expect(m.numero('polvora_escuela', 0), 1);
  });

  testWidgets('quien sabe ajedrez solo ve lo que cambia, y quien tiene prisa juega ya', (t) async {
    await pon(t, (m) => app(PolvoraPantalla(memoria: m)));
    await toca(t, 'grande');
    await toca(t, 'ya_sabe');
    expect(find.text('Lo básico · 7 de 8'), findsOneWidget);
    SharedPreferences.setMockInitialValues({});
    await pon(t, (m) => app(PolvoraPantalla(key: UniqueKey(), memoria: m)));
    await toca(t, 'grande');
    await toca(t, 'sin_mas');
    expect(find.byType(PolvoraJuego), findsOneWidget);
  });

  testWidgets('el consejo gana si se puede ganar, señala la jugada y se gasta', (t) async {
    final p = con(['r..T...t', 'pp......', _nada, _nada, _nada, _nada, 'PPP.....', '.C....R.']);
    // Su rey ya no lleva chaleco: la torre lo tumba.
    final m = await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_grande')));
    await t.tap(find.byTooltip('Cómo se juega'));
    await t.pumpAndSettle();
    await toca(t, 'que_hago');
    expect(find.textContaining('Cómete a su rey con tu torre', findRichText: true), findsOneWidget);
    expect(m.numero('polvora_consejos', 3), 2);
    await toca(t, 'c3');
    await toca(t, 'c0');
    expect(p.arena.ganador, 0);
  });

  testWidgets('entre dos personas no hay consejos, y la ayuda solo cuenta lo que está en juego', (t) async {
    final p = Partida.grande(personas: 2, semilla: 1, partes: Parte.grande(0));
    await pon(t, (m) => app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora_duo')));
    await t.tap(find.byTooltip('Cómo se juega'));
    await t.pumpAndSettle();
    expect(clave('que_hago'), findsNothing);
    expect(find.text('Los reyes'), findsOneWidget);
    expect(find.text('Forja'), findsNothing);
  });
}
