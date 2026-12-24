part of 'aldea_mapa.dart';

/// La aldea vista desde lejos, dentro de su valle: casas de once píxeles, gente de tres y los caminos por donde se va y se viene.
///
/// El terreno está en `aldea_valle`. Aquí, lo que se mueve o cambia. El color dice qué se puede tocar o a quién hay que mirar.

/// Por debajo de esta escala se ve el valle; por encima, la aldea de cerca.
const cortaValle = .8;

/// Lo que hay en un punto del valle: 'casa', 'lugar', 'vecina', 'gracia' o 'viaje', y su número.
typedef Toque = (String, int);

/// De qué está hecho cada sitio, visto de lejos: las mismas piezas que se ven al ir, y dónde va cada una.
const _sitios = <String, List<(String, double, double)>>{
  'barrio': [('piso', -13, -4), ('casa', 6, -9), ('garaje', 20, -3), ('tiendita', 5, 7), ('coche', -9, 10)],
  'granja': [('silo', 13, -5), ('granero', 0, 0), ('pozo', 13, 9)],
  'hospital': [('hospital', 0, 0), ('ambulancia', 15, 8)],
  'biblioteca': [('biblioteca', 0, 0), ('quiosco', 14, 6)],
  'cuartel': [('torreta', -18, -5), ('barracon', -6, 0), ('barracon', 8, 0), ('torreta', 20, -5)],
  'isla': [('cueva', 10, -6), ('iglu', -4, 0), ('focas', 12, 8)],
  'faro': [('faro', 0, 0), ('varada', 14, 5)],
  'vecina': [('casa2', -9, -6), ('casa1', 8, -7), ('almacen', 8, 8), ('casa1', -9, 9)],
  'caida': [('casa', -8, -5), ('casa', 9, 6)],
};

/// Las bromas del valle: están siempre, y se mueven a su aire. Su sitio, en píxeles del valle.
class GraciaValle {
  const GraciaValle(this.sitio, this.frase, this.pinta);
  final Offset sitio;
  final String frase;

  /// Pinta alrededor del punto dado, en el momento `t`.
  final void Function(Canvas c, Offset o, double t, bool verde) pinta;
}

const _globo = ['....rrrrrr....', '..rrrrwwrrrr..', '.rrrrwwwwrrrr.', '.rrrrwwwwrryy.', 'rrrrrwwwwrryyr', 'rrrrrwwwwrryyr', 'rRrrrwwwwrrrRr', '.RrrrwwwwrrRR.', '.RRrrwwwwrrRR.', '..RRrrwwrrRR..', '...RRrrrrRR...', '....k.kk.k....', '....k....k....', '.....kkkk.....', '.....lMMl.....', '.....kkkk.....'];
const _cuello = ['..VVVV..', '.VkVVwV.', '.VVVVVVV', '..VVVV..', '..VVV...', '.rrrr...', '.rRrr...', '..rVV...', '..rVVV..', '...VVV..', '..VVVV..'];
const _tren = ['kkkkkkkkkkkkkkkkkk..', 'kbbbbbbbbbbbbbbbbbk.', 'kbyybyybkkbyybyybBbk', 'kbyybyybkkbyybyybBbk', 'kwwwwwwwkkwwwwwwwwwk', 'kbbbbbbbkkbbbbbbbByk', 'kkkkkkkkkkkkkkkkkkkk', '..kk.kk.....kk.kk...'];
const _patina = [['.kk.', 'kkwo', 'kww.', 'kww.', 'b.b.'], ['.kk.', 'owkk', '.wwk', '.wwk', '.b.b']];

