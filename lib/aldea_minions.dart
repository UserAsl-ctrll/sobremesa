/// Los minions de Empalizada, y todo lo que anda: su gente, los animales y las tres plagas. Vistos desde arriba, en casillas.
///
/// El cuerpo, las manos y la herramienta giran hacia donde miran. La cabeza es una bola que siempre está derecha: lo que se mueve por ella
/// es la cara, y por eso se les ve la expresión desde arriba. Todo lo que no cambia se dibuja una vez y se estampa.
/// Para un oficio nuevo basta un caso en `ropa`, `_gorro`, `_mochila` y `_util`.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_dibujos.dart' show Cara, abrigos, caraDe, ropa;
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';
import 'aldea_trastos.dart';

const pelos = [Color(0xFF33221C), Color(0xFF6B4229), Color(0xFF9C6636), Color(0xFFD6A558), Color(0xFF24242E), Color(0xFF8F402B)];
const pieles = [Color(0xFFF6D3B4), Color(0xFFE2B28A), Color(0xFFB98660), Color(0xFF85593F)];
const _bobos = [Color(0xFFD8434E), Color(0xFF4E8CC4), Color(0xFF58A878), Color(0xFFE48FAB)];

/// Lo que hace falta saber de alguien para dibujarle.
class Pinta {
  const Pinta(this.piel, this.pelo, this.abrigo, {this.oficio, this.corte = 0, this.menor = false, this.barba = false, this.lider = false, this.gorro});
  factory Pinta.de(Persona p) => Pinta(
        p.enferma || p.mordida >= 0 ? const Color(0xFFA9C98A) : pieles[p.id * 3 % 4],
        p.mayor ? const Color(0xFFDADDE3) : pelos[p.id * 5 % 7 % 6],
        p.menor ? const Color(0xFFE0B04C) : p.oficio == null ? const Color(0xFF7D869B) : ropa[p.oficio]!,
        oficio: p.menor ? null : p.oficio,
        corte: p.id * 7 % 4,
        menor: p.menor,
        barba: !p.menor && p.id % 3 > 0 && nombresConBarba.contains(p.nombre),
        gorro: p.menor ? _bobos[p.id % 4] : null,
      );
  factory Pinta.tuya(int color) => Pinta(pieles[1], pelos[1], abrigos[color % abrigos.length], lider: true);
  final Color piel, pelo, abrigo;
  final Oficio? oficio;
  final int corte;
  final bool menor, barba, lider;
  final Color? gorro;
  String get clave => '${piel.toARGB32()}.${pelo.toARGB32()}.${abrigo.toARGB32()}.${oficio?.index}.$corte.$menor.$barba.$lider.${gorro?.toARGB32()}';
  double get talla => menor ? .78 : lider ? 1.08 : 1;
}

/// Lo que se está haciendo con el cuerpo. `golpe` va de 0, arriba, a 1, ha caído.
enum Pose { pie, golpea, agachada, sentada }

const _dirs = 8;
int _dir(double g) => (g / (pi / 4)).round() % _dirs;

/// Cada persona, animal o muerto de pie en `o`, mirando hacia `giro` (0 es la derecha; pi / 2, hacia abajo). `anda` es la fase del paso, o nada si está quieta.
void minion(Canvas c, Offset o, Pinta p, {double giro = pi / 2, double? anda, Pose pose = Pose.pie, double golpe = 0, Cara cara = Cara.normal, bool cierra = false, Oficio? util, Arma? arma, String lleva = '', double alto = 0, double esc = 1, bool sombra = true, Color? panuelo}) {
  final e = p.talla * esc, paso = anda == null ? 0.0 : sin(anda), bota = anda == null ? alto : alto + (cos(anda * 2) + 1) * .025;
  if (sombra) c.drawOval(Rect.fromCenter(center: o + Offset(-.09, .11) * e, width: .74 * e, height: .56 * e), Paint()..color = const Color(0x55141830));
  c.en(o - Offset(0, bota * e), () {
    final bajo = pose == Pose.sentada || pose == Pose.agachada, ca = cos(giro), sa = sin(giro), arriba = sa < -.4;
    void cuerpo() => c.en(Offset.zero, () {
          // Los pies.
          for (final s in const [-1.0, 1.0]) {
            c.drawOval(Rect.fromCenter(center: Offset(pose == Pose.sentada ? .3 : paso * s * .17, s * .13), width: .24, height: .16), Paint()..color = tinta);
          }
          _tronco(p).pon(c, Offset(paso.abs() * .02, 0));
        }, giro: giro + paso * .12);
    void manos() => c.en(Offset.zero, () {
          final trabaja = pose == Pose.golpea, vuelta = trabaja ? 1.15 - golpe * 1.5 : 0.0, coge = util != null || arma != null;
          if (lleva.isNotEmpty) {
            carga(lleva).pon(c, const Offset(.34, 0));
            _mano(c, p, const Offset(.27, -.2));
            return _mano(c, p, const Offset(.27, .2));
          }
          if (coge) {
            c.en(Offset.zero, () {
              final m = trabaja ? const Offset(.3, .04) : const Offset(.24, .22);
              (arma != null ? _arma(arma) : _util(util!)).pon(c, m, giro: trabaja ? 0 : -.25);
              _mano(c, p, m);
              if (trabaja || arma == Arma.lanza || arma == Arma.arco) _mano(c, p, m + const Offset(.17, 0));
            }, giro: vuelta);
            if (!trabaja) _mano(c, p, Offset(.1 - paso * .16, -.28));
          } else {
            for (final s in const [-1.0, 1.0]) {
              _mano(c, p, Offset(bajo ? .27 : .08 - paso * s * .18, bajo ? s * .13 : s * .28));
            }
          }
        }, giro: giro);
    if (arriba) manos();
    cuerpo();
    if (!arriba) manos();
    c.en(Offset(-ca * .22, -sa * .2 - .02), () => _mochila(p).pon(c, Offset.zero), giro: giro);
    if (panuelo != null) c.drawCircle(Offset(ca * .1, sa * .1 + .04), .2, Paint()..color = panuelo);
    cabeza(p, _dir(giro), cara, cierra).pon(c, Offset(ca * (bajo ? .1 : .05), sa * (bajo ? .08 : .04) - .13 - paso.abs() * .012));
  }, sx: e);
}

void _mano(Canvas c, Pinta p, Offset o) => c
  ..drawCircle(o, .085, Paint()..color = tinta)
  ..drawCircle(o, .058, Paint()..color = p.piel);

const _talla = Rect.fromLTRB(-.62, -.62, .62, .62);

Estampa _tronco(Pinta p) => Estampa('tronco${p.abrigo.toARGB32()}${p.oficio == Oficio.sanador}', _talla, 80, (c) {
      final r = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: .42, height: .62), const Radius.circular(.2)));
      c
        ..drawPath(r, Paint()..color = p.abrigo)
        ..save()
        ..clipPath(r)
        ..drawOval(Rect.fromCenter(center: const Offset(.09, 0), width: .36, height: .5), Paint()..color = claro(p.abrigo, .16))
        ..drawRect(const Rect.fromLTRB(-.3, -.4, -.13, .4), Paint()..color = oscuro(p.abrigo, .3))
        ..restore()
        ..drawPath(r, raya(tinta, .055));
    });

