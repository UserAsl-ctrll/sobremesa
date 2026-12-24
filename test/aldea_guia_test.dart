/// La guía «Ahora», el cerebro de la gente, las hordas que aprenden y el valle.
library;

import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

/// Juega pulsando solo el botón, como quien no ha leído nada.
Aldea _soloElBoton(int semilla, {int dias = 42, void Function(Paso)? mira}) {
  final a = Aldea(semilla: semilla, invierno: Invierno.suave);
  while (a.final_ == null && a.dia < dias) {
    if (a.asuntos.isNotEmpty) {
      a.responde(a.prudente(a.asuntos.first));
      continue;
    }
    if (a.paso % 6 == 0) {
      if (a.ahora case final p?) {
        mira?.call(p);
        a.hazPaso(p);
      }
    }
    a.tic();
  }
  return a;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Ahora', () {
    test('quien solo pulsa el botón llega a la primavera', () {
      // Llega el 91 % (medido con 96 partidas): se pide una proporción, que una mala horda le toca a cualquiera.
      final l = [for (var s = 1; s <= 12; s++) _soloElBoton(s)].where((a) => a.final_ == null);
      expect(l.length, greaterThanOrEqualTo(9));
      for (final a in l) {
        expect(a.gente.length, greaterThan(10));
      }
    });

    test('cada paso se dice en una frase corta, y no se repite el mismo día', () {
      final hechos = <String>{};
      Aldea? a;
      a = _soloElBoton(5, dias: 20, mira: (p) {
        expect(p.texto.length, lessThan(70), reason: p.texto);
        expect(p.boton.length, lessThan(30), reason: p.boton);
        hechos.add(p.id);
      });
      expect(hechos.length, greaterThan(5), reason: '$hechos');
      while (a.ahora != null) {
        final p = a.ahora!;
        a.luego(p);
        expect(a.ahora?.id, isNot(p.id));
      }
      expect(a.esperando, isNotEmpty);
    });

    test('con la aldea vacía no se rompe', () => expect((Aldea(semilla: 1)..gente.clear()).ahora, isNull));
  });

  group('Cerebro', () {
    /// El día 9, a la primera hora de la tarde en la que hay bastante gente haciendo lo que quiere.
    Aldea dia9() {
      final a = Aldea(semilla: 4, invierno: Invierno.suave);
      hasta(a, 9);
      while (a.asuntos.isNotEmpty || a.hora < 14 || a.gente.where(a.puedeEducar).length < 4) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      return a;
    }

    test('cada cual decide por su cuenta y sabe decir por qué', () {
      final a = dia9(), l = a.adultos.where((p) => a.piensa(p) != null).toList();
      expect(l.length, greaterThan(2));
      expect({for (final p in a.adultos) p.seso?.idea}.length, greaterThan(2));
      expect({for (final p in l) p.seso!.idea}.length, greaterThan(1));
      expect(a.piensa(l.first), contains(': '));
    });

    test('lo que se alaba apetece más, lo que se riñe, menos, y quien mira toma nota', () {
      for (final bien in [true, false]) {
        final a = dia9(), p = a.gente.firstWhere(a.puedeEducar), i = p.seso!.idea!, x = p.seso!.sintio, antes = p.seso!.espera(i, x);
        final q = a.adultos.firstWhere((q) => q != p && q.hace != Hace.duerme)
          ..carino = 20
          ..sitio = p.sitio;
        final deQ = a.sesoDe(q).espera(i, x);
        expect(a.educa(p, bien: bien), isNotEmpty);
        expect(p.seso!.espera(i, x), bien ? greaterThan(antes) : lessThan(antes));
        expect(q.seso!.espera(i, x), bien ? greaterThan(deQ) : lessThan(deQ));
        expect(a.puedeEducar(p), isFalse, reason: 'una vez al día');
      }
    });

    test('la voz se gasta', () {
      final a = dia9();
      var n = 0;
      for (final p in [...a.gente]) {
        if (a.educa(p, bien: true).isNotEmpty) n++;
      }
      expect(n, 3);
    });

    test('ocupa poco y se guarda: 70 pesos por persona', () {
      final a = dia9(), p = a.adultos.firstWhere((p) => p.seso?.idea != null), b = Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>), q = b.persona(p.id)!;
      expect(jsonEncode(p.seso!.aJson()).length, lessThan(160));
      expect(q.seso!.idea, p.seso!.idea);
      for (var k = 0; k < p.seso!.w.length; k++) {
        expect(q.seso!.w[k], closeTo(p.seso!.w[k], .021));
      }
    });

    test('quien nace se parece a sus padres', () {
      final a = dia9(), p = a.adultos.first, hijo = a.adultos.last..padres = [p.id];
      a.sesoDe(p).w.fillRange(0, 70, 2);
      hijo.seso = null;
      expect(a.sesoDe(hijo).w.reduce((x, y) => x + y) / 70, greaterThan(1));
    });
  });

  group('Hordas', () {
    test('se ven venir desde mediodía, vuelven por donde les fue bien y las estacas frenan', () {
      final a = Aldea(semilla: 2, invierno: Invierno.suave)..marcas['mella2'] = 90;
      hasta(a, 7);
      while (a.hordaCerca == null) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      expect(a.hora, lessThan(13));
      expect(a.estacas, isEmpty);
      a.madera = 200;
      expect(a.puedeBarricada, isTrue);
      a.barricada();
      expect(a.madera, 200 - Hordas.maderaBarricada);
      expect(a.estacas.length, 9);
      expect(a.puedeBarricada, isFalse);
      final veces = [0, 0, 0, 0];
      for (var s = 1; s < 60; s++) {
        final b = Aldea(semilla: s, invierno: Invierno.suave)
          ..marcas['mella2'] = 90
          ..paso = pasosPorDia * 6 + pasosPorHora * 3;
        while (b.hordaCerca == null && b.dia < 8) {
          b.asuntos.isEmpty ? b.tic() : b.responde(0);
        }
        if (b.hordaCerca != null) veces[b.marcas['lado']!]++;
      }
      expect(veces[2], greaterThan(veces[0] + veces[1] + veces[3]), reason: '$veces');
    });
  });

  group('Valle', () {
    test('todo está dentro, se puede tocar, y ninguna cosa tapa a otra', () {
      const s = Size(390, 844);
      final a = Aldea(semilla: 3), m = Mundo(a, 3);
      m
        ..escala = m.delValle(s)
        ..encuadra(s);
      expect(m.enValle, isTrue);
      final sitios = [for (var k = 0; k < a.lugares.length; k++) m.lugarEn(k), for (var k = 0; k < a.vecinas.length; k++) m.valle.vecina(k)];
      for (final (k, o) in sitios.indexed) {
        expect(valleTodo.deflate(4).contains(o), isTrue, reason: '$k $o');
        final t = m.enElValle(o);
        expect(t, k < a.lugares.length ? ('lugar', k) : ('vecina', k - a.lugares.length));
        for (final x in sitios.skip(k + 1)) {
          expect((x - o).distance, greaterThan(10), reason: '$o $x');
        }
      }
      expect(m.enElValle(deP(centro))!.$1, 'casa');
    });

    test('se vea por donde se vea, nunca se sale del dibujo', () {
      final m = Mundo(Aldea(semilla: 3), 3);
      for (final s in const [Size(320, 568), Size(390, 844), Size(820, 1180)]) {
        for (final e in [.01, 6.0, 20.0]) {
          for (final o in const [Offset(-9999, -9999), Offset(9999, 9999)]) {
            m
              ..escala = e
              ..vista = o
              ..encuadra(s);
            final a = m.alDibujo(Offset.zero, s), b = m.alDibujo(s.bottomRight(Offset.zero), s);
            expect(a.dx, greaterThanOrEqualTo(valleTodo.left - .01));
            expect(b.dx, lessThanOrEqualTo(valleTodo.right + .01));
            expect(a.dy, greaterThanOrEqualTo(valleTodo.top - .01));
            expect(b.dy, lessThanOrEqualTo(valleTodo.bottom + .01));
          }
        }
      }
    });
  });
}