final graciasValle = <GraciaValle>[
  GraciaValle(const Offset(150, 214), 'Un globo remendado. En la cesta, una nota: «Ahora vuelvo».', (c, o, t, _) {
    final d = o + Offset(sin(t * .11) * 26, sin(t * .5) * 3 + cos(t * .07) * 10);
    c.drawOval(Rect.fromCenter(center: o + Offset(sin(t * .11) * 26 - 16, 44), width: 14, height: 5), Paint()..color = const Color(0x3314161D));
    c.drawImage(_cromo('globo', _globo), (d - const Offset(8, 9)).roundedToPixel, Paint());
  }),
  GraciaValle(const Offset(42, 404), 'El monstruo del lago. Alguien le ha tejido una bufanda.', (c, o, t, verde) {
    final baja = max(0.0, sin(t * .35) * 9 - 3).roundToDouble();
    c
      ..drawOval(Rect.fromCenter(center: o, width: 17, height: 6), Paint()..color = verde ? Paleta.verde.agua2 : const Color(0xFF6F93A6))
      ..save()
      ..clipRect(Rect.fromLTRB(o.dx - 9, o.dy - 16, o.dx + 9, o.dy + 1))
      ..drawImage(_cromo('cuello', _cuello), (o + Offset(-5, -12 + baja)).roundedToPixel, Paint())
      ..restore();
  }),
  GraciaValle(const Offset(98, 356), 'Ensayan. El estreno es el día que se rompa el hielo.', (c, o, t, _) {
    for (var k = 0; k < 3; k++) {
      final g = t * .9 - k * .55, d = Offset(sin(g) * 17, sin(g * 2) * 5);
      c.drawImage(_cromo('patina${cos(g) > 0}', _patina[cos(g) > 0 ? 0 : 1], Colors.white), (o + d - const Offset(3, 6)).roundedToPixel, Paint());
    }
  }),
  GraciaValle(const Offset(52, 446), 'Próxima parada: ninguna. Hay gente dentro, esperando.', (c, o, t, _) => c.drawImage(_cromo('tren', _tren), (o - const Offset(11, 8)).roundedToPixel, Paint())),
  GraciaValle(const Offset(286, 178), 'Midió la bajada. La subida, no.', (c, o, t, _) {
    final q = Paint()..color = sombraMapa;
    for (var k = 0; k < 30; k++) {
      c
        ..drawRect(Rect.fromLTWH(o.dx - 14 - k, o.dy - 34 - k * .5, 1, 1), q)
        ..drawRect(Rect.fromLTWH(o.dx - 14 - k, o.dy - 31 - k * .5, 1, 1), q);
    }
    // Se quedó clavado en la pared, con los esquís puestos.
    c.drawImage(_cromo('clavado', _clavado), (o - const Offset(3, 14)).roundedToPixel, Paint());
  }),
];

/// Lo que hay en el valle, para tocarlo. `v`, en píxeles del valle.
Toque? _tocaValle(Mundo m, Offset v, double holgura) {
  Toque? r;
  var d = holgura;
  void mira(String que, int k, Offset o, [double sobra = 0]) {
    final x = (o - v).distance - sobra;
    if (x < d) {
      d = x;
      r = (que, k);
    }
  }

  for (final (k, g) in graciasValle.indexed) {
    mira('gracia', k, g.sitio - const Offset(0, 5));
  }
  for (final (k, l) in m.a.lugares.indexed) {
    mira('lugar', k, subeValle(sitiosValle[l.sitio]!), 10);
  }
  for (var k = 0; k < m.a.vecinas.length; k++) {
    mira('vecina', k, subeValle(vecinasValle[k]), 10);
  }
  if ((v - casaValle).dx.abs() < 50 && (v - casaValle).dy.abs() < 50) return ('casa', 0);
  return r;
}

