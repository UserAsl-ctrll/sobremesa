part of 'aldea_mapa.dart';

/// El sitio al que has ido, dibujado: el suelo, sus rincones y quienes andan por él.
/// Las piezas están en `aldea_lugares`; lo que pasa, en `aldea_visita`.

/// Donde arde la hoguera de las otras aldeas.
const fuegoSitio = Punto(15.4, 10.6);

/// Lo que ocupa cada pieza grande desde su centro. Las demás van a su tamaño.
double _mediaDe(String que) => switch (que) { 'piso' => 2.1, 'hospital' => 2.8, 'biblioteca' => 2.5, 'casa' => 1.75, 'granero' || 'casita' || 'barracon' => 1.95, 'cueva' => 1.9, _ => 0 };

/// Lo que se ve de una visita y desde dónde se mira. Como `Mundo`, pero de un sitio pequeño. También en casillas.
class Estancia extends ChangeNotifier {
  Estancia(this.a) : vista = deP(a.visita!.tu) {
    Texturas.listas.addListener(_rehaz);
    unawaited(Texturas.carga());
  }
  final Aldea a;
  Map<int, Punto> antes = {};
  final _giros = <int, double>{};
  double parte = 1, reloj = 0, escala = 0, _girado = 0;
  Offset vista;

  /// Has arrastrado: la vista se queda donde la dejas hasta que vuelvas a andar.
  bool suelta = false;
  int elegido = -1;
  ui.Image? _suelo;
  void avisa() => notifyListeners();
  void _rehaz() {
    _suelo?.dispose();
    _suelo = null;
    avisa();
  }

  /// Al volver a la app, lo guardado en la tarjeta gráfica puede haberse perdido.
  void despierta() {
    Estampa.olvida();
    _rehaz();
  }

  @override
  void dispose() {
    Texturas.listas.removeListener(_rehaz);
    _suelo?.dispose();
    super.dispose();
  }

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
    final minima = min(s.width, s.height * .8) / (ladoSitio + 1);
    if (escala == 0) escala = max(minima, min(s.width, s.height * .8) / 13.5);
    escala = escala.clamp(minima, 90);
    if (!suelta) vista = Offset.lerp(vista, deP(donde(Mundo.tu, a.visita?.tu ?? entrada)), dt)!;
    final w = s.width / escala / 2, h = s.height / escala / 2;
    double dentro(double x, double de, double al) => de > al ? (de + al) / 2 : x.clamp(de, al);
    // Lo del fondo se puede bajar hasta que asome por debajo de la cabecera.
    vista = Offset(dentro(vista.dx, w - 1.5, ladoSitio + 1.5 - w), dentro(vista.dy, h - 1.5 - 210 / escala, ladoSitio + 1.5 + 150 / escala - h));
  }

  void arrastra(Offset d) {
    suelta = true;
    vista -= d / escala;
  }

  Offset alDibujo(Offset o, Size s) => vista + (o - s.center(Offset.zero)) / escala;
  Offset enPantalla(Offset o, Size s) => (o - vista) * escala + s.center(Offset.zero);
  Persona? personaEn(Offset toque) {
    Persona? r;
    var m = max(.5, 20 / escala);
    for (final p in gente) {
      final d = (deP(donde(p.id, p.sitio)) - toque).distance;
      if (d < m) {
        m = d;
        r = p;
      }
    }
    return r;
  }

  /// El rincón que hay en un punto.
  int rinconEn(Offset toque) {
    var r = -1, d = 99.0;
    for (final (k, x) in a.visita!.rincones.indexed) {
      if (x.nombre.isEmpty) continue;
      final z = (deP(x.sitio) - toque).distance;
      if (z < max(x.radio * 1.1, 22 / escala) && z < d) {
        r = k;
        d = z;
      }
    }
    return r;
  }

  double _gira(int id, double g, double dt) {
    final ya = _giros[id];
    if (ya == null || dt > .3) return _giros[id] = g;
    final d = (g - ya + pi) % (2 * pi) - pi;
    return _giros[id] = ya + d * (1 - exp(-dt * 11));
  }
}

