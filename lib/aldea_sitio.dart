part of 'aldea_mapa.dart';

/// El sitio al que has ido, dibujado: una losa que flota, sus rincones y quienes andan por ella.
/// Las piezas están en `aldea_parajes`; lo que pasa, en `aldea_visita`.

/// Donde arde la hoguera de las otras aldeas.
const fuegoSitio = Punto(15.4, 10.6);

/// Lo que se ve de una visita y desde dónde se mira. Como `Mundo`, pero de un sitio pequeño.
class Estancia extends ChangeNotifier {
  Estancia(this.a) : vista = iso(a.visita!.tu);
  final Aldea a;
  Map<int, Punto> antes = {};
  double parte = 1, reloj = 0, escala = 0;
  Offset vista;

  /// Has arrastrado: la vista se queda donde la dejas hasta que vuelvas a andar.
  bool suelta = false;
  int elegido = -1;
  void avisa() => notifyListeners();

  List<Persona> get gente {
    final v = a.visita!;
    return [...a.tuya!.gente, if (v.esAldea) ...a.vecinas[v.aldea].paisanos, ...v.paseantes, ?v.encontrada];
  }

  void avanza() {
    final v = a.visita!;
    antes = {for (final p in gente) p.id: p.sitio, for (final x in v.zombis) x.id: x.sitio, Mundo.tu: v.tu};
    a.ticSitio();
  }

  Punto donde(int id, Punto s) {
    final b = antes[id];
    return b == null || b.a(s) > 3 ? s : Punto(b.x + (s.x - b.x) * parte, b.y + (s.y - b.y) * parte);
  }

  void encuadra(Size s, double dt) {
    final minima = min(s.width / 420, s.height / 300);
    if (escala == 0) escala = max(minima, min(s.width, s.height * .8) / 190);
    escala = escala.clamp(minima, 7);
    if (!suelta) vista = Offset.lerp(vista, iso(donde(Mundo.tu, a.visita?.tu ?? entrada), 10), dt)!;
    final w = max(0.0, 210 - s.width / escala / 2), h = s.height / escala / 2;
    vista = Offset(vista.dx.clamp(-w, w), h > 150 ? 96 : vista.dy.clamp(min(96, h - 60), max(96, 240 - h)));
  }

  void arrastra(Offset d) {
    suelta = true;
    vista -= d / escala;
  }

  Offset alDibujo(Offset o, Size s) => vista + (o - s.center(Offset.zero)) / escala;
  Persona? personaEn(Offset toque) {
    Persona? r;
    var m = max(8.0, 22 / escala);
    for (final p in gente) {
      final d = (iso(donde(p.id, p.sitio), 7) - toque).distance;
      if (d < m) {
        m = d;
        r = p;
      }
    }
    return r;
  }

  /// El rincón que hay en un punto. Se puede tocar el edificio entero, no solo su planta.
  int rinconEn(Offset toque) {
    var r = -1, cerca_ = -99.0;
    for (final (k, x) in a.visita!.rincones.indexed) {
      if (x.nombre.isEmpty) continue;
      final o = iso(x.sitio), alto = Parajes.de(x.que, true).alto, w = max(x.radio * 8.5, 20 / escala);
      if ((toque.dx - o.dx).abs() < w && toque.dy < o.dy + x.radio * 5 + 3 && toque.dy > o.dy - alto - 6 && x.sitio.x + x.sitio.y > cerca_) {
        r = k;
        cerca_ = x.sitio.x + x.sitio.y;
      }
    }
    return r;
  }
}

class SitioPintor extends CustomPainter {
  SitioPintor(this.m, {this.quieto = false}) : super(repaint: m);
  final Estancia m;
  final bool quieto;
  @override
  bool shouldRepaint(SitioPintor o) => o.m != m;

