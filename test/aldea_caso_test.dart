import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_reglas.dart';

/// Juega hasta que `ya` se cumpla, contestando siempre lo prudente. Nada, si se acaba antes.
Aldea? hasta(int semilla, bool Function(Aldea) ya, {Aldea? de}) {
  final a = de ?? Aldea(semilla: semilla, fundada: true, invierno: Invierno.suave);
  for (var k = 0; k < 144 * 34 && a.final_ == null; k++) {
    if (ya(a)) return a;
    if (a.oferta.isNotEmpty) {
      a.ningunaVentaja();
    } else if (a.asuntos.isNotEmpty) {
      a.responde(a.prudente(a.asuntos.first));
    } else {
      a.tic();
    }
  }
  return null;
}

/// Una partida con un caso recién abierto en la que, `luego`, se llega a lo que se quiere probar.
/// Si por el camino muere quien abrió, la verdad sale sola y ese caso no sirve.
T enAlguna<T>(T? Function(Aldea a) luego) {
  for (var s = 1; s < 60; s++) {
    final a = hasta(s, (a) => sale(a, 'puerta'));
    if (a == null) continue;
    if (luego(a) case final T x) return x;
  }
  throw StateError('ninguna partida llega');
}

bool sale(Aldea a, String tipo) => a.asuntos.firstOrNull?.tipo == tipo;

/// Una partida con un caso recién abierto.
Aldea conCaso([int desde = 1]) {
  for (var s = desde;; s++) {
    if (hasta(s, (a) => sale(a, 'puerta')) case final a?) return a;
  }
}

void oye(Aldea a) {
  a.miraPuerta();
  for (final p in a.caso!.pistas) {
    p.sabida = true;
  }
}

Aldea alJuicio(Aldea a) {
  a.responde(0);
  oye(a);
  a.reune();
  return hasta(0, (a) => sale(a, 'puerta_juicio'), de: a)!;
}