/// La cabeza, mirando a una de ocho partes.
Estampa cabeza(Pinta p, int dir, Cara cara, [bool cierra = false]) => Estampa('cabeza${p.clave}.$dir.${cara.index}.$cierra', _talla, 80, (c) {
      final g = dir * pi / 4, dx = cos(g), dy = sin(g), casco = p.lider || p.gorro != null || p.oficio != null && p.oficio != Oficio.inventor;
      const r = .335;
      final craneo = redondo(Offset.zero, r), base = casco ? _telaDe(p) : p.pelo;
      _ala(c, p, dx, dy);
      if (!casco) {
        // Cuatro cortes: redondo, de punta, melena y con moño.
        final pelo = switch (p.oficio == Oficio.inventor ? 1 : p.corte) { 1 => matojo(Offset.zero, .37, 5, n: 9, bola: .3), 2 => canto(const Offset(0, .02), .37, .39, 4, n: 8, raro: .08, roma: .5), _ => craneo };
        if (p.corte == 3 && p.oficio == null) c.bulto(redondo(Offset(-dx * .16, -.2 - max(0, dy) * .12), .15), p.pelo, grueso: .04, borde: .045);
        c.bulto(pelo, p.pelo, grueso: .07, borde: .055);
      } else {
        c.bulto(craneo, base, grueso: .08, borde: .055);
      }
      if (dir != 6) _rostro(c, p, dx, dy, cara, cierra, casco);
      _gorro(c, p, dx, dy);
    });

Color _telaDe(Pinta p) => p.lider
    ? p.abrigo
    : p.gorro ??
        switch (p.oficio) {
          Oficio.cazador => const Color(0xFF6F7F3A),
          Oficio.pescador => const Color(0xFFF0C23C),
          Oficio.carnicero || Oficio.sanador => const Color(0xFFF5F3EE),
          Oficio.lenador => const Color(0xFFD0402F),
          Oficio.constructor => const Color(0xFFF7B92B),
          Oficio.herrero => const Color(0xFF5B4A44),
          Oficio.guardia => const Color(0xFFA7AFC2),
          Oficio.educador => const Color(0xFF6E539B),
          Oficio.explorador => const Color(0xFF5B8A3C),
          Oficio.hogar => const Color(0xFFE58AA7),
          Oficio.cantero => const Color(0xFF8D93A3),
          _ => p.pelo,
        };

/// Las alas de los sombreros anchos, por detrás de la cara.
void _ala(Canvas c, Pinta p, double dx, double dy) {
  final k = _telaDe(p);
  if (p.oficio == Oficio.pescador) c.bulto(redondo(const Offset(0, -.03), .47, .43), oscuro(k, .1), grueso: .05, borde: .055);
  if (p.oficio == Oficio.cazador) c.bulto(redondo(const Offset(0, -.04), .45, .38), oscuro(k, .12), grueso: .05, borde: .055);
  if (p.lider || p.oficio == Oficio.explorador) {
    // El pico de la capucha cae hacia atrás.
    c.bulto(canto(Offset(-dx * .24, -.1 - dy * .2), .2, .2, 3, n: 6, raro: .1, roma: .5), oscuro(k, .12), grueso: .04, borde: .055);
  }
}

void _rostro(Canvas c, Pinta p, double dx, double dy, Cara cara, bool cierra, bool casco) {
  final lado = dy < -.4, f = lado ? Offset(dx * .3, -.04) : Offset(dx * .13, .075 + dy * .055);
  final piel = redondo(f, lado ? .16 : .26 - dx.abs() * .02, lado ? .17 : .215);
  c
    ..save()
    ..clipPath(redondo(Offset.zero, .325));
  c.drawPath(piel, Paint()..color = p.piel);
  if (p.barba && !lado) {
    c.drawPath(canto(f + const Offset(0, .17), .25, .15, 7, n: 9, raro: .15, roma: .4), Paint()..color = p.pelo);
  }
  c
    ..drawPath(piel, raya(p.lider ? const Color(0xFFF3EBDD) : oscuro(casco ? _telaDe(p) : p.pelo, .35), p.lider ? .07 : .035))
    ..restore();
  if (lado) return;
  final k = 1 - dx.abs() * .28;
  Offset ojo(double s) => f + Offset(s * .105 * k + dx * .035, .005);
  final rubor = Paint()..color = mezcla(p.piel, const Color(0xFFE8574C), cara == Cara.enfado ? .55 : .38).withValues(alpha: .75);
  for (final s in const [-1.0, 1.0]) {
    if (dx * s > .8) continue;
    c.drawOval(Rect.fromCenter(center: f + Offset(s * .165 * k, .075), width: .08, height: .05), rubor);
  }
  for (final s in const [-1.0, 1.0]) {
    final o = ojo(s);
    if (cierra) {
      c.drawArc(Rect.fromCenter(center: o, width: .09, height: .06), 0, pi, false, raya(tinta, .03));
    } else if (cara == Cara.alegre) {
      c.drawArc(Rect.fromCenter(center: o + const Offset(0, .02), width: .09, height: .1), pi, pi, false, raya(tinta, .036));
    } else if (cara == Cara.susto) {
      c
        ..drawCircle(o, .07, Paint()..color = Colors.white)
        ..drawCircle(o, .07, raya(tinta, .022))
        ..drawCircle(o, .026, Paint()..color = tinta);
    } else {
      c
        ..drawOval(Rect.fromCenter(center: o, width: .075, height: .11), Paint()..color = tinta)
        ..drawCircle(o + const Offset(.014, -.024), .017, Paint()..color = Colors.white);
      if (cara == Cara.enfado) c.linea(o.dx - .055, o.dy - .075 - s * -.028, o.dx + .055, o.dy - .075 - s * .028, tinta, .035);
      if (cara == Cara.triste) c.linea(o.dx - .05, o.dy - .085 - s * .02, o.dx + .05, o.dy - .085 + s * .02, tinta, .025);
    }
  }
  final b = f + Offset(dx * .04, .1);
  switch (cara) {
    case Cara.alegre:
      c.drawArc(Rect.fromCenter(center: b - const Offset(0, .02), width: .12, height: .1), 0, pi, true, Paint()..color = const Color(0xFF8E2B35));
      c.drawArc(Rect.fromCenter(center: b - const Offset(0, .02), width: .12, height: .1), 0, pi, true, raya(tinta, .02));
    case Cara.susto:
      c.drawOval(Rect.fromCenter(center: b, width: .06, height: .075), Paint()..color = const Color(0xFF7A2630));
    case Cara.triste:
      c.drawArc(Rect.fromCenter(center: b + const Offset(0, .02), width: .1, height: .06), pi, pi, false, raya(tinta, .026));
      c.drawOval(Rect.fromCenter(center: ojo(1) + const Offset(.03, .09), width: .035, height: .06), Paint()..color = const Color(0xFF79C6EE));
    case Cara.enfado:
      c.linea(b.dx - .045, b.dy + .005, b.dx + .045, b.dy - .005, tinta, .028);
    case Cara.normal:
      if (!cierra) c.drawArc(Rect.fromCenter(center: b - const Offset(0, .015), width: .08, height: .04), 0, pi, false, raya(tinta, .024));
  }
}

