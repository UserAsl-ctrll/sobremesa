/// El mundo de Empalizada visto desde arriba: nieve, pinos negros, casas abiertas y gente que va a lo suyo.
///
/// Casi todo en blanco, negro y azul gris. El color se guarda para lo que importa: el fuego, los interiores,
/// la ropa de cada oficio, la fiebre (verde) y la sangre (roja).
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_reglas.dart';

const nieve = Color(0xFFF1F3F5), nieve2 = Color(0xFFDDE3E9), sombraNieve = Color(0xFFAFC0CC), tintaA = Color(0xFF1A1C29), pizarra = Color(0xFF4B5268), humo = Color(0xFF7D869B), brasa = Color(0xFFE8823A), rojoA = Color(0xFFC62F3B), verdeA = Color(0xFF3F7F58);

/// Cada casilla del mapa son ocho píxeles de dibujo.
const pz = 8.0, ancho = lado * pz;

const _tinte = <String, Color>{
  'k': tintaA, 'w': Color(0xFFFFFFFF), 'g': Color(0xFFA9B1C2), 'd': Color(0xFF666F86), 'n': nieve2, //
  'm': Color(0xFF6B4632), 'M': Color(0xFF94623F), 'l': Color(0xFFC08A57), 'r': rojoA, 'o': brasa, 'y': Color(0xFFFFD27A), 'v': Color(0xFF58A06B), 'V': Color(0xFF2F6B4A), 'b': Color(0xFF4E7FB5), 'B': Color(0xFF8FC0DE), 'p': Color(0xFFE38BA5),
};

