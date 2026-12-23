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

/// Los tres sitios donde se juega, cada uno con su luz.
class Lugar {
  const Lugar(this.nombre, this.cielo, this.suelo, this.losa1, this.losa2, this.canto, this.montes);
  final String nombre;
  final Color cielo, suelo, losa1, losa2, canto;
  final List<Color> montes;
}

const lugares = [
  Lugar('La cantina', noche, Color(0xFF241F3D), arena1, arena2, tierra, [Color(0xFF2B2145), Color(0xFF3A2447), Color(0xFF4A2A44)]),
  Lugar('La mina', Color(0xFF14181F), Color(0xFF1D242E), Color(0xFFB9C3C9), Color(0xFF87959F), Color(0xFF45525E), [Color(0xFF1C232D), Color(0xFF242E3A), Color(0xFF2E3A47)]),
  Lugar('La estación', Color(0xFF3B1830), Color(0xFF5A2233), Color(0xFFF3B79A), Color(0xFFD97F66), Color(0xFF7E3440), [Color(0xFF6A2738), Color(0xFF54203A), Color(0xFF3E1A33)]),
];

/// Lo que se ve detrás del tablero: cielo con mesetas, galería de mina o atardecer.
class Desierto extends CustomPainter {
  const Desierto([this.lugar = 0]);
  final int lugar;
  @override
  void paint(Canvas c, Size z) {
    final q = Paint()..isAntiAlias = false, r = Random(12);
    void caja(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), q..color = k);
    const p = 4.0;
    final l0 = lugares[lugar];
    caja(0, 0, z.width, z.height, l0.cielo);
    if (lugar == 2) {
      // Franjas de atardecer y un sol a medio esconder.
      for (var i = 0; i < 7; i++) {
        caja(0, z.height * (.45 + i * .08), z.width, z.height, Color.lerp(l0.cielo, const Color(0xFFE8663C), i / 9)!);
      }
      for (var y = -10; y < 10; y++) {
        final w = (sqrt(100 - y * y) * 2).roundToDouble() * p;
        caja(((z.width * .72 - w / 2) / p).floor() * p, z.height * .72 + y * p, w, p, const Color(0xFFA5473A));
      }
    }
    if (lugar == 1) {
      // Vigas de madera con faroles.
      for (final x in [0.0, z.width - 5 * p]) {
        caja(x, 0, 5 * p, z.height, const Color(0xFF3A2C22));
        caja(x + p, 0, p, z.height, const Color(0xFF503D2E));
      }
      for (final x in [8 * p, z.width - 11 * p]) {
        for (var h = 6; h > 0; h--) {
          caja(x - h * 3 * p, 104 - h * 3 * p, (3 + h * 6) * p, (4 + h * 6) * p, const Color(0xFFFFC46B).withValues(alpha: .025));
        }
        caja(x, 100, 3 * p, 4 * p, oro);
      }
    }
    for (var i = 0; i < (lugar == 0 ? 70 : (lugar == 1 ? 26 : 18)); i++) {
      final l = r.nextInt(5) == 0 ? p : p / 2;
      caja((r.nextDouble() * z.width / p).floor() * p, (r.nextDouble() * z.height * .8 / p).floor() * p, l, l, Color.fromRGBO(201, 195, 230, .15 + r.nextDouble() * .4));
    }
    // Tres filas de mesetas, de la más lejana a la más cercana.
    for (final (k, alto) in [(l0.montes[0], .30), (l0.montes[1], .20), (l0.montes[2], .10)]) {
      var x = -r.nextDouble() * 80;
      while (x < z.width) {
        final w = (12 + r.nextInt(26)) * p, h = ((z.height * alto * (.45 + r.nextDouble() * .55)) / p).floor() * p;
        for (var e = 0; e < 4; e++) {
          caja(x + e * p, z.height - h + e * e * 2 * p, w - e * 2 * p, z.height, k);
        }
        caja(x - 2 * p, z.height - h * .5, w + 4 * p, z.height, k);
        x += w * (.7 + r.nextDouble() * .7);
      }
      caja(0, z.height - z.height * alto * .3, z.width, z.height, k);
    }
  }

  @override
  bool shouldRepaint(Desierto o) => o.lugar != lugar;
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

  /// Bocadillo de una pieza: casilla, texto y tiempo que lleva.
  (double, double, String, double)? _dicho;

  /// Cortinilla de un poder: pieza, quién y qué hace, y cuánto lleva.
  (int, String, String, double)? _corte;
  (double, double, double, double, double)? _haz;
  (double, double, double)? _lanzado;
  double? _tren;
  int _trenFila = 0;

  /// Cómo se llama la pieza de un código. Vacío si no tiene nombre.
  String Function(int) nombra = (_) => '';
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
    if (_dicho case (final x, final y, final t, final k)?) _dicho = k >= 1 ? null : (x, y, t, k + dt * .75);
    _temblor = max(0, _temblor - dt * 2.4);
    _fogonazo = max(0, _fogonazo - dt * 6);
    if (_tareas.isEmpty && _chispas.isEmpty && _letreros.isEmpty && _dicho == null && _temblor == 0 && _fogonazo == 0) _reloj.stop();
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

  static const _alMatar = ['¡Toma ya!', 'Nada personal.', 'Ni lo vio venir.', '¡Siguiente!', 'Se lo dije.', '¡Uno menos!', 'Con cariño.', 'Buenas noches.', '¿Quién quiere más?', 'Limpio.'];
  static const _alLlegar = ['¿Llego tarde?', '¡Abrid paso!', 'Ya estoy aquí.', '¿Dónde hay que disparar?'];
  static const _alSalvarse = ['¡Mi chaleco!', '¡Ja! Cosquillas.', 'Eso ha sido feo.'];
  void _dice(int i, List<String> l, [double posible = .4]) {
    if (_z.nextDouble() > posible) return;
    _dicho = (_x(i), _y(i), l[_z.nextInt(l.length)], 0);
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
    final muertas = ev.where((e) => e.$1 == Suceso.muere).length;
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
          if (nombra(c) case final t when t.isNotEmpty) letrero(_x(a), _y(a) + .3, 'Adiós, $t', const Color(0xFFC9C3E6));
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
          if (hayBaja && fin.ganador == null) _dice(b, _alMatar, muertas > 1 ? 1 : .35);
        case Suceso.chaleco:
          yo?.pieza = c & ~16;
          _suena('clinc');
          letrero(_x(a), _y(a), '¡CLINC!', cian);
          _dice(a, _alSalvarse, .5);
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
        case Suceso.poder:
          final f = fichaDe(c), que = Super.values[f.index].nombre, quien = nombra(c);
          _suena('poder', true);
          await _anima(620, (k) => _corte = k >= 1 ? null : (c, quien.isEmpty ? f.nombre : quien, que, k));
        case Suceso.lanza:
          _suena('paso');
          final x0 = _x(a), y0 = _y(a), x1 = _x(b), y1 = _y(b);
          await _anima(380, (k) => _lanzado = k >= 1 ? null : (x0 + (x1 - x0) * k, y0 + (y1 - y0) * k - sin(k * pi) * 1.3, k));
        case Suceso.rayo:
          _suena('rayo', true);
          _temblor = 1;
          _fogonazo = 1.2;
          unawaited(_anima(420, (k) => _haz = k >= 1 ? null : (_x(a), _y(a), _x(b), _y(b), 1 - k)));
          await espera(90);
        case Suceso.tren:
          _suena('tren', true);
          _trenFila = a ~/ ancho;
          await _anima(1000, (k) {
            final x = -5 + (ancho + 10) * k;
            _tren = k >= 1 ? null : x;
            _temblor = max(_temblor, .3);
            for (var i = a; i < a + ancho; i++) {
              if (_x(i) > x - .4) continue;
              if (_actores.remove(i) case final v?) {
                final p = bandos[bandoDe(v.pieza)];
                _suena('baja', true);
                _salpica(_x(i), _y(i), [p['l']!, p['m']!, p['p']!, const Color(0xFF1C1326)], 26, 5, lado: 1 / 9);
              }
            }
          });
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
          _dice(a, _alLlegar, .5);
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
    if (fin.via >= 0 && fin.faltan == 2) _suena('silbato');
  }

  @override
  void dispose() {
    _muerta = true;
    _reloj.dispose();
    super.dispose();
  }
}

