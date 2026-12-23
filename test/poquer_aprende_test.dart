import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/poquer.dart';
import 'package:sobremesa/poquer_casa.dart';
import 'package:sobremesa/poquer_maestro.dart';
import 'package:sobremesa/poquer_red.dart';
import 'package:sobremesa/poquer_reglas.dart';
import 'package:sobremesa/red.dart';

import 'ayuda.dart';
import 'medidas.dart';

const yo = Yo('identificador', 'Leo', 0);
Future<void> hasta(bool Function() f, [String que = '']) async {
  final r = Stopwatch()..start();
  while (!f()) {
    if (r.elapsed.inSeconds > 12) fail('No llega: $que');
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

int c(String x) => valores.indexOf(x.substring(0, x.length - 1)) * 4 + 'cpdt'.indexOf(x[x.length - 1]);
List<int> cs(String x) => [for (final y in x.split(' ')) c(y)];

Widget app(Widget w) => MaterialApp(key: UniqueKey(), debugShowCheckedModeBanner: false, theme: ThemeData(brightness: Brightness.dark), home: w);
Future<void> espera(WidgetTester t, [int ms = 900]) async {
  for (var i = 0; i < ms ~/ 60; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> pulsa(WidgetTester t, String k) async {
  await t.ensureVisible(clave(k));
  await espera(t, 300);
  await t.tap(clave(k));
  await espera(t, 500);
}

void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('la maestra', () {
    test('cada clase acaba como dice, y tocar otra cosa no estropea nada', () async {
      const gana = {'Tu primera mano': 0, 'Cuando llevas algo, sube': 0, 'No ir también es ganar': 1, '¿Sale a cuenta?': 0, 'El farol': 0};
      final todas = clases.where((x) => x.forma == Forma.mano).toList();
      expect(todas.map((x) => x.nombre), gana.keys);
      for (final k in todas) {
        final g = Guiada(k, yo, prisa: 0);
        for (final p in k.pasos) {
          await hasta(() => g.vista!.turno == 0, k.nombre);
          final v = g.vista!;
          expect(v.comunes.length, const {Calle.preflop: 0, Calle.flop: 3, Calle.turn: 4, Calle.river: 5}[p.calle], reason: '${k.nombre}: ${p.texto}');
          expect([g.dice, g.toca!.hace], [p.texto, p.hace]);
          // Las cuentas que se dicen son las de la mesa.
          if (RegExp(r'Pones (\d+) para ganar (\d+)').firstMatch(p.texto) case final m?) {
            expect([v.debe, v.bote + v.sitios.fold<int>(0, (n, x) => n + x.apuesta)], [int.parse(m[1]!), int.parse(m[2]!)], reason: k.nombre);
          }
          if (RegExp('subi|Sub|sube').hasMatch(p.texto) && p.hace == 'sube') expect(v.subida, isNotEmpty);
          g.juega(p.hace == 'fuera' ? 'sigue' : 'fuera');
          expect([g.dice, g.vista!.paso], [p.no, v.paso]);
          g.juega(p.hace, v.subida.isEmpty ? 0 : v.subida[0]);
        }
        await hasta(() => g.vista!.fin, k.nombre);
        expect(g.vista!.sitios[gana[k.nombre]!].gana, greaterThan(0), reason: k.nombre);
        expect(g.dice, k.fin);
        g.otraMano();
        expect(g.acabada, true);
        g.dispose();
      }
    });
    test('las preguntas tienen siempre una respuesta, y su porqué', () {
      final z = Random(1), tipos = <int>{};
      for (var n = 0; n < 120; n++) {
        final d = Duda.al(z, conMesa: n.isOdd, fina: n > 60);
        final a = fuerza([...d.a, ...d.mesa]), b = fuerza([...d.b, ...d.mesa]);
        expect(a, isNot(b));
        expect(d.ganaA, a > b);
        expect(d.porque, isNotEmpty);
        expect(d.brillan.length, 5);
        tipos.add(tipoDeMano(max(a, b)));
      }
      expect(tipos.length, greaterThan(5));
    });
    test('habla claro', () {
      String n(String x) => nombreLargo(fuerza(cs(x)));
      expect(n('Kc Kp 4c 4d 9t'), 'Dobles parejas de reyes y cuatros');
      expect(n('Qc Qp Qd 4d 9t'), 'Trío de reinas');
      expect(n('Qc 9c 7c 4c 2c'), 'Color a la reina');
      expect(n('Ac 2p 3c 4c 5c'), 'Escalera al cinco');
      expect(n('Ac Kc Qc Jc 10c'), 'Escalera real');
      expect(n('Ac Kc 8d 4c 3p'), 'Carta alta, as');
      String p(String a, String b) => compara(fuerza(cs(a)), fuerza(cs(b)));
      expect(p('Qc Qp Qd 4d 9t', 'Kc Kp 4c 4d 9t'), 'Trío gana a dobles parejas.');
      expect(p('Kc Kp 7c 4d 9t', 'Qc Qp 7c 4d 9t'), 'Pareja contra pareja: gana la más alta, de reyes.');
      expect(p('Kc Kp 7c 4d At', 'Kd Kt 7c 4d 9t'), 'La misma mano: decide la carta suelta más alta, A.');
      expect([deCada(.5), deCada(.33), deCada(.25), deCada(.6), deCada(.17), deCada(.7), deCada(.99)], ['una de cada dos', 'una de cada tres', 'una de cada cuatro', 'tres de cada cinco', 'una de cada seis', 'siete de cada diez', 'casi siempre']);
    });
    test('aconseja con cabeza y sin mirar cartas ajenas', () {
      Vista v(String mias, String mesa, {int debe = 0, int bote = 40}) => Vista({
            'yo': 0, 'tipo': 0, 'turno': 0, 'debe': debe, 'bote': bote, 'subida': [20, 200], 'ciegas': [5, 10], 'maxima': debe, 'comunes': mesa.isEmpty ? <int>[] : cs(mesa), 'fin': false,
            'jugadores': [for (var i = 0; i < 2; i++) <String, dynamic>{'cartas': i == 0 ? cs(mias) : <int>[], 'apuesta': 0, 'juega': true, 'fuera': false, 'fichas': 200, 'ensena': false}],
          });
      final z = Random(2);
      expect(aconseja(v('Ac Ap', ''), z).que, 'sube');
      expect(aconseja(v('7c 2p', 'Ad Kd Qt', debe: 100), z).que, 'fuera');
      expect(aconseja(v('7c 2p', 'Ad Kd Qt'), z).que, 'sigue');
      final color = aconseja(v('Ac 9c', '4c Jc 6t', debe: 10), z);
      expect([color.que != 'fuera', color.espera], [true, 'Te falta una carta para color: sirven 9.']);
    });
    test('los consejos se dan al momento en todos los tipos', () {
      for (final tipo in Tipo.values.take(5)) {
        final m = Mesa([for (var i = 0; i < 6; i++) Jugador('$i', i, id: '$i')], Random(4), elegido: tipo)..reparte();
        final r = Stopwatch()..start();
        aconseja(Vista(m.vista(m.turno)), Random(1));
        expect(r.elapsedMilliseconds, lessThan(700), reason: tipo.nombre);
      }
    });
    test('con todo a la vista, los porcentajes suman cien', () {
      final v = Vista({
        'yo': 0, 'tipo': 0, 'comunes': cs('2c 7d 9p'),
        'jugadores': [for (final x in ['Ac Ap', 'Kc Kp', '']) <String, dynamic>{'cartas': x.isEmpty ? <int>[] : cs(x), 'ensena': x.isNotEmpty}],
      });
      final l = enVivo(v, Random(3));
      expect(l[0], greaterThan(85));
      expect([l[0] + l[1], l[2]], [100, -1]);
    });
  });

  group('la casa', () {
    test('la rápida se acaba con la primera persona sin fichas y sube antes las ciegas', () {
      for (var s = 0; s < 40; s++) {
        final z = Random(s), m = Mesa([for (var i = 0; i < 4; i++) Jugador('$i', i)], z, ritmo: Ritmo.rapida);
        while (!m.acabada) {
          expect(m.caidos, isEmpty);
          m.reparte();
          if (m.mano == 5) expect(m.ciegas, (10, 20));
          while (m.calle != Calle.fin) {
            m.cerrada ? m.avanza() : juegaApp(m, z, nivel: Nivel.values[s % 3]);
          }
          expect(m.jugadores.fold(0, (n, x) => n + x.fichas), 1000);
        }
        expect(m.clasificacion.toSet().length, 4);
        expect(m.jugadores[m.clasificacion.first].fichas, m.jugadores.map((x) => x.fichas).reduce(max));
      }
      expect(Mesa.deJson(Mesa([Jugador('a', 0), Jugador('b', 1)], Random(1), ritmo: Ritmo.rapida).aJson(), Random(1)).ritmo, Ritmo.rapida);
    });
    test('en corro nunca se ven cartas fuera de turno, y alguien paga prenda', () async {
      final z = Random(6);
      for (final tipo in [Tipo.texas, Tipo.cinco, Tipo.pina]) {
        String? guardado;
        final a = Anfitrion.corro([('Ana', 0, Ayuda.nada), ('Leo', 1, Ayuda.consejos), ('Sam', 2, Ayuda.pistas)], rivales: 1, tipo: tipo, prisa: 0, azar: Random(8), dura: Ritmo.rapida, prenda: Prenda.familia, alGuardar: (x) => guardado = x);
        final vistos = <int>{};
        void mira() {
          final v = a.vista!;
          for (final (i, x) in v.sitios.indexed) {
            if (x.ensena) continue;
            if (i != v.yo) expect(x.cartas, isEmpty);
            if (i == v.yo && v.turno != i) expect(x.cartas.every((c) => c < 0), true);
          }
          expect(v.corro, true);
        }

        a
          ..addListener(mira)
          ..empieza();
        for (var n = 0; n < 4000 && !a.vista!.acabada; n++) {
          final v = a.vista!;
          if (v.fin) {
            a.otraMano();
          } else if (v.turno == v.yo) {
            vistos.add(v.yo);
            v.cambio ? a.cambia(v.sitios[v.yo].cartas.take(v.tipo.tira.$1).toList()) : z.nextInt(5) == 0 && v.subida.isNotEmpty ? a.juega('sube', v.subida[1]) : a.juega('sigue');
          } else {
            await Future<void>.delayed(Duration.zero);
          }
        }
        final v = a.vista!;
        expect(v.acabada, true);
        expect(vistos, {0, 1, 2});
        expect(v.sitios.map((x) => x.ayuda), [Ayuda.nada, Ayuda.consejos, Ayuda.pistas, Ayuda.nada]);
        final (quien, que) = v.prenda!;
        expect(quien, v.puestos.lastWhere((i) => i < 3));
        expect(Prenda.familia.lista, contains(que));
        a.otraPrenda();
        expect(a.vista!.prenda!.$2, isNot(que));
        expect(guardado, isNull);
        a.dispose();
      }
    });
    test('un corro a medias sigue igual', () {
      String? g;
      Anfitrion.corro([('Ana', 3, Ayuda.nada), ('Leo', 1, Ayuda.consejos)], tipo: Tipo.omaha, prisa: 0, azar: Random(8), dura: Ritmo.rapida, prenda: Prenda.pareja, alGuardar: (x) => g = x)
        ..empieza()
        ..dispose();
      final b = Anfitrion.sigue(yo, jsonDecode(g!) as Mensaje, prisa: 0);
      expect([b.corro, b.tipo, b.ritmo, b.prenda, b.vista!.sitios[1].ayuda, b.vista!.sitios[0].nombre], [true, Tipo.omaha, Ritmo.rapida, Prenda.pareja, Ayuda.consejos, 'Ana']);
      b.dispose();
    });
    test('se lanza a otra persona, no a nadie ni a sí, y la app contesta', () async {
      final a = Anfitrion(yo, rivales: 2, prisa: .001, azar: Random(1))..empieza(), l = <(int, int, int?)>[];
      a.gestos.listen(l.add);
      a
        ..gesto(8)
        ..gesto(8, 0)
        ..gesto(8, 9)
        ..gesto(8, 1);
      await hasta(() => l.length > 1);
      expect(l.first, (0, 8, 1));
      expect(l[1].$1, 1);
      a.dispose();
    });
    test('las prendas valen para cualquiera', () {
      for (final p in Prenda.values.skip(1)) {
        expect(p.lista.toSet().length, 16);
        expect(p.lista.every((x) => x.length < 75 && x.endsWith('.')), true);
      }
    });
  });

  for (final (tam, letra) in tamanos) {
    testWidgets('la escuela entera en $tam x$letra', (t) async {
      final m = await pon(t, (m) => app(Escuela(memoria: m, prisa: .2)), tam: tam, letra: letra);
      for (final (i, k) in clases.indexed) {
        await pulsa(t, 'clase$i');
        if (k.forma == Forma.verdad) {
          expect(clave('llevas'), findsWidgets);
          await espera(t);
          await pulsa(t, 'volver');
          continue;
        }
        if (k.forma == Forma.mano) {
          for (var n = 0; n < 120 && clave('siguiente').evaluate().isEmpty; n++) {
            await t.pump(const Duration(milliseconds: 100));
            final dice = clave('dice').evaluate().isEmpty ? '' : (clave('dice').evaluate().first.widget as Text).data!, p = k.pasos.where((x) => x.texto == dice).firstOrNull;
            if (p == null) continue;
            await espera(t, 300);
            await t.tap(clave(p.hace == 'fuera' ? 'novoy' : p.hace));
            if (p.hace == 'sube') {
              await espera(t, 400);
              if (clave('subir').evaluate().isNotEmpty) await t.tap(clave('subir'));
            }
            await espera(t, 240);
          }
          await espera(t, 600);
          await pulsa(t, 'siguiente');
        } else {
          for (var n = 0; n < 60; n++) {
            await pulsa(t, n.isEven ? 'mano_a' : 'mano_b');
            if (n == 0) {
              await pulsa(t, 'chuleta');
              await pulsa(t, 'entendido');
            }
            final fin = find.text('Clase aprendida').evaluate().isNotEmpty;
            await pulsa(t, 'otra');
            if (fin) break;
          }
        }
        expect(m.numero('poquer_clases', 0) >> i & 1, 1, reason: k.nombre);
      }
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('normas, corro y tomates en $tam x$letra', (t) async {
      final m = await pon(t, (m) => app(PoquerPantalla(memoria: m, azar: Random(4))), tam: tam, letra: letra);
      await pulsa(t, 'normas');
      for (final k in ['ayuda_pistas', 'nivel_dificil', 'ritmo_rapida', 'mantel_noche', 'listo']) {
        await pulsa(t, k);
      }
      expect([m.numero('poquer_ayuda', 0), m.numero('poquer_nivel', 0), m.numero('poquer_ritmo', 9), mantelEn(m)], [1, 2, 0, Mantel.noche]);
      await pulsa(t, 'plan_amigos');
      await pulsa(t, 'corro_quita3');
      await pulsa(t, 'corro_quita2');
      await t.enterText(clave('corro_nombre0'), 'Ana');
      await t.enterText(clave('corro_nombre1'), 'Leo');
      await pulsa(t, 'corro_cara1');
      await pulsa(t, 'corro_ayuda1');
      await pulsa(t, 'corro_app1');
      await pulsa(t, 'prenda_familia');
      await pulsa(t, 'ritmo_rapida');
      await pulsa(t, 'repartir');
      var pasa = 0, lanza = 0;
      for (var n = 0; n < 1500 && clave('prenda').evaluate().isEmpty; n++) {
        await t.pump(const Duration(milliseconds: 200));
        if (clave('ver').evaluate().isNotEmpty) {
          pasa++;
          expect(clave('mano'), findsNothing);
          if (pasa == 1) await comprueba(t, 'pasa');
          await pulsa(t, 'ver');
        } else if (clave('siguiente').evaluate().isNotEmpty) {
          await t.tap(clave('siguiente'));
        } else if (find.textContaining(RegExp(r'^(Igualar \d|Pasar|Todo)')).evaluate().isNotEmpty) {
          if (lanza == 0) {
            lanza++;
            final otro = [for (var i = 0; i < 3; i++) if (clave('otro$i').evaluate().isNotEmpty) i].first;
            await t.tap(clave('otro$otro'));
            await espera(t, 500);
            await t.tap(clave('lanza8'));
            await espera(t, 700);
          }
          if (pasa % 3 == 0 && t.widget<AnimatedOpacity>(find.descendant(of: clave('sube'), matching: find.byType(AnimatedOpacity))).opacity == 1) {
            await t.tap(clave('sube'));
            await espera(t, 400);
            if (clave('todo').evaluate().isNotEmpty) {
              await t.tap(clave('todo'));
              await t.pump();
              await t.tap(clave('subir'));
            }
          } else {
            await t.tap(clave('sigue'));
          }
        }
      }
      expect(clave('prenda'), findsOneWidget);
      await comprueba(t, 'prenda');
      expect(pasa, greaterThan(1));
      await pulsa(t, 'otra_prenda');
      expect(m.numero('poquer_jugadas', 0), 0);
      await pulsa(t, 'volver');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });
  }
}