/// Una letra, un píxel. En las personas: h pelo, s piel, c ropa, t pantalón.
const _dibujos = <String, List<String>>{
  'gente0': ['..kkk..', '.khhhk.', '.hsssh.', '..sss..', '.ccccc.', 'scccccs', '.ccccc.', '.tt.tt.', '.k...k.'],
  'gente1': ['..kkk..', '.khhhk.', '.hsssh.', '..sss..', '.ccccc.', 's.cccs.', '.ccccc.', '..ttt..', '..k.k..'],
  'menor0': ['..hhh..', '.hsssh.', '..sss..', '.ccccc.', '..ccc..', '..k.k..'],
  'menor1': ['..hhh..', '.hsssh.', '..sss..', '.ccccc.', '..ccc..', '...k...'],
  'cama': ['.......', '.hh....', '.hsccck', '.hscccc', '.hh....'],
  'zombi0': ['..kkk..', '.kddkk.', '.dzzzd.', '..rzz..', 'zzdddzz', '..ddd..', '..dkd..', '.kk.dd.', '.k...k.'],
  'zombi1': ['..kkk..', '.kddkk.', '.dzzzd.', '..rzz..', '.zdddzz', '.zddd..', '..dkd..', '..kdd..', '..k.k..'],
  'lanza': ['.w', '.w', '.M', '.M', '.M', '.M', '.M', '.M'],
  'arco': ['.M.', '.wM', '.wM', '.wM', '.M.'],
  'mosquete': ['....kk', '.kkk..', 'MM....'],
  'pancarta': ['rrrrr', 'rwrwr', 'rrrrr', '..m..', '..m..', '..m..'],
  'antorcha': ['.y.', 'yoy', '.o.', '.m.', '.m.'],
  'tumba': ['..k..', '..k..', 'kkkkk', '..k..', '..k..', '.nkn.', 'nnnnn'],
  'fuego0': ['...o....', '..oo.o..', '..oyo...', '.oyyoo..', '.oyyyo..', 'moyyyomm', '.mmmmm..'],
  'fuego1': ['....o...', '.o.oo...', '...oyo..', '..ooyyo.', '..oyyyo.', 'mmoyyyom', '..mmmmm.'],
  'brasas': ['........', '........', '........', '....g...', '...g.g..', 'mmkokkmm', '.mmmmm..'],
  'tienda': ['.........k........', '........kgk.......', '.......kwggk......', '......kwggddk.....', '.....kwgggdddk....', '....kwggggddddk...', '...kwggggkkddddk..', '..kwggggkkkkddddk.', '.kwggggkkmmkkddddk', 'kwggggkkmMMmkkdddk', 'kkkkkkkkmMMmkkkkkk'],
  'poste': ['..kk....', '.kwwk...', '.kwMk...', '.kMmk...', '.kMmk.kk', '.kMmkkww', '.kMmkkwM', '.kMmkkMm', '.kMmkkMm', '.kMmkkMm', '.kkkkkkk'],
  'poste1': ['........', '........', '..kk....', '.kwwk...', '.kwMk...', '.kMk....', '.kMmk.k.', '.kMmkkwk', '.kMmkkMk', '.kMmkkMm', '.kkkkkkk'],
  'poste2': ['........', '........', '........', '........', '........', '........', '........', '.k......', '.kk...k.', 'kMmk.kMk', '.kk...kk'],
  'jamba': ['.kk.', 'kwwk', 'koyk', 'kMmk', 'kMmk', 'kMmk', 'kMmk', 'kMmk', 'kMmk', 'kMmk', 'kkkk'],
  // Muebles, vistos desde arriba.
  'catre': ['kkkkkkkk', 'kwwbbbbk', 'kwwbbbbk', 'kkkkkkkk'],
  'mesa': ['kkkkkkk', 'klllllk', 'klwlylk', 'kkkkkkk'],
  'yunque': ['kkkkkk.', 'kggggkk', '.kkkk..', '..kk...', '.kkkk..'],
  'horno': ['kkkkk', 'kdddk', 'kdodk', 'koyok', 'kkkkk'],
  'cruz': ['kkkkkkk', 'kwwrwwk', 'kwrrrwk', 'kwwrwwk', 'kkkkkkk'],
  'libros': ['kkkkkkkkk', 'krbvyrgbk', 'krbvyrgbk', 'kkkkkkkkk'],
  'pupitre': ['kkkkk', 'klwlk', 'kkkkk'],
  'saco': ['.kk.', 'kllk', 'klMk', 'kkkk'],
  'barril': ['kkkk', 'kMlk', 'kkkk', 'kMlk', 'kkkk'],
  'pescado': ['kkkkkk', 'kBdBdk', 'kdBdBk', 'kkkkkk'],
  'reja': ['k.k.k.k', 'k.k.k.k', 'kkkkkkk', 'k.k.k.k', 'k.k.k.k'],
  'mata': ['.v.v.v.', 'vVvVvVv', 'mmmmmmm'],
  'piedra': ['..kkkk..', '.kwwggk.', 'kwwgggdk', 'kggggddk', '.kkkkkk.'],
  'barca': ['..kkkkkkkk..', '.kllllllllk.', 'kMlMMllMMlMk', '.kMMMMMMMMk.', '..kkkkkkkk..'],
  'ciervo': ['m.m....', '.mm....', '.Mm....', '.MMMMMn', '..MMMM.', '..m..m.', '..m..m.'],
  // Lo que sale en los bocadillos.
  'fiebre': ['..k....', '.kwk...', '.krk.v.', '.krkv.v', '.krk.v.', 'krrrk..', '.kkk...'],
  'rayo': ['...ooo.', '..oo...', '.oooo..', '...oo..', '..oo...', '..o....', '.......'],
  'amor': ['.rr.rr.', 'rrrrrrr', 'rrrrrrr', '.rrrrr.', '..rrr..', '...r...', '.......'],
  'llanto': ['...b...', '...b...', '..bbb..', '.bbbbb.', '.bBbbb.', '.bbbbb.', '..bbb..'],
  'hambre': ['k.k.k.k', 'k.k.k.k', 'kkk..kk', '.k...k.', '.k...k.', '.k...k.', '.......'],
  'idea': ['..yyy..', '.yyyyy.', '.yyyyy.', '..yyy..', '..ddd..', '..ddd..', '.......'],
  'sangre': ['...r...', '..rr...', '..rrr..', '.rrrrr.', '.rrrrr.', '..rrr..', '.......'],
  'bien': ['.......', '......v', '.....vv', 'v...vv.', 'vv.vv..', '.vvv...', '..v....'],
  'mal': ['.......', 'rr...rr', '.rr.rr.', '..rrr..', '..rrr..', '.rr.rr.', 'rr...rr'],
  'fiesta': ['..kkkkk', '..k...k', '..k...k', '..k...k', 'kkk.kkk', 'kkk.kkk', '.......'],
};

