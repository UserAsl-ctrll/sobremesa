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
