/// El tablero de Pólvora en movimiento: puñaladas, tiros, saltos, explosiones y suelo que cae.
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

/// Los colores de todo el juego: tinta, lila y crema. El rojo es el único acento.
/// Las casillas son más apagadas que las piezas: las claras no se confunden con las blancas ni las oscuras con las negras.
const arena = Color(0xFFD6C1A9), pizarra = Color(0xFF8172A6);
const noche = Color(0xFF111930), noche2 = Color(0xFF18213D), azul = Color(0xFF232B4A), borde = Color(0xFF756EA3), violeta = Color(0xFF6F6390), cian = Color(0xFFB9A9D0), oro = Color(0xFFFFEBCF), hueso = Color(0xFFFFEBCF), gris = Color(0xFF9888B8), sangre = Color(0xFFFF1F4F);
TextStyle px(double t, {Color color = hueso}) => TextStyle(fontFamily: 'Jersey15', fontSize: t * 1.15, height: 1.12, color: color, fontWeight: FontWeight.w400);

/// Convierte cada dibujo en una imagen una sola vez.
class Estampas {
  static final _hechas = <String, ui.Image>{};
  static ui.Image de(String nombre, [int bando = 0]) => _hechas['$nombre$bando'] ??= _pinta((sprites[nombre] ?? iconos[nombre])!, (x) => colorDe(x, bando));
  static ui.Image persona(String nombre) => _hechas['g$nombre'] ??= _pinta(publico[nombre]!, (x) => colorDe(x, 0, gente: true));
  static ui.Image alma(Ficha f, [int bando = 0]) => _hechas['a${f.name}$bando'] ??= _pinta(almas[f.name]!, (x) => colorDe(x, bando));

  /// La pieza entera: con su cara, lo que su alma le pone en la cabeza y el escudo si lleva chaleco.
  /// Sin nada en la mano, `manos` es falso: se usa mientras el cuchillo está en el aire.
  /// `suelta` es para los menús, que son oscuros: el bando oscuro lleva allí la línea clara.
  static ui.Image pieza(int c, {bool manos = true, String nombre = '', Gesto gesto = Gesto.normal, bool suelta = false}) {
    final b = esPieza(c) ? bandoDe(c) : 0, clara = suelta && b == 1;
    if (!esPieza(c)) return de(c == barrera ? 'barrera' : 'barril');
    final f = fichaDe(c).name, x = almaDe(c), adorno = adornos[nombre];
    return _hechas['p${aspectoDe(c)}$manos$clara${gesto.index}${adorno == null ? '' : nombre}'] ??= () {
      final fuerte = esForzudo(c), mx = fuerte ? 3 : 0;
      final (ojos, perfil) = caras[f]!;
      final filas = [for (final l in sprites[f]!) '${'.' * mx}$l${'.' * mx}'.split('')];
      void encima(List<String> d, int col, int fila) {
        for (final (y, l) in d.indexed) {
          for (var k = 0; k < l.length; k++) {
            if (l[k] != '.' && fila + y >= 0 && fila + y < filas.length && col + k >= 0 && col + k < filas[0].length) filas[fila + y][col + k] = l[k];
          }
        }
      }

      if (fuerte) {
        // Solo los forzudos tienen cara, y brazos pegados al cuerpo.
        for (final (col, ojo) in [gesto.izquierdo, if (!perfil) gesto.derecho]) {
          encima(ojo, col + mx, ojos);
        }
        if (!perfil) encima(gesto.boca, 7 + mx, ojos);
        final brazo = sprites['brazo']!, cuerpo = filas[13].join(), izq = cuerpo.indexOf(RegExp('[^.]')), der = cuerpo.lastIndexOf(RegExp('[^.]'));
        encima(brazo, izq - 3, 10);
        encima([for (final l in brazo) l.split('').reversed.join()], der, 10);
      }
      if (x != null) encima(almas[x.name]!, 4 + mx, max(0, cimas[f]! - almas[x.name]!.length + 1));
      if (adorno case (final col, final fila, final dibujo)?) encima(dibujo, col + mx, max(0, fila + ojos));
      if (conChaleco(c)) encima(sprites['puesto']!, mx, 11);
      if (armaDe(c) case final a?) {
        encima(sprites['mano_${a.name}']!, (a == Arma.pistola || a == Arma.cesta ? 9 : 8) + mx, 13);
      } else if (manos) {
        encima(sprites['navaja']!, f == 'caballo' ? mx : 11 + mx, f == 'caballo' ? 9 : 10);
      }
      if (atrapada(c)) encima(sprites['jaula']!, 1 + mx, 5);
      // Las leyendas llevan la línea y la corona rojas.
      const deRojo = {'k': sangre, 'o': Color(0xFFA00038)};
      return _pinta([for (final l in filas) l.join()], (x) => clara && x == 'o' ? gris : (esLeyenda(c) ? deRojo[x] : null) ?? colorDe(x, b));
    }();
  }

  static ui.Image _pinta(List<String> filas, Color? Function(String) color) {
    final r = ui.PictureRecorder(), c = Canvas(r), q = Paint()..isAntiAlias = false;
    for (final (y, f) in filas.indexed) {
      for (var x = 0; x < f.length; x++) {
        if (color(f[x]) case final k?) c.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), q..color = k);
      }
    }
    return r.endRecording().toImageSync(filas.first.length, filas.length);
  }

  /// Pinta un dibujo entero dentro de un rectángulo, sin deformarlo y apoyado abajo.
  static void pon(Canvas c, ui.Image m, Rect z, [Paint? p]) {
    final e = min(z.width / m.width, z.height / m.height), w = m.width * e, h = m.height * e;
    c.drawImageRect(m, Rect.fromLTWH(0, 0, m.width.toDouble(), m.height.toDouble()), Rect.fromLTWH(z.left + (z.width - w) / 2, z.bottom - h, w, h), p ?? (Paint()..filterQuality = FilterQuality.none));
  }
}

/// Un dibujo suelto, del tamaño que haga falta.
class Estampa extends StatelessWidget {
  const Estampa(this.nombre, this.lado, {super.key, this.bando = 0}) : codigo = null;

  /// Una pieza con todo lo que lleva puesto.
  const Estampa.pieza(int this.codigo, this.lado, {super.key})
      : nombre = '',
        bando = 0;
  final String nombre;
  final int? codigo;
  final double lado;
  final int bando;
  @override
  Widget build(BuildContext context) => RawImage(image: codigo == null ? Estampas.de(nombre, bando) : Estampas.pieza(codigo!, suelta: true), width: lado, height: lado, fit: BoxFit.contain, filterQuality: FilterQuality.none);
}

/// Los cuatro sitios donde se juega. El tablero es el mismo en todos: crema y lila sobre tinta.
class Lugar {
  const Lugar(this.nombre, {this.cielo = noche, this.muro = noche2, this.losa1 = arena, this.losa2 = pizarra, this.canto = azul});
  final String nombre;
  final Color cielo, muro, losa1, losa2, canto;
}

const lugares = [Lugar('La corte'), Lugar('La cripta'), Lugar('La estación'), Lugar('La Caja')];

/// Cómo se llama el poder de una pieza, con lo que le añade su alma.
String nombrePoder(int c) => '${Super.values[fichaDe(c).index].nombre}${almaDe(c) == null ? '' : ' ${Mejora.values[almaDe(c)!.index].nombre}'}';

/// Lo que sale en las ruedas de la máquina.
ui.Image figura(Suerte x, int bando) => switch (x) {
      Suerte.manzana => Estampas.de('manzana'),
      Suerte.arma => Estampas.de('escopeta'),
      Suerte.carga => Estampas.de('gatillo'),
      Suerte.recluta => Estampas.pieza(codigo(bando, Ficha.peon)),
      Suerte.tormenta => Estampas.de('relampago'),
      Suerte.calavera => Estampas.de('calavera'),
    };

/// Tres ruedas que giran y se paran de una en una. `k` va de 0 a 1.
abstract final class Rodillos {
  static const paradas = [.42, .62, 1.0];
  static bool parada(int n, double k) => k >= paradas[n];
  static void pinta(Canvas c, Rect z, List<List<ui.Image>> tiras, List<int> salen, double k) {
    final q = Paint()..isAntiAlias = false, w = z.width / 3, m = z.height * .05;
    for (var n = 0; n < 3; n++) {
      final v = Rect.fromLTWH(z.left + n * w + m, z.top, w - 2 * m, z.height), t = tiras[n], x = (k / paradas[n]).clamp(0.0, 1.0), off = (9 + n * 6) * (1 - x) * (1 - x);
      c.drawRect(v.inflate(m * .7), q..color = noche);
      c.drawRect(v, q..color = borde);
      c.save();
      c.clipRect(v);
      for (var i = -1; i < 2; i++) {
        final e = off.floor() + i, y = v.top + (off - e) * v.height * -1;
        Estampas.pon(c, t[(salen[n] + e) % t.length], Rect.fromLTWH(v.left, y, v.width, v.height).deflate(v.height * .14));
      }
      c.drawRect(Rect.fromLTWH(v.left, v.top, v.width, v.height * .1), q..color = noche.withValues(alpha: .25));
      c.drawRect(Rect.fromLTWH(v.left, v.bottom - v.height * .1, v.width, v.height * .1), q..color = noche.withValues(alpha: .25));
      c.restore();
    }
  }
}

class _Actor {
  _Actor(this.pieza, this.x, this.y);
  int pieza;

  /// `gordo` y `alto` lo aplastan o lo estiran. `golpe` lo pone blanco un instante.
  double x, y, salto = 0, escala = 1, alfa = 1, ladeo = 0, gordo = 1, alto = 1, golpe = 0;

  /// Cuánto se han separado sus dos mitades.
  double corte = 0;

  /// Falso mientras su cuchillo vuela o da tajos.
  bool manos = true;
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

/// Lo que lleva sumado el golpe que se está viendo: el total, el último sumando, cuántos van y, al acabar, su nombre.
typedef Golpe = ({int total, int suma, int van, int bando, String? nombre});

class Escena extends ChangeNotifier {
  /// Sin reloj, sin sonido y sin temblor en la mano: quien la usa la hace avanzar con [avanza]. Para guardar una jugada en imágenes.
  Escena.aMano() : _aMano = true {
    _reloj = Ticker((_) {});
  }
  bool _aMano = false;
  Escena(TickerProvider v) {
    _reloj = v.createTicker(_tic);
  }