/// Lo de encima de la cabeza. `t` es la coronilla, que se va hacia atrás.
void _gorro(Canvas c, Pinta p, double dx, double dy) {
  final t = Offset(-dx * .07, -.13 - dy * .05), k = _telaDe(p);
  if (p.lider) {
    c.en(t + const Offset(0, .0), () {
      final e = Path()..addPolygon([for (var i = 0; i < 10; i++) Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? .12 : .055)], true);
      c.bulto(e, const Color(0xFFFFD24A), grueso: .02, borde: .03);
    });
    return;
  }
  if (p.gorro != null) {
    c
      ..drawArc(Rect.fromCenter(center: const Offset(0, .02), width: .62, height: .56), pi * 1.12, pi * .76, false, raya(claro(k, .45), .07))
      ..bulto(matojo(t - const Offset(0, .1), .11, 3, n: 7, bola: .4), Colors.white, grueso: .03, borde: .035);
    return;
  }
  switch (p.oficio) {
    case Oficio.cazador:
      c
        ..bulto(redondo(t + const Offset(0, .02), .2, .16), k, grueso: .05, borde: .035)
        ..en(t + const Offset(.14, -.05), () => c.bulto(redondo(const Offset(.08, 0), .13, .045), const Color(0xFFD8433A), grueso: .02, borde: .025), giro: -.9);
    case Oficio.pescador:
      c.bulto(redondo(t + const Offset(0, .02), .24, .2), claro(k, .12), grueso: .05, borde: .035);
    case Oficio.carnicero:
      c.bulto(matojo(t, .24, 8, n: 7, bola: .42), Colors.white, grueso: .05, borde: .04);
    case Oficio.lenador:
      for (final (i, y) in const [-.12, .0].indexed) {
        c.drawArc(Rect.fromCenter(center: Offset(0, y + .16), width: .6, height: .5), pi * 1.15, pi * .7, false, raya(i == 0 ? oscuro(k, .35) : const Color(0xFFF3EBDD), .045));
      }
      c.bulto(matojo(t - const Offset(0, .08), .1, 2, n: 7, bola: .4), const Color(0xFFF7F2E8), grueso: .03, borde: .035);
    case Oficio.constructor:
      c
        ..drawArc(Rect.fromCenter(center: Offset(dx * .05, .02), width: .6, height: .46), pi * 1.1, pi * .8, false, raya(oscuro(k, .28), .05))
        ..bulto(cuadro(t.dx - .05, t.dy - .15, .1, .26, .05), claro(k, .35), grueso: .02, borde: .03);
    case Oficio.herrero:
      c.linea(-.29, -.1, .29, -.1, tinta, .07);
      for (final s in const [-1.0, 1.0]) {
        c.bulto(redondo(Offset(dx * .08 + s * .1, -.12), .08), const Color(0xFF8FD0E0), grueso: .03, borde: .04);
      }
    case Oficio.guardia:
      c
        ..drawArc(Rect.fromCenter(center: const Offset(0, .03), width: .6, height: .5), pi * 1.08, pi * .84, false, raya(oscuro(k, .3), .05))
        ..en(t, () => c.bulto(canto(const Offset(0, -.02), .075, .2, 5, n: 8, raro: .1, roma: .5), const Color(0xFFD23B3B), grueso: .03, borde: .035), giro: dx * -.7);
    case Oficio.sanador:
      c
        ..bulto(cuadro(t.dx - .045, t.dy - .13, .09, .26, .01), const Color(0xFFD23B3B), grueso: 0, borde: 0)
        ..bulto(cuadro(t.dx - .13, t.dy - .045, .26, .09, .01), const Color(0xFFD23B3B), grueso: 0, borde: 0);
    case Oficio.educador:
      c.en(t + const Offset(0, .01), () {
        c.bulto(Path()..addPolygon(const [Offset(0, -.24), Offset(.36, 0), Offset(0, .22), Offset(-.36, 0)], true), const Color(0xFF584083), grueso: .04, borde: .045);
        c
          ..linea(0, 0, .25, .06, const Color(0xFFFFD24A), .03)
          ..linea(.25, .06, .26, .2, const Color(0xFFFFD24A), .05)
          ..punto(Offset.zero, .035, const Color(0xFFFFD24A));
      });
    case Oficio.inventor:
      c.linea(-.31, -.08, .31, -.08, const Color(0xFF6B4229), .06);
      for (final s in const [-1.0, 1.0]) {
        c.bulto(redondo(Offset(dx * .08 + s * .11, -.11), .1), const Color(0xFFE0A33C), grueso: .02, borde: .035);
        c.punto(Offset(dx * .08 + s * .11, -.11), .06, const Color(0xFF7FD3E0));
        c.punto(Offset(dx * .08 + s * .11 + .02, -.13), .02, Colors.white);
      }
    case Oficio.explorador:
      c.drawArc(Rect.fromCenter(center: const Offset(0, .02), width: .54, height: .5), pi * 1.1, pi * .8, false, raya(oscuro(k, .3), .04));
      c.bulto(redondo(t - const Offset(0, .02), .085), const Color(0xFFF3EBDD), grueso: 0, borde: .035);
      c.linea(t.dx - .03, t.dy + .02, t.dx + .035, t.dy - .06, const Color(0xFFD23B3B), .03);
    case Oficio.hogar:
      for (final (x, y) in const [(-.15, -.12), (.03, -.22), (.17, -.1), (0.0, -.08)]) {
        c.punto(Offset(x, y), .032, Colors.white);
      }
      if (dy < 0) c.bulto(redondo(const Offset(0, .2), .09, .06), oscuro(k, .1), grueso: .02, borde: .035);
    case Oficio.cantero:
      c
        ..drawArc(Rect.fromCenter(center: const Offset(0, .03), width: .6, height: .5), pi * 1.08, pi * .84, false, raya(oscuro(k, .3), .05))
        ..drawCircle(Offset(dx * .1, -.13), .14, Paint()..color = const Color(0x66FFE58A))
        ..bulto(redondo(Offset(dx * .1, -.13), .075), const Color(0xFFFFE58A), grueso: .02, borde: .035);
    default:
  }
}