/// La ropa dice el oficio.
const ropa = <Oficio, Color>{
  Oficio.cazador: Color(0xFF7A5B3A), Oficio.pescador: Color(0xFF3E74A8), Oficio.carnicero: Color(0xFFA34B4B), Oficio.lenador: Color(0xFFB5532F), Oficio.constructor: Color(0xFFD9A441), Oficio.herrero: Color(0xFF454A5C), //
  Oficio.guardia: Color(0xFF26304F), Oficio.sanador: Color(0xFFF7F7F7), Oficio.educador: Color(0xFF7D62A8), Oficio.inventor: Color(0xFF2F8C86), Oficio.explorador: Color(0xFF66743C), Oficio.hogar: Color(0xFFD98CA4),
};
const _pelos = [Color(0xFF2A1D18), Color(0xFF5B3824), Color(0xFF8C5A30), Color(0xFFC9974B), Color(0xFF16161C), Color(0xFF7D3A26)], _pieles = [Color(0xFFF2CFB1), Color(0xFFDDAE86), Color(0xFFB07E58), Color(0xFF7C5239)];

class Dibujos {
  static final _hechos = <String, ui.Image>{};
  static ui.Image de(String n) => _hechos[n] ??= _pinta(_dibujos[n]!, _tinte);
  static ui.Image persona(Persona p, {int paso = 0, bool cama = false}) {
    final k = cama ? 'cama' : '${p.menor ? 'menor' : 'gente'}$paso', o = p.oficio, f = p.enferma || p.mordida >= 0;
    return _hechos['$k${p.id % 12}${p.id % 7}${o?.name}$f${p.mayor}${p.rebelde}'] ??= _pinta(_dibujos[k]!, {
      ..._tinte,
      'h': p.rebelde ? rojoA : p.mayor ? const Color(0xFFD5D8DE) : _pelos[p.id * 5 % 7 % 6],
      's': f ? const Color(0xFF9CBF7F) : _pieles[p.id * 3 % 4],
      'c': o == null ? (p.menor ? const Color(0xFFE0B04C) : humo) : ropa[o]!,
      't': const Color(0xFF3A3F52),
    });
  }