  /// Una sola casilla, quieta, con lo que se le ponga. Sirve para explicar las marcas.
  Escena.suelta(int pieza, Cosa? cosa) {
    _reloj = Ticker((_) {});
    ancho = alto = 1;
    if (pieza != 0) _actores[0] = _Actor(pieza, 0, 0);
    if (cosa != null) _cosas[0] = (cosa, 0);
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

  /// Lo que hay por recoger: qué es y lo alto que está mientras cae.
  final _cosas = <int, (Cosa, double)>{};

  /// Copias que deja atrás quien va deprisa: pieza, sitio y cuánto se ven.
  List<(int, double, double, double)> _estela = [];

  /// Un arma que vuela dando vueltas, y la mira del rifle.
  (Arma, double, double, double)? _vuela;
  (double, double, double, double, double)? _mira;

  /// Tajos en el aire: sitio, hacia dónde van, tamaño y cuánto llevan. Y el cuchillo lanzado.
  final _tajos = <int, (double, double, double, double, double)>{};
  (double, double, double)? _navaja;

  /// La cesta en el aire.
  (double, double, double)? _cesta;

  /// Quien se ha acercado a apuñalar y aún no ha vuelto a su casilla: de dónde salió y a dónde fue.
  (int, int)? _fuera;

  /// La máquina: lo que ha salido y cuánto llevan girando las ruedas.
  (int, double)? _maquina;
  bool redondo = false;

  /// Cuatro veces por segundo, las piezas respiran. Se apaga si el móvil pide menos movimiento.
  Timer? _latido;
  int _pulso = 0;
  void vive(bool si) {
    if (si == (_latido != null)) return;
    _latido?.cancel();
    _latido = !si
        ? null
        : Timer.periodic(const Duration(milliseconds: 260), (_) {
            _pulso++;
            if (!_reloj.isActive) notifyListeners();
          });
  }

  /// Lo próximo que llegue acaba de salir de la forja: ya lleva su rótulo.
  bool _forjada = false;

  /// El alma que vuela de la víctima a quien dispara: de dónde a dónde, y cuánto lleva.
  (double, double, double, double, double)? _alma;

  /// El ánimo del público: cuánto celebra cada bando y cuánto susto llevan. Se pasa solo.
  final vitores = [0.0, 0.0];
  double susto = 0;
  double get ahora => _ahora;
  int _trenFila = 0;

  /// Cómo se llama la pieza de un código. Vacío si no tiene nombre.
  String Function(int) nombra = (_) => '';

  /// La cámara: a quién se acerca y cuánto, de 0 a 1.
  (double, double) _mirando = (0, 0);
  double _cerca = 0;

  /// Lo que el combate le ha hecho al suelo: 1 grietas, 2 hollín. Dura toda la ronda.
  final _marcas = <int, int>{};

  /// Las casillas en llamas y las jugadas que les quedan.
  final _fuegos = <int, int>{};

  /// Las minas, con su bando, y las casillas con nube.
  final _minas = <int, int>{};

  /// Los ataques marcados, tal como los guardan las reglas.
  final _bombas = <int>{};

  /// Lo que está a punto de caer: dónde y qué.
  (int, Cosa)? _viene;

  /// Quien va a soltar un poder en el próximo turno, y contra quién.
  int _apunta = -1, _blanco = -1;
  final _nubes = <int>{};

  /// Lo que cruza el tablero por orden de una carta: qué dibujo, dónde, girado cuánto y a qué tamaño.
  List<(String, double, double, double, double)> _maquinas = [];

  /// El final: cuánto se apaga todo menos el rey que cae, cuánto asoma la luz por sus grietas y por dónde rueda su corona.
  double _sombra = 0, _rayos = 0;
  (double, double, double)? _corona;

  /// Hacia dónde iba el último golpe.
  (double, double) _rumbo = (1, 0);

  /// Con qué se ha dado el último golpe.
  int _agresor = 0;
  final _tareas = <(double, double, void Function(double), Completer<void>)>[];
  List<(double, double, double, double)> _balas = [];
  int ancho = 1, alto = 1;
  double _ahora = 0, _temblor = 0, _fogonazo = 0, _lento = 1;

  /// La coz del disparo: hacia dónde se va la cámara, en casillas. Vuelve sola.
  double _cozX = 0, _cozY = 0;

  /// Los casquillos que se quedan por el suelo: sitio y giro. Se van con la ronda.
  final _casquillos = <(double, double, double)>[];
  void _vaina(double x, double y, double ux, double uy) {
    final lado = _z.nextBool() ? 1.0 : -1.0;
    _casquillos.add((x - uy * lado * (.62 + _z.nextDouble() * .3), y + ux * lado * (.62 + _z.nextDouble() * .3) + .2, _z.nextDouble() * pi));
    if (_casquillos.length > 40) _casquillos.removeAt(0);
  }

  Duration _antes = Duration.zero;

  /// 1 normal, 2 rápido. Tocar durante una animación la acelera hasta que acaba.
  double velocidad = 1, prisa = 1;

  /// Si quien dispara se queda el arma. En el tablero de siempre, cada una vale para un tiro.
  bool conservaArma = false;
  int _racha = 0, _de = -1;
  bool _muerta = false;

  void pon(Arena a) {
    _traida = _pulsada = -1;
    _cogida = null;
    ancho = a.ancho;
    alto = a.alto;
    _actores.clear();
    _cayendo.clear();
    for (var i = 0; i < a.tab.length; i++) {
      if (a.tab[i] != 0) _actores[i] = _Actor(a.tab[i], (i % ancho).toDouble(), (i ~/ ancho).toDouble());
    }
    _huecos = {for (var i = 0; i < a.tab.length; i++) if (a.hueco(i)) i};
    redondo = a.ley == Ley.redondo;
    _fuegos
      ..clear()
      ..addAll({for (final x in a.fuegos) x ~/ 16: x % 16});
    _minas
      ..clear()
      ..addAll({for (final x in a.minas) x ~/ 2: x % 2});
    _bombas
      ..clear()
      ..addAll(a.bombas);
    _apunta = a.quienApunta;
    _blanco = a.blanco;
    _viene = a.viene < 0 ? null : (a.viene ~/ 16, Cosa.values[a.viene % 16]);
    _nubes
      ..clear()
      ..addAll([for (final x in a.nubes) x ~/ 16]);
    _maquinas = [];
    _sombra = _rayos = 0;
    if (a.ganador == null) _corona = null;
    _cosas.clear();
    for (final x in a.cosas) {
      _cosas[x ~/ 16] = (Cosa.values[x % 16], 0);
    }
    notifyListeners();
  }

  void nuevaRonda() {
    _marcas.clear();
    _casquillos.clear();
    _corona = null;
    _racha = 0;
    _de = -1;
  }

  void _tic(Duration d) {
    final real = min(.05, (d - _antes).inMicroseconds / 1e6);
    _antes = d;
    avanza(real);
  }

  /// Pasan `real` segundos.
  void avanza(double real) {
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
    _sigue(real);
    _temblor = max(0, _temblor - dt * 2.4);
    _fogonazo = max(0, _fogonazo - dt * 6);
    _cozX = _cozX.abs() < .01 ? 0 : _cozX * exp(-dt * 11);
    _cozY = _cozY.abs() < .01 ? 0 : _cozY * exp(-dt * 11);
    susto = max(0, susto - dt * 1.3);
    for (final b in [0, 1]) {
      vitores[b] = max(0, vitores[b] - dt * .9);
    }
    if (_cogida == null && _tareas.isEmpty && _chispas.isEmpty && _letreros.isEmpty && _dicho == null && _temblor == 0 && _fogonazo == 0 && _cozX == 0 && _cozY == 0 && susto == 0 && vitores[0] == 0 && vitores[1] == 0) _reloj.stop();
    notifyListeners();
  }

  void _anda() {
    if (_aMano || _reloj.isActive || _muerta) return;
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

  /// Lo que se nota en la mano con cada sonido: 1 un roce, 2 un toque, 3 un golpe, 4 un mazazo y 5 dos mazazos.
  static const _tacto = {
    'suma1': 1, 'suma2': 1, 'suma3': 2, 'suma4': 2, 'suma5': 3, 'suma6': 3, 'suma7': 4, 'suma8': 4, //
    'paso': 1, 'tope': 1, 'rodillo': 1, 'papel': 1, 'silba': 1, 'moneda8': 1, 'bocado': 1, 'silbato': 2, 'clinc': 2, 'tajo': 2, 'cesta': 2, 'alma': 2, 'encoge': 2, 'yunque': 3, 'plaf': 2, //
    'clava': 3, 'baja': 3, 'crece': 3, 'empuje': 3, 'madera': 3, 'poder': 3, 'palanca': 3, 'premio8': 3, 'campana': 4, 'derrumbe': 4, 'rayo': 4, 'gordo': 5, 'bum': 5, 'tren': 5,
  };
  void _suena(String s, [bool fuerte = false]) {
    if (_aMano) return;
    Sonido.toca(s);
    _vibra(_tacto[s] ?? (fuerte ? 3 : 1));
  }

  void _vibra(int n) {
    if (_aMano) return;
    switch (n) {
      case 1:
        HapticFeedback.selectionClick();
      case 2:
        HapticFeedback.lightImpact();
      case 3:
        HapticFeedback.mediumImpact();
      default:
        HapticFeedback.heavyImpact();
        // El segundo mazazo, con la animación: si se acelera, llega antes.
        if (n == 5) unawaited(espera(90).then((_) => _muerta ? null : HapticFeedback.heavyImpact()));
    }
  }

  // ------------------------------------------------------------ El dedo

  /// La pieza que se está llevando, dónde va el dedo y sobre qué casilla.
  (int, double, double)? _cogida;

  /// Dónde se ve: sigue al dedo con un poco de peso, y se inclina hacia donde va.
  double _vx = 0, _vy = 0, _ladeo = 0, _alzada = 0;
  int _sobre = -1, _pulsada = -1;

  /// Casilla de la que se acaba de soltar una pieza que sí se mueve: su viaje empieza donde está el dedo.
  int _traida = -1;

  /// Se nota al apoyar el dedo, antes de saber qué quiere hacer.
  void pulsa(int i) {
    if (_pulsada == i) return;
    _pulsada = i;
    notifyListeners();
  }

  void coge(int i, double x, double y) {
    _pulsada = -1;
    _cogida = (i, x, y);
    _sobre = i;
    _vx = _x(i) + .5;
    _vy = _y(i) + .5;
    _ladeo = _alzada = 0;
    _vibra(2);
    _anda();
    notifyListeners();
  }

  /// La pieza va detrás del dedo. Encima de una casilla buena, la casilla tira de ella.
  void _sigue(double dt) {
    final c = _cogida;
    if (c == null) return;
    var x = c.$2, y = c.$3;
    if (_sobre >= 0 && _iman) {
      x += (_x(_sobre) + .5 - x) * .55;
      y += (_y(_sobre) + .5 + _alza * .7 - y) * .55;
    }
    final k = 1 - exp(-dt * 26), dx = (x - _vx) * k;
    _vx += dx;
    _vy += (y - _vy) * k;
    _alzada += (1 - _alzada) * (1 - exp(-dt * 20));
    _ladeo += ((dt <= 0 ? 0.0 : dx / dt * .055).clamp(-.38, .38) - _ladeo) * (1 - exp(-dt * 14));
  }

  bool _iman = false;

  /// La casilla que quiere quien lleva el dedo a `x`, `y`. Si roza una buena sin estar en otra buena ni en la suya, es esa.
  static int apunta(double x, double y, int ancho, int alto, int de, Set<int> buenas) {
    final i = x < 0 || y < 0 || x >= ancho || y >= alto ? -1 : y.floor() * ancho + x.floor();
    if (buenas.contains(i) || i == de) return i;
    var mejor = i, cerca = .82;
    for (final b in buenas) {
      final d = sqrt(pow(b % ancho + .5 - x, 2) + pow(b ~/ ancho + .5 - y, 2));
      if (d < cerca) (mejor, cerca) = (b, d);
    }
    return mejor;
  }

  /// El dedo se mueve. Se nota al entrar en una casilla buena: más si hay a quien comer, y dos veces si allí hay peligro.
  void lleva(double x, double y, Set<int> buenas, [Set<int> malas = const {}]) {
    final c = _cogida;
    if (c == null) return;
    _cogida = (c.$1, x, y);
    final i = apunta(x, y, ancho, alto, c.$1, buenas);
    if (i != _sobre) {
      _sobre = i;
      _iman = i != c.$1 && buenas.contains(i);
      if (_iman) {
        _vibra(_actores[i] != null ? 2 : 1);
        if (malas.contains(i)) unawaited(espera(70).then((_) => _muerta || _sobre != i ? null : HapticFeedback.lightImpact()));
      }
    }
    _anda();
    notifyListeners();
  }

  /// La casilla de la pieza que se está llevando, o -1.
  int get llevada => _cogida?.$1 ?? -1;

  /// La casilla apretada sin llevar nada, o -1. Y el latido, para lo que parpadea.
  int get pulsada => _pulsada;
  int get pulso => _pulso;

  /// La casilla donde está el dedo, o -1.
  int get sobre => _sobre;

  /// Se suelta. Si no va a ningún sitio, vuelve sola a su casilla.
  void deja({required bool va}) {
    final c = _cogida;
    _cogida = null;
    _sobre = -1;
    _iman = false;
    if (c == null) return;
    final v = _actores[c.$1];
    if (v == null) return;
    final x0 = v.x = _vx - .5, y0 = v.y = _vy - _alza * _alzada - .5;
    if (va) {
      _traida = c.$1;
      return notifyListeners();
    }
    unawaited(_anima(190, (k) {
      final e = Curves.easeOutBack.transform(k);
      if (_actores[c.$1] == v) v..x = x0 + (_x(c.$1) - x0) * e..y = y0 + (_y(c.$1) - y0) * e;
    }));
  }

  /// Cuánto se levanta por encima del dedo, para que se vea.
  static const _alza = .55;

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
  static const _alLlegar = ['¿Llego tarde?', '¡Abrid paso!', 'Ya estoy aquí.', '¿A quién hay que pinchar?'];
  static const _alSalvarse = ['¡Mi chaleco!', '¡Ja! Cosquillas.', 'Eso ha sido feo.'];
  void _dice(int i, List<String> l, [double posible = .4]) {
    if (_z.nextDouble() > posible) return;
    _dicho = (_x(i), _y(i), l[_z.nextInt(l.length)], 0);
    _anda();
  }

  double _x(int i) => (i % ancho).toDouble();
  double _y(int i) => (i ~/ ancho).toDouble();

  /// Cuántas columnas hay de una casilla a otra. En el mundo redondo, a veces se va por fuera.
  double _dx(int a, int b) {
    final x = _x(b) - _x(a), y = (_y(b) - _y(a)).abs();
    if (!redondo || x == 0) return x;
    final otra = x - ancho * x.sign, recta = x.abs() == y;
    if (y == 0 || !recta && (otra.abs() == y || x.abs() > 2)) return otra.abs() < x.abs() ? otra : x;
    return x;
  }

  /// La cámara se acerca y todo va despacio: es el golpe que decide.
  Future<void> _enfoca(double x, double y) async {
    if (_cerca > 0) return;
    _mirando = (x, y);
    await _anima(150, (k) => _cerca = Curves.easeOut.transform(k));
    _lento = .5;
  }

  Future<void> _suelta() async {
    _lento = 1;
    if (_cerca > 0) await _anima(260, (k) => _cerca = 1 - Curves.easeInOut.transform(k));
    _cerca = 0;
  }

  /// Cada pieza y cada arma acaban con el otro a su manera.
  Future<void> _remata(_Actor v, bool aire) async {
    final x = v.x, y = v.y, lado = _z.nextBool() ? 1.0 : -1.0, arma = _agresor == 0 ? null : armaDe(_agresor);
    await _anima(50, (k) => v..golpe = 1..gordo = 1.15..alto = .85);
    v..golpe = 0..gordo = 1..alto = 1;
    if (aire || _agresor == 0 || arma == Arma.bazuca) {
      // Por los aires. A veces, contra la pantalla.
      final cristal = _z.nextInt(3) == 0;
      await _anima(320, (k) => v..x = x + lado * k * (cristal ? .4 : 1.1)..salto = sin(k * pi * .7) * 1.7..ladeo = lado * k * 6..escala = cristal ? 1 + 4 * k * k : 1..alfa = 1 - k * k * k);
      return;
    }
    if (arma == Arma.lanzallamas) {
      // Ceniza.
      await _anima(340, (k) {
        v..alto = 1 - k..alfa = 1 - k * k;
        _chispas.add(_Chispa(x + (_z.nextDouble() - .5) * .5, y + .3 - (1 - k) * .7, (_z.nextDouble() - .5) * .8, -1.2, .5, 1 / 12, const [noche, gris, Color(0xFFFF1F4F)][_z.nextInt(3)]));
      });
      return;
    }
    final (rx, ry) = _rumbo;
    final hacia = rx == 0 ? lado : rx.sign;
    switch (arma) {
      case Arma.escopeta:
        // Sale despedido hacia atrás, rozando el suelo.
        _suena('empuje', true);
        await _anima(330, (k) {
          final t = Curves.easeOutCubic.transform(k);
          v..x = x + rx * 2.1 * t..y = y + ry * 2.1 * t..salto = sin(k * pi) * .5..ladeo = hacia * 1.5 * t..alfa = k < .7 ? 1 : (1 - k) / .3;
          _salpica(v.x, v.y + .3, _polvo, 1, .8, lado: 1 / 9, vida: .4);
        });
        return;
      case Arma.rifle:
        // Un silencio, y se vence tieso como una tabla.
        await _anima(200, (k) => v.golpe = k < .25 ? 1 : 0);
        await _anima(260, (k) => v..ladeo = hacia * pi / 2 * k * k * k..x = x + hacia * .3 * k * k);
        _suena('plaf', true);
        _temblor = max(_temblor, .7);
        _salpica(v.x, y + .35, _polvo, 18, 2.2, vida: .4);
        await _anima(200, (k) => v.alfa = 1 - k * k);
        return;
      case Arma.bumeran:
        // Da dos vueltas de campana y se clava de cabeza.
        await _anima(380, (k) => v..salto = sin(k * pi) * 1.5..ladeo = lado * 5 * pi * k);
        _suena('clava', true);
        _temblor = max(_temblor, .5);
        _salpica(x, y + .35, _polvo, 14, 1.8, vida: .35);
        await _anima(240, (k) => v..ladeo = lado * 5 * pi + .16 * sin(k * 5 * pi) * (1 - k)..alfa = k < .6 ? 1 : (1 - k) / .4);
        return;
      case Arma.metralleta:
        // Baila al compás, y se desmorona.
        for (var n = 0; n < 4; n++) {
          final m = n.isEven ? 1.0 : -1.0;
          _salpica(x + m * .15, y - .1, const [oro, Colors.white], 5, 2, vida: .25);
          await _anima(55, (k) => v..x = x + m * .13 * sin(k * pi)..ladeo = m * .4 * sin(k * pi)..golpe = k < .4 ? .8 : 0);
        }
        await _anima(170, (k) => v..alto = 1 - .9 * k * k..gordo = 1 + .5 * k..alfa = k < .6 ? 1 : (1 - k) / .4);
        return;
      case _ when arma != null:
        // Gira, cae redondo y se queda un instante en el suelo.
        await _anima(230, (k) => v..x = x + hacia * .5 * k..salto = sin(k * pi) * .4..ladeo = hacia * pi / 2 * k);
        _suena('plaf');
        _salpica(v.x, y + .35, _polvo, 10, 1.6, vida: .35);
        await _anima(170, (k) => v.alfa = 1 - k * k);
        return;
      case _:
    }
    switch (fichaDe(_agresor)) {
      case Ficha.peon:
        // Lo deja como una peonza.
        await _anima(300, (k) => v..gordo = cos(k * 9 * pi)..salto = k * k * 1.6..alfa = 1 - k * k * k);
      case Ficha.caballo:
        // Una coz, y al horizonte.
        _suena('empuje', true);
        await _anima(360, (k) => v..x = x + lado * k * 3.2..salto = sin(k * pi * .6) * 2.6..ladeo = lado * k * 11..escala = 1 - .85 * k);
        _salpica(v.x, y - v.salto, const [Colors.white, oro], 14, 1.6, lado: 1 / 16, vida: .4);
      case Ficha.alfil:
        // Un corte limpio: tarda en enterarse.
        await espera(130);
        _suena('tajo');
        await _anima(270, (k) => v..corte = Curves.easeOutCubic.transform(k)..alfa = k < .5 ? 1 : 2 - 2 * k);
      case Ficha.torre:
        // Como una alfombra.
        _suena('derrumbe', true);
        _temblor = 1;
        await _anima(90, (k) => v..alto = 1 - .88 * k..gordo = 1 + .8 * k);
        await espera(150);
        await _anima(130, (k) => v.alfa = 1 - k);
      case Ficha.dama:
        // No la ve. Solo destellos, y se deshace.
        for (final g in const [.6, -.7, 2.2, -2.4]) {
          final n = 10 + (g * 10).round();
          unawaited(_anima(150, (k) => k >= 1 ? _tajos.remove(n) : _tajos[n] = (x, y, g, 1.1, k)));
          v.golpe = v.golpe > 0 ? 0 : .8;
          await espera(45);
        }
        _suena('clava', true);
        _salpica(x, y, const [oro, Colors.white, Color(0xFF9888B8)], 46, 3.2, lado: 1 / 11, vida: .7);
        v.alfa = 0;
        await espera(70);
      case Ficha.rey:
        // Lo convierte en calderilla.
        _suena('moneda8', true);
        await _anima(200, (k) => v..alto = 1 - k..gordo = 1 - .4 * k..golpe = k * .6);
        _salpica(x, y + .1, const [oro, Color(0xFF9888B8), Color(0xFFFFEBCF)], 40, 3, lado: 1 / 8, vida: .8);
    }
  }

  /// Cae un rey: se apaga todo, la luz le sale por las grietas, revienta y su corona echa a rodar.
  Future<void> _caeRey(_Actor v) async {
    final x = v.x, y = v.y, lado = x > (ancho - 1) / 2 ? -1.0 : 1.0;
    v.golpe = 1;
    _suena('campana', true);
    await _anima(80, (k) => _sombra = k);
    v.golpe = 0;
    await _anima(330, (k) {
      _rayos = k;
      v..x = x + (_z.nextDouble() - .5) * .16 * k..salto = .25 * k..golpe = k * k * .8;
    });
    _suena('gordo', true);
    v.alfa = 0;
    _rayos = 0;
    _fogonazo = 1.6;
    _temblor = 1;
    susto = 1;
    _salpica(x, y - .2, const [oro, hueso, Colors.white, Color(0xFFFF1F4F)], 80, 4.5, lado: 1 / 8, vida: 1);
    // Bota dos veces, cada vez más bajo, y se queda ahí.
    await _anima(430, (k) {
      final n = k < .55 ? sin(k / .55 * pi) * 1.5 : sin((k - .55) / .45 * pi) * .45;
      _sombra = 1 - k;
      _corona = (x + lado * 1.1 * k, y + .22 - n, lado * 4 * pi * k);
    });
    _suena('moneda8');
  }

  /// El bando que gana hace la ola, los otros se vienen abajo y llueve confeti.
  Future<void> _celebra(Arena fin) async {
    final g = fin.ganador!;
    vitores[g] = 1.6;
    var cae = 0.0;
    await _anima(900, (k) {
      for (final v in _actores.values) {
        if (!esPieza(v.pieza)) continue;
        if (bandoDe(v.pieza) == g) {
          final t = k * 1.9 - v.x / ancho * .9;
          v.salto = t > 0 && t < 1 ? sin(t * pi) * .55 : 0;
        } else {
          final t = Curves.easeOut.transform(min(1, k * 2));
          v..ladeo = (v.x.round().isEven ? .22 : -.22) * t..alto = 1 - .1 * t;
        }
      }
      if (k < cae) return;
      cae += .035;
      for (var n = 0; n < 2; n++) {
        _chispas.add(_Chispa(_z.nextDouble() * ancho - .5, -.6, (_z.nextDouble() - .5) * 1.4, _z.nextDouble(), 1.1, 1 / 8, const [oro, Colors.white, cian, Color(0xFFFF1F4F)][_z.nextInt(4)]));
      }
    });
  }

  static const _polvo = [hueso, gris];

  /// Cada pieza anda a su manera.
  /// Con `hasta` menor que 1 se queda antes de llegar, para apuñalar.
  Future<void> _camina(_Actor yo, int a, int b, {double hasta = 1}) async {
    if (_traida == a) {
      // Ya la ha traído el dedo: solo falta caer.
      final x0 = yo.x, y0 = yo.y, x1 = _x(a) + _dx(a, b) * hasta, y1 = _y(a) + (_y(b) - _y(a)) * hasta;
      _traida = -1;
      await _anima(90, (k) => yo..x = x0 + (x1 - x0) * k..y = y0 + (y1 - y0) * k..salto = .3 * (1 - k * k));
      _suena('paso', fichaDe(yo.pieza) == Ficha.torre || fichaDe(yo.pieza) == Ficha.caballo);
      _temblor = max(_temblor, .15);
      _salpica(x1, y1 + .35, _polvo, 10, 1.4, vida: .35);
      return _anima(110, (k) => yo..alto = 1 - .24 * sin(k * pi) * (1 - k)..gordo = 1 + .24 * sin(k * pi) * (1 - k));
    }
    final x0 = _x(a), y0 = _y(a), dx = _dx(a, b) * hasta, dy = (_y(b) - y0) * hasta, d = max(dx.abs(), dy.abs());
    void en(double k) => yo..x = x0 + dx * k..y = y0 + dy * k;
    Future<void> aterriza(double fuerza) {
      _temblor = max(_temblor, fuerza);
      _salpica(x0 + dx, y0 + dy + .35, _polvo, (6 + fuerza * 24).round(), 1 + fuerza * 1.6, vida: .35);
      yo.ladeo = 0;
      return _anima(130, (k) => yo..alto = 1 - .3 * fuerza * 2 * sin(k * pi) * (1 - k)..gordo = 1 + .3 * fuerza * 2 * sin(k * pi) * (1 - k));
    }

    switch (fichaDe(yo.pieza)) {
      case Ficha.peon:
        // A saltitos.
        final n = max(1, (d * 2).round());
        await _anima(120 * n, (k) {
          en(k);
          yo..salto = sin(k * pi * n).abs() * .16..ladeo = .1 * sin(k * pi * n);
        });
        _suena('paso');
        await aterriza(.12);
      case Ficha.caballo:
        // Se agacha, salta alto y cae a plomo.
        await _anima(90, (k) => yo..alto = 1 - .22 * k..gordo = 1 + .16 * k);
        await _anima(290, (k) {
          en(Curves.easeInOut.transform(k));
          yo..salto = sin(k * pi) * .95..ladeo = (dx == 0 ? 1 : dx.sign) * .28 * cos(k * pi)..alto = 1 + .16 * sin(k * pi)..gordo = 1 - .1 * sin(k * pi);
        });
        _suena('paso', true);
        await aterriza(.45);
      case Ficha.alfil:
        // Se desliza inclinado y deja su sombra.
        await _anima((170 + 45 * d).round(), (k) {
          final e = Curves.easeInOutCubic.transform(k);
          en(e);
          yo.ladeo = dx.sign * .24 * sin(k * pi);
          _estela = k >= 1 ? [] : [for (var n = 1; n < 5; n++) if (e - n * .11 > 0) (yo.pieza, x0 + dx * (e - n * .11), y0 + dy * (e - n * .11), .42 - n * .09)];
        });
        _suena('paso');
      case Ficha.torre:
        // Coge impulso y embiste.
        await _anima(130, (k) {
          en(-.09 / d * k);
          yo..gordo = 1 + .08 * k..alto = 1 - .1 * k;
        });
        var polvo = 0.0;
        await _anima((120 + 45 * d).round(), (k) {
          en(k * k);
          yo..gordo = 1 - .06 * k..alto = 1 + .05 * k;
          _temblor = max(_temblor, .22);
          if (k * k * d >= polvo) {
            polvo += .5;
            _salpica(yo.x, yo.y + .38, _polvo, 4, 1.1, vida: .35);
          }
        });
        _suena('empuje');
        await aterriza(.5);
      case Ficha.dama:
        // Una pirueta con destellos.
        var brillo = 0.0;
        await _anima((230 + 35 * d).round(), (k) {
          final e = Curves.easeInOut.transform(k);
          en(e);
          yo..gordo = k >= 1 ? 1 : cos(e * 4 * pi)..salto = sin(k * pi) * .26;
          if (k >= brillo) {
            brillo += .14;
            _salpica(yo.x, yo.y, const [oro, Colors.white], 3, .9, lado: 1 / 14, vida: .5);
          }
        });
        _suena('paso');
      case Ficha.rey:
        // Dos pasos, sin prisa.
        for (final n in [0, 1]) {
          await _anima(170, (k) {
            en((n + Curves.easeInOut.transform(k)) / 2);
            yo..ladeo = (n == 0 ? -.13 : .13) * sin(k * pi)..salto = sin(k * pi) * .08;
          });
          _suena('paso');
          _salpica(yo.x, yo.y + .38, _polvo, 3, .7, vida: .3);
        }
    }
    yo..x = hasta < 1 ? x0 + dx : _x(b)..y = y0 + dy..salto = 0..ladeo = 0..gordo = 1..alto = 1;
    if (hasta == 1 && esForzudo(yo.pieza)) {
      _suena('empuje', true);
      await aterriza(.5);
      yo..gordo = 1..alto = 1;
    }
  }

  /// A cuchillo: cada pieza llega con su paso y apuñala a su manera. Hacia dónde va cada tajo, respecto a la víctima.
  static const _punaladas = [
    [.5, -.5], // Peón: dos pinchazos rápidos.
    [1.57], // Caballo: cae encima y clava hacia abajo.
    [.9], // Alfil: un corte al vuelo.
    [0.0], // Torre: una sola embestida.
    [.8, -.8, 0.0], // Dama: tres tajos girando.
    [-.3], // Rey: uno, sin prisa.
  ];
  Future<void> _apunala(_Actor yo, int a, int b, int c) async {
    final f = fichaDe(c), dx = _dx(a, b), dy = _y(b) - _y(a), d = max(dx.abs(), dy.abs());
    _fuera = (a, b);
    await _camina(yo, a, b, hasta: max(.3, 1 - (f == Ficha.caballo ? .3 : .62) / d));
    // El mundo redondo puede llevar a la víctima por fuera del tablero.
    final x0 = yo.x, y0 = yo.y, x1 = _x(a) + dx, y1 = _y(b), rumbo = atan2(y1 - y0, x1 - x0), ms = const [95, 190, 130, 190, 90, 260][f.index], fuerte = esForzudo(c) || f == Ficha.torre;
    yo.manos = false;
    for (final (n, giro) in _punaladas[f.index].indexed) {
      final hacia = f == Ficha.caballo ? pi / 2 : rumbo + giro;
      if (f == Ficha.caballo) await _anima(110, (k) => yo..salto = .5 * k..ladeo = .3 * k);
      if (f == Ficha.rey) await _anima(140, (k) => yo.ladeo = -.2 * k);
      _suena('tajo', fuerte);
      // La estela del tajo dura un poco más que el golpe.
      unawaited(_anima(ms + 130, (k) => k >= 1 ? _tajos.remove(n) : _tajos[n] = (x1, y1, hacia, (fuerte ? 1.25 : 1) * (esLeyenda(c) ? 1.5 : 1), k)));
      await _anima(ms, (k) {
        final e = Curves.easeOutCubic.transform(k);
        yo..x = x0 + (x1 - x0) * .4 * sin(k * pi)..y = y0 + (y1 - y0) * .4 * sin(k * pi)..ladeo = .22 * (dx == 0 ? 1 : dx.sign) * sin(k * pi);
        if (f == Ficha.caballo) yo.salto = .5 * (1 - e);
        if (f == Ficha.dama) yo.gordo = k >= 1 ? 1 : cos(k * 2 * pi);
      });
      _temblor = max(_temblor, fuerte ? .5 : .2 + n * .08);
      final h = giro + rumbo;
      for (var n = 0; n < 9; n++) {
        final v = 2 + _z.nextDouble() * 3, g = h + (_z.nextDouble() - .5) * 1.1;
        _chispas.add(_Chispa(x1, y1, cos(g) * v, sin(g) * v - .6, .22 + _z.nextDouble() * .15, 1 / 13, const [Colors.white, oro, cian][_z.nextInt(3)]));
      }
    }
    _suena('clava', true);
    // Un instante parado: el golpe se siente más.
    await espera(fuerte ? 80 : 50);
    yo..manos = true..x = x0..y = y0..ladeo = 0..salto = 0;
  }

  /// Quien ha apuñalado sin acabar con nadie vuelve a su casilla.
  Future<void> _vuelve() async {
    final a = _fuera!.$1, yo = _actores[a];
    _fuera = null;
    if (yo == null) return;
    final x0 = yo.x, y0 = yo.y;
    await _anima(190, (k) => yo..x = x0 + (_x(a) - x0) * k..y = y0 + (_y(a) - y0) * k..salto = sin(k * pi) * .3);
  }

  /// El cuchillo vuela dando vueltas: para quien ataca sin moverse y para los barriles.
  Future<void> _lanza(_Actor? yo, int a, int b) async {
    final x0 = _x(a), y0 = _y(a), dx = _dx(a, b), dy = _y(b) - y0, d = max(dx.abs(), dy.abs());
    await _anima(130, (k) => yo?..ladeo = -.25 * k * (dx == 0 ? 1 : dx.sign)..escala = 1 + .1 * k);
    _suena('tajo');
    yo?..manos = false..ladeo = .2 * dx.sign;
    await _anima((60 * d).round() + 90, (k) => _navaja = k >= 1 ? null : (x0 + dx * k, y0 + dy * k, k * d * 7));
    _suena('clava', true);
    yo?..manos = true..ladeo = 0..escala = 1;
  }

  /// Un ataque con arma. Cada una suena, vuela y golpea distinto.
  Future<void> _tira(_Actor? yo, int a, int b, int c) async {
    final x0 = _x(a), y0 = _y(a), dx = _dx(a, b), dy = _y(b) - y0, x1 = x0 + dx, y1 = y0 + dy, d = max(dx.abs(), dy.abs()), ux = dx / d, uy = dy / d, arma = armaDe(c);
    // Apunta y dispara. El retroceso la echa hacia atrás.
    if (arma == Arma.rifle) _suena('tope');
    await _anima(arma == Arma.rifle ? 300 : 130, (k) {
      yo?..escala = 1 + .12 * sin(k * pi / 2)..x = x0 - ux * .06 * k..y = y0 - uy * .06 * k;
      if (arma == Arma.rifle) _mira = k >= 1 ? null : (x0, y0, x1, y1, k);
    });
    Future<void> retrocede(double f) => _anima(170, (k) => yo?..x = x0 - ux * f * sin(k * pi)..y = y0 - uy * f * sin(k * pi)..ladeo = -.25 * ux.sign * sin(k * pi)..escala = 1);
    void fogon(int n, double fuerza) {
      _fogonazo = 1;
      _temblor = max(_temblor, .35);
      final coz = arma == Arma.escopeta || arma == Arma.bazuca ? .3 : arma == Arma.rifle ? .22 : .1;
      _cozX = -ux * coz;
      _cozY = -uy * coz;
      _vaina(x0, y0, ux, uy);
      _salpica(x0 + ux * .5, y0 + uy * .5, const [oro, Colors.white, Color(0xFFFF1F4F)], n, fuerza, vida: .25);
    }

    Future<void> bala(int ms, double calibre) => _anima(ms, (k) => _balas = k >= 1 ? [] : [(x0 + dx * k, y0 + dy * k, ux * calibre, uy * calibre)]);
    switch (arma) {
      case Arma.escopeta:
        _suena('escopetazo', true);
        fogon(26, 4);
        final lejos = max(1.5, d + .5);
        await Future.wait([
          _anima((110 + 40 * lejos).round(), (k) => _balas = k >= 1 ? [] : [for (var n = -3; n < 4; n++) (x0 + (ux - uy * n * .24 / lejos * 1.5) * k * lejos, y0 + (uy + ux * n * .24 / lejos * 1.5) * k * lejos, ux * .9, uy * .9)]),
          retrocede(.34),
        ]);
      case Arma.rifle:
        _suena('disparo', true);
        fogon(14, 3);
        unawaited(_anima(260, (k) => _haz = k >= 1 ? null : (x0, y0, x1, y1, .32 * (1 - k))));
        await Future.wait([bala((22 * d).round() + 30, 1.6), retrocede(.3)]);
      case Arma.bazuca:
        _suena('silba', true);
        fogon(18, 2.4);
        var humo = 0.0;
        await Future.wait([
          _anima((110 * d).round() + 110, (k) {
            final e = k * k;
            _vuela = k >= 1 ? null : (Arma.bazuca, x0 + dx * e, y0 + dy * e, atan2(dy, dx));
            if (e * d >= humo) {
              humo += .22;
              _salpica(x0 + dx * e, y0 + dy * e, const [Color(0xFF9888B8), Colors.white, Color(0xFFFF1F4F)], 4, .7, lado: 1 / 9, vida: .5);
            }
          }),
          retrocede(.34),
        ]);
      case Arma.bumeran:
        _suena('silba');
        void en(double k) => _vuela = (Arma.bumeran, x0 + dx * k - uy * .5 * sin(k * pi), y0 + dy * k + ux * .5 * sin(k * pi), k * 14);
        yo?.pieza = conArma(c, null);
        await _anima(230, en);
        unawaited(_anima(260, (k) => k >= 1 ? _vuela = null : en(1 - k)));
        yo?.escala = 1;
      case Arma.metralleta:
        for (var n = 0; n < 5; n++) {
          _suena('disparo', n == 4);
          fogon(6, 2);
          await Future.wait([bala(55, .7), _anima(55, (k) => yo?..x = x0 - ux * .14 * sin(k * pi)..y = y0 - uy * .14 * sin(k * pi)..escala = 1)]);
        }
      case Arma.lanzallamas:
        _suena('llamas', true);
        _temblor = max(_temblor, .3);
        await _anima(520, (k) {
          _fogonazo = max(_fogonazo, .35);
          for (var n = 0; n < 6; n++) {
            final t = _z.nextDouble() * min(1, k * 2.2) * 3, w = (_z.nextDouble() - .5) * (.15 + t * .22);
            _chispas.add(_Chispa(x0 + ux * (.4 + t) - uy * w, y0 + uy * (.4 + t) + ux * w, (_z.nextDouble() - .5) * 1.2, -1.5 - _z.nextDouble(), .35 + _z.nextDouble() * .2, 1 / 8 + t * .06, const [oro, Color(0xFFFF1F4F), sangre, Colors.white][_z.nextInt(4)]));
          }
          yo?..escala = 1..x = x0 + (_z.nextDouble() - .5) * .05;
        });
        yo?.x = x0;
      case Arma.pistola || Arma.cesta || null:
        _suena('disparo', true);
        fogon(10, 2.4);
        await Future.wait([bala((55 * d).round() + 40, 1.1), retrocede(.22)]);
    }
    if (arma != null && arma != Arma.bumeran && !conservaArma) yo?.pieza = conArma(yo.pieza, null);
  }

  void _revienta(double x, double y) {
    if (y < 0 || y > alto - 1) return;
    _suena('bum', true);
    _fogonazo = 1.2;
    _temblor = 1;
    susto = 1;
    final i = y.round() * ancho + x.round();
    _marcas[i] = (_marcas[i] ?? 0) | 3;
    _salpica(x, y, const [oro, sangre, violeta, Colors.white], 36, 4.5, lado: 1 / 8, vida: .7);
  }

  /// Una carta de guerra entra en escena. `a` es de dónde viene, si importa.
  Future<void> _despliega(Ataque q, int b, int a, int z) async {
    final x = _x(z), y = _y(z);
    letrero(x, y, '¡${q.nombre.toUpperCase()}!', oro);
    vitores[b] = 1;
    switch (q) {
      // Lo que mata solo se marca: ya caerá.
      case Ataque.aereo || Ataque.dron || Ataque.tanque:
        _suena('peligro', true);
        _bombas.add(q.index * 128 + z * 2 + b);
        await espera(420);
      case Ataque.gas:
        _suena('silba', true);
        for (var n = 0; n < 3; n++) {
          _salpica(x, y, const [cian, gris, hueso], 30, 2.6, lado: 1 / 5, vida: .8);
          await espera(110);
        }
        _nubes.addAll([for (var i = 0; i < ancho * alto; i++) if ((i % ancho - x).abs() < 1.5 && (i ~/ ancho - y).abs() < 1.5) i]);
      case Ataque.mina:
        _suena('clava', true);
        _minas[z] = b;
        _salpica(x, y + .3, const [hueso, gris], 14, 1.8, vida: .4);
        await espera(260);
      case Ataque.muro:
        _suena('martillo', true);
        await espera(120);
    }
  }

  /// Llega lo que se marcó. El tanque sube desde `a` hasta `z`; los demás caen en `z`.
  Future<void> _caeAtaque(Ataque q, int a, int z) async {
    final x = _x(z), y = _y(z), y0 = _y(a), sube = y0 >= y ? -1.0 : 1.0;
    letrero(x, y, q == Ataque.aereo ? '¡BOMBAS FUERA!' : '¡${q.nombre.toUpperCase()}!', oro);
    switch (q) {
      case Ataque.dron:
        // Entra zumbando por una esquina, se planta encima y se deja caer.
        _suena('rodillo');
        final desde = x < ancho / 2 ? ancho + 1.0 : -2.0;
        await _anima(620, (k) {
          final t = Curves.easeOutCubic.transform(k);
          _maquinas = [(q.dibujo, desde + (x - desde) * t, -1.5 + (y + .5) * t + .1 * sin(k * 40), .25 * (1 - t) * (desde > x ? -1 : 1), 1)];
        });
        await _anima(150, (k) => _maquinas = k >= 1 ? [] : [(q.dibujo, x, y - 1 + k * k, 0, 1)]);
        _revienta(x, y);
      case Ataque.tanque:
        _suena('tren', true);
        final largo = (y - y0).abs() + 1.4;
        await _anima((260 + 130 * largo).round(), (k) {
          final v = y0 - sube * 1.4 + (y - y0 + sube * 1.4) * k;
          _temblor = max(_temblor, .25);
          _maquinas = k >= 1 ? [] : [(q.dibujo, x + (sin(k * 60) * .02), v, sube < 0 ? 0 : pi, 1.1)];
          _salpica(x, v - sube * .5, const [gris, violeta], 2, .8, vida: .3);
        });
        _suena('empuje', true);
        _temblor = 1;
      case _:
        // El avión cruza y suelta las tres seguidas.
        _suena('silba', true);
        var cae = 0;
        await _anima(760, (k) {
          final v = y + 5 - 10 * k;
          _maquinas = k >= 1 ? [] : [('guerra_aereo', x, v, 0, 1.7), for (var n = cae; n < 3; n++) if (v < y + 2.2 - n) ('guerra_bomba', x, y + 1 - n, pi, .5)];
          while (cae < 3 && v < y + .4 - cae) {
            _revienta(x, y + 1 - cae++);
          }
        });
    }
  }

  /// Parpadea entre su tamaño de antes y el nuevo, como en las recreativas.
  Future<void> _cambia(_Actor? yo, int c) async {
    if (yo == null) return;
    final antes = yo.pieza;
    await _anima(520, (k) {
      final si = (k * 9).floor().isOdd || k > .85;
      yo..pieza = si ? c : antes..golpe = (k * 9).floor().isOdd ? .7 : 0..escala = 1 + .16 * sin(k * pi);
    });
    yo..pieza = c..golpe = 0..escala = 1;
  }

  /// Representa una jugada entera y deja la escena igual que `fin`.
  /// Lo que se lleva sumado, para enseñarlo fuera del tablero.
  final cuenta = ValueNotifier<Golpe?>(null);

  void _suma(int n, int bando) {
    final c = cuenta.value, van = (c?.van ?? 0) + 1;
    cuenta.value = (total: (c?.total ?? 0) + n, suma: n, van: van, bando: bando, nombre: null);
    _suena('suma${min(8, van)}');
  }

  /// El total se queda un momento a la vista, sin parar el juego.
  void _cierraCuenta(int? record) {
    final c = cuenta.value;
    if (c == null) return;
    final x = cuenta.value = (total: c.total, suma: c.suma, van: c.van, bando: c.bando, nombre: record != null && c.total > record ? '¡Tu récord!' : nombreGolpe(c.total));
    _suena('premio8');
    unawaited(espera(1500).then((_) => !_muerta && cuenta.value == x ? cuenta.value = null : null));
  }

  /// Con `deja`, no coloca a nadie al acabar: falta la segunda mitad.
  /// `record`: lo más que se ha sumado nunca, si este golpe puede superarlo.
  Future<void> representa(List<Evento> ev, Arena fin, int bando, {int? record, bool deja = false}) async {
    cuenta.value = null;
    final cuentan = cuentaGolpe(ev, bando, fin.ganador).length > 1;
    if (_de != bando) _de = bando;
    // Lo que no es andar o apuñalar se hace desde casa. Y en el mundo redondo, el camino puede ir por fuera.
    if (_traida case final a when a >= 0) {
      final e = ev.where((e) => e.$1 == Suceso.dispara || e.$1 == Suceso.mueve || e.$1 == Suceso.poder || e.$1 == Suceso.enjaula).firstOrNull;
      final anda = !redondo && e != null && e.$2 == a && (e.$1 == Suceso.mueve || e.$1 == Suceso.dispara && armaDe(e.$4) == null && _actores[e.$3]?.pieza != barril);
      if (!anda) {
        _traida = -1;
        _actores[a]?..x = _x(a)..y = _y(a);
      }
    }
    final ultima = ev.lastIndexWhere((e) => e.$1 == Suceso.muere);
    final hayBaja = ultima >= 0;
    if (!hayBaja) _racha = 0;
    final muertas = ev.where((e) => e.$1 == Suceso.muere).length, decisiva = fin.ganador != null && hayBaja && !ev.any((e) => e.$1 == Suceso.gracia), golpeFinal = !decisiva ? -1 : ev.lastIndexWhere((e) => e.$1 == Suceso.dispara);
    _agresor = 0;
    for (final (n, (s, a, b, c)) in ev.indexed) {
      if (_muerta) return;
      // Lo primero tras la puñalada es ver qué le pasa a la víctima; después, quien no se queda allí vuelve.
      if (_fuera case (final de, final hasta) when n > 0 && ev[n - 1].$1 != Suceso.dispara && !ev.skip(n).any((e) => e.$1 == Suceso.mueve && e.$2 == de && e.$3 == hasta)) await _vuelve();
      final yo = _actores[a];
      if (cuentan) {
        if (puntosDe((s, a, b, c), bando) case final n when n > 0) _suma(n, bando);
      }
      switch (s) {
        case Suceso.dispara:
          final f = fichaDe(c);
          _agresor = c;
          final dx = _dx(a, b), dy = _y(b) - _y(a), lejos = sqrt(dx * dx + dy * dy);
          _rumbo = lejos == 0 ? (1, 0) : (dx / lejos, dy / lejos);
          if (n == golpeFinal) await _enfoca(_x(b), _y(b));
          if (yo != null && n + 1 < ev.length && ev[n + 1].$1 == Suceso.rueda) {
            // La patada: coge impulso hacia atrás y le da.
            final x0 = yo.x, y0 = yo.y, dx = _dx(a, b), dy = _y(b) - _y(a);
            await _anima(200, (k) {
              final t = k < .5 ? -.22 * sin(k * pi) : .5 * sin((k - .5) * pi);
              yo..x = x0 + dx * t..y = y0 + dy * t..ladeo = dx * t * .5;
            });
            _suena('empuje', true);
            _temblor = max(_temblor, .4);
            letrero(_x(b), _y(b), '¡PATADA!', oro);
            unawaited(_anima(160, (k) => yo..x = x0 + dx * .5 * (1 - k)..y = y0 + dy * .5 * (1 - k)..ladeo = dx * .25 * (1 - k)));
          } else if (armaDe(c) != null) {
            await _tira(yo, a, b, c);
          } else if (yo == null || _actores[b]?.pieza == barril || f == Ficha.alfil && fin.tiene(bando, Cartucho.mira) || f == Ficha.torre && fin.tiene(bando, Cartucho.canon)) {
            await _lanza(yo, a, b);
          } else {
            await _apunala(yo, a, b, c);
          }
        case Suceso.muere:
          final v = _actores.remove(a);
          _racha++;
          _suena('baja', true);
          _temblor = max(_temblor, .6);
          vitores[1 - bandoDe(c)] = min(1.6, vitores[1 - bandoDe(c)] + .8);
          _salpica(_x(a), _y(a), [bandos[bandoDe(c)]['l']!, gris, noche], 34, 3.6, lado: 1 / 10, vida: .8);
          if (_racha >= 2) {
            letrero(_x(a), _y(a), '¡x$_racha!', oro);
            _salpica(_x(a), _y(a), const [oro, Color(0xFFFF1F4F), sangre], 8 * min(_racha, 5), 3, vida: .6);
          }
          if (v != null) _actores[-1] = v;
          final aire = ev.take(n).any((e) => e.$1 == Suceso.explota), decide = decisiva && n == ultima;
          if (decide) {
            await _enfoca(_x(a), _y(a));
            _temblor = 1;
          }
          if (aire || _agresor != 0 && (fichaDe(_agresor) == Ficha.torre || esForzudo(_agresor))) _marcas[a] = (_marcas[a] ?? 0) | 1;
          if (v != null) await (decide && fin.grande && fichaDe(c) == Ficha.rey ? _caeRey(v) : _remata(v, aire));
          _actores.remove(-1);
          if (decide) await _suelta();
          if (nombra(c) case final t when t.isNotEmpty) letrero(_x(a), _y(a) + .3, 'Adiós, $t', cian);
        case Suceso.mueve:
          if (yo == null) break;
          _actores.remove(a);
          _actores[b] = yo;
          if (_fuera == (a, b)) {
            // Ya está encima: solo queda ocupar la casilla.
            final x0 = yo.x, y0 = yo.y, x1 = _x(a) + _dx(a, b);
            await _anima(130, (k) => yo..x = x0 + (x1 - x0) * k..y = y0 + (_y(b) - y0) * k..salto = sin(k * pi) * .15);
            _fuera = null;
            yo..x = _x(b)..salto = 0;
            _suena(esForzudo(yo.pieza) ? 'empuje' : 'paso', true);
          } else {
            await _camina(yo, a, b);
          }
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
          susto = 1;
          for (var i = 0; i < ancho * alto; i++) {
            if ((i % ancho - a % ancho).abs() < 2 && (i ~/ ancho - a ~/ ancho).abs() < 2) _marcas[i] = (_marcas[i] ?? 0) | (i == a ? 3 : 2);
          }
          _salpica(_x(a), _y(a), const [oro, Color(0xFFFF1F4F), sangre, Color(0xFF6F6390), Colors.white], 60, 5.5, lado: 1 / 7, vida: .8);
          await espera(150);
        case Suceso.poder:
          final f = fichaDe(c), que = nombrePoder(c), quien = nombra(c);
          _suena('poder', true);
          await _anima(almaDe(c) == null ? 620 : 900, (k) => _corte = k >= 1 ? null : (c, quien.isEmpty ? f.nombre : quien, que, k));
          // El alma se gasta con el poder.
          yo?.pieza = conAlma(c, null);
        case Suceso.lanza:
          _suena('paso');
          final x0 = _x(a), y0 = _y(a), x1 = _x(b), y1 = _y(b);
          await _anima(380, (k) => _lanzado = k >= 1 ? null : (x0 + (x1 - x0) * k, y0 + (y1 - y0) * k - sin(k * pi) * 1.3, k));
        case Suceso.rayo:
          final cielo = _actores[b]?.pieza == c;
          _suena('rayo', true);
          _temblor = 1;
          _fogonazo = 1.2;
          unawaited(_anima(420, (k) => _haz = k >= 1 ? null : (_x(a), cielo ? -1.6 : _y(a), _x(b), _y(b), 1 - k)));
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
                _suena('baja', true);
                _salpica(_x(i), _y(i), [bandos[bandoDe(v.pieza)]['l']!, gris, noche], 26, 5, lado: 1 / 9);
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
            _cosas.remove(i);
          }
        case Suceso.llega:
          final n2 = _actores[a] = _Actor(c, _x(a), _y(a));
          await _anima(230, (k) => n2..salto = (1 - k * k) * 3..alfa = min(1, k * 3));
          _suena('paso', true);
          _temblor = max(_temblor, .25);
          _salpica(_x(a), _y(a) + .3, const [hueso, gris], 12, 1.8, vida: .4);
          if (!_forjada) _dice(a, _alLlegar, .5);
          _forjada = false;
        case Suceso.asciende:
          _suena('premio8');
          yo?.pieza = c;
          letrero(_x(a), _y(a), '¡DAMA!', oro);
          _salpica(_x(a), _y(a), const [oro, Colors.white], 22, 3, vida: .7);
          await _anima(260, (k) => yo?.escala = 1 + .4 * sin(k * pi));
        case Suceso.alma:
          _suena('alma');
          final x0 = _x(b), y0 = _y(b), x1 = yo?.x ?? _x(a), y1 = yo?.y ?? _y(a);
          await _anima(300, (k) => _alma = k >= 1 ? null : (x0, y0, x1, y1, k));
          yo?.pieza = c;
          _salpica(x1, y1 - .2, const [cian, Colors.white, oro], 16, 1.8, vida: .5);
          unawaited(_anima(220, (k) => yo?.escala = 1 + .25 * sin(k * pi)));
        case Suceso.forja:
          final x = Receta.values[c];
          _forjada = x.crea != null;
          for (var n = 0; n < 3; n++) {
            _suena('yunque', n == 2);
            _temblor = max(_temblor, .2 + n * .15);
            _salpica(_x(a), _y(a) + .2, const [oro, Colors.white, cian], 10 + n * 8, 2.6, lado: 1 / 14, vida: .4);
            await espera(n == 2 ? 60 : 130);
          }
          letrero(_x(a), _y(a), x.crea == null ? '¡BOMBARDEO!' : '¡FORJADO!', oro);
        case Suceso.racha:
          _suena('publico');
          vitores[bando] = 1.6;
          letrero((ancho - 1) / 2, (alto - 1) / 2, '¡RACHA DE $c!', oro);
          await espera(260);
        case Suceso.medianoche:
          _suena('campana', true);
          _temblor = .8;
          susto = 1;
          letrero((ancho - 1) / 2, (alto - 1) / 2, '¡MEDIANOCHE!', sangre);
          await espera(700);
        case Suceso.gracia:
          // Sin salida: la banda entera salta de alegría y alguien pone el punto final.
          final v = _actores[a], x = _x(a), y = _y(a);
          letrero(x, y - .2, '¡SIN SALIDA!', oro);
          vitores[1 - bandoDe(c)] = 1.6;
          await _enfoca(x, y);
          for (final (n, g) in const [0.0, 2.1, -2.1].indexed) {
            _suena('tajo', true);
            unawaited(_anima(230, (k) => k >= 1 ? _tajos.remove(20 + n) : _tajos[20 + n] = (x, y, g, 1.3, k)));
            await espera(90);
          }
          _suena('baja', true);
          _agresor = codigo(1 - bandoDe(c), Ficha.values[_z.nextInt(6)]);
          if (v != null) await _remata(v, false);
          _actores.remove(a);
          await _suelta();
        case Suceso.herida:
          // Pierde vida sin caer. Sin nadie que le dé, es que cae el techo.
          final cuanto = c > 0 && c < 16 ? c : 1;
          _suena(b < 0 ? 'derrumbe' : 'baja', true);
          _temblor = b < 0 ? 1 : .7;
          letrero(_x(a), _y(a), '−$cuanto', sangre);
          _salpica(_x(a), _y(a) - (b < 0 ? 1 : 0), b < 0 ? const [gris, Color(0xFF6F6390), hueso] : const [sangre, hueso, Color(0xFFA00038)], 26, 3, lado: 1 / 9, vida: .6);
          await _anima(320, (k) => yo?..golpe = (k * 6).floor().isEven && k < 1 ? .8 : 0..ladeo = .12 * sin(k * pi * 4) * (1 - k));
        case Suceso.otraVez:
          letrero((ancho - 1) / 2, (alto - 1) / 2, '¡OTRA VEZ!', cian);
          _suena('moneda8');
          await espera(200);
        case Suceso.crece:
          if (_cosas.remove(a) != null) {
            _suena('bocado');
            _salpica(_x(a), _y(a) + .2, const [oro, Color(0xFF9888B8), Colors.white], 14, 1.8, vida: .4);
            await _anima(380, (k) => yo?..alto = 1 - .1 * sin(k * pi * 3).abs()..gordo = 1 + .1 * sin(k * pi * 3).abs());
            yo?..alto = 1..gordo = 1;
          }
          final leyenda = esLeyenda(c) && yo != null && !esLeyenda(yo.pieza);
          _suena(leyenda ? 'gordo' : 'crece', true);
          if (leyenda) {
            vitores[bandoDe(c)] = 1.6;
            unawaited(_anima(620, (k) => _haz = k >= 1 ? null : (yo.x, -1.6, yo.x, yo.y, 1 - k)));
            _salpica(yo.x, yo.y, const [oro, Colors.white, Color(0xFFFFEBCF)], 50, 4.5, lado: 1 / 9, vida: 1);
          }
          letrero(_x(a), _y(a), leyenda ? '¡LEYENDA!' : (yo != null && esForzudo(yo.pieza) ? '¡CHALECO!' : '¡FORZUDO!'), oro);
          await _cambia(yo, c);
          _temblor = max(_temblor, .5);
          _salpica(_x(a), _y(a) + .3, const [oro, Colors.white, hueso], 18, 2.4, vida: .5);
        case Suceso.encoge:
          _suena('encoge');
          letrero(_x(a), _y(a), yo != null && tipoDe(yo.pieza) != tipoDe(c) ? '¡ENCOGE!' : '¡AGUANTA!', cian);
          _salpica(_x(a), _y(a), const [Colors.white, cian], 14, 2.4, vida: .4);
          await _cambia(yo, c);
        case Suceso.empuja:
          // Un solo golpe los aparta a todos.
          if (n > 0 && ev[n - 1].$1 == Suceso.empuja) break;
          final l = [for (final e in ev.skip(n).takeWhile((e) => e.$1 == Suceso.empuja)) if (_actores.remove(e.$2) case final v?) (v, e.$2, e.$3)];
          for (final (v, _, b) in l) {
            _actores[b] = v;
          }
          _suena('empuje', true);
          _temblor = max(_temblor, .5);
          await _anima(240, (k) {
            final e = Curves.easeOutCubic.transform(k);
            for (final (v, a, b) in l) {
              final dx = _dx(a, b);
              v..x = _x(a) + dx * e..y = _y(a) + (_y(b) - _y(a)) * e..salto = sin(k * pi) * .18..ladeo = .5 * (dx == 0 ? 1 : dx.sign) * sin(k * pi);
            }
          });
          for (final (v, _, b) in l) {
            v..x = _x(b)..y = _y(b)..ladeo = 0..salto = 0;
            _salpica(_x(b), _y(b) + .35, _polvo, 8, 1.2, vida: .35);
          }
        case Suceso.rueda:
          if (yo == null) break;
          _actores.remove(a);
          _actores[b] = yo;
          final dx = _dx(a, b), dy = _y(b) - _y(a), pasos = max(dx.abs(), dy.abs());
          await _anima((110 + 80 * pasos).round(), (k) => yo..x = _x(a) + dx * k..y = _y(a) + dy * k..ladeo = (dx == 0 ? 1 : dx.sign) * k * pasos * pi);
          yo..x = _x(b)..y = _y(b)..ladeo = 0;
          if (c == 0) {
            // Se cuela por un agujero.
            _suena('derrumbe');
            await _anima(260, (k) => yo..escala = 1 - k..alfa = 1 - k);
            _actores.remove(b);
          } else {
            _suena('madera', true);
          }
        case Suceso.choca:
          // Sale despedido, da con quien tiene detrás y vuelve a su sitio.
          final dx = _dx(a, b), dy = _y(b) - _y(a), x0 = _x(a), y0 = _y(a);
          _suena('empuje', true);
          _temblor = max(_temblor, .6);
          letrero(_x(b), _y(b), '¡CARAMBOLA!', oro);
          await _anima(190, (k) => yo?..x = x0 + dx * .45 * sin(k * pi)..y = y0 + dy * .45 * sin(k * pi));
        case Suceso.arde:
          _fuegos[a] = Arena.llamas;
          _suena('silba');
        case Suceso.rebota:
          // La bala sale rebotada del primero hacia el siguiente.
          final x0 = _x(a), y0 = _y(a), dx = _dx(a, b), dy = _y(b) - y0;
          _suena('clinc');
          letrero(x0, y0, '¡REBOTE!', oro);
          await _anima(150, (k) => _balas = k >= 1 ? [] : [(x0 + dx * k, y0 + dy * k, dx, dy)]);
        case Suceso.quema:
          _suena('tajo');
          _temblor = max(_temblor, .3);
          letrero(_x(a), _y(a), '¡QUEMA!', const Color(0xFFFF1F4F));
          _salpica(_x(a), _y(a), const [oro, Color(0xFFFF1F4F), sangre], 22, 2.8, vida: .5);
          await espera(120);
        case Suceso.armado:
          _cosas.remove(a);
          final arma = armaDe(c)!;
          _suena('palanca', true);
          _salpica(_x(a), _y(a), const [Color(0xFF9888B8), oro, Colors.white], 14, 2, vida: .4);
          letrero(_x(a), _y(a), '¡${arma.nombre.toUpperCase()}!', oro);
          await _anima(340, (k) => _vuela = k >= 1 ? null : (arma, _x(a), _y(a) - .9 * sin(k * pi / 2) + .5, 0));
          yo?.pieza = c;
          await _anima(130, (k) => yo?.escala = 1 + .2 * sin(k * pi));
        case Suceso.enjaula:
          // La cesta vuela boca abajo y le cae encima.
          final v = _actores[b], x0 = _x(a), y0 = _y(a), dx = _dx(a, b), dy = _y(b) - y0;
          _suena('silba');
          yo?..pieza = conArma(yo.pieza, null)..manos = false;
          await _anima(460, (k) => _cesta = k >= 1 ? null : (x0 + dx * k, y0 + dy * k - sin(k * pi) * 1.4, pi * (1 + 4 * (1 - k))));
          yo?.manos = true;
          v?.pieza = c;
          _suena('cesta', true);
          _temblor = max(_temblor, .35);
          _salpica(_x(b), _y(b) + .3, const [Color(0xFF9888B8), oro, Color(0xFF9888B8)], 16, 2, vida: .4);
          letrero(_x(b), _y(b), '¡A LA CESTA!', oro);
          await _anima(260, (k) => v?..alto = 1 - .3 * sin(k * pi * 2).abs() * (1 - k)..ladeo = .16 * sin(k * pi * 4) * (1 - k));
        case Suceso.ataque:
          await _despliega(Ataque.values[c & 15], c >> 4, a, b);
        case Suceso.bombardea:
          final q = Ataque.values[c >> 1];
          await _caeAtaque(q, a, b);
          _bombas.removeWhere((x) => x ~/ 128 == q.index && x % 2 == c % 2 && (q == Ataque.tanque ? (x ~/ 2 % 64 - b) % ancho == 0 : x ~/ 2 % 64 == b));
        case Suceso.mina:
          _minas.remove(a);
          letrero(_x(a), _y(a), '¡MINA!', oro);
          _revienta(_x(a), _y(a));
          await espera(140);
        case Suceso.blinda:
          _suena('clinc');
          letrero(_x(a), _y(a), '¡BLINDADO!', cian);
          _salpica(_x(a), _y(a), const [Colors.white, cian, oro], 12, 3, vida: .3);
        case Suceso.barrera:
          if (c == 0) {
            _actores.remove(a);
            _suena('madera', true);
            _temblor = max(_temblor, .5);
            letrero(_x(a), _y(a), '¡CRAC!', cian);
            _salpica(_x(a), _y(a), const [Color(0xFF9888B8), Color(0xFF9888B8), Color(0xFF5A5480), gris], 34, 3.4, lado: 1 / 8, vida: .7);
            await espera(120);
          } else {
            // Las dos salen del suelo a la vez.
            if (n > 0 && ev[n - 1].$1 == Suceso.barrera && ev[n - 1].$4 != 0) break;
            final l = [for (final e in ev.skip(n).takeWhile((e) => e.$1 == Suceso.barrera && e.$4 != 0)) _actores[e.$2] = _Actor(c, _x(e.$2), _y(e.$2))..alto = 0];
            _suena('madera', true);
            _temblor = max(_temblor, .4);
            for (final v in l) {
              _salpica(v.x, v.y + .35, const [hueso, gris, Color(0xFF9888B8)], 16, 2.2, vida: .5);
            }
            await _anima(360, (k) {
              for (final v in l) {
                v.alto = Curves.easeOutBack.transform(k);
              }
            });
            letrero((ancho - 1) / 2, (alto - 1) / 2, '¡BARRERAS!', cian);
          }
        case Suceso.anuncia:
          _viene = (a, Cosa.values[c]);
          _suena('paso');
        case Suceso.apunta:
          _apunta = a;
          _blanco = b;
          _suena('carga');
          letrero(_x(b), _y(b), '¡APUNTA!', oro);
        case Suceso.aparece:
          _viene = null;
          await _anima(420, (k) => _cosas[a] = (Cosa.values[c], 3.2 * (1 - Curves.bounceOut.transform(k))));
          _suena('moneda8');
          _salpica(_x(a), _y(a) + .3, const [hueso, oro], 8, 1.2, vida: .35);
        case Suceso.maquina:
          _cosas.remove(a);
          final gordo = c & 8 != 0, mala = Suerte.values[c & 7] == Suerte.calavera;
          _suena('palanca', true);
          _suena('rodillo');
          var paradas = 0;
          await _anima(gordo ? 1700 : 1350, (k) {
            _maquina = (c, k);
            while (paradas < 3 && Rodillos.parada(paradas, k)) {
              paradas++;
              _suena('tope', paradas == 3);
              _temblor = max(_temblor, .2);
            }
          });
          _suena(mala ? 'mala' : (gordo ? 'gordo' : 'premio8'), true);
          if (gordo) _salpica((ancho - 1) / 2, (alto - 1) / 2, const [oro, Colors.white, Color(0xFFFF1F4F)], 70, 6, lado: 1 / 8, vida: 1);
          if (!mala) vitores[c >> 9 & 1] = 1.4;
          await espera(gordo ? 1100 : 850);
          _maquina = null;
        case Suceso.peonza:
          // Todas cambian de sitio a la vez.
          if (n > 0 && ev[n - 1].$1 == Suceso.peonza) break;
          final l = [for (final e in ev.skip(n).takeWhile((e) => e.$1 == Suceso.peonza)) if (_actores[e.$2] case final v?) (v, e.$2, e.$3)];
          for (final (_, a, _) in l) {
            _actores.remove(a);
          }
          for (final (v, _, b) in l) {
            _actores[b] = v;
          }
          _suena('silba', true);
          await _anima(700, (k) {
            final e = Curves.easeInOut.transform(k);
            for (final (v, a, b) in l) {
              v..x = _x(a) + (_x(b) - _x(a)) * e..y = _y(a) + (_y(b) - _y(a)) * e..salto = sin(k * pi) * .8..gordo = k >= 1 ? 1 : cos(e * 6 * pi);
            }
          });
          _suena('paso', true);
          _temblor = .6;
      }
    }
    if (cuentan && !_muerta) {
      if (fin.ganador == bando) _suma(porRematar, bando);
      _cierraCuenta(record);
    }
    if (_fuera != null && !_muerta) await _vuelve();
    if (_cerca > 0 && !_muerta) await _suelta();
    if (decisiva && !deja && !_muerta) await _celebra(fin);
    // Quien sale de debajo de la cesta la manda por los aires.
    for (final MapEntry(key: i, value: v) in [..._actores.entries]) {
      if (_muerta || !atrapada(v.pieza) || i < 0 || atrapada(fin.tab[i]) || _nubes.contains(i)) continue;
      _suena('cesta');
      _salpica(v.x, v.y, const [Color(0xFF9888B8), oro, Color(0xFF9888B8)], 20, 3, vida: .5);
      letrero(v.x, v.y, '¡LIBRE!', cian);
    }
    prisa = 1;
    if (!_muerta && !deja) pon(fin);
    if (fin.via >= 0 && fin.faltan == 2) _suena('silbato');
  }

  @override
  void dispose() {
    _muerta = true;
    _latido?.cancel();
    _reloj.dispose();
    cuenta.dispose();
    super.dispose();
  }
}

class TableroPintor extends CustomPainter {
  TableroPintor(this.e, {this.sel, this.destinos = const {}, this.avisos = const {}, this.sudan = const {}, this.grietas = const {}, this.urgente = false, this.ultima, this.zona = const {}, this.lugar = 0, this.via = -1, this.faltan = 9, this.roba = false, this.alcance = const {}, this.cadenas = const {}, this.prevista, this.meta, this.flechas = const []}) : super(repaint: e);
  final Escena e;
  final int? sel;

