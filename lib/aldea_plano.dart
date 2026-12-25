part of 'aldea.dart';

/// La aldea en un plano a mano: tejados, copas, calles y solares, con tinta y aguadas. Se calcula entero de la partida.
class _PlanoPintor extends CustomPainter {
  _PlanoPintor(this.a, this.p, this.solar) : firma = Object.hash(a.paso, p?.clave, solar, a.brio, Object.hashAll([for (final e in a.cola) Object.hash(e.clave, e.solar, e.tajo)]));
  final Aldea a;

  /// La obra que se está mirando y dónde iría.
  final Proyecto? p;
  final int solar, firma;
  @override
  bool shouldRepaint(_PlanoPintor o) => o.firma != firma;

  double _escala(Size s) => min(s.width / (2 * a.radio + 7), s.height / (2 * a.radio + 4.4));
  Punto alSuelo(Offset o, Size s) {
    final e = _escala(s), q = (o - s.center(Offset.zero)) / e;
    return Punto(q.dx + 28, q.dy + 28);
  }

  @override
  void paint(Canvas c, Size s) {
    final e = _escala(s), r = a.radio, fino = 1.25 / e, zona = Rect.fromCenter(center: const Offset(28, 28), width: s.width / e, height: s.height / e);
    Paint raya(double g, [Color k = tinta]) => _linea(g / e, k);
    Paint tono(Color k) => Paint()..color = k;
    c
      ..save()
      ..clipRect(Offset.zero & s)
      ..drawRect(Offset.zero & s, tono(Tono.clara))
      ..translate(s.width / 2, s.height / 2)
      ..scale(e)
      ..translate(-28, -28);

    // El prado, a manchas, y el lago si llega.
    for (var k = 0; k < 15; k++) {
      c.drawOval(Rect.fromCenter(center: Offset(zona.left + zona.width * azarDe(k, 1), zona.top + zona.height * azarDe(k, 2)), width: 9 + 9 * azarDe(k, 3), height: 6 + 7 * azarDe(k, 4)), tono(Color.lerp(Tono.prado, k.isEven ? const Color(0xFFC6D98A) : const Color(0xFFE9E6B8), .6)!.withValues(alpha: .55)));
    }
    c.drawCircle(const Offset(28, 28), r + 1.0, tono(Tono.prado));
    final lago = Path();
    for (var k = 0; k <= 60; k++) {
      final g = k * pi / 30, n = (78 + 9 * sin(g * 3 + 1) + 5 * sin(g * 7)) / sqrt(.8 * cos(g) * cos(g) + 1.5 * sin(g) * sin(g)), q = a.terreno.vuelve(Punto((n * cos(g) + 50) / 8, (n * sin(g) + 392) / 8));
      k == 0 ? lago.moveTo(q.x, q.y) : lago.lineTo(q.x, q.y);
    }
    c
      ..drawPath(lago, tono(Tono.lago))
      ..drawPath(lago, raya(1.6));

    // Las calles: una cruz de puerta a puerta y la plaza.
    final calle = Path.combine(
        PathOperation.union,
        Path.combine(PathOperation.union, Path()..addRect(Rect.fromLTRB(27, zona.top - 1, 29, zona.bottom + 1)), Path()..addRect(Rect.fromLTRB(zona.left - 1, 28.6, zona.right + 1, 30.4))),
        Path()..addOval(Rect.fromCircle(center: const Offset(28, 28), radius: 2.7)));
    c
      ..drawPath(calle, tono(Tono.calle))
      ..drawPath(calle, raya(1.1));

    // Lo que echa sombra va antes, para que caiga sobre el suelo y no sobre lo demás.
    final copas = <(Offset, double, int)>[
      for (final (k, (x, y, t)) in a.terreno.bosque.indexed)
        if (t >= 0 && t < 9 && !a.talados.containsKey(k) && zona.inflate(2).contains(Offset(x, y))) (Offset(x, y), .78 + t * .13, k),
    ];
    final sombra = tono(const Color(0x8C8B7FB5));
    for (final (o, g, _) in copas) {
      c.drawCircle(o + const Offset(-.3, .38), g + .1, sombra);
    }
    for (final h in a.casas) {
      if (h.hecha && h.que != Edificio.hoguera) _enSolar(c, h.parcela, () => c.drawRect(_planta(h).shift(const Offset(-.34, .42)), sombra));
    }
    // El corro entero se perfila de una vez: así las copas se juntan en una mancha.
    for (final (o, g, _) in copas) {
      c.drawCircle(o, g + 1.5 / e, tono(tinta));
    }
    for (final (o, g, k) in copas) {
      c.drawCircle(o, g, tono(Color.lerp(Tono.pino, const Color(0xFFA7A24E), k % 5 == 0 ? .7 : azarDe(k, 2) * .25)!));
    }
    for (final (o, g, k) in copas) {
      for (var i = 0; i < 3; i++) {
        c.drawCircle(o + Offset.fromDirection(azarDe(k, i) * 7, g * .6 * azarDe(i, k)), .07, tono(tinta));
      }
      if (k % 7 == 0) c.drawCircle(o + Offset(g * .9, g * .7), .22, tono(Tono.flor));
    }

    _muro(c, e, r);
    _solares(c, e);
    for (final h in a.casas) {
      _enSolar(c, h.parcela, () => _casa(c, h, fino));
    }
    c.restore();
    _letras(c, s, e);
    c.drawLine(Offset(0, s.height - .8), Offset(s.width, s.height - .8), _linea(1.6));
    c.drawLine(const Offset(0, .8), Offset(s.width, .8), _linea(1.6));
  }