/// Lo que cada oficio lleva a la espalda: es lo que se reconoce de lejos. Mirando a la derecha.
Estampa _mochila(Pinta p) => Estampa('mochila${p.oficio?.index}${p.menor}${p.lider ? p.abrigo.toARGB32() : ''}', _talla, 80, (c) {
      if (p.menor) return;
      if (p.lider) return c.bulto(cuadro(-.13, -.24, .2, .48, .09), oscuro(p.abrigo, .25), grueso: .04, borde: .045);
      void bulto_(Color k, [double w = .22, double h = .4]) => c.bulto(cuadro(-w / 2, -h / 2, w, h, .07), k, grueso: .04, borde: .045);
      switch (p.oficio) {
        case Oficio.lenador:
          for (final y in const [-.14, .0, .14]) {
            tronco(c, Offset(0, y - .001) + const Offset(-.13, 0), Offset(.1, y), .07);
          }
        case Oficio.pescador:
          bulto_(const Color(0xFFC79A64));
          for (final y in const [-.09, .07]) {
            c.bulto(redondo(Offset(-.02, y), .1, .05), const Color(0xFF7FB4CC), grueso: .02, borde: .025);
          }
        case Oficio.constructor:
          tablas(c, const Rect.fromLTWH(-.12, -.34, .2, .68), maderaClara, tumbadas: false, ancho: .1, borde: .04);
        case Oficio.guardia:
          c
            ..bulto(redondo(Offset.zero, .2, .24), const Color(0xFFD23B3B), grueso: .04, borde: .045)
            ..drawOval(Rect.fromCenter(center: Offset.zero, width: .24, height: .3), raya(const Color(0xFFF3EBDD), .045))
            ..bulto(redondo(Offset.zero, .06), const Color(0xFFE7B23F), grueso: .02, borde: .025);
        case Oficio.sanador:
          bulto_(const Color(0xFFF3EFE6));
          c
            ..linea(0, -.08, 0, .08, const Color(0xFFD23B3B), .06)
            ..linea(-.07, 0, .07, 0, const Color(0xFFD23B3B), .06);
        case Oficio.educador:
          for (final (i, y) in const [-.14, -.03, .08].indexed) {
            c.bulto(cuadro(-.11, y, .22, .1, .02), mantas[i], grueso: .02, borde: .03);
          }
        case Oficio.inventor:
          bulto_(const Color(0xFF6E7486));
          c.bulto(redondo(const Offset(0, -.07), .08), const Color(0xFFE0A33C), grueso: .02, borde: .03);
          c.punto(const Offset(0, .1), .045, const Color(0xFF7FE0C0));
        case Oficio.cantero:
          bulto_(const Color(0xFF8A6238), .26);
          for (final (i, y) in const [-.1, .03, .12].indexed) {
            c.bulto(canto(Offset(i.isEven ? -.02 : .04, y), .08, .07, i, n: 6), const Color(0xFF9A96AA), grueso: .02, borde: .025);
          }
        case Oficio.carnicero:
          c
            ..bulto(redondo(const Offset(-.02, -.02), .13, .17), const Color(0xFFD9705F), grueso: .04, borde: .045)
            ..bulto(redondo(const Offset(-.02, .2), .05, .07), const Color(0xFFF3EBDD), grueso: 0, borde: .035);
        case Oficio.herrero:
          bulto_(const Color(0xFF4A4E5E), .2, .34);
          c.linea(-.02, -.28, -.02, .26, maderaClara, .05);
        case Oficio.hogar:
          bulto_(const Color(0xFFC79A64), .24, .34);
          for (final y in const [-.08, .07]) {
            c.bulto(matojo(Offset(-.01, y), .08, 3, n: 5), const Color(0xFF6FA83E), grueso: .02, borde: .025);
          }
        case Oficio.cazador:
          bulto_(const Color(0xFF6B4632), .16, .3);
          for (final y in const [-.09, .0, .09]) {
            c.linea(-.06, y, -.2, y * 1.3, const Color(0xFFF3EBDD), .035);
          }
        default:
          c.bulto(cuadro(-.1, -.25, .2, .5, .1), p.oficio == Oficio.explorador ? const Color(0xFFB65A3C) : const Color(0xFFA99B7E), grueso: .04, borde: .045);
          for (final y in const [-.12, .12]) {
            c.linea(-.1, y, .1, y, const Color(0xFF5E4632), .035);
          }
      }
    });

const _largo = Rect.fromLTRB(-.6, -.6, 1.2, .6);
void _palo(Canvas c, double a, double b, [Color k = maderaClara]) => c
  ..linea(a, 0, b, 0, tinta, .11)
  ..linea(a, 0, b, 0, k, .055);
void _hoja(Canvas c, List<Offset> p, [Color k = const Color(0xFFC3CAD8)]) => c.bulto(Path()..addPolygon(p, true), k, grueso: .02, borde: .035);

/// Las herramientas, tumbadas hacia la derecha, con la mano en (0, 0).
Estampa _util(Oficio o) => Estampa('util${o.index}', _largo, 80, (c) {
      switch (o) {
        case Oficio.lenador:
          _palo(c, -.12, .56);
          _hoja(c, const [Offset(.4, -.05), Offset(.34, -.25), Offset(.62, -.25), Offset(.56, -.05)]);
        case Oficio.cantero:
          _palo(c, -.12, .52);
          c
            ..drawArc(const Rect.fromLTWH(.12, -.3, .42, .6), -1.35, 2.7, false, raya(tinta, .14))
            ..drawArc(const Rect.fromLTWH(.12, -.3, .42, .6), -1.35, 2.7, false, raya(const Color(0xFF9AA2B4), .075));
        case Oficio.constructor || Oficio.herrero:
          _palo(c, -.08, .4);
          c.bulto(cuadro(.32, -.15, .17, .3, .03), o == Oficio.herrero ? const Color(0xFF5D6274) : const Color(0xFFA9B1C2), grueso: .03, borde: .04);
        case Oficio.pescador:
          _palo(c, -.2, 1);
        case Oficio.carnicero:
          _palo(c, -.05, .1, maderaVieja);
          _hoja(c, const [Offset(.1, -.13), Offset(.42, -.13), Offset(.42, .06), Offset(.1, .06)]);
        case Oficio.cazador:
          _arcoDe(c);
        case Oficio.sanador:
          c.bulto(cuadro(-.02, -.08, .26, .16, .07), const Color(0xFFF3EFE6), grueso: .02, borde: .035);
          c.linea(.1, -.04, .1, .04, const Color(0xFFD23B3B), .04);
        case Oficio.educador:
          c.bulto(cuadro(-.02, -.17, .24, .34, .03), const Color(0xFFD23B3B), grueso: .02, borde: .04);
          c.linea(.1, -.15, .1, .15, Colors.white, .03);
        case Oficio.inventor:
          _palo(c, -.05, .3, const Color(0xFFA9B1C2));
          c.bulto(redondo(const Offset(.36, 0), .1), const Color(0xFF7FE0C0), grueso: .02, borde: .035);
        case Oficio.explorador:
          _palo(c, -.05, .2);
          c.bulto(redondo(const Offset(.28, 0), .13), const Color(0xFFFFD46B), grueso: .02, borde: .045);
        case Oficio.hogar:
          _palo(c, -.2, .4);
          c.bulto(cuadro(.36, -.12, .2, .24, .03), paja, grueso: .02, borde: .035);
        case Oficio.guardia:
          _lanza(c);
      }
    });

void _lanza(Canvas c) {
  _palo(c, -.45, .75);
  _hoja(c, const [Offset(.72, -.08), Offset(1.05, 0), Offset(.72, .08)]);
}