  /// Casilla de destino y si allí te podrían disparar.
  final Map<int, bool> destinos;
  final Set<int> avisos, grietas, zona;

  /// A quien le caen gotas porque está a punto de pasarle algo.
  final Set<int> sudan;

  /// Hasta dónde llega el rival que se está mirando.
  final Set<int> alcance;

  /// Lo que desataría cada destino, y el que se está enseñando. Al arrastrar, se enseña el que hay bajo el dedo.
  final Map<int, Traca> cadenas;
  final int? prevista;
  Traca? get _cadena => cadenas[e._cogida != null && e._iman ? e._sobre : prevista];
  final bool urgente;

  /// Jugadas dibujadas encima: cuál, de qué color y qué pone donde acaban.
  final List<(Jugada, Color, String)> flechas;

  /// En una misión, adónde hay que ir.
  final Meta? meta;

  /// Enseña el alma de cada blanco.
  final bool roba;
  final Jugada? ultima;
  final int lugar, via, faltan;

  /// La cara de un forzudo cuenta su situación: miedo si la pueden comer, ganas de pelea si es la elegida y alegría si su bando celebra.
  Gesto gesto(int i) {
    final a = e._actores[i];
    if (a == null || !esPieza(a.pieza)) return Gesto.normal;
    if (sel == i) return Gesto.fiero;
    if (a.golpe > 0 || avisos.contains(i) || destinos.containsKey(i)) return Gesto.miedo;
    if (e.vitores[bandoDe(a.pieza)] > .2) return Gesto.feliz;
    return e._latido != null && (e._pulso + i * 7) % 19 == 0 ? Gesto.parpadeo : Gesto.normal;
  }

