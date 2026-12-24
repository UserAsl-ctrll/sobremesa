part of 'aldea_mapa.dart';

/// Las curiosidades: cosas sin sentido que aparecen en la nieve, una por día. No dan nada ni quitan nada.
///
/// Para añadir una basta con otra línea en `gracias`. Siempre al final: el orden dice qué día sale y cuáles has visto ya.
class Gracia {
  const Gracia(this.id, this.frase, this.figuras, {this.suelo, this.sitio, this.brilla = false});
  final String id;

  /// Lo que se lee al tocarla.
  final String Function(Aldea) frase;

  /// Lo que se ve en un momento dado: cada dibujo y dónde pone los pies, desde el centro. `tu` es hacia dónde estás.
  final List<(ui.Image, Offset)> Function(double t, Aldea a, Offset tu) figuras;

  /// Las marcas en la nieve, que no dan sombra.
  final void Function(Lienzo)? suelo;

  /// Su sitio, si no le vale uno cualquiera.
  final Punto Function(Aldea)? sitio;

  /// Se ve también a oscuras.
  final bool brilla;
}

final _cromos = <String, ui.Image>{};
ui.Image _cromo(String id, List<String> f, [Color? tapa]) => _cromos[id] ??= () {
      final l = Lienzo(f.map((x) => x.length).reduce(max) + 2, f.length + 2)..pon(f, 1, 1);
      if (tapa == null) l.contorno();
      return l.imagen();
    }();
List<String> _alReves(List<String> f) {
  final w = f.map((x) => x.length).reduce(max);
  return [for (final x in f) x.padRight(w, '.').split('').reversed.join()];
}

/// Las marcas se pintan en una hoja de 96 × 64, con el centro en medio.
const _hojaX = 48, _hojaY = 32;
const _marca = Color(0xFFC3D1DA);
void _rastro(Lienzo l, double x0, double y0, double x1, double y1) {
  final n = (Offset(x1 - x0, y1 - y0).distance / 4).floor();
  for (var k = 0; k <= n; k++) {
    l.caja(_hojaX + x0 + (x1 - x0) * k / n + (k.isEven ? 0 : 1), _hojaY + y0 + (y1 - y0) * k / n + (k.isEven ? 0 : 2), 2, 1, _marca);
  }
}

const _pinguino = ['..kkkk....', '.kkkwkk...', '.kkwkkoo..', '.kkkkkk...', '.rrrrr....', 'kkwwwwk...', 'kkwwwwk.m.', 'kkwwwwkmMm', '.kwwwwkMlM', '.kkwwkkMlM', '..oo.oomMm'];
const _yeti = ['...yyyy.......', '..yyyyyy......', '..wwwwwww.....', '..wkwkwww.....', '..wwdwwww...m.', '.wwwwwwwww.m..', 'wwwwwwwwwwm...', 'wwnwwwwwwMw...', 'wwnwwwwwm..w..', '.wwwwwww...w..', '.wwwnwww...w..', '..ddd.dd..kkkk'];
const _helado = ['BBBBBBBBBBBB', 'BwwBBBBBBBBb', 'BwBBvvvvBBBb', 'BBBBvkvkBBBb', 'BBBBvvvvBBBb', 'BBBBdddvvvBb', 'BBBBdddBBBBb', 'BBBBdddvvvBb', 'BBBBdddBBBwb', 'BBBBdBdBBwwb', 'BBBBkBkBBBBb', 'bbbbbbbbbbbb'];
const _sofa = ['..rrrrrrrr..', '.rrrrrrrrrr.', '.rrRrrrRrrr.', 'rrrrrrrrrrrr', 'rrRRRRRRRRrr', 'RRRRRRRRRRRR', '.m........m.'];
const _tele = ['.k...k.', '..k.k..', 'mmmmmmm', 'mBwBBgm', 'mwBBwdm', 'mmmmmmm', '.m...m.'], _tele2 = ['.k...k.', '..k.k..', 'mmmmmmm', 'mwBwBgm', 'mBBwBdm', 'mmmmmmm', '.m...m.'];
const _cartel = ['lllllllll', 'lkklklkkl', 'llklklkll', 'lkklklkkl', 'lllllllll', '....m....', '....m....'];
const _ovni = ['......BBBB......', '.....BwBBBB.....', '...gggggggggg...', '.ggyggyggyggygg.', '...dddddddddd...'];
const _clavado = ['b...b', 'b...b', 'bk.kb', '.d.d.', '.d.d.', '.ddd.', '.rrr.', '.rrr.'];
List<String> _semaforo(bool pasa) => [
      'ddddd', for (final (luz, k) in [(!pasa, 'r'), (false, 'y'), (pasa, 'v')]) ...[luz ? 'd$k$k${k}d' : 'dkkkd', luz ? 'd$k$k${k}d' : 'dkkkd'], 'ddddd', //
      for (var n = 0; n < 6; n++) '..d..', '.ddd.',
    ];