void _arcoDe(Canvas c) {
  final p = Path()
    ..moveTo(0, -.42)
    ..quadraticBezierTo(.36, 0, 0, .42);
  c
    ..linea(0, -.42, 0, .42, const Color(0xFFF3EBDD), .02)
    ..drawPath(p, raya(tinta, .1))
    ..drawPath(p, raya(const Color(0xFF9A6A41), .05))
    ..linea(-.08, 0, .42, 0, const Color(0xFFF3EBDD), .03);
  _hoja(c, const [Offset(.4, -.05), Offset(.54, 0), Offset(.4, .05)]);
}

Estampa _arma(Arma a) => Estampa('arma${a.index}', _largo, 80, (c) {
      switch (a) {
        case Arma.palo:
          c.bulto(canto(const Offset(.3, 0), .36, .09, 2, n: 8, raro: .1, roma: .5), madera, grueso: .03, borde: .04);
        case Arma.cuchillo:
          _palo(c, -.05, .1, maderaVieja);
          _hoja(c, const [Offset(.1, -.06), Offset(.48, 0), Offset(.1, .06)]);
        case Arma.lanza:
          _lanza(c);
        case Arma.hacha:
          _palo(c, -.12, .56);
          _hoja(c, const [Offset(.4, -.04), Offset(.32, -.28), Offset(.66, -.28), Offset(.58, -.04)]);
        case Arma.arco:
          _arcoDe(c);
        case Arma.ballesta:
          _palo(c, -.15, .36, madera);
          final p = Path()
            ..moveTo(.2, -.32)
            ..quadraticBezierTo(.5, 0, .2, .32);
          c
            ..drawPath(p, raya(tinta, .1))
            ..drawPath(p, raya(const Color(0xFF6E7486), .055));
        case Arma.mosquete:
          _palo(c, -.22, .1, madera);
          c
            ..linea(.05, 0, .82, 0, tinta, .13)
            ..linea(.05, 0, .8, 0, const Color(0xFF6E7486), .07);
      }
    });

/// Lo que se lleva en brazos.
Estampa carga(String n) => Estampa('carga$n', _largo, 80, (c) {
      switch (n) {
        case 'madera':
          tronco(c, const Offset(-.02, -.42), const Offset(-.02, .42), .11);
          tronco(c, const Offset(.14, -.36), const Offset(.14, .4), .1, maderaVieja);
        case 'tabla':
          tablas(c, const Rect.fromLTWH(-.1, -.55, .28, 1.1), maderaClara, tumbadas: false, ancho: .14, borde: .045);
        case 'pescado':
          for (final y in const [-.14, .02, .16]) {
            c.bulto(redondo(Offset(.04, y), .17, .07), const Color(0xFF7FB4CC), grueso: .03, borde: .035);
          }
        case 'piedra':
          for (final (i, (x, y)) in const [(.0, -.13), (.06, .12), (.14, -.01)].indexed) {
            roca(c, Offset(x, y), .14, .13, i + 2, false);
          }
        case 'hierro':
          c.bulto(cuadro(-.05, -.2, .24, .4, .03), const Color(0xFF8C93A8), grueso: .04, borde: .045);
        case 'medicina':
          c.bulto(cuadro(-.06, -.16, .26, .32, .03), const Color(0xFFF3EFE6), grueso: .03, borde: .045);
          c
            ..linea(.07, -.08, .07, .08, const Color(0xFFD23B3B), .05)
            ..linea(0, 0, .14, 0, const Color(0xFFD23B3B), .05);
        default:
          c.bulto(redondo(const Offset(.06, 0), .2, .24), const Color(0xFFC79A64), grueso: .04, borde: .045);
          for (final (i, (x, y)) in const [(.02, -.1), (.12, .02), (.0, .09)].indexed) {
            c.bulto(redondo(Offset(x, y), .085), const [Color(0xFFD8433A), Color(0xFF8DB83F), Color(0xFFE0A33C)][i], grueso: .02, borde: .025);
          }
      }
    });

/// Alguien durmiendo. En cama solo asoma la cabeza sobre la almohada; al raso, metido en su saco. `respira`, de 0 a 1.
void durmiente(Canvas c, Offset o, Pinta p, {bool saco = false, bool vuelta = false, double respira = 0, Color? manta}) {
  final s = vuelta ? -1.0 : 1.0, e = p.talla * (saco ? 1 : .72), k = manta ?? mezcla(p.abrigo, const Color(0xFF8D8272), .3);
  c.en(o, () {
    if (saco) {
      final b = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-.3, -.27, 1.02 + respira * .03, .54), const Radius.circular(.26)));
      c
        ..sombrea(b, .15)
        ..bulto(b, k, grueso: .08, borde: .055);
      for (final x in const [.18, .42]) {
        c.linea(x, -.22, x, .22, oscuro(k, .25), .03);
      }
    } else {
      c.bulto(cuadro(.1, -.2 - respira * .015, .62, .4 + respira * .03, .14), k, grueso: .07, borde: .03);
    }
  }, sx: s * (saco ? p.talla : 1), sy: saco ? p.talla : 1);
  cabeza(p, vuelta ? 1 : 3, Cara.normal, true).pon(c, o + Offset(saco ? -.12 * s * p.talla : -.02 * s, -.02), esc: e);
}

// ---------------------------------------------------------------- Las plagas

