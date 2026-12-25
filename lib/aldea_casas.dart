/// Qué pieza pintada le toca a cada edificio, a cada obra y a cada trozo de muro. Sin tejados: siempre se ve lo que hay dentro.
///
/// Las piezas salen de `herramientas/pintor`. Un edificio nuevo es una función en `edificios.py`, una línea en `hornea.py` y, si hace falta, un caso en `casa`.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea_pincel.dart';
import 'aldea_reglas.dart';

/// Medio ancho y medio alto de cada edificio, con su nivel.
(double, double) planta(Edificio e, int nivel) => switch (e) {
      Edificio.hoguera => (.8, .8),
      Edificio.tienda => (1.15, 1.05),
      Edificio.torre => const [(1.0, 1.0), (1.0, 1.0), (1.15, 1.15), (1.3, 1.3)][nivel],
      Edificio.huerto => (1.5, 1.35),
      _ => const [(1.35, 1.35), (1.4, 1.4), (1.5, 1.48), (1.62, 1.55)][nivel],
    };

/// Los nombres de sus piezas en `assets/valle`. Donde hay otra parcela pegada, la versión sin cuartos de fuera.
String casa(Edificio e, int nivel, int parcela) {
  final n = max(1, nivel), z = n > 1 && _estrecha(parcela) ? 'z' : '';
  return switch (e) {
    Edificio.hoguera => 'hoguera1',
    Edificio.tienda => 'tienda${parcela % 4}',
    Edificio.cabana => 'cabana$n${parcela % 3}$z',
    Edificio.torre => 'torre$n',
    Edificio.calabozo => 'calabozo1',
    _ => '${e.name}$n$z',
  };
}

/// ¿Hay otra parcela tan cerca, al norte o al este, que no caben los cuartos nuevos?
bool _estrecha(int k) {
  final p = parcelas[k];
  return parcelas.any((q) => (q.y - p.y).abs() < 2.9 && q.x - p.x > .5 && q.x - p.x < 3.95 || (q.x - p.x).abs() < 3.1 && p.y - q.y > .5 && p.y - q.y < 4.1);
}

/// Lo que se tuerce cada edificio: nadie los plantó con escuadra. Donde hay vecinos pegados, casi nada.
double giroDe(Edificio e, int parcela) => e == Edificio.hoguera || e == Edificio.huerto ? 0 : (azarDe(parcela, 77) - .5) * (_estrecha(parcela) ? .04 : .15);

/// Una obra, por fases.
String obraDe(double avance) => 'obra${(avance * 4).floor().clamp(0, 3)}';

/// De dónde sale el humo, desde el centro: del hogar de la sala o de la chimenea de la fragua.
Offset? tiroDe(Edificio e, int nivel, int parcela) => switch (e) {
      Edificio.cabana => nivel == 3 && parcela % 3 == 2 ? const Offset(.18, 0) : Offset(parcela % 3 == 0 ? -.88 : .88, .2),
      Edificio.taller => Offset(-.78, nivel < 3 ? -1.55 : -1.2),
      _ => null,
    };

// ---------------------------------------------------------------- El muro

/// Por dónde va el muro, a mano alzada: el cuadrado de las reglas con las esquinas comidas y los lados algo torcidos.
Offset ondula(Punto p, int radio) {
  final x = p.x - 28, y = p.y - 28, u = x / radio, v = y / radio;
  final esquina = max(0, u.abs() * v.abs() - .52) * 2.7, torcido = (mancha(p.x * .33 + 5, p.y * .33) - .5) * 1.5 * (1 - max(0, 1 - (min(u.abs(), v.abs()) * radio) / 2.5));
  final fuera = 1 - esquina / radio + torcido / radio;
  return Offset(28 + x * fuera, 28 + y * fuera);
}

/// Un trozo de muro entre dos puntos ya ondulados. `vida` va de 0 a 1: donde falta, hay tocones y troncos caídos. Con `sombra`, solo lo que echa en el suelo.
void trozoDeMuro(Canvas c, Offset p, Offset q, int nivel, double vida, int z, bool nevado, {bool sombra = false}) {
  final d = q - p, l = d.distance, n = max(1, (l / (nivel == 3 ? .5 : .37)).round()), fuera = Offset(d.dy, -d.dx) / l;
  void pon(String s, Offset o, {double giro = 0, double esc = 1}) {
    if (sombra) return c.sombraDe(s, o, esc: esc);
    c.pieza(s, o, giro: giro, esc: esc);
    if (nevado) c.pieza('${s}_n', o, giro: giro, esc: esc);
  }

  if (nivel == 2 && vida > .4) pon('pasarela', Offset.lerp(p, q, .5)! - fuera * .34, giro: d.direction, esc: l / 1.04 * 2);
  for (var i = 0; i < n; i++) {
    final o = Offset.lerp(p, q, (i + .5) / n)!, k = z * 5 + i;
    if (azarDe(k, 3) > vida * 1.15) {
      if (!sombra) k.isEven ? c.pieza('tronco${nevado ? 1 : 0}', o + fuera * (azarDe(k, 8) - .5), giro: azarDe(k, 5) * 6, esc: .42) : c.pieza('tocon${nevado ? 1 : 0}', o, esc: .5);
      continue;
    }
    nivel == 3 ? pon('sillar${k % 4}', o, giro: d.direction, esc: l / n / .5) : pon('palo${k % 6}', o + fuera * ((azarDe(k, 6) - .5) * .1), esc: 1.16 + .12 * azarDe(k, 7));
  }
}

/// Una puerta: dos pilares con su fuego y las hojas, abiertas de día y cerradas de noche.
void puerta(Canvas c, Offset o, double giro, double abierta, bool nevado) {
  final u = Offset.fromDirection(giro) * 1.5;
  for (final s in const [-1.0, 1.0]) {
    c.cosa('hoja', o + u * s, giro: giro + (s > 0 ? pi : 0) + s * abierta * 1.45, esc: 1.14, alto: 1);
  }
  for (final s in const [-1.0, 1.0]) {
    c.cosa('pilar', o + u * s);
  }
}

// ---------------------------------------------------------------- Máquinas

/// Lo que dispara desde una puerta, apuntando hacia `giro`. `tira`, de 0 a 1, es el golpe del disparo.
void maquina(Canvas c, Maquina m, Offset o, double giro, double tira) {
  switch (m) {
    case Maquina.catapulta:
      c
        ..cosa('catapulta', o, giro: giro)
        // El brazo se levanta y cae hacia delante: desde arriba, se encoge y sale por el otro lado.
        ..en(o, () => c.en(const Offset(.1, 0), () => c.pieza(tira > .3 ? 'brazo0' : 'brazo1', Offset.zero), sx: max(.12, cos(tira * pi).abs()) * (tira > .5 ? -1 : 1), sy: 1), giro: giro);
    case Maquina.escorpion:
      c.cosa(tira > 0 ? 'escorpion0' : 'escorpion1', o, giro: giro);
    case Maquina.canon:
      c.cosa('canon', o - Offset.fromDirection(giro, sin(tira * pi) * .22), giro: giro);
  }
}