  @override
  void paint(Canvas c, Size s) {
    final a = m.a, v = a.visita;
    if (v == null) return;
    m.encuadra(s, .12);
    final e = m.escala, verde = a.dia > finInvierno, h = v.hora, q = Paint()
      ..isAntiAlias = false
      ..filterQuality = e < 1.05 ? FilterQuality.medium : FilterQuality.none;
    c.save();
    c.clipRect(Offset.zero & s);
    _cieloSitio(c, s, h, verde);
    c
      ..translate(s.width / 2, s.height / 2)
      ..scale(e)
      ..translate(-m.vista.dx, -m.vista.dy);
    final clase = v.esAldea ? 'aldea' : a.lugares[a.tuya!.lugar].sitio.name;
    c.drawImage(Parajes.suelo(clase, v.esAldea ? v.aldea + a.semilla : v.semilla, [for (final r in v.rincones) r.sitio], verde), -Parajes.pieSuelo, q);

    final (sx, sy, fuerza) = sol(h);
    final tinta = verde ? const Color(0xFF2E5A3C) : const Color(0xFF3F5F86), filtro = ColorFilter.mode(tinta, BlendMode.srcIn), lisa = Paint()..color = tinta;
    final cosas = <(double, void Function())>[], sombras = <void Function()>[];
    void tumba(ui.Image i, Offset en, Offset pie) => sombras.add(() => c
      ..save()
      ..translate(en.dx, en.dy)
      ..transform(Float64List.fromList([1, 0, 0, 0, -sx, -sy, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]))
      ..drawImage(i, -pie, Paint()..colorFilter = filtro..isAntiAlias = false)
      ..restore());
    void pisa(Offset o, double w) => sombras.add(() => c.drawOval(Rect.fromCenter(center: o + const Offset(1, 0), width: w, height: w * .42), lisa));
    void suelta(ui.Image i, Punto p, [double k = 0]) {
      final o = iso(p), pie = Offset(i.width / 2, i.height - 1);
      tumba(i, o, pie);
      cosas.add((p.x + p.y + k, () => c.drawImage(i, (o - pie).roundedToPixel, q)));
    }

    // ---- Lo que no se mueve: el borde, los rincones, los árboles y el trineo.
    for (final (k, r) in v.rincones.indexed) {
      final p = Parajes.de(r.que, !verde), o = iso(r.sitio), n = r.radio * .8, i = iso(Punto(-n, n)), f = iso(Punto(n, n)), d = iso(Punto(n, -n)), t = iso(Punto(-n, -n)), l = Offset(sx, sy) * p.alto * .8;
      sombras.add(() => c.drawPath(Path()..addPolygon([o + i, o + f, o + f + l, o + d + l, o + t + l, o + t], true), lisa));
      cosas.add((r.sitio.x + r.sitio.y, () {
        if (m.elegido == k) c.drawPath(Path()..addPolygon([for (final q in [Punto(-r.radio, -r.radio), Punto(r.radio, -r.radio), Punto(r.radio, r.radio), Punto(-r.radio, r.radio)]) o + iso(q)], true), Paint()..color = brasa.withValues(alpha: .35));
        c.drawImage(p.i, (o - p.pie).roundedToPixel, q);
        if (r.que == 'plaza_comunismo' || r.que == 'casa1' || r.que == 'casa2') _humea(c, o + (r.que == 'plaza_comunismo' ? const Offset(0, -18) : r.que == 'casa1' ? const Offset(13, -38) : const Offset(13, -52)), k);
      }));
    }
    for (final (x, y, t) in _bordeDe(v, clase)) {
      final o = iso(Punto(x, y));
      if (t < 0) {
        final alLargo = t == -1;
        cosas.add((x + y - .4, () => c.drawImage(Maquetas.muro(alLargo, 1, 2, !verde), (o - Maquetas.pieMuro).roundedToPixel, q)));
      } else {
        final i = Maquetas.arbol(t, verde);
        tumba(i, o, Maquetas.pieArbol);
        cosas.add((x + y, () => c.drawImage(i, (o - Maquetas.pieArbol).roundedToPixel, q)));
      }
    }
    suelta(Dibujos.de(a.tuya!.viaje == Viaje.barco ? 'barco1' : 'trineo'), const Punto(21.6, 21.8));
    if (v.esAldea) {
      final o = iso(fuegoSitio);
      cosas.add((fuegoSitio.x + fuegoSitio.y, () => _llamas(c, o, false, m.reloj)));
    }

    // ---- Quienes andan por aquí.
    final anda = m.reloj * 8, malo = v.despiertos.isNotEmpty;
    void figura(Punto real, int id, ui.Image Function(int paso, bool izq, bool espaldas, Pose pose, int fase) dibuja, {bool busca = false, bool pega = false, Offset? mira}) {
      final s = m.donde(id, real), o = iso(s), viene = m.antes[id], d = viene == null ? Offset.zero : iso(real) - iso(viene), va = d.distance > .5, rumbo = va ? d : mira ?? Offset(id.isEven ? 1 : -1, 0);
      final t = (m.reloj * 1.6 + id * .3) % 1, trabaja = !va && (busca || pega);
      final i = dibuja(va ? 1 + (anda + id).floor() % 4 : 0, rumbo.dx < 0, rumbo.dy < -rumbo.dx.abs() * .3 - .3 && (va || trabaja || mira != null), trabaja ? Pose.golpea : Pose.pie, trabaja ? (t < .4 ? 0 : t < .5 ? 1 : t < .75 ? 2 : 3) : 0);
      pisa(o, 8);
      tumba(i, o, Gente.pie);
      cosas.add((s.x + s.y, () => c.drawImage(i, (o + const Offset(0, 1) - Gente.pie).roundedToPixel, q)));
    }

    Offset? haciaMuerto(Punto p) {
      final l = [for (final x in v.zombis) if (v.despiertos.contains(x.id) && x.sitio.a(p) < 5) x.sitio]..sort((x, y) => x.a(p).compareTo(y.a(p)));
      return l.isEmpty ? null : iso(l.first) - iso(p);
    }

    for (final p in m.gente) {
      final r = v.tareas[p.id], mia = a.tuya!.gente.contains(p), cerca_ = malo && mia ? haciaMuerto(p.sitio) : null, tuya = v.tu.a(p.sitio) < 2.6 ? iso(v.tu) - iso(p.sitio) : null;
      figura(p.sitio, p.id, (n, izq, esp, pose, fase) => Gente.persona(p, cara: !mia && v.esAldea && a.vecinas[v.aldea].trato < -12 ? Cara.enfado : caraDe(p), paso: n, izquierda: izq, espaldas: esp, pose: pose, fase: fase, arma: cerca_ != null ? a.mejorArma : null, util: r != null && pose == Pose.golpea), busca: r != null, pega: cerca_ != null, mira: cerca_ ?? (r == null ? tuya : iso(v.rincones[r].sitio) - iso(p.sitio)));
    }
    final r = v.tareas[Visita.tuNumero], cercaTuyo = haciaMuerto(v.tu);
    figura(v.tu, Mundo.tu, (n, izq, esp, pose, fase) => Gente.yo(a.yo.color, paso: n, izquierda: izq, espaldas: esp, pose: pose, fase: fase, ayuda: pose == Pose.golpea ? Oficio.explorador : null), busca: r != null, pega: cercaTuyo != null && cercaTuyo.distance < 14, mira: cercaTuyo ?? (r == null ? null : iso(v.rincones[r].sitio) - iso(v.tu)));
    for (final x in v.zombis) {
      final s = m.donde(x.id, x.sitio), o = iso(s), vivo = v.despiertos.contains(x.id), i = Gente.zombi(vivo ? (m.reloj * (x.tipo == Muerto.corredor ? 5 : 2.5) + x.id).floor() % 2 : 0, x.tipo, x.id.abs(), o.dx > iso(v.tu).dx);
      if (vivo) {
        pisa(o, x.tipo == Muerto.bruto ? 13 : 8);
        tumba(i, o, Offset(i.width / 2, i.height - 2));
      }
      cosas.add((s.x + s.y, () {
        // Dormidos asoman de la nieve: si no haces ruido, ahí se quedan.
        final corte = vivo ? 0.0 : (i.height * .42).roundToDouble(), p = (o + Offset(-i.width / 2, 2 - i.height + corte)).roundedToPixel;
        c.drawImageRect(i, Rect.fromLTWH(0, 0, i.width * 1.0, i.height - corte), Rect.fromLTWH(p.dx, p.dy, i.width * 1.0, i.height - corte), q);
        if (!vivo) c.drawOval(Rect.fromCenter(center: o + const Offset(0, 1), width: 14, height: 5), Paint()..color = verde ? const Color(0xFF9A7350) : Colors.white);
      }));
    }
    if (v.destino case final p? when v.aQuien < 0) {
      final z = iso(p), t = m.reloj % 1;
      cosas.add((-1, () => c.drawOval(Rect.fromCenter(center: z, width: 8 + t * 8, height: 4 + t * 4), Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = brasa.withValues(alpha: 1 - t * .7))));
    }
    c.saveLayer(Rect.fromLTWH(-220, -80, 440, 330), Paint()..color = Colors.black.withValues(alpha: fuerza));
    c.clipPath(Path()..addPolygon([for (final (x, y) in const [(0.0, 0.0), (ladoSitio, 0.0), (ladoSitio, ladoSitio), (0.0, ladoSitio)]) iso(Punto(x, y))], true));
    for (final f in sombras) {
      f();
    }
    c.restore();
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }
    for (final (p, n) in v.golpes) {
      final t = ((v.minuto - n + m.parte) / 6).clamp(0.0, 1.0), o = iso(p, 8);
      for (var k = 0; k < 5; k++) {
        c.drawRect(Rect.fromCenter(center: o + Offset(cos(k * 1.3) * t * 9, sin(k * 1.3) * t * 6), width: 3 - t * 2, height: 3 - t * 2), Paint()..color = k.isEven ? rojoA : Colors.white);
      }
    }
    _oscurece(c, v, a);
    for (final x in v.zombis) {
      if (!v.despiertos.contains(x.id)) continue;
      final o = iso(m.donde(x.id, x.sitio));
      c.drawRect(Rect.fromLTWH(o.dx.roundToDouble() - 1, (o.dy - (x.tipo == Muerto.bruto ? 9 : 6)).roundToDouble(), 3, 1), Paint()..color = const Color(0xFFFF6B5B));
    }