class SitioPintor extends CustomPainter {
  SitioPintor(this.m, {this.quieto = false}) : super(repaint: m);
  final Estancia m;
  final bool quieto;
  static const _marco = Rect.fromLTRB(-9, -9, ladoSitio + 9, ladoSitio + 9);
  @override
  bool shouldRepaint(SitioPintor o) => o.m != m;

  @override
  void paint(Canvas c, Size s) {
    final a = m.a, v = a.visita;
    if (v == null) return;
    m.encuadra(s, .12);
    final e = m.escala, t = tiempoDe(a), nevado = t.nevado, reloj = m.reloj, clase = v.esAldea ? 'aldea' : a.lugares[a.tuya!.lugar].sitio.name, isla = clase == 'isla' || clase == 'faro', dt = (reloj - m._girado).clamp(0.0, 1.0);
    m._girado = reloj;
    c
      ..save()
      ..clipRect(Offset.zero & s)
      ..drawRect(Offset.zero & s, Texturas.de(isla ? (nevado ? 'hielo' : 'agua') : nevado ? 'nieve' : t == Tiempo.otono ? 'otono' : 'hierba'))
      ..translate(s.width / 2, s.height / 2)
      ..scale(e)
      ..translate(-m.vista.dx, -m.vista.dy);
    final suelo = m._suelo ??= () {
      final g = ui.PictureRecorder(), d = Canvas(g);
      d
        ..scale(34)
        ..translate(-_marco.left, -_marco.top);
      _piso(d, v, t, isla);
      final f = g.endRecording(), i = f.toImageSync((_marco.width * 34).round(), (_marco.height * 34).round());
      f.dispose();
      return i;
    }();
    c.drawImageRect(suelo, Offset.zero & Size(suelo.width * 1.0, suelo.height * 1.0), _marco, Paint()..filterQuality = FilterQuality.medium);

    // ---- Los rincones.
    for (final (k, r) in v.rincones.indexed) {
      final o = deP(r.sitio), media = _mediaDe(r.que), esc = media == 0 ? 1.15 : (r.radio / media).clamp(.85, 1.3);
      if (m.elegido == k) {
        final p = Path()..addOval(Rect.fromCircle(center: o, radius: r.radio + .35));
        c
          ..drawPath(p, Paint()..color = const Color(0x40FFC94A))
          ..drawPath(p, raya(tinta, .16))
          ..drawPath(p, raya(const Color(0xFFFFC94A), .09));
      }
      ponLugar(c, r.que, o, nevado, esc: esc);
      if (!quieto && (r.que == 'casa1' || r.que == 'casa2')) _humo(c, o + const Offset(.5, -.7), reloj + k);
    }
    c.cosa(a.tuya!.viaje == Viaje.barco ? 'barco1' : nevado ? 'trineo' : 'carro0', const Offset(21.8, 22));
    if (v.esAldea) {
      c.cosa('hoguera1', deP(fuegoSitio), nevada: nevado, esc: .9);
      llamas(c, deP(fuegoSitio), 1, reloj);
    }

    // ---- Quienes andan por aquí.
    final cosas = <(double, void Function())>[], malo = v.despiertos.isNotEmpty;
    Offset? haciaMuerto(Punto p) {
      final l = [for (final x in v.zombis) if (v.despiertos.contains(x.id) && x.sitio.a(p) < 5) x.sitio]..sort((x, y) => x.a(p).compareTo(y.a(p)));
      return l.isEmpty ? null : deP(l.first) - deP(p);
    }

    void figura(Punto real, int id, Pinta pinta, {bool busca = false, bool pega = false, Offset? mira, Oficio? util, bool tu = false}) {
      final o = deP(m.donde(id, real)), viene = m.antes[id], d = viene == null ? Offset.zero : deP(real) - deP(viene), va = d.distance > .02, trabaja = !va && (busca || pega), t = (reloj * 1.6 + id * .3) % 1;
      final giro = m._gira(id, (va ? d : mira ?? Offset(sin(reloj * .2 + id * 2.1), 1.1)).direction, dt);
      cosas.add((o.dy, () {
        if (tu || id == m.elegido - 1000) _anillo(c, o, reloj, k: tu ? const Color(0xFFFFC94A) : Colors.white);
        minion(c, o, pinta, giro: giro, anda: va ? reloj * 8 + id : null, pose: trabaja ? (busca && !pega ? Pose.agachada : Pose.golpea) : Pose.pie, golpe: t < .4 ? 0 : t < .5 ? (t - .4) * 10 : 1, fuego: pega && a.mejorArma == Arma.mosquete && t > .5 ? max(0, 1 - (t - .5) * 5) : 0, arma: pega ? a.mejorArma : null, util: busca && !pega ? util : null);
        if (busca && !va) _saltan(c, o + Offset.fromDirection(giro, .5), t, const [humo, Color(0xFFC9C4BC)], n: 5, fuerza: .5);
      }));
    }

    for (final p in m.gente) {
      final r = v.tareas[p.id], mia = a.tuya!.gente.contains(p), cerca_ = malo && mia ? haciaMuerto(p.sitio) : null, tuya = v.tu.a(p.sitio) < 2.6 ? deP(v.tu) - deP(p.sitio) : null;
      figura(p.sitio, p.id, Pinta.de(p), busca: r != null, pega: cerca_ != null && cerca_.distance < 2, mira: cerca_ ?? (r != null && r < v.rincones.length ? deP(v.rincones[r].sitio) - deP(p.sitio) : tuya), util: Oficio.explorador);
    }
    final r = v.tareas[Visita.tuNumero], cercaTuyo = haciaMuerto(v.tu);
    figura(v.tu, Mundo.tu, Pinta.tuya(a.yo.color), busca: r != null, pega: cercaTuyo != null && cercaTuyo.distance < 2, mira: cercaTuyo ?? (r != null && r < v.rincones.length ? deP(v.rincones[r].sitio) - deP(v.tu) : const Offset(.2, 1)), util: Oficio.explorador, tu: true);
    for (final x in v.zombis) {
      final o = deP(m.donde(x.id, x.sitio)), vivo = v.despiertos.contains(x.id);
      cosas.add((o.dy, () {
        if (vivo) {
          criatura(c, o, x.tipo, a.plaga.index, x.id.abs(), giro: m._gira(x.id, (deP(v.tu) - o).direction, dt), anda: reloj * (x.tipo == Muerto.corredor ? 13 : 6) + x.id);
          return;
        }
        // Dormidos asoman de la nieve o de las hojas: si no haces ruido, ahí se quedan.
        criatura(c, o, x.tipo, a.plaga.index, x.id.abs(), giro: pi / 2, esc: .9);
        final p = matojo(o + const Offset(0, .3), .42, x.id.abs() % 9, n: 9), k = nevado ? const Color(0xFFF1F7FB) : const Color(0xFF8DB04A);
        c
          ..drawPath(p, Paint()..color = k)
          ..drawPath(p, raya(oscuro(k, .25), .04));
      }));
    }
    if (v.destino case final p? when v.aQuien < 0) {
      final t = reloj % 1;
      cosas.add((-1, () => c
        ..drawCircle(deP(p), .2 + t * .4, raya(tinta.withValues(alpha: .6 * (1 - t)), .13))
        ..drawCircle(deP(p), .2 + t * .4, raya(const Color(0xFFFFC94A).withValues(alpha: 1 - t), .07))));
    }
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }
    for (final (p, n) in v.golpes) {
      _saltan(c, deP(p), ((v.minuto - n + m.parte) / 6).clamp(0.0, 1.0), const [rojoA, Colors.white], n: 8, fuerza: .9);
    }