/// Lo que viene de noche. `plaga`: 0 muertos, 1 setas, 2 bichos. `tipo` es el nombre de `Muerto`.
void criatura(Canvas c, Offset o, String tipo, int plaga, int id, {double giro = pi / 2, double anda = 0, double esc = 1, double golpe = 0}) {
  final e = esc * switch (tipo) { 'bruto' => 1.75, 'jefe' => 2.5, 'corredor' => .92, 'hinchado' => 1.3, _ => 1.0 };
  if (tipo == 'saqueador') {
    const p = Pinta(Color(0xFFDDAE86), Color(0xFF24242E), Color(0xFF3A3346));
    minion(c, o, p, giro: giro, anda: anda, arma: id.isEven ? Arma.hacha : Arma.cuchillo, cara: Cara.enfado, pose: golpe > 0 ? Pose.golpea : Pose.pie, golpe: golpe, esc: esc);
    // El pañuelo negro que les tapa la cara.
    if (sin(giro) > -.4) c.drawOval(Rect.fromCenter(center: o + Offset(cos(giro) * .16, sin(giro) * .06 + .06) * esc, width: .36 * esc, height: .17 * esc), Paint()..color = const Color(0xFF231E2C));
    return;
  }
  c.drawOval(Rect.fromCenter(center: o + Offset(-.09, .11) * e, width: .76 * e, height: .58 * e), Paint()..color = const Color(0x66141830));
  c.en(o, () {
    final paso = sin(anda), ca = cos(giro), sa = sin(giro);
    if (plaga == 2) {
      // Seis patas que se cruzan, y el bicho encima.
      c.en(Offset.zero, () {
        for (final s in const [-1.0, 1.0]) {
          for (var k = 0; k < 3; k++) {
            final a = (.9 + k * .68 + sin(anda + k * 2.1 + s) * .2) * s, r = tipo == 'corredor' ? .62 : .5, m = Offset.fromDirection(a, r * .62), f = Offset.fromDirection(a + s * .25, r);
            c.drawPath(
                Path()
                  ..moveTo(0, 0)
                  ..lineTo(m.dx, m.dy)
                  ..lineTo(f.dx, f.dy),
                raya(tinta, .07));
          }
        }
        _bicho(tipo, id % 3).pon(c, Offset(golpe * .12, 0));
      }, giro: giro + paso * .08);
      return;
    }
    final (piel, tela) = plaga == 1 ? (const Color(0xFFE9DDC4), const Color(0xFFD8C6A4)) : _tonosDe(tipo, id);
    void brazos() => c.en(Offset.zero, () {
          for (final s in const [-1.0, 1.0]) {
            final l = (tipo == 'topo' ? .42 : .5) + sin(anda * .5 + s) * .05 + golpe * .14;
            c
              ..linea(.05, s * .24, l, s * (.17 - golpe * .06), tinta, .17)
              ..linea(.05, s * .24, l - .02, s * (.17 - golpe * .06), plaga == 1 ? piel : mezcla(piel, tela, .35), .1)
              ..drawCircle(Offset(l, s * (.17 - golpe * .06)), .08, Paint()..color = tinta)
              ..drawCircle(Offset(l, s * (.17 - golpe * .06)), .052, Paint()..color = piel);
            if (tipo == 'topo') {
              for (final d in const [-.06, .0, .06]) {
                c.linea(l + .04, s * .17 + d, l + .17, s * .17 + d * 1.5, const Color(0xFFF3EBDD), .035);
              }
            }
          }
        }, giro: giro);
    if (sa < -.4) brazos();
    c.en(Offset.zero, () {
      for (final s in const [-1.0, 1.0]) {
        c.drawOval(Rect.fromCenter(center: Offset(paso * s * .17, s * .13), width: .24, height: .16), Paint()..color = tinta);
      }
      _tronco(Pinta(piel, tinta, tela)).pon(c, Offset.zero, esc: tipo == 'hinchado' ? 1.25 : 1);
    }, giro: giro + paso * .2);
    if (sa >= -.4) brazos();
    (plaga == 1 ? _seta(tipo, id % 3, _dir(giro)) : _muerto(tipo, id % 4, _dir(giro))).pon(c, Offset(ca * .1, sa * .07 - .11), giro: paso * .1);
  }, sx: e);
}

(Color, Color) _tonosDe(String tipo, int id) => switch (tipo) {
      'corredor' => (const Color(0xFFB9A7A0), const Color(0xFF7A3040)),
      'bruto' => (const Color(0xFF7FA06A), const Color(0xFF4A4250)),
      'chillon' => (const Color(0xFFC6D3DC), const Color(0xFF6B6F8E)),
      'hinchado' => (const Color(0xFFA6BF55), const Color(0xFF7D8F3A)),
      'topo' => (const Color(0xFFA08C7A), const Color(0xFF5C4636)),
      'jefe' => (const Color(0xFF6F9A78), const Color(0xFF38304A)),
      _ => (const [Color(0xFF93B27A), Color(0xFF86A788), Color(0xFFA3B486)][id % 3], const [Color(0xFF5C5F77), Color(0xFF6E5347), Color(0xFF4C6660), Color(0xFF735B7C)][id % 4]),
    };

/// Los ojos y la boca de lo que ya no es persona.
void _mala(Canvas c, Offset f, double dx, {Color ojo = const Color(0xFFFFE04A), double boca = .1, bool grito = false}) {
  for (final s in const [-1.0, 1.0]) {
    final o = f + Offset(s * .11 * (1 - dx.abs() * .28) + dx * .03, 0), r = s < 0 ? .078 : .058;
    c
      ..drawCircle(o, r + .03, Paint()..color = const Color(0xFF2A2433))
      ..drawCircle(o, r, Paint()..color = ojo)
      ..drawCircle(o + Offset(dx * .02, .008), r * .38, Paint()..color = tinta);
  }
  final b = f + Offset(dx * .04, .125);
  if (grito) {
    c
      ..drawOval(Rect.fromCenter(center: b + const Offset(0, .01), width: .17, height: .17), Paint()..color = const Color(0xFF3A1420))
      ..drawOval(Rect.fromCenter(center: b + const Offset(0, .01), width: .17, height: .17), raya(tinta, .025));
  } else {
    c.drawPath(cuadro(b.dx - boca * .8, b.dy - .035, boca * 1.6, .07, .03), Paint()..color = const Color(0xFF3A1420));
    for (final x in const [-.5, .1, .55]) {
      c.drawRect(Rect.fromLTWH(b.dx + x * boca - .012, b.dy - .035, .028, .032), Paint()..color = const Color(0xFFF3EBDD));
    }
  }
}

Estampa _muerto(String tipo, int v, int dir) => Estampa('muerto$tipo$v$dir', _talla, 80, (c) {
      final (piel, _) = _tonosDe(tipo, v);
      final g = dir * pi / 4, dx = cos(g), dy = sin(g), f = Offset(dx * .13, .05 + dy * .05);
      c.bulto(canto(Offset.zero, .34, .335, v + 3, n: 10, raro: .07, roma: .5), piel, grueso: .08, borde: .055);
      // Mechones y una herida.
      final pelo = const [Color(0xFF3A3340), Color(0xFF5A4636), Color(0xFF6E6A72), Color(0xFF2E3B34)][v];
      if (tipo != 'bruto' && tipo != 'jefe' && tipo != 'topo') {
        for (var i = 0; i < 4 + v % 2; i++) {
          final a = -pi / 2 + (i - 2) * .42;
          c.linea(cos(a) * .15 - dx * .05, sin(a) * .15 - .03, cos(a) * .36 - dx * .05, sin(a) * .36, pelo, .06);
        }
        c.drawPath(canto(Offset(-dx * .1 + .12, -.13), .075, .05, v, n: 6), Paint()..color = const Color(0xFF9C3A44));
      }
      if (dir != 6 && dir != 5 && dir != 7) _mala(c, f, dx, ojo: tipo == 'corredor' || tipo == 'jefe' ? const Color(0xFFFF6B4A) : const Color(0xFFFFE04A), grito: tipo == 'chillon');
      if (tipo == 'bruto') {
        c.drawArc(const Rect.fromLTRB(-.33, -.33, .33, .33), pi * 1.02, pi * .96, false, raya(tinta, .2));
        c.drawArc(const Rect.fromLTRB(-.33, -.33, .33, .33), pi * 1.02, pi * .96, false, raya(const Color(0xFF7C8294), .12));
        c.bulto(redondo(Offset(-dx * .06, -.15), .17, .13), const Color(0xFF8C93A6), grueso: .04, borde: .04);
      }
      if (tipo == 'topo') {
        c.linea(-.3, -.1, .3, -.1, tinta, .06);
        c.bulto(redondo(Offset(dx * .1, -.13), .09), const Color(0xFFFFE58A), grueso: .02, borde: .035);
      }
      if (tipo == 'hinchado') {
        for (final (x, y, r) in const [(-.18, -.12, .07), (.16, -.2, .055), (.02, -.24, .05), (-.24, .08, .05)]) {
          c.bulto(redondo(Offset(x, y), r), const Color(0xFFE6E36A), grueso: .02, borde: .025);
        }
      }
      if (tipo == 'jefe') {
        // Una corona de huesos.
        for (var i = 0; i < 7; i++) {
          final a = pi + i * pi / 6, p = Offset(cos(a) * .27, sin(a) * .24 - .04);
          c.bulto(Path()..addPolygon([p + const Offset(-.05, .03), p + Offset(cos(a) * .15, sin(a) * .17), p + const Offset(.05, .03)], true), const Color(0xFFF3EBDD), grueso: .02, borde: .03);
        }
        c.bulto(redondo(Offset(-dx * .05, -.15), .07), const Color(0xFFB53AC0), grueso: .02, borde: .035);
      }
    });

