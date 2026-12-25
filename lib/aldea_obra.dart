part of 'aldea_mapa.dart';

/// Una obra, poco a poco. Se quita la nieve a paladas, se pone el suelo tabla a tabla, suben las paredes tramo a tramo y al final entran los muebles.
/// Al lado, el montón de lo que se ha acarreado, que crece y mengua.
///
/// No hay una imagen por momento: se enseña un trozo cada vez mayor de la pieza de la fase siguiente (`_a`, el suelo; `_b`, las paredes; sin nada, acabada).

/// Dónde acaba cada fase, de 0 a 1.
const _faseSuelo = .36, _fasePared = .8;

/// Cuánto va de una fase, a escalones: se ve caer cada tabla.
double _va(double x, double de, double al, int trozos) => (((x - de) / (al - de)).clamp(0.0, 1.0) * trozos).floor() / trozos;

/// Un trozo en abanico, desde la puerta y dando la vuelta: por donde ya se ha pasado.
Path _abanico(double f) => f >= 1
    ? (Path()..addRect(const Rect.fromLTRB(-4, -4, 4, 4)))
    : (Path()
      ..moveTo(0, 0)
      ..arcTo(Rect.fromCircle(center: Offset.zero, radius: 5), pi * .62, 2 * pi * f, false)
      ..close());

/// Las filas de arriba, hasta `f`. La última va a medias, como quien no ha terminado.
Path _filas(double f, int n) {
  final hechas = (f * n * 2).floor(), alto = 4.2 / n, p = Path()..addRect(Rect.fromLTRB(-3, -3, 3, -2.1 + hechas ~/ 2 * alto));
  if (hechas.isOdd) p.addRect(Rect.fromLTRB(-3, -2.1 + hechas ~/ 2 * alto - .01, .1, -2.1 + (hechas ~/ 2 + 1) * alto));
  return p;
}

extension _Obra on MapaPintor {
  void _trozo(Canvas c, Path p, void Function() f) {
    c
      ..save()
      ..clipPath(p);
    f();
    c.restore();
  }

  /// Un edificio nuevo, desde el solar hasta el último mueble. Con `sombra`, solo lo que echa en el suelo.
  void _enObras(Canvas c, Casa h, bool nevado, {bool sombra = false}) {
    if (h.que == Edificio.hoguera) return sombra ? c.sombraDe('hoguera1', Offset.zero, esc: .55 + .45 * h.avance) : c.pieza('hoguera1', Offset.zero, esc: .55 + .45 * h.avance);
    final n = casa(h.que, 1, h.parcela), v = h.avance, limpio = _va(v, 0, Casa.limpiar, 10), suelo = _va(v, Casa.limpiar, _faseSuelo, 14), pared = _va(v, _faseSuelo, _fasePared, 24), muebles = _va(v, _fasePared, 1, 12);
    if (sombra) {
      if (pared > 0) _trozo(c, _abanico(pared), () => c.sombraDe('${n}_b', Offset.zero));
      return;
    }
    final a = planta(h.que, 1).$1, esc = a < 1.2 ? .86 : 1.0;
    _trozo(c, _filas(max(limpio, .06), 7), () => c.pieza('solar', Offset.zero, esc: esc));
    if (nevado && limpio > 0) {
      // Lo que se ha quitado se queda en los bordes.
      for (final (k, (o, g)) in const [(Offset(-1.75, -.7), 1.57), (Offset(-1.75, .8), 1.5), (Offset(.4, -1.75), .05)].indexed) {
        final s = ((limpio * 3 - k)).clamp(0.0, 1.0);
        if (s > 0) c.pieza('palada${k % 2}', o, giro: g, esc: .4 + .6 * s);
      }
    }
    if (suelo > 0 && pared < 1) _trozo(c, _filas(suelo, 7), () => c.pieza('${n}_a', Offset.zero));
    if (pared > 0 && muebles < 1) _trozo(c, _abanico(pared), () => c.pieza('${n}_b', Offset.zero));
    if (muebles > 0) _trozo(c, _abanico(muebles), () => c.pieza(n, Offset.zero));
    if (pared > .25 && muebles < .7 && a > 1.2) c.pieza('andamio', Offset.zero);
    _montones(c, h);
  }

