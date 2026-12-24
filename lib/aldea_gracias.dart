/// Las curiosidades de Empalizada: cosas sin sentido que aparecen por el valle. No dan nada ni quitan nada.
///
/// Las de `gracias` salen una por día cerca de casa; las de `graciasValle` están siempre, lejos. Para añadir una basta con otra línea.
/// En `gracias`, siempre al final: el orden dice qué día sale y cuáles has visto ya.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_bosque.dart';
import 'aldea_minions.dart';
import 'aldea_pincel.dart';
import 'aldea_reglas.dart';
import 'aldea_trastos.dart';

class Gracia {
  const Gracia(this.id, this.frase, this.pinta, {this.sitio, this.brilla = false});
  final String id;

  /// Lo que se lee al tocarla.
  final String Function(Aldea) frase;

  /// La pinta alrededor de (0, 0), en casillas, en el momento `t`. `tu` es hacia dónde estás.
  final void Function(Canvas c, double t, Aldea a, Offset tu) pinta;

  /// Su sitio, si no le vale uno cualquiera. Se escribe para el valle del derecho.
  final Punto Function(Aldea)? sitio;

  /// Se ve también a oscuras.
  final bool brilla;
}

/// Un dibujo que no cambia: se hace una vez.
void _pon(Canvas c, String id, Offset o, void Function(Canvas c) f, {double giro = 0, double esc = 1, bool vuelta = false}) => Estampa('gracia$id', const Rect.fromLTRB(-2, -2, 2, 2), 72, f).pon(c, o, giro: giro, esc: esc, vuelta: vuelta);

/// Huellas, de un sitio a otro.
void _rastro(Canvas c, Offset a, Offset b) {
  final d = b - a, n = (d.distance / .28).floor(), l = Offset(-d.dy, d.dx) / d.distance * .07;
  for (var k = 0; k <= n; k++) {
    c.drawOval(Rect.fromCenter(center: a + d * (k / n) + (k.isEven ? l : -l), width: .11, height: .09), Paint()..color = const Color(0x40243050));
  }
}

void _pinguino(Canvas c, {bool bufanda = true}) {
  c
    ..sombrea(redondo(Offset.zero, .3), .4)
    ..bulto(redondo(const Offset(-.12, .3), .1, .07), const Color(0xFFF0A93A), grueso: 0, borde: .03)
    ..bulto(redondo(const Offset(.12, .3), .1, .07), const Color(0xFFF0A93A), grueso: 0, borde: .03)
    ..bulto(redondo(const Offset(-.27, .05), .08, .18), const Color(0xFF2B2E3D), grueso: .02, borde: .04)
    ..bulto(redondo(const Offset(.27, .05), .08, .18), const Color(0xFF2B2E3D), grueso: .02, borde: .04)
    ..bulto(redondo(Offset.zero, .28, .33), const Color(0xFF2B2E3D), grueso: .05, borde: .045)
    ..drawOval(Rect.fromCenter(center: const Offset(0, .1), width: .34, height: .4), Paint()..color = const Color(0xFFF7F5EF));
  if (bufanda) c.bulto(cuadro(-.24, -.04, .48, .11, .05), const Color(0xFFD23B3B), grueso: .02, borde: .035);
  c
    ..bulto(redondo(const Offset(0, -.16), .22, .2), const Color(0xFF2B2E3D), grueso: .04, borde: .045)
    ..drawOval(Rect.fromCenter(center: const Offset(0, -.09), width: .3, height: .18), Paint()..color = const Color(0xFFF7F5EF))
    ..punto(const Offset(-.07, -.12), .03, tinta)
    ..punto(const Offset(.07, -.12), .03, tinta)
    ..bulto(Path()..addPolygon(const [Offset(-.05, -.06), Offset(.05, -.06), Offset(0, .02)], true), const Color(0xFFF0A93A), grueso: 0, borde: .022);
}

