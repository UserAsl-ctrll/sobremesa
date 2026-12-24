/// Las huellas de Empalizada: lo que cada cual deja al pasar, por la nieve o por el barro. Quien anda, pisa; y quien sabe mirar, lee.
///
/// Una huella nueva es una línea en `Pisa`: su nombre, en qué se la conoce, lo que mide, cómo anda y su forma. Las formas miran a la
/// derecha y miden 1 de largo. Van todas juntas en una sola imagen, así que pintar mil cuesta lo mismo que pintar una.
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'aldea_pincel.dart';
import 'aldea_reglas.dart';

/// Cómo se reparten al andar: a un lado y a otro, todas en fila, de dos en dos o a saltos de conejo.
enum Marcha { pasos, fila, pares, saltos }

enum Pisa {
  // De aquí.
  bota('', '', .36, Marcha.pasos, _bota),
  muerto('de alguien que arrastra los pies', 'Descalzo, y sin prisa', .4, Marcha.pasos, _pie),
  seta('de raíces', 'Redondas y húmedas. Eso no era un pie', .3, Marcha.pasos, _raiz),
  bicho('de muchas patas', 'Agujeritos a los dos lados, siempre en pareja', .16, Marcha.pares, _garfio),
  // Las que se ven en el juego, y las que solo se ven así.
  ciervo('de ciervo', 'Dos gotas juntas. La punta dice hacia dónde va', .24, Marcha.pasos, _ciervo),
  lobo('de lobo', 'Como de perro, pero más grande y en línea recta', .27, Marcha.fila, _lobo),
  perro('de perro', 'Cuatro dedos, y las uñas se marcan', .2, Marcha.pasos, _perro),
  gallina('de gallina', 'Tres dedos delante y uno corto detrás', .16, Marcha.pasos, _perdiz),
  cabra('de cabra', 'Dos pezuñas abiertas por la punta', .2, Marcha.pasos, _cabra),
  conejo('de conejo', 'Las dos largas son las de atrás, y caen delante', .22, Marcha.saltos, _conejo),
  cuervo('de cuervo', 'Tres dedos delante y uno largo detrás', .17, Marcha.pasos, _cuervo),
  tejon('de tejón', 'Cinco dedos en fila y uñas largas, de cavar', .22, Marcha.pasos, _tejon),
  oso('de oso', 'Pisa con la planta entera, casi como un pie', .46, Marcha.pasos, _oso),
  castor('de castor', 'Dedos largos. La cola borra media huella', .26, Marcha.pasos, _castor),
  gato('de gato', 'Cuatro dedos y ninguna uña: las esconde', .17, Marcha.fila, _gato),
  vaca('de vaca', 'Dos medias lunas anchas', .34, Marcha.pasos, _vaca),
  pato('de pato', 'Los dedos van unidos por una piel', .19, Marcha.pasos, _pato),
  aguila('de águila', 'Dedos gordos y garras largas', .26, Marcha.pasos, _aguila),
  huron('de hurón', 'Cinco dedos, y anda a saltitos', .15, Marcha.pares, _huron),
  zorro('de zorro', 'Una detrás de otra, como por una cuerda', .19, Marcha.fila, _zorro),
  rana('de rana', 'Dedos en punta, de dos en dos', .15, Marcha.pares, _rana),
  jerbo('de jerbo', 'Salta solo con las patas de atrás', .13, Marcha.pares, _jerbo),
  erizo('de erizo', 'Cinco dedos finos y pasos muy cortos', .15, Marcha.pasos, _erizo),
  garza('de garza', 'Un dedo de atrás larguísimo', .3, Marcha.fila, _garza),
  caballo('de caballo', 'Una sola pezuña, redonda', .34, Marcha.pasos, _caballo),
  lince('de lince', 'Como de gato, pero enorme', .3, Marcha.fila, _lince),
  marta('de marta', 'Cinco dedos, con pelo entre ellos', .2, Marcha.pares, _marta),
  alce('de alce', 'La más grande de las de dos pezuñas', .42, Marcha.pasos, _alce),
  raton('de ratón', 'Diminutas y a saltos', .12, Marcha.saltos, _raton),
  nutria('de nutria', 'Cinco dedos redondos. A ratos, patina', .22, Marcha.pares, _nutria),
  buho('de búho', 'Dedos cortos y gordos, con garra', .2, Marcha.pasos, _buho),
  perdiz('de perdiz', 'Tres dedos, y casi nada detrás', .16, Marcha.fila, _perdiz),
  jabali('de jabalí', 'Dos pezuñas, y dos marcas pequeñas detrás', .27, Marcha.pasos, _jabali),
  paloma('de paloma', 'Dedos finos, un poco hacia dentro', .14, Marcha.pasos, _paloma),
  mapache('de mapache', 'Parece una mano pequeña', .2, Marcha.pasos, _mapache),
  rata('de rata', 'Una mano diminuta, de dedos abiertos', .15, Marcha.pasos, _rata),
  gorrion('de gorrión', 'Va a saltos: siempre de dos en dos', .11, Marcha.pares, _gorrion);