  static ui.Image zombi(int paso) => _hechos['z$paso'] ??= _pinta(_dibujos['zombi$paso']!, {..._tinte, 'z': const Color(0xFF86A07C)});
  static ui.Image _pinta(List<String> filas, Map<String, Color> t) {
    final r = ui.PictureRecorder(), c = Canvas(r), q = Paint()..isAntiAlias = false, w = filas.map((f) => f.length).reduce(max);
    for (final (y, f) in filas.indexed) {
      for (var x = 0; x < f.length; x++) {
        if (t[f[x]] case final k?) c.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), q..color = k);
      }
    }
    return r.endRecording().toImageSync(w, filas.length);
  }

  /// Un edificio sin tejado: paredes, suelo de tablas y muebles.
  static ui.Image edificio(Edificio e, {bool obra = false}) => _hechos['e${e.name}$obra'] ??= () {
        if (e == Edificio.tienda && !obra) return de('tienda');
        final (int w, int h, List<(String, int, int)> cosas) = switch (e) {
          Edificio.cabana => (32, 23, [('catre', 3, 4), ('catre', 3, 10), ('catre', 21, 4), ('catre', 21, 10), ('mesa', 13, 7)]),
          Edificio.almacen => (28, 20, [('saco', 3, 4), ('saco', 7, 4), ('barril', 13, 4), ('barril', 18, 4), ('pescado', 3, 11), ('saco', 21, 11)]),
          Edificio.taller => (30, 21, [('horno', 3, 4), ('yunque', 10, 6), ('mesa', 20, 4), ('mesa', 20, 11)]),
          Edificio.enfermeria => (30, 21, [('catre', 3, 4), ('catre', 3, 11), ('cruz', 12, 4), ('catre', 20, 4), ('catre', 20, 11)]),
          Edificio.escuela => (30, 21, [('libros', 4, 4), ('libros', 16, 4), ('pupitre', 4, 11), ('pupitre', 12, 11), ('pupitre', 20, 11)]),
          Edificio.huerto => (28, 20, [('mata', 4, 4), ('mata', 12, 4), ('mata', 19, 4), ('mata', 4, 11), ('mata', 12, 11), ('mata', 19, 11)]),
          Edificio.calabozo => (22, 18, [('reja', 7, 4)]),
          Edificio.torre => (16, 22, [('piedra', 4, 12)]),
          _ => (22, 16, const <(String, int, int)>[]),
        };
        final r = ui.PictureRecorder(), c = Canvas(r), q = Paint()..isAntiAlias = false;
        void caja(double x, double y, double a, double b, Color k) => c.drawRect(Rect.fromLTWH(x, y, a, b), q..color = k);
        final a = w.toDouble(), b = h.toDouble(), huerto = e == Edificio.huerto;
        caja(0, 0, a, b, tintaA);
        caja(1, 1, a - 2, 2, obra ? nieve2 : const Color(0xFFFFFFFF));
        caja(1, 3, a - 2, b - 4, huerto ? const Color(0xFFCDE6E8) : const Color(0xFF5E3527));
        caja(2, 3, a - 4, b - 5, obra ? nieve2 : huerto ? const Color(0xFF8A6A4C) : e == Edificio.calabozo ? pizarra : const Color(0xFFB9743F));
        if (!obra && !huerto) {
          for (var y = 6.0; y < b - 3; y += 3) {
            caja(2, y, a - 4, 1, const Color(0x33401C0C));
            for (var x = 4 + y * 7 % 9; x < a - 3; x += 9) {
              caja(x, y - 2, 1, 2, const Color(0x33401C0C));
            }
          }
        }
        // La puerta.
        caja(a / 2 - 2, b - 2, 5, 2, obra ? nieve2 : const Color(0xFFE2A868));
        if (obra) {
          for (var x = 4.0; x < a - 3; x += 5) {
            caja(x, 4, 1, b - 7, const Color(0xFF94623F));
          }
          caja(2, b / 2, a - 4, 1, const Color(0xFF94623F));
        } else {
          for (final (n, x, y) in cosas) {
            c.drawImage(de(n), Offset(x.toDouble(), y.toDouble()), q);
          }
          if (e == Edificio.torre) {
            caja(3, 4, 10, 7, const Color(0xFF94623F));
            caja(5, 5, 6, 4, tintaA);
          }
        }
        return r.endRecording().toImageSync(w, h);
      }();

  /// Lo que no cambia en toda la partida: nieve, lago, ruinas, caminos y bosque. Se pinta una vez.
  static ui.Image terreno(int semilla) => _hechos['terreno$semilla'] ??= () {
        final z = Random(semilla), r = ui.PictureRecorder(), c = Canvas(r), q = Paint()..isAntiAlias = false;
        void p(double x, double y, Color k, [double a = 1, double b = 1]) => c.drawRect(Rect.fromLTWH(x.floorToDouble(), y.floorToDouble(), a, b), q..color = k);
        p(0, 0, nieve, ancho, ancho);
        for (var k = 0; k < 900; k++) {
          p(z.nextDouble() * ancho, z.nextDouble() * ancho, nieve2, z.nextBool() ? 2 : 1);
        }
        // El lago helado, con su agujero para pescar.
        double borde(double a) => 78 + 9 * sin(a * 3 + 1) + 5 * sin(a * 7);
        const lx = 50.0, ly = 392.0;
        for (var y = -96.0; y < 56; y++) {
          for (var x = -50.0; x < 98; x++) {
            final d = sqrt(x * x * .8 + y * y * 1.5), n = borde(atan2(y, x));
            if (d < n) p(lx + x, ly + y, d > n - 2 ? pizarra : d > n - 5 ? Colors.white : (x * 3 + y * 5) % 37 == 0 ? Colors.white : const Color(0xFFBBD2DF));
          }
        }
        // Lo que quedó de la ciudad.
        for (final (x, y, w, h) in const [(352.0, 44.0, 38.0, 26.0), (396.0, 70.0, 26.0, 22.0), (350.0, 84.0, 24.0, 20.0)]) {
          p(x - 7, y + 5, sombraNieve, w, h);
          p(x, y, tintaA, w, h);
          p(x + 2, y + 2, const Color(0xFF8C93A5), w - 4, h - 4);
          for (var k = 0; k < 26; k++) {
            p(x + 2 + z.nextDouble() * (w - 6), y + 2 + z.nextDouble() * (h - 5), [pizarra, nieve, humo][z.nextInt(3)], 1.0 + z.nextInt(3), 1.0 + z.nextInt(2));
          }
          p(x + w * .3, y - 1, nieve, 7, 5);
          p(x + w - 3, y + h * .5, nieve, 4, 6);
        }
        // Caminos de puntos, como en un mapa dibujado a mano.
        for (final (a, b) in const [(Punto(28, 39), Punto(15, 45)), (Punto(39, 28), Punto(46, 12)), (Punto(28, 17), Punto(28, 7)), (Punto(17, 28), Punto(6, 24)), (Punto(28, 39), Punto(30, 55)), (Punto(39, 28), Punto(55, 31))]) {
          for (var t = 0.0; t < a.a(b); t += .55) {
            final s = a.hacia(b, t);
            p(s.x * pz + sin(t * .8) * 4, s.y * pz + cos(t * .7) * 3, humo);
          }
        }
        // El bosque, de arriba abajo para que los de delante tapen a los de detrás.
        final arboles = <(double, double, int)>[];
        for (var k = 0; k < 1500 && arboles.length < 330; k++) {
          final x = z.nextDouble() * lado, y = z.nextDouble() * lado, s = Punto(x, y), d = s.a(centro);
          if (x > muroA - 2.2 && x < muroB + 2.2 && y > muroA - 1.5 && y < muroB + 3.6) continue;
          if (s.a(const Punto(7, 47)) < 14 || s.a(const Punto(47, 9)) < 7 || s.a(const Punto(45, 45)) < 6) continue;
          if ((x - 28).abs() < 1.6 || (y - 27).abs() < 1.6) continue;
          // Más espeso cuanto más lejos.
          if (z.nextDouble() > (d - 12) / 20) continue;
          arboles.add((x * pz, y * pz, 9 + z.nextInt(14)));
        }
        arboles.sort((a, b) => a.$2.compareTo(b.$2));
        for (final (x, y, h) in arboles) {
          for (var k = 0; k < h; k++) {
            final w = ((h - k) * .32).floorToDouble();
            p(x - k * .55 - w, y + k * .5 - 1, sombraNieve, w * 2 + 1);
          }
        }
        for (final (x, y, h) in arboles) {
          _pino(p, z, x, y, h);
        }
        for (var k = 0; k < 26; k++) {
          final x = z.nextDouble() * (ancho - 10), y = z.nextDouble() * (ancho - 10), s = Punto(x / pz, y / pz);
          if (s.a(centro) < 18 || s.a(const Punto(7, 47)) < 15) continue;
          p(x - 3, y + 4, sombraNieve, 9, 3);
          c.drawImage(de('piedra'), Offset(x.floorToDouble(), y.floorToDouble()), q);
        }
        c.drawImage(de('ciervo'), const Offset(150, 62), q);
        c.drawImage(de('ciervo'), const Offset(404, 262), q);
        return r.endRecording().toImageSync(ancho.toInt(), ancho.toInt());
      }();

  /// Un pino: ramas en dientes de sierra, con nieve en la mitad de los píxeles.
  static void _pino(void Function(double, double, Color, [double, double]) p, Random z, double x, double y, int h) {
    for (var k = 0; k < h; k++) {
      final base = k * .36, w = (base - (k % 4 == 0 ? 2 : k % 4 == 1 ? 1 : 0)).clamp(0, 9).floor() + (k > 2 ? z.nextInt(2) : 0);
      for (var i = -w; i <= w; i++) {
        p(x + i, y - h + k, (i + k) % 2 == 0 || i.abs() == w || z.nextInt(5) == 0 ? tintaA : i < 0 ? Colors.white : pizarra);
      }
    }
    p(x, y, tintaA, 1, 2);
  }
}