  /// Lo que hay entre el suelo y las piezas, para quien añada algo suyo al tablero.
  void bajo(Canvas c, double u) {}

  /// Un número o una letra, como los del tablero.
  void numero(Canvas c, String t, Offset en, double alto, Color k) => _letra(c, t, en, alto, k);

  /// Una flecha a píxeles de una casilla a otra. La del caballo dobla la esquina.
  void camino(Canvas c, double u, int de, int a, Color k, {bool corto = false}) {
    final p = u / 16, q = Paint()..isAntiAlias = false, w = e.ancho;
    final x0 = de % w + .5, y0 = de ~/ w + .5, x1 = a % w + .5, y1 = a ~/ w + .5, dx = (x1 - x0).abs(), dy = (y1 - y0).abs();
    final puntos = dx == 0 || dy == 0 || dx == dy ? [(x0, y0), (x1, y1)] : [(x0, y0), dy > dx ? (x0, y1) : (x1, y0), (x1, y1)];
    for (final (lado, color) in [(5, noche), (3, k)]) {
      for (var n = 0; n < puntos.length - 1; n++) {
        final (ax, ay) = puntos[n];
        final (bx, by) = puntos[n + 1];
        final pasos = (max((bx - ax).abs(), (by - ay).abs()) * 4).round();
        for (var t = n == 0 ? 2 : 0; t <= pasos - (corto && n == puntos.length - 2 ? 2 : 0); t++) {
          final x = (ax + (bx - ax) * t / pasos) * u, y = (ay + (by - ay) * t / pasos) * u;
          c.drawRect(Rect.fromCenter(center: Offset(x, y), width: lado * p, height: lado * p), q..color = color);
        }
      }
    }
  }

