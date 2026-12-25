/// Con lo que se pinta el valle de Empalizada: tinta, texturas y luz. Visto desde arriba del todo.
///
/// Se dibuja en casillas, no en píxeles: una casilla es 1. Todo lo que tiene cuerpo pasa por `bulto`, que pone el color,
/// la cara al sol, la cara en sombra y el borde de tinta; por eso todo parece de la misma mano. La luz viene del nordeste.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'aldea_reglas.dart' show apuros;

const tinta = Color(0xFF22222E), sombra = Color(0x5514182E);
const madera = Color(0xFF9A6A41), maderaClara = Color(0xFFC79A64), hierroK = Color(0xFF6E7486);

/// De dónde cae la sombra de algo que mide una casilla de alto.
const caida = Offset(-.34, .3);

Color mezcla(Color a, Color b, double t) => Color.lerp(a, b, t)!;
Color claro(Color c, double t) => mezcla(c, const Color(0xFFFFF6DC), t);
Color oscuro(Color c, double t) => mezcla(c, const Color(0xFF1C1B34), t);

// ---------------------------------------------------------------- Ruido

double azarDe(num x, num y) {
  final v = sin(x * 127.1 + y * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

double _s(double t) => t * t * (3 - 2 * t);

/// Números al azar ya tirados: el ruido se pide millones de veces.
final _tabla = () {
  final z = Random(11);
  return Float64List.fromList([for (var k = 0; k < 65536; k++) z.nextDouble()]);
}();

/// Ruido suave, de 0 a 1.
double mancha(double x, double y) {
  final a = x.floor(), b = y.floor(), u = _s(x - a), v = _s(y - b), i = a & 255, j = (b & 255) << 8, i2 = (a + 1) & 255, j2 = ((b + 1) & 255) << 8;
  return (_tabla[j | i] * (1 - u) + _tabla[j | i2] * u) * (1 - v) + (_tabla[j2 | i] * (1 - u) + _tabla[j2 | i2] * u) * v;
}

// ---------------------------------------------------------------- Texturas

/// Las imágenes que se cargan de los archivos: las dos texturas de las que sale el suelo y los iconos de los bocadillos.
class Texturas {
  static const _lisos = {'hierba': Color(0xFF6A9A46), 'otono': Color(0xFF8D9546), 'nieve': Color(0xFFE4ECF3), 'tierra': Color(0xFF8D7A5C), 'agua': Color(0xFF1C5A78), 'hielo': Color(0xFFB2CEDB), 'roca': Color(0xFF6A667A)};
  static final _hojas = <String, ui.Image>{};

  /// Los iconos que salen en los bocadillos del mapa.
  static const _iconos = ['amor', 'aviso', 'bien', 'cadena', 'chisme', 'corazon', 'fiebre', 'fiesta', 'mal', 'roto', 'i_comida', 'i_lena', 'i_hierro', 'i_medicina', 'i_idea', 'i_gente', 'i_habla', 'i_libro', 'i_oficio', 'i_calavera', 'i_obra', 'i_puerta', 'piedra'];
  static ui.Image? icono(String n) => _hojas[n];

  /// Cambia al acabar de cargar, para repintar lo que ya se hubiera pintado sin ellas.
  static final listas = ValueNotifier(false);
  /// La madera, el pergamino y el tronco de los menús, que se cargan antes que nada.
  static final materiales = ValueNotifier(false);
  static Future<void>? _carga;
  static Future<void> carga() => _carga ??= () async {
        for (final (n, donde) in [for (final n in ['madera', 'pergamino', 'tronco', 'ruido', 'piedras']) (n, 'valle'), for (final n in {..._iconos, for (final o in apuros.values) o.icono}) (n, 'aldea')]) {
          final d = await rootBundle.load('assets/$donde/$n.webp'), c = await ui.instantiateImageCodec(d.buffer.asUint8List());
          _hojas[n] = (await c.getNextFrame()).image;
          if (n == 'tronco') materiales.value = true;
        }
        await Estampa._carga();
        // De lejos hacen falta más pequeñas: si no, el dibujo hierve.
        for (final n in ['ruido', 'piedras']) {
          for (final l in _tallas.skip(1)) {
            _hojas['$n$l'] = _encoge(_hojas[n]!, l);
          }
        }
        // Un móvil que no pueda con el sombreador se queda con los colores lisos y los contornos.
        try {
          _suelo = (await ui.FragmentProgram.fromAsset('shaders/valle.frag')).fragmentShader();
        } on Object catch (e) {
          debugPrint('Sin sombreador: $e');
        }
        Estampa.olvida();
        listas.value = true;
      }();

  static const _tallas = [1024, 384, 96];
  static ui.FragmentShader? _suelo;

  /// La misma textura a otro tamaño, con su borde de un píxel que da la vuelta.
  static ui.Image _encoge(ui.Image h, int l) {
    final g = ui.PictureRecorder(), c = Canvas(g), r = Rect.fromLTWH(1, 1, h.width - 2, h.height - 2), q = Paint()..filterQuality = FilterQuality.medium;
    for (var j = -1; j <= 1; j++) {
      for (var i = -1; i <= 1; i++) {
        c.drawImageRect(h, r, Rect.fromLTWH(1.0 + i * l, 1.0 + j * l, l.toDouble(), l.toDouble()), q);
      }
    }
    final f = g.endRecording(), s = f.toImageSync(l + 2, l + 2);
    f.dispose();
    return s;
  }

  /// El pincel del suelo, o nada si no se puede. `campo` son las distancias de `zona`; `nivel`, de 0 (el valle entero) a 2 (de cerca).
  static Paint? suelo(ui.Image campo, Rect zona, int nivel, {required double nieve, required double otono, required double adoquin, required (Offset, double, double) pueblo}) {
    final s = _suelo, l = _tallas[2 - nivel];
    if (s == null) return null;
    final (centro, radio, piedra) = pueblo;
    for (final (k, v) in [zona.left, zona.top, zona.width, zona.height, nieve, otono, adoquin, nivel > 0 ? 1.0 : 0.0, centro.dx, centro.dy, radio, piedra, l.toDouble(), l.toDouble()].indexed) {
      s.setFloat(k, v);
    }
    s
      ..setImageSampler(0, campo, filterQuality: FilterQuality.low)
      ..setImageSampler(1, _hojas[l == 1024 ? 'ruido' : 'ruido$l']!, filterQuality: FilterQuality.low)
      ..setImageSampler(2, _hojas[l == 1024 ? 'piedras' : 'piedras$l']!, filterQuality: FilterQuality.low);
    return Paint()..shader = s;
  }

  /// El color liso de un suelo.
  static Paint de(String n) => Paint()..color = _lisos[n]!;
}

// ---------------------------------------------------------------- Formas

/// Una mancha cerrada de borde blando que pasa por esos puntos.
Path blanda(List<Offset> p) {
  final r = Path(), n = p.length;
  Offset medio(int k) => (p[k % n] + p[(k + 1) % n]) / 2;
  r.moveTo(medio(0).dx, medio(0).dy);
  for (var k = 1; k <= n; k++) {
    final a = p[k % n], b = medio(k);
    r.quadraticBezierTo(a.dx, a.dy, b.dx, b.dy);
  }
  return r..close();
}

/// Un canto: polígono de esquinas romas, distinto con cada `z`.
Path canto(Offset o, double rx, double ry, int z, {int n = 8, double raro = .22, double roma = .3}) {
  final p = [
    for (var k = 0; k < n; k++)
      () {
        final g = (k + (azarDe(z, k) - .5) * .5) / n * 2 * pi, r = 1 - raro * azarDe(z + 7, k * 3);
        return o + Offset(cos(g) * rx * r, sin(g) * ry * r);
      }(),
  ];
  return esquinas(p, roma);
}

/// Un polígono con las esquinas romas: `t` es la parte de cada lado que se come la curva.
Path esquinas(List<Offset> p, double t) {
  final r = Path(), n = p.length;
  for (var k = 0; k < n; k++) {
    final a = p[k], b = p[(k + 1) % n], c = p[(k + 2) % n], x = Offset.lerp(a, b, 1 - t)!, y = Offset.lerp(b, c, t)!;
    k == 0 ? r.moveTo(x.dx, x.dy) : r.lineTo(x.dx, x.dy);
    r.quadraticBezierTo(b.dx, b.dy, y.dx, y.dy);
  }
  return r..close();
}

Path redondo(Offset o, double r, [double? ry]) => Path()..addOval(Rect.fromCenter(center: o, width: r * 2, height: (ry ?? r) * 2));
Path cuadro(double x, double y, double w, double h, [double r = .06]) => Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));

