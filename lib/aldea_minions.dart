/// Todo lo que anda por el mapa de Empalizada: su gente, los animales y las tres plagas. Fichas vistas desde arriba, en casillas.
///
/// Las piezas se pintan en `herramientas/pintor/gente.py` mirando a la derecha. A la gente se la conoce por el color del abrigo, el traje
/// y el gorro: van juntos en una estampa por persona. Las piernas, los brazos y la herramienta van aparte y se mueven; el codo se dobla solo.
/// Para un oficio nuevo basta un caso en `gorro`, `traje` y `util` de `gente.py`, y su color en `ropa`. La cara está en `aldea_retrato`.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_colores.dart';
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';

const _bobos = [Color(0xFFD8434E), Color(0xFF4E8CC4), Color(0xFF58A878), Color(0xFFE48FAB)];

/// Lo que hace falta saber de alguien para dibujarle.
class Pinta {
  const Pinta(this.piel, this.pelo, this.abrigo, {this.oficio, this.corte = 0, this.lider = false, this.gorro});
  factory Pinta.de(Persona p) => Pinta(
        p.enferma || p.mordida >= 0 ? const Color(0xFFA9C98A) : pieles[p.id * 3 % 4],
        pelos[peloDe(p)],
        p.menor ? const Color(0xFFE0B04C) : p.oficio == null ? const Color(0xFF7D869B) : ropa[p.oficio]!,
        oficio: p.menor ? null : p.oficio,
        corte: p.id * 7 % 4,
        gorro: p.menor ? _bobos[p.id % 4] : null,
      );
  factory Pinta.tuya(int color) => Pinta(pieles[1], pelos[1], abrigos[color % abrigos.length], lider: true);
  final Color piel, pelo, abrigo;
  final Oficio? oficio;
  final int corte;
  final bool lider;

  /// El gorro de los niños, con su pompón.
  final Color? gorro;
  /// El color del abrigo, con un poco de tierra: así casa con el mapa.
  Color get tela => mezcla(abrigo, const Color(0xFF75624E), .16);
  String get clave => '${piel.toARGB32()}.${pelo.toARGB32()}.${abrigo.toARGB32()}.${oficio?.index}.$corte.$lider.${gorro?.toARGB32()}';
  double get talla => gorro != null ? .74 : lider ? 1.12 : 1;
}

/// Lo que se está haciendo con el cuerpo. Todas siguen a `golpe`, de 0 a 1: el brazo que cae, el empujón, la bola que sale de la mano.
enum Pose { pie, golpea, agachada, sentada, empuja, tira, puno, lanza, herida }

/// Lo que se agarra con las dos manos, lo que se clava de frente y lo que se apunta.
const _dosManos = {'lenador', 'cantero', 'constructor', 'herrero', 'hogar', 'pescador', 'hacha', 'palo'}, _pincha = {'guardia', 'lanza'}, _apunta = {'cazador', 'arco', 'ballesta', 'mosquete'};

/// El torso con su traje, y la cabeza con su gorro. Van juntos en una estampa por persona.
Estampa _ficha(Pinta p) => Estampa('ficha${p.clave}', const Rect.fromLTRB(-.74, -.62, .56, .62), 120, (c) {
      const o = Offset.zero;
      if (p.lider) c.pieza('f_traje_capa', o, filtro: tinte(oscuro(p.tela, .12)));
      c
        ..pieza('f_cuerpo', o, filtro: tinte(p.tela))
        ..pieza('f_traje_${p.lider ? 'lider' : p.oficio?.name ?? 'nadie'}', o)
        ..pieza('f_cara', o, filtro: tinte(claro(p.piel, .1)));
      if (p.lider || p.oficio == null || const {Oficio.inventor, Oficio.educador, Oficio.constructor, Oficio.explorador}.contains(p.oficio)) c.pieza('f_pelo${p.corte}', o, filtro: tinte(p.pelo));
      if (p.lider) {
        c.pieza('f_gorro_corona', o);
      } else if (p.gorro != null) {
        c.pieza('f_gorro_bobo', o, filtro: tinte(p.gorro!));
      } else if (p.oficio != null) {
        c.pieza('f_gorro_${p.oficio!.name}', o);
      }
    });

