/// Crea las 24 mesas de «Eres lo que comiste» y se queda con las mejores de miles.
/// Uso: dart run herramientas/mesas.dart 0 1 2 … (solo enseña esas mesas; sin números, las crea todas) [s=segundos por mesa]
/// Sin números escribe assets/mesas.json. Los textos van aparte, en assets/menu.json: no se tocan.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sobremesa/menu_reglas.dart';

const p = Pieza.peon, c = Pieza.caballo, a = Pieza.alfil, t = Pieza.torre, d = Pieza.dama, r = Pieza.rey;

/// Qué se pide a cada mesa. `falsas`: (lo que es, lo que parece).
typedef Pedido = ({Pieza plato, List<Pieza> tipos, int piezas, int rondas, List<(Pieza, Pieza)> falsas, (int, int) par, int bocados, String clave, bool peones});
Pedido _m(Pieza plato, List<Pieza> tipos, int piezas, (int, int) par, int bocados, {int rondas = 0, List<(Pieza, Pieza)> falsas = const [], String clave = '', bool peones = false}) =>
    (plato: plato, tipos: tipos, piezas: piezas, rondas: rondas, falsas: falsas, par: par, bocados: bocados, clave: clave, peones: peones);

final pedidos = [
  // Aperitivo: moverse, comer, digerir y no ponerse a tiro.
  _m(t, [a, t], 2, (3, 4), 2, peones: true),
  _m(a, [t, a], 3, (4, 5), 3),
  _m(c, [t, a, c], 4, (5, 6), 3),
  _m(p, [t, a, c, p], 5, (6, 8), 3),
  // Entrante: hay que ir disfrazado.
  _m(a, [t, a], 4, (6, 8), 3, clave: 'disfraz', peones: true),
  _m(t, [t, a, c], 5, (6, 9), 3, clave: 'disfraz'),
  _m(c, [t, a, c], 5, (7, 10), 4, clave: 'disfraz'),
  _m(d, [t, a, c, d], 6, (8, 12), 4, clave: 'disfraz'),
  // Primero: rondas.
  _m(p, [t, a, c], 4, (6, 9), 3, rondas: 1, clave: 'rondas', peones: true),
  _m(a, [t, a, c], 5, (7, 10), 3, rondas: 1, clave: 'rondas'),
  _m(t, [t, a, c, p], 5, (8, 12), 4, rondas: 2, clave: 'rondas'),
  _m(c, [t, a, c, d], 6, (8, 13), 4, rondas: 2, clave: 'rondas'),
  // Segundo: piezas disfrazadas.
  _m(t, [t, a], 4, (6, 9), 3, falsas: [(c, a)], clave: 'falsas', peones: true),
  _m(p, [a, c, t], 5, (7, 11), 3, falsas: [(t, p)], clave: 'falsas'),
  _m(a, [t, a, c], 5, (7, 12), 4, rondas: 1, falsas: [(a, t)], clave: 'falsas'),
  _m(d, [t, a, c, d], 6, (8, 13), 4, rondas: 1, falsas: [(c, t), (t, a)], clave: 'falsas'),
  // Postre: el mantel.
  _m(c, [t, a, c], 4, (6, 10), 3, rondas: 1, clave: 'mantel', peones: true),
  _m(a, [t, a, c], 5, (7, 11), 3, clave: 'mantel'),
  _m(p, [t, a, c, d], 6, (8, 13), 4, rondas: 1, clave: 'mantel'),
  _m(t, [t, a, c, r], 6, (7, 12), 3, clave: 'rey'),
  // Sobremesa: todo junto.
  _m(p, [t, a, c, d], 6, (8, 14), 4, rondas: 2, clave: 'mantel', peones: true),
  _m(a, [t, a, c, d], 6, (8, 14), 4, rondas: 1, falsas: [(c, t)], clave: 'falsas mantel'),
  _m(t, [t, a, c, d], 7, (9, 16), 4, rondas: 2, falsas: [(a, c)], clave: 'falsas mantel'),
  _m(d, [t, a, c, p], 7, (9, 16), 4, rondas: 2, clave: 'corona'),
];

Mesa? azar(Random z, Pedido q) {
  final mantel = q.clave.contains(RegExp('mantel|corona')), dentro = [for (var i = 0; i < casillas; i++) if (!esMantel(i)) i]..shuffle(z), cosas = <int>[];
  int saca() => dentro.removeLast();
  for (var k = 2 + z.nextInt(5); k > 0; k--) {
    cosas.add(saca());
  }
  final inicio = saca(), corona = q.clave == 'corona';
  Pieza una() => q.tipos[z.nextInt(q.tipos.length)];
  final clases = <(Pieza, Pieza)>[(q.plato, q.plato), ...q.falsas];
  while (clases.length < q.piezas) {
    final x = una();
    // Una sola dama y un solo rey de guardia: con dos no queda sitio para nadie.
    if ((x == d || x == r) && clases.any((k) => k.$1 == x)) continue;
    clases.add((x, x));
  }
  if (q.clave == 'rey' && !clases.any((k) => k.$1 == r)) return null;
  final sitios = [for (final _ in clases) saca()], guardias = <Guardia>[for (final (i, k) in clases.indexed) Guardia(k.$1, k.$2, [sitios[i]])];
  final m = Mesa(inicio, corona ? r : (q.peones ? p : una()), corona ? r : (q.peones ? p : una()), guardias, cosas, mantel: mantel), e = Estado.de(m);
  // Rondas: de una a tres casillas más, y vuelta al principio.
  final andan = [for (var i = q.plato == p && z.nextBool() ? 0 : 1; i < guardias.length; i++) if (guardias[i].tipo != r) i]..shuffle(z);
  if (q.falsas.isNotEmpty && q.rondas > 0) andan..remove(1)..insert(0, 1);
  for (final g in andan.take(q.rondas)) {
    final ruta = [guardias[g].ruta.first], n = 2 + z.nextInt(3);
    while (ruta.length < n) {
      final op = [for (final x in e.alcance(ruta.last, guardias[g].tipo, comiendo: false)) if (e.quien(x) == null && x != inicio && !ruta.contains(x)) x];
      if (op.isEmpty) return null;
      // En el mantel interesa que alguna ronda se salga: es la pista.
      final fuera = op.where(esMantel).toList();
      ruta.add(mantel && fuera.isNotEmpty && z.nextInt(3) > 0 ? fuera[z.nextInt(fuera.length)] : op[z.nextInt(op.length)]);
    }
    if (!e.alcance(ruta.last, guardias[g].tipo, comiendo: false).contains(ruta.first)) return null;
    if (guardias.any((x) => x != guardias[g] && x.ruta.any(ruta.contains))) return null;
    guardias[g] = Guardia(guardias[g].tipo, guardias[g].parece, ruta);
  }
  if (e.mordisco != null) return null;
  return m;
}

