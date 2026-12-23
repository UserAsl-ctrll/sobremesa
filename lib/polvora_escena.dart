/// El tablero de Pólvora en movimiento: tiros, saltos, explosiones y suelo que cae.
///
/// El reloj solo corre mientras hay algo que animar, para no gastar batería.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'polvora_reglas.dart';
import 'polvora_sprites.dart';
import 'sonido.dart';

const noche = Color(0xFF1B1A2E), noche2 = Color(0xFF2A2744), arena1 = Color(0xFFF2C879), arena2 = Color(0xFFDB9450), tierra = Color(0xFF8C4B2F), cian = Color(0xFF4DE1C1), sangre = Color(0xFFFF4B3E), oro = Color(0xFFFFC93C), hueso = Color(0xFFFFF1CF);
TextStyle px(double t, {Color color = hueso}) => TextStyle(fontFamily: 'Jersey15', fontSize: t * 1.15, height: 1.12, color: color, fontWeight: FontWeight.w400);

/// Convierte cada dibujo en una imagen una sola vez.
class Estampas {
  static final _hechas = <String, ui.Image>{};
  static ui.Image de(String nombre, [int bando = 0]) => _hechas['$nombre$bando'] ??= _pinta(sprites[nombre] ?? iconos[nombre]!, bando);
  static ui.Image pieza(int c) => c == barril ? de('barril') : de(fichaDe(c).name, bandoDe(c));
  static ui.Image _pinta(List<String> filas, int bando) {
    final r = ui.PictureRecorder(), c = Canvas(r), q = Paint()..isAntiAlias = false;
    for (final (y, f) in filas.indexed) {
      for (var x = 0; x < f.length; x++) {
        if (colorDe(f[x], bando) case final k?) c.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), q..color = k);
      }
    }
    return r.endRecording().toImageSync(filas.first.length, filas.length);
  }
}

/// Un dibujo suelto, del tamaño que haga falta.
class Estampa extends StatelessWidget {
  const Estampa(this.nombre, this.lado, {super.key, this.bando = 0});
  final String nombre;
  final double lado;
  final int bando;
  @override
  Widget build(BuildContext context) => RawImage(image: Estampas.de(nombre, bando), width: lado, height: lado, fit: BoxFit.fill, filterQuality: FilterQuality.none);
}

/// Cielo de noche con estrellas, luna y mesetas, detrás de todo.
class Desierto extends CustomPainter {
  const Desierto();
  @override
  void paint(Canvas c, Size z) {
    final q = Paint()..isAntiAlias = false, r = Random(12);
    void caja(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), q..color = k);
    const p = 4.0;
    for (var i = 0; i < 70; i++) {
      final l = r.nextInt(5) == 0 ? p : p / 2;
      caja((r.nextDouble() * z.width / p).floor() * p, (r.nextDouble() * z.height * .8 / p).floor() * p, l, l, Color.fromRGBO(201, 195, 230, .15 + r.nextDouble() * .4));
    }
    // Tres filas de mesetas, de la más lejana a la más cercana.
    for (final (k, alto) in const [(Color(0xFF2B2145), .30), (Color(0xFF3A2447), .20), (Color(0xFF4A2A44), .10)]) {
      var x = -r.nextDouble() * 80;
      while (x < z.width) {
        final w = (12 + r.nextInt(26)) * p, h = ((z.height * alto * (.45 + r.nextDouble() * .55)) / p).floor() * p;
        for (var e = 0; e < 4; e++) {
          caja(x + e * p, z.height - h + e * e * 2 * p, w - e * 2 * p + (3 - e) * 0, z.height, k);
        }
        caja(x - 2 * p, z.height - h * .5, w + 4 * p, z.height, k);
        x += w * (.7 + r.nextDouble() * .7);
      }
      caja(0, z.height - z.height * alto * .3, z.width, z.height, k);
    }
  }

  @override
  bool shouldRepaint(Desierto o) => false;
}

class _Actor {
  _Actor(this.pieza, this.x, this.y);
  int pieza;
  double x, y, salto = 0, escala = 1, alfa = 1, ladeo = 0;
}

class _Chispa {
  _Chispa(this.x, this.y, this.vx, this.vy, this.vida, this.lado, this.color) : total = vida;
  double x, y, vx, vy, vida;
  final double total, lado;
  final Color color;
}

class _Letrero {
  _Letrero(this.x, this.y, this.t, this.color);
  final double x, y;
  final String t;
  final Color color;
  double k = 0;
}