/// La sombra de quien anda: redonda, blanda y pegada al cuerpo.
Estampa get _corro => Estampa('corro', const Rect.fromLTRB(-.5, -.5, .5, .5), 60, (c) => c.drawCircle(Offset.zero, .5, Paint()..shader = ui.Gradient.radial(Offset.zero, .5, const [Color(0x700C0F1E), Color(0x660C0F1E), Color(0x000C0F1E)], const [0, .8, 1])));
void _sombraFicha(Canvas c, Offset o, double e) => _corro.pon(c, o + caida * (.16 * e), esc: e);

/// Un brazo entero, del hombro de ese lado (`s`) hasta la mano. El codo se dobla solo, hacia fuera.
/// Primero va la línea de toda la manga y luego la tela: así el codo no tiene costura.
void _brazo(Canvas c, double s, Offset mano, Pinta p, {double? giro, bool abierta = false, double cae = 0}) {
  const l1 = .215, l2 = .245;
  final h = Offset(-.01 - cae, s * .275), v = mano - h, d = v.distance.clamp(.09, l1 + l2 - .002), m = h + Offset.fromDirection(v.direction, d);
  final a = v.direction + s * acos(((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)).clamp(-1.0, 1.0)), codo = h + Offset.fromDirection(a, l1), b = (m - codo).direction, manga = tinte(p.tela);
  c.en(m, () => c.pieza(abierta ? 'f_palma' : 'f_puno', Offset.zero, filtro: tinte(claro(p.piel, .1))), giro: giro ?? b, sx: 1, sy: s);
  c
    ..pieza('f_brazo_l', h, giro: a)
    ..pieza('f_ante_l', codo, giro: b)
    ..pieza('f_brazo', h, giro: a, filtro: manga)
    ..pieza('f_ante', codo, giro: b, filtro: manga);
}

/// Las dos piernas. La que va delante enseña la punta de la bota; la de atrás, la suela.
void _piernas(Canvas c, double? anda, bool corre, {bool dobladas = false}) {
  final paso = anda == null ? 0.0 : sin(anda), largo = corre ? .36 : .27;
  for (final s in const [-1.0, 1.0]) {
    final x = paso * s;
    if (dobladas) {
      c.pieza('f_pierna', Offset(.16, s * .13), giro: s * .16);
    } else if (anda == null) {
      c.pieza('f_pierna', Offset(s > 0 ? .06 : -.02, s * .13), giro: s * .18);
    } else {
      x >= 0 ? c.pieza('f_pierna', Offset(x * largo - .03, s * .115)) : c.pieza('f_talon', Offset(x * largo + .03, s * .115));
    }
  }
}

