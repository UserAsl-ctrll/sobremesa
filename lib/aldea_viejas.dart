/// La aldea que hubo aquí antes. En los solares donde aún no habéis levantado nada quedan casas de otra gente, sin tejado y con helechos por dentro.
///
/// Solo se miran: no cambian las reglas. Al construir en un solar, su casa vieja desaparece. Las piezas salen de `herramientas/pintor/viejas.py`.
library;

import 'package:material_ui/material_ui.dart';

import 'aldea_pincel.dart';
import 'aldea_reglas.dart';

class Vieja {
  const Vieja(this.k, this.sitio, this.giro);

  /// Su número, que decide qué planta le toca.
  final int k;
  final Offset sitio;
  final double giro;

  /// Si no caben ella y lo que vaya en ese sitio.
  bool estorba(Punto p) => (p.x - sitio.dx).abs() <= 3.3 && (p.y - sitio.dy).abs() <= 3.3;
  String get pieza => 'l_vieja${k % plantas}';

  /// Cuántas plantas distintas hay pintadas.
  static const plantas = 6;

  /// Su valla de cuerda: qué trozo, dónde y con qué giro. Ninguna cierra del todo.
  Iterable<(String, Offset, double)> get cuerdas sync* {
    for (final (i, (o, g)) in const [(Offset(-.55, 2.0), 0.0), (Offset(2.05, .35), 1.57), (Offset(-2.05, -.3), 1.57)].indexed) {
      if (azarDe(k * 7 + i, 41) < .55) yield ('l_cuerda${(k + i) % 3}', o, g + (azarDe(k + i, 43) - .5) * .3);
    }
  }
}

final _hechas = <Terreno, List<Vieja>>{};

/// Las de esta partida. Siempre las mismas: lejos del fuego, de los caminos, del corral, de los árboles y de por donde irá el muro.
List<Vieja> viejasDe(Terreno t) => _hechas[t] ??= () {
      final r = <Vieja>[];
      for (var k = 1; k < parcelasDentro; k++) {
        // Las de abajo se apartan un poco de la calle: ahí va el columpio.
        final p = parcelas[k], o = Offset(p.x + (p.x < 28 ? -.8 : .8) * (p.y > 35 ? 1 : 0), p.y), dx = (p.x - 28).abs(), dy = (p.y - 28).abs();
        if (dx < 3.3 || dy < 1.8 && dx > 3 || dx > 9 || dy > 9 || (p.x - 29.75).abs() < 3.4 && (p.y - 36).abs() < 3.4) continue;
        if (azarDe(t.semilla + k * 13, 5) > .95 || r.any((v) => (v.sitio - o).distance < 4.3) || t.bosque.any((b) => b.$3 >= 0 && (Offset(b.$1, b.$2) - o).distance < 1.9)) continue;
        r.add(Vieja(r.length + t.semilla % Vieja.plantas, o, (azarDe(t.semilla + k, 9) - .5) * .5));
      }
      return r;
    }();

/// Las que siguen en pie: las que no tienen encima nada vuestro.
Iterable<Vieja> enPie(Aldea a) => viejasDe(a.terreno).where((v) => a.casas.every((h) => !v.estorba(h.sitio)));

/// Las que se están desmontando para hacer sitio a una obra, y cuánto queda de ellas.
Iterable<(Vieja, double)> cayendo(Aldea a) sync* {
  for (final h in a.casas) {
    if (h.hecha || h.avance >= Casa.limpiar) continue;
    for (final v in viejasDe(a.terreno)) {
      if (v.estorba(h.sitio)) yield (v, 1 - h.avance / Casa.limpiar);
    }
  }
}

/// Las cuerdas que aún bordean las calles: qué trozo, dónde y con qué giro.
Iterable<(String, Offset, double)> cuerdasDeCalle(Aldea a) sync* {
  for (final (i, (x, y, g)) in const <(double, double, double)>[(25.3, 33.8, 1.5), (30.8, 22.6, 1.62), (25.2, 20.2, 1.54), (30.9, 32.6, 1.6), (22.2, 29.9, .05), (34.6, 29.8, -.04), (21.4, 25.9, .03), (35, 26, -.05), (25.2, 41.6, 1.6), (30.9, 43.4, 1.5), (25.3, 14.4, 1.5), (30.8, 12.4, 1.62)].indexed) {
    final o = Offset(x, y);
    if (azarDe(a.semilla + i, 47) > .75 || a.casas.any((h) => (h.sitio.x - x).abs() < 2.7 && (h.sitio.y - y).abs() < 2.7)) continue;
    if (viejasDe(a.terreno).any((v) => (v.sitio - o).distance < 2.5) || a.terreno.bosque.any((b) => b.$3 >= 0 && (Offset(b.$1, b.$2) - o).distance < 1.7)) continue;
    yield ('l_cuerda${(i + a.semilla) % 3}', o, g);
  }
}
