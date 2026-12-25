import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda.dart';
import 'ayuda_aldea.dart';
import 'ayuda_pliegos.dart';
import 'medidas.dart';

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
  final a = Aldea(semilla: semilla, gobierno: g, fundada: true);
  while (a.dia < dia || a.asuntos.isNotEmpty) {
    if (a.asuntos.isNotEmpty) {
      a.responde(0);
    } else {
      if (a.paso % 144 == 0) economia(a, guardias: 5);
      a.tic();
    }
  }
  a.ningunaVentaja();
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
        economia(a, guardias: 4);
        a.manda(s % 5, -1, Mision.buscar, Viaje.pie, a.disponibles.take(3).toList());
      }
      a.tic();
    }
  }
  return vistos;
}();

void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({'aldea_guia': 1, 'aldea_saludo': 9, 'aldea_consejos': 4095}));

  for (final (tam, letra) in tamanos) {
    testWidgets('todo cabe en ${tam.width.toInt()}×${tam.height.toInt()} con letra $letra', (t) async {
      final a = vivida(3, 12, Gobierno.comunismo), m = await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
      for (final p in ['cuentas', 'panel_economia', 'panel_leyes', 'panel_aldea', 'panel_mundo', 'panel_gente']) {
        p == 'cuentas' ? await cuentas(t) : await manda(t, p);
        await t.pumpAndSettle();
        await despliega(t);
        if (k('pagina1').evaluate().isNotEmpty) {
          await t.tap(k('pagina1'));
          await t.pumpAndSettle();
          await despliega(t);
        }
        expect(k('cierra'), findsOneWidget, reason: p);
        await t.tap(k('cierra'));
        await t.pumpAndSettle();
      }
      expect(a.conocidas, isNotEmpty);
      expect(m.aMedias('aldea'), isNotNull);
      await manda(t, 'panel_gente');
      await t.pumpAndSettle();
      await pulsa(t, 'persona${a.gente.first.id}');
      await despliega(t);
      expect(find.text('Lo que recuerda'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('cada asunto cabe en ${tam.width.toInt()} con letra $letra', (t) async {
      expect(asuntos.length, greaterThanOrEqualTo(22), reason: '${asuntos.keys}');
      for (final s in asuntos.values) {
        final a = Aldea.deJson(jsonDecode(s) as Map<String, dynamic>);
        if (a.oferta.isNotEmpty) a.ningunaVentaja();
        final tipo = a.asuntos.first.tipo, titulo = a.asuntos.first.titulo, n = a.asuntos.length;
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: a, semilla: 1, memoria: m)), tam: tam, letra: letra);
        expect(find.text(titulo), findsOneWidget, reason: tipo);
        await retrata(t, 'c_$tipo${tam.width.toInt()}_$letra');
        await t.ensureVisible(k('opcion0'));
        await t.tap(k('opcion0'));
        await t.pump();
        // En el juicio se elige y después se señala.
        if (k('senala').evaluate().isNotEmpty) {
          await t.pumpAndSettle();
          await t.ensureVisible(k('senala'));
          await t.tap(k('senala'));
          await t.pump();
        }
        expect(a.asuntos.length + a.pendientes.length < n || a.final_ != null, isTrue, reason: tipo);
        expect(t.takeException(), isNull, reason: tipo);
        if (k('pausa').evaluate().isNotEmpty) await t.tap(k('pausa'));
        await t.pumpAndSettle();
      }
    });

    testWidgets('portada y final en ${tam.width.toInt()} con letra $letra', (t) async {
      await pon(t, (m) => _app(AldeaPantalla(memoria: m)), tam: tam, letra: letra);
      await pulsa(t, 'aldea_nueva');
      await pulsa(t, 'abrigo2');
      await retrata(t, 'c_empieza${tam.width.toInt()}_$letra');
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
      await retrata(t, 'c_final${tam.width.toInt()}_$letra');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('el tiempo corre, se para al abrir un panel y sigue al cerrarlo', (t) async {
    final a = vivida(3, 5);
    // De mañana y sin ataque, que con uno baja solo a velocidad 1.
    while (a.ataque || a.hora < 8 || a.hora > 12 || a.asuntos.isNotEmpty) {
      a.asuntos.isEmpty ? a.tic() : a.responde(0);
    }
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    final p0 = a.paso;
    await t.tap(k('prisa'));
    await t.tap(k('corre'));
    var i = 0;
    for (; i < 80 && a.paso < p0 + 4; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(i, inInclusiveRange(25, 60), reason: 'el tiempo corre, pero con calma: cuatro pasos a velocidad 2 son dos segundos');
    await manda(t, 'panel_economia');
    await t.pumpAndSettle();
    final p1 = a.paso;
    await t.pump(const Duration(seconds: 2));
    expect(a.paso, p1);
    await pulsa(t, 'primero_comida');
    expect(a.prioridades, [Sector.comida]);
    await pulsa(t, 'primero_comida');
    await pulsa(t, 'abre_esfuerzo');
    final antes = a.enSector(Sector.saber).length;
    for (var i = 0; i < 4; i++) {
      if (a.esfuerzo[Sector.saber]! < 4) await pulsa(t, 'saber_mas');
      if (a.esfuerzo[Sector.defensa]! > 0) await pulsa(t, 'defensa_menos');
    }
    expect(a.enSector(Sector.saber).length, greaterThan(antes));
    expect(a.enSector(Sector.defensa), isEmpty);
    expect(find.text('Nada · 0 personas'), findsOneWidget);
    final guarda = a.reserva;
    await pulsa(t, 'reserva_mas');
    expect(a.reserva, guarda + 1);
    await t.tap(k('cierra'));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(a.paso > p1 || a.asuntos.isNotEmpty, isTrue);
    if (a.asuntos.isEmpty) await t.tap(k('pausa'));
    await t.pumpAndSettle();
  });

  testWidgets('tocar a alguien en el mapa abre su barra y su ficha, y la dictadura calla sus motivos', (t) async {
    final a = Aldea(semilla: 3, gobierno: Gobierno.dictadura, fundada: true);
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    final p = a.adultos.first..sitio = const Punto(28, 33);
    for (final q in a.gente) {
      if (q != p) q.sitio = const Punto(20, 20);
    }
    await baja(t);
    final m = mundoDe(t);
    await t.tapAt(t.getRect(k('mapa')).center + (deP(const Punto(28, 33)) - m.vista) * m.escala);
    await t.pumpAndSettle();
    expect(k('barra_persona'), findsOneWidget);
    await pulsa(t, 'trato_ficha');
    expect(find.text('${p.nombre}, ${p.edad.floor()} años'), findsOneWidget);
    expect(find.text('Vuestra relación'), findsOneWidget);
    await pulsa(t, 'abre_apoyo');
    expect(find.textContaining('Con miedo, la gente calla'), findsOneWidget);
  });

  for (final (tam, letra) in tamanos) {
    testWidgets('se anda, se habla, se promete y se regala en ${tam.width.toInt()} con letra $letra', (t) async {
      final a = Aldea(semilla: 3, fundada: true)..comida = 200..madera = 200;
      await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
      final r = t.getRect(k('mapa'));
      Offset en(Punto p) => r.center + (deP(p) - mundoDe(t).vista) * mundoDe(t).escala;
      await baja(t);
      Future<void> pasa(bool Function() f, [int n = 120]) async {
        for (var i = 0; i < n && !f(); i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
      }

      while (a.hora < 10) {
        a.tic();
      }
      final p = a.adultos.first;
      void aparta() {
        for (final q in a.gente) {
          q.sitio = q == p ? const Punto(28, 32) : const Punto(20, 20);
        }
        for (final b in a.bichos) {
          b.sitio = const Punto(50, 50);
        }
      }

      // Andar: se toca el suelo, el tiempo se pone en marcha y se llega.
      aparta();
      a.yo.sitio = const Punto(30, 32);
      // Sin buscarte antes, el suelo solo quita los mandos.
      await t.tapAt(en(a.yo.sitio));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.tapAt(en(const Punto(30, 29)));
      await pasa(() => a.yo.destino == null);
      expect(a.yo.sitio.a(const Punto(30, 29)), lessThan(1.6));
      expect(t.takeException(), isNull);

      // Hablar: se toca a la persona, se va hasta ella y se abre la conversación.
      Future<void> tocaA(String que, String sale) async {
        a.yo.sitio = centro;
        aparta();
        await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
        await baja(t);
        await t.tapAt(en(const Punto(28, 32)));
        await t.pump();
        expect(k('barra_persona'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.tap(k('trato_$que'));
        await pasa(() => k(sale).evaluate().isNotEmpty);
        await t.pumpAndSettle();
        expect(k(sale), findsOneWidget);
      }

      await tocaA('hablar', 'dice');
      await comprueba(t, 'conversación');
      final paso = a.paso;
      await pulsa(t, 'responde0');
      expect(k('contesta'), findsOneWidget);
      if (k('pregunta').evaluate().isNotEmpty) await pulsa(t, 'pregunta');
      expect(a.paso, paso, reason: 'el tiempo se para mientras se habla');
      await t.ensureVisible(k('despide'));
      await t.tap(k('despide'));
      await pasa(() => k('contesta').evaluate().isEmpty);

      await tocaA('regalar', 'regalo_dicho');
      final comida = a.comida, madera = a.madera;
      await pulsa(t, 'regalo_${Regalo.values.firstWhere(a.tengo).name}');
      expect(a.comida + a.madera, lessThan(comida + madera));
      await t.tap(k('regalo_listo'));
      await pasa(() => k('regalo_listo').evaluate().isEmpty);
      if (k('pausa').evaluate().isNotEmpty) await t.tap(k('pausa'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('lo prometido y quien va contra ti encabezan Gente, y se le puede vigilar', (t) async {
    final a = Aldea(semilla: 3, fundada: true), p = a.adultos.first..fase = 2;
    p.carino = -60;
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: const Size(320, 568));
    await manda(t, 'panel_gente');
    await t.pumpAndSettle();
    expect(find.text('Quien va contra ti'), findsOneWidget);
    await pulsa(t, 'enemigo_${p.id}');
    await pulsa(t, 'vigila');
    expect(a.vigilada(p), isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('votar una ley enseña el resultado y sale al volver a entrar', (t) async {
    final a = Aldea(semilla: 3, fundada: true), m = await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    await manda(t, 'panel_economia');
    await t.pumpAndSettle();
    await pulsa(t, 'abre_jornada');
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
    await manda(t, 'panel_gente');
    await t.pumpAndSettle();
    await pulsa(t, 'abre_faccion_$n');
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
    await manda(t, 'panel_leyes');
    await t.pumpAndSettle();
    await pulsa(t, 'abre_gobierno');
    await pulsa(t, 'cambia_comunismo');
    expect(a.gobierno, Gobierno.democracia);
    await pulsa(t, 'cambia_comunismo');
    expect(a.gobierno, Gobierno.comunismo);
    await t.tap(k('cierra'));
    await t.pumpAndSettle();
    a.mentira['comida'] = 50;
    await cuentas(t);
    await pulsa(t, 'recuento');
    expect(find.textContaining('Faltan 50 raciones'), findsOneWidget);
    expect(a.mentira, isEmpty);
  });

  testWidgets('se manda una expedición persona a persona, desde el mapa del mundo', (t) async {
    // Un día en que se pueda salir: ni horda a la puerta ni ventisca.
    final a = [3, 4, 5, 7, 8].map((s) => vivida(s, 6)).firstWhere((a) => a.disponibles.length > 1 && a.pega(1, Viaje.pie, a.disponibles.take(2).toList()) == null)
      ..comida = 200
      ..madera = 200;
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: const Size(320, 568));
    await manda(t, 'panel_mundo');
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
    await manda(t, 'panel_aldea');
    await t.pumpAndSettle();
    await pulsa(t, 'abre_maquinas');
    await pulsa(t, 'monta_canon1');
    await pulsa(t, 'monta_catapulta0');
    expect(a.maquinas, {1: Maquina.canon, 0: Maquina.catapulta});
    await t.tap(k('cierra'));
    await t.pumpAndSettle();
    for (final m in Maquina.values) {
      a.tiros.add((a.puestos[1], const Punto(28, 46), m, a.paso - m.index));
    }
    await baja(t);
    await t.tap(k('lupa1'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('la aldea enseña qué quieren levantar, y a quien le diste un oficio lo puedes soltar', (t) async {
    final a = vivida(3, 5)..madera = 0;
    a.casas.removeWhere((c) => c.que != Edificio.hoguera);
    for (final p in a.gente) {
      p.hogar = -1;
    }
    await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: const Size(320, 568), letra: 1.5);
    await manda(t, 'panel_aldea');
    await t.pumpAndSettle();
    await despliega(t);
    expect(find.textContaining('${a.gente.length} personas duermen al raso'), findsOneWidget);
    expect(k('meta'), findsOneWidget);
    expect(find.textContaining('de madera'), findsWidgets);
    await t.tap(k('cierra'));
    await t.pumpAndSettle();
    final p = a.adultos.first;
    a.asigna(p, Oficio.hogar);
    await manda(t, 'panel_gente');
    await t.pumpAndSettle();
    await pulsa(t, 'persona${p.id}');
    await pulsa(t, 'suelta_oficio');
    expect(p.fijo, isFalse);
    expect(t.takeException(), isNull);
  });
}