/// Un muñeco de nieve, visto desde arriba: tres bolas, dos ramas y su nariz.
void muneco(Canvas c) {
  const n = Color(0xFFF4F9FD);
  c.sombrea(redondo(Offset.zero, .5), .7);
  for (final s in const [-1.0, 1.0]) {
    c
      ..linea(s * .3, .05, s * .85, -.15, tinta, .1)
      ..linea(s * .3, .05, s * .85, -.15, maderaVieja, .05);
  }
  c
    ..bulto(redondo(const Offset(0, .12), .5, .46), n, grueso: .12, borde: .055)
    ..bulto(redondo(const Offset(0, -.02), .38, .35), n, grueso: .09, borde: .045)
    ..bulto(cuadro(-.3, .1, .6, .12, .05), const Color(0xFFD23B3B), grueso: .02, borde: .035)
    ..bulto(redondo(const Offset(0, -.16), .28), n, grueso: .07, borde: .05)
    ..punto(const Offset(-.1, -.12), .035, tinta)
    ..punto(const Offset(.1, -.12), .035, tinta)
    ..bulto(Path()..addPolygon(const [Offset(-.04, -.05), Offset(.04, -.05), Offset(.02, .17)], true), const Color(0xFFE8823A), grueso: 0, borde: .025)
    ..bulto(redondo(const Offset(0, -.3), .22, .13), const Color(0xFF2B2E3D), grueso: .04, borde: .045);
}

void _tele(Canvas c, bool chispa) {
  c
    ..sombrea(cuadro(-.42, -.3, .84, .6), .5)
    ..linea(-.1, -.3, -.34, -.62, tinta, .045)
    ..linea(.1, -.3, .34, -.62, tinta, .045);
  tablas(c, const Rect.fromLTWH(-.42, -.3, .84, .6), madera, ancho: .2);
  c.bulto(cuadro(-.34, -.2, .5, .42, .1), const Color(0xFF9FD6E6), grueso: 0, borde: .04);
  for (var k = 0; k < 14; k++) {
    final a = azarDe(k, chispa ? 3 : 8), b = azarDe(chispa ? 5 : 2, k);
    c.drawRect(Rect.fromLTWH(-.31 + a * .4, -.17 + b * .34, .06, .03), Paint()..color = k.isEven ? Colors.white : const Color(0xFF35506B));
  }
  c.punto(const Offset(.29, -.08), .05, const Color(0xFFE7B23F));
}