final gracias = <Gracia>[
  Gracia('ciervo', (_) => 'Te mira. Lleva así desde el martes.', (t, _, tu) => [(Gente.animal(Especie.ciervo, 0, paso: t % 6 > 5.7 ? 1 : 0, izquierda: tu.dx < 0), Offset.zero)], suelo: (l) => _rastro(l, -40, -18, -6, -1)),
  Gracia('esqui', (_) => 'Pasó por los dos lados del árbol. A la vez.', (_, _, _) => [(Maquetas.arbol(2, false), const Offset(-10, -8)), (_cromo('clavado', _clavado), const Offset(26, 14))], suelo: (l) {
    for (var k = -44; k < 24; k++) {
      final y = k * .5 + 2, abre = 1.6 + 5 * exp(-pow((k + 10) / 7, 2));
      l
        ..punto(_hojaX + k, _hojaY + y - abre, _marca)
        ..punto(_hojaX + k, _hojaY + y + abre, _marca);
    }
  }),
  Gracia('conejo', (_) => 'Dos orejas y una opinión sobre vuestra empalizada.', (t, _, _) {
    final sale = t % 7 < 4.5;
    return [(_cromo(sale ? 'orejas' : 'hoyo', sale ? const ['.x...x.', '.p...p.', '.x...x.', '.xxxxx.', '.xkxkx.', 'kkkkkkk', '.ddddd.'] : const ['.......', 'kkkkkkk', '.ddddd.']), Offset.zero)];
  }, suelo: (l) => _rastro(l, 40, -18, 8, -3)),
  Gracia('muneco', (a) => a.dia < 12 ? 'Un muñeco de nieve. Ayer estaba un poco más lejos.' : a.dia < 24 ? 'Cada mañana amanece más cerca. Nadie le ha visto andar.' : 'Ha llegado. No llama. Solo espera.', (_, _, _) => [(Dibujos.de('muneco'), Offset.zero)], sitio: (a) => Punto(29, a.muroB + 2.6 + max(0, 11 - a.dia * .45)), suelo: (l) => _rastro(l, -32, 16, -6, 3)),
  Gracia('pinguino', (_) => 'Le vendieron un billete al Polo Sur. Pide hablar con alguien.', (t, _, _) => [(t % 5 < 2.5 ? _cromo('ping', _pinguino) : _cromo('pingi', _alReves(_pinguino)), Offset.zero)], suelo: (l) => _rastro(l, 42, 14, 8, 1)),
  Gracia('sofa', (_) => 'SE VENDE. Poco uso. Motivo: fin del mundo.', (t, _, _) => [(_cromo('sofa', _sofa), const Offset(-13, 0)), ((t * 3).floor().isEven ? _cromo('tele', _tele) : _cromo('tele2', _tele2), const Offset(9, 7)), (_cromo('cartel', _cartel), const Offset(16, -8))]),
  Gracia('yeti', (_) => 'No pica nada. Lleva desde 1987.', (t, _, _) => [(_cromo('yeti', _yeti), Offset(0, t % 4 < .3 ? 1 : 0))], sitio: (_) => const Punto(11.5, 51.5)),
  Gracia('cabra', (_) => 'Sigue un rastro fresco. Es el suyo.', (t, _, _) {
    final g = t * .5;
    return [(Gente.animal(Especie.cabra, 0, paso: (t * 5).floor() % 2, izquierda: sin(g) > 0), Offset(cos(g) * 22, sin(g) * 11))];
  }, suelo: (l) {
    for (var k = 0; k < 34; k++) {
      final g = k * pi / 17, r = k.isEven ? 22 : 20;
      l.caja(_hojaX + cos(g) * r, _hojaY + sin(g) * r / 2, 2, 1, _marca);
    }
  }),
  Gracia('helado', (_) => 'Congelado el primer día. Ha parpadeado. ¿No?', (t, _, _) => [(t % 8 > 7.7 ? _cromo('helado2', [for (final f in _helado) f.replaceAll('vkvk', 'vvvk')]) : _cromo('helado', _helado), Offset.zero)]),
  Gracia('semaforo', (_) => 'El último semáforo. La gallina no piensa saltárselo.', (t, _, _) {
    final f = t % 12, pasa = f > 7, x = pasa ? min(1.0, (f - 7) / 3) : 0.0;
    return [(_cromo('sem$pasa', _semaforo(pasa)), const Offset(-15, -3)), (Gente.animal(Especie.gallina, 0, paso: pasa && x < 1 ? (t * 6).floor() % 2 : 0), Offset(-9 + x * 28, 4 + x * 2))];
  }, suelo: (l) {
    for (var k = 0; k < 5; k++) {
      l.caja(_hojaX - 3 + k * 5, _hojaY - 1, 3, 8, _marca);
    }
  }, brilla: true),
  Gracia('angel', (_) => 'Un ángel de nieve. El de al lado pesa trescientos kilos.', (_, _, _) => const [], suelo: (l) {
    for (final (x, k) in const [(-24.0, 1.0), (14.0, 2.6)]) {
      Color? tono(double u, double v) => u * u + v * v > .7 ? _marca : const Color(0xFFE6EDF1);
      l
        ..elipse(_hojaX + x - 4 * k, _hojaY - 1, 4 * k, 3 * k, tono)
        ..elipse(_hojaX + x + 4 * k, _hojaY - 1, 4 * k, 3 * k, tono)
        ..elipse(_hojaX + x, _hojaY + 4 * k, 3.4 * k, 3 * k, tono)
        ..elipse(_hojaX + x, _hojaY - 3.4 * k, 1.5 * k, 1.4 * k, tono);
    }
  }),
  Gracia('ovni', (a) => a.noche ? 'Prueban con la cabra. La cabra, tranquila.' : 'Un círculo perfecto. Esta noche, a mirar.', (t, a, _) => a.noche ? [(_cromo('ovni', _ovni), Offset(sin(t) * 2, -34 + sin(t * 1.7) * 2)), (Gente.animal(Especie.cabra, 0), Offset(sin(t) * 2, -10 + sin(t * .9) * 7))] : const [], suelo: (l) {
    l.elipse(_hojaX * 1.0, _hojaY * 1.0, 24, 12, (u, v) {
      final d = u * u + v * v;
      return d > .78 || d > .3 && d < .46 ? _marca : null;
    });
  }, brilla: true),
];