  void _enSolar(Canvas c, int k, VoidCallback f) {
    c
      ..save()
      ..translate(parcelas[k].x, parcelas[k].y)
      ..rotate((azarDe(k, 5) - .5) * .16);
    f();
    c.restore();
  }

  Rect _planta(Casa h) {
    final n = max(1, h.nivel);
    return switch (h.que) {
      Edificio.tienda => Rect.fromCenter(center: Offset.zero, width: 2, height: 1.9),
      Edificio.torre => Rect.fromCenter(center: Offset.zero, width: 1.7 + n * .15, height: 1.7 + n * .15),
      _ => Rect.fromCenter(center: Offset.zero, width: 2.3 + n * .22, height: 1.9 + n * .2),
    };
  }

  void _casa(Canvas c, Casa h, double g) {
    final r = _planta(h), l = Paint()
      ..color = tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = g;
    if (h.que == Edificio.hoguera) {
      c
        ..drawCircle(Offset.zero, .85, Paint()..color = Tono.clara)
        ..drawCircle(Offset.zero, .85, l)
        ..drawCircle(Offset.zero, .45, Paint()..color = naranjaA)
        ..drawCircle(Offset.zero, .45, l);
      return;
    }
    if (!h.hecha) {
      // A medias: la planta marcada y el tejado que ya hay.
      c
        ..drawRect(r, Paint()..color = Tono.clara)
        ..drawRect(Rect.fromLTRB(r.left, r.bottom - r.height * h.avance, r.right, r.bottom), Paint()..color = naranjaA)
        ..drawRect(r, l);
      for (final x in const [-.6, .0, .6]) {
        c.drawLine(Offset(r.width * .5 * x, r.top), Offset(r.width * .5 * x, r.bottom), l);
      }
      return;
    }
    if (h.que == Edificio.huerto) {
      c
        ..drawRect(r, Paint()..color = const Color(0xFFB9D26B))
        ..drawRect(r, l);
      for (var y = r.top + .35; y < r.bottom; y += .42) {
        c.drawLine(Offset(r.left + .2, y), Offset(r.right - .2, y + .06), Paint()..color = const Color(0xFF6F7F2E)..strokeWidth = .16..strokeCap = StrokeCap.round);
      }
      return;
    }
    c
      ..drawRect(r, Paint()..color = switch (h.que) { Edificio.tienda => const Color(0xFFF3D9A4), Edificio.torre || Edificio.calabozo => const Color(0xFFB9B3C4), Edificio.almacen => const Color(0xFFE0A15A), _ => Tono.teja })
      ..drawRect(r, l);
    switch (h.que) {
      case Edificio.tienda:
        c
          ..drawLine(Offset(0, r.top), Offset(0, r.bottom), l)
          ..drawLine(Offset(0, r.bottom), Offset(-.5, r.bottom + .25), l)
          ..drawLine(Offset(0, r.bottom), Offset(.5, r.bottom + .25), l);
      case Edificio.torre || Edificio.calabozo:
        c
          ..drawRect(r.deflate(.42), l)
          ..drawLine(r.topLeft, r.bottomRight, l);
      case Edificio.enfermeria:
        c
          ..drawRect(Rect.fromCenter(center: Offset.zero, width: 1, height: .34), Paint()..color = Tono.clara)
          ..drawRect(Rect.fromCenter(center: Offset.zero, width: .34, height: 1), Paint()..color = Tono.clara);
      default:
        // El caballete y las tejas. Con cada piso, un ala más.
        c.drawLine(Offset(r.left, 0), Offset(r.right, 0), l);
        for (var x = r.left + .45; x < r.right - .1; x += .5) {
          c.drawLine(Offset(x, r.top), Offset(x + .05, h.nivel > 1 ? r.bottom : 0), l);
        }
        if (h.nivel > 2) c.drawRect(Rect.fromLTWH(r.right - .2, -.5, .75, 1), Paint()..color = Tono.teja);
        if (h.nivel > 2) c.drawRect(Rect.fromLTWH(r.right - .2, -.5, .75, 1), l);
    }
    if (h.enObra) c.drawRect(r.inflate(.28), Paint()..color = naranjaA..style = PaintingStyle.stroke..strokeWidth = .3);
  }

