import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_reglas.dart';

/// Avanza y responde lo prudente, sin tocar nada más.
void _hasta(Aldea a, int dia, {bool boton = false}) {
  while (a.final_ == null && a.dia < dia) {
    if (a.oferta.isNotEmpty) a.coge(a.oferta.first);
    if (a.asuntos.isNotEmpty) {
      a.responde(a.prudente(a.asuntos.first));
      continue;
    }
    if (boton && a.paso % 6 == 0) {
      if (a.ahora case final p? when p.haz != null) a.hazPaso(p);
    }
    a.tic();
  }
}

void main() {
  test('se empieza en un claro: tú, cuatro minions y nada en pie', () {
    for (var s = 1; s <= 30; s++) {
      final a = Aldea(semilla: s);
      expect((a.dia, a.hora), (1, 8.0));
      expect(a.fundando, isTrue);
      expect(a.gente, hasLength(4));
      expect(a.gente.every((p) => !p.menor), isTrue);
      expect(a.muro.every((t) => t.vida == 0), isTrue);
      expect(a.casas.where((c) => c.hecha), isEmpty);
      expect(a.todos, hasLength(18));
      expect(a.oferta, hasLength(3));
      expect(a.oferta.every((v) => v.deInicio), isTrue);
      expect(a.hitos.map((h) => h.id), ['fuego', 'reunirse', 'almacen', 'techo', 'muro']);
      expect(a.hitos.any((h) => h.hecho), isFalse);
    }
  });

  test('los perdidos: 5 o 6 grupos, cada familia junta y a mano', () {
    for (var s = 1; s <= 30; s++) {
      final a = Aldea(semilla: s);
      expect(a.perdidos.length, inInclusiveRange(5, 6), reason: 'semilla $s');
      for (final g in a.perdidos) {
        expect(g.sitio.a(centro), inInclusiveRange(9, 22), reason: 'semilla $s');
        expect(a.terreno.lago(g.sitio.x, g.sitio.y), greaterThan(1));
        expect(g.grito, isNotEmpty);
        for (final p in g.gente) {
          if (p.pareja >= 0) expect(g.gente.any((q) => q.id == p.pareja), isTrue);
          for (final m in p.padres) {
            expect(g.gente.any((q) => q.id == m), isTrue, reason: 'nadie se separa de los suyos');
          }
        }
      }
    }
  });

  test('mandar a buscar: va el más cercano, los trae y se cuenta quiénes son', () {
    final a = Aldea(semilla: 3), g = a.perdidos.first;
    expect(a.puedeBuscar(g), isTrue);
    final p = a.busca(g)!;
    expect(g.quien, p.id);
    expect(a.puedeBuscar(g), isFalse, reason: 'ya va alguien');
    while (a.perdidos.contains(g) && a.dia < 2) {
      a.tic();
    }
    expect(a.dia, 1);
    expect(g.gente.every(a.gente.contains), isTrue);
    expect(a.cronica.any((c) => c.$2.contains(g.gente.first.nombre) && c.$2.contains('un')), isTrue);
    var cerca = 99.0;
    for (var k = 0; k < 60; k++) {
      a.tic();
      cerca = min(cerca, g.gente.first.sitio.a(centro));
    }
    expect(cerca, lessThan(a.radio + 1), reason: 'vuelven a casa');
  });

  test('si llegas tú, también se unen, y te lo agradecen', () {
    final a = Aldea(semilla: 5), g = a.perdidos.last;
    a.yo.sitio = g.sitio;
    a.tic();
    expect(a.perdidos, isNot(contains(g)));
    expect(g.gente.first.recuerdos.any((r) => r.texto.contains('Saliste a buscarle')), isTrue);
  });

  test('si nadie los busca, llegan solos entre el día 3 y el 4, y con frío', () {
    for (final s in [1, 2, 3, 4]) {
      final a = Aldea(semilla: s);
      _hasta(a, 3);
      expect(a.perdidos, isNotEmpty);
      final g = a.perdidos.last;
      _hasta(a, 5);
      expect(a.perdidos, isEmpty);
      expect(g.gente.first.recuerdos.any((r) => r.apoyo < 0), isTrue);
    }
  });

  test('el fuego arde en una hora, y los árboles que estorban dan madera', () {
    final a = Aldea(semilla: 7);
    for (var k = 0; k < 8; k++) {
      a.tic();
    }
    expect(a.hay(Edificio.hoguera), isTrue);
    _hasta(a, 4, boton: true);
    expect(a.talados.values, contains(99999));
  });

  test('solo con el botón, la aldea queda fundada entre el 3 y el 6, sin que muera nadie', () {
    var bien = 0, muertes = 0;
    for (var s = 1; s <= 12; s++) {
      final a = Aldea(semilla: s);
      _hasta(a, 7, boton: true);
      muertes += a.muertos;
      _hasta(a, 9, boton: true);
      if (a.marcas['fundada'] case final d? when d >= 3 && d <= 6) bien++;
      expect(a.hitos.every((h) => h.hecho), isTrue);
    }
    expect(bien, greaterThanOrEqualTo(10));
    expect(muertes, lessThanOrEqualTo(1));
  });

  test('las primeras noches sale uno, y otra noche, dos', () {
    for (var s = 1; s <= 20; s++) {
      final a = Aldea(semilla: s, invierno: Invierno.duro);
      final vienen = <int, int>{};
      while (a.dia < 4) {
        if (a.asuntos.isNotEmpty) a.responde(a.prudente(a.asuntos.first));
        a.tic();
        if (a.prevista.isNotEmpty) vienen[a.dia] = a.prevista.fold(0, (n, e) => n + e.$2);
      }
      expect(vienen[1] ?? 0, lessThanOrEqualTo(1));
      expect((vienen[2] ?? 0) + (vienen[3] ?? 0), lessThanOrEqualTo(2));
    }
  });

  test('guardar a medio fundar y seguir lleva a la misma aldea', () {
    final a = Aldea(semilla: 11);
    a.busca(a.perdidos.first);
    for (var k = 0; k < 70; k++) {
      a.tic();
    }
    final b = Aldea.deJson(jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>);
    expect(jsonEncode(b.aJson()), jsonEncode(a.aJson()));
    expect(b.perdidos.length, a.perdidos.length);
    // Unas horas de margen: el techo se acaba hacia el paso 380 en una y hacia el 400 en la otra.
    for (var k = 0; k < 440; k++) {
      for (final x in [a, b]) {
        if (x.asuntos.isNotEmpty) x.responde(0);
        x.tic();
      }
    }
    // Lo guardado va redondeado, así que no salen dos partidas calcadas, pero sí la misma aldea.
    expect(b.dia, a.dia);
    expect({for (final p in b.todos) p.id}, {for (final p in a.todos) p.id});
    expect(b.perdidos.length, a.perdidos.length);
    expect([for (final h in b.hitos) h.hecho], [for (final h in a.hitos) h.hecho]);
  });

  test('con fundada: true no hay nada que fundar', () {
    final a = Aldea(semilla: 1, fundada: true);
    expect(a.fundando, isFalse);
    expect(a.gente, hasLength(18));
    expect(a.perdidos, isEmpty);
    expect(a.oferta, isEmpty);
    expect(a.hitos.every((h) => h.hecho), isTrue);
  });
}