class Escena extends ChangeNotifier {
  Escena(TickerProvider v) {
    _reloj = v.createTicker(_tic);
  }
  late final Ticker _reloj;
  final _z = Random();
  final _actores = <int, _Actor>{};
  final _cayendo = <int, double>{};
  Set<int> _huecos = {};
  final _chispas = <_Chispa>[];
  final _letreros = <_Letrero>[];
  final _tareas = <(double, double, void Function(double), Completer<void>)>[];
  List<(double, double, double, double)> _balas = [];
  int ancho = 1, alto = 1;
  double _ahora = 0, _temblor = 0, _fogonazo = 0, _lento = 1;
  Duration _antes = Duration.zero;

  /// 1 normal, 2 rápido. Tocar durante una animación la acelera hasta que acaba.
  double velocidad = 1, prisa = 1;
  int _racha = 0, _de = -1;
  bool _muerta = false;

  void pon(Arena a) {
    ancho = a.ancho;
    alto = a.alto;
    _actores.clear();
    _cayendo.clear();
    for (var i = 0; i < a.tab.length; i++) {
      if (a.tab[i] != 0) _actores[i] = _Actor(a.tab[i], (i % ancho).toDouble(), (i ~/ ancho).toDouble());
    }
    _huecos = {for (var i = 0; i < a.tab.length; i++) if (a.hueco(i)) i};
    notifyListeners();
  }

  void nuevaRonda() {
    _racha = 0;
    _de = -1;
  }

  void _tic(Duration d) {
    final real = min(.05, (d - _antes).inMicroseconds / 1e6);
    _antes = d;
    final dt = real * _lento * velocidad * prisa;
    _ahora += dt;
    for (final t in [..._tareas]) {
      final k = t.$2 <= 0 ? 1.0 : ((_ahora - t.$1) / t.$2).clamp(0.0, 1.0);
      t.$3(k);
      if (k >= 1) {
        _tareas.remove(t);
        t.$4.complete();
      }
    }
    for (final c in _chispas) {
      c
        ..vida -= dt
        ..x += c.vx * dt
        ..y += c.vy * dt
        ..vy += 9 * dt;
    }
    _chispas.removeWhere((c) => c.vida <= 0);
    for (final l in _letreros) {
      l.k += dt * 1.1;
    }
    _letreros.removeWhere((l) => l.k >= 1);
    _temblor = max(0, _temblor - dt * 2.4);
    _fogonazo = max(0, _fogonazo - dt * 6);
    if (_tareas.isEmpty && _chispas.isEmpty && _letreros.isEmpty && _temblor == 0 && _fogonazo == 0) _reloj.stop();
    notifyListeners();
  }

  void _anda() {
    if (_reloj.isActive || _muerta) return;
    _antes = Duration.zero;
    _reloj.start();
  }

  Future<void> _anima(int ms, void Function(double) f) {
    final c = Completer<void>();
    _tareas.add((_ahora, ms / 1000, f, c));
    _anda();
    return c.future;
  }

  Future<void> espera(int ms) => _anima(ms, (_) {});

  void _suena(String s, [bool fuerte = false]) {
    Sonido.toca(s);
    fuerte ? HapticFeedback.heavyImpact() : HapticFeedback.selectionClick();
  }

  void _salpica(double x, double y, List<Color> colores, int n, double fuerza, {double lado = 1 / 12, double vida = .7}) {
    for (var i = 0; i < n; i++) {
      final a = _z.nextDouble() * 2 * pi, v = fuerza * (.3 + _z.nextDouble());
      _chispas.add(_Chispa(x, y, cos(a) * v, sin(a) * v - fuerza * .5, vida * (.5 + _z.nextDouble()), lado * (.7 + _z.nextDouble()), colores[_z.nextInt(colores.length)]));
    }
    _anda();
  }

  void letrero(double x, double y, String t, Color color) {
    _letreros.add(_Letrero(x, y, t, color));
    _anda();
  }

  double _x(int i) => (i % ancho).toDouble();
  double _y(int i) => (i ~/ ancho).toDouble();