Estampa _seta(String tipo, int v, int dir) => Estampa('seta$tipo$v$dir', _talla, 80, (c) {
      final g = dir * pi / 4, dx = cos(g), dy = sin(g), k = switch (tipo) {
        'corredor' => const Color(0xFFE08A2E),
        'bruto' => const Color(0xFF7C4B9E),
        'chillon' => const Color(0xFF4FA3B5),
        'hinchado' => const Color(0xFFB7C94C),
        'topo' => const Color(0xFF6E5442),
        'jefe' => const Color(0xFFA32A5C),
        _ => const [Color(0xFFD2443C), Color(0xFFC63F63), Color(0xFFB4552F)][v],
      };
      c.bulto(redondo(Offset(dx * .08, .1 + dy * .05), .27, .24), const Color(0xFFF0E6CF), grueso: .05, borde: .05);
      if (dir != 6 && dir != 5 && dir != 7) _mala(c, Offset(dx * .15, .13 + dy * .05), dx, ojo: const Color(0xFFB8F06A), boca: .08, grito: tipo == 'chillon');
      // El sombrero tapa la frente. Visto de espaldas, tapa todo.
      final s = Offset(-dx * .05, dy > .2 ? -.13 : dy < -.2 ? -.02 : -.09), p = tipo == 'corredor' ? canto(s, .3, .3, 2, n: 7, raro: .1, roma: .45) : redondo(s, .47, dy > .2 ? .32 : .4);
      c.bulto(p, k, grueso: .08, borde: .055);
      c
        ..save()
        ..clipPath(p);
      for (final (x, y, r) in const [(-.2, -.06, .085), (.12, -.16, .1), (.3, .06, .07), (-.05, .1, .06), (-.36, .12, .06), (-.1, -.25, .05)]) {
        c.drawOval(Rect.fromCenter(center: s + Offset(x, y), width: r * 2, height: r * 1.7), Paint()..color = tipo == 'hinchado' ? const Color(0xFF8D5AA8) : const Color(0xFFFBF3E0));
      }
      c.restore();
      if (tipo == 'jefe' || tipo == 'bruto') {
        for (final (x, y, r) in const [(-.22, -.24, .13), (.2, -.3, .1)]) {
          c.bulto(redondo(s + Offset(x, y), r, r * .8), claro(k, .15), grueso: .03, borde: .04);
        }
      }
    });

/// Los bichos miran a la derecha y giran enteros.
Estampa _bicho(String tipo, int v) => Estampa('bicho$tipo$v', _talla, 80, (c) {
      final k = switch (tipo) {
        'corredor' => const Color(0xFF7FB53A),
        'bruto' => const Color(0xFF3E5C8A),
        'chillon' => const Color(0xFFC9A43A),
        'hinchado' => const Color(0xFFD8703A),
        'topo' => const Color(0xFF7A5A40),
        'jefe' => const Color(0xFF8A2E6B),
        _ => const [Color(0xFFA83A32), Color(0xFF6E3F8A), Color(0xFF2F7F78)][v],
      };
      void ojos(double x, double y, [double r = .06]) {
        for (final s in const [-1.0, 1.0]) {
          c.bulto(redondo(Offset(x, y * s), r), const Color(0xFFFFE04A), grueso: 0, borde: .03);
          c.punto(Offset(x + .015, y * s), r * .4, tinta);
        }
      }

      // Antenas y mandíbulas.
      for (final s in const [-1.0, 1.0]) {
        c.drawPath(
            Path()
              ..moveTo(.3, s * .08)
              ..quadraticBezierTo(.46, s * .1, .54, s * .26),
            raya(tinta, .04));
        c.drawPath(
            Path()
              ..moveTo(.34, s * .14)
              ..quadraticBezierTo(.56, s * .16, .54, s * .02),
            raya(tinta, .085));
      }
      final largo = tipo == 'corredor' ? .17 : tipo == 'hinchado' || tipo == 'jefe' ? .36 : .29;
      final panza = redondo(Offset(tipo == 'corredor' ? -.2 : -.14, 0), tipo == 'corredor' ? .34 : .36, largo);
      c
        ..bulto(panza, k, grueso: .08, borde: .055)
        ..save()
        ..clipPath(panza);
      if (tipo == 'hinchado') {
        for (final x in const [-.38, -.22, -.06]) {
          c.linea(x, -.4, x, .4, const Color(0xFFFFD46B), .06);
        }
        c.drawCircle(const Offset(-.16, 0), .16, Paint()..color = const Color(0x99FFF3A0));
      } else {
        c.linea(-.52, 0, .2, 0, oscuro(k, .5), .035);
        for (final (x, y) in const [(-.3, .14), (-.1, .17), (-.3, -.14), (-.1, -.17)]) {
          c.punto(Offset(x, y), .045, tipo == 'jefe' ? const Color(0xFFFFD24A) : oscuro(k, .4));
        }
        c.drawArc(Rect.fromCenter(center: const Offset(-.1, -.02), width: .5, height: .42), -2.4, 1.2, false, raya(claro(k, .5), .04));
      }
      c.restore();
      if (tipo == 'chillon') {
        for (final s in const [-1.0, 1.0]) {
          c.en(Offset(-.04, s * .1), () => c
            ..drawOval(const Rect.fromLTWH(-.52, -.1, .54, .2), Paint()..color = const Color(0xB3DDF3F5))
            ..drawOval(const Rect.fromLTWH(-.52, -.1, .54, .2), raya(tinta, .03)), giro: s * -.45);
        }
      }
      c.bulto(redondo(const Offset(.24, 0), .17, .19), oscuro(k, .22), grueso: .05, borde: .05);
      ojos(.3, .11, tipo == 'corredor' ? .08 : .06);
      if (tipo == 'bruto' || tipo == 'jefe') {
        c.bulto(
            Path()
              ..moveTo(.2, -.08)
              ..quadraticBezierTo(.5, -.06, .6, 0)
              ..quadraticBezierTo(.5, .06, .2, .08)
              ..close(),
            const Color(0xFFE9DDC4),
            grueso: .03,
            borde: .04);
      }
    });

// ---------------------------------------------------------------- Los animales

