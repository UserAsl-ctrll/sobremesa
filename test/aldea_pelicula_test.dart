import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda.dart';
import 'ayuda_aldea.dart';

void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({'aldea_guia': 1, 'aldea_saludo': 9, 'aldea_consejos': 4095}));
  // Una partida que llegue a la primavera: la película acaba en la aldea en pie.
  final a = [for (var s = 7932; s < 7950; s++) s].map(invierno).firstWhere((a) => a.gente.length > 20);

  group('el código del valle', () {
    test('va y vuelve, con guion o sin él y en minúsculas', () {
      for (final (s, v) in [(0, Invierno.suave), (1, Invierno.duro), ((1 << 30) - 1, Invierno.cruel), (123456789, Invierno.duro)]) {
        final c = codigoDe(s, v);
        expect(c, matches(r'^[2-9A-HJ-NP-Z]{3}-[2-9A-HJ-NP-Z]{4}$'));
        expect(valleDe(c), (s, v));
        expect(valleDe(' ${c.toLowerCase().replaceAll('-', '')} '), (s, v));
      }
      expect(valleDe(''), isNull);
      expect(valleDe('K7M-4Q'), isNull);
      expect(valleDe('K0M-4QIB'), isNull, reason: 'ni 0 ni I están en los códigos');
    });
    test('una letra mal escrita casi siempre se nota', () {
      final c = codigoDe(987654, Invierno.duro);
      var cuela = 0, n = 0;
      for (var k = 0; k < c.length; k++) {
        for (final x in '23456789ABCDEFGHJKLMNPQRSTUVWXYZ'.split('')) {
          if (k == 3 || x == c[k]) continue;
          n++;
          if (valleDe(c.replaceRange(k, k + 1, x)) != null) cuela++;
        }
      }
      expect(cuela / n, lessThan(.2));
    });
    test('da la misma gente, el mismo valle y los mismos muertos', () {
      final (s, v) = valleDe(a.codigo!)!;
      final b = Aldea(semilla: s, invierno: v), c = Aldea(semilla: a.semilla, invierno: Invierno.suave);
      expect(foto(b), foto(c));
    });
  });

  test('cada toma pasó de verdad, en su día y con gente que se conoce', () {
    expect(a.rollo.tomas, isNotEmpty);
    expect(a.rollo.tiene(Toma.casa), isTrue);
    expect(a.rollo.tiene(Toma.horda), isTrue);
    for (final t in a.rollo.tomas) {
      expect(t.dia, inInclusiveRange(1, a.dia + 1));
      for (final id in t.quien) {
        expect(a.rollo.vecino(id), isNotNull);
        if (t.que == Toma.boda || t.que == Toma.muere) expect(t.texto, contains(a.rollo.vecino(id)!.nombre));
      }
    }
    expect(a.rollo.gente.where((v) => v.hasta == 0).map((v) => v.id).toSet(), {for (final p in a.todos) p.id});
    expect(a.rollo.gente.where((v) => v.muerto).length, a.muertos);
  });

  test('dura veinte segundos la larga y ocho la corta, sin huecos ni saltos atrás', () {
    for (final (m, s, n) in [(a.montaje(), 20.0, 6), (a.montaje(corta: true, de: a.dia - 7), 8.0, 2)]) {
      expect(m.first.de, 0);
      expect(m.last.al, closeTo(s, 1e-9));
      expect(m.where((c) => c.escena != null).length, lessThanOrEqualTo(n));
      for (var k = 1; k < m.length; k++) {
        expect(m[k].de, closeTo(m[k - 1].al, 1e-9));
        expect(m[k].al - m[k].de, greaterThan(.35));
        expect(m[k].dia1, greaterThanOrEqualTo(m[k].dia0));
        expect(m[k].dia0, m[k - 1].dia1);
      }
    }
  });

  test('empieza en el claro vacío y acaba en la aldea de ahora', () {
    final p = Plato(a, a.montaje())..pon(0);
    expect([for (final c in p.a.casas) if (c.hecha) c.que], anyOf(isEmpty, [Edificio.hoguera]));
    expect(p.a.gente.length, lessThan(a.gente.length));
    var antes = 0;
    for (var t = 0.0; t < p.dura; t += .1) {
      p.pon(t);
      expect(p.diaEn(t), greaterThanOrEqualTo(antes));
      antes = p.diaEn(t).floor();
      final (_, ancho, hora) = p.camara(t);
      expect(ancho, inInclusiveRange(8, 50));
      expect(hora, inInclusiveRange(6, 22));
    }
    p.pon(p.dura);
    Set<Object> casas(Aldea x) => {for (final c in x.casas) if (c.hecha) (c.parcela, c.que, c.nivel)};
    expect(casas(p.a), casas(a));
    expect(p.a.radio, a.radio);
    expect({for (final x in p.a.gente) x.id}, {for (final x in a.todos) x.id});
    expect(p.a.tumbas.length, a.tumbas.length);
  });

  test('mirarla no cambia nada de la partida', () {
    final x = Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>), antes = foto(x), p = Plato(x, x.montaje());
    for (var t = 0.0; t < p.dura; t += .5) {
      p.pon(t);
    }
    expect(foto(x), antes);
  });

  test('se guarda, y una partida de antes empieza a apuntar hoy', () {
    final j = jsonDecode(foto(a)) as Map<String, dynamic>, b = Aldea.deJson(j);
    expect(jsonEncode(b.rollo.aJson()), jsonEncode(a.rollo.aJson()));
    expect(jsonEncode(a.rollo.aJson()).length, lessThan(6000));
    final vieja = Aldea.deJson(jsonDecode(File('test/datos/aldea_v6.json').readAsStringSync()) as Map<String, dynamic>);
    expect(vieja.hayPelicula, isFalse);
    hasta(vieja, vieja.dia + 9);
    if (vieja.hayPelicula) {
      final p = Plato(vieja, vieja.montaje())..pon(0);
      expect(p.a.casas.where((c) => c.hecha), isNotEmpty, reason: 'lo que ya estaba en pie se ve desde el principio');
    }
  });

  test('lo que recuerdan es cosa tuya', () {
    for (final (p, r) in a.quienesRecuerdan()) {
      expect(p.recuerdos.any((x) => x.texto.toLowerCase() == r.toLowerCase()), isTrue);
      expect(r, contains('ste'));
    }
    final p = a.gente.first..recuerdos = [Recuerdo(3, 'Perdió a Ana', apoyo: -9), Recuerdo(4, 'Está triste desde este día', apoyo: -20), Recuerdo(5, 'Le encerraste', apoyo: -8)];
    expect(a.deTi(p)!.texto, 'Le encerraste');
  });

  testWidgets('se ve, se para, se salta, y el cartel sale como imagen', (t) async {
    await pon(t, (m) => MaterialApp(home: Builder(builder: (x) => Center(child: TextButton(onPressed: () => Navigator.push(x, MaterialPageRoute<void>(builder: (_) => AldeaCine(a: a))), child: const Text('ver'))))));
    await t.tap(find.text('ver'));
    for (var k = 0; k < 8; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(clave('cine_dia'), findsOneWidget);
    expect(find.text('Todo empezó en este claro.'), findsOneWidget);
    await t.tap(clave('cine'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 5));
    expect(find.text('Todo empezó en este claro.'), findsOneWidget, reason: 'en pausa no avanza');
    await t.tap(clave('cine'));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(clave('cine_salta'));
    await t.pumpAndSettle();
    expect(clave('cartel'), findsOneWidget);
    expect((t.widget(clave('codigo')) as Text).data, a.codigo);
    // La imagen, a 1080 de ancho.
    final r = t.renderObject<RenderRepaintBoundary>(find.ancestor(of: clave('cartel'), matching: find.byType(RepaintBoundary)).first);
    await t.runAsync(() async {
      final i = await r.toImage(pixelRatio: 1080 / r.size.width);
      expect(i.width, 1080);
      expect(i.height, greaterThan(1080));
      i.dispose();
    });
    await t.tap(clave('cine_sigue'));
    await t.pumpAndSettle();
    expect(find.text('ver'), findsOneWidget);
  });

  testWidgets('con un código se juega ese valle y no otro', (t) async {
    await pon(t, (m) => MaterialApp(home: AldeaPantalla(memoria: m)));
    await toca(t, 'aldea_codigo');
    await t.enterText(clave('escribe_codigo'), 'AAA-AAAA');
    await t.pumpAndSettle();
    expect(find.textContaining('no existe'), findsOneWidget);
    await t.enterText(clave('escribe_codigo'), codigoDe(424242, Invierno.cruel));
    await t.pumpAndSettle();
    await toca(t, 'juega_codigo');
    expect(find.textContaining('El invierno del código'), findsOneWidget);
    await toca(t, 'gobierno_democracia');
    final j = t.widget<AldeaJuego>(find.byType(AldeaJuego));
    expect((j.semilla, j.aldea.semilla, j.aldea.invierno), (424242, 424242, Invierno.cruel));
  });
}