  @override
  void paint(Canvas c, Size z) {
    final Lugar(:losa1, :losa2, canto: tierra) = lugares[lugar];
    final u = z.width / e.ancho, q = Paint()..isAntiAlias = false, azar = Random((e._ahora * 60).round());
    c.save();
    if (e._temblor > 0) c.translate((azar.nextDouble() - .5) * e._temblor * u * .28, (azar.nextDouble() - .5) * e._temblor * u * .28);
    if (e._cozX != 0 || e._cozY != 0) c.translate(e._cozX * u, e._cozY * u);
    if (e._cerca > 0) {
      final (mx, my) = e._mirando;
      final o = Offset((mx + .5) * u, (my + .5) * u), k = 1 + .55 * e._cerca;
      c.clipRect((Offset.zero & z).inflate(u * .2));
      final en = Offset.lerp(o, z.center(Offset.zero), .65 * e._cerca)!;
      c.translate(en.dx, en.dy);
      c.scale(k);
      c.translate(-o.dx, -o.dy);
    }
    c.drawRect(Offset.zero & z, q..color = noche);
    // Un píxel de losa y uno de pieza: todo encaja en la misma rejilla.
    final p = u / 16, d = u / 24;
    void caja(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), q..color = k);
    for (var i = 0; i < e.ancho * e.alto; i++) {
      if (e._huecos.contains(i)) continue;
      final f = i ~/ e.ancho, k = i % e.ancho, cae = e._cayendo[i] ?? 0;
      c.save();
      c.translate(k * u + cae * u * .5, f * u + cae * u * 1.5 + cae * u * .5);
      c.scale(1 - cae);
      // El suelo es plano, para que manden las piezas: dos tonos y un píxel de luz en la esquina.
      final base = (f + k).isEven ? losa1 : losa2;
      caja(0, 0, u, u, base);
      if (f.isEven && k.isOdd || f.isOdd && k.isEven) caja(u / 20, u / 20, u / 20, u / 20, losa1);
      if (e._marcas[i] case final x?) _destrozo(caja, d, i, x, tierra);
      if (f == via) {
        // Las vías: se ponen rojas cuando el tren está al llegar.
        for (var n = 0; n < 4; n++) {
          caja((1 + n * 4) * p, 2 * p, 2 * p, 12 * p, const Color(0xFF5A5480));
        }
        final hierro = faltan <= 2 ? sangre : const Color(0xFF111930);
        caja(0, 4 * p, u, p, hierro);
        caja(0, 11 * p, u, p, hierro);
        if (faltan <= 2) caja(0, 0, u, u, sangre.withValues(alpha: .22));
      }
      if (ultima case (final a, final b) when a == i || b == i) {
        // De dónde a dónde fue la última jugada.
        caja(0, 0, u, u, noche.withValues(alpha: .2));
        for (final (h, v) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
          caja(h * 12 * p, v * 15 * p, 4 * p, p, noche);
          caja(h * 15 * p, v * 12 * p, p, 4 * p, noche);
        }
      }
      if (_cadena case final x? when x.onda.contains(i)) {
        // La onda: un tinte de fuego con el borde a trazos.
        caja(0, 0, u, u, const Color(0xFFFF1F4F).withValues(alpha: .5));
        for (var n = 0; n < 4; n++) {
          caja((1 + n * 4) * p, 0, 2 * p, p, oro);
          caja((1 + n * 4) * p, 15 * p, 2 * p, p, oro);
          caja(0, (1 + n * 4) * p, p, 2 * p, oro);
          caja(15 * p, (1 + n * 4) * p, p, 2 * p, oro);
        }
      }
      if (alcance.contains(i)) caja(2 * d, 2 * d, u - 4 * d, u - 4 * d, sangre.withValues(alpha: .4));
      if (e.redondo && (k == 0 || k == e.ancho - 1)) {
        // Por aquí se da la vuelta.
        for (var n = 0; n < 3; n++) {
          caja(k == 0 ? n * p : u - (n + 1) * p, (6 + n) * p, p, (4 - n) * p, violeta);
        }
      }
      if (zona.contains(i)) caja(0, 0, u, u, const Color(0xFF6F6390).withValues(alpha: .28));
      if (grietas.contains(i)) {
        if (urgente) caja(0, 0, u, u, sangre.withValues(alpha: .4));
        final g = urgente ? const Color(0xFFA00038) : tierra;
        for (final (x, y, w, h) in const [(7, 0, 1, 3), (6, 3, 1, 2), (7, 5, 2, 1), (9, 6, 1, 3), (8, 9, 1, 2), (9, 11, 1, 5), (10, 7, 3, 1), (13, 8, 3, 1), (3, 5, 3, 1), (0, 6, 3, 1), (5, 10, 3, 1), (3, 11, 2, 1), (2, 12, 1, 4)]) {
          caja(x * p, y * p, w * p, h * p, g);
        }
      }
      // El canto de la losa se ve cuando debajo no hay nada.
      final j = i + e.ancho;
      if (j >= e.ancho * e.alto || e._huecos.contains(j)) {
        caja(0, u, u, 3 * p, tierra);
        for (var n = 0; n < 3; n++) {
          caja((1 + n * 5) * p, u + p, 4 * p, p, losa2);
        }
      }
      c.restore();
    }
    for (final (x, y, g) in e._casquillos) {
      if (e._huecos.contains((y + .5).floor() * e.ancho + (x + .5).floor())) continue;
      c.save();
      c.translate((x + .5) * u, (y + .5) * u);
      c.rotate(g);
      caja(-2.4 * p, -1.2 * p, 4.8 * p, 2.4 * p, noche);
      caja(-1.9 * p, -.7 * p, 2.4 * p, 1.4 * p, sangre);
      caja(.5 * p, -.7 * p, 1.4 * p, 1.4 * p, oro);
      c.restore();
    }
    if (meta case final x?) {
      // Las esquinas laten y el dibujo queda debajo de quien se ponga encima.
      final k = e._pulso % 6 < 3 ? oro : const Color(0xFFFF1F4F);
      for (final i in x.donde) {
        final a = i % e.ancho * u, b = i ~/ e.ancho * u;
        caja(a, b, u, u, oro.withValues(alpha: .3));
        for (final (h, v) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
          caja(a + h * 11 * p, b + v * 14 * p, 5 * p, 2 * p, k);
          caja(a + h * 14 * p, b + v * 11 * p, 2 * p, 5 * p, k);
        }
        Estampas.pon(c, Estampas.de('mision_${x.que.name}'), Rect.fromLTWH(a + 4 * p, b + 4 * p, 8 * p, 8 * p));
      }
    }
    bajo(c, u);
    if (sel case final s?) {
      for (final r in [Rect.fromLTWH(s % e.ancho * u, s ~/ e.ancho * u, u, u)]) {
        c.drawRect(r, q..color = cian);
        c.drawRect(r.deflate(p), Paint()..color = noche..style = PaintingStyle.stroke..strokeWidth = 2 * p..isAntiAlias = false);
      }
    }
    // Una ! roja: si te pones ahí, te pueden dar.
    void aviso(double x, double y) {
      caja(x - p, y + .5 * p, 2 * p, 3 * p, sangre);
      caja(x - p, y + 4.2 * p, 2 * p, 1.3 * p, sangre);
    }