    // ---- El borde: árboles o, en las aldeas, su muro.
    for (final (x, y, n) in _bordeDe(v, clase)) {
      final o = Offset(x, y);
      if (n < 0) {
        final giro = switch (n) { -1 => 0.0, -2 => -pi / 2, -3 => pi / 2, _ => pi }, d = Offset.fromDirection(giro) * .52;
        trozoDeMuro(c, o - d, o + d, 1, 1, (x * 3 + y).round(), nevado);
      } else {
        c.cosa(arbol((x * 7 + n).floor() % 9, t), o, esc: .62 + n * .1);
      }
    }
    _oscurece(c, v, a);
    for (final x in v.zombis) {
      if (!v.despiertos.contains(x.id)) continue;
      ojosDe(c, deP(m.donde(x.id, x.sitio)), m._giros[x.id] ?? 0, tallaDe(x.tipo));
    }
    c.restore();
    _marcas(c, s, v);
    _voces(c, s, v);
    if (!quieto && nevado) {
      final f = Paint()..color = Colors.white.withValues(alpha: .85);
      for (var k = 0; k < 24; k++) {
        c.drawCircle(Offset((k * 97.3 + reloj * 9 + sin(reloj + k) * 8) % s.width, (k * 53.7 + reloj * (22 + k % 5 * 9)) % s.height), 1.2 + k % 3 * .6, f);
      }
    }
  }

  /// El suelo de un sitio, a pincel como el del valle: los senderos a cada rincón y, si es una isla, el agua alrededor.
  void _piso(Canvas c, Visita v, Tiempo t, bool isla) {
    final z = v.semilla % 97 * 1.0, nevado = t.nevado, medio = const Offset(ladoSitio / 2, ladoSitio / 2);
    // De la entrada al centro, y de ahí a cada puerta.
    final va = <(Offset, Offset)>[(deP(entrada) + const Offset(1, 12), deP(entrada)), (deP(entrada), medio), for (final r in v.rincones) if (r.nombre.isNotEmpty) (medio, deP(r.sitio))];
    double lejos(double x, double y) {
      var d = 99.0;
      final p = Offset(x, y);
      for (final (a, b) in va) {
        final u = b - a, k = (((p - a).dx * u.dx + (p - a).dy * u.dy) / u.distanceSquared).clamp(0.0, 1.0);
        d = min(d, (a + u * k - p).distance);
      }
      return d;
    }

    double agua(double x, double y) {
      if (!isla) return -1;
      final p = Offset(x, y) - medio, n = 4 * mancha(x * .16 + z, y * .16) + 1.4 * mancha(x * .5, y * .5 + z);
      return pow(pow(p.dx.abs(), 3) + pow(p.dy.abs(), 3), 1 / 3) - 11.2 - n;
    }

    double tierra(double x, double y) {
      final d = .45 + .75 * mancha(x * .5 + z, y * .5) - lejos(x, y);
      // Alrededor del fuego de una aldea se pisa mucho.
      return v.esAldea ? max(d, 2.3 + mancha(x * .6, y * .6 + z) - (Offset(x, y) - deP(fuegoSitio)).distance) : d;
    }

    _pisoDe(c, _marco, t, agua: agua, tierra: tierra, cuadro: medio);
    for (var k = 0; k < 34; k++) {
      final o = Offset(azarDe(k, z) * ladoSitio, azarDe(z, k + 3) * ladoSitio);
      if (lejos(o.dx, o.dy) < 1.5 || v.rincones.any((r) => (deP(r.sitio) - o).distance < r.radio + .9)) continue;
      k % 4 == 0 ? c.pieza(piedra(k, nevado), o, esc: .3 + .2 * azarDe(k, 5)) : c.pieza(mata(k, t), o, esc: .7 + .4 * azarDe(k, 7));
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
              ..add((k, .6, -1))
              ..add((.6, k, -2))
              ..add((ladoSitio - .6, k, -3));
            if ((k - 21).abs() > 1.6) l.add((k, ladoSitio - .6, -4));
          }
        }
        final n = clase == 'isla' ? 3 : clase == 'faro' ? 5 : clase == 'aldea' ? 9 : 30, min_ = clase == 'aldea' ? 2.2 : -.6;
        for (var k = 0; k < 260 && l.where((x) => x.$3 >= 0).length < n; k++) {
          final lado_ = z.nextInt(4), t = min_ + z.nextDouble() * (ladoSitio + 1 - min_), d = min_ + z.nextDouble() * 2.2;
          final (x, y) = lado_ == 0 ? (t, d) : lado_ == 1 ? (d, t) : lado_ == 2 ? (t, ladoSitio - d * .8) : (ladoSitio - d * .8, t);
          if (clase == 'faro' && d < 2) continue;
          if (libre(x, y, .8) && l.every((q) => q.$3 < 0 || Punto(q.$1, q.$2).a(Punto(x, y)) > 1.4)) l.add((x, y, z.nextInt(4)));
        }
        return l;
      }();

  /// Se va la luz: queda la de los faroles que lleváis, y en las aldeas, la del fuego.
  void _oscurece(Canvas c, Visita v, Aldea a) {
    final h = v.hora, n = ((h - 17) / 2.2).clamp(0.0, 1.0), dorada = max(0.0, 1 - (h - 17.4).abs() / 1.8);
    final todo = _marco.inflate(12);
    if (dorada > 0) {
      c.drawRect(todo, Paint()
        ..blendMode = BlendMode.multiply
        ..color = Color.lerp(Colors.white, const Color(0xFFFFDDB8), dorada)!);
    }
    if (n <= 0) return;
    c
      ..saveLayer(todo, Paint())
      ..drawRect(todo, Paint()..color = const Color(0xFF14204A).withValues(alpha: .76 * n));
    void luz(Offset o, double r, double f) => c.drawCircle(o, r, Paint()
      ..blendMode = BlendMode.dstOut
      ..shader = ui.Gradient.radial(o, r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .6), Colors.transparent], const [0, .45, 1]));
    luz(deP(m.donde(Mundo.tu, v.tu)), 3.8 + .1 * sin(m.reloj * 6), .95);
    for (final p in a.tuya!.gente) {
      luz(deP(m.donde(p.id, p.sitio)), 2.3, .8);
    }
    if (v.esAldea) {
      luz(deP(fuegoSitio), 7.4 + .2 * sin(m.reloj * 7), .95);
      for (final r in v.rincones) {
        luz(deP(r.sitio), 2.7, .6);
      }
    }
    c.restore();
  }

  /// Qué queda por mirar, y cuánto falta. En puntos de pantalla: se lee igual de cerca que de lejos.
  void _marcas(Canvas c, Size s, Visita v) {
    for (final (k, x) in v.rincones.indexed) {
      if (x.nombre.isEmpty) continue;
      final o = m.enPantalla(deP(x.sitio) - Offset(0, x.radio + .25), s), quien = v.tareas.containsValue(k), hecho = 1 - (x.falta / max(1, x.minutos)).clamp(0.0, 1.0);
      if (quien && x.minutos > 0) {
        final r = RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 62, height: 13), const Radius.circular(7));
        c
          ..drawRRect(r.inflate(2.5), Paint()..color = tinta)
          ..drawRRect(r, Paint()..color = const Color(0xFF4A5070))
          ..save()
          ..clipRRect(r)
          ..drawRect(Rect.fromLTWH(r.left, r.top, r.width * hecho, r.height), Paint()..color = x.prisa ? alarma : const Color(0xFFFFC94A))
          ..restore();
      } else if (!x.hecho || !v.esAldea) {
        final z = o + Offset(0, x.hecho || quieto ? 0 : sin(m.reloj * 3 + k) * 2.5);
        c
          ..drawCircle(z + const Offset(-1, 2), 14, Paint()..color = const Color(0x4014182E))
          ..drawCircle(z, 13, Paint()..color = x.hecho ? const Color(0xFF8FC79A) : Colors.white)
          ..drawCircle(z, 13, raya(tinta, 2.5));
        final q = raya(tinta, 2.6);
        if (x.hecho) {
          c.drawPath(Path()..addPolygon([z + const Offset(-5, 0), z + const Offset(-1.5, 4), z + const Offset(5.5, -4)], false), q);
        } else if (v.esAldea) {
          c
            ..drawOval(Rect.fromCenter(center: z, width: 15, height: 9), q)
            ..drawCircle(z, 2.4, Paint()..color = tinta);
        } else {
          c
            ..drawCircle(z + const Offset(-1.5, -1.5), 4.6, q)
            ..drawLine(z + const Offset(2, 2), z + const Offset(6, 6), q);
        }
      }
    }
  }

  /// Lo que dicen en voz alta, en letra que se lee siempre igual de bien.
  void _voces(Canvas c, Size s, Visita v) {
    for (final e in v.voces.entries) {
      final p = m.gente.where((p) => p.id == e.key).firstOrNull;
      if (p == null) continue;
      final o = m.enPantalla(deP(m.donde(p.id, p.sitio)) - const Offset(0, .75), s);
      final t = TextPainter(text: TextSpan(text: e.value.$1, style: const TextStyle(fontFamily: 'Nunito', fontSize: 14, height: 1.25, fontWeight: FontWeight.w700, fontVariations: [FontVariation.weight(700)], color: tintaA)), textDirection: TextDirection.ltr)..layout(maxWidth: min(230, s.width * .6));
      final r = Rect.fromLTWH((o.dx - t.width / 2 - 8).clamp(4, max(4, s.width - t.width - 20)), max(4, o.dy - t.height - 12), t.width + 16, t.height + 8), pico = Path()..addPolygon([Offset(o.dx - 6, r.bottom - 1), Offset(o.dx + 6, r.bottom - 1), Offset(o.dx, r.bottom + 7)], true), caja = RRect.fromRectAndRadius(r, const Radius.circular(12));
      c
        ..drawPath(pico, raya(tinta, 4))
        ..drawRRect(caja, raya(tinta, 4))
        ..drawPath(pico, Paint()..color = Colors.white)
        ..drawRRect(caja, Paint()..color = Colors.white);
      t
        ..paint(c, r.topLeft + const Offset(8, 4))
        ..dispose();
    }
  }
}

