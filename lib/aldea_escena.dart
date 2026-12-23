part of 'aldea_mapa.dart';

/// Lo que hace cada cual, gesto a gesto. Para un oficio nuevo basta un caso en `_gestoDe`.

/// El sol: hacia dónde cae la sombra de un píxel de altura y cuánto se nota.
(double, double, double) sol(double h) {
  if (h < 5.5 || h > 20.5) return (.4, .3, .3);
  final t = (h - 5.5) / 15, alto = sin(pi * t);
  return (.4 + 1.25 * (1 - alto), .24 + .2 * t, .2 + .22 * alto);
}

/// Un momento de alguien: la postura y lo que pasa alrededor.
class Gesto {
  Gesto(this.pose, this.fase, {this.mira, this.util = false, this.arma, this.detras, this.delante});
  final Pose pose;
  final int fase;

  /// Hacia dónde mira, en casillas.
  final Punto? mira;
  final bool util;
  final Arma? arma;

  /// Lo que se pinta antes y después de la persona. Recibe dónde tiene los pies.
  final void Function(Offset)? detras, delante;
}

extension _Escena on MapaPintor {
  /// Un golpe cada `cada` segundos: la fase del cuerpo y cuánto hace que ha caído, de 0 a 1 (o -1 si está subiendo).
  (int, double) _golpe(Persona p, double cada) {
    final t = (m.reloj / cada + p.id * .37) % 1;
    return t < .42 ? (0, -1) : t < .52 ? (1, -1) : t < .74 ? (2, (t - .52) / .48) : (3, (t - .52) / .48);
  }

  /// Astillas, chispas o esquirlas que saltan desde un punto.
  void _saltan(Canvas c, Offset o, double t, List<Color> k, {int n = 5, double fuerza = 9}) {
    if (t < 0) return;
    for (var i = 0; i < n; i++) {
      final g = -2.6 + i * 2.1 / n + (i % 2) * .3, d = t * fuerza * (.7 + i % 3 * .3);
      c.drawRect(Rect.fromLTWH((o.dx + cos(g) * d).roundToDouble(), (o.dy + sin(g) * d + t * t * 13).roundToDouble(), i.isEven ? 2 : 1, 1), Paint()..color = k[i % k.length].withValues(alpha: 1 - t));
    }
  }