    void insignia(double x, double y) {
      caja(x, y, 6 * p, 8 * p, noche);
      caja(x + p, y + p, 4 * p, 6 * p, hueso);
      aviso(x + 3 * p, y + p);
    }

    for (final MapEntry(key: i, value: riesgo) in destinos.entries) {
      final x = i % e.ancho * u, y = i ~/ e.ancho * u;
      if (e._actores[i] == null) {
        // Si hay algo que recoger, se enciende la casilla entera.
        if (e._cosas.containsKey(i)) continue;
        caja(x + 4 * p, y + 4 * p, 8 * p, 8 * p, noche);
        caja(x + 5 * p, y + 5 * p, 6 * p, 6 * p, hueso);
        if (riesgo) aviso(x + 8 * p, y + 5 * p);
      }
    }
    for (final MapEntry(key: i, value: b) in e._minas.entries) {
      // Es del color de su bando y la luz parpadea.
      final x = i % e.ancho * u, y = i ~/ e.ancho * u;
      Estampas.pon(c, Estampas.de('guerra_mina', b), Rect.fromLTWH(x + 2 * p, y + 2 * p, 12 * p, 12 * p));
      if ((e._pulso + i) % 4 < 2) caja(x + 7 * p, y + 5.5 * p, 2 * p, 2 * p, Colors.white);
    }
    if (e._apunta >= 0 && e._actores.containsKey(e._apunta)) {
      // A quien ha elegido para su poder le arde la casilla.
      final x = e._apunta % e.ancho * u, y = e._apunta ~/ e.ancho * u;
      caja(x, y, u, u, oro.withValues(alpha: e._pulso.isEven ? .55 : .3));
      for (final (h, v) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        caja(x + h * 14 * p, y + v * 14 * p, 2 * p, 2 * p, sangre);
      }
      // Y a dónde apunta, lo mismo que con las bombas.
      final bx = e._blanco % e.ancho * u, by = e._blanco ~/ e.ancho * u, m = e._pulso.isEven ? p : 0.0;
      caja(bx, by, u, u, sangre.withValues(alpha: .3));
      for (final (h, v) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        caja(bx + m + h * (11 * p - 2 * m), by + m + v * (14 * p - 2 * m), 5 * p, 2 * p, sangre);
        caja(bx + m + h * (14 * p - 2 * m), by + m + v * (11 * p - 2 * m), 2 * p, 5 * p, sangre);
      }
    }
    if (e._viene case (final i, final que)?) {
      // La sombra de lo que viene, cada vez más cerca. Quien esté debajo se lo queda.
      final x = i % e.ancho * u, y = i ~/ e.ancho * u, m = e._pulso.isEven ? p : 0.0;
      for (final (h, v) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        caja(x + m + h * (11 * p - 2 * m), y + m + v * (14 * p - 2 * m), 5 * p, 2 * p, oro);
        caja(x + m + h * (14 * p - 2 * m), y + m + v * (11 * p - 2 * m), 2 * p, 5 * p, oro);
      }
      Estampas.pon(c, Estampas.de(que.name), Rect.fromCenter(center: Offset(x + u / 2, y + u / 2), width: u * .6, height: u * .6), Paint()..color = Colors.white.withValues(alpha: .6)..filterQuality = FilterQuality.none);
    }
    for (final marca in e._bombas) {
      // Lo rojo es donde va a caer algo, y las dianas laten hasta que cae. El tanque barre la columna entera.
      final q = Ataque.values[marca ~/ 128], i = marca ~/ 2 % 64;
      if (q == Ataque.tanque) caja(i % e.ancho * u, 0, u, e.alto * u, sangre.withValues(alpha: .3));
      for (final f in q == Ataque.aereo ? const [-1, 0, 1] : const [0]) {
        final x = i % e.ancho * u, y = (i ~/ e.ancho + f) * u, m = e._pulso.isEven ? p : 0.0;
        if (y < 0 || y >= z.height - 1) continue;
        caja(x, y, u, u, sangre.withValues(alpha: .3));
        for (final (h, v) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
          caja(x + m + h * (11 * p - 2 * m), y + m + v * (14 * p - 2 * m), 5 * p, 2 * p, sangre);
          caja(x + m + h * (14 * p - 2 * m), y + m + v * (11 * p - 2 * m), 2 * p, 5 * p, sangre);
        }
      }
    }
    for (final MapEntry(key: i, value: queda) in e._fuegos.entries) {
      _llamas(caja, p, i % e.ancho * u, i ~/ e.ancho * u, i, queda);
    }
    for (final MapEntry(key: i, value: (que, sube)) in e._cosas.entries) {
      final x = (i % e.ancho + .5) * u, y = (i ~/ e.ancho + .5) * u, flota = (e._pulso + i) % 6 < 3 ? 0 : d;
      // Lo que se recoge va sobre una ficha clara con borde: así no parece una pieza.
      final a = x - 7 * p, b = y - 7 * p, k = destinos[i];
      if (k != null) caja(a - p, b - p, u, u, hueso);
      caja(a + p, b, 12 * p, 14 * p, noche);
      caja(a, b + p, 14 * p, 12 * p, noche);
      caja(a + p, b + p, 12 * p, 12 * p, hueso);
      Estampas.pon(c, Estampas.de(que.name), Rect.fromCenter(center: Offset(x, y - sube * u - flota - (que.arma == null ? 0 : 3 * p)), width: u * .84, height: u * .84));
      if (k ?? false) insignia(a + 9 * p, b - p);
    }
    for (final (pieza, x, y, alfa) in e._estela) {
      _pieza(c, u, pieza, (x + .5) * u, (y + .5) * u - u * .04, alfa: alfa, manos: false);
    }
    // De dónde sale, el camino y por dónde anda el dedo.
    if (e._cogida case (final j, _, _)? when e._iman) camino(c, u, j, e._sobre, hueso);
    if (e._cogida != null && e._sobre >= 0) {
      final i = e._sobre, r = Rect.fromLTWH(i % e.ancho * u, i ~/ e.ancho * u, u, u), va = destinos.containsKey(i) || zona.contains(i);
      caja(r.left, r.top, u, u, (va ? (destinos[i] ?? false ? sangre : cian) : gris).withValues(alpha: va ? .42 : .2));
      c.drawRect(r.deflate(p), Paint()..color = va ? hueso : gris..style = PaintingStyle.stroke..strokeWidth = va ? 2 * p : p..isAntiAlias = false);
    }
    double alturaDe(MapEntry<int, _Actor> x) => x.key == e._cogida?.$1 || x.key == -1 && e._sombra > 0 ? 99 : x.value.y;
    final orden = e._actores.entries.toList()..sort((a, b) => alturaDe(a).compareTo(alturaDe(b)));
    void apaga() => c.drawRect((Offset.zero & z).inflate(u), q..color = noche.withValues(alpha: .82 * e._sombra));
    for (final MapEntry(key: i, value: a) in orden) {
      if (i == -1 && e._sombra > 0) {
        apaga();
        // Los rayos, en cuadros que se alejan: doce direcciones que giran despacio.
        for (var n = 0; n < 12 && e._rayos > 0; n++) {
          final g = n * pi / 6 + e._ahora * 1.5;
          for (var r = 6; r < 6 + 34 * e._rayos * (n.isEven ? 1 : .6); r += 2) {
            final l = (1 + r / 7) * p;
            caja((a.x + .5) * u + cos(g) * r * p - l / 2, (a.y + .4 - a.salto) * u + sin(g) * r * p - l / 2, l, l, oro.withValues(alpha: (.9 - r / 50).clamp(.1, .9)));
          }
        }
      }
      if (e._cogida case (final j, _, _)? when j == i) {
        // Va colgada del dedo, un poco más grande, con su sombra debajo, y en su casilla queda el hueco.
        final fx = e._vx, fy = e._vy, l = 1 + .2 * e._alzada;
        _pieza(c, u, a.pieza, (j % e.ancho + .5) * u, (j ~/ e.ancho + .5) * u - u * .04, alfa: .28, manos: false);
        c.drawOval(Rect.fromCenter(center: Offset(fx * u, fy * u + u * .3), width: u * .6, height: u * .16), Paint()..color = const Color(0x880B0D2A));
        _pieza(c, u, a.pieza, fx * u, (fy - Escena._alza * e._alzada) * u, giro: e._ladeo, sx: l, sy: l, nombre: e.nombra(a.pieza), gesto: Gesto.fiero);
        continue;
      }
      // Quien está elegido se levanta un poco. Los demás respiran, cada uno a su ritmo.
      final cae = e._cayendo[i] ?? 0, cy = (a.y + .5) * u + cae * u * 1.5, salto = a.salto + (sel == i && a.salto == 0 ? .1 : 0) + (gesto(i) == Gesto.feliz && a.salto == 0 ? .1 * sin(e._ahora * 11 + i).abs() : 0), baja = e._latido != null && (e._pulso + i * 5) % 8 < 4 ? 1 / 20 : 0;
      // En el mundo redondo, quien sale por un lado va entrando por el otro.
      final cx = (a.x + .5) * u;
      for (final x in [a.x, if (e.redondo && a.x < 0) a.x + e.ancho, if (e.redondo && a.x > e.ancho - 1) a.x - e.ancho]) {
        final miedo = (avisos.contains(i) || e._iman && e._sobre == i) && a.salto == 0 && e._latido != null && (e._pulso + i).isEven ? d * .8 : 0.0;
        final fuera = max(0, max(-x, x - e.ancho + 1)), cx = (x + .5) * u + miedo, alfa = e.redondo ? a.alfa * max(0, 1 - fuera * 1.4) : a.alfa;
        if (alfa <= 0) continue;
        if (cae == 0) {
          // Sombra a píxeles, que se encoge al saltar.
          final l = (esForzudo(a.pieza) ? 6 : 5) / (1 + salto) * p;
          caja(cx - l, cy + u * .36, l * 2, 2 * p, noche.withValues(alpha: .3));
          caja(cx - l + p, cy + u * .36 + 2 * p, l * 2 - 2 * p, p, noche.withValues(alpha: .3));
        }
        // Una leyenda brilla por debajo, y el brillo gira.
        if (esLeyenda(a.pieza) && cae == 0) {
          for (var n = 0; n < 8; n++) {
            final g = n * pi / 4 + e._pulso * .2, l = ((n + e._pulso).isEven ? 2 : 1.3) * p;
            caja(cx + cos(g) * u * .5 - l / 2, cy + u * .36 + sin(g) * u * .16 - l / 2, l, l, oro.withValues(alpha: alfa));
          }
        }
        _pieza(c, u, e._nubes.contains(i) && esPieza(a.pieza) ? enjaulada(a.pieza, false) : a.pieza, cx, cy - salto * u - u * .04, giro: a.ladeo, sx: a.escala * a.gordo * (i == e._pulsada ? 1.08 : 1) * (1 - cae), sy: a.escala * (a.alto - baja) * (i == e._pulsada ? .88 : 1) * (1 - cae), alfa: alfa, golpe: a.golpe, manos: a.manos && sel == i, nombre: e.nombra(a.pieza), corte: a.corte, gesto: gesto(i));
      }
      if ((sudan.contains(i) || avisos.contains(i)) && a.salto == 0 && a.alfa == 1) {
        // Dos gotas que le resbalan, una por cada lado y a destiempo.
        for (final (n, lado) in const [-1.0, 1.0].indexed) {
          final t = (e._pulso + i + n * 3) % 6;
          if (t > 3) continue;
          final gx = cx + (lado * (4.5 + t * .35) - 1) * p, gy = a.y * u + (1.5 + t * 1.8) * p;
          caja(gx - .5 * p, gy - .5 * p, 3 * p, 4 * p, noche.withValues(alpha: .55));
          caja(gx + .5 * p, gy - .5 * p, p, p, const Color(0xFF6FD0FF));
          caja(gx, gy + .5 * p, 2 * p, 2 * p, const Color(0xFF6FD0FF));
          caja(gx, gy + .5 * p, p, p, Colors.white);
        }
      }
      if (avisos.contains(i) && a.salto == 0) insignia((a.x + 1) * u - 6 * p, a.y * u);
    }
    for (final i in e._nubes) {
      // La nube va por encima de quien está dentro, con huecos para que se le vea.
      final x = i % e.ancho * u, y = i ~/ e.ancho * u;
      caja(x, y, u, u, violeta.withValues(alpha: .28));
      for (var n = 0; n < 4; n++) {
        final m = (i * 5 + n * 7 + e._pulso ~/ 2) % 14, v = (i * 3 + n * 5) % 13, l = 3 + (i + n) % 3;
        caja(x + min(m, 16 - l) * p, y + v * p, l * p, 2 * p, cian.withValues(alpha: .75));
        caja(x + min(m + 1, 16 - l) * p, y + (v - 1) * p, (l - 2) * p, p, hueso.withValues(alpha: .75));
      }
    }
    // Un marco rojo en lo que puedes atacar.
    for (final MapEntry(key: i, value: riesgo) in destinos.entries) {
      if (e._actores[i] == null) continue;
      final x = i % e.ancho * u, y = i ~/ e.ancho * u, k = esPieza(e._actores[i]!.pieza) ? sangre : hueso;
      for (final (a, b) in const [(0, 0), (11, 0), (0, 13), (11, 13)]) {
        caja(x + a * p, y + b * p, 5 * p, 3 * p, noche);
      }
      for (final (a, b) in const [(0, 0), (13, 0), (0, 11), (13, 11)]) {
        caja(x + a * p, y + b * p, 3 * p, 5 * p, noche);
      }
      for (final (a, b) in const [(0, 0), (12, 0), (0, 14), (12, 14)]) {
        caja(x + a * p, y + b * p, 4 * p, 2 * p, k);
      }
      for (final (a, b) in const [(0, 0), (14, 0), (0, 12), (14, 12)]) {
        caja(x + a * p, y + b * p, 2 * p, 4 * p, k);
      }
      if (riesgo) insignia(x + 5 * p, y);
    }
    if (_cadena case final x?) {
      // Por encima de todo: hacia dónde sale cada cual y quién no lo cuenta.
      for (final (a, b) in x.van) {
        camino(c, u, a, b, oro);
      }
      for (final i in x.caen) {
        final a = (i % e.ancho + .5) * u, b = (i ~/ e.ancho + .5) * u;
        for (final (l, k) in const [(4.0, noche), (2.0, sangre)]) {
          for (var n = -5; n <= 5; n++) {
            for (final m in [n, -n]) {
              c.drawRect(Rect.fromCenter(center: Offset(a + n * p, b + m * p), width: l * p, height: l * p), q..color = k);
            }
          }
        }
      }
    }
    for (final (m, k, t) in flechas) {
      // Sin número, el camino se para antes: quien esté en la casilla se tiene que ver.
      if (m.$1 >= 0 && m.$1 < e.ancho * e.alto) camino(c, u, m.$1, m.$2, k, corto: t.isEmpty);
    }
    for (final (n, (m, k, t)) in flechas.indexed) {
      if (t.isEmpty) {
        // Sin número: se marca la casilla a la que hay que ir.
        final z = Rect.fromLTWH(m.$2 % e.ancho * u, m.$2 ~/ e.ancho * u, u, u).deflate(u * .06), w = Paint()..style = PaintingStyle.stroke;
        c.drawRect(z, w..color = noche..strokeWidth = u * .13);
        c.drawRect(z, w..color = k..strokeWidth = u * .06);
        continue;
      }
      // Si dos acaban en la misma casilla, los números van uno al lado del otro.
      final antes = flechas.take(n).where((x) => x.$1.$2 == m.$2).length, r = Rect.fromLTWH(m.$2 % e.ancho * u + (antes * 7 - 1) * p, m.$2 ~/ e.ancho * u - p, 8 * p, 9 * p);
      c.drawRect(r.inflate(p), q..color = k);
      c.drawRect(r, q..color = noche);
      _letra(c, t, r.center, 7.5 * p, k);
    }
    // El alma que te llevarías con ese tiro.
    if (roba && _cadena == null) {
      for (final i in destinos.keys) {
        final v = e._actores[i]?.pieza ?? 0;
        if (!esPieza(v) || conChaleco(v) || esForzudo(v)) continue;
        final o = Offset((i % e.ancho + .79) * u, (i ~/ e.ancho + .78) * u);
        c.drawCircle(o, u * .22, Paint()..color = violeta);
        c.drawCircle(o, u * .22, Paint()..color = cian..style = PaintingStyle.stroke..strokeWidth = d);
        Estampas.pon(c, Estampas.alma(fichaDe(v)), Rect.fromCenter(center: o, width: u * .36, height: u * .26));
      }
    }
    if (e._alma case (final x0, final y0, final x1, final y1, final k)?) {
      for (var n = 5; n >= 0; n--) {
        final t = Curves.easeInOut.transform(max(0, k - n * .05)), l = (7 - n) * d, x = (x0 + (x1 - x0) * t + .5) * u, y = (y0 + (y1 - y0) * t + .5 - sin(t * pi) * .7) * u;
        caja(x - l / 2, y - l / 2, l, l, (n == 0 ? Colors.white : cian).withValues(alpha: 1 - n * .15));
      }
    }
    if (e._mira case (final x0, final y0, final x1, final y1, final k)?) {
      c.drawLine(Offset((x0 + .5) * u, (y0 + .5) * u), Offset((x0 + (x1 - x0) * min(1, k * 2) + .5) * u, (y0 + (y1 - y0) * min(1, k * 2) + .5) * u), Paint()..color = sangre.withValues(alpha: (k * 12).floor().isEven ? .9 : .5)..strokeWidth = d..isAntiAlias = false);
    }
    if (e._vuela case (final que, final x, final y, final giro)?) {
      c.save();
      c.translate((x + .5) * u, (y + .5) * u);
      c.rotate(giro);
      if (que == Arma.bazuca) {
        caja(-5 * p, -2 * p, 8 * p, 4 * p, noche);
        caja(-4 * p, -p, 5 * p, 2 * p, gris);
        caja(p, -p, 3 * p, 2 * p, sangre);
        caja(-7 * p, -p, 2 * p, 2 * p, oro);
      } else {
        Estampas.pon(c, Estampas.de(que.name), Rect.fromCenter(center: Offset.zero, width: u * .8, height: u * .5));
      }
      c.restore();
    }
    for (final (x, y, giro, tam, k) in e._tajos.values) {
      // Una media luna que se abre, y el cuchillo delante.
      c.save();
      c.translate((x + .5) * u, (y + .5) * u);
      c.rotate(giro);
      final hasta = min(1.0, k * 2.2), alfa = 1 - k * k;
      for (final (grueso, color) in [(1.5, noche), (1.0, Colors.white)]) {
        for (var n = 0; n < 17; n++) {
          final t = n / 16;
          if (t > hasta) break;
          final g = -1.3 + 2.6 * t, l = (1.2 + 3 * sin(t * pi) * (1 - k * .6)) * p * tam * grueso, r = u * .5 * tam;
          caja(cos(g) * r - l / 2 - u * .12, sin(g) * r - l / 2, l, l, color.withValues(alpha: alfa * (grueso > 1 ? .5 : 1)));
        }
      }
      if (k > .6) {
        c.restore();
        continue;
      }
      final g = -1.3 + 2.6 * hasta;
      c.translate(cos(g) * u * .34 - u * .12, sin(g) * u * .34);
      c.rotate(g + pi / 4);
      Estampas.pon(c, Estampas.de('navaja'), Rect.fromCenter(center: Offset.zero, width: u * .4 * tam, height: u * .56 * tam));
      c.restore();
    }
    for (final (v, que, w) in [(e._navaja, 'navaja', .56), (e._cesta, 'cesta', .8)]) {
      if (v case (final x, final y, final giro)?) {
        c.save();
        c.translate((x + .5) * u, (y + .5) * u);
        c.rotate(giro);
        Estampas.pon(c, Estampas.de(que), Rect.fromCenter(center: Offset.zero, width: u * w, height: u * w));
        c.restore();
      }
    }
    if (e._haz case (final x0, final y0, final x1, final y1, final k)?) {
      for (final (w, t) in [(.55, violeta), (.32, cian), (.14, Colors.white)]) {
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
    for (final (que, x, y, giro, tam) in e._maquinas) {
      c.save();
      c.translate((x + .5) * u, (y + .5) * u);
      c.rotate(giro);
      Estampas.pon(c, Estampas.de(que), Rect.fromCenter(center: Offset.zero, width: u * tam, height: u * tam));
      c.restore();
    }
    if (e._tren case final x?) _locomotora(c, x * u, e._trenFila * u, u);
    for (final (x, y, ux, uy) in e._balas) {
      for (var n = 0; n < 5; n++) {
        // En el mundo redondo, las balas también dan la vuelta.
        final l = (n == 0 ? 3.0 : 2.4 - n * .3) * p * max(ux.abs(), uy.abs()), bx = x - ux * n * .14;
        caja(((e.redondo ? (bx + .5) % e.ancho - .5 : bx) + .5) * u - l / 2, (y + .5 - uy * n * .14) * u - l / 2, l, l, n == 0 ? Colors.white : oro.withValues(alpha: 1 - n * .18));
      }
    }
    if (e._corona case (final x, final y, final giro)?) {
      c.save();
      c.translate((x + .5) * u, (y + .5) * u);
      c.rotate(giro);
      Estampas.pon(c, Estampas.de('corona'), Rect.fromCenter(center: Offset.zero, width: u * .5, height: u * .5));
      c.restore();
    }
    for (final k in e._chispas) {
      final l = k.lado * u * (k.vida / k.total * .7 + .3);
      caja((k.x + .5) * u - l / 2, (k.y + .5) * u - l / 2, l, l, k.color.withValues(alpha: min(1, k.vida / k.total * 2)));
    }
    // Las líneas de una pantalla de las de antes, muy suaves.
    c.drawRect(Offset.zero & z, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, p), [noche.withValues(alpha: .07), noche.withValues(alpha: .07), const Color(0x000D1033), const Color(0x000D1033)], const [0, .5, .5, 1], TileMode.repeated));
    if (e._fogonazo > 0) c.drawRect((Offset.zero & z).inflate(u * .3), q..color = const Color(0xFFFFEBCF).withValues(alpha: min(.45, e._fogonazo * .28)));
    c.restore();
    if (e._cerca > 0) {
      // Bandas de cine.
      for (final y in [-u * .4, z.height + u * .4 - u * .9 * e._cerca]) {
        c.drawRect(Rect.fromLTWH(-u * .4, y, z.width + u * .8, u * .9 * e._cerca), q..color = noche);
      }
    }
    if (e._dicho != null) _bocadillo(c, z, u);
    if (e._corte != null) _cortinilla(c, z, u);
    if (e._maquina != null) _tragaperras(c, z);
    for (final l in e._letreros) {
      _letra(c, l.t, Offset(((l.x + .5) * u).clamp(u * .8, z.width - u * .8), max(u * .3, (l.y + .3 - Curves.easeOut.transform(l.k) * .8) * u)), u * .5 * (l.k < .15 ? .6 + l.k * 4 : 1.2), l.color.withValues(alpha: l.k > .7 ? (1 - l.k) / .3 : 1));
    }
  }

