/// Todo lo que anda por el mapa de Empalizada: su gente, los animales y las tres plagas. Fichas vistas desde arriba, en casillas.
///
/// Las piezas se pintan en `herramientas/pintor/fichas.py` mirando a la derecha. A la gente se la conoce por el color del abrigo, el traje
/// y el gorro: van juntos en una estampa por persona. Las piernas, los brazos y la herramienta van aparte y se mueven; el codo se dobla solo.
/// Para un oficio nuevo basta un caso en `gorro`, `traje` y `util` de `fichas.py`, y su color en `ropa`. La cara está en `aldea_retrato`.
library;

import 'dart:math';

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
        p.mayor ? const Color(0xFFDADDE3) : pelos[p.id * 5 % 7 % 6],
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

/// Lo que se está haciendo con el cuerpo.
enum Pose { pie, golpea, agachada, sentada }

/// Lo que se agarra con las dos manos, lo que se clava de frente y lo que se apunta.
const _dosManos = {'lenador', 'cantero', 'constructor', 'herrero', 'hogar', 'pescador', 'hacha', 'palo'}, _pincha = {'guardia', 'lanza'}, _apunta = {'cazador', 'arco', 'ballesta', 'mosquete'};

/// El torso con su traje, y la cabeza con su gorro. Van juntos en una estampa por persona.
Estampa _ficha(Pinta p) => Estampa('ficha${p.clave}', const Rect.fromLTRB(-.74, -.6, .5, .6), 120, (c) {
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

void _sombraFicha(Canvas c, Offset o, double e) => c.sombraDe('f_pelo0', o, esc: 1.65 * e, alfa: .55);

/// Un brazo entero, del hombro de ese lado (`s`) hasta la mano. El codo se dobla solo, hacia fuera.
void _brazo(Canvas c, double s, Offset mano, Pinta p, {double? giro, bool abierta = false}) {
  const l1 = .215, l2 = .245;
  final h = Offset(-.01, s * .265), v = mano - h, d = v.distance.clamp(.09, l1 + l2 - .002), m = h + Offset.fromDirection(v.direction, d);
  final a = v.direction + s * acos(((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)).clamp(-1.0, 1.0)), codo = h + Offset.fromDirection(a, l1), b = (m - codo).direction, manga = tinte(p.tela);
  c
    ..pieza('f_brazo', h, giro: a, filtro: manga)
    ..pieza(abierta ? 'f_palma' : 'f_puno', m, giro: giro ?? b, vuelta: false, filtro: tinte(claro(p.piel, .1)))
    ..pieza('f_ante', codo, giro: b, filtro: manga);
}

/// El rastro de un golpe, en el aire.
void _tajo(Canvas c, double a, double golpe, double r) {
  if (golpe < .25) return;
  final q = Rect.fromCircle(center: Offset.zero, radius: r), f = (1 - (golpe - .25) / .75) * .85 + .12;
  c
    ..drawArc(q, a + .12, .95 * golpe, false, raya(const Color(0xFFFFFFFF).withValues(alpha: f), .045))
    ..drawArc(q.deflate(.09), a + .2, .6 * golpe, false, raya(const Color(0xFFFFFFFF).withValues(alpha: f * .7), .025));
}

/// Una persona en `o`, mirando hacia `giro` (0 es la derecha; pi / 2, hacia abajo). `anda` es la fase del paso, o nada si está quieta.
/// `golpe` va de 0, con el brazo en alto, a 1, ha caído. `alto`, lo que salta.
void minion(Canvas c, Offset o, Pinta p, {double giro = pi / 2, double? anda, Pose pose = Pose.pie, double golpe = 0, Oficio? util, Arma? arma, String lleva = '', double alto = 0, double esc = 1, bool sombra = true, Color? panuelo}) {
  final e = p.talla * esc, paso = anda == null ? 0.0 : sin(anda), sentada = pose == Pose.sentada, que = arma?.name ?? util?.name;
  if (sombra) _sombraFicha(c, o + caida * alto, e);
  c.en(o, () {
    for (final s in const [-1.0, 1.0]) {
      c.pieza('f_pierna', Offset(sentada ? .2 : pose == Pose.agachada ? .04 : anda == null ? (s > 0 ? .07 : -.05) : paso * s * .2, s * .12), giro: anda == null ? s * .16 : 0);
    }
    // El tronco acompaña al brazo que trabaja.
    final trabaja = pose == Pose.golpea && que != null, tira = 1.15 - golpe * 1.5;
    c.en(Offset(pose == Pose.agachada ? .05 : 0, 0), () {
      if (lleva.isNotEmpty) {
        c.pieza('f_carga_$lleva', const Offset(.36, 0));
        for (final s in const [-1.0, 1.0]) {
          _brazo(c, s, Offset(.38, s * .19), p, giro: -s * .5, abierta: true);
        }
      } else if (que != null && _apunta.contains(que)) {
        final arco = que == 'arco' || que == 'cazador', m = trabaja ? Offset(arco ? .4 : .3 - golpe * .05, .02) : const Offset(.3, .2), g = trabaja ? 0.0 : -.45;
        c.pieza('f_util_$que', m, giro: g);
        _brazo(c, arco ? -1 : 1, m, p, giro: g);
        _brazo(c, arco ? 1 : -1, m + Offset.fromDirection(g, arco ? (trabaja ? -.08 - .12 * (1 - golpe) : -.06) : .22), p, giro: g);
      } else if (trabaja) {
        final clava = _pincha.contains(que), a = clava ? .12 : tira * .55, m = Offset.fromDirection(a, clava ? .2 + golpe * .2 : .37);
        c.pieza('f_util_$que', m, giro: a);
        _brazo(c, 1, m, p, giro: a);
        _brazo(c, -1, clava ? m + Offset.fromDirection(a, .1) : _dosManos.contains(que) ? Offset.fromDirection(a, .2) : Offset(.22, -.3 + golpe * .1), p, giro: clava || _dosManos.contains(que) ? a : null);
        if (!clava && arma != null) _tajo(c, a, golpe, .74);
      } else if (que != null) {
        final m = Offset(.29 + paso * .04, .27);
        c.pieza('f_util_$que', m, giro: -.3);
        _brazo(c, 1, m, p, giro: -.3);
        _brazo(c, -1, Offset(.14 - paso * .2, -.36), p);
      } else {
        for (final s in const [-1.0, 1.0]) {
          final bajo = sentada || pose == Pose.agachada;
          _brazo(c, s, bajo ? Offset(sentada ? .33 : .36 + golpe * .05 * s, s * .13) : Offset(anda == null ? .15 : .1 - paso * s * .26, s * .35), p, abierta: bajo);
        }
      }
      _ficha(p).pon(c, Offset.zero);
      if (panuelo != null) {
        c
          ..drawArc(Rect.fromCircle(center: Offset.zero, radius: .235), 2.2, 1.9, false, raya(tinta, .095))
          ..drawArc(Rect.fromCircle(center: Offset.zero, radius: .235), 2.2, 1.9, false, raya(panuelo, .06));
      }
    }, giro: trabaja && !_apunta.contains(que) && !_pincha.contains(que) ? tira * .45 : paso * .07);
  }, giro: giro + paso * .04, sx: e * (1 + alto * .5));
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

/// Lo que viene de noche. `plaga`: 0 muertos, 1 setas, 2 bichos, como en `Plaga`.
void criatura(Canvas c, Offset o, Muerto tipo, int plaga, int id, {double giro = pi / 2, double anda = 0, double esc = 1, double golpe = 0}) {
  if (tipo == Muerto.saqueador) {
    const p = Pinta(Color(0xFFDDAE86), Color(0xFF24242E), Color(0xFF3A3346));
    return minion(c, o, p, giro: giro, anda: anda, arma: id.isEven ? Arma.hacha : Arma.cuchillo, pose: golpe > 0 ? Pose.golpea : Pose.pie, golpe: golpe, esc: esc, panuelo: const Color(0xFF231E2C));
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
      for (final s in const [-1.0, 1.0]) {
        c.pieza('f_pierna', Offset(paso * s * .2, s * .13));
      }
    }
    c.pieza(que, Offset(golpe * .14, 0));
  }, giro: giro + paso * (plaga == 2 ? .06 : .16), sx: e);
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
  final r = switch (e) { Especie.gallina || Especie.conejo || Especie.cuervo => .6, Especie.perro || Especie.cabra => 1.0, _ => 1.3 }, u = Offset.fromDirection(giro, r * .2 * esc);
  c
    ..sombraDe('f_pelo0', o - u, esc: r * esc, alfa: .5)
    ..sombraDe('f_pelo0', o + u, esc: r * esc, alfa: .5);
  animal(c, o, e, id, giro: giro, anda: anda, esc: esc);
}