class TableroPintor extends CustomPainter {
  TableroPintor(this.e, {this.sel, this.destinos = const {}, this.avisos = const {}, this.grietas = const {}, this.urgente = false, this.ultima, this.zona = const {}, this.lugar = 0, this.via = -1, this.faltan = 9}) : super(repaint: e);
  final Escena e;
  final int? sel;

  /// Casilla de destino y si allí te podrían disparar.
  final Map<int, bool> destinos;
  final Set<int> avisos, grietas, zona;
  final bool urgente;
  final Jugada? ultima;
  final int lugar, via, faltan;

  @override
  void paint(Canvas c, Size z) {
    final Lugar(losa1: arena1, losa2: arena2, canto: tierra) = lugares[lugar];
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
      if (f == via) {
        // Las vías: se ponen rojas cuando el tren está al llegar.
        for (var n = 0; n < 4; n++) {
          caja((1 + n * 4) * p, 2 * p, 2 * p, 12 * p, const Color(0xFF6B4630));
        }
        final hierro = faltan <= 2 ? sangre : const Color(0xFF5B6478);
        caja(0, 4 * p, u, p, hierro);
        caja(0, 11 * p, u, p, hierro);
        if (faltan <= 2) caja(0, 0, u, u, sangre.withValues(alpha: .22));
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
    if (e._haz case (final x0, final y0, final x1, final y1, final k)?) {
      for (final (w, t) in [(.55, const Color(0xFF4DE1C1)), (.32, oro), (.14, Colors.white)]) {
        c.drawLine(Offset((x0 + .5) * u, (y0 + .5) * u), Offset((x1 + .5) * u, (y1 + .5) * u), Paint()..color = t.withValues(alpha: min(1, k * 1.6))..strokeWidth = u * w * k..isAntiAlias = false);
      }
    }
    if (e._lanzado case (final x, final y, final k)?) {
      c.save();
      c.translate((x + .5) * u, (y + .5) * u);
      c.rotate(k * 9);
      caja(-2 * p, -4 * p, 4 * p, 8 * p, sangre);
      caja(-2 * p, -p, 4 * p, 2 * p, hueso);
      caja(-p, -6 * p, 2 * p, 2 * p, oro);
      c.restore();
    }
    if (e._tren case final x?) _locomotora(c, x * u, e._trenFila * u, u);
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
    if (e._dicho != null) _bocadillo(c, z, u);
    if (e._corte != null) _cortinilla(c, z, u);
    for (final l in e._letreros) {
      _letra(c, l.t, Offset(((l.x + .5) * u).clamp(u * .8, z.width - u * .8), max(u * .3, (l.y + .3 - Curves.easeOut.transform(l.k) * .8) * u)), u * .5 * (l.k < .15 ? .6 + l.k * 4 : 1.2), l.color.withValues(alpha: l.k > .7 ? (1 - l.k) / .3 : 1));
    }
  }

  /// Locomotora con dos vagones. `x` es el morro.
  static void _locomotora(Canvas c, double x, double y, double u) {
    final q = Paint()..isAntiAlias = false, p = u / 16;
    void caja(double a, double b, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x + a * p, y + b * p, w * p, h * p), q..color = k);
    const o = Color(0xFF1C1326);
    caja(-22, 1, 22, 13, o);
    caja(-21, 5, 20, 6, const Color(0xFFB3202B));
    caja(-21, 5, 20, 2, sangre);
    caja(-21, -3, 9, 9, o);
    caja(-20, -2, 7, 4, oro);
    caja(-7, -5, 5, 7, o);
    caja(-6, -4, 3, 6, const Color(0xFF5B6478));
    caja(-2, 6, 3, 3, oro);
    caja(-1, 11, 4, 3, const Color(0xFF9AA5B8));
    for (final a in [-20.0, -13.0, -6.0]) {
      caja(a, 10, 5, 5, o);
      caja(a + 1, 11, 3, 3, const Color(0xFF9AA5B8));
    }
    for (final v in [-45.0, -68.0]) {
      caja(v, 0, 21, 13, o);
      caja(v + 1, 1, 19, 9, const Color(0xFF6249B0));
      caja(v + 1, 1, 19, 2, const Color(0xFF8F7BE0));
      for (var n = 0; n < 3; n++) {
        caja(v + 3 + n * 6, 4, 4, 4, oro);
      }
      for (final a in [2.0, 14.0]) {
        caja(v + a, 10, 5, 5, o);
        caja(v + a + 1, 11, 3, 3, const Color(0xFF9AA5B8));
      }
    }
    for (var n = 0; n < 6; n++) {
      caja(-8.0 - n * 7, -9 - (n * 5 % 7), 5.0 + n, 5.0 + n, Colors.white.withValues(alpha: .6 - n * .08));
    }
  }