final gracias = <Gracia>[
  Gracia('ciervo', (_) => 'Te mira. Lleva así desde el martes.', (c, t, _, tu) {
    _rastro(c, const Offset(-3, -1.4), const Offset(-.5, -.1));
    animal(c, Offset.zero, Especie.ciervo, 0, giro: tu.direction, esc: 1.15);
  }),
  Gracia('esqui', (_) => 'Pasó por los dos lados del árbol. A la vez.', (c, _, _, _) {
    for (final s in const [-1.0, 1.0]) {
      final p = Path();
      for (var k = -30; k <= 20; k++) {
        final x = k * .1, abre = .1 + .75 * exp(-pow((x + .8) / .6, 2)), o = Offset(x, x * .5 + s * abre);
        k == -30 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      c.drawPath(p, raya(const Color(0x553A4A70), .07));
    }
    c.drawOval(Rect.fromCenter(center: const Offset(-1.3, .1), width: 1.9, height: 1.8), Paint()..color = const Color(0x4414182E));
    c.pieza(arbol(6, Tiempo.invierno), const Offset(-.8, -.4), esc: .62);
    _pon(c, 'clavado', const Offset(2.3, 1.2), (c) => _clavado(c));
  }),
  Gracia('conejo', (_) => 'Dos orejas y una opinión sobre vuestra empalizada.', (c, t, _, _) {
    final sale = t % 7 < 4.5;
    _rastro(c, const Offset(2.6, -1.2), const Offset(.5, -.1));
    _pon(c, sale ? 'orejas' : 'hoyo', Offset.zero, (c) {
      c
        ..bulto(canto(Offset.zero, .55, .42, 3, n: 9), const Color(0xFF8A6A4E), grueso: .06, borde: .05)
        ..bulto(redondo(const Offset(0, .02), .34, .25), const Color(0xFF2B2430), grueso: 0, borde: .04);
      if (!sale) return;
      for (final s in const [-1.0, 1.0]) {
        c
          ..bulto(redondo(Offset(s * .12, -.3), .08, .24), const Color(0xFFE9E3D6), grueso: .02, borde: .04)
          ..drawOval(Rect.fromCenter(center: Offset(s * .12, -.28), width: .07, height: .3), Paint()..color = const Color(0xFFE8A9B4));
      }
      c
        ..bulto(redondo(Offset.zero, .22, .2), const Color(0xFFE9E3D6), grueso: .04, borde: .04)
        ..punto(const Offset(-.08, -.02), .035, tinta)
        ..punto(const Offset(.08, -.02), .035, tinta)
        ..punto(const Offset(0, .07), .03, const Color(0xFFD98CA4));
    });
  }),
  Gracia('muneco', (a) => a.dia < 12 ? 'Un muñeco de nieve. Ayer estaba un poco más lejos.' : a.dia < 24 ? 'Cada mañana amanece más cerca. Nadie le ha visto andar.' : 'Ha llegado. No llama. Solo espera.', (c, _, _, _) => _pon(c, 'muneco', Offset.zero, muneco),
      sitio: (a) => Punto(31.4, min(53, max(45.6, 53 - max(0, a.dia - 4) * .32)))),
  Gracia('pinguino', (_) => 'Le vendieron un billete al Polo Sur. Pide hablar con alguien.', (c, t, _, _) {
    _rastro(c, const Offset(2.7, .9), const Offset(.5, .2));
    _pon(c, 'pinguino', Offset(0, sin(t * 2) * .02), (c) {
      _pinguino(c);
      c
        ..bulto(cuadro(.42, .05, .42, .34, .06), const Color(0xFF8A5B38), grueso: .05, borde: .045)
        ..drawArc(const Rect.fromLTWH(.54, -.05, .18, .16), pi, pi, false, raya(tinta, .045));
    }, vuelta: t % 5 > 2.5);
  }),
  Gracia('sofa', (_) => 'SE VENDE. Poco uso. Motivo: fin del mundo.', (c, t, _, _) {
    _pon(c, 'sofa', const Offset(-.7, .2), (c) {
      c
        ..sombrea(cuadro(-.9, -.45, 1.8, .95), .35)
        ..bulto(cuadro(-.9, -.45, 1.8, .95, .16), const Color(0xFFB53A44), grueso: .09, borde: .06)
        ..bulto(cuadro(-.66, -.18, .64, .58, .1), const Color(0xFFD5525A), grueso: .07, borde: .045)
        ..bulto(cuadro(.02, -.18, .64, .58, .1), const Color(0xFFD5525A), grueso: .07, borde: .045)
        ..bulto(cuadro(-.95, -.3, .26, .8, .1), const Color(0xFFB53A44), grueso: .05, borde: .05)
        ..bulto(cuadro(.69, -.3, .26, .8, .1), const Color(0xFFB53A44), grueso: .05, borde: .05);
    });
    final x = (t * 3).floor().isEven;
    _pon(c, 'tele$x', const Offset(1.15, .5), (c) => _tele(c, x));
    _pon(c, 'cartel', const Offset(.7, -1), (c) {
      c.linea(0, 0, 0, .5, maderaVieja, .09);
      tablas(c, const Rect.fromLTWH(-.5, -.3, 1, .5), maderaClara, ancho: .25);
      for (final (y, l) in const [(-.14, .7), (.04, .5)]) {
        c.linea(-l / 2, y, l / 2, y, tinta, .06);
      }
    });
  }),
  Gracia('yeti', (_) => 'No pica nada. Lleva desde 1987.', (c, t, _, _) {
    _pon(c, 'yeti', Offset(0, sin(t * 1.4) * .03), (c) {
      const n = Color(0xFFEFF5FA);
      c
        ..sombrea(redondo(Offset.zero, .8), .6)
        ..bulto(matojo(const Offset(0, .15), .85, 4, n: 13, bola: .34), n, grueso: .13, borde: .06)
        ..bulto(matojo(const Offset(-.62, .5), .26, 2, n: 7), n, grueso: .06, borde: .05)
        ..bulto(matojo(const Offset(.62, .5), .26, 5, n: 7), n, grueso: .06, borde: .05)
        ..bulto(matojo(const Offset(0, -.15), .52, 7, n: 11, bola: .32), n, grueso: .09, borde: .055)
        ..bulto(redondo(const Offset(0, -.03), .32, .27), const Color(0xFF9DB9D0), grueso: .04, borde: .04)
        ..punto(const Offset(-.11, -.07), .045, tinta)
        ..punto(const Offset(.11, -.07), .045, tinta)
        ..drawArc(const Rect.fromLTWH(-.1, .02, .2, .12), pi, pi, false, raya(tinta, .035))
        ..bulto(cuadro(-.42, -.5, .84, .2, .09), const Color(0xFFE7B23F), grueso: .04, borde: .045);
      tronco(c, const Offset(.55, .55), const Offset(1.7, 1.15), .04, maderaClara);
    });
    final b = Offset(1.9, 1.95 + sin(t * 1.7) * .05);
    c
      ..linea(1.7, 1.15, b.dx, b.dy, const Color(0xFFF3EBDD), .025)
      ..bulto(redondo(b, .1), const Color(0xFFD23B3B), grueso: .02, borde: .035);
  }, sitio: (_) => const Punto(11.5, 51.2)),
  Gracia('cabra', (_) => 'Sigue un rastro fresco. Es el suyo.', (c, t, _, _) {
    for (var k = 0; k < 40; k++) {
      final g = k * pi / 20;
      c.drawOval(Rect.fromCenter(center: Offset(cos(g), sin(g) * .9) * (k.isEven ? 1.55 : 1.4), width: .11, height: .09), Paint()..color = const Color(0x40243050));
    }
    final g = t * .5;
    animal(c, Offset(cos(g), sin(g) * .9) * 1.47, Especie.cabra, 0, giro: g + pi / 2, anda: t * 8);
  }),
  Gracia('helado', (_) => 'Congelado el primer día. Ha parpadeado. ¿No?', (c, t, _, _) {
    final cierra = t % 8 > 7.7;
    _pon(c, 'helado$cierra', Offset.zero, (c) {
      final p = cuadro(-.75, -.75, 1.5, 1.5, .16);
      c.sombrea(p, .6);
      criatura(c, const Offset(0, .05), cierra ? 'topo' : 'andante', 0, 0);
      c
        ..drawPath(p, Paint()..color = const Color(0x8CB9E2F0))
        ..drawPath(p, raya(tinta, .06))
        ..drawPath(cuadro(-.65, -.65, 1.3, 1.3, .12), raya(const Color(0xB3FFFFFF), .05))
        ..linea(-.5, -.1, -.1, -.5, Colors.white, .08)
        ..linea(-.5, .1, -.3, -.1, Colors.white, .05);
    });
  }),
  Gracia('semaforo', (_) => 'El último semáforo. La gallina no piensa saltárselo.', (c, t, _, _) {
    final f = t % 12, pasa = f > 7, x = pasa ? min(1.0, (f - 7) / 3) : 0.0;
    for (var k = 0; k < 5; k++) {
      c.drawRect(Rect.fromLTWH(-.6 + k * .42, -.3, .24, 1), Paint()..color = const Color(0xCCF4F1EA));
    }
    _pon(c, 'semaforo$pasa', const Offset(-1.15, -.3), (c) {
      c
        ..linea(0, .3, 0, .85, tinta, .16)
        ..linea(0, .3, 0, .85, hierroK, .09)
        ..sombrea(cuadro(-.24, -.7, .48, 1.05), .5)
        ..bulto(cuadro(-.24, -.7, .48, 1.05, .1), const Color(0xFF3A3D4C), grueso: .06, borde: .055);
      for (final (y, k, va) in [(-.47, const Color(0xFFF2473C), !pasa), (-.17, const Color(0xFFFFC94A), false), (.13, const Color(0xFF55D06A), pasa)]) {
        if (va) c.drawCircle(Offset(0, y), .24, Paint()..color = k.withValues(alpha: .35));
        c.bulto(redondo(Offset(0, y), .115), va ? k : oscuro(k, .72), grueso: 0, borde: .03);
      }
    });
    animal(c, Offset(-.75 + x * 2.3, .2), Especie.gallina, 0, anda: pasa && x < 1 ? t * 12 : null);
  }, brilla: true),
  Gracia('angel', (_) => 'Un ángel de nieve. El de al lado pesa trescientos kilos.', (c, _, _, _) {
    for (final (x, k) in const [(-1.4, .55), (1.0, 1.25)]) {
      var p = redondo(Offset(x, .5 * k), .42 * k, .5 * k);
      for (final q in [redondo(Offset(x, -.42 * k), .24 * k), redondo(Offset(x - .5 * k, 0), .5 * k, .32 * k), redondo(Offset(x + .5 * k, 0), .5 * k, .32 * k)]) {
        p = Path.combine(PathOperation.union, p, q);
      }
      c
        ..drawPath(p, Paint()..color = const Color(0xFFCBDAE8))
        ..drawPath(Path.combine(PathOperation.difference, p, p.shift(const Offset(-.08, .09))), Paint()..color = const Color(0xFF9DB4CD))
        ..drawPath(p, raya(const Color(0xFF8FA8C4), .04));
    }
  }),
  Gracia('ovni', (a) => a.noche ? 'Prueban con la cabra. La cabra, tranquila.' : 'Un círculo perfecto. Esta noche, a mirar.', (c, t, a, _) {
    for (final r in const [1.55, 1.05]) {
      c.drawCircle(Offset.zero, r, raya(const Color(0x66506A3A), .24));
    }
    if (!a.noche) return;
    c.drawCircle(Offset.zero, 1.5 + sin(t * 3) * .05, Paint()..color = const Color(0x5999F5C8));
    animal(c, const Offset(0, .15), Especie.cabra, 0, giro: t * .6, esc: 1.1 + sin(t) * .12);
    _pon(c, 'ovni', Offset(sin(t) * .2 + .9, -1.1 + sin(t * 1.7) * .15), (c) {
      c
        ..bulto(redondo(Offset.zero, 1.05, .85), const Color(0xFF9AA2B8), grueso: .14, borde: .065)
        ..bulto(redondo(const Offset(0, -.08), .5, .42), const Color(0xFF8FE3E8), grueso: .1, borde: .055);
      for (var k = 0; k < 9; k++) {
        c.bulto(redondo(Offset(cos(k * .698) * .8, sin(k * .698) * .64), .08), const Color(0xFFFFE04A), grueso: 0, borde: .03);
      }
    });
  }, brilla: true),
];

/// Quien no vio venir la pared: los esquís al aire.
void _clavado(Canvas c) {
  c
    ..sombrea(redondo(Offset.zero, .5), .1)
    ..bulto(canto(Offset.zero, .55, .5, 2, n: 9), const Color(0xFFE3ECF4), grueso: .1, borde: .05);
  for (final (x, g) in const [(-.14, -.15), (.14, .2)]) {
    c.en(Offset(x, 0), () => c
      ..bulto(cuadro(-.06, -1.15, .12, 1.2, .06), const Color(0xFF3E74A8), grueso: .03, borde: .04)
      ..bulto(cuadro(-.09, -.4, .18, .3, .05), const Color(0xFF3A3D4C), grueso: .03, borde: .04), giro: g);
  }
}

/// Las del valle entero. Su sitio, para el valle del derecho; se mueven a su aire.
class GraciaValle {
  const GraciaValle(this.sitio, this.frase, this.pinta);
  final Offset sitio;
  final String frase;
  final void Function(Canvas c, double t) pinta;
}

final graciasValle = <GraciaValle>[
  GraciaValle(const Offset(8, -30), 'Un globo remendado. En la cesta, una nota: «Ahora vuelvo».', (c, t) {
    final d = Offset(sin(t * .11) * 9, sin(t * .5) * .6 + cos(t * .07) * 3);
    c.drawOval(Rect.fromCenter(center: d + const Offset(-5, 5.4), width: 5.4, height: 4.8), Paint()..color = const Color(0x3314182E));
    Estampa('globo', const Rect.fromLTRB(-3.4, -3.4, 3.4, 3.4), 40, (c) {
      const r = 3.0;
      for (var k = 0; k < 10; k++) {
        final p = Path()
          ..moveTo(0, 0)
          ..arcTo(Rect.fromCircle(center: Offset.zero, radius: r), k * pi / 5, pi / 5, false)
          ..close(), g = k * pi / 5 + pi / 10, luz = cos(g + pi / 4), b = k.isEven ? const Color(0xFFD8433A) : const Color(0xFFF5EBDA);
        c
          ..drawPath(p, Paint()..color = luz > 0 ? claro(b, luz * .25) : oscuro(b, -luz * .3))
          ..drawPath(p, raya(oscuro(b, .4), .06));
      }
      c
        ..drawCircle(Offset.zero, r, raya(tinta, .13))
        ..bulto(cuadro(.7, .2, .9, .8, .08), const Color(0xFF4E8CC4), grueso: .08, borde: .06)
        ..drawPath(cuadro(.62, .12, 1.06, .96, .08), raya(const Color(0xFFFFE9A6), .05))
        ..bulto(redondo(Offset.zero, .38), const Color(0xFFE7B23F), grueso: .08, borde: .07);
    }).pon(c, d);
  }),
  GraciaValle(const Offset(-17, 46), 'El monstruo del lago. Alguien le ha tejido una bufanda.', (c, t) {
    final s = (sin(t * .35) * 1.4 + .6).clamp(0.0, 1.0);
    c
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: 6, height: 4.4), Paint()..color = const Color(0x66143E4E))
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: 6.2 + sin(t * 2) * .2, height: 4.6 + sin(t * 2) * .2), raya(const Color(0x8CFFFFFF), .1));
    if (s < .05) return;
    Estampa('nessie', const Rect.fromLTRB(-3, -3, 3, 3), 44, (c) {
      const k = Color(0xFF4F9A6E);
      for (final (x, y, r) in const [(-1.9, .9, .5), (-1.2, .55, .7)]) {
        c.bulto(redondo(Offset(x, y), r, r * .8), k, grueso: .12, borde: .08);
      }
      c
        ..bulto(redondo(const Offset(-.1, .1), .95, .75), k, grueso: .15, borde: .08)
        ..linea(.3, 0, 1.3, -.8, tinta, .78)
        ..linea(.3, 0, 1.3, -.8, k, .62)
        ..linea(.6, -.55, 1.15, .05, tinta, .42)
        ..linea(.6, -.55, 1.15, .05, const Color(0xFFD23B3B), .28)
        ..bulto(redondo(const Offset(1.6, -1.05), .62, .5), k, grueso: .1, borde: .08)
        ..bulto(redondo(const Offset(1.98, -1.18), .28, .24), claro(k, .15), grueso: .05, borde: .06);
      for (final o in const [Offset(1.5, -1.3), Offset(1.72, -.86)]) {
        c
          ..bulto(redondo(o, .13), Colors.white, grueso: 0, borde: .04)
          ..punto(o + const Offset(.04, -.02), .06, tinta);
      }
    }).pon(c, Offset(0, (1 - s) * .5), esc: .6 + .4 * s, alfa: s);
  }),
  GraciaValle(const Offset(-24, 62), 'Ensayan. El estreno es el día que se rompa el hielo.', (c, t) {
    for (var k = 0; k < 3; k++) {
      final g = t * .9 - k * .55;
      _pon(c, 'patina$k', Offset(sin(g) * 4.4, sin(g * 2) * 1.8), (c) => _pinguino(c, bufanda: k == 0), esc: 1.7, vuelta: cos(g) < 0);
    }
  }),
  GraciaValle(const Offset(-8, 82), 'Próxima parada: ninguna. Hay gente dentro, esperando.', (c, t) {
    Estampa('tren', const Rect.fromLTRB(-5, -2, 5, 2), 40, (c) {
      for (var x = -4.6; x < 4.7; x += .6) {
        c.bulto(cuadro(x, -1.1, .28, 2.2, .03), maderaVieja, grueso: .04, borde: .04);
      }
      for (final y in const [-.75, .75]) {
        c
          ..linea(-4.7, y, 4.7, y, tinta, .16)
          ..linea(-4.7, y, 4.7, y, hierroK, .09);
      }
      for (final x in const [-4.1, .15]) {
        final p = cuadro(x, -.95, 3.95, 1.9, .22);
        c
          ..sombrea(p, .8)
          ..bulto(p, const Color(0xFF3F6FA8), grueso: .14, borde: .08)
          ..drawRect(Rect.fromLTWH(x + .2, -.12, 3.55, .24), Paint()..color = const Color(0xFFF3EBDD));
        for (var k = 0; k < 4; k++) {
          c.bulto(cuadro(x + .4 + k * .86, -.66, .55, .36, .06), const Color(0xFFFFE08A), grueso: 0, borde: .05);
          c.punto(Offset(x + .67 + k * .86, -.42), .12, tinta);
        }
      }
    }).pon(c, Offset.zero, giro: -.12);
  }),
  GraciaValle(const Offset(72, -13), 'Midió la bajada. La subida, no.', (c, t) {
    for (final s in const [-.2, .2]) {
      c.drawPath(
          Path()
            ..moveTo(s, 0)
            ..quadraticBezierTo(s - 4, -4, s - 2, -9),
          raya(const Color(0x66506080), .12));
    }
    _pon(c, 'clavado', Offset.zero, (c) => _clavado(c), esc: 1.8);
  }),
];
