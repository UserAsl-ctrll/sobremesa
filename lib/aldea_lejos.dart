part of 'aldea_mapa.dart';

/// La aldea vista desde lejos, dentro de su valle: casas de once píxeles, gente de tres y los caminos por donde se va y se viene.
///
/// El terreno está en `aldea_valle`. Aquí, lo que se mueve o cambia. El color dice qué se puede tocar o a quién hay que mirar.

/// Por debajo de esta escala se ve el valle; por encima, la aldea de cerca.
const cortaValle = .8;

/// Lo que hay en un punto del valle: 'casa', 'lugar', 'vecina', 'gracia' o 'viaje', y su número.
typedef Toque = (String, int);

const _minis = <String, List<String>>{
  'cabana1': ['...kkkkk..', '..krrrRRk.', '.krrrrRRRk', 'krrrrrRRRk', 'kkkkkkkkkk', '.kwwwwnnk.', '.kwywwnyk.', '.kwwwwnnk.', '.kkkkkkkk.'],
  'cabana2': ['...kkkkk..', '..krrrRRk.', '.krrrrRRRk', 'krrrrrRRRk', 'kkkkkkkkkk', '.kwywwnyk.', '.kwwwwnnk.', '.kwwwwnnk.', '.kwywwnyk.', '.kwwwwnnk.', '.kkkkkkkk.'],
  'cabana3': ['....kkkkkk..', '...krrrrRRk.', '..krrrrrRRRk', '.krrrrrrRRRk', 'krrrrrrrRRRk', 'kkkkkkkkkkkk', '.kwywwywnyk.', '.kwwwwwwnnk.', '.kggggggddk.', '.kgyggygdyk.', '.kggggggddk.', '.kgyggggdyk.', '.kkkkkkkkkk.'],
  'tienda': ['...k...', '..kwk..', '..kwk..', '.kwwnk.', '.kwknk.', 'kwwknnk', 'kkkkkkk'],
  'taller': ['.kk.......', '.kdkkkkk..', '.kdgggddk.', '.kggggdddk', 'kgggggdddk', 'kkkkkkkkkk', '.kwwwwnnk.', '.kwoownnk.', '.kwoownnk.', '.kkkkkkkk.'],
  'almacen': ['...kkkkkk..', '..kllllMMk.', '.klllllMMMk', 'kllllllMMMk', 'kkkkkkkkkkk', '.kwwkkwnnk.', '.kwwkkwnnk.', '.kkkkkkkkk.'],
  'enfermeria': ['...kkkkk..', '..kwwwnnk.', '.kwrwwnnnk', 'krrrwwnnnk', 'kkrkkkkkkk', '.kwwwwnnk.', '.kwywwnyk.', '.kwwwwnnk.', '.kkkkkkkk.'],
  'escuela': ['....kk....', '...kbbkk..', '..kbbbBBk.', '.kbbbbBBBk', 'kbbbbbBBBk', 'kkkkkkkkkk', '.kwywwnyk.', '.kwwwwnnk.', '.kkkkkkkk.'],
  'torre': ['...kk..', '..krrk.', '.krrRRk', '.kkkkkk', '.kwynk.', '.kwwnk.', '..kwk..', '..kwk..', '..kwk..', '.kwwnk.', '.kwwnk.', '.kkkkk.'],
  'huerto': ['...kkkkk..', '..kvwvvVk.', '.kvwvvVVVk', 'kvwvvvVVVk', 'kkkkkkkkkk', '.kvvvvVVk.', '.kkkkkkkk.'],
  'calabozo': ['.kkkkkkkk.', '.kggggddk.', '.kggggddk.', '.kgkkgdkk.', '.kgkkgdkk.', '.kggggddk.', '.kkkkkkkk.'],
  'ruina0': ['.k.kkkk.k.', '.kkgkwgkk.', '.kwgkgwdk.', '.kgwkwgdk.', '.kwgkgwdk.', '.kgwkwgdk.', '.kwgkgwdk.', '.kgwkwgdk.', '.kkkkkkkk.'],
  'ruina1': ['..kkkk....', '..kwrwk...', '..krrrkkkk', '..kwrwkgdk', '..kwkwkgdk', '.kkkkkkkkk'],
  'ruina2': ['.k.....k.', 'kwk...kgk', 'kwwk.kgdk', 'kwkwkkgdk', 'kkkkkkkkk'],
  'obra': ['l..l..l.', 'llllllll', 'l..l..l.', 'llllllll', 'l..l..l.'],
  // Los sitios del valle.
  'barrio': ['...kkkkk................', '...kgwgk.........kk.....', '...kwkwk....kkkkkkwk....', '...kgwgk....kwkwkkgk....', '...kwkwk....kgwgkkwk....', '...kgwgkkkk.kwkwkkgk.kkk', '.kkkwkwkgwk.kgwgkkwkkkgk', '.kgkgwgkwkk.kwkwkkgkkwwk', '.kwkwkwkgwkkkgwgkkwkkgwk', 'kkkkkkkkkkkkkkkkkkkkkkkk'],
  'granja': ['....kkkkkk.........', '...krrrrRRk....kk..', '..krrrrrRRRk..krrk.', '.krrrrrrRRRk..kwwk.', 'kkkkkkkkkkkkk.kwwk.', '.kwwkkwwnnnk..kwwk.', '.kwwkkwwnnnk..kwwk.', '.kkkkkkkkkkk..kkkk.'],
  'hospital': ['..kkkkkkkkkkkk..', '..kwwwwrrwwnnk..', '..kwwrrrrrwnnk..', '..kwwwwrrwwnnk..', 'kkkwkwwrrwkwnkkk', 'kwwwwwwwwwwwnnnk', 'kwkwkwkkkwkwnknk', 'kwwwwwkkkwwwnnnk', 'kkkkkkkkkkkkkkkk'],
  'biblioteca': ['.......kk.......', '.....kkwwkk.....', '...kkwwwwwwkk...', '.kkwwwwwwwwwwkk.', 'kkkkkkkkkkkkkkkk', '.kwkwkwkkwkwknk.', '.kwkwkwkkwkwknk.', '.kwkwkwkkwkwknk.', 'kkkkkkkkkkkkkkkk'],
  'cuartel': ['kk.kk......kk.kk', 'kkkkk......kkkkk', 'kgddk.kk.k.kgddk', 'kgddkkkkkkkkgddk', 'kgkdkggggddkgkdk', 'kgddkggkkddkgddk', 'kgddkgkkkkdkgddk', 'kkkkkkkkkkkkkkkk'],
  'isla': ['.....vv..vv.....', '....vVVvvVVv....', '...vVVVVVVVVv...', '.....VmV..mV....', '..kkkkmkkkmkkk..', '.kwwwwwwwwwwnnk.', 'kwwwwwkkwwwwnnnk', '.kkkkkkkkkkkkkk.'],
  'faro': ['...kk...', '..kyyk..', '..kyyk..', '.kkkkkk.', '..krrk..', '..krrk..', '..kwnk..', '..kwnk..', '..krrk..', '..krrk..', '..kwnk..', '.kwwnnk.', '.kkkkkk.', 'kgggdddk', 'kkkkkkkk'],
  'vecina': ['.......kkkk.........', '......krrRRk...kkk..', '.kkk.krrrRRRk.krRRk.', 'krRRkkkkkkkkkkrrRRRk', 'kkkkkkwwywnkkkkkkkkk', 'kwwnkkwwwwnk..kwywnk', 'kwynkkkkkkkk..kwwwnk', 'kkkkk.........kkkkkk', 'lklklklklklklklklklk', 'MkMkMkMkMkMkMkMkMkMk'],
  'caida': ['.......k............', '......k.d......k....', '.k...k...d....k.d...', 'k.k.kd..k.k..k...k..', 'k..kk.kkk.kk.k.k.kkk', 'kk.kkk.....k.kkk...k', 'kkkkk.........kkkkkk'],
  'bruma': ['....c.......c...', '...cc......cc...', '...c........c...', '..kkk......kkk..', '.kwwnk....kwwnk.', '.kkkkk....kkkkk.'],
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

ui.Image _mini(String n) => _cromo('mini$n', _minis[n]!, Colors.white);
String _miniDe(Casa h) => !h.hecha ? 'obra' : h.que == Edificio.cabana ? 'cabana${h.nivel.clamp(1, 3)}' : h.que.name;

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
    mira('lugar', k, subeValle(sitiosValle[l.sitio]!) - const Offset(0, 5), 5);
  }
  for (var k = 0; k < m.a.vecinas.length; k++) {
    mira('vecina', k, subeValle(vecinasValle[k]) - const Offset(0, 5), 5);
  }
  if ((v - casaValle).distance < 52) return ('casa', 0);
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
    void bulto(Offset o, double w, double h) => c.drawPath(Path()..addPolygon([o + Offset(-w / 2, -1), o + Offset(w / 2, 1), o + Offset(w / 2 - h * .6, h * .5), o + Offset(-w / 2 - h * .6, h * .5 - 2)], true), sombra);
    void gente(Offset o, Color ropa_, {Color cara = const Color(0xFFF2CFB1), double alto = 3}) {
      final x = o.dx.roundToDouble(), y = o.dy.roundToDouble();
      c
        ..drawRect(Rect.fromLTWH(x - 2, y, 2, 1), sombra)
        ..drawRect(Rect.fromLTWH(x - 1, y - alto + 1, 2, alto), q..color = ropa_)
        ..drawRect(Rect.fromLTWH(x - 1, y - alto, 2, 1), q..color = cara);
      q.color = Colors.white;
    }

    // ---- Los sitios y las otras aldeas.
    for (final l in a.lugares) {
      final o = subeValle(sitiosValle[l.sitio]!), i = _mini(l.sitio.name);
      bulto(o, i.width * .9, i.height * .7);
      pon(i, o);
    }
    for (final (k, v) in a.vecinas.indexed) {
      final o = subeValle(vecinasValle[k]), i = _mini(!v.conocida ? 'bruma' : v.caida ? 'caida' : 'vecina');
      bulto(o, i.width * .9, i.height * .7);
      pon(i, o);
      if (v.caida) continue;
      _humo(c, o + const Offset(3, -11), t + k * 3);
      if (!v.conocida) continue;
      c
        ..drawRect(Rect.fromLTWH(o.dx.roundToDouble() - 2, o.dy.roundToDouble() - 19, 1, 9), Paint()..color = tintaA)
        ..drawRect(Rect.fromLTWH(o.dx.roundToDouble() - 1, o.dy.roundToDouble() - 19 + (sin(t * 3) > 0 ? 0 : 1), 6, 4), Paint()..color = banderas[v.gobierno]!);
    }

    // ---- La aldea: el muro por detrás, lo de dentro por orden y el muro por delante.
    final cosas = <(double, void Function())>[], pradera = bosqueDe(m.semilla), mios = m.semilla == a.semilla;
    for (final (k, (x, y, talla)) in pradera.indexed) {
      if (talla < 0 || talla == 9 || mios && a.talados.containsKey(k)) continue;
      final o = aValle(iso(Punto(x, y), relieve(x, y))), i = _abetito(talla, k % 3, verde);
      c.drawRect(Rect.fromLTWH(o.dx - 3, o.dy, 3, 1), sombra);
      cosas.add((x + y, () => pon(i, o)));
    }
    for (final (n, x, y) in _ruinas) {
      if (n < 3) cosas.add((x + y, () => pon(_mini('ruina$n'), aValle(iso(Punto(x, y))))));
    }
    for (final x in a.muro) {
      final p = x.sitio, o = aValle(iso(p)), puerta = p.x == 28 || p.y == 28;
      if (puerta) continue;
      final alto = x.roto ? 1.0 : x.vida < .5 ? 3.0 : 4.0 + x.nivel;
      c.drawRect(Rect.fromLTWH(o.dx.roundToDouble() - 4, o.dy.roundToDouble(), 4, 2), sombra);
      cosas.add((p.x + p.y, () => c
        ..drawRect(Rect.fromLTWH(o.dx.roundToDouble() - 1, o.dy.roundToDouble() - alto, 2, alto + 1), Paint()..color = x.roto ? rojoA : tintaA)
        ..drawRect(Rect.fromLTWH(o.dx.roundToDouble() - 1, o.dy.roundToDouble() - alto, x.nivel > 2 ? 2 : 1, alto), Paint()..color = x.roto ? rojoA : x.nivel > 2 ? humo : verde ? const Color(0xFFC08A57) : Colors.white)));
    }
    final luces = <Offset>[];
    for (final h in a.casas) {
      final o = aValle(iso(h.sitio)), k = h.sitio.x + h.sitio.y;
      if (h.que == Edificio.hoguera) {
        cosas.add((k, () => _fueguito(c, o, a.madera <= 0, t)));
        continue;
      }
      final i = _mini(_miniDe(h));
      bulto(o + const Offset(0, 2), i.width * .85, i.height * .8);
      if (h.hecha && h.que != Edificio.tienda && a.madera > 0) luces.add(o - const Offset(0, 3));
      cosas.add((k + 1, () {
        pon(i, o + const Offset(0, 4));
        if (h.enObra && h.hecha) pon(_mini('obra'), o + const Offset(0, 4));
        if (!quieto && h.hecha && (h.que == Edificio.taller || h.que == Edificio.cabana) && a.madera > 0) _humo(c, o + Offset(h.que == Edificio.taller ? -3 : 2, 4.0 - i.height), t + h.parcela);
      }));
    }
    for (final p in a.gente) {
      final s = m.donde(p.id, p.sitio), dentro_ = p.hace == Hace.duerme || p.hace == Hace.cama;
      if (dentro_ && p.techo) continue;
      cosas.add((s.x + s.y + .5, () => gente(aValle(iso(s)), p.rebelde ? rojoA : p.oficio == null ? (p.menor ? brasa : humo) : ropa[p.oficio]!, alto: p.menor ? 2 : 3)));
    }
    for (final b in a.bichos) {
      if (!b.vive && b.especie != Especie.lobo) continue;
      final s = m.donde(b.id, b.sitio), o = aValle(iso(s));
      cosas.add((s.x + s.y, () => c.drawRect(Rect.fromLTWH(o.dx.roundToDouble(), o.dy.roundToDouble() - 1, 2, 1), Paint()..color = b.especie == Especie.lobo ? tintaA : const Color(0xFF94623F))));
    }
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio), o = aValle(iso(s));
      cosas.add((s.x + s.y + .5, () => gente(o, tintaA, cara: alarma)));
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
      final g = a.hordaRumbo, d = Offset(cos(g) - sin(g), (cos(g) + sin(g)) / 2), n = min(16, 4 + a.oleada);
      for (var k = 0; k < n; k++) {
        final o = casaValle + d * (190 - 160 * x + k ~/ 3 * 5) + Offset((k % 3 - 1) * 6.0 + sin(t * 2 + k) * 1.4, (k * 7 % 5) - 2.0);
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
      void luz(Offset o, double r, double f) => c.drawOval(Rect.fromCenter(center: o, width: r * 2, height: r * 1.4), Paint()..blendMode = BlendMode.dstOut..shader = ui.Gradient.radial(o, r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .55), Colors.transparent], const [0, .5, 1]));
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
        final x = TextStyle(fontFamily: 'Jersey15', fontSize: gordo ? 19 : 16, height: 1.05, color: borde ? null : color ?? (noche ? Colors.white : tintaA), foreground: borde ? (Paint()..style = PaintingStyle.stroke..strokeWidth = 4..strokeJoin = StrokeJoin.round..color = noche ? const Color(0xFF26345A) : Colors.white) : null);
        final l = TextPainter(text: TextSpan(text: t, style: x), textDirection: TextDirection.ltr, textAlign: TextAlign.center)..layout(maxWidth: 130);
        l.paint(c, Offset((o.dx - l.width / 2).clamp(4, max(4, s.width - l.width - 4)), o.dy));
      }
    }

    for (final l in a.lugares) {
      nombre(l.sitio.nombre, subeValle(sitiosValle[l.sitio]!) + const Offset(0, 3));
    }
    for (final (k, v) in a.vecinas.indexed) {
      nombre(v.conocida ? v.nombre : 'Humo', subeValle(vecinasValle[k]) + const Offset(0, 3), color: v.conocida && v.trato < -30 ? rojoA : null);
    }
    nombre(a.ataque ? '¡Os atacan!' : 'Vuestra aldea', casaValle + Offset(0, a.radio * 2.0 + 3), gordo: true, color: a.ataque ? alarma : null);
    if (a.hordaCerca case final x? when x < .95) {
      final g = a.hordaRumbo, d = Offset(cos(g) - sin(g), (cos(g) + sin(g)) / 2);
      final v = casaValle + d * (190 - 160 * x), o = en(v), libre = Rect.fromLTRB(26, 158, s.width - 26, s.height - 180);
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

/// Por dónde va una expedición, y si va o vuelve.
(Offset, bool) viajeValle(Aldea a, Expedicion x, [double parte = 0]) {
  final Object donde = x.aldea >= 0 ? x.aldea : a.lugares[x.lugar].sitio;
  final m = caminoValle(donde), ahora = a.dia + (a.hora + parte / 6) / 24, ida = x.llega + 8 / 24, vuelta = x.vuelve + 8 / 24, sale = x.sale + 8 / 24, va = ahora < ida;
  final t = (va ? (ahora - sale) / max(.1, ida - sale) : 1 - (ahora - ida) / max(.1, vuelta - ida)).clamp(.0, 1.0), desde = min(24, m.length - 1);
  return (subeValle(m[(desde + (m.length - 1 - desde) * t).round()]), va);
}

const _estacas = ['M.......M', 'mM.....mM', '.mM...mM.', '..mM.mM..', '...mMM...', '..mMmM...', '.mM..mM..', 'mM....mM.'];
final _abetitos = <String, ui.Image>{};
ui.Image _abetito(int talla, int silueta, bool verde) => _abetitos['$talla$silueta$verde'] ??= arbolValle(const [4, 5, 7, 10, 14][talla], silueta, verde);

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
