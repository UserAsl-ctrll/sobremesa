import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

void main() {
  test('empieza con dieciocho personas, familias y oficios', () {
    for (var s = 0; s < 30; s++) {
      final a = Aldea(semilla: s, fundada: true);
      expect(a.gente.length, 18);
      expect(a.gente.map((p) => p.nombre).toSet().length, 18, reason: 'nombres repetidos');
      expect(a.gente.where((p) => p.pareja >= 0).length, 8);
      for (final p in a.gente) {
        if (p.pareja >= 0) expect(a.persona(p.pareja)!.pareja, p.id);
        expect(p.rasgos.length, 2);
        if (p.menor) expect(p.oficio, isNull);
      }
      expect(a.hora, 8);
      expect(a.dia, 1);
    }
  });

  test('la misma semilla y las mismas decisiones dan la misma historia; otra semilla, otra', () {
    final a = Aldea(semilla: 5, fundada: true), b = Aldea(semilla: 5, fundada: true), c = Aldea(semilla: 6, fundada: true);
    for (final x in [a, b, c]) {
      hasta(x, 15);
    }
    expect(foto(a), foto(b));
    expect(a.cronica.map((x) => x.$2).join(), isNot(c.cronica.map((x) => x.$2).join()));
  });

  test('se guarda y se recupera en cualquier momento', () {
    for (var s = 0; s < 12; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], invierno: Invierno.values[s ~/ 3 % 3], fundada: true);
      for (final d in [3, 9, 20, 34]) {
        hasta(a, d, r: s % 3);
        final b = Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>);
        expect(foto(b), foto(a));
        hasta(b, d + 2);
      }
    }
    expect(() => Aldea.deJson({'v': 99}), throwsFormatException);
  });

  test('nada se sale de sus límites en ciento veinte inviernos', () {
    for (var s = 0; s < 120; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], invierno: Invierno.values[s ~/ 3 % 3], fundada: true);
      var antes = a.paso, ciclo = a.ciclo;
      while (a.final_ == null && a.dia < 45) {
        if (a.asuntos.isNotEmpty) {
          final o = a.asuntos.first.opciones;
          expect(o, isNotEmpty);
          a.responde(a.z.nextInt(o.length));
          if (a.ciclo != ciclo) {
            ciclo = a.ciclo;
            antes = a.paso;
          }
          continue;
        }
        if (a.paso % pasosPorDia == 0) {
          if (s % 3 > 0) economia(a, guardias: s % 6);
          if (s % 4 == 0) {
            a
              ..ajusta(Sector.values[a.z.nextInt(6)], a.z.nextInt(5))
              ..reserva = a.z.nextInt(reservas.length);
          }
          final l = Ley.values[a.z.nextInt(Ley.values.length)];
          if (a.puedeProponer(l) && a.rige(l)) a.propone(l, a.z.nextInt(l.opciones.length));
          if (a.facciones.isNotEmpty) {
            final f = a.facciones[a.z.nextInt(a.facciones.length)];
            [a.habla, a.nombra, a.prohibe, (Faccion _) {}][a.z.nextInt(4)](f);
          }
          if (a.z.nextInt(25) == 0) a.cambiaGobierno(Gobierno.values[a.z.nextInt(3)]);
          if (s % 5 == 0) a.cuentaDeVerdad();
        }
        a.tic();
        // Si han pasado los años, el reloj salta hasta la mañana siguiente.
        if (a.ciclo != ciclo) {
          ciclo = a.ciclo;
          expect(a.paso, inInclusiveRange(antes, antes + 2 * pasosPorDia));
          antes = a.paso;
          continue;
        }
        expect(a.paso, ++antes);
        if (a.paso % 24 != 0) continue;
        expect(a.comida, greaterThanOrEqualTo(0));
        expect(a.madera, greaterThanOrEqualTo(0));
        expect(a.hierro, greaterThanOrEqualTo(0));
        expect(a.piedra, greaterThanOrEqualTo(0));
        expect(a.medicina, greaterThanOrEqualTo(0));
        expect(a.facciones.map((f) => f.bando).toSet().length, a.facciones.length);
        expect(a.facciones.where((f) => f.consejera).length, lessThan(2));
        for (final f in a.facciones) {
          expect(f.trato, inInclusiveRange(-100, 100));
        }
        if (a.gobierno == Gobierno.comunismo) expect(a.ley(Ley.bienes), 0);
        expect(a.mentira.values.every((x) => x >= 0), isTrue);
        // También cuentan quienes están de viaje.
        final ids = a.todos.map((p) => p.id).toSet();
        expect(ids.length, a.todos.length);
        for (final p in a.gente) {
          for (final x in [p.salud, p.animo, p.apoyo, p.miedo, p.hambre]) {
            expect(x, inInclusiveRange(0, 100));
          }
          expect(p.pareja < 0 || ids.contains(p.pareja), isTrue);
          expect(p.trato.keys.where((k) => !ids.contains(k)), isEmpty);
          expect(p.recuerdos.length, lessThanOrEqualTo(14));
          expect(p.sitio.x, inInclusiveRange(-1, lado + 1));
          expect(p.sitio.y, inInclusiveRange(-1, lado + 1));
        }
      }
    }
  });

  test('las razones que se enseñan son las que mandan en el apoyo', () {
    final a = Aldea(semilla: 2, fundada: true);
    final p = a.adultos.first, antes = a.razonesApoyo(p).fold(0.0, (n, x) => n + x.$2);
    a.recuerda(p, 'Una prueba', apoyo: -20);
    final l = a.razonesApoyo(p);
    expect(l.any((x) => x.$1 == 'Una prueba' && x.$2 == -20), isTrue);
    // Lo que recuerda pesa por sí mismo, y además te aprecia menos.
    expect(l.fold(0.0, (n, x) => n + x.$2), inInclusiveRange(antes - 24, antes - 20));
  });

  test('los recuerdos se apagan, y más despacio en quien no olvida', () {
    final r = Recuerdo(1, 'x', apoyo: 10);
    expect(r.queda(1, false), 1);
    expect(r.queda(10, false), closeTo(.5, .001));
    expect(r.queda(10, true), greaterThan(.8));
  });

  test('en democracia la asamblea decide; en dictadura, no', () {
    var pierde = 0, gana = 0;
    for (var s = 0; s < 20; s++) {
      final a = Aldea(semilla: s, fundada: true), n = a.aFavor(Ley.jornada, 2).length, r = a.propone(Ley.jornada, 2)!;
      expect(r.$1, n);
      expect(r.$1 + r.$2, a.votan);
      expect(a.ley(Ley.jornada), r.$1 > r.$2 ? 2 : 1);
      r.$1 > r.$2 ? gana++ : pierde++;
      final b = Aldea(semilla: s, gobierno: Gobierno.dictadura, fundada: true);
      expect(b.propone(Ley.jornada, 2), isNull);
      expect(b.ley(Ley.jornada), 2);
    }
    expect(pierde, greaterThan(gana), reason: 'casi nadie vota por trabajar trece horas');
  });

  test('en dictadura el apoyo que se ve incluye el miedo, salvo con informantes', () {
    final a = Aldea(semilla: 4, gobierno: Gobierno.dictadura, fundada: true);
    for (final p in a.gente) {
      p
        ..miedo = 60
        ..apoyo = 30;
    }
    expect(a.apoyo, greaterThan(a.apoyoReal + 20));
    a.leyes[Ley.informantes] = 1;
    expect(a.apoyo, a.apoyoReal);
  });

  test('gana quien sale en las urnas, y perder acaba el mandato o rompe la democracia', () {
    for (final r in [0, 1]) {
      final a = Aldea(semilla: 8, fundada: true);
      hasta(a, cadaEleccion);
      while (a.asuntos.isEmpty || a.asuntos.first.tipo != 'eleccion') {
        for (final p in a.gente) {
          p.apoyo = 5;
        }
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      expect(a.asuntos.first.dato, 0);
      a.responde(r);
      expect(a.final_, r == 0 ? isNotNull : isNull);
      if (r == 1) expect(a.gobierno, Gobierno.dictadura);
    }
  });

  test('solo se descubre lo que ya es posible', () {
    for (var s = 0; s < 10; s++) {
      final a = Aldea(semilla: s, fundada: true), vistos = <Invento>[];
      while (a.final_ == null && a.dia < 40) {
        if (a.asuntos.isNotEmpty) a.responde(0);
        if (a.paso % 144 == 0) economia(a, guardias: 5);
        a.saber += .02;
        a.tic();
        for (final i in a.inventos) {
          if (vistos.contains(i)) continue;
          expect(i.tras.every(vistos.contains), isTrue);
          vistos.add(i);
        }
      }
      if (a.dia >= 20) expect(vistos.length, greaterThan(3));
    }
  });

  test('hay de todo: levantamientos, guerras, bodas, nacimientos, plagas y primaveras', () {
    final visto = <String>{};
    for (var s = 0; s < 60; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], fundada: true);
      if (s % 4 == 1) a.leyes[Ley.jornada] = 2;
      hasta(a, 42, r: s % 4);
      final t = a.cronica.map((x) => x.$2).join('\n');
      for (final k in ['guerra dentro', 'son pareja', 'Nace ', 'descubre', 'horda', 'primavera', 'agujero', 'ya no es', 'protesta', 'te echa', 'se organizan', 'Plan cumplido', 'ventisca', 'Ratas', 'congreso']) {
        if (t.contains(k)) visto.add(k);
      }
    }
    expect(visto.length, greaterThanOrEqualTo(14), reason: '$visto');
  });

  /// Una aldea con una facción ya montada.
  (Aldea, Faccion) con(Bando b, {Gobierno g = Gobierno.democracia}) {
    final a = Aldea(semilla: 3, gobierno: g, fundada: true, invierno: Invierno.suave), l = a.adultos.take(4).toList();
    for (final p in l) {
      p.bando = b;
    }
    a.facciones = [Faccion(b, l.first.id, 1)];
    return (a, a.facciones.first);
  }

  test('las facciones nacen solas, de gente que piensa parecido', () {
    var n = 0;
    for (var s = 0; s < 15; s++) {
      final a = Aldea(semilla: s, fundada: true, invierno: Invierno.suave);
      hasta(a, 9);
      for (final f in a.facciones) {
        final l = a.miembros(f.bando);
        expect(l.length, greaterThan(1));
        expect(a.jefe(f), isNotNull);
        n++;
      }
    }
    expect(n, greaterThan(10));
  });

  test('una promesa cumplida une, y una rota se paga', () {
    for (final cumple in [true, false]) {
      final (a, f) = con(Bando.libres);
      for (final p in a.miembros(Bando.libres)) {
        p
          ..libertad = .95
          ..orden = .1;
      }
      final l = a.desea(Bando.libres)!, p = a.jefe(f)!;
      f
        ..promesa = l.$1.index * 10 + l.$2
        ..plazo = 4;
      if (cumple) a.leyes[l.$1] = l.$2;
      hasta(a, 6);
      expect(p.recuerdos.any((r) => r.texto == (cumple ? 'Cumpliste lo que prometiste' : 'Rompiste tu promesa')), isTrue);
    }
  });

  test('solo hay un asiento a tu lado, y la facción contraria se enfada', () {
    final (a, f) = con(Bando.libres);
    final otra = a.adultos.where((p) => p.bando == null).first..bando = Bando.firmes, g = Faccion(Bando.firmes, otra.id, 1);
    a.facciones.add(g);
    a.nombra(f);
    expect(f.consejera, isTrue);
    expect(g.trato, lessThan(0));
    a.nombra(g);
    expect(g.consejera, isFalse, reason: 'hay que esperar seis días');
  });

  test('una facción prohibida se esconde, pero no desaparece', () {
    final (a, f) = con(Bando.iguales, g: Gobierno.dictadura);
    a.prohibe(f);
    expect(a.miembros(Bando.iguales), hasLength(4));
    expect(f.secreta, isTrue);
    expect(f.trato, lessThan(-30));
  });

  test('en comunismo vota un consejo de oficios y los bienes no se discuten', () {
    final a = Aldea(semilla: 4, gobierno: Gobierno.comunismo, fundada: true);
    expect(a.electores.map((p) => p.oficio).toSet().length, a.electores.length);
    final r = a.propone(Ley.jornada, 2)!;
    expect(r.$1 + r.$2, a.electores.length);
    expect(a.propone(Ley.bienes, 1), isNull);
    expect(a.ley(Ley.bienes), 0);
    expect(a.puedeProponer(Ley.bienes), isFalse);
  });

  test('con miedo se miente en las cuentas, y contar el almacén lo destapa', () {
    var mienten = 0;
    for (var s = 0; s < 12; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.comunismo, fundada: true)..plan = Plan('comida', 9999, 3, true);
      while (a.plan != null && a.final_ == null) {
        for (final p in a.gente) {
          p.miedo = 90;
        }
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      if (a.mentira.isEmpty) continue;
      mienten++;
      expect(a.comidaVista, greaterThan(a.comida + 1000));
      expect(a.cuentaDeVerdad(), contains('Faltan'));
      expect(a.comidaVista, a.comida);
    }
    expect(mienten, greaterThan(8));
  });

  test('perder el congreso acaba el mandato o llena el calabozo', () {
    for (final r in [0, 1]) {
      final a = Aldea(semilla: 8, gobierno: Gobierno.comunismo, fundada: true);
      while (a.asuntos.isEmpty || a.asuntos.first.tipo != 'congreso') {
        for (final p in a.gente) {
          p
            ..apoyo = 34
            ..miedo = 0;
        }
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      expect(a.asuntos.first.dato, 0);
      a.responde(r);
      expect(a.final_, r == 0 ? isNotNull : isNull);
      if (r == 1) expect(a.gente.where((p) => p.preso > 0), isNotEmpty);
    }
  });

  test('una partida guardada con la versión anterior se puede seguir', () {
    final a = Aldea(semilla: 5, fundada: true);
    hasta(a, 6);
    final j = jsonDecode(foto(a)) as Map<String, dynamic>..['v'] = 1;
    for (final x in ['inv_', 'fa', 'pl', 'me', 'md', 'ex']) {
      j.remove(x);
    }
    for (final p in j['gente'] as List) {
      (p as Map).removeWhere((x, _) => x == 'bd' || x == 'hg');
    }
    j['zombis'] = [for (final z in j['zombis'] as List) (z as List).sublist(0, 4)];
    final b = Aldea.deJson(j);
    expect(b.invierno, Invierno.suave);
    hasta(b, 9);
    expect(b.dia >= 9 || b.final_ != null, isTrue);
  });

  test('ningún texto lleva rayas ni huecos sin rellenar', () {
    for (var s = 0; s < 20; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], invierno: Invierno.values[s ~/ 3 % 3], fundada: true), l = <String>[];
      while (a.final_ == null && a.dia < 40) {
        for (final x in a.asuntos) {
          l.addAll([x.titulo, x.texto, for (final (p, q) in x.opciones) '$p $q']);
        }
        if (a.asuntos.isNotEmpty) a.responde(s % 3 % a.asuntos.first.opciones.length);
        if (a.paso % 144 == 0) economia(a);
        a.tic();
        l.addAll([a.esperando, if (a.ahora case final p?) '${p.texto} ${p.boton}']);
      }
      l.addAll(a.cronica.map((x) => x.$2));
      for (final t in l) {
        expect(t.contains('null') || t.contains('—') || t.contains('  ') || t.contains(' .'), isFalse, reason: t);
      }
    }
  });

  /// Una aldea con sitio y despensa para mandar gente fuera.
  Aldea lista(int semilla, [Gobierno g = Gobierno.democracia]) => Aldea(semilla: semilla, gobierno: g, fundada: true)
    ..ajusta(Sector.defensa, 3)
    ..comida = 300
    ..madera = 300
    ..hierro = 60;
  void corre(Aldea a, bool Function() f) {
    while (a.final_ == null && !f()) {
      a.asuntos.isEmpty ? a.tic() : a.responde(a.asuntos.first.opciones.length - 1);
    }
  }

  test('cada partida tiene su mapa, con siete sitios y tres aldeas de gobiernos distintos', () {
    final a = Aldea(semilla: 1, fundada: true), b = Aldea(semilla: 2, fundada: true);
    expect(a.lugares.length, Sitio.values.length);
    expect({for (final v in a.vecinas) v.gobierno}, hasLength(3));
    expect({for (final v in a.vecinas) v.nombre}, hasLength(3));
    expect(a.vecinas.every((v) => v.vende != v.compra), isTrue);
    expect([for (final v in a.vecinas) v.nombre], isNot([for (final v in b.vecinas) v.nombre]));
  });

  test('quien se va de expedición no come ni vota, y al volver trae lo que carga', () {
    var vueltas = 0;
    for (var s = 0; s < 12; s++) {
      final a = lista(s), n = a.gente.length, van = a.disponibles.take(4).toList(), come = a.gastoComida, antes = a.comida;
      expect(a.manda(0, -1, Mision.buscar, Viaje.trineo, van), isTrue);
      expect(a.gente.length, n - 4);
      expect(a.gastoComida, lessThan(come));
      expect(a.comida, closeTo(antes - a.provisiones(4, 0), .01));
      expect(a.todos.length, n);
      expect(a.pega(0, Viaje.trineo, a.disponibles.take(1).toList()), isNotNull, reason: 'el trineo está fuera');
      // Se guarda y se abre a mitad de camino.
      final b = Aldea.deJson(jsonDecode(jsonEncode(a.aJson())) as Map<String, dynamic>);
      corre(b, () => b.expediciones.isEmpty);
      if (b.final_ != null) continue;
      vueltas++;
      expect(b.todos.length, b.gente.length);
      expect(b.lugares[0].queda, lessThan(a.lugares[0].queda));
      final ids = {for (final p in b.gente) p.id};
      expect(ids.length, b.gente.length);
      for (final p in b.gente) {
        expect(p.pareja < 0 || ids.contains(p.pareja), isTrue);
        expect(p.trato.keys.every(ids.contains), isTrue);
      }
    }
    expect(vueltas, greaterThan(8));
  });

  test('no se puede vaciar la aldea, ni ir a la isla andando, ni salir sin comida', () {
    final a = lista(3), l = a.disponibles;
    expect(a.pega(0, Viaje.pie, l.take(7).toList()), contains('seis'));
    expect(a.pega(5, Viaje.pie, l.take(2).toList()), isNotNull);
    expect(a.pega(5, Viaje.barco, l.take(2).toList()), isNotNull);
    a.inventos.add(Invento.redes);
    expect(a.pega(5, Viaje.barco, l.take(2).toList()), isNull);
    a.comida = 0;
    expect(a.pega(5, Viaje.barco, l.take(2).toList()), contains('comida'));
  });

  test('las máquinas cuestan, disparan solas con guardia y matan antes de llegar al muro', () {
    for (final m in Maquina.values) {
      final a = lista(4)..paso = 100;
      expect(a.puedeMontar(m, 1), isFalse);
      a.inventos.add(m.tras.first);
      final madera = a.madera;
      a.monta(m, 1);
      expect(a.maquinas[1], m);
      expect(a.madera, madera - m.madera);
      void horda(Aldea a) {
        for (var k = 0; k < 6; k++) {
          a.zombis.add(Zombi(9000 + k, Punto(27.0 + k * .4, 48), 3));
        }
      }

      horda(a);
      final sin = lista(4)
        ..paso = 100
        ..guerra = false;
      horda(sin);
      for (final x in [a, sin]) {
        for (var k = 0; k < 14; k++) {
          x.tic();
        }
      }
      expect(a.tiros.isNotEmpty || a.bajas > 0, isTrue, reason: m.nombre);
      expect(a.bajas, greaterThan(sin.bajas), reason: m.nombre);
      // Sin guardia, no dispara nadie.
      final solo = lista(4)
        ..paso = 100
        ..inventos.add(m.tras.first)
        ..monta(m, 1);
      for (final p in solo.gente) {
        if (p.oficio == Oficio.guardia) p.oficio = null;
      }
      horda(solo);
      for (var k = 0; k < 6; k++) {
        solo.tic();
      }
      expect(solo.tiros, isEmpty);
    }
  });

  test('comerciar cambia lo que les falta por lo que les sobra; saquear trae enemigos', () {
    final a = lista(6)..medicina = 40, v = a.vecinas.first..conocida = true, otra = a.vecinas[1].trato;
    a.manda(-1, 0, Mision.comerciar, Viaje.trineo, a.disponibles.take(2).toList());
    expect(a.expediciones.single.carga[v.compra], greaterThan(0));
    corre(a, () => a.expediciones.isEmpty || a.expediciones.first.llegado);
    expect(a.expediciones.single.carga.keys, [v.vende]);
    expect(a.expediciones.single.carga[v.vende], greaterThan(0));
    corre(a, () => a.expediciones.isEmpty);
    final antes = v.trato;
    a.comida = 300;
    expect(a.manda(-1, 0, Mision.saquear, Viaje.trineo, a.disponibles.take(5).toList()), isTrue);
    corre(a, () => a.expediciones.isEmpty || a.expediciones.first.llegado);
    expect(v.trato, lessThan(min(antes, -40)));
    expect(a.vecinas[1].trato, lessThan(otra + 40));
  });

  test('quien viene a robar no convierte a nadie, y huye si pierde a la mitad', () {
    var asaltos = 0;
    for (var s = 0; s < 40 && asaltos < 5; s++) {
      final a = lista(s);
      a.vecinas.first
        ..conocida = true
        ..trato = -80;
      a.marcas['asalto_de'] = 0;
      corre(a, () => a.zombis.isNotEmpty);
      if (a.zombis.isEmpty || a.zombis.first.tipo != Muerto.saqueador) continue;
      asaltos++;
      corre(a, () => a.zombis.isEmpty);
      expect(a.gente.every((p) => p.mordida < 0), isTrue);
    }
    expect(asaltos, 5);
  });

  test('una partida de la 0.17 se abre y estrena mundo', () {
    final j = jsonDecode(jsonEncode(lista(2).aJson())) as Map<String, dynamic>
      ..['v'] = 2
      ..remove('lu')
      ..remove('ve')
      ..remove('ep')
      ..remove('mq');
    final a = Aldea.deJson(j);
    expect(a.vecinas, hasLength(3));
    expect(a.expediciones, isEmpty);
  });
}