/// Lo que se ve: la aldea y desde dónde se mira.
class Mundo extends ChangeNotifier {
  Mundo(this.a, this.semilla);
  final Aldea a;
  final int semilla;

  /// Dónde estaba cada cual antes del último paso, para que ande sin saltos.
  Map<int, Punto> antes = {};
  double parte = 1, reloj = 0;

  /// Centro de la vista, en casillas, y píxeles de pantalla por píxel de dibujo.
  Punto mira = centro;
  double escala = 0;

  /// Casillas que se puede bajar de más, cuando una tarjeta tapa la parte de abajo.
  double margen = 0;
  int elegida = -1;
  void avisa() => notifyListeners();

  void avanza() {
    antes = {for (final p in a.gente) p.id: p.sitio, for (final x in a.zombis) x.id: x.sitio};
    a.tic();
  }

  Punto donde(int id, Punto s) {
    final b = antes[id];
    if (b == null || b.a(s) > 4) return s;
    return Punto(b.x + (s.x - b.x) * parte, b.y + (s.y - b.y) * parte);
  }

  double minima(Size s) => s.shortestSide / ancho;
  void encuadra(Size s) {
    if (escala == 0) escala = max(minima(s), s.shortestSide / (24.5 * pz));
    escala = escala.clamp(minima(s), 6);
    final w = min(lado / 2, s.width / escala / pz / 2), h = min(lado / 2, s.height / escala / pz / 2);
    mira = Punto(mira.x.clamp(w, lado - w), mira.y.clamp(h, lado - h + margen));
  }

