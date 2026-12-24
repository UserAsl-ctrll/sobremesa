/// Todo lo que anda por el mapa de Empalizada: su gente, los animales y las tres plagas. Fichas vistas desde arriba, en casillas.
///
/// Las piezas se pintan en `herramientas/pintor/fichas.py` mirando a la derecha. A la gente se la conoce por el color del abrigo, el sombrero
/// y lo que lleva a la espalda: van juntos en una estampa por persona, y aparte se mueven los pies, las manos y la herramienta.
/// Para un oficio nuevo basta un caso en `gorro` y `util` de `fichas.py`, y su color en `ropa`. La cara está en `aldea_retrato`.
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
  String get clave => '${piel.toARGB32()}.${pelo.toARGB32()}.${abrigo.toARGB32()}.${oficio?.index}.$corte.$lider.${gorro?.toARGB32()}';
  double get talla => gorro != null ? .74 : lider ? 1.12 : 1;
}

/// Lo que se está haciendo con el cuerpo.
enum Pose { pie, golpea, agachada, sentada }

const _conEspalda = {Oficio.cazador, Oficio.explorador, Oficio.lenador, Oficio.guardia, Oficio.pescador};

/// El cuerpo, lo de la espalda y la cabeza. Con `solo`, la cabeza nada más: es lo que asoma de una cama.
Estampa _ficha(Pinta p, {bool solo = false}) => Estampa('ficha${p.clave}$solo', const Rect.fromLTRB(-.72, -.66, .66, .66), 88, (c) {
      const o = Offset.zero;
      if (!solo) {
        c.pieza('f_cuerpo', o, filtro: tinte(p.abrigo));
        if (p.lider) c.pieza('f_espalda_lider', o, filtro: tinte(oscuro(p.abrigo, .2)));
        if (_conEspalda.contains(p.oficio)) c.pieza('f_espalda_${p.oficio!.name}', o);
      }
      c
        ..pieza('f_cara', o, filtro: tinte(claro(p.piel, .1)))
        ..pieza('f_pelo${p.corte}', o, filtro: tinte(p.pelo));
      if (p.lider) {
        c.pieza('f_gorro_corona', o, esc: .9);
      } else if (p.gorro != null) {
        c.pieza('f_gorro_bobo', o, filtro: tinte(p.gorro!));
      } else if (p.oficio != null) {
        c.pieza('f_gorro_${p.oficio!.name}', o);
      }
    });

void _sombraFicha(Canvas c, Offset o, double e) => c.sombraDe('f_pelo0', o, esc: 1.45 * e, alfa: .55);

/// Una persona en `o`, mirando hacia `giro` (0 es la derecha; pi / 2, hacia abajo). `anda` es la fase del paso, o nada si está quieta.
/// `golpe` va de 0, con el brazo en alto, a 1, ha caído. `alto`, lo que salta.
void minion(Canvas c, Offset o, Pinta p, {double giro = pi / 2, double? anda, Pose pose = Pose.pie, double golpe = 0, Oficio? util, Arma? arma, String lleva = '', double alto = 0, double esc = 1, bool sombra = true, Color? panuelo}) {
  final e = p.talla * esc, paso = anda == null ? 0.0 : sin(anda);
  if (sombra) _sombraFicha(c, o + caida * alto, e);
  c.en(o, () {
    for (final s in const [-1.0, 1.0]) {
      c.pieza('f_bota', Offset(pose == Pose.sentada ? .26 : paso * s * .19, s * .14));
    }
    final piel = tinte(claro(p.piel, .1));
    // La manga y la mano. El brazo sale siempre del hombro de su lado.
    void mano(Offset o, {double lado = 0}) {
      final h = Offset(0, lado == 0 ? o.dy.sign * .2 : lado * .2);
      c
        ..drawLine(h, o, raya(tinta, .17))
        ..drawLine(h, o, raya(p.abrigo, .115))
        ..pieza('f_mano', o, filtro: piel);
    }

    if (lleva.isNotEmpty) {
      c.pieza('f_carga_$lleva', const Offset(.36, 0));
      mano(const Offset(.3, -.24));
      mano(const Offset(.3, .24));
    } else if (arma != null || util != null) {
      final trabaja = pose == Pose.golpea, m = trabaja ? const Offset(.34, .04) : const Offset(.24, .27);
      c.en(Offset.zero, () {
        c.pieza('f_util_${arma?.name ?? util!.name}', m, giro: trabaja ? 0 : -.2);
        mano(m, lado: 1);
        if (trabaja) mano(m + const Offset(.17, -.02), lado: -1);
      }, giro: trabaja ? 1.15 - golpe * 1.5 : 0);
      if (!trabaja) mano(Offset(.12 - paso * .16, -.3));
    } else {
      final bajo = pose == Pose.sentada || pose == Pose.agachada;
      for (final s in const [-1.0, 1.0]) {
        mano(Offset(bajo ? .3 : .08 - paso * s * .2, bajo ? s * .13 : s * .32));
      }
    }
    _ficha(p).pon(c, Offset(pose == Pose.agachada ? .06 : 0, 0));
    if (panuelo != null) c.drawCircle(Offset.zero, .27, raya(panuelo, .075));
  }, giro: giro + paso * .1, sx: e * (1 + alto * .5));
}

/// Alguien durmiendo. En cama solo asoma la cabeza sobre la almohada; al raso, metido en su saco. `respira`, de 0 a 1.
void durmiente(Canvas c, Offset o, Pinta p, {bool saco = false, bool vuelta = false, double respira = 0}) {
  if (saco) {
    c
      ..sombraDe('f_saco', o, esc: p.talla, alfa: .5)
      ..pieza('f_saco', o, esc: p.talla * (1 + respira * .02), vuelta: vuelta, filtro: tinte(mezcla(p.abrigo, const Color(0xFFB0A590), .35)));
  }
  _ficha(p, solo: true).pon(c, o + Offset((saco ? -.33 : -.12) * (vuelta ? -1 : 1), 0), giro: vuelta ? 0 : pi, esc: p.talla * (.8 + respira * .015));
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
        c.pieza('f_bota', Offset(paso * s * .2, s * .14));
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