  void _bocadillo(Canvas c, Size z, double u) {
    final (x, y, t, k) = e._dicho!;
    if (k > .97) return;
    final l = TextPainter(textDirection: TextDirection.ltr, text: TextSpan(text: t, style: px(u * .28, color: noche)))..layout(maxWidth: z.width * .8);
    final w = l.width + u * .3, h = l.height + u * .16, cx = ((x + .5) * u).clamp(w / 2, z.width - w / 2), arriba = y >= 1, sy = arriba ? y * u - h - u * .02 : (y + 1) * u + u * .12, q = Paint()..isAntiAlias = false;
    final m = Rect.fromLTWH(cx - w / 2, sy, w, h);
    c.drawRect(m.inflate(u * .04), q..color = noche);
    c.drawRect(m, q..color = Colors.white);
    c.drawRect(Rect.fromCenter(center: Offset((x + .5) * u, arriba ? sy + h + u * .04 : sy - u * .04), width: u * .14, height: u * .14), q);
    l.paint(c, Offset(cx - l.width / 2, sy + u * .08));
    l.dispose();
  }

  void _cortinilla(Canvas c, Size z, double u) {
    final (pieza, quien, que, k) = e._corte!;
    final q = Paint()..isAntiAlias = false;
    // Entra rápido, se queda y sale rápido.
    final d = k < .22 ? Curves.easeOut.transform(k / .22) - 1 : (k > .82 ? Curves.easeIn.transform((k - .82) / .18) : 0.0), h = u * 1.7, y = z.height / 2 - h / 2;
    c.save();
    c.clipRect(Offset.zero & z);
    c.drawRect(Offset.zero & z, q..color = noche.withValues(alpha: .55 * (1 - d.abs())));
    c.translate(d * z.width, 0);
    final tono = bandos[bandoDe(pieza)];
    c.drawRect(Rect.fromLTWH(0, y, z.width, h), q..color = tono['p']!);
    c.drawRect(Rect.fromLTWH(0, y + u * .1, z.width, h - u * .2), q..color = noche);
    for (var n = 0; n < 9; n++) {
      c.drawRect(Rect.fromLTWH(((n * 47 + k * 900) % (z.width + 80)) - 80, y + u * (.2 + (n * 5 % 13) / 10), 60, u * .04), q..color = tono['p']!.withValues(alpha: .5));
    }
    c.drawImageRect(Estampas.pieza(pieza & 31), const Rect.fromLTWH(0, 0, 16, 16), Rect.fromLTWH(u * .15, y + u * .05, u * 1.6, u * 1.6), Paint()..filterQuality = FilterQuality.none);
    final hueco = z.width - u * 2.1;
    for (final (t, dy, lado, color) in [(quien, .32, .36, hueso), (que.toUpperCase(), .68, .66, oro)]) {
      var x = TextPainter(textDirection: TextDirection.ltr, maxLines: 1, text: TextSpan(text: t, style: px(u * lado, color: color)))..layout();
      if (x.width > hueco) x = TextPainter(textDirection: TextDirection.ltr, maxLines: 1, text: TextSpan(text: t, style: px(u * lado * hueco / x.width, color: color)))..layout();
      x.paint(c, Offset(u * 1.9, y + u * dy));
      x.dispose();
    }
    c.restore();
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