  /// De la pantalla al mapa.
  Punto alMapa(Offset o, Size s) => Punto(mira.x + (o.dx - s.width / 2) / escala / pz, mira.y + (o.dy - s.height / 2) / escala / pz);
  Persona? enPunto(Punto q) {
    Persona? r;
    for (final p in a.gente) {
      final d = donde(p.id, p.sitio).a(q);
      if (d < max(1.3, 22 / escala / pz) && (r == null || d < donde(r.id, r.sitio).a(q))) r = p;
    }
    return r;
  }
}

class MapaPintor extends CustomPainter {
  MapaPintor(this.m, {this.quieto = false}) : super(repaint: m);
  final Mundo m;

  /// Sin nieve que cae, para quien pide menos movimiento.
  final bool quieto;
  static final _q = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  bool shouldRepaint(MapaPintor o) => o.m != m;
  @override
  void paint(Canvas c, Size s) {
    m.encuadra(s);
    final a = m.a, e = m.escala, vista = Rect.fromCenter(center: Offset(m.mira.x * pz, m.mira.y * pz), width: s.width / e + 40, height: s.height / e + 60);
    c.save();
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..color = nieve);
    c.translate(s.width / 2, s.height / 2);
    c.scale(e);
    c.translate(-m.mira.x * pz, -m.mira.y * pz);
    c.drawImage(Dibujos.terreno(m.semilla), Offset.zero, _q);
    void pon(ui.Image i, double x, double y) {
      if (vista.contains(Offset(x, y))) c.drawImage(i, Offset((x - i.width / 2).roundToDouble(), (y - i.height).roundToDouble()), _q);
    }

    if (a.sabe(Invento.barca)) pon(Dibujos.de('barca'), 8 * pz, 48.6 * pz);
    for (final t in a.tumbas) {
      pon(Dibujos.de('tumba'), t.x * pz, t.y * pz);
    }
    // El suelo pisado de dentro.
    c.drawRect(const Rect.fromLTRB(muroA * pz, muroA * pz, muroB * pz, muroB * pz), Paint()..color = const Color(0x22A08C78));
    for (final r in const [Rect.fromLTRB(26.9 * pz, muroA * pz, 28.9 * pz, muroB * pz), Rect.fromLTRB(muroA * pz, 27.2 * pz, muroB * pz, 29 * pz)]) {
      c.drawRect(r, Paint()..color = const Color(0x24A07850));
    }