/// El borde de donde `f` es mayor que cero, como formas cerradas. `paso` es lo fino que se mira.
Path contorno(double Function(double x, double y) f, Rect z, double paso) {
  final w = (z.width / paso).ceil() + 1, h = (z.height / paso).ceil() + 1;
  final v = [
    for (var j = 0; j < h; j++)
      for (var i = 0; i < w; i++) i == 0 || j == 0 || i == w - 1 || j == h - 1 ? -1.0 : f(z.left + i * paso, z.top + j * paso),
  ];
  double en(int i, int j) => v[j * w + i];
  // Cada lado de la cuadrícula que cruza el borde tiene un número; de cada uno se va al siguiente.
  final sigue = <int, int>{}, sitio = <int, Offset>{};
  int lado_(int i, int j, bool baja) {
    final k = (j * w + i) * 2 + (baja ? 1 : 0);
    sitio[k] ??= () {
      final a = en(i, j), b = baja ? en(i, j + 1) : en(i + 1, j), t = a / (a - b);
      return Offset(z.left + (i + (baja ? 0 : t)) * paso, z.top + (j + (baja ? t : 0)) * paso);
    }();
    return k;
  }

  for (var j = 0; j < h - 1; j++) {
    for (var i = 0; i < w - 1; i++) {
      final a = en(i, j) > 0, b = en(i + 1, j) > 0, c = en(i + 1, j + 1) > 0, d = en(i, j + 1) > 0;
      if (a == b && b == c && c == d) continue;
      int n() => lado_(i, j, false);
      int s() => lado_(i, j + 1, false);
      int o() => lado_(i, j, true);
      int e() => lado_(i + 1, j, true);
      // Con lo de dentro siempre a la derecha.
      final cruces = <(int, int)>[];
      final caso = (a ? 8 : 0) | (b ? 4 : 0) | (c ? 2 : 0) | (d ? 1 : 0);
      switch (caso) {
        case 1:
          cruces.add((s(), o()));
        case 2:
          cruces.add((e(), s()));
        case 3:
          cruces.add((e(), o()));
        case 4:
          cruces.add((n(), e()));
        case 5:
          cruces
            ..add((n(), o()))
            ..add((s(), e()));
        case 6:
          cruces.add((n(), s()));
        case 7:
          cruces.add((n(), o()));
        case 8:
          cruces.add((o(), n()));
        case 9:
          cruces.add((s(), n()));
        case 10:
          cruces
            ..add((o(), s()))
            ..add((e(), n()));
        case 11:
          cruces.add((e(), n()));
        case 12:
          cruces.add((o(), e()));
        case 13:
          cruces.add((s(), e()));
        case 14:
          cruces.add((o(), s()));
      }
      for (final (x, y) in cruces) {
        sigue[x] = y;
      }
    }
  }
  final r = Path();
  while (sigue.isNotEmpty) {
    final p = <Offset>[];
    var k = sigue.keys.first;
    while (sigue.containsKey(k)) {
      p.add(sitio[k]!);
      k = sigue.remove(k)!;
    }
    if (p.length > 2) r.addPath(blanda(p), Offset.zero);
  }
  return r;
}

