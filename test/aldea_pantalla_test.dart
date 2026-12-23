import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_maqueta.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda.dart';

Widget _app(Widget w) => MaterialApp(key: UniqueKey(), home: w);
Finder k(String s) => find.byKey(ValueKey(s));
Future<void> pulsa(WidgetTester t, String s) async {
  await t.ensureVisible(k(s));
  await t.pumpAndSettle();
  await t.tap(k(s));
  await t.pumpAndSettle();
}

/// Una aldea ya vivida, en el primer momento sin nada pendiente.
Aldea vivida(int semilla, int dia, [Gobierno g = Gobierno.democracia]) {
  final a = Aldea(semilla: semilla, gobierno: g);
  while (a.dia < dia || a.asuntos.isNotEmpty) {
    if (a.asuntos.isNotEmpty) {
      a.responde(0);
    } else {
      if (a.paso % 144 == 0) a.reparte(guardias: 5);
      a.tic();
    }
  }
  return a;
}

/// Una partida parada en cada tipo de asunto, como texto guardado.
final Map<String, String> asuntos = () {
  final vistos = <String, String>{};
  for (var s = 0; s < 60 && vistos.length < 27; s++) {
    final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3]);
    if (s % 3 == 1) a.leyes[Ley.informantes] = 1;
    while (a.final_ == null && a.dia < 42) {
      if (a.asuntos.isNotEmpty) {
        vistos.putIfAbsent(a.asuntos.first.tipo, () => jsonEncode(a.aJson()));
        a.responde(s % a.asuntos.first.opciones.length);
        continue;
      }
      if (a.paso % 144 == 0) {
        a.reparte(guardias: 4);
        a.manda(s % 5, -1, Mision.buscar, Viaje.pie, a.disponibles.take(3).toList());
      }
      a.tic();
    }
  }
  return vistos;
}();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (tam, letra) in tamanos) {
    testWidgets('todo cabe en ${tam.width.toInt()}×${tam.height.toInt()} con letra $letra', (t) async {
      final a = vivida(3, 12, Gobierno.comunismo), m = await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
      for (final p in ['cuentas', 'panel_trabajo', 'panel_leyes', 'panel_obras', 'panel_saber', 'panel_mundo', 'panel_gente', 'panel_diario']) {
        await t.tap(k(p));
        await t.pumpAndSettle();
        expect(k('cierra'), findsOneWidget, reason: p);
        await t.tap(k('cierra'));
        await t.pumpAndSettle();
      }
      expect(a.conocidas, isNotEmpty);
      expect(m.aMedias('aldea'), isNotNull);
      await t.tap(k('panel_gente'));
      await t.pumpAndSettle();
      await pulsa(t, 'persona${a.gente.first.id}');
      expect(find.text('Lo que recuerda'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('cada asunto cabe en ${tam.width.toInt()} con letra $letra', (t) async {
      expect(asuntos.length, greaterThanOrEqualTo(22), reason: '${asuntos.keys}');
      for (final s in asuntos.values) {
        final a = Aldea.deJson(jsonDecode(s) as Map<String, dynamic>);
        final tipo = a.asuntos.first.tipo, n = a.asuntos.length;
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: a, semilla: 1, memoria: m)), tam: tam, letra: letra);
        expect(find.text(a.asuntos.first.titulo), findsOneWidget, reason: tipo);
        await t.ensureVisible(k('opcion0'));
        await t.tap(k('opcion0'));
        await t.pump();
        expect(a.asuntos.length < n || a.final_ != null, isTrue, reason: tipo);
        expect(t.takeException(), isNull, reason: tipo);
        if (k('ritmo0').evaluate().isNotEmpty) await t.tap(k('ritmo0'));
        await t.pumpAndSettle();
      }
    });

    testWidgets('portada y final en ${tam.width.toInt()} con letra $letra', (t) async {
      await pon(t, (m) => _app(AldeaPantalla(memoria: m)), tam: tam, letra: letra);
      await pulsa(t, 'aldea_nueva');
      expect(find.text('Cómo se juega'), findsOneWidget);
      await pulsa(t, 'aldea_entendido');
      await pulsa(t, 'elige_cruel');
      expect(find.text('${Invierno.cruel.texto}.'), findsOneWidget);
      await pulsa(t, 'gobierno_comunismo');
      expect(k('mapa'), findsOneWidget);
      final a = Aldea(semilla: 9);
      while (a.final_ == null) {
        a.asuntos.isEmpty ? a.tic() : a.responde(2);
      }
      await pon(t, (m) => _app(AldeaFinal(a: a)), tam: tam, letra: letra);
      expect(find.text(a.final_!), findsWidgets);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('el tiempo corre, se para al abrir un panel y sigue al cerrarlo', (t) async {
    final a = vivida(3, 5);
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    final p0 = a.paso;
    await t.tap(k('ritmo2'));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(a.paso, greaterThan(p0 + 5));
    await t.tap(k('panel_trabajo'));
    await t.pumpAndSettle();
    final p1 = a.paso;
    await t.pump(const Duration(seconds: 2));
    expect(a.paso, p1);
    final n = a.cuantos(Oficio.hogar);
    a.pon(Oficio.pescador, -1);
    await t.tap(k('reparte'));
    await t.pumpAndSettle();
    await pulsa(t, 'cazador-');
    await pulsa(t, 'hogar+');
    expect(a.cuantos(Oficio.hogar), isNot(lessThan(n)));
    await t.tap(k('cierra'));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(a.paso > p1 || a.asuntos.isNotEmpty, isTrue);
    if (a.asuntos.isEmpty) await t.tap(k('ritmo0'));
    await t.pumpAndSettle();
  });

  testWidgets('tocar a alguien en el mapa abre su ficha, y la dictadura calla sus motivos', (t) async {
    final a = Aldea(semilla: 3, gobierno: Gobierno.dictadura);
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    final p = a.adultos.first..sitio = const Punto(28, 33);
    for (final q in a.gente) {
      if (q != p) q.sitio = const Punto(20, 20);
    }
    // La vista empieza centrada en la hoguera.
    final r = t.getRect(k('mapa')), e = min(r.width, r.height * .8) / 232;
    await t.tapAt(r.center + (iso(const Punto(28, 33), 9) - iso(centro)) * e);
    await t.pumpAndSettle();
    expect(find.text('${p.nombre}, ${p.edad.floor()} años'), findsOneWidget);
    expect(find.textContaining('No te lo va a decir'), findsOneWidget);
  });

  testWidgets('votar una ley enseña el resultado y sale al volver a entrar', (t) async {
    final a = Aldea(semilla: 3), m = await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    await t.tap(k('panel_leyes'));
    await t.pumpAndSettle();
    await pulsa(t, 'jornada0');
    expect(k('dicho'), findsOneWidget);
    await t.tap(k('cierra'));
    await t.pumpAndSettle();
    await pon(t, (_) => _app(AldeaPantalla(memoria: m)));
    await pulsa(t, 'aldea_seguir');
    expect(k('mapa'), findsOneWidget);
  });

  testWidgets('se habla con una facción, se le da un sitio y se prohíbe', (t) async {
    final a = vivida(3, 12), f = a.conocidas.first, n = f.bando.name;
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    await t.tap(k('panel_gente'));
    await t.pumpAndSettle();
    await pulsa(t, 'habla_$n');
    expect(a.puedeHablar(f), isFalse);
    await pulsa(t, 'nombra_$n');
    expect(f.consejera, isTrue);
    await pulsa(t, 'prohibe_$n');
    expect(f.prohibida, isTrue);
    expect(find.textContaining('prohibidos'), findsOneWidget);
  });

  testWidgets('hacer la revolución pide confirmarlo, y se puede contar el almacén', (t) async {
    final a = vivida(3, 6);
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    await t.tap(k('panel_leyes'));
    await t.pumpAndSettle();
    await pulsa(t, 'cambia_comunismo');
    expect(a.gobierno, Gobierno.democracia);
    await pulsa(t, 'cambia_comunismo');
    expect(a.gobierno, Gobierno.comunismo);
    await t.tap(k('cierra'));
    await t.pumpAndSettle();
    a.mentira['comida'] = 50;
    await t.tap(k('cuentas'));
    await t.pumpAndSettle();
    await pulsa(t, 'recuento');
    expect(find.textContaining('Faltan 50 raciones'), findsOneWidget);
    expect(a.mentira, isEmpty);
  });

  testWidgets('se manda una expedición persona a persona, desde el mapa del mundo', (t) async {
    final a = vivida(3, 6)
      ..comida = 200
      ..madera = 200;
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: const Size(320, 568));
    await t.tap(k('panel_mundo'));
    await t.pumpAndSettle();
    await pulsa(t, 'lugar1');
    expect(k('elegido'), findsOneWidget);
    final van = a.disponibles.take(2).toList();
    for (final p in van) {
      await pulsa(t, 'va${p.id}');
    }
    await pulsa(t, 'sale');
    expect(a.expediciones.single.gente, van);
    expect(k('dicho'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('se monta una máquina en una puerta y el mapa la dibuja disparando', (t) async {
    final a = vivida(3, 6)
      ..madera = 200
      ..hierro = 50
      ..inventos.addAll([Invento.polvora, Invento.hachas, Invento.ballestas]);
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    await t.tap(k('panel_obras'));
    await t.pumpAndSettle();
    await pulsa(t, 'monta_canon1');
    await pulsa(t, 'monta_catapulta0');
    expect(a.maquinas, {1: Maquina.canon, 0: Maquina.catapulta});
    await t.tap(k('cierra'));
    await t.pumpAndSettle();
    for (final m in Maquina.values) {
      a.tiros.add((puestos[1], const Punto(28, 46), m, a.paso - m.index));
    }
    await t.tap(k('lupa0'));
    await t.pump();
    await t.tap(k('lupa2'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