  const Pisa(this.nombre, this.senal, this.largo, this.marcha, this.forma);

  /// Va detrás de «Huellas».
  final String nombre;

  /// En qué se la conoce.
  final String senal;

  /// En casillas.
  final double largo;
  final Marcha marcha;
  final Path Function() forma;

  /// Lo que se avanza de una a la siguiente.
  double get zancada => switch (marcha) { Marcha.pasos => largo * 1.25 + .06, Marcha.fila => largo * 1.5 + .06, Marcha.pares => largo * 2.4 + .1, Marcha.saltos => largo * 3 + .15 };

  static Pisa de(Especie e) => values.byName(e.name);
}

/// Las que salen solas por el monte, una mañana sí y otra no.
const _delMonte = [Pisa.tejon, Pisa.oso, Pisa.castor, Pisa.gato, Pisa.pato, Pisa.aguila, Pisa.huron, Pisa.zorro, Pisa.rana, Pisa.erizo, Pisa.garza, Pisa.caballo, Pisa.lince, Pisa.marta, Pisa.alce, Pisa.raton, Pisa.nutria, Pisa.buho, Pisa.perdiz, Pisa.jabali, Pisa.paloma, Pisa.mapache, Pisa.rata, Pisa.gorrion, Pisa.vaca, Pisa.jerbo];

// ---------------------------------------------------------------- Las formas

Path _ovalo(Path p, double x, double y, double rx, double ry, [double giro = 0]) => p..addPath(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2)), Offset(x, y), matrix4: (Matrix4.rotationZ(giro)).storage);

/// Un dedo que se afina, de un punto a otro.
Path _dedo(Path p, double x0, double y0, double x1, double y1, double a, double b) {
  final d = Offset(x1 - x0, y1 - y0), n = Offset(-d.dy, d.dx) / d.distance, o = Offset(x0, y0), z = Offset(x1, y1);
  return p..addPath(blanda([o - d / d.distance * a, o - n * a, o + d * .5 - n * (a + b) * .55, z - n * b, z + d / d.distance * b, z + n * b, o + d * .5 + n * (a + b) * .55, o + n * a]), Offset.zero);
}

/// Una zarpa: la almohadilla, los dedos en abanico y, si se marcan, las uñas.
Path _zarpa({int n = 4, double ancho = .3, double abre = .8, double dedo = .1, double una = 0, double lejos = .5}) {
  final p = blanda([Offset(-.02, 0), Offset(-.08, ancho * .6), Offset(-.3, ancho), Offset(-.46, ancho * .7), const Offset(-.4, 0), Offset(-.46, -ancho * .7), Offset(-.3, -ancho), Offset(-.08, -ancho * .6)]);
  for (var i = 0; i < n; i++) {
    final t = n == 1 ? 0.0 : i / (n - 1) * 2 - 1, g = t * abre, r = lejos * (1 - t.abs() * .12), x = -.24 + cos(g) * r, y = sin(g) * r * 1.02;
    _ovalo(p, x, y, dedo * 1.35, dedo, g * .6);
    if (una > 0) _dedo(p, x + cos(g * .6) * dedo * 1.7, y + sin(g * .6) * dedo * 1.7, x + cos(g * .6) * (dedo * 1.7 + una), y + sin(g * .6) * (dedo * 1.7 + una), .022, .008);
  }
  return p;
}

/// Dos pezuñas. `ancho` es cada mitad; `abre`, lo que se separan; `espolon`, las dos marcas de atrás.
Path _pezuna({double ancho = .24, double abre = .05, double punta = .5, bool espolon = false}) {
  final p = Path(), atras = espolon ? -.3 : -.48;
  for (final s in const [-1.0, 1.0]) {
    p.addPath(blanda([Offset(punta, s * (.05 + abre * 2.4)), Offset(punta * .72, s * (.06 + ancho * .8 + abre)), Offset(.02, s * (.05 + ancho)), Offset(atras, s * (.05 + ancho * .8)), Offset(atras - .02, s * .06), Offset(0, s * (.035 + abre * .5))]), Offset.zero);
    if (espolon) _ovalo(p, -.43, s * (.1 + ancho * .7), .09, .055, s * -.6);
  }
  return p;
}