extension Lejos on MapaPintor {
  /// El valle, en píxeles del mapa de cerca. Quien llama ya ha puesto la vista.
  void _lejos(Canvas c, Size s, Rect vista) {
    final a = m.a, verde = a.verde, t = m.reloj, q = Paint()..isAntiAlias = false..filterQuality = FilterQuality.none, sombra = Paint()..color = (verde ? Paleta.verde : Paleta.nieve).sombra;
    c
      ..save()
      ..translate(iso(centro).dx, iso(centro).dy)
      ..scale(vecesValle)
      ..translate(-casaValle.dx, -casaValle.dy)
      ..drawImage(valle(verde), Offset(0, -valleSobra * 1.0), q);
    void pon(ui.Image i, Offset pie) => c.drawImage(i, (pie - Offset(i.width / 2, i.height - 1)).roundedToPixel, q);
    void gente(Offset o, Color ropa_, {Color cara = const Color(0xFFF2CFB1), double alto = 3}) {
      final x = o.dx.roundToDouble(), y = o.dy.roundToDouble();
      c
        ..drawRect(Rect.fromLTWH(x - 2, y, 2, 1), sombra)
        ..drawRect(Rect.fromLTWH(x - 1, y - alto + 1, 2, alto), q..color = ropa_)
        ..drawRect(Rect.fromLTWH(x - 1, y - alto, 2, 1), q..color = cara);
      q.color = Colors.white;
    }

    /// Una maqueta en pequeño, con su sombra. `alto`, en píxeles de aquí.
    void planta(ui.Image i, Offset o, Offset pie, double alto) {
      final d = (o - Offset((pie.dx / 4).floor() + 1, (pie.dy / 4).floor() + 1)).roundedToPixel;
      for (var k = 1.0; k <= alto; k += 2) {
        c.drawImage(i, d + Offset(-k * .7, k * .8).roundedToPixel, Paint()..isAntiAlias = false..colorFilter = ColorFilter.mode(sombra.color, BlendMode.srcIn));
      }
      c.drawImage(i, d, q);
    }

    void sitio(String n, Offset o) {
      for (final (que, x, y) in _sitios[n]!) {
        final p = Parajes.de(que, !verde);
        planta(p.chica, o + Offset(x, y), p.pie, min(6, p.alto / alza / 8));
      }
    }

    // ---- Los sitios y las otras aldeas.
    for (final l in a.lugares) {
      sitio(l.sitio.name, subeValle(sitiosValle[l.sitio]!));
    }
    for (final (k, v) in a.vecinas.indexed) {
      final o = subeValle(vecinasValle[k]).roundedToPixel;
      if (v.conocida) {
        // Su muro, con la puerta al sur.
        final r = Rect.fromCenter(center: o + const Offset(0, 1), width: 40, height: 36), puerta = Rect.fromLTWH(o.dx - 3, r.bottom - 2, 6, 4);
        for (final (w, k) in [(3.0, tintaA), (1.0, v.caida ? humo : const Color(0xFFC98F58))]) {
          c.drawRect(r, Paint()..style = PaintingStyle.stroke..isAntiAlias = false..strokeWidth = w..color = k);
        }
        c.drawRect(puerta, Paint()..color = (verde ? Paleta.verde : Paleta.nieve).suelo);
        sitio(v.caida ? 'caida' : 'vecina', o);
      }
      if (v.caida) continue;
      // De la que no se conoce, solo se ve el humo.
      _humo(c, o + const Offset(3, -4), t + k * 3);
      if (!v.conocida) {
        _humo(c, o + const Offset(-6, 2), t + k * 3 + 1.7);
        continue;
      }
      c
        ..drawRect(Rect.fromLTWH(o.dx, o.dy - 6, 1, 8), Paint()..color = tintaA)
        ..drawRect(Rect.fromLTWH(o.dx + 1, o.dy - 6 + (sin(t * 3) > 0 ? 0 : 1), 6, 4), Paint()..color = banderas[v.gobierno]!);
    }

    // ---- La aldea: el muro, y lo de dentro de norte a sur.
    final cosas = <(double, void Function())>[], pradera = bosqueDe(m.semilla), mios = m.semilla == a.semilla;
    for (final (k, (x, y, talla)) in pradera.indexed) {
      if (talla < 0 || talla == 9 || mios && a.talados.containsKey(k)) continue;
      final o = aValle(iso(Punto(x, y))).roundedToPixel;
      if (aguaValle(o.dx, o.dy) < 1.08) continue;
      final i = _abetito(talla, k % 3, verde), r = i.width / 2;
      c.drawCircle(o + const Offset(-1, 2), r - 1, sombra);
      cosas.add((y, () => c.drawImage(i, (o - Offset(r, r)).roundedToPixel, q)));
    }
    for (final (n, x, y) in _ruinas) {
      if (n < 3) planta(Maquetas.ruinaChica(n, !verde), aValle(iso(Punto(x, y))), Maquetas.pieRuina, 4);
    }
    for (final capa in const [0, 1, 2]) {
      for (final x in a.muro) {
        final p = x.sitio, o = aValle(iso(p)).roundedToPixel, alLargo = p.y == a.muroA || p.y == a.muroB;
        if (p.x == 28 || p.y == 28) continue;
        final k = x.roto ? rojoA : x.vida < .5 ? brasa : x.nivel > 2 ? const Color(0xFFA3ABBB) : const Color(0xFFC98F58), w = capa == 1 ? 1.5 : .5;
        c.drawRect(capa == 0 ? Rect.fromCenter(center: o + const Offset(-1.5, 2), width: 4, height: 4) : Rect.fromLTRB(o.dx - (alLargo ? 2 : w), o.dy - (alLargo ? w : 2), o.dx + (alLargo ? 2 : w), o.dy + (alLargo ? w : 2)), capa == 0 ? sombra : (Paint()..isAntiAlias = false..color = capa == 1 ? tintaA : k));
      }
    }
    final luces = <Offset>[];
    for (final h in a.casas) {
      final o = aValle(iso(h.sitio)), k = h.sitio.y;
      if (h.que == Edificio.hoguera) {
        cosas.add((k, () => _fueguito(c, o, a.madera <= 0, t)));
        continue;
      }
      final nivel = max(1, h.nivel), i = Maquetas.edificioChico(h.que, nivel: nivel, parte: h.hecha ? 4 : (h.avance * 4).floor().clamp(0, 3), nevado: !verde, tono: h.parcela), humo_ = humoDe(h.que, nivel);
      if (h.hecha && h.que != Edificio.tienda && a.madera > 0) luces.add(o);
      cosas.add((k + 1.2, () {
        planta(i, o, Maquetas.pie, h.hecha ? altoDe(h.que, nivel) / 9 : 1);
        if (!quieto && h.hecha && humo_ != null && a.madera > 0) _humo(c, o + humo_ / vecesValle, t + h.parcela);
      }));
    }
    for (final p in a.gente) {
      final s = m.donde(p.id, p.sitio), dentro_ = p.hace == Hace.duerme || p.hace == Hace.cama;
      if (dentro_ && p.techo) continue;
      cosas.add((s.y + .1, () => gente(aValle(iso(s)), p.rebelde ? rojoA : p.oficio == null ? (p.menor ? brasa : humo) : ropa[p.oficio]!, alto: p.menor ? 2 : 3)));
    }
    for (final b in a.bichos) {
      if (!b.vive && b.especie != Especie.lobo) continue;
      final s = m.donde(b.id, b.sitio), o = aValle(iso(s));
      cosas.add((s.y, () => c.drawRect(Rect.fromLTWH(o.dx.roundToDouble(), o.dy.roundToDouble() - 1, 2, 1), Paint()..color = b.especie == Especie.lobo ? tintaA : const Color(0xFF94623F))));
    }
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio), o = aValle(iso(s));
      cosas.add((s.y + .1, () => gente(o, tintaA, cara: alarma)));
    }
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }

    // ---- Quien va y viene por los caminos.
    for (final x in a.expediciones) {
      final (o, va) = viajeValle(a, x, m.parte);
      if (x.viaje == Viaje.barco) {
        pon(_cromo('barquito', const ['...x...', '...xx..', '...xxx.', '...m...', 'mMMMMMm', '.mmmmm.']), o);
      } else {
        for (final (k, p) in x.gente.indexed) {
          gente(o + Offset((va ? -1 : 1) * k * 3.0, (k.isOdd ? 1 : 0) + (sin(t * 9 + k) > 0 ? 0 : -1)), p.oficio == null ? humo : ropa[p.oficio]!);
        }
      }
    }
    for (final p in a.estacas) {
      final o = aValle(iso(p));
      c.drawPath(Path()..addPolygon([o + const Offset(-1.5, 0), o + const Offset(0, -4), o + const Offset(1.5, 0)], true), Paint()..color = const Color(0xFF7A4A2A));
    }
    // La horda, que se ve venir desde mediodía.
    if (a.hordaCerca case final x?) {
      final d = Offset.fromDirection(a.hordaRumbo), n = min(16, 4 + a.oleada);
      for (var k = 0; k < n; k++) {
        final o = casaValle + d * (_lejosHorda(a, x) + k ~/ 3 * 5) + Offset((k % 3 - 1) * 6.0 + sin(t * 2 + k) * 1.4, (k * 7 % 5) - 2.0);
        gente(o, tintaA, cara: alarma);
      }
    }
    if (!quieto) _bandada(c, t);
    for (final g in graciasValle) {
      g.pinta(c, g.sitio, t, verde);
    }

    // ---- La noche, y lo que alumbra.
    final h = a.hora, n = h >= 21 || h < 5 ? 1.0 : h >= 18 ? (h - 18) / 3 : h < 8 ? (8 - h) / 3 : 0.0, todo = Rect.fromLTWH(-60, -120, valleAncho + 120, valleAlto + 240);
    if (n > 0) {
      c.saveLayer(todo, Paint());
      c.drawRect(todo, Paint()..color = const Color(0xFF1B2A52).withValues(alpha: .74 * n));
      void luz(Offset o, double r, double f) => c.drawOval(Rect.fromCenter(center: o, width: r * 2, height: r * 1.9), Paint()..blendMode = BlendMode.dstOut..shader = ui.Gradient.radial(o, r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .55), Colors.transparent], const [0, .5, 1]));
      if (a.madera > 0) luz(casaValle, 34 + sin(t * 7), .95);
      for (final o in luces) {
        luz(o, 13, .7);
      }
      for (final (k, v) in a.vecinas.indexed) {
        if (!v.caida) luz(subeValle(vecinasValle[k]) - const Offset(0, 4), v.conocida ? 22 : 12, .7);
      }
      for (final x in a.expediciones) {
        luz(viajeValle(a, x, m.parte).$1, 11, .8);
      }
      luz(subeValle(sitiosValle[Sitio.faro]!) - const Offset(0, 13), 15 + 5 * sin(t * 2), .9);
      c.restore();
      c.drawCircle(casaValle - const Offset(0, 3), 26, Paint()..blendMode = BlendMode.softLight..shader = ui.Gradient.radial(casaValle - const Offset(0, 3), 26, [brasa.withValues(alpha: .9 * n), Colors.transparent]));
    }
    // Tú, siempre a la vista: una flecha que bota.
    if (!a.fuera && !m.lejos) {
      final o = aValle(iso(m.donde(Mundo.tu, a.yo.sitio)));
      gente(o, abrigos[a.yo.color % abrigos.length], alto: 4);
      c.drawImage(_cromo('tu', const ['kkkkkkk', 'koooook', '.koook.', '..kok..', '...k...'], Colors.white), (o + Offset(-4, -12 - (sin(t * 4) > 0 ? 1 : 0))).roundedToPixel, Paint());
    }
    c.restore();
  }

  /// Los nombres, a tamaño de letra normal, y el aviso de que algo pasa en casa.
  void _rotulos(Canvas c, Size s) {
    // En la portada, solo el paisaje.
    if (m.lejos) return;
    final a = m.a, noche = a.noche;
    Offset en(Offset v) => (deValle(v) - m.vista) * m.escala + s.center(Offset.zero);
    void nombre(String t, Offset v, {Color? color, bool gordo = false}) {
      final o = en(v);
      if (!(Offset.zero & s).inflate(20).contains(o)) return;
      for (final borde in const [true, false]) {
        final x = TextStyle(fontFamily: 'Nunito', fontSize: gordo ? 16 : 13.5, height: 1.2, fontWeight: FontWeight.w800, fontVariations: const [FontVariation.weight(800)], color: borde ? null : color ?? (noche ? Colors.white : tintaA), foreground: borde ? (Paint()..style = PaintingStyle.stroke..strokeWidth = 4..strokeJoin = StrokeJoin.round..color = noche ? const Color(0xFF26345A) : Colors.white) : null);
        final l = TextPainter(text: TextSpan(text: t, style: x), textDirection: TextDirection.ltr, textAlign: TextAlign.center)..layout(maxWidth: 130);
        l.paint(c, Offset((o.dx - l.width / 2).clamp(4, max(4, s.width - l.width - 4)), o.dy));
      }
    }

    for (final l in a.lugares) {
      nombre(l.sitio.nombre, subeValle(sitiosValle[l.sitio]!) + const Offset(0, 14));
    }
    for (final (k, v) in a.vecinas.indexed) {
      nombre(v.conocida ? v.nombre : 'Humo', subeValle(vecinasValle[k]) + Offset(0, v.conocida ? 21 : 4), color: v.conocida && v.trato < -30 ? rojoA : null);
    }
    nombre(a.ataque ? '¡Os atacan!' : 'Vuestra aldea', casaValle + Offset(0, a.radio * 4.0 + 4), gordo: true, color: a.ataque ? alarma : null);
    if (a.hordaCerca case final x? when x < .95) {
      final v = casaValle + Offset.fromDirection(a.hordaRumbo) * _lejosHorda(a, x), o = en(v), libre = Rect.fromLTRB(26, 158, s.width - 26, s.height - 180);
      if (libre.contains(o) || libre.height < 80) return nombre('La horda', v + const Offset(0, 8), color: alarma);
      // Vienen de fuera de la pantalla: una flecha en el borde dice por dónde.
      final p = Offset(o.dx.clamp(libre.left, libre.right), o.dy.clamp(libre.top, libre.bottom)) - (o - s.center(Offset.zero)) / (o - s.center(Offset.zero)).distance * (3 + 3 * sin(m.reloj * 5)), r = (o - p).direction;
      final f = Path()..addPolygon([for (final (g, n) in const [(0.0, 15.0), (2.4, 15.0), (pi, 5.0), (-2.4, 15.0)]) p + Offset.fromDirection(r + g, n)], true);
      c
        ..drawPath(f, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..strokeJoin = StrokeJoin.miter..color = tintaA)
        ..drawPath(f, Paint()..color = alarma);
    }
  }
}

