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

/// Huellas, de un sitio a otro.
void _rastro(Canvas c, Offset a, Offset b) {
  final d = b - a, n = (d.distance / .28).floor(), l = Offset(-d.dy, d.dx) / d.distance * .07;
  for (var k = 0; k <= n; k++) {
    c.drawOval(Rect.fromCenter(center: a + d * (k / n) + (k.isEven ? l : -l), width: .11, height: .09), Paint()..color = const Color(0x40243050));
  }
}

final gracias = <Gracia>[
  Gracia('ciervo', (_) => 'Te mira. Lleva así desde el martes.', (c, t, _, tu) {
    _rastro(c, const Offset(-3, -1.4), const Offset(-.5, -.1));
    bicho(c, Offset.zero, Especie.ciervo, 0, giro: tu.direction, esc: 1.15);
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
    c
      ..cosa(arbol(6, Tiempo.invierno), const Offset(-.8, -.4), esc: .62)
      ..cosa('g_esquis', const Offset(2.3, 1.2));
  }),
  Gracia('conejo', (_) => 'Dos orejas y una opinión sobre vuestra empalizada.', (c, t, _, _) {
    final sale = t % 7 < 4.5;
    _rastro(c, const Offset(2.6, -1.2), const Offset(.5, -.1));
    c.cosa(sale ? 'g_hoyo1' : 'g_hoyo0', Offset.zero);
  }),
  Gracia('muneco', (a) => a.dia < 12 ? 'Un muñeco de nieve. Ayer estaba un poco más lejos.' : a.dia < 24 ? 'Cada mañana amanece más cerca. Nadie le ha visto andar.' : 'Ha llegado. No llama. Solo espera.', (c, _, _, _) => c.cosa('muneco', Offset.zero),
      sitio: (a) => Punto(31.4, min(53, max(45.6, 53 - max(0, a.dia - 4) * .32)))),
  Gracia('pinguino', (_) => 'Le vendieron un billete al Polo Sur. Pide hablar con alguien.', (c, t, _, _) {
    _rastro(c, const Offset(2.7, .9), const Offset(.5, .2));
    c
      ..cosa('g_pinguino', Offset(0, sin(t * 2) * .02))
      ..cosa('g_maleta', const Offset(.68, .22));
  }),
  Gracia('sofa', (_) => 'SE VENDE. Poco uso. Motivo: fin del mundo.', (c, t, _, _) {
    c
      ..cosa('g_sofa', const Offset(-.7, .2))
      ..cosa('g_tele', const Offset(1.15, .5))
      ..cosa('g_cartel', const Offset(.7, -1));
    // La tele parpadea: alguien se dejó puesto el canal de la nieve.
    c.drawCircle(const Offset(1.05, .5), .5 + .08 * sin(t * 9), Paint()..color = const Color(0x2299DDEE));
  }),
  Gracia('yeti', (_) => 'No pica nada. Lleva desde 1987.', (c, t, _, _) {
    c.cosa('g_yeti', Offset(0, sin(t * 1.4) * .03));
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
    bicho(c, Offset(cos(g), sin(g) * .9) * 1.47, Especie.cabra, 0, giro: g + pi / 2, anda: t * 8);
  }),
  Gracia('helado', (_) => 'Congelado el primer día. Ha parpadeado. ¿No?', (c, t, _, _) {
    c.cosa('g_helado', Offset.zero);
    if (t % 8 > 7.7) c.drawCircle(const Offset(.14, 0), .16, Paint()..color = const Color(0x99B9E2F0));
  }),
  Gracia('semaforo', (_) => 'El último semáforo. La gallina no piensa saltárselo.', (c, t, _, _) {
    final f = t % 12, pasa = f > 7, x = pasa ? min(1.0, (f - 7) / 3) : 0.0;
    for (var k = 0; k < 5; k++) {
      c.drawRect(Rect.fromLTWH(-.6 + k * .42, -.3, .24, 1), Paint()..color = const Color(0xCCF4F1EA));
    }
    c.cosa(pasa ? 'g_semaforo1' : 'g_semaforo0', const Offset(-1.15, -.3));
    bicho(c, Offset(-.75 + x * 2.3, .2), Especie.gallina, 0, anda: pasa && x < 1 ? t * 12 : null);
  }, brilla: true),
  Gracia('angel', (_) => 'Un ángel de nieve. El de al lado pesa trescientos kilos.', (c, _, _, _) => c.pieza('g_angel', Offset.zero)),
  Gracia('ovni', (a) => a.noche ? 'Prueban con la cabra. La cabra, tranquila.' : 'Un círculo perfecto. Esta noche, a mirar.', (c, t, a, _) {
    for (final r in const [1.55, 1.05]) {
      c.drawCircle(Offset.zero, r, raya(const Color(0x66506A3A), .24));
    }
    if (!a.noche) return;
    c.drawCircle(Offset.zero, 1.5 + sin(t * 3) * .05, Paint()..color = const Color(0x5999F5C8));
    bicho(c, const Offset(0, .15), Especie.cabra, 0, giro: t * .6, esc: 1.1 + sin(t) * .12);
    c.pieza('g_ovni', Offset(sin(t) * .2 + .9, -1.1 + sin(t * 1.7) * .15));
  }, brilla: true),
];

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
    c
      ..sombraDe('g_globo', d + const Offset(-4.4, 4.8), alfa: .4)
      ..pieza('g_globo', d);
  }),
  GraciaValle(const Offset(-17, 46), 'El monstruo del lago. Alguien le ha tejido una bufanda.', (c, t) {
    final s = (sin(t * .35) * 1.4 + .6).clamp(0.0, 1.0);
    c
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: 6, height: 4.4), Paint()..color = const Color(0x66143E4E))
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: 6.2 + sin(t * 2) * .2, height: 4.6 + sin(t * 2) * .2), raya(const Color(0x8CFFFFFF), .1));
    if (s < .05) return;
    c.pieza('g_nessie', Offset(0, (1 - s) * .5), esc: .6 + .4 * s, alfa: s);
  }),
  GraciaValle(const Offset(-24, 62), 'Ensayan. El estreno es el día que se rompa el hielo.', (c, t) {
    for (var k = 0; k < 3; k++) {
      final g = t * .9 - k * .55;
      c.cosa(k == 0 ? 'g_pinguino' : 'g_pinguino0', Offset(sin(g) * 4.4, sin(g * 2) * 1.8), esc: 1.7);
    }
  }),
  GraciaValle(const Offset(-8, 82), 'Próxima parada: ninguna. Hay gente dentro, esperando.', (c, t) => c.cosa('l_tren', Offset.zero, giro: -.12)),
  GraciaValle(const Offset(72, -13), 'Midió la bajada. La subida, no.', (c, t) {
    for (final s in const [-.2, .2]) {
      c.drawPath(
          Path()
            ..moveTo(s, 0)
            ..quadraticBezierTo(s - 4, -4, s - 2, -9),
          raya(const Color(0x66506080), .12));
    }
    c.cosa('g_esquis', Offset.zero, esc: 1.8);
  }),
];