  /// Representa una jugada entera y deja la escena igual que `fin`.
  Future<void> representa(List<Evento> ev, Arena fin, int bando) async {
    if (_de != bando) _de = bando;
    final ultima = ev.lastIndexWhere((e) => e.$1 == Suceso.muere);
    final hayBaja = ultima >= 0;
    if (!hayBaja) _racha = 0;
    for (final (n, (s, a, b, c)) in ev.indexed) {
      if (_muerta) return;
      final yo = _actores[a];
      switch (s) {
        case Suceso.dispara:
          final x0 = _x(a), y0 = _y(a), x1 = _x(b), y1 = _y(b), d = max((x1 - x0).abs(), (y1 - y0).abs()), ux = (x1 - x0) / d, uy = (y1 - y0) / d;
          // Apunta, dispara y el retroceso la echa hacia atrás.
          await _anima(130, (k) => yo?..escala = 1 + .12 * sin(k * pi / 2)..x = x0 - ux * .06 * k..y = y0 - uy * .06 * k);
          _suena('disparo', true);
          _fogonazo = 1;
          _temblor = max(_temblor, .35);
          _salpica(x0 + ux * .5, y0 + uy * .5, const [oro, Colors.white, Color(0xFFFF9A3C)], 10, 2.4, vida: .25);
          final fin2 = conChaleco(_actores[b]?.pieza ?? 0) ? 1.0 : 1.02;
          await Future.wait([
            _anima((55 * d).round() + 40, (k) => _balas = k >= 1 ? [] : [(x0 + (x1 - x0) * k * fin2, y0 + (y1 - y0) * k * fin2, ux, uy)]),
            _anima(150, (k) => yo?..x = x0 - ux * .22 * sin(k * pi)..y = y0 - uy * .22 * sin(k * pi)..ladeo = -.25 * ux.sign * sin(k * pi)..escala = 1),
          ]);
        case Suceso.muere:
          final v = _actores.remove(a);
          _racha++;
          _suena('baja', true);
          _temblor = max(_temblor, .6);
          final p = bandos[bandoDe(c)];
          _salpica(_x(a), _y(a), [p['l']!, p['m']!, p['d']!, p['p']!, const Color(0xFF1C1326)], 34, 3.6, lado: 1 / 10, vida: .8);
          if (_racha >= 2) {
            letrero(_x(a), _y(a), '¡x$_racha!', oro);
            _salpica(_x(a), _y(a), const [oro, Color(0xFFFF7A2F), sangre], 8 * min(_racha, 5), 3, vida: .6);
          }
          if (v != null) _actores[-1] = v;
          if (fin.ganador != null && n == ultima) {
            // El último tiro se ve a cámara lenta.
            _lento = .3;
            _temblor = 1;
          }
          await _anima(170, (k) => v?..salto = k * .9..ladeo = k * 2.4..alfa = 1 - k);
          _actores.remove(-1);
          _lento = 1;
        case Suceso.mueve:
          if (yo == null) break;
          _actores.remove(a);
          _actores[b] = yo;
          final x0 = yo.x, y0 = yo.y, x1 = _x(b), y1 = _y(b);
          await _anima(150 + (30 * max((x1 - x0).abs(), (y1 - y0).abs())).round(), (k) {
            final e = Curves.easeInOut.transform(k);
            yo..x = x0 + (x1 - x0) * e..y = y0 + (y1 - y0) * e..salto = sin(k * pi) * .35..escala = 1..ladeo = 0;
          });
          _suena('paso');
          _salpica(x1, y1 + .35, const [Color(0xFFE9C48E), Color(0xFFB98350)], 5, .9, vida: .3);
        case Suceso.chaleco:
          yo?.pieza = c & ~16;
          _suena('clinc');
          letrero(_x(a), _y(a), '¡CLINC!', cian);
          _salpica(_x(a), _y(a), const [Colors.white, cian, oro], 12, 3, vida: .3);
          final x0 = yo?.x ?? 0;
          await _anima(180, (k) => yo?.x = x0 + .1 * sin(k * pi * 4) * (1 - k));
        case Suceso.explota:
          if (yo?.pieza == barril) _actores.remove(a);
          _suena('bum', true);
          _fogonazo = 1.6;
          _temblor = 1;
          _salpica(_x(a), _y(a), const [oro, Color(0xFFFF7A2F), sangre, Color(0xFF5B6478), Colors.white], 60, 5.5, lado: 1 / 7, vida: .8);
          await espera(150);
        case Suceso.cae:
          // Todo el trozo cae a la vez.
          if (n > 0 && ev[n - 1].$1 == Suceso.cae) break;
          _suena('derrumbe', true);
          _temblor = .7;
          final l = [for (final e in ev.skip(n)) if (e.$1 == Suceso.cae) e.$2];
          await _anima(420, (k) {
            for (final i in l) {
              _cayendo[i] = k * k;
            }
          });
          for (final i in l) {
            _actores.remove(i);
            _cayendo.remove(i);
            _huecos.add(i);
          }
        case Suceso.llega:
          final n2 = _actores[a] = _Actor(c, _x(a), _y(a));
          await _anima(230, (k) => n2..salto = (1 - k * k) * 3..alfa = min(1, k * 3));
          _suena('paso', true);
          _temblor = max(_temblor, .25);
          _salpica(_x(a), _y(a) + .3, const [Color(0xFFE9C48E), Color(0xFFB98350)], 12, 1.8, vida: .4);
        case Suceso.asciende:
          _suena('premio8');
          yo?.pieza = c;
          letrero(_x(a), _y(a), '¡DAMA!', oro);
          _salpica(_x(a), _y(a), const [oro, Colors.white], 22, 3, vida: .7);
          await _anima(260, (k) => yo?.escala = 1 + .4 * sin(k * pi));
        case Suceso.otraVez:
          letrero((ancho - 1) / 2, (alto - 1) / 2, '¡OTRA VEZ!', cian);
          _suena('moneda8');
          await espera(200);
      }
    }
    prisa = 1;
    if (!_muerta) pon(fin);
  }

