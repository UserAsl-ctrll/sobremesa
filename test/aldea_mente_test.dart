import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

/// Una aldea que ya ha vivido, sin nada pendiente.
Aldea vivida(int semilla, int dia, {Gobierno g = Gobierno.democracia, Invierno i = Invierno.suave}) {
  final a = Aldea(semilla: semilla, gobierno: g, invierno: i, fundada: true);
  hasta(a, dia);
  expect(a.final_, isNull, reason: 'la semilla $semilla no llega al día $dia');
  return a..asuntos.clear();
}

/// Busca una semilla que llegue viva a la primavera.
Aldea enPrimavera([int desde = 0]) {
  for (var s = desde;; s++) {
    final a = Aldea(semilla: s, invierno: Invierno.suave, fundada: true);
    while (a.final_ == null && !(a.asuntos.isNotEmpty && a.asuntos.first.tipo == 'primavera')) {
      if (a.asuntos.isNotEmpty) {
        a.responde(0);
      } else {
        if (a.paso % pasosPorDia == 0) {
          economia(a);
          if (a.puedeFiesta) a.fiesta();
        }
        a.tic();
      }
    }
    if (a.final_ == null) return a;
  }
}

void main() {
  test('lo que se vive cambia a la gente, siempre con un porqué, y nunca de golpe', () {
    var giros = 0, movidos = 0, gente = 0;
    for (var s = 0; s < 12; s++) {
      final a = Aldea(semilla: s, invierno: Invierno.suave, fundada: true);
      hasta(a, 38);
      for (final p in a.gente) {
        gente++;
        giros += p.giros.length;
        for (final (_, antes, ahora, por) in p.giros) {
          expect(antes, isNot(ahora));
          expect(por, isNotEmpty);
        }
        for (var k = 1; k < p.giros.length; k++) {
          expect(p.giros[k].$1 - p.giros[k - 1].$1, greaterThanOrEqualTo(8));
        }
        expect(p.rasgos.toSet().length, 2);
        if ([0, 1, 2].any((k) => a.movido(p, k).abs() > .08)) movidos++;
        for (var k = 0; k < 3; k++) {
          expect(a.eje(p, k), inInclusiveRange(0, 1));
        }
      }
    }
    expect(giros, greaterThan(gente ~/ 12));
    expect(movidos, greaterThan(gente ~/ 5));
  });

  test('sin mente, nadie cambia ni se propone nada: la diferencia sale de ahí', () {
    final a = Aldea(semilla: 4, invierno: Invierno.suave, fundada: true)..pensando = false;
    hasta(a, 30);
    expect(a.gente.every((p) => p.giros.isEmpty && p.afan == null && [0, 1, 2].every((k) => a.movido(p, k) == 0)), isTrue);
    expect(a.arraigos.values.every((x) => x == 0), isTrue);
  });

  test('el mismo hecho se entiende de maneras distintas, y la noticia corre', () {
    var partidos = 0, corre = 0;
    // Parte a la aldea dos de cada tres veces (medido con 160 partidas): con cuarenta, la mitad es un suelo seguro.
    for (var s = 0; s < 40; s++) {
      final a = vivida(s, 8), p = a.adultos.first, h0 = a.hechos.length;
      a.sucede('perdon', quien: p, marcas: {'hambre'});
      final h = a.hechos.last, antes = h.lee.length;
      expect(a.hechos.length, greaterThanOrEqualTo(h0 > 9 ? 10 : h0 + 1));
      hasta(a, 11);
      if (a.final_ != null) continue;
      if (h.lee.length > antes) corre++;
      final r = a.reparto(h);
      expect(r.fold(0, (x, y) => x + y), a.adultos.where((q) => h.lee.containsKey(q.id)).length);
      if (r.take(3).where((n) => n > 1).length > 1) partidos++;
    }
    expect(partidos, greaterThan(20));
    expect(corre, greaterThan(25), reason: 'se lo cuentan junto al fuego');
  });

  test('dar tu versión convence a quien se fía de ti, y solo se puede una vez al día', () {
    // En varias aldeas: si ese día hay tormenta, en la plaza no hay nadie que escuche.
    int con(double carino, double fe, int semilla) {
      final a = vivida(semilla, 9);
      while (a.hora < 10) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      a.asuntos.clear();
      for (final p in a.adultos) {
        p
          ..carino = carino
          ..palabra.media = fe
          ..palabra.n = 5;
      }
      a.sucede('perdon', quien: a.adultos.first);
      final h = a.hechos.last;
      expect(a.versiones(h).every((k) => h.lectura(k).apoyo > 0), isTrue);
      final r = a.explica(h, a.versiones(h).first);
      expect(a.puedeExplicar(h), isFalse);
      return r.$1;
    }

    final cree = [for (var s = 0; s < 5; s++) con(80, 1, s) - con(-60, 0, s)];
    expect(cree.where((n) => n > 5).length, greaterThan(3), reason: '$cree');
  });

  test('todas las lecturas están completas y siempre hay una que te deja bien', () {
    for (final MapEntry(key: k, value: s) in sucesos.entries) {
      expect(s.lecturas.length, greaterThan(1), reason: k);
      for (final l in s.lecturas) {
        expect(l.dice, isNotEmpty);
        expect(l.dice.endsWith('.'), isFalse, reason: l.dice);
        expect('${l.dice}${l.recuerdo}${s.titulo}'.contains('—'), isFalse);
      }
      final h = Hecho(1, 1, k, 'Ana', 'Luis', {});
      expect('${h.titulo}${[for (var i = 0; i < s.lecturas.length; i++) h.dice(i)].join()}'.contains('%'), isFalse, reason: k);
    }
  });

  test('los propósitos nacen, avanzan y acaban; ayudar los acelera y se pueden frenar', () {
    final vistos = <Afan>{};
    var logros = 0;
    for (var s = 0; s < 10; s++) {
      final a = Aldea(semilla: s, invierno: Invierno.suave, fundada: true);
      for (var d = 4; d < 38 && a.final_ == null; d++) {
        hasta(a, d);
        vistos.addAll([for (final p in a.gente) if (p.afan case final x?) x.que]);
      }
      logros += a.logros.values.fold(0, (x, y) => x + y);
    }
    expect(vistos.length, greaterThan(5), reason: '$vistos');
    expect(logros, greaterThan(20));

    final a = vivida(3, 9), p = a.adultos.firstWhere((p) => p.oficio != null);
    p
      ..afan = Proposito(Afan.dominar, a.dia, 'Es lo que siempre quiso hacer')
      ..carino = 90;
    expect(a.sabesAfan(p), isTrue);
    a.apoyaAfan(p);
    expect(p.afan!.va, greaterThan(.3));
    p.palabra
      ..media = 1
      ..n = 9;
    p.afan = Proposito(Afan.irse, a.dia, 'Pasa hambre');
    expect(a.frenaAfan(p).$1, isTrue);
    expect(p.afan, isNull);
  });

  test('cada propósito puede llegar al final sin romper nada', () {
    for (final x in Afan.values) {
      final a = vivida(5, 9), p = a.adultos.firstWhere((p) => p.oficio != null && p.pareja < 0), l = [for (final q in a.adultos) if (q != p && q.pareja < 0) q];
      final antes = a.logros[x.name] ?? 0;
      p.trato[l[0].id] = x == Afan.vengar ? -80 : 70;
      l[0].trato[p.id] = x == Afan.vengar ? -80 : 70;
      l[0].trato[l[1].id] = l[1].trato[l[0].id] = -60;
      p
        ..apoyo = x.turbio ? 5 : 70
        ..afan = (Proposito(x, a.dia, 'Perdió a alguien', con: const {Afan.vengar, Afan.amar, Afan.ensenar, Afan.unir}.contains(x) ? l[0].id : -1, y: x == Afan.unir ? l[1].id : -1)..va = .99);
      for (final q in a.gente) {
        if (q != p) q.afan = null;
      }
      final d = a.dia;
      while (a.final_ == null && a.dia < d + 3 && (a.logros[x.name] ?? 0) == antes && p.afan != null) {
        if (x.turbio) p.apoyo = 5;
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      expect((a.logros[x.name] ?? 0) > antes || !a.gente.contains(p), isTrue, reason: x.name);
      expect(jsonDecode(foto(a)), isNotNull);
    }
  });

  test('una ley que se cumple se vuelve costumbre, y quitarla duele', () {
    final a = vivida(6, 36), l = Ley.raciones;
    expect(a.arraigo(l), greaterThan(50));
    expect(a.costumbre(l), isTrue);
    final otra = (a.ley(l) + 1) % l.opciones.length, favor = a.aFavor(l, otra).length;
    a.arraigos[l] = 0;
    expect(a.aFavor(l, otra).length, greaterThanOrEqualTo(favor));
    a.arraigos[l] = 90;
    a.marcas.remove('ley_${l.name}');
    a.cambiaGobierno(Gobierno.dictadura);
    a.marcas.remove('ley_${l.name}');
    a.propone(l, otra);
    expect(a.ley(l), otra);
    expect(a.arraigo(l), 0);
    expect(a.gente.any((p) => p.recuerdos.any((r) => r.texto.startsWith('Acabaste con una costumbre'))), isTrue);
  });

  test('pasan los años: la gente crece, las heridas se vuelven vida y llega otro invierno', () {
    final a = enPrimavera(), edades = {for (final p in a.gente) p.id: p.edad}, vida = a.gente.first;
    expect(a.asuntos.first.opciones.length, 3);
    // Puede coincidir con gente fuera, un ataque o una protesta: aquí no se prueba eso.
    if (a.frenaAnos != null) {
      a.expediciones.clear();
      a.zombis.clear();
      a.guerra = false;
      for (final p in a.gente) {
        p.rebelde = false;
      }
    }
    a.asuntos.clear();
    final caro = a.pruebaDe(2);
    expect(caro, isNotNull);
    a.pasanAnos();
    expect(a.ciclo, 2);
    expect(a.diaInv, 1);
    expect(a.verde, isFalse);
    expect(a.prueba, caro);
    for (final p in a.gente) {
      if (edades[p.id] case final e?) expect(p.edad, closeTo(e + anosEntre, .01));
      expect(p.recuerdos, isEmpty);
    }
    expect(vida.vida, isNotEmpty);
    expect(a.gente.length, inInclusiveRange(12, maxGente + 2));
    expect(a.anales.any((x) => x.$1 == 2), isTrue);
    expect(a.legado, isNotEmpty);
    final b = Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>);
    expect(foto(b), foto(a));
    hasta(b, b.dia + 6);
    expect(b.diaInv, greaterThan(5));
    // Las familias no se mezclan consigo mismas.
    for (final p in a.gente) {
      final q = a.persona(p.pareja);
      if (q == null) continue;
      expect(p.padres.contains(q.id) || q.padres.contains(p.id) || p.padres.any(q.padres.contains), isFalse);
    }
  });

  test('en el quinto invierno toca dejar paso, y dejar el mando es un buen final', () {
    final a = enPrimavera(3)..inicios = [0, 0, 0, 0, 0];
    expect(a.frenaAnos, isNotNull);
    a.retirate();
    expect(a.retirada, isTrue);
    expect(a.final_, contains('por tu propio pie'));
    expect(a.legado.join(), isNot(contains('%')));
  });

  test('una partida de la 0.23 se abre, y cada cual empieza a contar desde como es hoy', () {
    final a = Aldea.deJson(jsonDecode(File('test/datos/aldea_v6.json').readAsStringSync()) as Map<String, dynamic>);
    expect(a.ciclo, 1);
    expect(a.epoca, Epoca.refugio);
    expect(a.gente.every((p) => [0, 1, 2].every((k) => a.movido(p, k) == 0)), isTrue);
    final d = a.dia;
    hasta(a, d + 6);
    expect(a.dia, greaterThan(d));
    expect(jsonDecode(foto(a)), containsPair('v', 8));
  });
}