/// La pata de un pájaro: tres dedos delante y uno detrás.
Path _ave({double g = .035, double abre = .75, double atras = .4, double lado = .52, bool garra = false}) {
  final p = Path();
  for (final (a, l) in [(0.0, .6), (abre, lado), (-abre, lado)]) {
    _dedo(p, -.1, 0, -.1 + cos(a) * l * .92, sin(a) * l, g * 1.2, g * .6);
    if (garra) _dedo(p, -.1 + cos(a) * (l + .06), sin(a) * (l + .06), -.1 + cos(a) * (l + .14), sin(a) * (l + .14), g * .5, g * .15);
  }
  return atras > 0 ? _dedo(p, -.12, 0, -.1 - atras, 0, g, g * .5) : p;
}

/// Una mano: la palma y los dedos largos.
Path _mano({int n = 5, double palma = .17, double abre = 1.1, double g = .04, double largo = .42, bool una = true}) {
  final p = Path();
  _ovalo(p, -.26, 0, palma * 1.25, palma);
  for (var i = 0; i < n; i++) {
    final a = (i / (n - 1) * 2 - 1) * abre, x = -.2 + cos(a) * palma * .8, y = sin(a) * palma * .9, l = largo * (1 - (a / abre).abs() * .25);
    _dedo(p, x, y, x + cos(a * .8) * l, y + sin(a * .8) * l, g * 1.3, g);
    if (una) _ovalo(p, x + cos(a * .8) * (l + .11), y + sin(a * .8) * (l + .11), .03, .02, a * .8);
  }
  return p;
}

Path _bota() => Path()
  ..addPath(blanda(const [Offset(.5, -.02), Offset(.44, .17), Offset(.2, .22), Offset(-.06, .15), Offset(-.1, 0), Offset(-.06, -.13), Offset(.2, -.18), Offset(.42, -.14)]), Offset.zero)
  ..addPath(blanda(const [Offset(-.21, -.1), Offset(-.2, .12), Offset(-.36, .15), Offset(-.5, .06), Offset(-.5, -.07), Offset(-.36, -.13)]), Offset.zero);
Path _pie() {
  final p = blanda(const [Offset(.28, -.16), Offset(.3, .12), Offset(.06, .15), Offset(-.2, .08), Offset(-.44, .12), Offset(-.5, 0), Offset(-.42, -.12), Offset(-.1, -.1)]);
  for (final (x, y, r) in const [(.44, -.13, .065), (.45, -.03, .05), (.42, .05, .045), (.38, .12, .04), (.32, .18, .036)]) {
    _ovalo(p, x, y, r * 1.1, r);
  }
  return _dedo(p, -.52, .03, -.95, .06, .06, .02);
}

Path _raiz() {
  final p = Path();
  _ovalo(p, 0, 0, .26, .24);
  for (var i = 0; i < 7; i++) {
    final a = i * .9 + .3, l = .4 + .1 * (i % 3);
    _dedo(p, cos(a) * .2, sin(a) * .2, cos(a + .2) * l, sin(a + .2) * l, .06, .02);
  }
  return p;
}

Path _garfio() => _dedo(_ovalo(Path(), -.2, 0, .2, .13), -.1, 0, .5, .16, .09, .03);
Path _ciervo() => _pezuna(ancho: .25, abre: .035);
Path _lobo() => _zarpa(ancho: .23, abre: .62, dedo: .095, una: .1, lejos: .5);
Path _perro() => _zarpa(ancho: .28, abre: .78, dedo: .105, una: .07);
Path _cabra() => _pezuna(ancho: .2, abre: .09, punta: .46);
Path _conejo() {
  final p = blanda(const [Offset(.2, 0), Offset(.12, .13), Offset(-.15, .12), Offset(-.45, .08), Offset(-.5, 0), Offset(-.45, -.08), Offset(-.15, -.12), Offset(.12, -.13)]);
  for (final (x, y) in const [(.24, -.16), (.36, -.06), (.36, .06), (.24, .16)]) {
    _ovalo(p, x, y, .075, .055);
  }
  return p;
}