  @override
  void dispose() {
    _muerta = true;
    _reloj.dispose();
    super.dispose();
  }
}

class TableroPintor extends CustomPainter {
  TableroPintor(this.e, {this.sel, this.destinos = const {}, this.avisos = const {}, this.grietas = const {}, this.urgente = false, this.ultima, this.zona = const {}}) : super(repaint: e);
  final Escena e;
  final int? sel;

  /// Casilla de destino y si allí te podrían disparar.
  final Map<int, bool> destinos;
  final Set<int> avisos, grietas, zona;
  final bool urgente;
  final Jugada? ultima;

  @override
  void paint(Canvas c, Size z) {
    final u = z.width / e.ancho, q = Paint()..isAntiAlias = false, azar = Random((e._ahora * 60).round());
    c.save();
    if (e._temblor > 0) c.translate((azar.nextDouble() - .5) * e._temblor * u * .28, (azar.nextDouble() - .5) * e._temblor * u * .28);
    final p = u / 16;
    void caja(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), q..color = k);
    for (var i = 0; i < e.ancho * e.alto; i++) {
      if (e._huecos.contains(i)) continue;
      final f = i ~/ e.ancho, k = i % e.ancho, cae = e._cayendo[i] ?? 0;
      c.save();
      c.translate(k * u + cae * u * .5, f * u + cae * u * 1.5 + cae * u * .5);
      c.scale(1 - cae);
      final claro = (f + k).isEven, base = claro ? arena1 : arena2;
      caja(0, 0, u, u, base);
      // Borde de luz arriba y de sombra abajo: parece una losa.
      caja(0, 0, u, p, Color.lerp(base, Colors.white, .35)!);
      caja(0, u - 2 * p, u, 2 * p, Color.lerp(base, tierra, .45)!);
      // Motas fijas de arena.
      final m = Random(i * 31 + 7);
      for (var n = 0; n < 4; n++) {
        caja((2 + m.nextInt(12)) * p, (2 + m.nextInt(11)) * p, p, p, Color.lerp(base, tierra, .28)!);
      }
      if (ultima case (final a, final b) when a == i || b == i) caja(0, 0, u, u, oro.withValues(alpha: .28));
      if (zona.contains(i)) caja(0, 0, u, u, cian.withValues(alpha: .22));
      if (grietas.contains(i)) {
        if (urgente) caja(0, 0, u, u, sangre.withValues(alpha: .35));
        final g = urgente ? const Color(0xFF7A1720) : tierra;
        for (final (x, y, w, h) in const [(7, 0, 1, 3), (6, 3, 1, 2), (7, 5, 2, 1), (9, 6, 1, 3), (8, 9, 1, 2), (9, 11, 1, 5), (10, 7, 3, 1), (13, 8, 3, 1), (3, 5, 3, 1), (0, 6, 3, 1), (5, 10, 3, 1), (3, 11, 2, 1), (2, 12, 1, 4)]) {
          caja(x * p, y * p, w * p, h * p, g);
        }
      }
      // El canto de la losa se ve cuando debajo no hay nada.
      final j = i + e.ancho;
      if (j >= e.ancho * e.alto || e._huecos.contains(j)) caja(0, u, u, 3 * p, tierra);
      c.restore();
    }
    if (sel case final s?) {
      for (final r in [Rect.fromLTWH(s % e.ancho * u, s ~/ e.ancho * u, u, u)]) {
        c.drawRect(r.deflate(p), Paint()..color = cian..style = PaintingStyle.stroke..strokeWidth = 2 * p..isAntiAlias = false);
      }
    }
    for (final MapEntry(key: i, value: riesgo) in destinos.entries) {
      final x = i % e.ancho * u, y = i ~/ e.ancho * u;
      if (e._actores[i] == null) {
        caja(x + 5.5 * p, y + 5.5 * p, 5 * p, 5 * p, tierra);
        caja(x + 6.5 * p, y + 6.5 * p, 3 * p, 3 * p, riesgo ? sangre : cian);
      }
    }
    final orden = e._actores.entries.toList()..sort((a, b) => a.value.y.compareTo(b.value.y));
    for (final MapEntry(key: i, value: a) in orden) {
      final cae = e._cayendo[i] ?? 0, cx = (a.x + .5) * u, cy = (a.y + .5) * u + cae * u * 1.5;
      if (cae == 0) c.drawOval(Rect.fromCenter(center: Offset(cx, cy + u * .4), width: u * .7 / (1 + a.salto), height: u * .16), Paint()..color = const Color(0x44301010));
      c.save();
      c.translate(cx, cy - a.salto * u - u * .04);
      if (a.ladeo != 0) c.rotate(a.ladeo);
      final s = a.escala * (1 - cae);
      c.scale(s, s);
      final l = Rect.fromCenter(center: Offset.zero, width: u * .94, height: u * .94), t = Paint()..filterQuality = FilterQuality.none..color = Color.fromRGBO(0, 0, 0, a.alfa.clamp(0, 1));
      void pinta(ui.Image m) => c.drawImageRect(m, const Rect.fromLTWH(0, 0, 16, 16), l, t);
      pinta(Estampas.pieza(a.pieza));
      if (a.pieza != barril && conChaleco(a.pieza)) pinta(Estampas.de('puesto'));
      c.restore();
      if (avisos.contains(i) && a.salto == 0) _letra(c, '!', Offset((a.x + .88) * u, (a.y + .14) * u), u * .42, sangre);
    }
    // Punto de mira sobre lo que puedes disparar.
    for (final MapEntry(key: i, value: riesgo) in destinos.entries) {
      if (e._actores[i] == null) continue;
      final x = i % e.ancho * u, y = i ~/ e.ancho * u, k = riesgo ? sangre : cian;
      for (final (a, b) in const [(0, 0), (12, 0), (0, 14), (12, 14)]) {
        caja(x + a * p, y + b * p, 4 * p, 2 * p, k);
      }
      for (final (a, b) in const [(0, 0), (14, 0), (0, 12), (14, 12)]) {
        caja(x + a * p, y + b * p, 2 * p, 4 * p, k);
      }
    }
    for (final (x, y, ux, uy) in e._balas) {
      for (var n = 0; n < 5; n++) {
        final l = (n == 0 ? 3.0 : 2.4 - n * .3) * p;
        caja((x + .5 - ux * n * .14) * u - l / 2, (y + .5 - uy * n * .14) * u - l / 2, l, l, n == 0 ? Colors.white : oro.withValues(alpha: 1 - n * .18));
      }
    }
    for (final k in e._chispas) {
      final l = k.lado * u * (k.vida / k.total * .7 + .3);
      caja((k.x + .5) * u - l / 2, (k.y + .5) * u - l / 2, l, l, k.color.withValues(alpha: min(1, k.vida / k.total * 2)));
    }
    if (e._fogonazo > 0) c.drawRect((Offset.zero & z).inflate(u * .3), q..color = const Color(0xFFFFF1CF).withValues(alpha: min(.45, e._fogonazo * .28)));
    c.restore();
    for (final l in e._letreros) {
      _letra(c, l.t, Offset(((l.x + .5) * u).clamp(u * .8, z.width - u * .8), max(u * .3, (l.y + .3 - Curves.easeOut.transform(l.k) * .8) * u)), u * .5 * (l.k < .15 ? .6 + l.k * 4 : 1.2), l.color.withValues(alpha: l.k > .7 ? (1 - l.k) / .3 : 1));
    }
  }

  static void _letra(Canvas c, String s, Offset o, double t, Color color) {
    for (final (borde, k) in [(true, const Color(0xFF1C1326)), (false, color)]) {
      final x = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(text: s, style: TextStyle(fontFamily: 'Jersey15', fontSize: t * 1.15, fontWeight: FontWeight.w400, height: 1, foreground: Paint()..color = k.withValues(alpha: color.a)..style = borde ? PaintingStyle.stroke : PaintingStyle.fill..strokeWidth = t * .22)),
      )..layout();
      x.paint(c, o - Offset(x.width / 2, x.height / 2));
      x.dispose();
    }
  }

  @override
  bool shouldRepaint(TableroPintor o) => true;
}