  void _muro(Canvas c, double e, int r) {
    final mira = p?.muro ?? false;
    for (final t in a.muro) {
      final x = t.sitio.x, y = t.sitio.y;
      if ((x - 28).abs() < 1.1 || (y - 28).abs() < 1.1) continue;
      final o = ondula(t.sitio, r);
      if (t.vida < .06) {
        c.drawCircle(o, .13, Paint()..color = rojoA);
        continue;
      }
      c
        ..drawCircle(o, .46, Paint()..color = tinta)
        ..drawCircle(o, .46 - 1.3 / e, Paint()..color = mira && t.nivel < a.muroPosible ? naranjaA : t.nivel > 2 ? const Color(0xFFBDB8C6) : t.nivel > 1 ? const Color(0xFFD08A4E) : const Color(0xFFEBC188));
    }
  }

  void _solares(Canvas c, double e) {
    final elige = p?.que != null;
    for (final k in a.solares) {
      _enSolar(c, k, () {
        final r = Rect.fromCenter(center: Offset.zero, width: 2.3, height: 1.9), suyo = elige && k == solar;
        if (suyo) c.drawRect(r.inflate(.15).shift(const Offset(-.3, .4)), Paint()..color = const Color(0xB3645A8C));
        c.drawRect(r.inflate(suyo ? .15 : 0), Paint()..color = suyo ? naranjaA : elige ? salvia : Tono.clara.withValues(alpha: .6));
        // Guiones: aquí todavía no hay nada.
        final q = r.inflate(suyo ? .15 : 0), l = _linea((suyo ? 2 : 1.1) / e);
        for (final (x, y) in [(q.topLeft, q.topRight), (q.topRight, q.bottomRight), (q.bottomRight, q.bottomLeft), (q.bottomLeft, q.topLeft)]) {
          for (var i = 0; i < 5; i++) {
            c.drawLine(Offset.lerp(x, y, i / 5)!, Offset.lerp(x, y, suyo ? (i + 1) / 5 : (i + .55) / 5)!, l);
          }
        }
      });
    }
  }