Path _cuervo() => _ave(g: .04, abre: .55, atras: .42, garra: true);
Path _tejon() => _zarpa(n: 5, ancho: .3, abre: .95, dedo: .075, una: .14, lejos: .4);
Path _oso() {
  final p = blanda(const [Offset(.12, 0), Offset(.1, .3), Offset(-.2, .4), Offset(-.46, .28), Offset(-.5, 0), Offset(-.46, -.28), Offset(-.2, -.4), Offset(.1, -.3)]);
  for (var i = 0; i < 5; i++) {
    final t = i / 2 - 1, y = t * .36, x = .27 - t * t * .1;
    _ovalo(p, x, y, .095, .075, t * .3);
    _ovalo(p, x + .16, y * 1.04, .04, .024, t * .3);
  }
  return p;
}

Path _castor() => _mano(palma: .15, abre: .75, g: .045, largo: .46);
Path _gato() => _zarpa(ancho: .29, abre: .85, dedo: .11, lejos: .48);
Path _vaca() => _pezuna(ancho: .36, abre: .05, punta: .46);
Path _pato() => blanda(const [Offset(-.5, 0), Offset(-.1, .16), Offset(.34, .46), Offset(.26, .2), Offset(.5, 0), Offset(.26, -.2), Offset(.34, -.46), Offset(-.1, -.16)]);
Path _aguila() => _ave(g: .085, abre: .62, atras: .36, garra: true);
Path _huron() => _zarpa(n: 5, ancho: .24, abre: 1.05, dedo: .075, una: .05, lejos: .46);
Path _zorro() => _zarpa(ancho: .2, abre: .6, dedo: .09, una: .1, lejos: .48);
Path _rana() => _mano(n: 4, palma: .16, abre: .7, g: .05, largo: .3, una: false);
Path _jerbo() => _zarpa(ancho: .22, abre: .5, dedo: .06, una: .08, lejos: .42);
Path _erizo() => _mano(palma: .13, abre: .8, g: .035, largo: .36);
Path _garza() => _ave(g: .032, abre: .7, atras: .42, garra: true);
Path _caballo() => Path()
  ..fillType = PathFillType.evenOdd
  ..addPath(blanda(const [Offset(.5, 0), Offset(.42, .34), Offset(.05, .46), Offset(-.4, .4), Offset(-.48, .2), Offset(-.34, .16), Offset(0, .2), Offset(.18, .12), Offset(.24, 0), Offset(.18, -.12), Offset(0, -.2), Offset(-.34, -.16), Offset(-.48, -.2), Offset(-.4, -.4), Offset(.05, -.46), Offset(.42, -.34)]), Offset.zero);
Path _lince() => _zarpa(ancho: .26, abre: .85, dedo: .105, una: 0, lejos: .52);
Path _marta() => _zarpa(n: 5, ancho: .26, abre: 1.0, dedo: .07, una: .08, lejos: .46);
Path _alce() => _pezuna(ancho: .32, abre: .02, punta: .5, espolon: true);
Path _raton() => _mano(palma: .15, abre: 1.0, g: .045, largo: .26);
Path _nutria() => _zarpa(n: 5, ancho: .27, abre: 1.05, dedo: .1, lejos: .48);
Path _buho() => _ave(g: .08, abre: .5, atras: .3, garra: true);
Path _perdiz() => _ave(g: .055, abre: .85, atras: .22);
Path _jabali() => _pezuna(ancho: .21, abre: .07, espolon: true);
Path _paloma() => _ave(g: .035, abre: .95, atras: .4);
Path _mapache() => _mano(palma: .2, abre: 1.0, g: .06, largo: .32);
Path _rata() => _mano(palma: .15, abre: 1.05, g: .055, largo: .34, una: false);
Path _gorrion() => _ave(g: .032, abre: .5, atras: .42);

// ---------------------------------------------------------------- Pisar y pintar

/// Una pisada. `nace` y `muere` van en pasos del reloj de la aldea.
class Pisada {
  const Pisada(this.que, this.o, this.giro, this.esc, this.nace, this.muere, this.rastro);
  final Pisa que;
  final Offset o;
  final double giro, esc, nace, muere;

  /// De qué rastro es: así se sabe hacia dónde iba.
  final int rastro;
}

const _lado = 64.0, _columnas = 8;