    // Todo lo que tiene altura se pinta por orden de profundidad.
    final cosas = <(double, void Function())>[];
    for (final h in a.casas) {
      final x = h.sitio.x * pz, y = h.sitio.y * pz;
      if (h.que == Edificio.hoguera) {
        final frio = a.madera <= 0;
        cosas.add((y, () => pon(Dibujos.de(frio ? 'brasas' : 'fuego${(m.reloj * 6).floor() % 2}'), x, y + 8)));
        continue;
      }
      final i = Dibujos.edificio(h.que, obra: !h.hecha), b = y + i.height / 2;
      cosas.add((h.que == Edificio.tienda ? b : y - i.height / 2, () {
        c.drawRect(Rect.fromLTWH(x - i.width / 2 - 5, b - i.height * .6, i.width.toDouble(), i.height * .6 + 3), Paint()..color = sombraNieve.withValues(alpha: .7));
        pon(i, x, b);
        if (h.hecha && (h.que == Edificio.cabana || h.que == Edificio.taller) && a.madera > 0 && !quieto) {
          for (var k = 0; k < 3; k++) {
            final t = (m.reloj * .35 + k / 3 + h.parcela * .17) % 1;
            c.drawRect(Rect.fromLTWH(x + i.width / 2 - 6 + sin(t * 5) * 2, y - i.height / 2 - t * 16, 2 + t * 2, 2 + t * 2), Paint()..color = humo.withValues(alpha: .7 * (1 - t)));
          }
        }
      }));
    }
    for (final t in a.muro) {
      final x = t.sitio.x * pz, y = t.sitio.y * pz, puerta = t.sitio.x == 28 || t.sitio.y == 28;
      cosas.add((y + 4, () => pon(Dibujos.de(puerta && !t.roto ? 'jamba' : t.roto ? 'poste2' : t.vida < .5 ? 'poste1' : 'poste'), x, y + 5)));
    }
    final anda = (m.reloj * 5).floor();
    for (final p in a.gente) {
      final s = m.donde(p.id, p.sitio), x = s.x * pz, y = s.y * pz + 4, va = p.destino != null && p.sitio.a(p.destino!) > .2;
      cosas.add((y, () {
        if (p.id == m.elegida) c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 13, height: 6), Paint()..color = brasa..style = PaintingStyle.stroke..strokeWidth = 1.5);
        final cama = !va && (p.hace == Hace.duerme || p.hace == Hace.cama);
        if (!cama) c.drawRect(Rect.fromLTWH(x - 6, y - 1, 7, 2), Paint()..color = sombraNieve);
        final bota = p.hace == Hace.fuego && p.globo == 'fiesta' && anda.isEven ? 2.0 : 0.0;
        pon(Dibujos.persona(p, paso: va || p.hace == Hace.pelea ? (anda + p.id) % 2 : 0, cama: cama), x, y - bota);
        if (p.oficio == Oficio.guardia && !cama && !p.rebelde) {
          final arma = a.mejorArma;
          pon(Dibujos.de(arma == Arma.mosquete ? 'mosquete' : arma == Arma.arco || arma == Arma.ballesta ? 'arco' : 'lanza'), x + 4, y);
        }
        if (p.rebelde) pon(Dibujos.de(a.guerra ? 'antorcha' : 'pancarta'), x + 3, y - 5);
      }));
    }
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio);
      cosas.add((s.y * pz + 4, () => pon(Dibujos.zombi((m.reloj * 2.5 + x.id).floor() % 2), s.x * pz, s.y * pz + 4)));
    }
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }
    for (final (de, al, arma, cuando) in a.disparos) {
      if (cuando < a.paso - 1) continue;
      final f = Offset(de.x * pz, de.y * pz - 2), g = Offset(al.x * pz, al.y * pz - 2);
      c.drawLine(arma == Arma.mosquete ? f : Offset.lerp(f, g, .55)!, g, Paint()..color = arma == Arma.mosquete ? brasa : tintaA..strokeWidth = 1);
      c.drawRect(Rect.fromCenter(center: g, width: 3, height: 3), Paint()..color = rojoA);
    }
    _noche(c, a, vista);
    // Los ojos de los muertos se ven aunque no haya luz.
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio), o = Offset((s.x * pz - 3.5).roundToDouble(), (s.y * pz + 4 - 9).roundToDouble());
      c.drawRect(Rect.fromLTWH(o.dx + 2, o.dy + 2, 1, 1), Paint()..color = rojoA);
      c.drawRect(Rect.fromLTWH(o.dx + 4, o.dy + 2, 1, 1), Paint()..color = rojoA);
      if (e < 1.6) c.drawCircle(Offset(s.x * pz, s.y * pz), 4 / e, Paint()..color = rojoA);
    }
    // Los bocadillos, por encima de la noche: se tienen que leer siempre.
    if (e > 1.2) {
      for (final p in a.gente) {
        final g = p.enferma ? 'fiebre' : p.globoHasta > a.paso ? p.globo : p.mordida >= 0 ? 'sangre' : '';
        if (g.isEmpty) continue;
        final s = m.donde(p.id, p.sitio), x = s.x * pz + 7, y = s.y * pz - 9;
        if (!vista.contains(Offset(x, y))) continue;
        c.drawRect(Rect.fromLTWH(x - 6, y - 10, 11, 11), Paint()..color = tintaA);
        c.drawRect(Rect.fromLTWH(x - 5, y - 9, 9, 9), Paint()..color = Colors.white);
        c.drawImage(Dibujos.de(g), Offset(x - 4, y - 8), _q);
      }
    }
    c.restore();
    if (!quieto) {
      final f = Paint()..color = Colors.white.withValues(alpha: .85), n = a.dia > finInvierno ? 0 : 46;
      for (var k = 0; k < n; k++) {
        final v = 22 + k % 5 * 9, x = (k * 97.3 + m.reloj * 9 + sin(m.reloj + k) * 8) % s.width, y = (k * 53.7 + m.reloj * v) % s.height;
        c.drawRect(Rect.fromLTWH(x, y, 2.0 + k % 2, 2.0 + k % 2), f);
      }
    }
  }

  /// De noche solo se ve lo que alumbra el fuego.
  void _noche(Canvas c, Aldea a, Rect vista) {
    final h = a.hora, n = h >= 21 || h < 5 ? 1.0 : h >= 18 ? (h - 18) / 3 : h < 8 ? (8 - h) / 3 : 0.0;
    if (n <= 0) return;
    c.saveLayer(vista, Paint());
    c.drawRect(vista, Paint()..color = const Color(0xFF111A3C).withValues(alpha: .74 * n));
    void luz(double x, double y, double r, double f) => c.drawCircle(Offset(x, y), r, Paint()..blendMode = BlendMode.dstOut..shader = ui.Gradient.radial(Offset(x, y), r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .6), Colors.transparent], const [0, .45, 1]));
    if (a.madera > 0) {
      luz(28 * pz, 27 * pz, 78 + 2 * sin(m.reloj * 7), .95);
      for (final x in a.casas) {
        if (x.hecha && x.que != Edificio.hoguera) luz(x.sitio.x * pz, x.sitio.y * pz, x.que == Edificio.torre ? 44 : 26, .7);
      }
    }
    for (final p in const [Punto(28, 17), Punto(28, 39), Punto(17, 28), Punto(39, 28)]) {
      luz(p.x * pz, p.y * pz, 24, .6);
    }
    c.restore();
    if (a.madera > 0) {
      c.drawCircle(const Offset(28 * pz, 27.5 * pz), 60, Paint()..blendMode = BlendMode.softLight..shader = ui.Gradient.radial(const Offset(28 * pz, 27.5 * pz), 60, [brasa.withValues(alpha: .8 * n), Colors.transparent]));
    }
  }
}

/// Una persona suelta, para las listas y las fichas.
class Retrato extends StatelessWidget {
  const Retrato(this.p, this.tam, {super.key});
  final Persona p;
  final double tam;
  @override
  Widget build(BuildContext context) => SizedBox(width: tam, height: tam, child: RawImage(image: Dibujos.persona(p), filterQuality: FilterQuality.none, fit: BoxFit.contain, alignment: Alignment.bottomCenter));
}
