import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_reglas.dart';

/// Juega `dias` y mira cada paso.
Aldea _vive(int semilla, int dias, void Function(Aldea) mira) {
  final a = Aldea(semilla: semilla, gobierno: Gobierno.democracia, fundada: true, invierno: Invierno.suave);
  while (a.dia <= dias && a.final_ == null) {
    if (a.asuntos.isNotEmpty) {
      a.responde(0);
      continue;
    }
    if (a.oferta.isNotEmpty) a.ningunaVentaja();
    a.tic();
    mira(a);
  }
  return a;
}

void main() {
  test('Un día a velocidad 1 dura más de dos minutos, y «Dejar pasar el rato» no se lo come', () {
    double dia(double v) => (pasosPorDia * 16.6 / 24 + pasosPorDia * 7.4 / 24 / prisaDeNoche) / v;
    expect(dia(ritmos[1]), inInclusiveRange(120, 180));
    expect(dia(ritmos[4]), inInclusiveRange(10, 20));
    expect(ritmos, orderedEquals([...ritmos]..sort()));
  });

  test('No sale todo el mundo a la vez, y se para a comer', () {
    final empieza = <int, Set<int>>{}, come = <int>{};
    final antes = <int, Hace>{};
    _vive(3, 4, (a) {
      for (final p in a.gente) {
        if (p.hace == Hace.trabaja && antes[p.id] != Hace.trabaja && a.hora < 11) (empieza[a.dia] ??= {}).add(a.paso);
        if (p.hace == Hace.almuerzo) come.add(p.id);
        expect(p.hace == Hace.almuerzo && p.oficio == Oficio.guardia, isFalse, reason: 'la guardia no deja su puesto para comer');
        antes[p.id] = p.hace;
      }
    });
    expect(empieza[2]!.length, greaterThan(3), reason: 'hay quien madruga y quien no');
    expect(come.length, greaterThan(5));
  });

  test('Lo que tiene entre manos siempre se puede decir, y lo que lleva va de 0 a 1', () {
    final frases = <String>{};
    _vive(5, 10, (a) {
      for (final p in a.gente) {
        final (t, x) = a.tarea(p);
        expect(t, isNotEmpty);
        expect(x ?? 0, inInclusiveRange(0, 1), reason: t);
        frases.add(t);
      }
    });
    expect(frases.length, greaterThan(15));
  });

  test('Entre un rato libre y otro no se salta', () {
    const ratos = {Hace.fuego, Hace.pasea, Hace.pica, Hace.ronda, Hace.cuida, Hace.corrillo, Hace.casa};
    final desde = <int, (Hace, int)>{};
    var cortos = 0, todos = 0;
    _vive(8, 8, (a) {
      for (final p in a.gente) {
        final d = desde[p.id];
        if (d != null && d.$1 == p.hace) continue;
        if (d != null && ratos.contains(d.$1) && ratos.contains(p.hace)) {
          todos++;
          if (a.paso - d.$2 < 3) cortos++;
        }
        desde[p.id] = (p.hace, a.paso);
      }
    });
    expect(todos, greaterThan(10));
    expect(cortos, 0);
  });
}