  /// Uno que crece: lo nuevo va sustituyendo a lo viejo, y mientras tanto se sigue viviendo dentro.
  void _creciendo(Canvas c, Casa h, bool nevado) {
    final antes = _piezaDe(h), luego = casa(h.futuro ?? h.que, h.futuro == null ? h.nivel + 1 : 1, h.parcela), f = _va(h.avance, Casa.limpiar, 1, 24);
    void pon(String n) {
      c.pieza(n, Offset.zero);
      if (nevado) c.pieza('${n}_n', Offset.zero);
    }

    if (f <= 0) {
      pon(antes);
    } else {
      _trozo(c, Path.combine(PathOperation.difference, Path()..addRect(const Rect.fromLTRB(-4, -4, 4, 4)), _abanico(f)), () => pon(antes));
      _trozo(c, _abanico(f), () => pon(luego));
    }
    c.pieza('andamio', Offset.zero);
    _montones(c, h);
  }

  /// Lo que hay acarreado: madera y, si la obra la lleva, piedra.
  void _montones(Canvas c, Casa h) {
    final n = (h.monton * 6).ceil().clamp(0, 5);
    if (n == 0) return;
    c.cosa('pila_madera$n', const Offset(2.0, 1.55), esc: .72);
    if (h.hecha && h.futuro == null) c.cosa('pila_piedra$n', const Offset(2.0, .5), esc: .62);
  }

  /// Dónde se puede levantar algo, lo que has señalado y dónde se tala. Va en el suelo, por debajo de todo.
  void _planos(Canvas c, Aldea a, double e) {
    final late_ = quieto ? .5 : (sin(m.reloj * 3) + 1) / 2;
    void solar(int k, Color q, double alfa, {bool lleno = true}) {
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: deP(parcelas[k]), width: 2.9, height: 2.9), const Radius.circular(.3));
      if (lleno) c.drawRRect(r, Paint()..color = q.withValues(alpha: alfa * .55));
      c
        ..drawRRect(r, raya(tinta.withValues(alpha: alfa), max(.09, 3.4 / e)))
        ..drawRRect(r, raya(q.withValues(alpha: alfa + .15), max(.05, 1.8 / e)));
    }

    void sombra(Edificio q, int k, double alfa) => c.en(deP(parcelas[k]), () {
          c
            ..pieza('solar', Offset.zero, alfa: alfa)
            ..pieza(casa(q, 1, k), Offset.zero, alfa: alfa * .95);
        }, giro: giroDe(q, k));

    if (m.plano case (final q, final k)?) {
      for (final x in a.solares) {
        if (x != k) solar(x, const Color(0xFF7FD1A8), .75);
      }
      sombra(q, k, .85 + .15 * late_);
      solar(k, const Color(0xFFFFC94A), .75, lleno: false);
    } else if (m.solar >= 0) {
      solar(m.solar, const Color(0xFFFFC94A), .7 + .2 * late_);
    } else if (a.solar >= 0 && a.pedido != null) {
      // Señalado y a la espera de material.
      solar(a.solar, const Color(0xFFFFC94A), .55);
    }
    final z = m.zona ?? a.tala;
    if (z == null) return;
    final viva = m.zona != null, k = viva ? const Color(0xFFFFC94A) : const Color(0xFFFFE9B8);
    if (viva) c.drawCircle(deP(z), zonaTala, Paint()..color = k.withValues(alpha: .16 + .08 * late_));
    for (var i = 0; i < 28; i++) {
      final r = Rect.fromCircle(center: deP(z), radius: zonaTala), g = i * 2 * pi / 28 + (viva ? m.reloj * .1 : 0);
      c
        ..drawArc(r, g, .13, false, raya(tinta.withValues(alpha: viva ? .9 : .55), max(.13, 3.6 / e)))
        ..drawArc(r, g, .13, false, raya(k.withValues(alpha: viva ? 1 : .7), max(.07, 2 / e)));
    }
  }
}