final _hojas = <String, ui.Image>{};
ui.Image? _hojaDe(Gracia g) => g.suelo == null ? null : _hojas[g.id] ??= () {
      final l = Lienzo(_hojaX * 2, _hojaY * 2);
      g.suelo!(l);
      return l.imagen();
    }();

/// Las que ya han salido, y dónde.
List<(int, Gracia, Punto)> _aLaVista(Mundo m) => [
      for (final (k, g) in gracias.indexed)
        if (m.lejos || m.a.dia > k) (k, g, g.sitio?.call(m.a) ?? _claro(m.semilla, k)),
    ];

/// Un claro del bosque para la curiosidad `k`: sin árboles encima ni delante, fuera del muro más grande. Siempre el mismo.
Punto _claro(int semilla, int k) => (_claros[semilla] ??= () {
      final r = <Punto>[], bosque = bosqueDe(semilla);
      for (var n = 0; n < gracias.length; n++) {
        var mejor = const Punto(28, 46), nota = -1e9;
        for (var i = 0; i < 260; i++) {
          final g = (n * .618 + i * .0131) * 2 * pi, d = 17 + i * 7 % 23 * .6, p = Punto(28 + cos(g) * d, 28 + sin(g) * d);
          if (p.x < 3 || p.y < 3 || p.x > 53 || p.y > 53 || p.x > 11.5 && p.x < 44.5 && p.y > 11.5 && p.y < 44.5) continue;
          if (lago(p.x, p.y) < 1.35 || relieve(p.x, p.y) > 0 || relieve(p.x + 1.5, p.y + 1.5) > 0 || p.a(ruinas) < 9 || p.x > 38 && p.y < 18 || p.a(cantera) < 5 || p.a(const Punto(47, 47)) < 5.5 || (p.x - 28).abs() < 3.4 || p.y > 38 && p.x > 26 && p.x < 34 || (p.y - 28).abs() < 3) continue;
          if (r.any((q) => q.a(p) < 6)) continue;
          // Cuantos menos árboles lo tapen, mejor.
          var malo = 0.0;
          for (final (x, y, t) in bosque) {
            if (t < 0) continue;
            final u = ((x - y) - (p.x - p.y)).abs() * 8, v = ((x + y) - (p.x + p.y)) * 4;
            if (u < 34 && v > -14 && v < 60) malo += u < 20 && v > 0 && t < 5 && v < Maquetas.alturas[t] ? 5 : 1;
          }
          final gana_ = -malo * 3 - i * .01 - ((p.x - p.y).abs() > 20 ? 1.5 : 0);
          if (gana_ > nota) {
            nota = gana_;
            mejor = p;
          }
        }
        r.add(mejor);
      }
      return r;
    }())[k];
final _claros = <int, List<Punto>>{};
