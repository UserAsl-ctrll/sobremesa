import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_guardado.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

/// Quien va cada día a hablar con tres personas, o quien promete a media aldea.
void _charla(Aldea a, {bool promete = false}) {
  for (final p in [for (final p in a.gente) if (a.puedeCharlar(p)) p].take(promete ? 8 : 3)) {
    final c = a.conversa(p);
    a.contesta(c, promete ? c.respuestas.where((r) => r.promete).firstOrNull ?? c.respuestas.last : c.respuestas.first);
  }
}

void main() {
  test('cada tema se puede abrir y todas sus respuestas contestan algo', () {
    // Se busca en muchas partidas a alguien a quien le pase cada cosa.
    final faltan = {for (final t in temas) t.clave};
    final frases = <String>{};
    for (var s = 0; s < 150 && faltan.isNotEmpty; s++) {
      final a = Aldea(semilla: s, gobierno: Gobierno.values[s % 3], invierno: Invierno.values[s % 3], fundada: true);
      for (var d = 2; d < 40 && a.final_ == null; d += 2) {
        hasta(a, d, r: s % 2, reparte: s % 4 != 0);
        if (s.isOdd) _charla(a, promete: s % 3 == 0);
        // Aquí ya te ha enseñado todo el mundo.
        if (d > 20) {
          for (final p in a.gente) {
            p.maneras.forEach((c, v) => a.yo.maneras.putIfAbsent(c, () => v));
          }
        }
        for (final t in temas) {
          if (!faltan.contains(t.clave)) continue;
          for (final p in a.gente) {
            if (t.menor == !p.menor || t.urge(a, p) <= 0) continue;
            faltan.remove(t.clave);
            final n = t.responde(a, p).length;
            expect(n, greaterThan(1), reason: t.clave);
            for (final v in t.dice(a, p)) {
              frases.add(v);
            }
            for (var k = 0; k < n; k++) {
              // Cada respuesta, en una copia, para que no se estorben.
              final b = Aldea.deJson(jsonDecode(foto(a)) as Map<String, dynamic>), q = b.persona(p.id)!;
              if (t.urge(b, q) <= 0) continue;
              final l = t.responde(b, q);
              if (k >= l.length) continue;
              final dicho = b.contesta(Charla(q, t, '', '', l), l[k]);
              expect(dicho.trim(), isNotEmpty, reason: '${t.clave} ${l[k].texto}');
              frases
                ..add(dicho)
                ..add(l[k].texto)
                ..add(l[k].sub);
              b.tic();
              foto(b);
            }
            break;
          }
        }
      }
    }
    expect(faltan, isEmpty);
    for (final f in frases) {
      expect(f, isNot(matches(RegExp(r'—|null|\$|  |\.\.(?!\.)|««|»»'))), reason: f);
    }
  });

  test('nadie repite tema en diez días, y cada día se habla una vez', () {
    for (var s = 0; s < 12; s++) {
      final a = Aldea(semilla: s, fundada: true);
      final visto = <(int, String), int>{};
      while (a.final_ == null && a.dia < 30) {
        hasta(a, a.dia + 1);
        for (final p in [...a.gente].take(6)) {
          if (!a.puedeCharlar(p)) continue;
          final c = a.conversa(p), k = (p.id, c.tema.clave);
          if (c.tema.cada >= 10 && visto.containsKey(k)) expect(a.dia - visto[k]!, greaterThanOrEqualTo(10), reason: '$k');
          visto[k] = a.dia;
          a.contesta(c, c.respuestas.first);
          expect(a.puedeCharlar(p), isFalse);
        }
      }
    }
  });

  test('hablar gana amistades; prometer y no cumplir hace enemigos, y siempre avisan', () {
    var amigos = 0, nada = 0, enemigos = 0, golpes = 0;
    for (var s = 0; s < 8; s++) {
      // Sin puertas abiertas: un juicio también da y quita cariño, y aquí se mide solo hablar.
      Aldea nueva() => Aldea(semilla: s, fundada: true, invierno: Invierno.suave)..marcas['caso'] = 99;
      final bien = nueva(), calla = nueva(), mal = nueva();
      while (bien.dia < 24 && bien.final_ == null) {
        hasta(bien, bien.dia + 1);
        _charla(bien);
      }
      hasta(calla, 24);
      final desde = <int, int>{};
      while (mal.dia < 30 && mal.final_ == null) {
        hasta(mal, mal.dia + 1);
        for (final p in mal.gente) {
          if (p.fase == 0) desde.remove(p.id);
          if (p.fase > 0) desde.putIfAbsent(p.id, () => mal.dia);
          if (p.fase == 3) {
            golpes++;
            expect(mal.dia - desde[p.id]!, greaterThanOrEqualTo(2), reason: 'sin aviso');
          }
        }
        _charla(mal, promete: true);
      }
      amigos += bien.gente.where((p) => p.carino > 15).length;
      nada += calla.gente.where((p) => p.carino > 15).length;
      enemigos += mal.enemigos.length;
    }
    // Con ocho partidas manda el azar: para comparar hacen falta más.
    for (var s = 8; s < 24; s++) {
      final bien = Aldea(semilla: s, fundada: true, invierno: Invierno.suave)..marcas['caso'] = 99, calla = Aldea(semilla: s, fundada: true, invierno: Invierno.suave)..marcas['caso'] = 99;
      while (bien.dia < 24 && bien.final_ == null) {
        hasta(bien, bien.dia + 1);
        _charla(bien);
      }
      hasta(calla, 24);
      amigos += bien.gente.where((p) => p.carino > 15).length;
      nada += calla.gente.where((p) => p.carino > 15).length;
    }
    expect(amigos, greaterThan(nada * 2));
    printOnFailure("$enemigos $golpes");
    expect(enemigos + golpes, greaterThan(3));
  });

  test('una promesa cumplida da cariño y crédito; una rota los quita', () {
    Aldea nueva() => Aldea(semilla: 4, fundada: true);
    final a = nueva(), p = a.adultos.firstWhere((p) => p.prefiere != p.oficio);
    a.promete(p, 'oficio', 3);
    a.asigna(p, p.prefiere);
    final fe = p.palabra.media;
    hasta(a, 5);
    expect(a.promesas, isEmpty);
    expect(p.palabra.media, greaterThan(fe));
    expect(p.recuerdos.any((r) => r.texto.startsWith('Cumpliste')), isTrue);
    final b = nueva(), q = b.adultos.first;
    b.promete(q, 'escuela', 1);
    hasta(b, 4);
    expect(q.palabra.media, lessThan(.5));
    expect(q.carino, lessThan(0));
    expect(b.cronica.any((x) => x.$2.contains(q.nombre) && x.$2.contains('plazo')), isTrue);
  });

  test('a quien va contra ti se le puede ganar otra vez, o vigilarle y pillarle', () {
    final a = Aldea(semilla: 3, fundada: true);
    hasta(a, 4);
    final p = a.adultos.first..carino = -80;
    while (p.fase == 0) {
      a.tic();
      if (a.asuntos.isNotEmpty) a.responde(0);
    }
    expect(a.enemigos, contains(p));
    final t = temas.firstWhere((t) => t.clave == 'agravio');
    a.recuerda(p, 'Le encerraste', apoyo: -20);
    final l = t.responde(a, p);
    a.contesta(Charla(p, t, '', '', l), l.firstWhere((r) => r.texto.startsWith('Pedir perdón')));
    p.carino = -5;
    hasta(a, a.dia + 2);
    expect(p.fase, 0);

    final b = Aldea(semilla: 3, fundada: true);
    hasta(b, 4);
    final q = b.adultos.first;
    for (var d = 0; d < 25 && !b.asuntos.any((x) => x.tipo == 'pillado'); d++) {
      q.carino = -80;
      b.vigila(q);
      do {
        if (b.asuntos.isNotEmpty) b.responde(0);
        b.tic();
      } while (b.paso % pasosPorDia != 0 && !b.asuntos.any((x) => x.tipo == 'pillado'));
    }
    expect(b.asuntos.any((x) => x.tipo == 'pillado'), isTrue);
    while (b.asuntos.first.tipo != 'pillado') {
      b.responde(0);
    }
    expect(b.responde(0), contains(q.nombre));
    expect(q.fase, 0);
  });

  test('tu figura anda, llega, ayuda y aprende; si te hieren, no mueres', () {
    final a = Aldea(semilla: 2, fundada: true);
    a.ve(const Punto(24, 30));
    for (var k = 0; k < 20 && a.yo.destino != null; k++) {
      a.tic();
    }
    expect(a.yo.sitio.a(const Punto(24, 30)), lessThan(1));
    final p = a.adultos.firstWhere((p) => p.oficio == Oficio.pescador);
    a.creencia(p, Oficio.pescador, 1)
      ..media = 1.4
      ..n = 5;
    a.veA(p.id, Quiere.ayudar);
    for (var k = 0; k < 60 && p.charlado['ayuda'] == null; k++) {
      if (a.asuntos.isNotEmpty) a.responde(0);
      a.tic();
    }
    expect(p.charlado['ayuda'], 1);
    expect(p.carino, greaterThan(3));
    expect(a.yo.maneras, isNotEmpty);
    // Y eso se puede enseñar.
    final q = a.adultos.firstWhere((x) => x != p);
    a.asigna(q, Oficio.pescador);
    expect(a.leEnsenas(q), 1);
    a.ensena(q);
    expect(q.manera, 1);
    // Entre muertos se cae, y alguien le recoge.
    for (var k = 0; k < 12; k++) {
      a.zombis.add(Zombi(9000 + k, a.yo.sitio, 90));
    }
    for (var k = 0; k < 90 && a.enPie; k++) {
      if (a.asuntos.isNotEmpty) a.responde(0);
      a.tic();
    }
    expect(a.enPie, isFalse);
    a.zombis.clear();
    for (var k = 0; k < 14 * pasosPorHora && !a.enPie; k++) {
      if (a.asuntos.isNotEmpty) a.responde(0);
      a.tic();
    }
    a.tic();
    expect(a.enPie, isTrue);
    expect(a.yo.salud, greaterThan(50));
  });

  test('probando y contándoselo aprenden: rinden más que quien no aprende', () {
    double rinde(bool aprende) {
      var n = 0.0, c = 0;
      for (var s = 0; s < 8; s++) {
        final a = Aldea(semilla: s, fundada: true)..aprendiendo = aprende;
        hasta(a, 20);
        for (final p in a.gente) {
          if (p.manera < 0 || !maneras.containsKey(p.oficio)) continue;
          n += a.valeManera(p.oficio!, p.manera) * p.sabe(p.oficio!);
          c++;
        }
      }
      return n / c;
    }

    expect(rinde(true), greaterThan(rinde(false) * 1.2));
  });

  test('la caza sale de la manada; sin ella bajan los lobos, y los perros los paran', () {
    final a = Aldea(semilla: 7, fundada: true);
    hasta(a, 8);
    final antes = a.deEspecie(Especie.ciervo).length;
    a.caza = .1;
    hasta(a, a.dia + 1);
    expect(a.deEspecie(Especie.ciervo).length, lessThan(antes));
    expect(a.deEspecie(Especie.lobo), isNotEmpty);
    a.caza = 1;
    hasta(a, a.dia + 1);
    expect(a.deEspecie(Especie.lobo), isEmpty);
  });

  test('a un animal del bosque se le gana con comida y paciencia', () {
    final a = Aldea(semilla: 1, fundada: true), b = a.bichos.firstWhere((b) => b.especie == Especie.perro && !b.vive);
    var dias = 0;
    while (!b.vive) {
      a.comida = 40;
      expect(a.puedeAcariciar(b), isTrue);
      expect(a.acaricia(b), isNotEmpty);
      expect(a.puedeAcariciar(b), isFalse);
      hasta(a, a.dia + 1);
      dias++;
    }
    expect(dias, inInclusiveRange(2, 3));
    expect(b.dueno, -2);
  });

  test('si muere quien cuida de un perro, el perro guarda la tumba y luego elige a alguien', () {
    for (var s = 0; s < 6; s++) {
      final a = Aldea(semilla: s, fundada: true), b = a.bichos.firstWhere((b) => b.especie == Especie.perro && b.vive), p = a.persona(b.dueno)!;
      p.salud = 0;
      a.tic();
      if (a.persona(p.id) != null) hasta(a, 2);
      expect(a.persona(p.id), isNull);
      expect(b.tumba, greaterThanOrEqualTo(0));
      hasta(a, a.dia + 6);
      if (a.final_ == null) expect(a.persona(b.dueno), isNotNull);
    }
  });

  test('las partidas de la 0.18 y la 0.19 se abren, estrenan animales y se guardan comprimidas', () {
    for (final v in [3, 4]) {
      final s = File('test/datos/aldea_v$v.json').readAsStringSync(), a = Aldea.deJson(abre(s));
      expect(a.bichos, isNotEmpty);
      hasta(a, a.dia + 3);
      final z = empaqueta({...a.aJson(), 'mapa': 3});
      expect(z.length, lessThan(40 * 1024));
      final b = Aldea.deJson(abre(z));
      expect(foto(b), foto(a));
      expect(abre(z)['mapa'], 3);
    }
  });

  test('con cuarenta personas, la partida pesa menos de 48 KB, con el cerebro de cada una dentro', () {
    var mayor = 0;
    for (var s = 0; s < 10; s++) {
      final a = Aldea(semilla: s, invierno: Invierno.suave, fundada: true);
      while (a.dia < 39 && a.final_ == null) {
        hasta(a, a.dia + 1);
        _charla(a);
      }
      if (a.gente.length < 36) continue;
      // Unas aldeas acaban con más gente que otras: se echa la cuenta para cuarenta.
      final n = empaqueta(a.aJson()).length * 40 ~/ a.gente.length;
      if (n > mayor) mayor = n;
    }
    expect(mayor, inExclusiveRange(0, 48 * 1024));
  });
}
