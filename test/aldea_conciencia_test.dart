/// Memoria y conciencia: quien hace algo a la fuerza lo sabe, y quien lo hace porque quiere, no se lo inventa.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

Aldea _dia(int d, {int semilla = 5}) {
  final a = Aldea(semilla: semilla, invierno: Invierno.suave, fundada: true);
  hasta(a, d);
  a.asuntos.clear();
  return a;
}

Persona _libre(Aldea a) => a.adultos.firstWhere((p) => p.oficio != null && !p.enferma && p.preso == 0 && !p.es(Rasgo.leal));
Oficio _otro(Persona p) => Oficio.values.firstWhere((o) => o != p.prefiere && o != p.oficio);

/// Deja pasar noches. `cada` se hace al empezar cada día.
void _noches(Aldea a, int n, [void Function()? cada]) {
  final fin = a.dia + n;
  while (a.final_ == null && a.dia < fin) {
    if (a.asuntos.isNotEmpty) {
      a.asuntos.removeAt(0);
    } else {
      if (a.paso % pasosPorDia == 0) cada?.call();
      a.tic();
    }
  }
}

void main() {
  test('a quien le mandas se da cuenta, y al resto no', () {
    var saben = 0, van = 0, otros = 0, gente = 0;
    for (var s = 0; s < 12; s++) {
      final a = _dia(5, semilla: s), p = _libre(a), o = _otro(p);
      a.obliga(p, o);
      expect(p.recuerdos.last.texto, startsWith('Le mandaste a'));
      _noches(a, 9, () => economia(a));
      if (a.persona(p.id) == null) continue;
      van++;
      if (p.yugo >= 45) saben++;
      for (final q in a.adultos.where((q) => q != p && !q.fijo)) {
        gente++;
        if (q.yugo >= 45) otros++;
      }
    }
    expect(saben, greaterThan(van ~/ 2));
    expect(otros / gente, lessThan(.05));
  });

  test('quien sabe que le obligas rinde menos y lo dice con sus motivos', () {
    final a = _dia(5), p = _libre(a)..miedo = 0;
    a.obliga(p, _otro(p));
    p.yugo = 62;
    a.yo.sitio = const Punto(2, 2);
    expect(a.postura(p), Postura.finge);
    expect(a.postura(p).rinde, lessThan(1));
    expect(a.ataduras(p).first.$1, startsWith('Le mandas a'));
    expect(a.esconde(p), isFalse);
    p.miedo = 80;
    expect(a.esconde(p), isTrue, reason: 'con miedo, dice que sí a todo');
  });

  test('pedirlo no es mandarlo: puede decir que no, y si acepta no pesa', () {
    final a = _dia(5), p = _libre(a), o = _otro(p);
    p
      ..carino = -60
      ..palabra.media = 0
      ..palabra.n = 9;
    final antes = p.oficio;
    expect(a.proponle(p, o).$1, isFalse);
    expect(p.oficio, antes);
    expect(a.puedeProponerle(p), isFalse, reason: 'no se le puede insistir');
    p
      ..carino = 90
      ..palabra.media = 1;
    expect(a.proponle(p, o).$1, isTrue);
    expect(p.oficio, o);
    expect(a.ataduras(p).where((x) => x.$1.startsWith('Le mandas')), isEmpty);
  });

  test('dejarle elegir le quita el peso', () {
    final a = _dia(5), p = _libre(a);
    a.obliga(p, _otro(p));
    p.yugo = 60;
    expect(a.dejaElegir(p), isNotEmpty);
    expect(p.fijo, isFalse);
    expect(p.oficio, p.prefiere);
    expect(p.yugo, lessThan(30));
  });

  test('explicar solo convence si hace falta de verdad', () {
    final a = _dia(5), p = _libre(a)
      ..carino = 60
      ..palabra.media = 1;
    a.obliga(p, Oficio.cazador == p.prefiere ? Oficio.pescador : Oficio.cazador);
    a.comida = 500;
    p.yugo = 60;
    a.daMotivos(p);
    expect(p.acepta, lessThan(a.dia));
    a.comida = 0;
    a.daMotivos(p);
    expect(p.acepta, greaterThan(a.dia));
  });

  test('se planta, y las tres respuestas valen', () {
    for (var i = 0; i < 3; i++) {
      final a = _dia(5), p = _libre(a)..miedo = 0;
      a
        ..obliga(p, _otro(p))
        ..asuntos.clear();
      p
        ..yugo = 95
        ..sabe_ = a.dia - 5;
      expect(a.postura(p), Postura.planta);
      for (var k = 0; k < pasosPorDia * 2 && !a.asuntos.any((s) => s.tipo == 'planton'); k++) {
        a.asuntos.removeWhere((s) => s.tipo != 'planton');
        p
          ..yugo = 95
          ..miedo = 0;
        a.tic();
      }
      expect(a.asuntos.single.tipo, 'planton');
      expect(a.asuntos.single.quien, p.id);
      expect(a.responde(i), isNotEmpty);
    }
  });

  test('preguntar si lo hace porque quiere: la verdad, solo a quien no teme', () {
    final a = _dia(5), p = _libre(a)..miedo = 0;
    a.obliga(p, _otro(p));
    p.yugo = 60;
    final c = a.leePreguntas(p);
    expect(c.respuestas.length, greaterThan(1));
    expect(a.puedeSincerarse(p), isFalse);
    p
      ..miedo = 90
      ..charlado.clear();
    expect(a.leePreguntas(p).texto, contains('Lo que tú digas'));
  });

  test('saca conclusiones de lo que vive, y las suelta si la cosa cambia', () {
    final a = _dia(5), p = _libre(a)..firmes.clear();
    for (var k = 0; k < 3; k++) {
      a.recuerda(p, 'Le impusiste algo $k', apoyo: -14, animo: -8);
    }
    _noches(a, 4);
    expect(a.cree(p, Cree.obliga), isTrue);
    expect(a.conclusiones(p).firstWhere((x) => x.$1 == Cree.obliga).$2!.texto, startsWith('Le impusiste'));
  });

  test('se guarda y se abre igual, también una partida de antes', () {
    final a = _dia(12), p = _libre(a);
    a.obliga(p, _otro(p));
    p
      ..yugo = 51
      ..firmes.add(Cree.obliga);
    final j = jsonDecode(foto(a)) as Map<String, dynamic>, b = Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>), q = b.persona(p.id)!;
    expect((q.yugo, q.fijo, q.firmes.contains(Cree.obliga)), (51, true, true));
    expect(b.postura(q), a.postura(p));
    for (final x in (j['gente'] ?? j['g'] ?? const []) as List) {
      if (x is Map) x.remove('co');
    }
    expect(Aldea.deJson(j).gente.length, a.gente.length);
  });

  test('sin conciencia, nada de esto pasa', () {
    final a = _dia(5)..conciencia = false, p = _libre(a);
    a.obliga(p, _otro(p));
    _noches(a, 6);
    expect(p.yugo, 0);
    expect(a.postura(p), Postura.cumple);
  });
}
