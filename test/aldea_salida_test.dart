/// Irte tú de expedición: quién manda mientras tanto, las ruinas, las otras aldeas y la vuelta.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

/// Una aldea en el día 5, y tú de camino. Con `aldea`, a ver a una vecina; si no, a unas ruinas.
Aldea sale({int semilla = 7, int lugar = 1, int aldea = -1, int gente = 2, Gobierno g = Gobierno.democracia, double trato = 30, double riqueza = 60}) {
  final a = Aldea(semilla: semilla, gobierno: g, fundada: true);
  hasta(a, 5);
  while (a.asuntos.isNotEmpty) {
    a.responde(0);
  }
  a
    ..comida += 300
    ..madera += 200;
  if (aldea >= 0) {
    a.vecinas[aldea]
      ..conocida = true
      ..caida = false
      ..trato = trato
      ..riqueza = riqueza;
  }
  final v = aldea >= 0 || !a.lugares[lugar].sitio.agua ? Viaje.trineo : Viaje.barco;
  a
    ..inventos.add(Invento.redes)
    ..expediciones.clear();
  if (a.guerra || a.ataque || !a.enPie) {
    a
      ..zombis.clear()
      ..yo.caido = -1;
  }
  final van = a.disponibles.take(gente).toList();
  expect(a.pega(aldea >= 0 ? -1 : lugar, v, van, vas: true), isNull, reason: 'semilla $semilla, lugar $lugar');
  expect(a.manda(aldea >= 0 ? -1 : lugar, aldea, aldea >= 0 ? Mision.comerciar : Mision.buscar, v, van, vas: true), isTrue);
  return a;
}

/// Deja pasar el camino hasta llegar.
void llega(Aldea a) {
  for (var k = 0; k < 20000 && a.fuera && a.visita == null; k++) {
    a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
  }
  expect(a.visita, isNotNull);
}

/// Acaba la visita y vuelve a casa.
void vuelve(Aldea a) {
  for (var k = 0; k < 20000 && a.asuntos.where((x) => x.tipo == 'vuelta').isEmpty; k++) {
    if (a.asuntos.isNotEmpty) {
      a.responde(0);
    } else if (a.visita != null) {
      a.marchaos();
    } else {
      a.tic();
    }
  }
}

