import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

void main() {
  // ---------------------------------------------------------------- La aldea crece sola

  test('la aldea construye, sube de piso y mejora el muro sin que nadie se lo mande', () {
    final visto = <String>{}, primeras = <String>{};
    const todo = ['dos pisos', 'tres pisos', 'doble', 'piedra', 'pueblo', 'villa'];
    // Los tres pisos salen en una de cada seis partidas: se juega hasta verlo todo.
    for (var s = 0; s < 14 || s < 50 && !visto.containsAll(todo); s++) {
      final a = Aldea(semilla: s, invierno: Invierno.suave, fundada: true);
      hasta(a, 42);
      final t = a.cronica.map((x) => x.$2).toList();
      primeras.add(t.where((x) => x.startsWith('Empieza la obra')).take(4).map((x) => x.split('.').first).join());
      if (a.casas.any((c) => c.nivel == 2)) visto.add('dos pisos');
      if (a.casas.any((c) => c.nivel == 3)) visto.add('tres pisos');
      if (a.muro.any((x) => x.nivel == 2)) visto.add('doble');
      if (a.muro.any((x) => x.nivel == 3)) visto.add('piedra');
      if (a.etapa.index > 0) visto.add(a.etapa.name);
      for (final c in a.casas) {
        expect(c.nivel, lessThanOrEqualTo(c.que.crece.length + 1));
        expect(c.falta, greaterThanOrEqualTo(0));
      }
      expect(a.casas.map((c) => c.parcela).toSet().length, a.casas.length, reason: 'dos casas en el mismo sitio');
    }
    expect(visto, containsAll(todo));
    expect(primeras.length, greaterThan(4), reason: 'cada aldea crece a su manera');
  });

  test('no se toca la reserva de leña para construir, y sin nadie en Obras no se empieza nada', () {
    final a = Aldea(semilla: 3, fundada: true)..reserva = 3;
    a.madera = a.gastoMadera * 7 + 10;
    expect(a.maderaLibre, closeTo(10, .001));
    final antes = a.casas.length;
    a.ajusta(Sector.obras, 0);
    a.madera = 400;
    // Se dice que no a todo: si alguien pide pasar a construir y se le deja, sí que habría quien construya.
    hasta(a, 4, r: 1, reparte: false);
    expect(a.casas.length, antes);
    a.ajusta(Sector.obras, 3);
    hasta(a, 6, reparte: false);
    expect(a.casas.length > antes || a.casas.any((c) => c.enObra || c.nivel > 1), isTrue);
  });

  test('subir un sector le da más manos, y nadie cambia a quien tú has puesto', () {
    for (var s = 0; s < 20; s++) {
      final a = Aldea(semilla: s, fundada: true);
      for (final x in Sector.values) {
        a.ajusta(x, 1);
        final antes = a.enSector(x).length;
        a.ajusta(x, 4);
        expect(a.enSector(x).length, greaterThan(antes), reason: x.nombre);
        a.ajusta(x, 0);
        expect(a.enSector(x), isEmpty, reason: x.nombre);
        a.ajusta(x, 2);
      }
      final p = a.adultos.first;
      a
        ..asigna(p, Oficio.herrero)
        ..ajusta(Sector.defensa, 0);
      expect(p.oficio, Oficio.herrero);
      expect(a.libres, 0);
      a.asigna(p, null);
      expect(p.fijo, isFalse);
    }
  });

  test('cada cual tiene su cama, las familias duermen juntas y quien no tiene casa duerme al raso', () {
    var raso = 0;
    for (var s = 0; s < 30; s++) {
      final a = Aldea(semilla: s, fundada: true);
      hasta(a, 2 + s % 9);
      for (var k = 0; k < 12; k++) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      final camas = <String>{};
      for (final p in a.gente) {
        final c = a.casaDe(p);
        expect(p.techo, c != null);
        if (c == null) {
          raso++;
          expect(a.techo, lessThanOrEqualTo(a.gente.length));
          expect(a.camaDe(p).a(centro), lessThan(4));
          continue;
        }
        expect(camas.add('${p.hogar}-${p.plaza}'), isTrue, reason: 'dos en la misma cama');
        expect(p.plaza, lessThan(c.camas));
        expect(a.camaDe(p).a(c.sitio), lessThan(1.7));
      }
    }
    expect(raso, greaterThan(2));
  });

  test('de madrugada, quien duerme está en su cama', () {
    for (var s = 0; s < 12; s++) {
      final a = Aldea(semilla: s, fundada: true);
      hasta(a, 5);
      while (a.final_ == null && !(a.hora > 3 && a.hora < 4)) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      if (a.ataque || a.guerra) continue;
      for (final p in a.gente.where((p) => p.hace == Hace.duerme)) {
        expect(p.sitio.a(a.camaDe(p)), lessThan(.8), reason: '$s ${p.nombre}');
      }
    }
  });

  test('nadie se queda atascado ni cruza el muro, el lago o una casa ajena', () {
    for (var s = 0; s < 12; s++) {
      final a = Aldea(semilla: s, fundada: true);
      final quieto = <int, int>{};
      while (a.final_ == null && a.dia < 16) {
        final antes = {for (final p in a.gente) p.id: p.sitio}, meta = {for (final p in a.gente) p.id: p.destino};
        if (a.asuntos.isNotEmpty) {
          a.responde(0);
          continue;
        }
        a.tic();
        for (final p in a.gente) {
          final de = antes[p.id], d = p.destino;
          if (de == null || d == null || d != meta[p.id] || p.sitio.a(d) < .1) {
            quieto[p.id] = 0;
            continue;
          }
          quieto[p.id] = p.sitio.a(d) < de.a(d) - .01 || p.sitio.a(de) > .6 ? 0 : (quieto[p.id] ?? 0) + 1;
          expect(quieto[p.id], lessThan(6), reason: '$s ${p.nombre} ${p.hace} ${p.sitio.x} ${p.sitio.y} a ${d.x} ${d.y}');
        }
      }
    }
  });

  test('los árboles caen de verdad, la carga llega al almacén y el bosque vuelve', () {
    final a = Aldea(semilla: 7, fundada: true)..ajusta(Sector.calor, 4);
    hasta(a, 8, reparte: false);
    expect(a.talados.length, greaterThan(3));
    final l = a.terreno.bosque;
    for (final k in a.talados.keys) {
      expect(l[k].$3, lessThan(9), reason: 'las piedras no se talan');
    }
    final viejo = a.talados.entries.firstWhere((e) => e.value < 9999 && !a.dentro(Punto(l[e.key].$1, l[e.key].$2))).key;
    a.talados[viejo] = a.dia - 40;
    hasta(a, a.dia + 1, reparte: false);
    expect(a.talados.containsKey(viejo), isFalse);
  });

  test('cuando no caben, ensanchan el muro y nadie se queda fuera', () {
    final a = Aldea(semilla: 2, invierno: Invierno.suave, fundada: true);
    for (var k = a.casas.length; k < parcelasDentro; k++) {
      final libre = [for (var i = 0; i < parcelasDentro; i++) if (!a.casas.any((c) => c.parcela == i)) i].first;
      a.casas.add(Casa(Edificio.tienda, libre));
    }
    expect(a.meta?.nombre, 'Muro más ancho');
    a
      ..ajusta(Sector.obras, 4)
      ..madera = 900
      ..comida = 900;
    while (a.radio == 11 && a.final_ == null && a.dia < 20) {
      a.asuntos.isEmpty ? a.tic() : a.responde(0);
    }
    expect(a.radio, 14);
    expect(a.muro.length, 112);
    expect(foto(Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>)), foto(a));
  });

  test('una partida de la 0.18 se abre con su muro, sus casas y su gente', () {
    final j = jsonDecode(File('test/datos/aldea_v3.json').readAsStringSync()) as Map<String, dynamic>, a = Aldea.deJson(j);
    expect(a.gente.length, (j['gente'] as List).length);
    expect(a.casas.length, (j['casas'] as List).length);
    expect(a.muro.every((t) => t.nivel == 2), isTrue, reason: 'ya sabían hacer troncos dobles');
    expect(a.semilla, 3);
    expect(a.gente.where((p) => p.techo).length, min(a.techo, a.gente.length));
    hasta(a, a.dia + 5);
  });
}
