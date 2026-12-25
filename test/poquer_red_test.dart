import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/poquer_red.dart';
import 'package:sobremesa/poquer_reglas.dart' show Tipo;
import 'package:sobremesa/red.dart';

final aqui = InternetAddress.loopbackIPv4;
Yo gente(int i) => Yo('identificador-$i', ['Ana', 'Leo', 'Sam', 'Noa', 'Pau', 'Iris', 'Teo'][i], i);

Future<void> hasta(bool Function() f, [String que = '']) async {
  final r = Stopwatch()..start();
  while (!f()) {
    if (r.elapsed.inSeconds > 12) fail('No llega: $que');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

/// Alguien que toca los botones en cuanto le toca.
void automatico(Silla s, Random z) {
  var hecho = -1;
  s.addListener(() {
    final v = s.vista;
    if (v == null || v.paso == hecho) return;
    if (v.fin && !v.acabada && !v.listo) {
      Future.microtask(s.otraMano);
    } else if (v.turno == v.yo && v.cambio) {
      hecho = v.paso;
      final c = v.sitios[v.yo].cartas;
      Future.microtask(() => s.cambia(c.take(max(v.tipo.tira.$1, z.nextInt(v.tipo.tira.$2 + 1))).toList()));
    } else if (v.turno == v.yo) {
      hecho = v.paso;
      final n = z.nextInt(10);
      Future.microtask(() => n < 2 ? s.juega('fuera') : n < 5 && v.subida.isNotEmpty ? s.juega('sube', v.subida[z.nextInt(2)]) : s.juega('sigue'));
    }
  });
}

Future<Anfitrion> mesa({int rivales = 0, double ritmo = .001, int semilla = 1}) async {
  final a = Anfitrion(gente(0), rivales: rivales, azar: Random(semilla), prisa: ritmo);
  addTearDown(a.dispose);
  await a.abre(enPuerto: 0);
  return a;
}

Invitado entra(Anfitrion a, int i, {bool cierra = true}) {
  final x = Invitado(gente(i), aqui, enPuerto: a.enPuerto!);
  if (cierra) addTearDown(x.dispose);
  return x;
}

void main() {
  for (final tipo in Tipo.values) {
  test('cuatro móviles juegan una partida entera de ${tipo.nombre} por la red y ven lo mismo', () async {
    final a = (await mesa())..elige(tipo), l = [for (var i = 1; i < 4; i++) entra(a, i)];
    await hasta(() => a.sala.length == 4, 'sala');
    expect({for (final x in a.sala) x['nombre']}, {'Ana', 'Leo', 'Sam', 'Noa'});
    for (final (i, s) in [a, ...l].indexed) {
      automatico(s, Random(i));
      // Ninguna vista trae cartas ajenas sin enseñar.
      s.addListener(() {
        final v = s.vista;
        if (v == null) return;
        for (final (k, x) in v.sitios.indexed) {
          if (k != v.yo && !x.ensena) expect(x.cartas, isEmpty);
        }
      });
    }
    a.empieza();
    await hasta(() => [a, ...l].every((s) => s.vista?.acabada ?? false), 'final');
    for (final s in l) {
      expect(s.vista!.puestos, a.vista!.puestos);
      expect(s.vista!.sitios.fold(0, (n, x) => n + x.fichas), 1000);
    }
    a.revancha();
    await hasta(() => l.every((s) => s.vista == null && s.sala.length == 4), 'revancha');
    expect(l.map((s) => s.tipo), everyElement(tipo));
  });
  }
  test('si se corta la wifi se vuelve al mismo sitio, y quien se va deja su sitio a la app', () async {
    final a = await mesa(ritmo: 1);
    final s = await Socket.connect(aqui, a.enPuerto!);
    s.write('${jsonEncode({'t': 'hola', 'v': 9, 'id': gente(1).id, 'nombre': 'Leo', 'cara': 1})}\n');
    await hasta(() => a.sala.length == 2);
    a.empieza();
    s.destroy();
    await hasta(() => a.vista!.sitios[1].ausente, 'ausente');
    final x = entra(a, 1, cierra: false);
    await hasta(() => x.vista != null, 'vuelve');
    expect([x.vista!.yo, x.vista!.sitios[1].cartas.length, a.vista!.sitios[1].ausente], [1, 2, false]);
    x.dispose();
    // La app sigue en su lugar y otra persona puede ocuparlo.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final y = entra(a, 2);
    await hasta(() => y.vista != null, 'llega tarde');
    expect([y.vista!.yo, a.vista!.sitios[1].nombre], [1, 'Sam']);
  });
  test('mesa llena, versión distinta, órdenes fuera de turno y basura no rompen nada', () async {
    final a = await mesa(ritmo: 1);
    final l = [for (var i = 1; i < 6; i++) entra(a, i)];
    await hasta(() => a.sala.length == 6);
    final z = entra(a, 6);
    await hasta(() => z.cerrada != null);
    expect(z.cerrada, 'La mesa está llena.');
    a.empieza();
    await hasta(() => l.every((s) => s.vista != null));
    final antes = a.vista!.paso;
    for (final s in [a, ...l].where((s) => s.vista!.turno != s.vista!.yo)) {
      s.juega('sube', 200);
    }
    final b = await Socket.connect(aqui, a.enPuerto!);
    b.write('hola\n[1,2]\n{"t":"juega","que":"sigue","paso":$antes}\n{"t":"hola","v":9,"id":"xxxxxxxxxx"}\n');
    b.listen((_) {}, onError: (_) {});
    b.done.ignore();
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(a.vista!.paso, antes);
    // Dos toques seguidos valen por uno.
    final toca = [a, ...l].firstWhere((s) => s.vista!.turno == s.vista!.yo);
    toca
      ..juega('sigue')
      ..juega('sigue');
    await hasta(() => a.vista!.paso > antes);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(a.vista!.paso, antes + 1);
  });
  test('si quien abrió la mesa la cierra, los demás lo saben', () async {
    final a = Anfitrion(gente(0), prisa: 1);
    await a.abre(enPuerto: 0);
    final x = entra(a, 1);
    await hasta(() => x.sala.length == 2);
    a.dispose();
    await hasta(() => x.cerrada != null);
    expect(x.cerrada, contains('cerrado'));
  });
  test('las caras viajan: un gesto llega a todos y preguntar por la mesa no ocupa sitio', () async {
    final a = await mesa(rivales: 1), x = entra(a, 1);
    await hasta(() => x.sala.length == 3);
    final h = await pregunta(aqui, a.enPuerto!);
    expect([h!.nombre, h.cuantos, h.empezada], ['Ana', 3, false]);
    final llega = x.gestos.first;
    a.gesto(4);
    expect(await llega, (0, 4, null));
    expect(a.sala.length, 3);
  });
  test('el código de cuatro letras lleva a la misma dirección', () {
    final z = Random(3), mia = InternetAddress('192.168.1.7');
    for (var n = 0; n < 3000; n++) {
      final a = InternetAddress('192.168.${z.nextInt(256)}.${z.nextInt(256)}');
      expect(direccionDe(codigoDe(a).toLowerCase(), mia)!.address, a.address);
    }
    for (final m in ['ZZZZ', 'AEIO', 'BC', '', 'BCDFG']) {
      expect(direccionDe(m, mia), isNull);
    }
  });
  test('en solitario se guarda, se sigue y acaba', () async {
    String? guardado;
    var a = Anfitrion(gente(0), rivales: 3, azar: Random(5), prisa: 0, alGuardar: (x) => guardado = x)..empieza();
    expect(guardado, isNotNull);
    final total = a.vista!.sitios.length * 250;
    a.dispose();
    a = Anfitrion.sigue(gente(0), jsonDecode(guardado!) as Mensaje, azar: Random(6), prisa: 0, alGuardar: (x) => guardado = x);
    addTearDown(a.dispose);
    expect(a.vista!.sitios.fold(a.vista!.bote, (n, x) => n + x.fichas + x.apuesta), total);
    automatico(a, Random(2));
    a.gesto(0);
    await hasta(() => a.vista!.acabada, 'solo');
    expect(guardado, isNull);
    expect(a.vista!.puestos.toSet().length, 4);
  });
}
