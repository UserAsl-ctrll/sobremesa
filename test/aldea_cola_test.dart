/// La mesa de obras: quien manda pone el orden, y el orden se cumple.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

/// Una aldea ya fundada, de mañana, con material de sobra y sin nada pedido.
Aldea lista({int semilla = 5, double madera = 200}) {
  final a = invierno(semilla, 9)
    ..madera = madera
    ..piedra = 60;
  while (a.asuntos.isNotEmpty) {
    a.responde(0);
  }
  return a..cola.clear();
}

void corre(Aldea a, bool Function() hasta, [int topes = 4000]) {
  for (var k = 0; k < topes && !hasta() && a.final_ == null; k++) {
    a.madera = 200;
    a.piedra = 60;
    a.asuntos.isNotEmpty ? a.responde(a.prudente(a.asuntos.first)) : a.tic();
    if (a.oferta.isNotEmpty) a.ningunaVentaja();
  }
}

(Proyecto, Proyecto) dos(Aldea a) {
  final l = [for (final (p, pega) in a.catalogo) if (pega == null && p.que != null && p.que != Edificio.tienda) p];
  return (l[0], l.firstWhere((p) => p.que != l[0].que));
}

void main() {
  test('se levanta en el orden pedido y en el solar elegido', () {
    final a = lista();
    final (p, q) = dos(a);
    final en = a.solares.last;
    a
      ..encola(q)
      ..pide(p, en: en);
    expect([for (final e in a.cola.take(2)) e.clave], [p.clave, q.clave]);
    expect(a.pedido, p.clave);
    corre(a, () => a.casas.any((c) => c.parcela == en));
    expect(a.casas.firstWhere((c) => c.parcela == en).que, p.que);
    corre(a, () => a.casas.any((c) => c.que == p.que && c.hecha) && a.casas.any((c) => c.que == q.que));
    expect(a.casas.any((c) => c.que == q.que), isTrue, reason: 'al acabar la primera, sigue con la segunda');
  });

  test('cambiar el orden para una obra a medias, y no pierde lo hecho', () {
    final a = lista();
    final (p, q) = dos(a);
    a.pide(p);
    corre(a, () => a.cola.any((e) => e.clave == p.clave && e.empezada) && a.casas.any((c) => c.enObra && c.avance > .1));
    final c = a.casas.firstWhere((c) => c.que == p.que && c.enObra), hecho = c.avance;
    a.pide(q);
    corre(a, () => a.casas.any((x) => x.que == q.que));
    expect(a.casas.any((x) => x.que == q.que), isTrue);
    expect(c.avance, greaterThanOrEqualTo(hecho));
    a.mueve(a.cola.indexWhere((e) => e.tajo == c.parcela), 0);
    corre(a, () => c.hecha);
    expect(c.hecha, isTrue);
  });

  test('sin material para lo primero, se hace lo que sí se puede', () {
    final a = lista()..piedra = 0;
    final caro = a.catalogo.where((x) => x.$2 == null && x.$1.piedra > 0).firstOrNull?.$1;
    final (p, _) = dos(a);
    if (caro == null || p.piedra > 0) return;
    a
      ..pide(caro)
      ..encola(p);
    for (var k = 0; k < 600 && !a.casas.any((c) => c.que == p.que); k++) {
      a
        ..madera = 200
        ..piedra = 0;
      a.asuntos.isNotEmpty ? a.responde(a.prudente(a.asuntos.first)) : a.tic();
    }
    expect(a.casas.any((c) => c.que == p.que), isTrue);
    expect(a.cola.any((e) => e.clave == caro.clave), isTrue, reason: 'lo caro sigue esperando');
  });

  test('lo empezado no se quita, y la cola tiene un tope', () {
    final a = lista();
    final (p, _) = dos(a);
    a.pide(p);
    corre(a, () => a.cola.any((e) => e.empezada));
    final n = a.cola.indexWhere((e) => e.empezada), clave = a.cola[n].clave;
    a.quita(n);
    expect(a.cola.any((e) => e.clave == clave && e.empezada), isTrue);
    for (final (q, pega) in a.catalogo) {
      if (pega == null) a.pide(q);
    }
    expect(a.cola.length, lessThanOrEqualTo(Cola.maximo));
    expect(a.cola.any((e) => e.clave == clave && e.empezada), isTrue);
  });

  test('todas las manos levantan antes que pocas', () {
    int tarda(int brio) {
      final a = lista();
    final (p, _) = dos(a);
      a
        ..ponManos(brio)
        ..pide(p);
      final de = a.paso;
      corre(a, () => a.casas.any((c) => c.que == p.que && c.hecha));
      return a.paso - de;
    }

    expect(tarda(2), lessThan(tarda(0)));
  });

  test('lo que no se puede dice por qué', () {
    final a = Aldea(semilla: 4);
    for (final (p, pega) in a.catalogo) {
      expect(p.nombre, isNotEmpty);
      if (pega != null) expect(pega.length, greaterThan(8), reason: p.nombre);
    }
    expect(a.catalogo.any((x) => x.$2 != null), isTrue);
  });

  test('la cola se guarda, y las partidas de antes también se abren', () {
    final a = lista();
    final (p, q) = dos(a);
    a
      ..encola(p, en: a.solares.first)
      ..encola(q)
      ..ponManos(2);
    final b = Aldea.deJson(a.aJson());
    expect([for (final e in b.cola) e.aJson()], [for (final e in a.cola) e.aJson()]);
    expect(b.brio, 2);
    final vieja = a.aJson()
      ..remove('cl')
      ..remove('tj')
      ..remove('mo')
      ..['pd'] = p.clave
      ..['so'] = a.solares.first;
    final c = Aldea.deJson(vieja);
    expect(c.pedido, p.clave);
    expect(c.brio, 1);
  });
}