/// Una raya de aire: gorda por el medio y fina en las puntas, del ángulo `a` al `b`.
void _estela(Canvas c, double a, double b, double r, double g, double alfa) {
  final p = Path();
  for (var i = 0; i <= 12; i++) {
    final q = Offset.fromDirection(a + (b - a) * i / 12, r);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  for (var i = 12; i >= 0; i--) {
    final q = Offset.fromDirection(a + (b - a) * i / 12, r - g * sin(pi * i / 12));
    p.lineTo(q.dx, q.dy);
  }
  c.drawPath(p..close(), Paint()..color = Colors.white.withValues(alpha: alfa));
}

/// El rastro de un golpe, en el aire: dos rayas blancas por donde ha pasado el brazo.
void _tajo(Canvas c, double a, double golpe, double r) {
  if (golpe < .2) return;
  final f = (1.35 - golpe).clamp(.0, 1.0), l = 1.35 * golpe;
  _estela(c, a - .1, a - .1 - l, r, .11, f);
  _estela(c, a - .3, a - .2 - l * .7, r + .1, .06, f * .85);
}

/// Una persona en `o`, mirando hacia `giro` (0 es la derecha; pi / 2, hacia abajo). `anda` es la fase del paso, o nada si está quieta.
/// `golpe` va de 0, con el brazo en alto, a 1, ha caído. `alto`, lo que salta. `fuego`, de 0 a 1, lo que queda del fogonazo.
void minion(Canvas c, Offset o, Pinta p, {double giro = pi / 2, double? anda, bool corre = false, Pose pose = Pose.pie, double golpe = 0, double fuego = 0, Oficio? util, Arma? arma, String lleva = '', double alto = 0, double esc = 1, bool sombra = true, Color? panuelo}) {
  final e = p.talla * esc, paso = anda == null ? 0.0 : sin(anda), sentada = pose == Pose.sentada, que = arma?.name ?? util?.name, ruedas = lleva == 'piedra' || lleva == 'hierro';
  if (sombra) _sombraFicha(c, o + caida * alto, e);
  c.en(o, () {
    if (ruedas) {
      c
        ..pieza('f_carretilla', const Offset(.42, 0))
        ..pieza('f_carga_$lleva', const Offset(.88, 0), esc: .92);
    }
    _piernas(c, anda, corre, dobladas: sentada);
    // El tronco acompaña al brazo que trabaja.
    final trabaja = pose == Pose.golpea && que != null, tira = 1.15 - golpe * 1.5, apunta = que != null && _apunta.contains(que);
    final inclina = switch (pose) { Pose.agachada => .05, Pose.empuja => .07 + golpe * .04, Pose.tira => -.06 - golpe * .05, Pose.herida => -.1 * (1 - golpe), Pose.puno => golpe * .1, _ => corre && anda != null ? .06 : 0.0 };
    final tuerce = switch (pose) {
      Pose.puno => .45 - golpe * .8,
      Pose.lanza => .7 - golpe * 1.2,
      Pose.herida => .3 * (1 - golpe),
      _ => trabaja && !apunta && !_pincha.contains(que) ? tira * .45 : paso * (corre ? .14 : .07),
    };
    c.en(Offset(inclina, 0), () {
      if (pose == Pose.empuja || ruedas) {
        for (final s in const [-1.0, 1.0]) {
          _brazo(c, s, Offset(ruedas ? .4 : .42 + golpe * .03, s * (ruedas ? .18 : .2)), p, giro: ruedas ? 0 : -s * .12, abierta: !ruedas);
        }
      } else if (pose == Pose.tira) {
        // Las dos manos, una delante de la otra, en la cuerda.
        if (que != null) c.pieza('f_util_$que', Offset(.36 - golpe * .06, 0));
        _brazo(c, 1, Offset(.5 - golpe * .09, .05), p, giro: 0);
        _brazo(c, -1, Offset(.41 - golpe * .09, -.05), p, giro: 0);
      } else if (pose == Pose.puno) {
        _tajo(c, .08, golpe, .66);
        _brazo(c, 1, Offset(.12 + golpe * .42, .26 - golpe * .02), p);
        _brazo(c, -1, Offset(.26 - golpe * .1, -.24), p);
      } else if (pose == Pose.lanza) {
        _brazo(c, 1, Offset(-.1 + golpe * .52, .42 - golpe * .3), p, abierta: golpe > .5);
        _brazo(c, -1, Offset(.36 - golpe * .3, -.24 - golpe * .1), p, abierta: true);
      } else if (pose == Pose.herida) {
        // Se dobla y se tapa.
        _brazo(c, 1, const Offset(.24, .1), p, abierta: true);
        _brazo(c, -1, Offset(.12, -.46 + golpe * .08), p, abierta: true);
      } else if (lleva.isNotEmpty) {
        c.pieza('f_carga_$lleva', const Offset(.36, 0));
        for (final s in const [-1.0, 1.0]) {
          _brazo(c, s, Offset(.38, s * .21), p, giro: -s * .5, abierta: true);
        }
      } else if (apunta) {
        final arco = que == 'arco' || que == 'cazador', m = trabaja ? Offset(arco ? .4 : .32 - fuego * .07, .04) : const Offset(.3, .2), g = trabaja ? 0.0 : -.45;
        c.pieza('f_util_$que', m, giro: g);
        if (fuego > 0) c.pieza('f_fogonazo', m + Offset.fromDirection(g, .86), giro: g, esc: .7 + fuego * .5, alfa: min(1, fuego * 2));
        _brazo(c, arco ? -1 : 1, m, p, giro: g);
        _brazo(c, arco ? 1 : -1, m + Offset.fromDirection(g, arco ? (trabaja ? -.08 - .12 * (1 - golpe) : -.06) : .24), p, giro: g);
      } else if (trabaja) {
        final clava = _pincha.contains(que) || que == 'cuchillo', a = clava ? .12 : tira * .55, m = Offset.fromDirection(a, clava ? .2 + golpe * .22 : .39);
        c.pieza('f_util_$que', m, giro: a);
        _brazo(c, 1, m, p, giro: a);
        _brazo(c, -1, que == 'cuchillo' ? const Offset(.2, -.3) : clava ? m + Offset.fromDirection(a, .12) : _dosManos.contains(que) ? Offset.fromDirection(a, .2) : Offset(.22, -.32 + golpe * .1), p, giro: que != 'cuchillo' && (clava || _dosManos.contains(que)) ? a : null);
        if (!clava && _dosManos.contains(que)) _tajo(c, a, golpe, .92);
      } else if (que != null) {
        final m = Offset(.29 + paso * .04, .29);
        c.pieza('f_util_$que', m, giro: -.3);
        _brazo(c, 1, m, p, giro: -.3);
        _brazo(c, -1, Offset(.14 - paso * .2, -.38), p);
      } else {
        for (final s in const [-1.0, 1.0]) {
          final bajo = sentada || pose == Pose.agachada;
          // Al correr, los codos van doblados y las manos suben hasta el pecho.
          _brazo(c, s, bajo ? Offset(sentada ? .35 : .4 + golpe * .05 * s, s * .15) : anda == null ? Offset(.16, s * .37) : Offset(.1 - paso * s * (corre ? .32 : .26), s * (corre ? .32 : .37)), p, abierta: bajo);
        }
      }
      _ficha(p).pon(c, Offset.zero);
      if (panuelo != null) {
        c
          ..drawArc(Rect.fromCircle(center: Offset.zero, radius: .25), 2.2, 1.9, false, raya(tinta, .1))
          ..drawArc(Rect.fromCircle(center: Offset.zero, radius: .25), 2.2, 1.9, false, raya(panuelo, .062));
      }
    }, giro: tuerce);
  }, giro: giro + paso * .04, sx: e * (1 + alto * .5));
}

/// Quien ha caído de espaldas, con los brazos y las piernas abiertos. `giro` es hacia donde miraba: los pies quedan a ese lado.
/// `t` va de 0, aún de pie, a 1, en el suelo. El gorro se le va por el otro lado.
void tumbado(Canvas c, Offset o, Pinta p, {double giro = pi / 2, double t = 1, double esc = 1, double alfa = 1}) {
  final e = p.talla * esc, k = Curves.easeOutBack.transform(t.clamp(0, 1)), q = Curves.easeOut.transform(t.clamp(0, 1));
  if (alfa < 1) c.saveLayer(Rect.fromCircle(center: o, radius: 2 * e), Paint()..color = Colors.white.withValues(alpha: alfa));
  _corro.pon(c, o - Offset.fromDirection(giro, .2 * q * e) + caida * (.12 * e), esc: e * 1.25);
  c.en(o - Offset.fromDirection(giro, .28 * q * e), () {
    for (final s in const [-1.0, 1.0]) {
      c.pieza('f_pierna', Offset(.2, s * .1), giro: s * (.12 + .3 * k) + (s > 0 ? .12 : 0));
    }
    _brazo(c, 1, Offset(.2, .3 + .32 * k), p, abierta: true, cae: .05);
    _brazo(c, -1, Offset(.1 - .34 * k, -.32 - .3 * k), p, abierta: true, cae: .05);
    c
      ..pieza('f_pecho', Offset.zero, filtro: tinte(p.tela))
      ..pieza('f_cinto', Offset.zero)
      ..pieza('f_dormida', const Offset(-.33, .01), giro: .16, filtro: tinte(claro(p.piel, .1)))
      ..pieza('f_sueno${p.corte}', const Offset(-.33, .01), giro: .16, filtro: tinte(p.pelo));
    final g = p.lider ? 'corona' : p.gorro != null ? 'bobo' : p.oficio?.name;
    if (g != null) c.pieza('f_gorro_$g', Offset(-.3 - .42 * q, -.3 * q), giro: -1.9 * q, filtro: p.gorro == null ? null : tinte(p.gorro!));
  }, giro: giro, sx: e);
  if (alfa < 1) c.restore();
}

/// Alguien durmiendo boca arriba, con la cara al aire. En cama solo asoma la cabeza sobre la almohada; al raso, metido en su saco. `respira`, de 0 a 1.
void durmiente(Canvas c, Offset o, Pinta p, {bool saco = false, bool vuelta = false, double respira = 0}) {
  if (saco) {
    c
      ..sombraDe('f_saco', o, esc: p.talla, alfa: .5)
      ..pieza('f_saco', o, esc: p.talla * (1 + respira * .02), vuelta: vuelta, filtro: tinte(mezcla(p.abrigo, const Color(0xFFB0A590), .35)));
  }
  final h = o + Offset((saco ? -.33 : -.12) * (vuelta ? -1 : 1), 0), e = p.talla * (.92 + respira * .015), g = vuelta ? pi : 0.0;
  c
    ..pieza('f_dormida', h, giro: g, esc: e, filtro: tinte(claro(p.piel, .1)))
    ..pieza('f_sueno${p.corte}', h, giro: g, esc: e, filtro: tinte(p.pelo));
}

// ---------------------------------------------------------------- Las plagas

const _saqueador = Pinta(Color(0xFFDDAE86), Color(0xFF24242E), Color(0xFF3A3346));

/// Lo que viene de noche. `plaga`: 0 muertos, 1 setas, 2 bichos, como en `Plaga`.
void criatura(Canvas c, Offset o, Muerto tipo, int plaga, int id, {double giro = pi / 2, double anda = 0, double esc = 1, double golpe = 0}) {
  if (tipo == Muerto.saqueador) {
    return minion(c, o, _saqueador, giro: giro, anda: anda, corre: true, arma: id.isEven ? Arma.hacha : Arma.cuchillo, pose: golpe > 0 ? Pose.golpea : Pose.pie, golpe: golpe, esc: esc, panuelo: const Color(0xFF231E2C));
  }
  final e = esc * tallaDe(tipo), paso = sin(anda), n = tipo == Muerto.normal ? 'andante${id % 3}' : '${tipo.name}0', que = 'f_${const ['muerto', 'seta', 'bicho'][plaga]}_$n';
  if (Estampa.sombraDe(que) != null) _sombraFicha(c, o, e * (plaga == 0 ? 1 : 1.2));
  c.en(o, () {
    if (plaga == 2) {
      // Seis patas que se cruzan, y el bicho encima.
      for (final s in const [-1.0, 1.0]) {
        for (var k = 0; k < 3; k++) {
          c.en(Offset(.12 - k * .2, s * .12), () => c.pieza('f_pata', Offset.zero), giro: s * (.75 + k * .5 + sin(anda + k * 2.1 + s) * .22), sx: 1, sy: s);
        }
      }
    } else {
      _piernas(c, anda, tipo == Muerto.corredor);
    }
    c.pieza(que, Offset(golpe * .14, 0));
  }, giro: giro + paso * (plaga == 2 ? .06 : .16), sx: e);
}

/// Una criatura que ya no se levanta: de bruces, con las piernas detrás y su mancha. `t`, de 0 a 1, lo que lleva de caída.
void abatida(Canvas c, Offset o, Muerto tipo, int plaga, int id, {double giro = pi / 2, double t = 1, double esc = 1, double alfa = 1}) {
  if (tipo == Muerto.saqueador) return tumbado(c, o, _saqueador, giro: giro, t: t, esc: esc, alfa: alfa);
  final e = esc * tallaDe(tipo), q = Curves.easeOut.transform(t.clamp(0, 1)), k = const [Color(0xFF6E7F35), Color(0xFFC9B07A), Color(0xFF6B5A2E)][plaga];
  final charco = Path()..addOval(Rect.fromCircle(center: o, radius: .44 * e * q));
  for (var i = 0; i < 7; i++) {
    charco.addOval(Rect.fromCircle(center: o + Offset.fromDirection(i * .9 + id, e * q * (.36 + .11 * (i % 4))), radius: e * q * (.22 - .045 * (i % 4))));
  }
  c
    ..saveLayer(Rect.fromCircle(center: o, radius: 1.8 * e), Paint()..color = Colors.white.withValues(alpha: alfa))
    ..drawPath(charco, raya(oscuro(k, .45), .09))
    ..drawPath(charco, Paint()..color = k);
  c.en(o, () {
    if (plaga != 2) {
      for (final s in const [-1.0, 1.0]) {
        c.pieza('f_talon', Offset(-.08 - .2 * q, s * .14), giro: -s * .28 * q);
      }
    } else {
      // Las patas, encogidas.
      for (final s in const [-1.0, 1.0]) {
        for (var k = 0; k < 3; k++) {
          c.en(Offset(.12 - k * .2, s * .1), () => c.pieza('f_pata', Offset.zero), giro: s * (1.1 + k * .35 + q * .5), sx: 1 - .35 * q, sy: s);
        }
      }
    }
    c.pieza('f_${const ['muerto', 'seta', 'bicho'][plaga]}_${tipo == Muerto.normal ? 'andante${id % 3}' : '${tipo.name}0'}', Offset.zero, filtro: tinte(Color.lerp(Colors.white, const Color(0xFFB9B3BE), q)!));
  }, giro: giro + .5 * q * (id.isEven ? 1 : -1), sx: e * (1 + .12 * sin(q * pi)));
  c.restore();
}

/// Cuánto abulta cada clase.
double tallaDe(Muerto t) => switch (t) { Muerto.bruto => 1.45, Muerto.jefe => 2.4, Muerto.corredor => .92, Muerto.hinchado => 1.1, _ => 1.0 };

// ---------------------------------------------------------------- Los animales

/// Un animal, mirando hacia `giro`.
void animal(Canvas c, Offset o, Especie e, int id, {double giro = 0, double? anda, double esc = 1}) {
  final v = id % switch (e) { Especie.perro => 3, Especie.gallina || Especie.conejo => 2, _ => 1 }, paso = anda == null ? 0.0 : sin(anda);
  c.en(o, () {
    if (e == Especie.cuervo && anda != null) {
      for (final s in const [-1.0, 1.0]) {
        c.en(Offset.zero, () => c.pieza('f_ala', Offset.zero), sx: 1, sy: s * (.75 + paso * .3));
      }
    }
    c.pieza('f_${e.name}$v', Offset(paso.abs() * .03, 0));
  }, giro: giro + paso * .07, sx: esc);
}

/// Un animal con su sombra: lo normal, salvo si va por el aire.
void bicho(Canvas c, Offset o, Especie e, int id, {double giro = 0, double? anda, double esc = 1}) {
  final r = switch (e) { Especie.gallina || Especie.conejo || Especie.cuervo => .5, Especie.perro || Especie.cabra => .95, _ => 1.3 } * esc;
  c.en(o + caida * (.2 * r), () => _corro.pon(c, Offset.zero), giro: giro, sx: r * 1.15, sy: r * .72);
  animal(c, o, e, id, giro: giro, anda: anda, esc: esc);
}
