// Mide La recortada: hasta dónde llega quien juega a ojo y quien piensa, y cuánto vale cada carta.
// dart run herramientas/recortada.dart [nivel] [partidas] [torpe|persona|ojo|piensa] [carta de regalo]
import 'dart:math';
import 'package:sobremesa/polvora_recortada_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart' show Ficha;

double nota(Recortada r) {
  if (r.paso == Paso.muerto) return -1000;
  if (r.paso != Paso.juega) return 500 + r.chalecos * 5;
  var n = r.chalecos * 14 + r.cartuchos * 1.5 + r.almas.length * 2.0;
  for (final p in r.piezas) {
    n -= p.vida * (p.f == Ficha.rey ? 5.0 : 2.0) + (p.f == Ficha.rey ? 0 : 1.5);
    if (p.f == Ficha.rey) n -= .8 * max((p.en ~/ r.ancho - r.rey ~/ r.ancho).abs(), (p.en % r.ancho - r.rey % r.ancho).abs());
  }
  return n - (r.peligro.contains(r.rey) ? 6 : 0);
}

/// `ruido` es lo que se equivoca al comparar: una persona ve si le van a dar, pero no adónde irá cada cual.
Accion elige(Recortada r, int hondo, Random z, double despiste, double ruido) {
  final l = r.acciones;
  if (z.nextDouble() < despiste) return l[z.nextInt(l.length)];
  final con = [for (final x in l) (nota(r.prueba(x)) + z.nextDouble() * ruido, x)]..sort((a, b) => b.$1.compareTo(a.$1));
  if (hondo < 2) return con.first.$2;
  var mejor = con.first.$2, m = -1e9;
  for (final (n, x) in con.take(5)) {
    final y = r.prueba(x);
    final v = y.paso != Paso.juega ? n : y.acciones.map((w) => nota(y.prueba(w))).reduce(max) + n * .2;
    if (v > m) (mejor, m) = (x, v);
  }
  return mejor;
}

void main(List<String> a) {
  final nivel = a.isEmpty ? 0 : int.parse(a[0]), n = a.length < 2 ? 40 : int.parse(a[1]), como = a.length < 3 ? 'ojo' : a[2], regalo = a.length < 4 ? null : Mia.values.asNameMap()[a[3]], castigo = a.length < 4 ? null : Suya.values.asNameMap()[a[3]];
  final z = Random(5), hasta = List.filled(Recortada.asaltos + 1, 0);
  var turnos = 0, asaltos = 0, tr = Stopwatch()..start(), hechas = 0, hund = 0;
  for (var s = 0; s < n && tr.elapsed.inSeconds < 50; s++) {
    var r = Recortada(s * 31 + 7, nivel);
    if (regalo != null) r = Recortada.deJson({...r.aJson(), 'm': [regalo.name], 'c': r.cartuchos + (regalo == Mia.cargador ? 1 : 0), 'ch': r.chalecos + (regalo == Mia.chaleco ? 2 : 0)});
    // Una carta suya de regalo se nota desde el segundo asalto: el primero ya está puesto.
    if (castigo != null) r.suyas.add(castigo);
    while (r.paso != Paso.muerto && r.paso != Paso.gana && r.turnos < 600) {
      if (r.paso == Paso.presenta) r.empieza();
      if (r.paso == Paso.trato) {
        hund += r.huecos.isEmpty ? 0 : 1;
        r.elige(z.nextInt(3));
        continue;
      }
      r.juega(elige(r, como == 'piensa' ? 2 : 1, z, const {'torpe': .25, 'persona': .06}[como] ?? 0, const {'torpe': 8.0, 'persona': 8.0}[como] ?? .5));
    }
    hechas++;
    final l = r.paso == Paso.gana ? 9 : r.asalto;
    hasta[l]++;
    turnos += r.turnos;
    asaltos += l;
  }
  print('nivel $nivel $como ${a.length < 4 ? '' : a[3]}: $hechas partidas, ganan ${hasta[9]}, media ${(asaltos / hechas).toStringAsFixed(2)} asaltos, ${(turnos / max(1, asaltos)).toStringAsFixed(1)} turnos por asalto, $hund con suelo hundido, caen en $hasta');
}