    // ---- Qué queda por mirar, y cuánto falta.
    for (final (k, x) in v.rincones.indexed) {
      if (x.nombre.isEmpty) continue;
      final o = (iso(x.sitio) - Offset(0, Parajes.de(x.que, !verde).alto + 9)).roundedToPixel, quien = v.tareas.containsValue(k), hecho = 1 - (x.falta / max(1, x.minutos)).clamp(0.0, 1.0);
      if (quien && x.minutos > 0) {
        c
          ..drawRect(Rect.fromCenter(center: o, width: 30, height: 7), Paint()..color = tintaA)
          ..drawRect(Rect.fromCenter(center: o, width: 28, height: 5), Paint()..color = const Color(0xFF4A5070))
          ..drawRect(Rect.fromLTWH(o.dx - 14, o.dy - 2.5, 28 * hecho, 5), Paint()..color = x.prisa ? rojoA : brasa);
      } else if (!x.hecho || !v.esAldea) {
        final i = Dibujos.de(x.hecho ? 'bien' : v.esAldea ? 'ojo' : 'lupa'), bota = x.hecho || quieto ? 0.0 : (sin(m.reloj * 3 + k) * 1.5).roundToDouble(), z = o + Offset(0, bota);
        c
          ..drawRect(Rect.fromCenter(center: z, width: i.width + 6, height: i.height + 6), Paint()..color = tintaA)
          ..drawRect(Rect.fromCenter(center: z, width: i.width + 4, height: i.height + 4), Paint()..color = x.hecho ? const Color(0xFFBFD8C4) : Colors.white)
          ..drawImage(i, (z - Offset(i.width / 2, i.height / 2)).roundedToPixel, q);
      }
    }
    c.restore();
    _voces(c, s, v);
    if (!quieto && !verde) {
      final f = Paint()..color = Colors.white.withValues(alpha: .85);
      for (var k = 0; k < 40; k++) {
        c.drawRect(Rect.fromLTWH((k * 97.3 + m.reloj * 9 + sin(m.reloj + k) * 8) % s.width, (k * 53.7 + m.reloj * (22 + k % 5 * 9)) % s.height, 2.0 + k % 2, 2.0 + k % 2), f);
      }
    }
  }

  /// Árboles alrededor, y en las aldeas, su muro. Sale de la semilla y no pisa ningún rincón.
  static final _bordes = <String, List<(double, double, int)>>{};
  List<(double, double, int)> _bordeDe(Visita v, String clase) => _bordes['${v.semilla}$clase'] ??= () {
        final z = Random(v.semilla + 9), l = <(double, double, int)>[];
        bool libre(double x, double y, double r) => v.rincones.every((q) => q.sitio.a(Punto(x, y)) > q.radio + r) && Punto(x, y).a(entrada) > 3.4;
        if (clase == 'aldea') {
          for (var k = 1.0; k < ladoSitio; k++) {
            l
              ..add((k, .8, -1))
              ..add((.8, k, -2));
          }
        }
        final n = clase == 'isla' ? 0 : clase == 'faro' ? 5 : clase == 'aldea' ? 9 : 20, min_ = clase == 'aldea' ? 2.0 : .8;
        for (var k = 0; k < 160 && l.where((x) => x.$3 >= 0).length < n; k++) {
          final lado_ = z.nextInt(4), t = min_ + z.nextDouble() * (ladoSitio - 1 - min_), d = min_ + z.nextDouble() * 1.8;
          final (x, y) = lado_ == 0 ? (t, d) : lado_ == 1 ? (d, t) : lado_ == 2 ? (t, ladoSitio - d * .7) : (ladoSitio - d * .7, t);
          if (clase == 'faro' && d < 2) continue;
          if (libre(x, y, .7) && l.every((q) => q.$3 < 0 || Punto(q.$1, q.$2).a(Punto(x, y)) > 1.3)) l.add((x, y, z.nextInt(4)));
        }
        return l;
      }();

  void _humea(Canvas c, Offset o, int id) {
    if (quieto) return;
    for (var n = 0; n < 4; n++) {
      final t = (m.reloj * .24 + n / 4 + id * .17) % 1, r = 3 + t * 5;
      c.drawRect(Rect.fromCenter(center: (o + Offset(t * 11 + sin(t * 6) * 2, -t * 24)).roundedToPixel, width: r, height: r), Paint()..color = (n.isEven ? Colors.white : nieve2).withValues(alpha: .75 * (1 - t)));
    }
  }

  void _cieloSitio(Canvas c, Size s, double h, bool verde) {
    final dia = verde ? const Color(0xFF8DBBA0) : const Color(0xFFA9C4C9), tarde = const Color(0xFFF2AC84), noche = const Color(0xFF31405F);
    c.drawRect(Offset.zero & s, Paint()..color = h > 19.5 ? noche : h > 18 ? Color.lerp(tarde, noche, (h - 18) / 1.5)! : h > 16 ? Color.lerp(dia, tarde, (h - 16) / 2)! : dia);
    final q = Paint()..color = Colors.white.withValues(alpha: .5);
    for (var n = 0; n < 4; n++) {
      final w = 64.0 * (2 + n % 2), x = (n * 173 + m.reloj * (3 + n)) % (s.width + w * 2) - w;
      c.drawImageRect(Maquetas.nube(n % 2), const Rect.fromLTWH(0, 0, 64, 22), Rect.fromLTWH(x, s.height * (.1 + .24 * n), w, w * 22 / 64), q);
    }
  }

  /// Se va la luz: queda la de los faroles que lleváis, y en las aldeas, la del fuego.
  void _oscurece(Canvas c, Visita v, Aldea a) {
    final h = v.hora, n = ((h - 17) / 2.2).clamp(0.0, 1.0), dorada = max(0.0, 1 - (h - 17.4).abs() / 1.8);
    const todo = Rect.fromLTWH(-600, -600, 1200, 1500);
    if (dorada > 0) c.drawRect(todo, Paint()..blendMode = BlendMode.softLight..color = const Color(0xFFFF9A4A).withValues(alpha: .34 * dorada));
    if (n <= 0) return;
    c.saveLayer(todo, Paint());
    c.drawRect(todo, Paint()..color = const Color(0xFF131C40).withValues(alpha: .72 * n));
    void luz(Offset o, double r, double f) => c
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(1, .68)
      ..drawCircle(Offset.zero, r, Paint()..blendMode = BlendMode.dstOut..shader = ui.Gradient.radial(Offset.zero, r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .6), Colors.transparent], const [0, .45, 1]))
      ..restore();
    luz(iso(m.donde(Mundo.tu, v.tu), 6), 58 + 2 * sin(m.reloj * 6), .95);
    for (final p in a.tuya!.gente) {
      luz(iso(m.donde(p.id, p.sitio), 6), 34, .8);
    }
    if (v.esAldea) {
      luz(iso(fuegoSitio, 6), 110 + 3 * sin(m.reloj * 7), .95);
      for (final r in v.rincones) {
        luz(iso(r.sitio, 12), 40, .6);
      }
    }
    c.restore();
  }

  /// Lo que dicen en voz alta, en letra que se lee siempre igual de bien.
  void _voces(Canvas c, Size s, Visita v) {
    for (final e in v.voces.entries) {
      final p = m.gente.where((p) => p.id == e.key).firstOrNull;
      if (p == null) continue;
      final o = (iso(m.donde(p.id, p.sitio), 20) - m.vista) * m.escala + s.center(Offset.zero);
      final t = TextPainter(text: TextSpan(text: e.value.$1, style: const TextStyle(fontFamily: 'Jersey15', fontSize: 17, height: 1.1, color: tintaA)), textDirection: TextDirection.ltr, textAlign: TextAlign.center)..layout(maxWidth: 170);
      final r = Rect.fromLTWH((o.dx - t.width / 2 - 8).clamp(4, max(4, s.width - t.width - 20)), max(4, o.dy - t.height - 12), t.width + 16, t.height + 8);
      c
        ..drawRect(r.inflate(2), Paint()..color = tintaA)
        ..drawRect(r, Paint()..color = Colors.white)
        ..drawRect(Rect.fromLTWH(o.dx - 3, r.bottom, 6, 5), Paint()..color = tintaA);
      t
        ..paint(c, r.topLeft + const Offset(8, 4))
        ..dispose();
    }
  }
}

