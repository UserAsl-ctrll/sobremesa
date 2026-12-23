import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_reglas.dart';

/// Juega hasta un día contestando siempre lo mismo.
void hasta(Aldea a, int dia, {int r = 0, bool reparte = true}) {
  while (a.final_ == null && a.dia < dia) {
    if (a.asuntos.isNotEmpty) {
      a.responde(r.clamp(0, a.asuntos.first.opciones.length - 1));
    } else {
      if (reparte && a.paso % pasosPorDia == 0) a.reparte(guardias: 4);
      a.tic();
    }
  }
}

String foto(Aldea a) => jsonEncode(a.aJson());

void main() {
  test('empieza con dieciocho personas, familias y oficios', () {
    for (var s = 0; s < 30; s++) {
      final a = Aldea(semilla: s);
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
    final a = Aldea(semilla: 5), b = Aldea(semilla: 5), c = Aldea(semilla: 6);
    for (final x in [a, b, c]) {
      hasta(x, 15);
    }
    expect(foto(a), foto(b));
    expect(a.cronica.map((x) => x.$2).join(), isNot(c.cronica.map((x) => x.$2).join()));
  });

  test('se guarda y se recupera en cualquier momento', () {
    for (var s = 0; s < 12; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], invierno: Invierno.values[s ~/ 3 % 3]);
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
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], invierno: Invierno.values[s ~/ 3 % 3]);
      var antes = a.paso;
      while (a.final_ == null && a.dia < 45) {
        if (a.asuntos.isNotEmpty) {
          final o = a.asuntos.first.opciones;
          expect(o, isNotEmpty);
          a.responde(a.z.nextInt(o.length));
          continue;
        }
        if (a.paso % pasosPorDia == 0) {
          if (s % 3 > 0) a.reparte(guardias: s % 6);
          if (s % 4 == 0) a.construye(Edificio.values[a.z.nextInt(Edificio.values.length)]);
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
        expect(a.paso, ++antes);
        if (a.paso % 24 != 0) continue;
        expect(a.comida, greaterThanOrEqualTo(0));
        expect(a.madera, greaterThanOrEqualTo(0));
        expect(a.hierro, greaterThanOrEqualTo(0));
        expect(a.medicina, greaterThanOrEqualTo(0));
        expect(a.facciones.map((f) => f.bando).toSet().length, a.facciones.length);
        expect(a.facciones.where((f) => f.consejera).length, lessThan(2));
        for (final f in a.facciones) {
          expect(f.trato, inInclusiveRange(-100, 100));
        }
        if (a.gobierno == Gobierno.comunismo) expect(a.ley(Ley.bienes), 0);
        expect(a.mentira.values.every((x) => x >= 0), isTrue);
        final ids = a.gente.map((p) => p.id).toSet();
        expect(ids.length, a.gente.length);
        for (final p in a.gente) {
          for (final x in [p.salud, p.animo, p.apoyo, p.miedo, p.hambre]) {
            expect(x, inInclusiveRange(0, 100));
          }
          expect(p.pareja < 0 || ids.contains(p.pareja), isTrue);
          expect(p.trato.keys.every(ids.contains), isTrue);
          expect(p.recuerdos.length, lessThanOrEqualTo(14));
          expect(p.sitio.x, inInclusiveRange(-1, lado + 1));
          expect(p.sitio.y, inInclusiveRange(-1, lado + 1));
        }
      }
    }
  });

  test('las razones que se enseñan son las que mandan en el apoyo', () {
    final a = Aldea(semilla: 2);
    final p = a.adultos.first, antes = a.razonesApoyo(p).fold(0.0, (n, x) => n + x.$2);
    a.recuerda(p, 'Una prueba', apoyo: -20);
    final l = a.razonesApoyo(p);
    expect(l.any((x) => x.$1 == 'Una prueba' && x.$2 == -20), isTrue);
    expect(l.fold(0.0, (n, x) => n + x.$2), closeTo(antes - 20, .001));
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
      final a = Aldea(semilla: s), n = a.aFavor(Ley.jornada, 2).length, r = a.propone(Ley.jornada, 2)!;
      expect(r.$1, n);
      expect(r.$1 + r.$2, a.votan);
      expect(a.ley(Ley.jornada), r.$1 > r.$2 ? 2 : 1);
      r.$1 > r.$2 ? gana++ : pierde++;
      final b = Aldea(semilla: s, gobierno: Gobierno.dictadura);
      expect(b.propone(Ley.jornada, 2), isNull);
      expect(b.ley(Ley.jornada), 2);
    }
    expect(pierde, greaterThan(gana), reason: 'casi nadie vota por trabajar trece horas');
  });

  test('en dictadura el apoyo que se ve incluye el miedo, salvo con informantes', () {
    final a = Aldea(semilla: 4, gobierno: Gobierno.dictadura);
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
      final a = Aldea(semilla: 8);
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
      final a = Aldea(semilla: s), vistos = <Invento>[];
      while (a.final_ == null && a.dia < 40) {
        if (a.asuntos.isNotEmpty) a.responde(0);
        if (a.paso % 144 == 0) a.reparte(guardias: 5);
        a.saber += .02;
        a.tic();
        for (final i in a.inventos) {
          if (vistos.contains(i)) continue;
          expect(i.tras.every(vistos.contains), isTrue);
          vistos.add(i);
        }
      }
      expect(vistos.length, greaterThan(3));
    }
  });

  test('hay de todo: levantamientos, guerras, bodas, nacimientos, plagas y primaveras', () {
    final visto = <String>{};
    for (var s = 0; s < 60; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3]);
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
    final a = Aldea(semilla: 3, gobierno: g), l = a.adultos.take(4).toList();
    for (final p in l) {
      p.bando = b;
    }
    a.facciones = [Faccion(b, l.first.id, 1)];
    return (a, a.facciones.first);
  }

  test('las facciones nacen solas, de gente que piensa parecido', () {
    var n = 0;
    for (var s = 0; s < 15; s++) {
      final a = Aldea(semilla: s);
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
    final a = Aldea(semilla: 4, gobierno: Gobierno.comunismo)..reparte();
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
      final a = Aldea(semilla: s, gobierno: Gobierno.comunismo)..plan = Plan('comida', 9999, 3, true);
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
      final a = Aldea(semilla: 8, gobierno: Gobierno.comunismo);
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
    final a = Aldea(semilla: 5);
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
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], invierno: Invierno.values[s ~/ 3 % 3]), l = <String>[];
      while (a.final_ == null && a.dia < 40) {
        for (final x in a.asuntos) {
          l.addAll([x.titulo, x.texto, for (final (p, q) in x.opciones) '$p $q']);
        }
        if (a.asuntos.isNotEmpty) a.responde(s % 3 % a.asuntos.first.opciones.length);
        if (a.paso % 144 == 0) a.reparte();
        a.tic();
        l.add(a.consejo ?? '');
      }
      l.addAll(a.cronica.map((x) => x.$2));
      for (final t in l) {
        expect(t.contains('null') || t.contains('—') || t.contains('  ') || t.contains(' .'), isFalse, reason: t);
      }
    }
  });
}