void main() {
  test('todos los casos tienen una sola respuesta, la puerta sola no basta y a quien miente no se le nota', () {
    var n = 0, acusa = 0;
    for (var s = 1; s <= 24; s++) {
      final a = hasta(s, (a) => sale(a, 'puerta'));
      if (a == null) continue;
      n++;
      final c = a.caso!, i = c.indice;
      expect(c.quienes.toSet().length, 4);
      expect(i, greaterThanOrEqualTo(0));
      expect(Caso.cruza(c.pistas), 1 << i, reason: 'semilla $s');
      expect(c.pistas.where((p) => p.tipo == 'huella').length, 2);
      expect(Caso.cruza(c.pistas.where((p) => p.tipo == 'huella')), isNot(1 << i));
      expect(c.pistas.every((p) => p.cabe != 1 << i), isTrue);
      expect({for (final p in c.pistas) p.texto}.length, c.pistas.length, reason: 'frases repetidas en $s');
      final suya = c.pistas.firstWhere((p) => p.de == c.culpa).tipo;
      if (suya == 'acusa') acusa++;
      if (suya == 'solo') expect(c.pistas.where((p) => p.tipo == 'solo').length, greaterThan(1), reason: 'se le nota en $s');
      // Solo miente quien abrió: las demás pistas dejan sitio a la verdad, y las del mentiroso también encajan con que mienta.
      for (final p in c.pistas) {
        expect(p.cabe >> i & 1, 1, reason: '${p.tipo} de $s');
      }
      // Las fichas dicen lo mismo que las huellas.
      for (final (j, id) in c.quienes.indexed) {
        expect(c.senas[j], a.senasDe(a.gente.firstWhere((p) => p.id == id)));
        expect(c.peleaban.contains(id), isFalse);
      }
      expect(a.descartes().length, 3);
    }
    expect(n, greaterThan(12));
    expect(acusa, inInclusiveRange(3, n - 2));
  });

  test('esa noche alguien anda hasta la puerta, y entran por ella', () {
    final a = hasta(1, (a) => a.puertaAbierta != null) ?? hasta(2, (a) => a.puertaAbierta != null) ?? hasta(3, (a) => a.puertaAbierta != null)!;
    final c = a.caso!;
    expect(a.gente.firstWhere((p) => p.id == c.culpa).sitio.a(a.puertaAbierta!), lessThan(3));
    expect(c.quienes, isEmpty);
    hasta(0, (a) => a.puertaAbierta == null, de: a);
    expect(a.puertaAbierta, isNull);
  });

  test('como mucho dos por invierno', () {
    var total = 0;
    for (var s = 30; s < 38; s++) {
      final a = Aldea(semilla: s, fundada: true, invierno: Invierno.suave);
      var n = 0;
      hasta(s, (a) {
        if (sale(a, 'puerta') && a.caso!.quienes.isNotEmpty && a.marcas['visto'] != a.dia) {
          a.marcas['visto'] = a.dia;
          n++;
        }
        return false;
      }, de: a);
      expect(n, lessThanOrEqualTo(2));
      total += n;
    }
    expect(total, greaterThan(4));
  });

  test('preguntar da lo que falta, y no gasta la charla del día', () {
    final a = conCaso()..responde(0);
    expect(a.ahora!.id, 'caso_mirar');
    expect(a.porOir, isEmpty);
    a.hazPaso(a.ahora!);
    expect(a.senalado, -1);
    var n = 0;
    while (a.ahora?.id.startsWith('caso_') ?? false) {
      final p = a.ahora!;
      if (p.quien < 0) break;
      final q = a.persona(p.quien)!, ch = a.conversa(q);
      expect(ch.tema.clave, 'puerta');
      a
        ..contesta(ch, ch.respuestas.first)
        ..luego(p);
      expect(a.debeHablar(q), isFalse);
      expect(q.charlado['charla'], isNot(a.dia));
      n++;
    }
    expect(n, greaterThanOrEqualTo(4));
    expect(a.senalado, a.caso!.indice);
    expect(a.ahora!.id, 'caso_reunir');
    a.hazPaso(a.ahora!);
    expect(a.citada, isTrue);
  });

  test('acertar cuenta por qué lo hizo; fallar deja huella y la verdad llega sola', () {
    final a = alJuicio(conCaso()), c = a.caso!;
    a.responde(c.indice);
    expect(a.asuntos.first.tipo, 'puerta_culpa');
    expect(a.asuntos.first.texto, contains('«'));
    a.responde(1);
    expect(a.caso, isNull);
    expect(a.gente.firstWhere((p) => p.id == c.culpa).preso, greaterThan(0));

    enAlguna((inicio) {
      final b = alJuicio(inicio), k = b.caso!, mal = (k.indice + 1) % 4, q = b.gente.firstWhere((p) => p.id == k.quienes[mal]), antes = q.carino;
      b.responde(mal);
      expect(q.carino, lessThan(antes));
      expect(b.asuntos.first.tipo, 'puerta_no');
      b.responde(0);
      if (hasta(0, (a) => sale(a, 'puerta_verdad'), de: b) == null) return null;
      expect(b.asuntos.first.quien, k.culpa);
      expect(b.asuntos.first.texto, contains(q.nombre));
      b.responde(0);
      expect(b.caso, isNull);
      return true;
    });
  });

  test('callarse deja que decidan los demás', () {
    final a = alJuicio(conCaso());
    a.responde(4);
    expect(a.asuntos.first.tipo, anyOf('puerta_no', 'puerta_culpa'));
  });

  test('si no se hace nada, el juicio llega solo', () {
    final dias = enAlguna((a) {
      final d = a.dia, c = a.caso;
      a.responde(0);
      hasta(0, (a) => a.caso != c || sale(a, 'puerta_juicio'), de: a);
      return a.caso == c ? a.dia - d : null;
    });
    expect(dias, 2);
  });

  test('se guarda y se sigue igual en cualquier momento', () {
    final a = conCaso()..responde(0);
    a.miraPuerta();
    a.tacha(a.caso!.quienes[1]);
    Aldea copia(Aldea x) => Aldea.deJson(jsonDecode(jsonEncode(x.aJson())) as Map<String, dynamic>);
    final b = copia(a);
    expect(jsonEncode(b.caso!.aJson()), jsonEncode(a.caso!.aJson()));
    expect(b.caso!.tachados, a.caso!.tachados);
    // Una partida de antes no trae caso.
    final j = jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>..remove('cp');
    expect(Aldea.deJson(j).caso, isNull);
  });
}