/// Una noche en el camino: el fuego, quienes van contigo alrededor y todas las estrellas.
class NochePintor extends CustomPainter {
  NochePintor(this.a, this.m) : super(repaint: m);
  final Aldea a;
  final Mundo m;
  @override
  bool shouldRepaint(NochePintor o) => false;
  @override
  void paint(Canvas c, Size s) {
    final z = Random(a.semilla + a.dia), q = Paint()..isAntiAlias = false..filterQuality = FilterQuality.none, e = max(2.0, min(s.width / 130, s.height / 80)), suelo = s.height - 18 * e;
    c.clipRect(Offset.zero & s);
    for (var k = 0; k < 60; k++) {
      final w = k % 7 == 0 ? 3.0 : 2.0;
      c.drawRect(Rect.fromLTWH(z.nextDouble() * s.width, z.nextDouble() * suelo, w, w), q..color = Colors.white.withValues(alpha: .35 + .6 * z.nextDouble()));
    }
    c
      ..translate(s.width / 2, suelo)
      ..scale(e);
    final w = s.width / e;
    q.color = Colors.white;
    for (var k = 0; k < 9; k++) {
      final x = (k - 4) * 17.0 + z.nextInt(8);
      if (x.abs() > 20) c.drawImage(Maquetas.arbol(k % 4, false), (Offset(x, 1 + z.nextInt(4).toDouble()) - Maquetas.pieArbol).roundedToPixel, q);
    }
    c.drawRect(const Rect.fromLTWH(-600, -600, 1200, 610), Paint()..color = const Color(0xFF131C40).withValues(alpha: .45));
    c.drawRect(Rect.fromLTWH(-w, 0, w * 2, 60), Paint()..color = const Color(0xFF7E8DB5));
    c.drawOval(Rect.fromCenter(center: const Offset(0, 7), width: 110, height: 22), Paint()..color = const Color(0xFFD9C6B4));
    final l = [Gente.yo(a.yo.color, pose: Pose.sentada), for (final p in [...?a.tuya?.gente]) Gente.persona(p, pose: Pose.sentada, izquierda: true, cara: caraDe(p))];
    q.color = Colors.white;
    for (final (k, i) in l.take(6).indexed) {
      final x = k.isEven ? -16.0 - k * 7 : 9.0 + k * 7;
      c.drawImage(i, (Offset(x, 6 + k * .6) - Gente.pie).roundedToPixel, q);
    }
    _llamas(c, const Offset(0, 10), false, m.reloj);
    c.drawCircle(const Offset(0, 2), 60, Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.radial(const Offset(0, 2), 60, [brasa.withValues(alpha: .28), Colors.transparent]));
  }
}