/// Un animal, mirando hacia `giro`.
void animal(Canvas c, Offset o, Especie e, int id, {double giro = 0, double? anda, double esc = 1, bool duerme = false}) {
  final (l, a, k0, k1) = switch (e) {
    Especie.perro => (.3, .15, const [Color(0xFFC08A57), Color(0xFF6B4632), Color(0xFFE6D9C2)][id % 3], const Color(0xFFF3EBDD)),
    Especie.gallina => (.17, .13, id.isEven ? const Color(0xFFF7F2E8) : const Color(0xFFC77B42), const Color(0xFFE0A33C)),
    Especie.cabra => (.34, .18, const Color(0xFFF1ECE2), const Color(0xFFB9AC92)),
    Especie.ciervo => (.46, .2, const Color(0xFFB0744A), const Color(0xFFE9D2B0)),
    Especie.conejo => (.16, .11, const [Color(0xFFE9E3D6), Color(0xFFB59B7E)][id % 2], Colors.white),
    Especie.lobo => (.42, .17, const Color(0xFF6E7486), const Color(0xFFC3CAD8)),
    Especie.cuervo => (.18, .1, const Color(0xFF2B2E3D), const Color(0xFF4A4E66)),
  };
  c.drawOval(Rect.fromCenter(center: o + Offset(-.08, .09) * esc, width: (l + a) * 1.7 * esc, height: (l * .4 + a) * 1.9 * esc), Paint()..color = const Color(0x4D141830));
  c.en(o, () {
    final t = anda == null ? 0.0 : sin(anda) * .09;
    if (e == Especie.cuervo && anda != null) {
      for (final s in const [-1.0, 1.0]) {
        c.bulto(Path()..addPolygon([Offset(.1, s * .05), Offset(-.05, s * (.42 + t)), Offset(-.2, s * .3), Offset(-.14, s * .05)], true), k0, grueso: .03, borde: .035);
      }
    } else if (e != Especie.gallina && e != Especie.conejo) {
      for (final (x, y, s) in [(l * .6, a, 1.0), (l * .6, -a, -1.0), (-l * .6, a, -1.0), (-l * .6, -a, 1.0)]) {
        c.drawOval(Rect.fromCenter(center: Offset(x + t * s, y * .95), width: .14, height: .1), Paint()..color = tinta);
      }
    }
    _animal(e, id, l, a, k0, k1).pon(c, Offset.zero);
  }, giro: giro + (anda == null ? 0 : sin(anda) * .05), sx: esc);
}

Estampa _animal(Especie e, int id, double l, double a, Color k0, Color k1) => Estampa('animal${e.name}${id % 6}', const Rect.fromLTRB(-.8, -.6, .95, .6), 80, (c) {
      final cuello = Offset(l + a * .35, 0);
      void oreja(double x, double y, double w, double h, [Color? k, double g = .4]) {
        for (final s in const [-1.0, 1.0]) {
          c.en(Offset(x, y * s), () => c.bulto(redondo(Offset(-w * .5, 0), w, h), k ?? oscuro(k0, .2), grueso: .02, borde: .035), giro: s * -g);
        }
      }

      if (e == Especie.perro || e == Especie.lobo) c.bulto(canto(Offset(-l - .13, .03), .17, .06, id, n: 6, raro: .1, roma: .5), e == Especie.lobo ? k1 : k0, grueso: .03, borde: .04);
      if (e == Especie.gallina || e == Especie.cuervo) c.bulto(Path()..addPolygon([Offset(-l * .6, -a * .6), Offset(-l - .13, -a * .7), Offset(-l - .13, a * .7), Offset(-l * .6, a * .6)], true), oscuro(k0, .15), grueso: .02, borde: .035);
      if (e == Especie.conejo || e == Especie.ciervo || e == Especie.cabra) c.bulto(redondo(Offset(-l - .02, 0), .06), k1, grueso: .02, borde: .03);
      final cuerpo = redondo(Offset.zero, l, a);
      c.bulto(cuerpo, k0, grueso: .05, borde: .045);
      c
        ..save()
        ..clipPath(cuerpo);
      if (e == Especie.ciervo) {
        for (final (x, y) in const [(-.25, .07), (-.12, -.08), (.03, .08), (.14, -.05), (-.3, -.06)]) {
          c.punto(Offset(x, y), .025, k1);
        }
      } else if (e == Especie.lobo || e == Especie.perro && id % 3 != 2) {
        c.drawOval(Rect.fromCenter(center: Offset(-.02, 0), width: l * 1.5, height: a * .8), Paint()..color = oscuro(k0, .22));
      } else if (e == Especie.cabra) {
        c.drawPath(canto(const Offset(-.1, .03), .13, .1, id, n: 7), Paint()..color = k1);
      }
      c.restore();
      final r = switch (e) { Especie.ciervo => .13, Especie.gallina || Especie.cuervo => .085, Especie.conejo => .1, _ => .15 };
      if (e == Especie.ciervo) {
        for (final s in const [-1.0, 1.0]) {
          final p = Path()
            ..moveTo(cuello.dx, s * .06)
            ..quadraticBezierTo(cuello.dx - .06, s * .2, cuello.dx - .02, s * .38)
            ..moveTo(cuello.dx - .035, s * .2)
            ..lineTo(cuello.dx + .12, s * .27)
            ..moveTo(cuello.dx - .035, s * .27)
            ..lineTo(cuello.dx - .16, s * .34);
          c
            ..drawPath(p, raya(tinta, .085))
            ..drawPath(p, raya(const Color(0xFFD9BE93), .042));
        }
      }
      if (e == Especie.cabra) oreja(cuello.dx + .01, .07, .1, .035, const Color(0xFFD9BE93), .25);
      if (e == Especie.conejo) oreja(cuello.dx - .02, .05, .12, .04, k0, .15);
      if (e == Especie.perro || e == Especie.ciervo) oreja(cuello.dx, r * .85, .08, .05);
      if (e == Especie.gallina) c.bulto(redondo(cuello + const Offset(-.01, 0), .1, .035), const Color(0xFFD8433A), grueso: 0, borde: .025);
      c.bulto(redondo(cuello, r * 1.15, r), e == Especie.lobo ? claro(k0, .1) : k0, grueso: .04, borde: .042);
      if (e == Especie.lobo) {
        for (final s in const [-1.0, 1.0]) {
          c.bulto(Path()..addPolygon([cuello + Offset(-.1, s * .05), cuello + Offset(-.13, s * .18), cuello + Offset(.02, s * .12)], true), oscuro(k0, .25), grueso: 0, borde: .03);
        }
      }
      // Morro o pico, y los ojos.
      if (e == Especie.gallina || e == Especie.cuervo) {
        c.bulto(Path()..addPolygon([cuello + Offset(r * .9, -.035), cuello + Offset(r * .9 + .1, 0), cuello + Offset(r * .9, .035)], true), const Color(0xFFF0A93A), grueso: 0, borde: .022);
      } else {
        c
          ..bulto(redondo(cuello + Offset(r * 1.05, 0), r * .5, r * .48), k1, grueso: .02, borde: .035)
          ..punto(cuello + Offset(r * 1.4, 0), .035, tinta);
      }
      for (final s in const [-1.0, 1.0]) {
        c.punto(cuello + Offset(r * .45, s * r * .5), e == Especie.lobo ? .032 : .028, e == Especie.lobo ? const Color(0xFFFFD24A) : tinta);
      }
    });