/// Todas las formas en una hoja, en blanco. Cada una en su cuadro, con el centro en medio.
Estampa get _hoja => Estampa('huellas', Rect.fromLTWH(0, 0, _columnas * _lado, (Pisa.values.length / _columnas).ceil() * _lado), 1, (c) {
      for (final h in Pisa.values) {
        c.en(Offset((h.index % _columnas + .5) * _lado, (h.index ~/ _columnas + .5) * _lado), () => c.drawPath(h.forma(), Paint()..color = Colors.white), sx: _lado * (h == Pisa.muerto ? .5 : .72));
      }
    });

/// Pinta un puñado de pisadas: el hueco y, al otro lado de la luz, el borde que lo levanta. `alfa` dice cuánto queda de cada una.
void pintaHuellas(Canvas c, Iterable<Pisada> l, bool nieve, double Function(Pisada) alfa) {
  final n = l.length;
  if (n == 0) return;
  final t = Float32List(n * 4), r = Float32List(n * 4), luz = Int32List(n), hueco = Int32List(n), borde = Float32List(n * 4);
  var k = 0;
  for (final p in l) {
    final a = alfa(p).clamp(0.0, 1.0);
    if (a <= 0) continue;
    final e = p.que.largo * p.esc / (_lado * (p.que == Pisa.muerto ? .5 : .72)), co = cos(p.giro) * e, se = sin(p.giro) * e, x = (p.que.index % _columnas) * _lado, y = (p.que.index ~/ _columnas) * _lado;
    final j = k * 4, dx = p.o.dx - (co - se) * _lado / 2, dy = p.o.dy - (se + co) * _lado / 2, d = .01 + p.que.largo * p.esc * .035;
    t.setAll(j, [co, se, dx, dy]);
    borde.setAll(j, [co, se, dx - d, dy + d]);
    r.setAll(j, [x, y, x + _lado, y + _lado]);
    luz[k] = Colors.white.withValues(alpha: a * (nieve ? .9 : .3)).toARGB32();
    hueco[k] = (nieve ? const Color(0xFF4C6186) : const Color(0xFF33231A)).withValues(alpha: a * (nieve ? .85 : .72)).toARGB32();
    k++;
  }
  final h = _hoja.hoja, q = Paint()..filterQuality = FilterQuality.medium;
  c
    ..drawRawAtlas(h, Float32List.sublistView(borde, 0, k * 4), Float32List.sublistView(r, 0, k * 4), Int32List.sublistView(luz, 0, k), BlendMode.modulate, null, q)
    ..drawRawAtlas(h, Float32List.sublistView(t, 0, k * 4), Float32List.sublistView(r, 0, k * 4), Int32List.sublistView(hueco, 0, k), BlendMode.modulate, null, q);
}

/// Un camino de huellas por esos puntos, ya hecho. `sigue` es por dónde va el pie, si viene de antes.
List<Pisada> camina(Pisa que, List<Offset> l, {double esc = 1, double nace = 0, double hasta = 0, double muere = double.infinity, int rastro = 0, (double, int) sigue = (0, 0), void Function(double, int)? queda}) {
  final r = <Pisada>[];
  var (lleva, pie) = sigue;
  final todo = [for (var k = 1; k < l.length; k++) (l[k] - l[k - 1]).distance].fold(0.0, (a, b) => a + b), z = que.zancada * esc;
  var hecho = 0.0;
  for (var k = 1; k < l.length; k++) {
    final v = l[k] - l[k - 1], d = v.distance;
    if (d < .001) continue;
    final u = v / d, n = Offset(-u.dy, u.dx), g = v.direction;
    var s = z - lleva;
    while (s <= d) {
      final o = l[k - 1] + u * s, t = nace + (hasta - nace) * (hecho + s) / todo, m = que.largo * esc, tiembla = azarDe(pie + rastro * 31, que.index);
      void pon(double x, double y, double e, [double tuerce = 0]) => r.add(Pisada(que, o + u * x + n * y, g + tuerce, esc * e, t, muere + t, rastro));
      final lado = pie.isEven ? 1.0 : -1.0;
      switch (que.marcha) {
        case Marcha.pasos:
          pon((tiembla - .5) * m * .3, lado * (.03 + m * .36), 1, lado * .1 + (tiembla - .5) * .22);
        case Marcha.fila:
          pon((tiembla - .5) * m * .2, lado * m * .1, 1, (tiembla - .5) * .16);
        case Marcha.pares:
          pon(m * .12, m * .5, 1, .12);
          pon(-m * .06, -m * .5, 1, -.12);
        case Marcha.saltos:
          pon(m * .5, m * .36, 1, .08);
          pon(m * .5, -m * .36, 1, -.08);
          pon(-m * .6, m * .06, .55);
          pon(-m * 1.15, -m * .1, .55);
      }
      pie++;
      s += z;
    }
    lleva = d - (s - z);
    hecho += d;
  }
  queda?.call(lleva, pie);
  return r;
}

