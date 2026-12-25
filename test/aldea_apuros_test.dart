import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_reglas.dart';

/// Una aldea que no se para: `dias` de juego. `atiende` se mira a cada hora.
Aldea sigue(int semilla, int dias, {void Function(Aldea)? atiende}) {
  final a = Aldea(semilla: semilla, fundada: true, invierno: Invierno.suave)
    ..ningunaVentaja()
    ..sinParar();
  while (a.dia < dias && a.final_ == null) {
    if (a.oferta.isNotEmpty) a.ningunaVentaja();
    a.asuntos.isNotEmpty ? a.responde(a.prudente(a.asuntos.first)) : a.tic();
    if (a.paso % 6 == 0) atiende?.call(a);
  }
  return a;
}

/// Una aldea con ese apuro delante, a media mañana.
(Aldea, Pendiente) con(String k, [int semilla = 3]) {
  final a = sigue(semilla, 8);
  while (a.hora < 9 || a.hora > 10 || a.ataque || a.asuntos.isNotEmpty) {
    a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
  }
  a
    ..comida = 200
    ..madera = 200
    ..pendientes.clear();
  final o = apuros[k]!, q = o.otro == null ? null : (a.adultos.last..animo = 50), s = o.donde(a, q)!;
  final x = Pendiente(900, k, a.paso, a.paso + o.horas * pasosPorHora, sitio: s, otro: q?.id ?? -1);
  a.pendientes.add(x);
  return (a, x);
}

void main() {
  test('un asunto no para la aldea: espera su plazo y luego decide otra persona', () {
    var esperaron = 0, solos = 0;
    for (var s = 0; s < 6; s++) {
      final a = sigue(s, 20, atiende: (a) {
        if (a.pendientes.any((x) => x.asunto != null)) esperaron++;
      });
      expect(a.asuntos, isEmpty);
      solos += a.cronica.where((c) => c.$2.contains('decide por ti')).length;
    }
    expect(esperaron, greaterThan(20));
    expect(solos, greaterThan(5));
  });

  test('contestar a tiempo vale lo mismo que antes, y quita el aviso', () {
    var n = 0;
    for (var s = 0; s < 4; s++) {
      sigue(s, 16, atiende: (a) {
        for (final x in [...a.pendientes]) {
          if (x.asunto == null) continue;
          expect(a.resuelve(x, 0), isA<String>());
          expect(a.pendientes, isNot(contains(x)));
          expect(a.resuelve(x, 0), '', reason: 'dos veces, no');
          n++;
        }
      });
    }
    expect(n, greaterThan(8));
  });

  for (final k in apuros.keys) {
    test('$k: se manda a alguien, va, trabaja y se cuenta', () {
      final (a, x) = con(k);
      final p = a.candidatos(x).first, antes = a.cronica.length;
      expect(a.candidatos(x).length, inInclusiveRange(1, 4));
      a.envia(x, p);
      expect(x.quien, p.id);
      expect(a.puedeAcudir(p), isFalse, reason: 'solo un recado cada vez');
      for (var n = 0; n < 200 && a.pendientes.contains(x); n++) {
        a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
      }
      expect(a.pendientes, isNot(contains(x)));
      expect(a.cronica.skip(antes).where((c) => c.$2.startsWith('${p.nombre} ')), isNotEmpty);
    });

    test('$k: si no va nadie, se acaba y pasa factura sin matar', () {
      final (a, x) = con(k);
      final vivos = a.gente.length;
      x.visto = true;
      final t = apuros[k]!.nada(a, a.persona(x.otro));
      expect(t, isNotEmpty);
      expect(a.gente.length, vivos);
      for (final p in a.candidatos(x)) {
        apuros[k]!.mal(a, p, a.persona(x.otro));
        expect(p.salud, greaterThan(0));
      }
    });
  }

  test('quien sabe lo hace mejor, y a quien le da miedo le cuesta', () {
    final (a, x) = con('ronda');
    final l = a.gente.where(a.puedeAcudir).toList(), p = l[0], q = l[1];
    p
      ..oficio = Oficio.guardia
      ..rasgos = [Rasgo.valiente];
    q
      ..oficio = Oficio.hogar
      ..rasgos = [Rasgo.miedoso];
    expect(a.cuadra(x, p) - a.cuadra(x, q), greaterThan(.4));
  });

  test('salen apuros, uno cada vez, y ninguno se queda colgado', () {
    final vistos = <String>{};
    for (var s = 0; s < 8; s++) {
      sigue(s, 30, atiende: (a) {
        final l = [for (final x in a.pendientes) if (x.asunto == null) x];
        expect(l.length, lessThan(2));
        for (final x in l) {
          vistos.add(x.clave);
          expect(a.paso - x.desde, lessThan(pasosPorDia * 3));
        }
      });
    }
    expect(vistos.length, greaterThan(7), reason: '$vistos');
  });

  test('se guarda a medias y sigue igual', () {
    final (a, x) = con('luz');
    a.envia(x, a.candidatos(x).first);
    final b = Aldea.deJson(jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>);
    expect(jsonEncode([for (final y in b.pendientes) y.aJson()]), jsonEncode([for (final y in a.pendientes) y.aJson()]));
    // Una partida de antes no trae pendientes.
    final j = jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>
      ..remove('al')
      ..remove('ua');
    expect(Aldea.deJson(j).pendientes, isEmpty);
  });
}