/// El suelo de un cuadro pequeño, con el sombreador del valle. Si el móvil no puede con él, a colores lisos.
void _pisoDe(Canvas c, Rect z, Tiempo t, {required double Function(double x, double y) agua, required double Function(double x, double y) tierra, required Offset cuadro}) {
  final m = z.inflate(2), q = Texturas.suelo(Valle.campo(m, .4, agua: agua, tierra: tierra), m, 2, nieve: t.nieve, otono: t == Tiempo.primavera ? 0 : .8, adoquin: .42, pueblo: (cuadro, 1, 0));
  if (q != null) {
    c.drawRect(z, q);
    return;
  }
  c.drawRect(z, Texturas.de(t.nevado ? 'nieve' : t == Tiempo.otono ? 'otono' : 'hierba'));
  for (final (f, k) in [(tierra, 'tierra'), (agua, t.nevado ? 'hielo' : 'agua')]) {
    c.drawPath(contorno(f, z, .4), Texturas.de(k));
  }
}

/// Una noche alrededor del fuego: en el camino, quienes van contigo; en la aldea, toda la gente. Alrededor, el bosque a oscuras. Llena la pantalla, y el fuego queda arriba,
/// que abajo va la tarjeta.
class NochePintor extends CustomPainter {
  NochePintor(this.a, this.m, {this.gente, this.alto = .235}) : super(repaint: m);