  void _pieza(Canvas c, double u, int pieza, double cx, double cy, {double giro = 0, double sx = 1, double sy = 1, double alfa = 1, double golpe = 0, bool manos = true, String nombre = '', double corte = 0, Gesto gesto = Gesto.normal}) {
    c.save();
    // Todo se apoya en los pies: al aplastarse no se despega del suelo.
    c.translate(cx, cy + u * .46);
    if (giro != 0) {
      c.translate(0, -u * .5);
      c.rotate(giro);
      c.translate(0, u * .5);
    }
    c.scale(sx, sy);
    final m = Estampas.pieza(pieza, manos: manos, nombre: nombre, gesto: gesto), e = u / 20 * (esForzudo(pieza) ? 1.2 : 1) * (esLeyenda(pieza) ? 1.06 : 1), w = m.width * e;
    final q = Paint()..filterQuality = FilterQuality.none..color = Color.fromRGBO(0, 0, 0, alfa.clamp(0, 1));
    if (golpe > 0) q.colorFilter = ColorFilter.mode(Colors.white.withValues(alpha: golpe), BlendMode.srcATop);
    final alta = m.height * e, de = Rect.fromLTWH(0, 0, m.width.toDouble(), m.height.toDouble()), en = Rect.fromLTWH(-w / 2, -alta, w, alta);
    if (corte <= 0) {
      c.drawImageRect(m, de, en, q);
    } else {
      // En dos mitades que resbalan por el tajo.
      for (final s in const [-1.0, 1.0]) {
        c.save();
        c.translate(s * corte * u * .34, s * corte * u * .2);
        c.rotate(s * corte * .5);
        c.clipPath(Path()..addPolygon([Offset(-w, -alta * .15), Offset(w, -alta * .85), Offset(w, s < 0 ? -alta * 2 : alta), Offset(-w, s < 0 ? -alta * 2 : alta)], true));
        c.drawImageRect(m, de, en, q);
        c.restore();
      }
    }
    c.restore();
  }