/// A cuánto está la horda del centro de la aldea: de 190 píxeles del valle al pie del muro.
double _lejosHorda(Aldea a, double x) => 190 - (184 - a.radio * 4) * x;

/// Por dónde va una expedición, y si va o vuelve.
(Offset, bool) viajeValle(Aldea a, Expedicion x, [double parte = 0]) {
  final Object donde = x.aldea >= 0 ? x.aldea : a.lugares[x.lugar].sitio;
  final m = caminoValle(donde), ahora = a.dia + (a.hora + parte / 6) / 24, ida = x.llega + 8 / 24, vuelta = x.vuelve + 8 / 24, sale = x.sale + 8 / 24, va = ahora < ida;
  final t = (va ? (ahora - sale) / max(.1, ida - sale) : 1 - (ahora - ida) / max(.1, vuelta - ida)).clamp(.0, 1.0), desde = min(a.radio * 4 + 2, m.length - 1);
  return (subeValle(m[(desde + (m.length - 1 - desde) * t).round()]), va);
}

/// Las estacas de una barricada.
const _estacas = ['M.......M', 'mM.....mM', '.mM...mM.', '..mM.mM..', '...mMM...', '..mMmM...', '.mM..mM..', 'mM....mM.'];
final _abetitos = <String, ui.Image>{};
ui.Image _abetito(int talla, int silueta, bool verde) => _abetitos['$talla$silueta$verde'] ??= arbolValle(const [1, 2, 2, 3, 4][talla], silueta, verde);

