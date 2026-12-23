import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/polvora_red.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/red.dart';

final aqui = InternetAddress.loopbackIPv4;
Yo gente(int i) => Yo('identificador-$i', ['Ana', 'Leo', 'Sam'][i], i);

Future<void> hasta(bool Function() f, String que) async {
  final r = Stopwatch()..start();
  while (!f()) {
    if (r.elapsed.inSeconds > 15) fail('No llega: $que');
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

/// La pantalla sin pantalla: cumple lo que llega y juega sola.
class Mano {
  Mano(this.d, int s) : z = Random(s) {
    d.addListener(_mira);
  }
  final Duelo d;
  final Random z;
  late Partida p;
  int vez = 0, compras = 0;
  bool sola = true, sellado = false;
  String _pedido = '';

  void _mira() {
    if (d.estado == null) return;
    if (vez != d.vez) {
      vez = d.vez;
      p = d.estado!;
      _pedido = '';
      sellado = false;
    }
    while (d.cola.isNotEmpty) {
      final (b, o) = d.cola.removeFirst();
      final antes = p.fase;
      p.hace(b, o);
      if (b == d.lado || p.fase != antes) _pedido = '';
      if (p.fase != antes) {
        compras = 0;
        sellado = false;
      }
      p.quien = d.lado;
    }
    if (sola) Future.microtask(juega);
  }

  void pide(Orden o) {
    if (_pedido.isNotEmpty) return;
    _pedido = '$o';
    d.pide(o);
  }

  void juega() {
    final b = d.lado;
    p.quien = b;
    if (_pedido.isNotEmpty || p.listos[b]) return;
    switch (p.fase) {
      case Fase.juega when p.arena.ganador == null:
        if (p.arena.turno != b) return;
        final m = piensa(p.arena, cabezas[0], z);
        pide(['mueve', m.$1, m.$2]);
      case Fase.subasta when !p.selladas:
        if (sellado) return;
        sellado = true;
        pide(['puja', z.nextInt(p.fondos[b] + 1)]);
      case Fase.tienda when p.salida.isNotEmpty:
        pide(['elige', z.nextInt(3)]);
      case Fase.tienda when compras++ < 6 && p.hayTirada:
        pide(['tira']);
      case Fase.tienda when p.oferta.any(p.hayCartucho):
        pide(['compra', p.oferta.firstWhere(p.hayCartucho).index]);
      case Fase.fin:
        return;
      default:
        pide(['listo']);
    }
  }
}

String foto(Partida p) => jsonEncode((p..quien = 0).aJson());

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
      expect(x.p.victorias, contains(Partida.rondasDuelo));
      a.pide(['otra']);
      b.pide(['otra']);
      await hasta(() => a.vez > n && b.vez > n, 'revancha');
      expect(a.marcador, b.marcador);
      expect(a.marcador[0] + a.marcador[1], n);
    }
  });
  test('un móvil con la versión anterior no entra, y se le dice por qué', () async {
    final (a, _) = await abre();
    final s = await Socket.connect(aqui, a.enPuerto!), llega = StringBuffer();
    addTearDown(s.destroy);
    s.listen((t) => llega.write(utf8.decode(t)), onError: (_) {});
    s.write('${jsonEncode({...gente(1).saludo, 'v': 1})}\n');
    await hasta(() => '$llega'.contains('la misma versión'), 'aviso');
    expect(a.estado, isNull);
  });
  test('la puja del otro no viaja hasta que están las dos', () async {
    final (a, x) = await abre();
    x.sola = false;
    final s = await Socket.connect(aqui, a.enPuerto!), llega = StringBuffer();
    addTearDown(s.destroy);
    s.listen((t) => llega.write(utf8.decode(t)), onError: (_) {});
    s.write('${jsonEncode(gente(1).saludo)}\n');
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
}