  /// Lo que deja un combate: grietas donde han caído golpes gordos y hollín alrededor de una explosión.
  void _destrozo(void Function(double, double, double, double, Color) caja, double d, int i, int x, Color tierra) {
    final m = Random(i + 3);
    if (x & 2 != 0) {
      for (var n = 0; n < 16; n++) {
        final l = 2.0 + m.nextInt(5);
        caja(m.nextInt(20) * d, m.nextInt(20) * d, l * d, (1 + m.nextInt(3)) * d, noche.withValues(alpha: .3));
      }
    }
    if (x & 1 == 0) return;
    for (final (dx, dy) in const [(1, 1), (-1, 1), (1, -1), (-1, -1), (1, 0)]) {
      var a = 12.0, b = 13.0;
      for (var n = 0; n < 6; n++) {
        caja(a * d, b * d, 2 * d, 1.4 * d, tierra);
        a += dx * (1 + m.nextInt(2));
        b += dy * m.nextInt(3);
        if (a < 1 || a > 21 || b < 1 || b > 21) break;
      }
    }
  }

  /// Tres lenguas de fuego que bailan. Con la última jugada, casi brasas.
  void _llamas(void Function(double, double, double, double, Color) caja, double p, double x, double y, int i, int queda) {
    caja(x + p, y + 12 * p, 14 * p, 3 * p, const Color(0xFFA00038));
    for (final (n, (dx, alto)) in const [(2, 7), (6, 11), (11, 8)].indexed) {
      final h = alto * (queda + 1) / (Arena.llamas + 1) + ((e._pulso + i + n) % 3 - 1);
      for (final (m, k) in const [(0, sangre), (1, Color(0xFFFF1F4F)), (2, oro)]) {
        final l = (h - m * 2.5).roundToDouble();
        if (l <= 0) continue;
        caja(x + (dx + m * .5) * p, y + (14 - l) * p, (3 - m * .5) * p, l * p, k);
        if (m == 0) caja(x + (dx + 1) * p, y + (13 - l) * p, p, p, k);
      }
    }
  }

  /// La máquina, en grande sobre el tablero: las tres ruedas y, al pararse, lo que ha tocado.
  void _tragaperras(Canvas c, Size z) {
    final (que, k) = e._maquina!;
    final x = Suerte.values[que & 7], gordo = que & 8 != 0, otra = que >> 4 & 7, sitio = que >> 7 & 3, bando = que >> 9 & 1, q = Paint()..isAntiAlias = false;
    final w = min(z.width * .92, z.height * .8), h = w * .62, m = w / 60, r = Rect.fromCenter(center: z.center(Offset.zero), width: w, height: h);
    c.drawRect(Offset.zero & z, q..color = noche.withValues(alpha: .6));
    c.drawRect(r.inflate(2 * m), q..color = noche);
    c.drawRect(r, q..color = k >= 1 && gordo ? oro : violeta);
    c.drawRect(r.deflate(m), q..color = azul);
    // Bombillas alrededor.
    for (var n = 0; n < 12; n++) {
      c.drawRect(Rect.fromLTWH(r.left + w * (.04 + n * .08), r.top + 1.6 * m, 2 * m, 2 * m), q..color = (n + (k * 24).floor()).isEven ? oro : borde);
    }
    final tira = [for (final x in Suerte.values) figura(x, bando)];
    Rodillos.pinta(c, Rect.fromLTWH(r.left + w * .06, r.top + h * .15, w * .88, h * .47), [tira, tira, tira], [for (var n = 0; n < 3; n++) !gordo && n == sitio ? otra : x.index], k);
    final mala = x == Suerte.calavera;
    if (k < 1) {
      _renglon(c, '¿Qué te toca?', Offset(r.center.dx, r.top + h * .8), w * .8, h * .14, hueso);
    } else {
      _renglon(c, gordo ? '¡TRES IGUALES!' : 'DOS IGUALES', Offset(r.center.dx, r.top + h * .73), w * .8, h * .14, mala ? sangre : oro);
      _renglon(c, gordo ? x.gordo : x.texto, Offset(r.center.dx, r.top + h * .88), w * .9, h * .12, hueso);
    }
  }

  /// Un renglón centrado que encoge lo justo para caber.
  static void _renglon(Canvas c, String t, Offset o, double hueco, double alto, Color color) {
    var x = TextPainter(textDirection: TextDirection.ltr, maxLines: 1, text: TextSpan(text: t, style: px(alto, color: color)))..layout();
    if (x.width > hueco) x = TextPainter(textDirection: TextDirection.ltr, maxLines: 1, text: TextSpan(text: t, style: px(alto * hueco / x.width, color: color)))..layout();
    x.paint(c, o - Offset(x.width / 2, x.height / 2));
    x.dispose();
  }

  /// Locomotora con dos vagones. `x` es el morro.
  static void _locomotora(Canvas c, double x, double y, double u) {
    final q = Paint()..isAntiAlias = false, p = u / 16;
    void caja(double a, double b, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x + a * p, y + b * p, w * p, h * p), q..color = k);
    const o = noche;
    caja(-22, 1, 22, 13, o);
    caja(-21, 5, 20, 6, const Color(0xFFA00038));
    caja(-21, 5, 20, 2, sangre);
    caja(-21, -3, 9, 9, o);
    caja(-20, -2, 7, 4, oro);
    caja(-7, -5, 5, 7, o);
    caja(-6, -4, 3, 6, const Color(0xFF6F6390));
    caja(-2, 6, 3, 3, oro);
    caja(-1, 11, 4, 3, const Color(0xFFB9A9D0));
    for (final a in [-20.0, -13.0, -6.0]) {
      caja(a, 10, 5, 5, o);
      caja(a + 1, 11, 3, 3, const Color(0xFFB9A9D0));
    }
    for (final v in [-45.0, -68.0]) {
      caja(v, 0, 21, 13, o);
      caja(v + 1, 1, 19, 9, const Color(0xFF5A5480));
      caja(v + 1, 1, 19, 2, const Color(0xFF6F6390));
      for (var n = 0; n < 3; n++) {
        caja(v + 3 + n * 6, 4, 4, 4, oro);
      }
      for (final a in [2.0, 14.0]) {
        caja(v + a, 10, 5, 5, o);
        caja(v + a + 1, 11, 3, 3, const Color(0xFFB9A9D0));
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
    c.drawRect(Rect.fromLTWH(0, y, z.width, h), q..color = violeta);
    c.drawRect(Rect.fromLTWH(0, y + u * .1, z.width, h - u * .2), q..color = noche);
    for (var n = 0; n < 9; n++) {
      c.drawRect(Rect.fromLTWH(((n * 47 + k * 900) % (z.width + 80)) - 80, y + u * (.2 + (n * 5 % 13) / 10), 60, u * .04), q..color = gris.withValues(alpha: .5));
    }
    Estampas.pon(c, Estampas.pieza(aspectoDe(pieza), suelta: true), Rect.fromLTWH(u * .15, y - u * .1, u * 1.6, u * 1.7));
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
    for (final (borde, k) in [(true, noche), (false, color)]) {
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

/// Una casilla suelta con una de las marcas del tablero, para explicarlas. Sale del mismo pintor: no puede mentir.
class MarcaPintor extends CustomPainter {
  const MarcaPintor(this.cual);
  final int cual;
  @override
  void paint(Canvas c, Size z) {
    final e = Escena.suelta(cual == 2 ? codigo(1, Ficha.peon) : 0, cual == 3 ? Cosa.manzana : null);
    c.clipRect(Offset.zero & z);
    TableroPintor(e, destinos: {if (cual < 3) 0: cual == 1}, ultima: cual == 4 ? (0, 0) : null).paint(c, z);
  }

  @override
  bool shouldRepaint(MarcaPintor o) => o.cual != cual;
}