void main() {
  test('te vas, alguien se queda al mando y decide según es', () {
    final a = sale();
    expect(a.fuera, isTrue);
    expect(a.enPie, isFalse, reason: 'no puedes estar en dos sitios');
    final s = a.alMando!;
    expect(a.tuya!.gente.contains(s), isFalse);
    a.asuntos.add(Asunto('forasteros', 'Llaman a la puerta', '', const [('Sí', ''), ('Con cuarentena', ''), ('No', '')], dato: 2));
    // El asunto no te espera: lo contesta quien manda.
    a
      ..responde(1)
      ..tic();
    a.asuntos.clear();
    while (a.visita == null && a.ausencia!.hecho.isEmpty && a.fuera) {
      a.asuntos.where((x) => x.tipo == 'fogata').isNotEmpty ? a.responde(0) : a.tic();
    }
    llega(a);
    vuelve(a);
    expect(a.fuera, isFalse);
    expect(a.asuntos.first.tipo, 'vuelta');
    expect(a.asuntos.first.texto, contains(s.nombre));
    final antes = s.carino;
    a.responde(0);
    expect(s.carino, greaterThan(antes));
    expect(a.enPie, isTrue);
  });

  test('puedes ir sin compañía, y no puedes ir dos veces ni a saquear', () {
    final a = sale(gente: 0);
    expect(a.pega(2, Viaje.trineo, [], vas: true), 'Ya estás de viaje');
    llega(a);
    vuelve(a);
    a.responde(a.asuntos.first.opciones.length - 1);
    expect(a.manda(-1, 0, Mision.saquear, Viaje.trineo, a.disponibles.take(4).toList(), vas: true), isFalse);
  });

  test('en todos los sitios se llega andando a cada rincón y se acaba saliendo', () {
    for (var s = 0; s < 10; s++) {
      for (var i = 0; i < Aldea(semilla: s, gobierno: Gobierno.democracia, fundada: true).lugares.length; i++) {
        final a = sale(semilla: s, lugar: i);
        llega(a);
        final v = a.visita!..zombis.clear();
        expect(v.rincones.length, 6);
        for (final (k, r) in v.rincones.indexed) {
          for (final q in v.rincones.skip(k + 1)) {
            expect(q.sitio.a(r.sitio), greaterThan(q.radio + r.radio), reason: '${r.nombre} y ${q.nombre} se pisan');
          }
          expect(r.sitio.a(entrada), greaterThan(r.radio + 1.2));
          a.vaRincon(k);
          for (var n = 0; n < 150 && v.tareas[Visita.tuNumero] != k; n++) {
            v.zombis.clear();
            a.asuntos.clear();
            a.ticSitio();
          }
          expect(v.tareas[Visita.tuNumero], k, reason: '${a.lugares[i].sitio.name}: no se llega a ${r.nombre}');
        }
        for (var n = 0; n < 3000 && a.visita != null; n++) {
          a.asuntos.isNotEmpty ? a.responde(0) : a.ticSitio();
        }
        expect(a.visita, isNull, reason: 'de noche os vais aunque no toques nada');
      }
      if (s > 2) break;
    }
  });

  test('nunca mueres: si caes, te llevan a casa y despiertas otro día', () {
    for (final gente in [0, 2]) {
      final a = sale(lugar: 0, gente: gente);
      llega(a);
      a.yo.salud = 3;
      final v = a.visita!;
      a.tuya!.carga['comida'] = 20;
      for (var n = 0; n < 4000 && a.visita != null && a.asuntos.where((x) => x.tipo == 'sitio_caes').isEmpty; n++) {
        v.ruido = 100;
        for (final p in a.tuya!.gente) {
          p
            ..sitio = const Punto(1, 1)
            ..salud = 100;
        }
        a.asuntos.isNotEmpty ? a.responde(0) : a.ticSitio();
        if (a.asuntos.where((x) => x.tipo == 'sitio_cae').isNotEmpty) fail('el grupo estaba lejos');
      }
      expect(a.asuntos.first.tipo, 'sitio_caes');
      expect(a.tuya!.carga['comida'] ?? 0, gente == 0 ? 0 : lessThan(20.5));
      a.responde(0);
      expect(a.visita, isNull);
      vuelve(a);
      expect(a.enPie, isFalse, reason: 'vuelves malherido');
      expect(a.final_, isNull);
    }
  });

  test('todos los sucesos de las ruinas se contestan de todas las maneras', () {
    final vistos = <String>{};
    for (var s = 0; s < 40; s++) {
      final a = sale(semilla: s % 8, lugar: s % 7);
      llega(a);
      final v = a.visita!..zombis.clear();
      for (var k = 0; k < 6; k++) {
        v.rincones[k].falta = 0;
        a.mandaRincon(k);
        a.aqui(v.tareas.keys.first)?.sitio = v.rincones[k].sitio;
        a.ticSitio();
        while (a.asuntos.isNotEmpty && a.visita != null) {
          final x = a.asuntos.first, i = s ~/ 8 % x.opciones.length;
          vistos.add('${x.tipo} $i');
          expect(x.texto, isNot(contains('null')));
          a.responde(i);
        }
        if (a.visita == null) break;
        v
          ..zombis.clear()
          ..despiertos.clear();
        for (final p in a.tuya!.gente) {
          p.salud = 100;
        }
      }
      expect(a.tuya!.carga.values.every((n) => n >= 0), isTrue);
      vuelve(a);
      expect(a.gente.map((p) => p.id).toSet().length, a.gente.length, reason: 'nadie sale repetido');
    }
    for (final t in ['diario', 'puerta', 'trampa', 'cabra', 'vivos']) {
      expect(vistos.where((x) => x.startsWith('sitio_$t')).isNotEmpty, isTrue, reason: t);
    }
    expect(vistos.where((x) => x.startsWith('sitio_otros')).length, 3);
  });

  test('todos los temas de fuera tienen tres maneras de decirse y se puede contestar a todo', () {
    final dichos = <String>{};
    for (final g in Gobierno.values) {
      for (final (trato, riqueza) in const [(-40.0, 20.0), (40.0, 80.0), (10.0, 20.0)]) {
        final a = sale(g: g, aldea: 0, trato: trato, riqueza: riqueza);
        llega(a);
        final o = a.anfitriona!;
        expect(o.paisanos.length, 5);
        expect(o.paisanos.first.nombre, o.lider);
        for (final p in [...o.paisanos]) {
          for (final c in const [-40.0, 20.0, 60.0]) {
            p.carino = c;
            for (final t in temasAjenos) {
              o.riqueza = riqueza;
              if (t.menor != p.menor || t.urge(a, p) <= 0) continue;
              dichos.add(t.clave);
              expect(t.dice(a, p).length, 3, reason: t.clave);
              for (final x in t.dice(a, p)) {
                expect(x, isNot(contains('null')));
              }
              for (var i = 0; i < t.responde(a, p).length; i++) {
                if (!o.paisanos.contains(p)) break;
                expect(t.responde(a, p)[i].hace(), isNotEmpty);
              }
            }
          }
          if (o.paisanos.contains(p)) {
            p.charlado.clear();
            final c = a.conversa(p);
            expect(c.saludo, isNotEmpty);
            expect(a.contesta(c, c.respuestas.last), isNotEmpty);
            if (a.puedePreguntar(p)) expect(a.pregunta(p), isNotEmpty);
          }
        }
        expect(foto(a), isNot(contains('NaN')));
      }
    }
    expect(temasAjenos.map((t) => t.clave).toSet().difference(dichos).difference({'j_visita', 'j_fama', 'j_peque2'}), isEmpty);
  });

  test('todas las escenas valen con cualquier respuesta', () {
    for (final e in escenasAjenas) {
      for (var i = 0; i < e.opciones.length; i++) {
        final a = sale(aldea: 1, trato: 40, riqueza: e.clave == 'cola' ? 20 : 70);
        llega(a);
        final o = a.anfitriona!;
        expect(e.vale(a, o), isTrue, reason: e.clave);
        a.asuntos.add(Asunto('ajena_${e.clave}', e.titulo, e.texto(a, o), e.opciones, dato: 1));
        a.responde(i);
        expect(a.visita!.dicho.last.$2, isNotEmpty);
        expect(a.asuntos, isEmpty);
      }
    }
  });

  test('en una aldea se mira, se cambia, se aprende, se firma y se cena', () {
    final a = sale(aldea: 0, trato: 90);
    llega(a);
    final v = a.visita!..escena = true, o = a.anfitriona!, e = a.tuya!;
    e.carga
      ..clear()
      ..[o.compra] = 10;
    for (var k = 0; k < 4; k++) {
      a.vaRincon(k);
      for (var n = 0; n < 200 && !v.rincones[k].hecho; n++) {
        a.ticSitio();
      }
      expect(v.rincones[k].hecho, isTrue, reason: v.rincones[k].nombre);
    }
    final (doy, dan) = a.cambio(1);
    expect(doy, inInclusiveRange(1, 10));
    expect(dan, greaterThan(0));
    a
      ..regatea()
      ..cambia(1);
    expect(e.carga[o.vende], greaterThan(0));
    expect(e.carga.values.fold(0.0, (n, x) => n + x), lessThanOrEqualTo(e.cabe + .01), reason: 'nunca se cambia por más de lo que cabe');
    expect((e.carga[o.compra] ?? 0) < .5 || a.hueco < 1, isTrue, reason: 'si sobra género, es que no cabe nada más');
    final n = a.inventos.length;
    expect(a.puedeAprender, isTrue);
    a.aprende();
    expect(a.inventos.length, n + 1);
    expect(a.puedeAprender, isFalse, reason: 'solo una vez');
    a.propone_();
    final trato = o.trato, dia = e.vuelve;
    a.despedida();
    a.responde(0);
    expect(a.visita, isNull);
    expect(e.vuelve, dia + 1);
    expect(o.trato, greaterThanOrEqualTo(trato));
    vuelve(a);
    expect(a.fuera, isFalse);
  });

  test('si se llevan mal, primero hay que pasar la puerta', () {
    for (var i = 0; i < 3; i++) {
      final a = sale(aldea: 0, trato: -80);
      while (a.asuntos.where((x) => x.tipo == 'recelo').isEmpty) {
        a.vecinas[0].trato = -80;
        a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
      }
      expect(a.visita, isNull);
      a.responde(i);
      if (i == 1) expect(a.visita, isNotNull);
      if (i == 2) expect(a.visita, isNull);
      vuelve(a);
    }
  });

  test('alguien puede dejar su aldea para venirse, y se acuerda de ti la próxima vez', () {
    final a = sale(aldea: 0, trato: 50);
    llega(a);
    final o = a.anfitriona!, p = o.paisanos[1]..carino = 50, t = temasAjenos.firstWhere((t) => t.clave == 'j_irse');
    a.mejoraTechoParaPruebas();
    t.responde(a, p).first.hace();
    expect(o.paisanos.contains(p), isFalse);
    expect(a.tuya!.gente.contains(p), isTrue);
    o.paisanos.first.carino = 61;
    vuelve(a);
    expect(a.gente.contains(p), isTrue);
    expect(o.paisanos.first.carino, greaterThanOrEqualTo(61));
  });

  test('se guarda a mitad de camino y a mitad de visita', () {
    for (final a in [sale(), sale()..let(llega), sale(aldea: 0)..let(llega)]) {
      for (var k = 0; k < 40 && a.asuntos.isEmpty; k++) {
        a.visita != null ? a.ticSitio() : a.tic();
      }
      final b = Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>);
      expect(foto(b), foto(a));
      expect(b.fuera, isTrue);
      expect(b.visita == null, a.visita == null);
      vuelve(b);
      expect(b.fuera, isFalse);
    }
  });

  test('una partida de la 0.20 se abre y se puede salir', () {
    final a = Aldea.deJson(jsonDecode(File('test/datos/aldea_v5.json').readAsStringSync()) as Map<String, dynamic>);
    expect(a.fuera, isFalse);
    expect(a.expediciones.length, 2);
    hasta(a, 12);
    expect(a.gente, isNotEmpty);
    expect(jsonDecode(foto(a)), containsPair('v', 8));
  });
}

extension on Aldea {
  void let(void Function(Aldea) f) => f(this);

  /// Sitio de sobra, para que no digan que no caben.
  void mejoraTechoParaPruebas() {
    for (final p in [...gente.where((p) => p.oficio == null).skip(2)]) {
      gente.remove(p);
    }
  }
}