  /// Los nombres y los números de la cola. En la pantalla, no en el suelo: siempre del mismo tamaño.
  void _letras(Canvas c, Size s, double e) {
    Offset al(Punto q) => s.center(Offset.zero) + Offset(q.x - 28, q.y - 28) * e;
    void pon(String t, Offset o, TextStyle k, {bool fondo = false}) {
      final l = TextPainter(text: TextSpan(text: t, style: k), textDirection: TextDirection.ltr)..layout();
      final x = (o.dx - l.width / 2).clamp(2.0, max(2.0, s.width - l.width - 2)).toDouble(), q = Offset(x, o.dy - l.height / 2);
      if (fondo) c.drawRRect(RRect.fromRectAndRadius((q & l.size).inflate(1.5), const Radius.circular(3)), Paint()..color = const Color(0xD9FFFDF7));
      l.paint(c, q);
    }

    if (s.width > 330) {
      for (final h in a.casas) {
        if (h.que == Edificio.tienda || h.que == Edificio.cabana || h.que == Edificio.hoguera) continue;
        pon(h.que.nombre, al(h.sitio) + Offset(0, 1.42 * e + 5), ax(12.5), fondo: true);
      }
    }
    final libres = [...a.solaresLibres];
    for (final (k, t) in a.cola.indexed) {
      final casa = t.tajo >= 0 && t.tajo < parcelas.length ? t.tajo : t.clave.startsWith('crece_') ? int.parse(t.clave.substring(6)) : null;
      final Offset o;
      if (t.clave == 'muro' || t.clave == 'ensanche') {
        o = al(Punto(28 + a.radio * .62, 28.0 + a.radio)) + Offset(t.clave == 'muro' ? 0 : 26, 0);
      } else {
        final en = casa ?? (t.solar >= 0 ? t.solar : libres.isEmpty ? null : libres.removeAt(0));
        if (en == null) continue;
        o = al(parcelas[en]) + Offset(1.1 * e, -1.0 * e);
      }
      c
        ..drawCircle(o + const Offset(-1.5, 2), 10, Paint()..color = const Color(0xB3645A8C))
        ..drawCircle(o, 10, Paint()..color = a.tajo == t.tajo && t.empezada ? naranjaA : Tono.clara)
        ..drawCircle(o, 10, _linea(1.6));
      pon('${k + 1}', o, ax(Letra.nota).copyWith(height: 1));
    }
  }
}

/// La cuadrilla en marcha: tantas figuras como gente construye hoy, y cuánto queda.
class _Marcha extends StatefulWidget {
  const _Marcha(this.a);
  final Aldea a;
  @override
  State<_Marcha> createState() => _MarchaState();
}

class _MarchaState extends State<_Marcha> with SingleTickerProviderStateMixin {
  late final AnimationController _anda = AnimationController(vsync: this, duration: const Duration(seconds: 8));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AldeaMesa.quieto || MediaQuery.disableAnimationsOf(context) ? _anda.stop() : _anda.repeat();
  }

  @override
  void dispose() {
    _anda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a, n = a.cuantos(Oficio.constructor), c = a.casas.where((c) => c.parcela == a.tajo && c.enObra).firstOrNull, muro = a.tajo == Turno.alMuro;
    final que = muro ? 'El muro' : c != null ? (c.futuro ?? c.que).nombreEn(c.futuro != null || !c.hecha ? 1 : c.nivel + 1) : a.ensanche > 0 ? 'Muro más ancho' : null;
    final t = n == 0 ? 'No construye nadie. Pide más manos.' : que == null ? (a.cola.isEmpty ? (n == 1 ? 'Una persona espera obra' : '$n personas esperan obra') : n == 1 ? 'Una persona empieza enseguida' : '$n personas empiezan enseguida') : '${n == 1 ? 'Una persona' : '$n personas'} en ello: ${que.toLowerCase()}';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        label: t,
        excludeSemantics: true,
        child: SizedBox(
          height: 90 + MediaQuery.textScalerOf(context).scale(22),
          child: ClipRect(
            child: CustomPaint(
              painter: _MarchaPintor(_anda, n, MediaQuery.devicePixelRatioOf(context), que != null),
              child: Align(alignment: Alignment.topLeft, child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 0), child: Text(t, key: const ValueKey('marcha'), style: ax(Letra.boton, color: Tono.crema)))),
            ),
          ),
        ),
      ),
    );
  }
}

/// La cuadrilla en píxel, andando por su franja. Los dibujos son de `herramientas/pintor/cuadrilla.py`: una fila por oficio y una columna por gesto.
///
/// Todo cae en la misma rejilla, y cada píxel mide un número entero de puntos del móvil: así no se emborrona.
class _MarchaPintor extends CustomPainter {
  _MarchaPintor(this.t, this.n, this.dpr, this.cargan) : super(repaint: Listenable.merge([t, Texturas.listas]));
  final Animation<double> t;
  final int n;
  final double dpr;

  /// Hay obra en marcha: una de cada dos personas lleva material.
  final bool cargan;
  static const _ancho = Figura.ancho, _alto = Figura.alto, _pisa = Figura.pisa;

