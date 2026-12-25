// Las misiones: ganar cumpliendo un encargo antes de que se acabe el tiempo.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_misiones_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';

Arena _con(List<String> f, Mision q, List<int> donde, {int hace = 1, int plazo = 5}) => Arena.dibujada(f, partes: Parte.junta(const [Parte.barriles]))
  ..meta = Meta(q, donde, hace)
  ..plazo = plazo;

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('la bomba se desactiva si quien está encima sigue ahí tras el turno del rival', () {
    final a = _con(['t...t', '.....', '.....', 'P.T..'], Mision.bomba, [2]).juega((17, 2));
    expect(a.ganador, isNull);
    expect(a.juega((4, 9)).ganador, 0);
    // Si se la comen, no.
    expect(a.juega((0, 2)).ganador, isNull);
  });
  test('sin tiempo, la bomba explota y se pierde; solo cuentan los turnos completos', () {
    final ev = <Evento>[], a = _con(['....t', '.....', '.....', '..T..'], Mision.bomba, [2], plazo: 1).juega((17, 16));
    expect((a.ganador, a.plazo), (null, 1));
    expect(a.juega((4, 9), ev).ganador, 1);
    expect(ev.any((e) => e.$1 == Suceso.explota && e.$2 == 2), isTrue);
  });
  test('el rey gana al pisar la salida y pierde si cae, aunque queden los demás', () {
    const donde = [0, 1, 2, 3, 4];
    expect(_con(['....t', 'R....', '.....', '..T..'], Mision.fuga, donde).juega((5, 0)).ganador, 0);
    expect(_con(['t...t', '.....', 'R....', '..T..'], Mision.fuga, donde).juega((17, 16)).juega((0, 10)).ganador, 1);
    // Que llegue otra pieza no vale.
    expect(_con(['....t', '.....', 'R....', '..T..'], Mision.fuga, donde).juega((17, 2)).ganador, isNull);
  });
  test('la plaza suma un turno cada vez que la tienes sin rivales dentro', () {
    var a = _con(['t...t', '.....', '.T...', '.....'], Mision.zona, [11, 12], hace: 2);
    a = a.juega((11, 12)).juega((0, 1));
    expect((a.lleva, a.ganador), (1, null));
    final entra = a.juega((12, 17)).juega((4, 3));
    expect(entra.lleva, 1, reason: 'fuera de la plaza no suma');
    expect(a.juega((12, 11)).juega((4, 3)).ganador, 0);
  });
  test('acabar con todos también vale, y se guarda a medias', () {
    final a = _con(['t....', '.....', '.....', 'T....'], Mision.zona, [7], hace: 3, plazo: 4);
    expect(a.juega((15, 0)).ganador, 0);
    final b = Arena.deJson(jsonDecode(jsonEncode((a..lleva = 2).aJson())) as Map<String, dynamic>);
    expect((b.meta!.que, b.meta!.donde.single, b.meta!.hace, b.lleva, b.plazo), (Mision.zona, 7, 3, 2, 4));
    expect(Arena.deJson(jsonDecode(jsonEncode(Arena.dibujada(['T...t']).aJson())) as Map<String, dynamic>).meta, isNull);
  });
  test('cada nivel sale siempre igual, empieza sin nadie en la salida y se puede jugar', () {
    for (final q in Mision.values) {
      expect(semillasMision[q.index].length, nivelesMision);
      for (var n = 0; n < nivelesMision; n++) {
        final p = mision(q, n), a = p.arena;
        expect(jsonEncode(a.aJson()), jsonEncode(mision(q, n).arena.aJson()));
        expect((a.ganador, a.turno), (null, 0));
        expect(a.reyDe(0) >= 0, q == Mision.fuga);
        expect(a.reyDe(1), -1);
        expect(a.jugadas, isNotEmpty);
        expect(a.meta!.donde.any((i) => esPieza(a.tab[i]) && bandoDe(a.tab[i]) == 0), isFalse);
        // Da tiempo antes de que el suelo empiece a caer.
        expect(plazoDe(q, n) * 2, lessThan(Arena.medianoche));
      }
    }
  });

  testWidgets('se juega con el dedo: pisar la salida gana, y lo dice', (t) async {
    final p = mision(Mision.fuga, 0)..arena = _con(['....t', 'R....', '.....', '.....', '.....', '..T..'], Mision.fuga, [0, 1, 2, 3, 4]);
    await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'polvora_mision_c')));
    await toca(t, 'c5');
    await toca(t, 'c0');
    expect(p.arena.ganador, 0);
    expect(find.text('¡El rey está fuera!'), findsOneWidget);
  });

  testWidgets('al superar un nivel se abre el siguiente; al perder, se repite', (t) async {
    final m = await pon(t, (m) => MaterialApp(home: MisionesPantalla(memoria: m)));
    Future<void> acaba(int quien) async {
      await toca(t, 'mision_fuga');
      expect(find.byKey(const ValueKey('plazo')), findsOneWidget);
      final p = t.widget<PolvoraJuego>(find.byType(PolvoraJuego)).partida..arena.ganador = quien;
      Navigator.pop(t.element(find.byType(PolvoraJuego)), p);
      await t.pumpAndSettle();
    }

    await acaba(1);
    expect(m.numero('polvora_mision_fuga', 0), 0);
    expect(find.text('Casi. Prueba otra vez'), findsOneWidget);
    await acaba(0);
    expect(m.numero('polvora_mision_fuga', 0), 1);
    expect(find.text('¡Superado! Sigue el nivel 2'), findsOneWidget);
    expect(MisionesPantalla.resumen(m), '1 de 30 superadas');
    await toca(t, 'mision_fuga');
    expect(find.text('La fuga · 2'), findsOneWidget);
    // Salir a medias ni suma ni resta.
    await t.tap(find.byTooltip('Volver').last);
    await t.pumpAndSettle();
    expect(m.numero('polvora_mision_fuga', 0), 1);
    expect(find.text('Nivel 2 de 10'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