  void _chapoteo(Canvas c, Offset o, double t) => c.drawOval(
    Rect.fromCenter(center: o, width: 3 + t * 9, height: 1.5 + t * 4),
    Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: .7 * (1 - t)),
  );

  Gesto _gestoDe(Canvas c, Persona p, Punto s, bool fuera, void Function(ui.Image, Offset) pon) {
    final a = m.a, dir = p.id.isEven;
    switch (p.hace) {
      case Hace.pelea:
        final (f, _) = _golpe(p, .8);
        final lejos = a.mejorArma == Arma.mosquete || a.mejorArma == Arma.ballesta || a.mejorArma == Arma.arco;
        return Gesto(lejos ? Pose.pie : Pose.golpea, lejos ? 0 : f, arma: a.mejorArma, mira: a.zombis.isEmpty ? null : a.zombis.reduce((x, y) => x.sitio.a(s) < y.sitio.a(s) ? x : y).sitio);
      case Hace.fuego when p.menor && a.hora < 20:
        // Bolas de nieve por la plaza.
        final t = (m.reloj * .55 + p.id * .31) % 1, d = dir ? 1.0 : -1.0;
        return Gesto(Pose.pie, 0, mira: Punto(s.x + d, s.y - d), delante: (o) {
          if (t < .4 && a.dia <= finInvierno) pon(Dibujos.de('nieve'), o + Offset(d * (6 + t * 60), -7 - sin(t / .4 * pi) * 12));
        });
      case Hace.fuego:
        if (p.globo == 'fiesta' && p.globoHasta > a.paso) return Gesto(Pose.pie, 0, mira: centro);
        if (s.a(centro) > 5.5) return Gesto(Pose.pie, 0, mira: centro);
        return Gesto(Pose.sentada, (m.reloj * .8 + p.id * .4).floor() % 2, mira: centro, detras: (o) => pon(Dibujos.de('asiento'), o + const Offset(0, 2)));
      case Hace.escuela:
        return Gesto(Pose.sentada, (m.reloj * .4 + p.id * .3).floor() % 2, mira: Punto(s.x + .1, s.y - 2));
      case Hace.trabaja:
        break;
      default:
        return Gesto(Pose.pie, 0);
    }
    switch (p.oficio!) {
      case Oficio.lenador:
        final (f, t) = _golpe(p, 1.1);
        return Gesto(Pose.golpea, f, util: true, mira: Punto(s.x + .5, s.y - .5), delante: (o) => _saltan(c, o + const Offset(10, -8), t, const [Color(0xFFF0C98A), Color(0xFFC08A57)]));
      case Oficio.cantero:
        final (f, t) = _golpe(p, 1.3);
        return Gesto(Pose.golpea, f, util: true, mira: const Punto(7, 4.5), delante: (o) => _saltan(c, o + Offset(iso(s).dx > iso(const Punto(7, 4.5)).dx ? -11 : 11, -5), t, const [Colors.white, Color(0xFFFFD27A), humo], fuerza: 11));
      case Oficio.constructor when p.lleva.isEmpty:
        final (f, t) = _golpe(p, .7);
        final casa = a.casas.where((h) => h.enObra && h.sitio.a(s) < 3.2).firstOrNull?.sitio, al = casa ?? s.hacia(Punto(2 * s.x - 28, 2 * s.y - 28), 1);
        return Gesto(Pose.golpea, f, util: true, mira: al, delante: (o) => _saltan(c, o + Offset(iso(al).dx < iso(s).dx ? -9 : 9, -7), t, const [Color(0xFFFFD27A), Color(0xFFF0C98A)], n: 3, fuerza: 6));
      case Oficio.herrero:
        final (f, t) = _golpe(p, .9);
        final junto = a.hay(Edificio.taller);
        return Gesto(Pose.golpea, f, util: true, mira: Punto(s.x + .5, s.y - .5), detras: junto ? null : (o) => pon(Dibujos.de('yunque'), o + const Offset(10, 3)), delante: (o) => _saltan(c, o + const Offset(10, -6), t, const [Colors.white, Color(0xFFFFD27A), brasa], n: 7, fuerza: 12));
      case Oficio.pescador:
        // Lanza, espera, y a veces pica.
        final t = (m.reloj * .11 + p.id * .29) % 1, barca = a.sabe(Invento.barca), al = barca ? Punto(s.x - 1.2, s.y + 1.6) : s.hacia(const Punto(6.25, 49), 2.6), pica = t > .82, sube = t > .9 ? (t - .9) / .1 : 0.0;
        return Gesto(Pose.pie, 0, util: true, mira: al, detras: barca ? (o) => pon(Dibujos.de('barco1'), o + const Offset(0, 6)) : null, delante: (o) {
          final izq = iso(al).dx - iso(s).dx < 0 ? -1.0 : 1.0, f = o + (iso(al) - iso(s)) + Offset(0, sin(m.reloj * (pica ? 14 : 2) + p.id) * (pica ? 1.6 : .7)), punta = o + Offset(izq * 12, -19), cae = Offset.lerp(f, punta + const Offset(0, 8), sube)!;
          c.drawPath(Path()..moveTo(punta.dx, punta.dy)..quadraticBezierTo((punta.dx + cae.dx) / 2, max(punta.dy, cae.dy - 4), cae.dx, cae.dy), Paint()..style = PaintingStyle.stroke..strokeWidth = .6..color = const Color(0xCCF1F3F5));
          if (sube > 0) {
            pon(Dibujos.de('pez'), cae + const Offset(0, 5));
          } else {
            pon(Dibujos.de('boya'), cae + const Offset(0, 1));
            _chapoteo(c, f, pica ? m.reloj * 3 % 1 : (m.reloj * .5 + p.id * .2) % 1);
          }
        });
      case Oficio.cazador:
        // Acecha, apunta y suelta. El ciervo a veces se entera.
        final t = (m.reloj * .16 + p.id * .23) % 1, al = Punto(s.x + (dir ? 3.2 : -.6), s.y + (dir ? -.6 : 3.2)), pone = t > .35;
        return Gesto(pone ? Pose.pie : Pose.agachada, 0, util: pone, mira: al, detras: (_) {
          final huye = t > .8 ? (t - .8) * 5 : 0.0, o = iso(al) + Offset((dir ? 1 : -1) * huye * 46, -(sin(huye * pi * 5)).abs() * 4);
          if (huye < .9) pon(Dibujos.de('ciervo'), o);
        }, delante: (o) {
          if (t < .72 || t > .8) return;
          final f = Offset.lerp(o + const Offset(0, -10), iso(al) - const Offset(0, 6), (t - .72) / .08)!;
          c.drawLine(f, f + Offset(dir ? -6 : 6, 0), Paint()..strokeWidth = 1..color = tintaA);
        });
      case Oficio.explorador:
        final t = (m.reloj * .2 + p.id * .3) % 1;
        return Gesto(Pose.agachada, (m.reloj * 3 + p.id).floor() % 2, mira: Punto(s.x + (dir ? 1 : -1), s.y), delante: (o) {
          _saltan(c, o + Offset(dir ? 8 : -8, -2), (m.reloj * 1.4 + p.id * .3) % 1, const [humo, Color(0xFFC9C4BC)], n: 4, fuerza: 7);
          if (t > .8) pon(Dibujos.de(const ['i_hierro', 'i_medicina', 'i_comida'][p.id % 3]), o + Offset(0, -20 - (t - .8) * 20));
        });
      case Oficio.carnicero:
        final (f, t) = _golpe(p, 1);
        return Gesto(Pose.golpea, f, util: true, mira: Punto(s.x + .5, s.y - .5), detras: null, delante: (o) {
          pon(Dibujos.de('tajo'), o + const Offset(12, 5));
          _saltan(c, o + const Offset(11, -3), t, const [rojoA, Color(0xFFE38BA5)], n: 3, fuerza: 5);
        });
      case Oficio.inventor:
        final (f, t) = _golpe(p, 1.6);
        return Gesto(f == 2 ? Pose.golpea : Pose.pie, f, util: true, mira: Punto(s.x + .5, s.y - .5), delante: (o) {
          pon(Dibujos.de('banco'), o + const Offset(12, 5));
          _saltan(c, o + const Offset(12, -5), t, const [Color(0xFF8FC0DE), Colors.white, Color(0xFFFFD27A)], n: 6, fuerza: 10);
        });
      case Oficio.sanador:
        return Gesto(Pose.agachada, (m.reloj * 1.2 + p.id).floor() % 2, mira: Punto(s.x - 1, s.y));
      case Oficio.educador:
        return Gesto(Pose.golpea, (m.reloj * .7).floor() % 2 == 0 ? 1 : 3, util: true, mira: Punto(s.x + .5, s.y - .5), detras: a.hay(Edificio.escuela) ? null : (o) => pon(Dibujos.de('pizarra'), o + const Offset(13, 0)));
      case Oficio.hogar:
        return Gesto(Pose.agachada, (m.reloj * 1.6 + p.id * .5).floor() % 2, mira: const Punto(28, 30.4));
      default:
        return Gesto(Pose.pie, 0, util: p.oficio != Oficio.guardia, arma: p.oficio == Oficio.guardia ? a.mejorArma : null, mira: Punto(2 * s.x - 28, 2 * s.y - 28));
    }
  }

  /// Zetas que suben. Se pintan por encima de la noche.
  void _zetas(Canvas c, Offset o, int id, Paint q) {
    for (var k = 0; k < 3; k++) {
      final t = (m.reloj * .32 + k / 3 + id * .17) % 1;
      c.drawImage(Dibujos.de(t > .5 ? 'zeta' : 'zetita'), (o + Offset(sin(t * 5 + id) * 2 + t * 7, -t * 17)).roundedToPixel, Paint()..filterQuality = q.filterQuality..color = Colors.white.withValues(alpha: sin(t * pi)));
    }
  }
}

extension on Offset {
  Offset get roundedToPixel => Offset(dx.roundToDouble(), dy.roundToDouble());
}