  /// A qué altura arde el fuego: arriba si hay una hoja debajo, abajo si hay un globo encima.
  final double alto;
  final List<Persona>? gente;
  final Aldea a;
  final Mundo m;
  static const _claro = Rect.fromLTRB(-14, -19, 14, 24);
  static ui.Image? _suelo;
  static Object? _de;

  /// El suelo se pinta una vez por noche.
  ui.Image _claroDe(Tiempo t) {
    final de = (a.semilla, a.dia, t, Texturas.listas.value);
    if (_suelo case final i? when _de == de) return i;
    _suelo?.dispose();
    _de = de;
    final g = ui.PictureRecorder(), d = Canvas(g)
      ..scale(34)
      ..translate(-_claro.left, -_claro.top);
    _pisoDe(d, _claro, t, agua: (_, _) => -1, tierra: (x, y) => 1.9 + 1.2 * mancha(x * .7 + a.dia, y * .7) - Offset(x, y).distance, cuadro: Offset.zero);
    final f = g.endRecording(), i = _suelo = f.toImageSync((_claro.width * 34).round(), (_claro.height * 34).round());
    f.dispose();
    return i;
  }

  static void olvida() => _de = null;
  @override
  bool shouldRepaint(NochePintor o) => o.alto != alto;
  @override
  void paint(Canvas c, Size s) {
    final t = tiempoDe(a), e = max(26.0, min(s.width / 9.5, s.height * .33 / 6)), marco = _claro.inflate(12), suelo = _claroDe(t);
    c
      ..save()
      ..clipRect(Offset.zero & s)
      ..translate(s.width / 2, s.height * alto)
      ..scale(e)
      ..drawImageRect(suelo, Offset.zero & Size(suelo.width * 1.0, suelo.height * 1.0), _claro, Paint()..filterQuality = FilterQuality.medium);
    c.cosa('hoguera1', Offset.zero, nevada: t.nevado, esc: .8);
    final l = [Pinta.tuya(a.yo.color), for (final p in gente ?? [...?a.tuya?.gente]) Pinta.de(p)];
    for (final (k, p) in l.take(6).indexed) {
      final g = pi / 2 + (k.isEven ? -1 : 1) * (.55 + k ~/ 2 * .9), o = Offset(cos(g) * 1.65, sin(g) * 1.35);
      c.cosa('banco', o * 1.12, giro: g);
      minion(c, o, p, giro: g + pi, pose: Pose.sentada);
    }
    // La segunda fila, de pie.
    for (final (k, p) in l.skip(6).take(11).indexed) {
      final g = pi / 2 + (k.isEven ? -1 : 1) * (.3 + k ~/ 2 * .55), o = Offset(cos(g) * 2.75, sin(g) * 2.3);
      minion(c, o, p, giro: g + pi);
    }
    for (var k = 0; k < 44; k++) {
      final g = k * .77, r = 3.4 + azarDe(k, a.semilla % 50) * (k < 26 ? 2.6 : 7);
      c.cosa(arbol(k % 9, t), Offset(cos(g) * r * 1.15, sin(g) * r * .95), esc: .75 + .2 * azarDe(k, 3));
    }
    final arde = 4.4 + .15 * sin(m.reloj * 7);
    c
      ..drawRect(marco, Paint()..shader = ui.Gradient.radial(Offset.zero, arde, const [Color(0x00101A3C), Color(0x40101A3C), Color(0xDE0E1636)], const [0, .5, 1]))
      ..drawCircle(Offset.zero, 3.6, Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(Offset.zero, 3.6, [brasa.withValues(alpha: .32), const Color(0x00E8823A)]));
    llamas(c, Offset.zero, 1, m.reloj);
    c.restore();
  }
}