// ---------------------------------------------------------------- Pintar

Paint raya(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

const _enSombra = ColorFilter.mode(Color(0xFF0C0F1E), BlendMode.srcIn);

/// Tiñe lo que en la hoja viene en blanco; la tinta sigue siendo tinta.
ColorFilter tinte(Color k) => ColorFilter.mode(k, BlendMode.modulate);

extension Pincel on Canvas {
  /// Una pieza pintada, y su sombra. Las sombras van todas juntas en una capa (`capaDeSombras`), para que no se sumen.
  void pieza(String n, Offset o, {double esc = 1, double giro = 0, bool vuelta = false, double alfa = 1, ColorFilter? filtro}) {
    final e = Estampa.pieza(n);
    e == null ? Estampa.faltan.add(n) : e.pon(this, o, esc: esc, giro: giro, vuelta: vuelta, alfa: alfa, filtro: filtro);
  }

  void sombraDe(String n, Offset o, {double esc = 1, double alfa = 1}) => Estampa.sombraDe(n)?.pon(this, o, esc: esc, alfa: alfa);

  /// Una pieza suelta, con su sombra debajo. La sombra cae siempre hacia el mismo lado, aunque la pieza esté girada.
  void cosa(String n, Offset o, {double esc = 1, double giro = 0, bool vuelta = false, double alto = .5, bool nevada = false}) {
    if (giro == 0 && !vuelta) {
      sombraDe(n, o, esc: esc, alfa: .62);
    } else {
      for (final k in const [.5, 1.0]) {
        pieza(n, o + caida * (alto * esc * k), esc: esc, giro: giro, vuelta: vuelta, alfa: .34, filtro: _enSombra);
      }
    }
    pieza(n, o, esc: esc, giro: giro, vuelta: vuelta);
    if (nevada) pieza('${n}_n', o, esc: esc, giro: giro, vuelta: vuelta);
  }

  void capaDeSombras(Rect z, void Function() f) {
    saveLayer(z, Paint()..color = const Color(0x9E000000));
    f();
    restore();
  }

  /// Algo con cuerpo. `grueso` es lo ancha que es la cara al sol y la cara en sombra; `tex`, una textura encima del color.
  void bulto(Path p, Color c, {double grueso = .08, double borde = .05, double luz = .3, double noche = .34, String? tex, double fuerza = .5, Color bordeColor = tinta}) {
    drawPath(p, Paint()..color = c);
    if (tex != null) {
      save();
      clipPath(p);
      drawPath(p, Texturas.de(tex)..color = Color.fromRGBO(0, 0, 0, fuerza));
      restore();
    }
    if (grueso > 0) {
      final d = Offset(grueso * .8, -grueso);
      drawPath(Path.combine(PathOperation.difference, p, p.shift(d)), Paint()..color = oscuro(c, noche).withValues(alpha: .85));
      drawPath(Path.combine(PathOperation.difference, p, p.shift(-d * .7)), Paint()..color = claro(c, luz).withValues(alpha: .9));
    }
    if (borde > 0) drawPath(p, raya(bordeColor, borde));
  }

  /// La sombra que echa en el suelo algo de esa altura, en casillas.
  void sombrea(Path p, double alto, {double blanda = .05, Color color = sombra}) {
    final n = max(1, (alto / .3).ceil());
    var s = p;
    for (var k = 1; k <= n; k++) {
      s = Path.combine(PathOperation.union, s, p.shift(caida * (alto * k / n)));
    }
    drawPath(s, Paint()
      ..color = color
      ..maskFilter = blanda > 0 ? MaskFilter.blur(BlurStyle.normal, blanda) : null);
  }

  void linea(double x0, double y0, double x1, double y1, Color c, [double w = .035]) => drawLine(Offset(x0, y0), Offset(x1, y1), raya(c, w));
  void punto(Offset o, double r, Color c) => drawCircle(o, r, Paint()..color = c);

  /// Dibuja en otro sitio, girado y a otro tamaño.
  void en(Offset o, void Function() f, {double giro = 0, double sx = 1, double? sy}) {
    save();
    translate(o.dx, o.dy);
    if (giro != 0) rotate(giro);
    scale(sx, sy ?? sx);
    f();
    restore();
  }
}

/// Un dibujo ya hecho, listo para estampar muchas veces. `r` es lo que ocupa alrededor de su punto de apoyo.
class Estampa {
  Estampa._(this.hoja, this.r);
  final ui.Image hoja;
  final Rect r;
  static final _hechas = <String, Estampa>{};

  /// Las piezas pintadas que vienen en `assets/valle`: el dibujo y la sombra que echan en el suelo.
  static final _piezas = <String, Estampa>{}, _sombras = <String, Estampa>{};
  static Iterable<String> get nombres => _piezas.keys;

  /// Las camas de cada casa, desde su centro: dónde queda la cabeza de quien duerme y hacia dónde tiene los pies. Las apunta el pintor al dibujarlas.
  static final _camas = <String, List<(Offset, double)>>{};
  static List<(Offset, double)> camasDe(String n) => _camas[n] ?? const [];

  /// Las que se han pedido y no están. Con todo cargado, ninguna: lo mira `test/aldea_piezas_test.dart`.
  static final faltan = <String>{};
  static Estampa? pieza(String n) => _piezas[n];
  static Estampa? sombraDe(String n) => _sombras[n];

  static Future<void> _carga() async {
    final j = (jsonDecode(await rootBundle.loadString('assets/valle/piezas.json')) as Map<String, dynamic>).entries.toList();
    Future<ui.Image> lee(String n) async {
      final d = await rootBundle.load('assets/valle/$n.webp'), c = await ui.instantiateImageCodec(d.buffer.asUint8List());
      return (await c.getNextFrame()).image;
    }

    // De varias en varias: todas a la vez piden demasiada memoria.
    for (var k = 0; k < j.length; k += 24) {
      await Future.wait([
        for (final MapEntry(key: n, value: v) in j.skip(k).take(24))
          () async {
            final m = [for (final x in v as List) (x as num).toDouble()];
            _piezas[n] = Estampa._(await lee(n), Rect.fromLTWH(m[0], m[1], m[2], m[3]));
            if (m.length > 4) _sombras[n] = Estampa._(await lee('${n}_s'), Rect.fromLTWH(m[4], m[5], m[6], m[7]));
            _camas[n] = [for (var i = 8; i < m.length; i += 3) (Offset(m[i], m[i + 1]), m[i + 2])];
          }(),
      ]);
    }
  }

  /// `finura` son los píxeles por casilla.
  factory Estampa(String clave, Rect r, double finura, void Function(Canvas c) pinta) => _hechas[clave] ??= () {
        final g = ui.PictureRecorder(), c = Canvas(g);
        c
          ..scale(finura)
          ..translate(-r.left, -r.top);
        pinta(c);
        final f = g.endRecording(), h = f.toImageSync((r.width * finura).ceil(), (r.height * finura).ceil());
        f.dispose();
        return Estampa._(h, r);
      }();

  /// Al volver a la app, la tarjeta gráfica puede haber perdido lo que guardaba: se hace otra vez cuando haga falta.
  static void olvida() => _hechas.clear();

  void pon(Canvas c, Offset o, {double esc = 1, double giro = 0, bool vuelta = false, double alfa = 1, ColorFilter? filtro}) {
    final q = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = filtro
      ..color = Color.fromRGBO(255, 255, 255, alfa), src = Rect.fromLTWH(0, 0, hoja.width.toDouble(), hoja.height.toDouble());
    if (giro == 0 && !vuelta) return c.drawImageRect(hoja, src, Rect.fromLTRB(o.dx + r.left * esc, o.dy + r.top * esc, o.dx + r.right * esc, o.dy + r.bottom * esc), q);
    c.en(o, () => c.drawImageRect(hoja, src, r, q), giro: giro, sx: vuelta ? -esc : esc, sy: esc);
  }
}