/// Lo que se ha pisado hace poco, y los rastros que amanecen por el monte.
class Huellas {
  /// Como mucho, estas. Se van las más viejas.
  static const tope = 1500;
  final _vivas = <Pisada>[], _pies = <int, (double, int)>{};
  List<Pisada> _monte = const [];
  int _dia = -1;
  int get cuantas => _vivas.length;

  /// Alguien (`id`) ha ido de `de` a `al` entre un paso y el siguiente. `dura`, en pasos.
  void anda(int id, Pisa que, Offset de, Offset al, double paso, double dura, {double esc = 1}) => _vivas.addAll(camina(que, [de, al], esc: esc, nace: paso, hasta: paso + 1, muere: dura, rastro: id, sigue: _pies[id] ?? (0, id), queda: (x, k) => _pies[id] = (x, k)));

  void limpia(double paso) {
    _vivas.removeWhere((p) => p.muere < paso);
    if (_vivas.length > tope) _vivas.removeRange(0, _vivas.length - tope);
  }

  /// Cada mañana, tres rastros nuevos por fuera del muro. `cabe` dice si se puede pisar ahí.
  void amanece(int semilla, int dia, double radio, bool Function(Offset) cabe) {
    if (dia == _dia) return;
    _dia = dia;
    final z = Random(semilla * 977 + dia * 31), r = <Pisada>[], ya = <Pisa>{};
    for (var n = 0; n < 24 && ya.length < 3; n++) {
      final que = _delMonte[z.nextInt(_delMonte.length)], g = z.nextDouble() * 2 * pi;
      if (ya.contains(que)) continue;
      var o = const Offset(28, 28) + Offset.fromDirection(g, radio + 2.5 + z.nextDouble() * 5), rumbo = g + (z.nextBool() ? 1.6 : -1.6) + z.nextDouble() * .6;
      final giro = (z.nextDouble() - .5) * .16, l = <Offset>[];
      while (l.length < 26 && cabe(o)) {
        l.add(o);
        rumbo += giro + (z.nextDouble() - .5) * .35;
        o += Offset.fromDirection(rumbo, .55);
      }
      if (l.length < 9) continue;
      ya.add(que);
      r.addAll(camina(que, l, rastro: -1000 - ya.length));
    }
    _monte = r;
  }

  void pinta(Canvas c, double ahora, bool nieve, bool Function(Offset) ve) => pintaHuellas(c, [for (final p in _monte) if (ve(p.o)) p, for (final p in _vivas) if (p.nace <= ahora && ve(p.o)) p], nieve, (p) => p.muere.isInfinite ? .85 : ((p.muere - ahora) / (p.muere - p.nace) * 1.6));

  /// La pisada que hay en un punto, si es de un animal o de algo peor. De quién es una bota se averigua hablando.
  Pisada? en(Offset o, double cerca, double ahora) {
    Pisada? r;
    var m = cerca;
    for (final p in _monte.followedBy(_vivas)) {
      final d = (p.o - o).distance;
      if (p.que != Pisa.bota && p.nace <= ahora && d < m) {
        m = d;
        r = p;
      }
    }
    return r;
  }

  /// Lo que cuenta una huella: de quién es, hacia dónde va, de cuándo y en qué se conoce. `agua` dice si hay río o lago en un punto.
  static String cuenta(Pisada p, double ahora, bool Function(Offset) agua) {
    final u = Offset.fromDirection(p.giro), casa = const Offset(28, 28) - p.o, frente = (u.dx * casa.dx + u.dy * casa.dy) / max(.1, casa.distance);
    final moja = [for (var k = 1; k < 9; k++) agua(p.o + u * (k * 1.5))].contains(true), hace = p.muere.isInfinite ? 99.0 : ahora - p.nace;
    final van = frente > .6 ? 'Van hacia la aldea' : moja ? 'Van hacia el agua' : frente < -.35 ? 'Van hacia el bosque' : 'Rodean la aldea';
    return 'Huellas ${p.que.nombre}. $van, ${hace > 48 ? 'de esta noche' : hace > 9 ? 'de hace unas horas' : 'recién hechas'}.\n${p.que.senal}.';
  }
}
