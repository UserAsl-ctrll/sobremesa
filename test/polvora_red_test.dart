import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/polvora_red.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/red.dart';

import 'ayuda_red.dart';

void main() {
  test('el tablero del revés cuenta lo mismo: dos vueltas lo dejan igual y los sucesos caen en su sitio', () {
    final z = Random(6);
    for (var s = 0; s < 12; s++) {
      final p = Partida.red(semilla: s)..fase = Fase.juega;
      var a = p.arena;
      while (a.ganador == null) {
        final ev = <Evento>[], b = a.juega(piensa(a, cabezas[0], z), ev), v = a.vuelta();
        expect(v.vuelta().tab, a.tab);
        expect(v.vuelta().orden, a.orden);
        for (final (q, i, _, _) in b.sucesosVueltos(ev)) {
          expect(i, inInclusiveRange(0, a.tab.length - 1));
          if (q == Suceso.tren) expect(i, v.via * a.ancho);
        }
        a = b;
      }
    }
  });
  Future<(DueloAbierto, Mano)> abre({int semilla = 3}) async {
    final a = DueloAbierto(gente(0), semilla: semilla);
    addTearDown(a.dispose);
    final m = Mano(a, 1);
    await a.abre(enPuerto: 0);
    return (a, m);
  }

  test('dos móviles juegan duelos enteros, con revancha, y acaban con la misma partida', () async {
    final (a, x) = await abre();
    final b = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!);
    addTearDown(b.dispose);
    final y = Mano(b, 2);
    for (var n = 1; n <= 4; n++) {
      await hasta(() => x.vez >= n && y.vez >= n && x.p.fase == Fase.fin && y.p.fase == Fase.fin, 'final $n');
      expect(foto(x.p), foto(y.p));
      expect(x.p.victorias, contains(x.p.rondasDuelo));
      a.pide(['otra']);
      b.pide(['otra']);
      await hasta(() => a.vez > n && b.vez > n, 'revancha');
      expect(a.marcador, b.marcador);
      expect(a.marcador[0] + a.marcador[1], n);
    }
  });
  test('por batallas: cada revancha trae otra, y los poderes con aviso salen igual en los dos', () async {
    var n = 0;
    final l = [Batalla.animas, Batalla.guerra, Batalla.fragua];
    final a = DueloAbierto(gente(0), semilla: 5, reglas: (_) => l[n++ % 3].partes(99) | Parte.junta(const [Parte.aviso]));
    addTearDown(a.dispose);
    final x = Mano(a, 1)..sola = false;
    await a.abre(enPuerto: 0);
    final b = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!), y = Mano(b, 2)..sola = false;
    addTearDown(b.dispose);
    await hasta(() => x.vez > 0 && y.vez > 0, 'entra');
    // En la primera, quien puede suelta un poder: se marca en los dos móviles y cae a la vez.
    var marcados = 0;
    while (x.p.arena.ganador == null && marcados < 3) {
      final z = x.p.arena, m = z.jugadas.where(esPoder).firstOrNull ?? piensa(z, cabezas[0], x.z);
      (z.turno == 0 ? a : b).pide(['mueve', m.$1, m.$2]);
      await hasta(() => !identical(x.p.arena, z) && foto(x.p) == foto(y.p), 'jugada');
      if (x.p.arena.apunta >= 0) {
        marcados++;
        expect(y.p.arena.apunta, x.p.arena.apunta);
      }
    }
    expect(marcados, greaterThan(0));
    x.sola = y.sola = true;
    if (x.p.arena.ganador == null) {
      final z = x.p.arena, m = piensa(z, cabezas[0], x.z);
      (z.turno == 0 ? a : b).pide(['mueve', m.$1, m.$2]);
    } else {
      a.pide(['listo']);
      b.pide(['listo']);
    }
    for (var k = 1; k <= 2; k++) {
      await hasta(() => x.p.fase == Fase.fin && y.p.fase == Fase.fin, 'final $k');
      expect(foto(x.p), foto(y.p));
      a.pide(['otra']);
      b.pide(['otra']);
      await hasta(() => a.vez > k && b.vez > k, 'revancha');
      expect(Batalla.de(y.p.partes), l[k]);
    }
  });
  test('en el tablero pequeño también: una batalla por duelo, y los dos acaban igual', () async {
    var n = 0;
    final a = DueloAbierto(gente(0), semilla: 9, reglas: (_) => Batalla.cortas[n++ % 5].partesCorta | Parte.junta(const [Parte.aviso]));
    addTearDown(a.dispose);
    final x = Mano(a, 1);
    await a.abre(enPuerto: 0);
    final b = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!), y = Mano(b, 2);
    addTearDown(b.dispose);
    for (var k = 0; k < 5; k++) {
      await hasta(() => x.vez > k && y.vez > k && x.p.fase == Fase.fin && y.p.fase == Fase.fin, 'final $k');
      expect(foto(x.p), foto(y.p));
      expect([Batalla.de(y.p.partes), y.p.rondasDuelo], [Batalla.cortas[k], 2]);
      a.pide(['otra']);
      b.pide(['otra']);
    }
  });
  test('un móvil con la versión anterior no entra, y se le dice por qué', () async {
    final (a, _) = await abre();
    final s = await Socket.connect(aqui, a.enPuerto!), llega = StringBuffer();
    addTearDown(s.destroy);
    s.listen((t) => llega.write(utf8.decode(t)), onError: (_) {});
    s.write('${jsonEncode({...gente(1).saludo('polvora'), 'v': 13})}\n');
    await hasta(() => '$llega'.contains('la misma versión'), 'aviso');
    expect(a.estado, isNull);
  });
  test('la puja del otro no viaja hasta que están las dos', () async {
    final (a, x) = await abre();
    x.sola = false;
    final s = await Socket.connect(aqui, a.enPuerto!), llega = StringBuffer();
    addTearDown(s.destroy);
    s.listen((t) => llega.write(utf8.decode(t)), onError: (_) {});
    s.write('${jsonEncode(gente(1).saludo('polvora'))}\n');
    await hasta(() => a.estado != null, 'entra');
    a.pide(['listo']);
    s.write('${jsonEncode({'t': 'pide', 'o': ['listo']})}\n');
    await hasta(() => x.p.fase == Fase.juega, 'empieza');
    // Se juega la ronda desde los dos lados.
    while (x.p.fase == Fase.juega && x.p.arena.ganador == null) {
      final t = x.p.arena.turno, m = piensa(x.p.arena, cabezas[0], x.z), antes = x.p.arena;
      t == 0 ? a.pide(['mueve', m.$1, m.$2]) : s.write('${jsonEncode({'t': 'pide', 'o': ['mueve', m.$1, m.$2]})}\n');
      await hasta(() => !identical(x.p.arena, antes), 'jugada');
    }
    a.pide(['listo']);
    s.write('${jsonEncode({'t': 'pide', 'o': ['listo']})}\n');
    await hasta(() => x.p.fase == Fase.subasta, 'subasta');
    llega.clear();
    a.pide(['puja', 2]);
    await hasta(() => '$llega'.contains('sellado'), 'sellado');
    expect('$llega', isNot(contains('2')));
    s.write('${jsonEncode({'t': 'pide', 'o': ['puja', 99]})}\n${jsonEncode({'t': 'pide', 'o': ['puja', 1]})}\n');
    await hasta(() => x.p.selladas, 'dos sobres');
    expect(x.p.pujas, [2, 1]);
  });
  test('si se corta a mitad, se vuelve a la misma partida; un tercero no entra', () async {
    final (a, x) = await abre(semilla: 8);
    final b = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!), y = Mano(b, 2);
    await hasta(() => x.vez > 0 && x.p.marcas.turnos > 3, 'unas jugadas');
    final c = DueloInvitado(gente(2), aqui, enPuerto: a.enPuerto!);
    addTearDown(c.dispose);
    await hasta(() => c.cerrada != null, 'tercero');
    expect(c.cerrada, contains('Ya hay dos'));
    y.sola = false;
    b.dispose();
    await hasta(() => a.corta, 'se nota');
    final d = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!);
    addTearDown(d.dispose);
    final w = Mano(d, 4);
    await hasta(() => w.vez > 0 && w.p.fase == Fase.fin && x.p.fase == Fase.fin, 'final');
    expect(foto(w.p), foto(x.p));
  });
  test('órdenes imposibles o rotas no cambian nada', () async {
    final (a, x) = await abre();
    x.sola = false;
    final b = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!), y = Mano(b, 2)..sola = false;
    addTearDown(b.dispose);
    await hasta(() => x.vez > 0 && y.vez > 0, 'entra');
    final antes = foto(x.p);
    for (final o in <Orden>[['mueve', 0, 1], ['mueve', 'a', 1], ['tira'], ['pujas', 0, 0], ['cambia', 28, 29], ['cambia', -1, 0], ['cambia', 0, 999], ['compra', 300], ['listo', 3], ['quiere'], [], ['otra'], ['puja', 0]]) {
      b.pide(o);
    }
    b.dice(1);
    expect(await a.dichas.first, (1, 1));
    expect([foto(x.p), a.cola.length], [antes, 0]);
  });

  test('preguntar quién hay no ocupa sitio, y el código de cuatro letras lleva a la misma dirección', () async {
    final (a, _) = await abre();
    final h = await pregunta(aqui, a.enPuerto!);
    expect([h!.nombre, h.cuantos, h.empezada], ['Ana', 1, false]);
    final z = Random(3), mia = InternetAddress('192.168.1.7');
    for (var n = 0; n < 3000; n++) {
      final a = InternetAddress('192.168.${z.nextInt(256)}.${z.nextInt(256)}');
      expect(direccionDe(codigoDe(a).toLowerCase(), mia)!.address, a.address);
    }
    for (final m in ['ZZZZ', 'AEIO', 'BC', '', 'BCDFG']) {
      expect(direccionDe(m, mia), isNull);
    }
  });
}
