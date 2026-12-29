import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_centauro_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';
import 'medidas.dart';

const _nada = '........';
Arena _dibuja(List<String> l) => Arena.dibujada(l, partes: partesCentauro);
Partida _con(Arena a, {double tino = 0}) => Partida.grande(personas: 1, semilla: 1, partes: partesCentauro, tino: tino)..arena = a;

/// La dama blanca puede comerse una torre suelta, o un peón defendido y perderse.
Arena _apuro() => _dibuja(['r......t', _nada, '..p.....', '...p....', _nada, _nada, '...D...T', 'R.......']);

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Reglas', () {
    test('tres ideas distintas: la mejor siempre está, y se puede hacer', () {
      var a = Partida.grande(personas: 1, semilla: 5, partes: partesCentauro).arena;
      for (var n = 0; n < 14 && a.ganador == null; n++) {
        final c = Consulta(a), l = [for (final x in c.ideas) x.jugada];
        expect(l.toSet().length, 3);
        expect(a.jugadas, containsAll(l));
        expect(l, contains(c.notas.first.$2));
        for (final x in c.ideas) {
          expect(x.gana, isNotEmpty);
          final y = (a.copia()..ciega = true).juega(x.jugada);
          if (x.contesta case final r?) expect(y.jugadas, contains(r));
        }
        a = a.juega(l[n % 3]);
      }
    });

    test('la misma posición da las mismas ideas', () {
      final a = _apuro();
      expect([for (final x in Consulta(a).ideas) x.jugada], [for (final x in Consulta(a).ideas) x.jugada]);
    });

    test('lo que cuenta de cada jugada es verdad', () {
      final a = _apuro();
      expect(queGana(a, (55, 7)), 'Come su torre');
      expect(queGana(a, (51, 27)), 'Come su peón');
      expect(queGana(a, (51, 27), rival: true), 'Come tu peón');
      expect(queGana(a, (51, 52)), 'Mueve tu dama');
      expect(queGana(a, (muro, 40)), 'Levanta una barrera');
      final b = _dibuja(['r..T....', _nada, _nada, _nada, _nada, _nada, _nada, 'R.......']);
      expect(contestaA(b, (3, 0)), b.juega((3, 0)).ganador == 0 ? isNull : isNotNull);
    });

    test('la cuenta separa lo que aciertas a solas y con ideas', () {
      final c = Consulta(_apuro()), buena = c.notas.first.$2, mala = c.notas.last.$2, b = Balance();
      expect(c.importa, isTrue);
      b..apunta(c, buena, pidio: false)..apunta(c, mala, pidio: false)..apunta(c, buena, pidio: true);
      expect((b.solo, b.soloBien, b.conIdeas, b.conIdeasBien, b.tuyas), (2, 1, 1, 1, 0));
      expect(b.cuento.take(3), ['Hubo 3 turnos clave.', 'A solas acertaste 1 de 2.', 'Con ideas acertaste 1 de 1.']);
      b.pregunta();
      expect('${Balance.lee('$b')}', '$b');
      expect(Balance.lee('roto').quedan, consultas);
      expect(Balance().cuento, isEmpty);
    });
  });

  group('Pantalla', () {
    for (final (tam, letra) in tamanos) {
      testWidgets('se piden ideas, se mira una y se hace, en $tam', (t) async {
        SharedPreferences.setMockInitialValues({'polvora_tino': 20, 'polvora_primeras_g': 0xffffff, 'polvora_pistas': 0xffffff});
        final m = await pon(t, (m) => MaterialApp(home: PolvoraPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'centauro');
        expect(find.textContaining('pide ideas'), findsOneWidget);
        await retrata(t, 'cen_empieza_${tam.width.round()}');
        await toca(t, 'ideas');
        expect(Balance.lee(m.aMedias('polvora_centauro_balance')).quedan, consultas - 1);
        await retrata(t, 'cen_ideas_${tam.width.round()}');
        await toca(t, 'idea1');
        await retrata(t, 'cen_idea_${tam.width.round()}');
        expect(find.textContaining('Te contesta'), findsOneWidget);
        await toca(t, 'ideas_todas');
        // Mirar una pieza por tu cuenta no gasta otra pregunta.
        await toca(t, 'c52');
        await toca(t, 'c52');
        expect(clave('idea0'), findsOneWidget);
        await toca(t, 'idea2');
        await toca(t, 'idea_hace');
        final p = Partida.deJson(jsonDecode(m.aMedias('polvora_centauro')!) as Map<String, dynamic>);
        expect(p.arena.hechas, 2);
        expect(p.tino, tinoDe(m) + ventajaRival);
        expect(Balance.lee(m.aMedias('polvora_centauro_balance')).quedan, consultas - 1);
        expect(clave('ideas'), findsOneWidget);
        expect(clave('ordago'), findsNothing);
        expect(clave('moviola'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('al ganar se cuenta cómo has decidido, sube el rival y tu nivel no se toca', (t) async {
      SharedPreferences.setMockInitialValues({'polvora_tino': 20, 'polvora_primeras_g': 0xffffff, 'polvora_pistas': 0xffffff, 'polvora_centauro_balance:a_medias': '3,2,4,4,1,9'});
      final p = _con(_dibuja(['r..T....', _nada, _nada, _nada, _nada, _nada, _nada, '.......R']), tino: 5);
      final m = await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'polvora_centauro')));
      await toca(t, 'c3');
      await toca(t, 'c0');
      await toca(t, 'ronda');
      expect(find.text('¡Habéis ganado!'), findsOneWidget);
      expect(find.text('Con ideas acertaste 4 de 4.'), findsOneWidget);
      await retrata(t, 'cen_fin');
      expect(m.numero('polvora_c_ventaja', 0), ventajaRival + 1);
      expect(m.numero('polvora_c_mejor', 0), 6);
      expect((m.numero('polvora_tino', 0), m.numero('polvora_gv', 0), m.numero('polvora_racha', 0), m.numero('polvora_grandes', 0)), (20, 0, 0, 0));
      await toca(t, 'otra');
      expect(Balance.lee(m.aMedias('polvora_centauro_balance')).quedan, consultas);
      expect(clave('ideas'), findsOneWidget);
    });

    testWidgets('sin preguntas ya no hay botón, y se sigue jugando', (t) async {
      SharedPreferences.setMockInitialValues({'polvora_centauro_balance:a_medias': '0,0,0,0,0,0'});
      await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: _con(_apuro()), memoria: m, clave: 'polvora_centauro')));
      expect(clave('ideas'), findsNothing);
      await toca(t, 'c55');
      await toca(t, 'c7');
      expect(t.takeException(), isNull);
    });
  });
}