  /// Las tres filas de quien construye.
  static final _filas = [Figura.de(Oficio.constructor), Figura.mando + 1, Figura.mando + 2];
  @override
  bool shouldRepaint(_MarchaPintor o) => o.n != n || o.dpr != dpr || o.cargan != cargan;
  @override
  void paint(Canvas c, Size s) {
    final px = max(1, (1.6 * dpr).round()) / dpr, w = (s.width / px).ceil(), h = (s.height / px).ceil(), pinta = Paint()..isAntiAlias = false, anda = t.value * 192;
    void caja(num x, num y, num a, num b, Color k) => c.drawRect(Rect.fromLTWH(x * px, y * px, a * px, b * px), pinta..color = k);
    caja(0, 0, w, h, const Color(0xFF090A0C));
    for (var k = 0; k < w * h ~/ 34; k++) {
      caja((azarDe(k, 1) * w).floor(), (azarDe(k, 2) * h).floor(), 2 + k % 2, 1, const Color(0xFF1D1E22));
    }
    // La franja: el suelo corre hacia atrás y la cuadrilla no se mueve del sitio.
    int suelo(num x) => h - 15 + (x * 8 / w).floor();
    final corre = anda.floor();
    for (var x = 0; x < w; x++) {
      final a = suelo(x), z = x + corre, b = a + 11 + (azarDe(z % 192, 7) * 3).floor();
      caja(x, a - (azarDe(z % 192, 8) > .6 ? 1 : 0), 1, b - a + 1, const Color(0xFFF2A900));
      if (z.isEven) caja(x, b, 1, 1, const Color(0xFFC98200));
      if (azarDe(z % 192, 9) > .66) caja(x, a + 2 + (azarDe(z % 192, 3) * 8).floor(), 1, 1, const Color(0xFFC98200));
    }
    final hoja = Texturas.icono('cuadrilla');
    if (hoja == null) return;
    final van = min(n, max(1, (w - 8) ~/ (_ancho + 2))), paso = (anda / 6).floor();
    for (var k = 0; k < van; k++) {
      final x = w - 6 - (van - k) * (_ancho + 2), y = suelo(x + 16) + 5 - _pisa, g = const [1, 0, 2, 0][(paso + k) % 4], gesto = g > 0 && cargan && k.isOdd ? g + 2 : g;
      for (var i = 0; i < 12; i++) {
        caja(x + i, y + _pisa - 1 + i % 2, 1, 1, const Color(0xFFC98200));
      }
      c.drawImageRect(hoja, Rect.fromLTWH(gesto * _ancho * 1.0, _filas[k % 3] * _alto * 1.0, _ancho * 1.0, _alto * 1.0), Rect.fromLTWH(x * px, y * px, _ancho * px, _alto * px), Paint()..filterQuality = FilterQuality.none);
    }
  }
}

/// El martillo del mapa: abre la mesa. El aro es lo que lleva la obra y el número, cuántas esperan.
class _BotonObras extends StatelessWidget {
  const _BotonObras(this.a, this.alTocar);
  final Aldea a;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) {
    final c = a.casas.where((c) => c.enObra && c.parcela == a.tajo).firstOrNull, n = a.cola.length;
    return Stack(clipBehavior: Clip.none, children: [
      _redonda('i_obra', 'Obras. ${n == 0 ? 'No hay nada pedido' : n == 1 ? 'Una en la cola' : '$n en la cola'}', alTocar, key: const ValueKey('obras')),
      if (c != null)
        Positioned.fill(
          child: IgnorePointer(
            child: CircularProgressIndicator(value: c.avance, strokeWidth: 5, color: naranjaA, backgroundColor: Colors.transparent, strokeCap: StrokeCap.round),
          ),
        ),
      if (n > 1) Positioned(right: -3, top: -3, child: IgnorePointer(child: Container(width: 20, height: 20, alignment: Alignment.center, decoration: BoxDecoration(color: naranjaA, shape: BoxShape.circle, border: Border.all(color: tinta, width: 1.6)), child: Text('$n', textScaler: TextScaler.noScaling, style: ax(Letra.nota).copyWith(height: 1))))),
    ]);
  }
}