void _humo(Canvas c, Offset o, double t) {
  for (var n = 0; n < 4; n++) {
    final f = (t * .22 + n / 4) % 1, r = 1 + (f * 3).floorToDouble();
    c.drawRect(Rect.fromLTWH((o.dx + f * 5 + sin(f * 6)).roundToDouble(), (o.dy - f * 12).roundToDouble(), r, r), Paint()..color = const Color(0xFFC3CDD5).withValues(alpha: .9 * (1 - f)));
  }
}

void _fueguito(Canvas c, Offset o, bool apagado, double t) {
  final x = o.dx.roundToDouble(), y = o.dy.roundToDouble();
  void px(double a, double b, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x + a, y + b, w, h), Paint()..color = k);
  px(-4, 0, 8, 2, tintaA);
  if (apagado) return;
  final f = (t * 7).floor();
  px(-3, -3, 6, 4, rojoA);
  px(-2, -5.0 - f % 2, 4, 5, brasa);
  px(f.isEven ? -1 : 0, -3, 2, 3, const Color(0xFFFFD27A));
}

/// Unos pájaros que cruzan de vez en cuando, con su sombra muy abajo: es lo que dice que el valle está lejos.
void _bandada(Canvas c, double t) {
  final f = (t % 46) / 30;
  if (f > 1) return;
  final o = Offset(-20 + 400 * f, 420 - 260 * f);
  for (final (k, d) in const [Offset(0, 0), Offset(-7, -3), Offset(-8, 5), Offset(-15, -5), Offset(-17, 9)].indexed) {
    final p = (o + d).roundedToPixel, sube = (t * 5 + k * .7) % 2 < 1;
    c
      ..drawRect(Rect.fromLTWH(p.dx - 22, p.dy + 34, 3, 1), Paint()..color = const Color(0x4414161D))
      ..drawRect(Rect.fromLTWH(p.dx, p.dy, 1, 1), Paint()..color = tintaA)
      ..drawRect(Rect.fromLTWH(p.dx - 2, p.dy - (sube ? 1 : 0), 2, 1), Paint()..color = tintaA)
      ..drawRect(Rect.fromLTWH(p.dx + 1, p.dy - (sube ? 1 : 0), 2, 1), Paint()..color = tintaA);
  }
}