/// ¿Sale ganando quien sigue este camino en la mesa de verdad?
bool llega(Mesa m, List<int> camino) {
  var e = Estado.de(m);
  for (final x in camino) {
    final n = e.jugadas.contains(x) ? e.juega(x) : null;
    if (n == null || n.ganado) return n != null;
    e = n;
  }
  return false;
}

/// Nota de una mesa, o nada si no cumple el pedido.
(double, Mesa)? nota(Mesa m, Pedido q) {
  final s = Estado.de(m).salida;
  if (s == null || s.length < q.par.$1 || s.length > q.par.$2) return null;
  final formas = <Pieza>{m.ahora}, comidas = <int>{};
  var e = Estado.de(m), rojos = 0;
  for (final x in s) {
    if (e.quien(x) case final g?) comidas.add(g);
    rojos += min(3, e.jugadas.where((y) => e.juega(y) == null).length);
    e = e.juega(x)!;
    formas.add(e.ahora);
  }
  if (comidas.length < q.bocados) return null;
  // Lo que esta mesa enseña tiene que hacer falta de verdad.
  bool sin(Mesa m, [Reglas r = const Reglas()]) => Estado.de(m, reglas: r).salida == null;
  if (q.clave == 'disfraz' && !sin(m, const Reglas(disfraz: false))) return null;
  if (q.clave == 'rey' && !sin(m, const Reglas(reyMuerde: true))) return null;
  if (q.clave.contains('mantel') && !sin(m.como(mantel: false))) return null;
  if (q.clave.contains('mantel') && q.rondas > 0 && !m.guardias.any((g) => g.ruta.any(esMantel))) return null;
  var extra = 0.0;
  if (q.clave == 'rondas') {
    final quieto = Estado.de(m, reglas: const Reglas(rondas: false)).salida;
    if (quieto != null && llega(m, quieto)) return null;
  }
  if (q.clave.contains('falsas')) {
    final ve = Estado.de(m.aparente).salida;
    if (ve != null && llega(m, ve)) return null;
    if (ve == null) extra += 4;
    // La primera vez hay que comérsela: el estómago dice la verdad.
    if (m.guardias.length == 4 && !comidas.contains(1)) return null;
  }
  // Cuántas piezas importan: sin las demás, la mesa se resolvería en las mismas jugadas.
  var importan = 0;
  for (var g = 1; g < m.guardias.length; g++) {
    final x = Estado(m, m.inicio, m.ahora, m.luego, [for (var i = 0; i < m.guardias.length; i++) i == g ? -1 : 0]).salida;
    if (x == null || x.length != s.length) importan++;
  }
  return (importan * 3.0 / (m.guardias.length - 1) * 2 + formas.length * 1.2 + comidas.length * .8 + rojos / s.length * 1.5 + s.length * .15 + extra, m.como(par: s.length));
}

void main(List<String> args) {
  final f = File('assets/mesas.json'), l = f.existsSync() ? jsonDecode(f.readAsStringSync()) as List : List<dynamic>.filled(pedidos.length, null);
  final seg = int.parse(args.firstWhere((x) => x.startsWith('s='), orElse: () => 's=20').substring(2)), cuales = [for (final x in args) ?int.tryParse(x)];
  for (final i in cuales.isEmpty ? [for (var k = 0; k < pedidos.length; k++) k] : cuales) {
    final z = Random(i * 7919 + seg), reloj = Stopwatch()..start();
    (double, Mesa)? mejor;
    var n = 0, ok = 0;
    while (reloj.elapsed.inSeconds < seg || mejor == null && reloj.elapsed.inSeconds < seg * 3) {
      n++;
      final m = azar(z, pedidos[i]), x = m == null ? null : nota(m, pedidos[i]);
      if (x == null) continue;
      ok++;
      if (mejor == null || x.$1 > mejor.$1) mejor = x;
    }
    if (mejor == null) {
      stdout.writeln('mesa $i: ninguna de $n');
      continue;
    }
    stdout.writeln('mesa $i: $ok buenas de $n, nota ${mejor.$1.toStringAsFixed(1)}, ${mejor.$2.par} jugadas');
    // Con números no escribe: así se pueden buscar varias a la vez y juntar las líneas JSON.
    if (cuales.isNotEmpty) stdout.writeln('JSON $i ${jsonEncode(mejor.$2.aJson())}');
    l[i] = mejor.$2.aJson();
  }
  if (cuales.isEmpty) f.writeAsStringSync('[\n${l.map(jsonEncode).join(',\n')}\n]\n');
}
