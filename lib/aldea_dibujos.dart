/// Los dibujos de Empalizada: gente, zombis, edificios, barcos y máquinas. Todo hecho aquí, píxel a píxel.
///
/// Una letra es un píxel. La gente se monta por capas (piernas, ropa, cabeza, gorro, herramienta) y el contorno
/// de tinta se pone solo. Para un oficio nuevo basta una línea en `ropa`, `_gorros` y `_utiles`.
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
  'm': Color(0xFF6B4632), 'M': Color(0xFF94623F), 'l': Color(0xFFC08A57), 'r': rojoA, 'R': Color(0xFF8E2230), 'o': brasa, 'y': Color(0xFFFFD27A), 'Y': Color(0xFFE0A63E), 'v': Color(0xFF58A06B), 'V': Color(0xFF2F6B4A), 'b': Color(0xFF4E7FB5), 'B': Color(0xFF8FC0DE), 'p': Color(0xFFE38BA5), 'P': Color(0xFF7D62A8), 'x': Color(0xFFE9DFC8), 'X': Color(0xFFB9AC92),
};

/// La ropa dice el oficio.
const ropa = <Oficio, Color>{
  Oficio.cazador: Color(0xFF8A6238), Oficio.pescador: Color(0xFF3E74A8), Oficio.carnicero: Color(0xFFA34B4B), Oficio.lenador: Color(0xFFC2512F), Oficio.constructor: Color(0xFFD9A441), Oficio.herrero: Color(0xFF565C72), //
  Oficio.guardia: Color(0xFF34477F), Oficio.sanador: Color(0xFFE9EDF2), Oficio.educador: Color(0xFF7D62A8), Oficio.inventor: Color(0xFF2F8C86), Oficio.explorador: Color(0xFF6C8A3A), Oficio.hogar: Color(0xFFD98CA4),
};
const _pelos = [Color(0xFF33221C), Color(0xFF6B4229), Color(0xFF9C6636), Color(0xFFD6A558), Color(0xFF24242E), Color(0xFF8F402B)], _pieles = [Color(0xFFF2CFB1), Color(0xFFDDAE86), Color(0xFFB07E58), Color(0xFF7C5239)];

/// Gorros: dibujo y sitio respecto a la cabeza.
const _gorros = <Oficio, (List<String>, int, int)>{
  Oficio.cazador: (['..MMMM..', '.MlMMMM.', 'mmmmmmmm', 'mm......', 'mm......'], -1, -1),
  Oficio.pescador: (['...yyyy...', '..yyyyyy..', 'YYYYYYYYYY'], -2, -1),
  Oficio.carnicero: (['.wwwww.', '.wwwwn.', '.wwwwn.'], 0, -2),
  Oficio.lenador: (['..ww...', '.rrrrr.', 'rrrrrrr', 'RRRRRRR'], 0, -2),
  Oficio.constructor: (['...ll....', '..lyyll..', 'llllllllM'], -1, -1),
  Oficio.herrero: (['kddddk.', 'dddddd.', 'd......'], 0, 0),
  Oficio.guardia: (['..rrr..', '...r...', '.gwgggg', 'gwggggd', 'gg....d', 'gg.....'], 0, -2),
  Oficio.sanador: (['.wwwww.', 'wwwwrww', 'wwwrrrw', 'ww..r..', 'ww.....', 'www....'], 0, -1),
  Oficio.educador: (['..PPPPP.', 'PPPPPPPP', '.PPP....'], -1, -1),
  Oficio.inventor: (['.......', 'YYYYYYY', '..YBYBY'], 0, 0),
  Oficio.explorador: (['..vvvv..', '.vvvvvv.', 'Vvvvvvvv', 'Vvv.....', 'Vvv.....', 'VVv.....'], -1, -1),
  Oficio.hogar: (['.ppppp.', 'pppwppp', 'ppp....', 'pp.....'], 0, 0),
};

/// Herramientas en vertical, con el mango abajo. Tumbadas, se giran solas.
const _utiles = <Oficio, List<String>>{
  Oficio.cazador: ['.M.', '.wM', '.w.M', '.w.M', '.w.M', '.wM', '.M.'],
  Oficio.pescador: ['MB..', 'M.B.', 'M.B.', 'M..B', 'M..b', 'M', 'M', 'M', 'M'],
  Oficio.carnicero: ['gwg', 'gwg', 'gwg', '.m', '.m'],
  Oficio.lenador: ['.Mgg', '.Mggw', '.Mgg', '.M', '.M', '.M', '.M'],
  Oficio.constructor: ['dggd', 'dggd', '.M', '.M', '.M', '.M'],
  Oficio.herrero: ['kddd', 'kdddd', 'kddd', '.M', '.M', '.M'],
  Oficio.sanador: ['.r.', 'rrr', '.r.', 'www', 'www'],
  Oficio.educador: ['rrwr', 'rrwr', 'rrwr'],
  Oficio.inventor: ['.yy.', 'ywwy', 'yBBy', '.gg.'],
  Oficio.explorador: ['.kk.', 'kook', 'kyyk', 'kook', '.kk.'],
  Oficio.hogar: ['gddddg', '.dddd.', '.dddd.'],
};
const _armas = <Arma, List<String>>{
  Arma.palo: ['MM', 'lM', 'MM', '.M', '.M', '.M'],
  Arma.cuchillo: ['w', 'w', 'g', 'g', 'm'],
  Arma.lanza: ['.w.', 'wwg', '.g.', '.M', '.M', '.M', '.M', '.M', '.M', '.M', '.M'],
  Arma.hacha: ['wgMgw', 'wgMgw', '..M', '..M', '..M', '..M'],
  Arma.arco: ['.M.', '.wM', '.w.M', '.w.M', '.w.M', '.w.M', '.w.M', '.wM', '.M.'],
  Arma.ballesta: ['w.g.w', 'MMgMM', '..M', '..M', '..m', '..m'],
  Arma.mosquete: ['g', 'd', 'd', 'd', 'd', 'dM', 'MM', 'MM', 'm'],
};

const _cara = ['.hhhhh.', 'hhhhhhh', 'hhhssss', 'hhsesef', 'hhsssss', '.hSsss.'], _nuca = ['.hhhhh.', 'hhhhhhh', 'hhhhhhh', 'hhhhhhh', 'hhhhhhh', '.hhhhh.'];
const _torso = ['.CccccL', 'CCccccL', 'CCcccLL', 'CCccccL', '.jjjjjj'], _tunica = ['.CccccL', '.CccccL', '.CccccL', '.q..q..'];
const _piernas = <List<String>>[
  ['.tt.tt.', '.tt.tt.', '.tt.tt.', '.qq.qqq'],
  ['.tttt..', 'tt.ttt.', 'tt..ttt', 'qq...qq'],
  ['..tttt.', '..ttt..', '.ttttt.', '.qq.qq.'],
];

/// Lo que se dibuja entero, letra a letra.
const _dibujos = <String, List<String>>{
  'cama': ['..hhh...........', '.hhsssccccccccc.', '.hhssscccccLcccc', '.hhssscccccccccc', '..hhh.CCCCCCCCC.'],
  'pancarta': ['rrrrrrrrr', 'rwwrwrwwr', 'rwrrwrwrr', 'rrrrrrrrr', '....m....', '....m....', '....m....', '....m....'],
  'antorcha': ['..y..', '.yoy.', '.oyo.', '..o..', '..m..', '..m..', '..m..', '..m..'],
  'bruto0': ['......kddddk......', '.....kddddddk.....', '.....zzzzzzzz.....', '.....zezzzezz.....', '.....zzzkkkzz.....', '...DDDzkwkwkDDD...', '..DDDDDzzzzDDDDD..', '.zDDDDDDDDDDDDDDz.', '.zzDDrDDDDDDDDDzz.', '.zzDDrrDDDDDDDDzz.', '.zz.DDrDDDDDDD.zz.', '.zz.DDDDDDDDDD.zz.', 'zzz.mmmmmmmmmm.zzz', 'zzz.tttt..tttt.zzz', '....tttt..tttt....', '....tttt..tttt....', '....qqqq..qqqqq...'],
  'bruto1': ['......kddddk......', '.....kddddddk.....', '.....zzzzzzzz.....', '.....zezzzezz.....', '.....zzzkkkzz.....', '...DDDzkwkwkDDDzz.', '..DDDDDzzzzDDDDzzz', '.zDDDDDDDDDDDDDzzz', '.zzDDrDDDDDDDDDDz.', '.zzDDrrDDDDDDDDDD.', '.zz.DDrDDDDDDD....', 'zzz.DDDDDDDDDD....', 'zzz.mmmmmmmmmm....', '....tttttttttt....', '...tttt...tttt....', '...tttt...tttt....', '..qqqq....qqqqq...'],
  'tumba': ['...n...', '..ggg..', '.gwggd.', '.gkgkd.', '.ggggd.', '.gkkgd.', '.ggggd.', 'nnnnnnn'],
  'fuego0': ['.....o......', '....oo..o...', '..o.oyo.o...', '..ooyyoo....', '.ooyyyyoo...', '.oyywwyyo...', '.oyywwyyo...', 'MMooyyooMMM.', '.mMMMMMMm...', 'gd.mmmm.gdgd'],
  'fuego1': ['......o.....', '...o.oo.....', '...o.oyo....', '...ooyyo.o..', '..ooyyyyoo..', '..oyywwyyo..', '..oyywwyyo..', 'MMMooyyooMM.', '.mMMMMMMm...', 'gd.mmmm.gdgd'],
  'brasas': ['....g.......', '...g.g......', '....g.......', '............', '............', '............', '....k.o.....', 'MMkkokkkkMM.', '.mMkkkkMm...', 'gd.mmmm.gdgd'],
  'poste': ['...ll...', '..lMMm..', '..lMMm..', '.nlMMmn.', '..lMMm..', '..lMMm..', '..lMMm..', '..lMMm..', 'llllllll', 'MMMMMMMM', '..lMMm..', '..lMMm..', '..lMMm..', '..lMMm..'],
  'poste1': ['........', '........', '........', '...l....', '..lM.m..', '..lMMm..', '..lMMm..', '..lMMm..', 'lll.llll', 'MM..MMMM', '..lMMm..', '..lMMm..', '..lMMm..', '..lMMm..'],
  'poste2': ['..l.....', '..lM..m.', 'M.lMMm..', '.MlMMmMM'],
  'jamba': ['..yy..', '.yooy.', '..yy..', '.lMMm.', '.lMMm.', '.lMMm.', '.lMMm.', 'lllllm', '.lMMm.', '.lMMm.', '.lMMm.', '.lMMm.', '.lMMm.', '.lMMm.', '.lMMm.', '.lMMm.'],
  // Barcos: balsa, bote y velero.
  'barco0': ['......................', 'lMlMlMlMlMlMlM', 'MmMmMmMmMmMmMm', 'lMlMlMlMlMlMlM', 'mmmmmmmmmmmmmm'],
  'barco1': ['ll................ll', 'lMl.l..........l.lMl', '.MMlMlllllllllMlMMM.', '.mMMMMMMMMMMMMMMMMm.', '..mmMmmMmmMmmMmmMm..', '...mmmmmmmmmmmmmm...'],
  'barco2': ['..........rrrrr.......', '..........Mrrr........', '..........M...........', '.....xxxxxMxxxxxx.....', '.....xxxxxMxxxxxx.....', '.....xxxxxMxxxxxX.....', '.....xrrrrMrrrrrX.....', '.....xxxxxMxxxxxX.....', '......xxxxMxxxxX......', '......XXXXMXXXXX......', '..........M...........', 'll........M.........ll', 'lMl.......M........lMl', '.MMlllllllllllllllMMM.', '.mMMkMMMkMMMkMMMkMMMm.', '..mmMmmmMmmmMmmmMmmm..', '...mmmmmmmmmmmmmmmm...'],
  // Trineo de carga, y las máquinas de cada época junto a las puertas.
  'trineo': ['...mMm..mMm......', '..mMlMmmMlMm...l.', '..mMMMmmMMMm..l..', 'lllllllllllllll..', '.M...M...M...M...', '.ddddddddddddddd.', '..............dd.'],
  'maquina0': ['.........gg..', '........gddg.', '.......M.gg..', '......M......', '.....M.......', '...lMl.......', '..lMMMl......', 'lllMlMlllll..', 'mMMMMMMMMMm..', '.kddk..kddk..', '..kk....kk...'],
  'maquina1': ['l...........l', 'Ml....g....lM', '.Ml..www..lM.', '..MlllgllllM.', '..w...M...w..', '...ww.M.ww...', '.....wMw.....', '....lMMMl....', '...lM.M.Ml...', '..mM..M..Mm..'],
  'maquina2': ['............ddd..', '.........dddgggd.', '......dddggggddk.', '...dddgggggddd...', '..dgggggddddm....', '..dggdddMMMMm....', '...ddMMkkkMMm....', '..lMMMkMlMkMMMm..', '.......klklk.....', '.......kMlMk.....', '........kkk......'],
  // Muebles, vistos desde arriba.
  'catre': ['kkkkkkkk', 'kwwbbbbk', 'kwwbbbbk', 'kkkkkkkk'],
  'mesa': ['kkkkkkk', 'klllllk', 'klwlylk', 'kkkkkkk'],
  'yunque': ['kkkkkk.', 'kggggkk', '.kkkk..', '..kk...', '.kkkk..'],
  'horno': ['kkkkk', 'kdddk', 'kdodk', 'koyok', 'kkkkk'],
  'cruz': ['kkkkkkk', 'kwwrwwk', 'kwrrrwk', 'kwwrwwk', 'kkkkkkk'],
  'libros': ['kkkkkkkkk', 'krbvyrgbk', 'krbvyrgbk', 'kkkkkkkkk'],
  'pupitre': ['kkkkk', 'klwlk', 'kkkkk'],
  'saco': ['.kk.', 'kllk', 'klMk', 'kkkk'],
  'barril': ['.kkkk.', 'kMllMk', 'kddddk', 'kMllMk', 'kddddk', '.kkkk.'],
  'pescado': ['kkkkkk', 'kBdBdk', 'kdBdBk', 'kkkkkk'],
  'mata': ['.v.v.', 'vVvVv', '.vVv.', 'mmmmm'],
  'reja': ['g.g.g.g.', 'g.g.g.g.', 'g.g.g.g.', 'gggggggg'],
  'piedra': ['..kkkk..', '.kwwggk.', 'kwwgggdk', 'kggggddk', '.kkkkkk.'],
  'ciervo': ['m.m......', '.mm.m....', '..mm.....', '.MMm.....', 'kMMMMMMMn', '..MMMMMM.', '..MlllMM.', '..m.m.m.m', '..m.m.m.m'],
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

/// Los que llevan contorno de tinta.
const _conContorno = {'cama', 'pancarta', 'bruto0', 'bruto1', 'tumba', 'poste', 'poste1', 'poste2', 'jamba', 'barco0', 'barco1', 'barco2', 'trineo', 'maquina0', 'maquina1', 'maquina2', 'ciervo'};

const _nieve = nieve, _nieve2 = nieve2, _sombra = sombraNieve;
Color _mas(Color c, double n) => Color.lerp(c, n > 0 ? Colors.white : tintaA, n.abs())!;
List<String> _tumba(List<String> l) {
  final w = l.map((f) => f.length).reduce(max);
  return [for (var x = 0; x < w; x++) [for (final f in l.reversed) x < f.length ? f[x] : '.'].join()];
}

/// Una hoja de píxeles donde se pinta antes de hacer la imagen.
class Lienzo {
  Lienzo(this.w, this.h) : _p = List.filled(w * h, null);
  final int w, h;
  final List<Color?> _p;
  void punto(num x, num y, Color? k) {
    final a = x.floor(), b = y.floor();
    if (a >= 0 && b >= 0 && a < w && b < h) _p[b * w + a] = k;
  }

  void caja(num x, num y, num a, num b, Color? k) {
    for (var j = 0; j < b; j++) {
      for (var i = 0; i < a; i++) {
        punto(x + i, y + j, k);
      }
    }
  }

  void pon(List<String> filas, int x, int y, [Map<String, Color> t = _tinte]) {
    for (final (j, f) in filas.indexed) {
      for (var i = 0; i < f.length; i++) {
        if (t[f[i]] case final k?) punto(x + i, y + j, k);
      }
    }
  }

  void contorno() {
    final antes = [..._p];
    bool hay(int x, int y) => x >= 0 && y >= 0 && x < w && y < h && antes[y * w + x] != null;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (!hay(x, y) && (hay(x - 1, y) || hay(x + 1, y) || hay(x, y - 1) || hay(x, y + 1))) _p[y * w + x] = tintaA;
      }
    }
  }

  /// Dos aguas vistas de frente, con tejas y nieve arriba.
  void tejado(int x, int y, int a, int b, double entra, Color k, {double nevado = .45}) {
    for (var j = 0; j < b; j++) {
      final m = ((b - 1 - j) * entra).round();
      for (var i = m; i < a - m; i++) {
        final borde = b * nevado + sin((x + i) * 1.1) * 1.6 + (i % 5 == 0 ? 1.5 : 0);
        punto(x + i, y + j, j < borde ? (i < a * .62 ? Colors.white : nieve2) : j > b - 2 ? _mas(k, -.35) : (j % 3 == 2 ? _mas(k, -.22) : (i + j ~/ 3 * 2) % 5 == 0 ? _mas(k, -.14) : i < a * .4 ? _mas(k, .14) : k));
      }
    }
  }

  /// Pared con tablas, piedras o cal.
  void pared(int x, int y, int a, int b, Color k, {bool piedra = false, bool lisa = false}) {
    for (var j = 0; j < b; j++) {
      for (var i = 0; i < a; i++) {
        final raya = piedra ? j % 4 == 3 || (i + j ~/ 4 * 3) % 7 == 0 : !lisa && j % 3 == 2;
        punto(x + i, y + j, j == 0 ? _mas(k, -.38) : raya ? _mas(k, -.24) : i > a * .78 ? _mas(k, -.12) : i < 2 ? _mas(k, .16) : k);
      }
    }
  }

  void ventana(int x, int y, [int a = 4, int b = 4]) {
    caja(x - 1, y - 1, a + 2, b + 2, const Color(0xFF4A3024));
    caja(x, y, a, b, const Color(0xFFFFD27A));
    caja(x, y + b - 1, a, 1, brasa);
    caja(x + a ~/ 2, y, 1, b, const Color(0xFF4A3024));
    caja(x - 1, y - 1, a + 2, 1, Colors.white);
  }

  void puerta(int x, int y, int a, int b, [Color k = const Color(0xFF6B4632)]) {
    caja(x, y, a, b, _mas(k, -.4));
    caja(x + 1, y + 1, a - 2, b - 1, k);
    for (var i = x + 2; i < x + a - 1; i += 2) {
      caja(i, y + 1, 1, b - 1, _mas(k, -.2));
    }
    punto(x + a - 2, y + b ~/ 2, const Color(0xFFFFD27A));
  }

  ui.Image imagen({bool espejo = false, int desde = 0}) {
    final r = ui.PictureRecorder(), c = Canvas(r), q = Paint()..isAntiAlias = false;
    for (var y = desde; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (_p[y * w + x] case final k?) c.drawRect(Rect.fromLTWH((espejo ? w - 1 - x : x).toDouble(), y.toDouble(), 1, 1), q..color = k);
      }
    }
    return r.endRecording().toImageSync(w, h);
  }
}

class Dibujos {
  static final _hechos = <String, ui.Image>{};
  static ui.Image de(String n) => _hechos[n] ??= () {
        final f = _dibujos[n]!, w = f.map((x) => x.length).reduce(max), o = _conContorno.contains(n) ? 1 : 0;
        final l = Lienzo(w + 2 * o, f.length + 2 * o)..pon(f, o, o, {..._tinte, 'h': tintaA, 's': _pieles[0], 'c': humo, 'C': pizarra, 'L': nieve2});
        if (o > 0) l.contorno();
        return l.imagen();
      }();

  /// Alguien, de pie. `paso` es la pierna (0 en reposo, 1 y 2 andando) y `golpe`, si baja la herramienta.
  static ui.Image persona(Persona p, {int paso = 0, bool cama = false, bool izquierda = false, bool espaldas = false, Arma? arma, bool util = false, bool golpe = false, Color? panuelo}) {
    final o = p.oficio, malo = p.enferma || p.mordida >= 0, rizo = p.id * 7 % 5;
    return _hechos['g${p.id % 84}${o?.index}$malo${p.mayor}${p.menor}${p.rebelde}$paso$cama$izquierda$espaldas${arma?.index}$util$golpe${panuelo?.toARGB32()}'] ??= () {
      final c = o == null ? (p.menor ? const Color(0xFFE0B04C) : humo) : ropa[o]!, piel = malo ? const Color(0xFF9CBF7F) : _pieles[p.id * 3 % 4];
      final t = {
        ..._tinte, 'h': p.mayor ? const Color(0xFFD5D8DE) : _pelos[p.id * 5 % 7 % 6], 's': piel, 'S': _mas(piel, -.2), 'f': _mas(piel, .15), 'e': tintaA, //
        'c': c, 'C': _mas(c, -.28), 'L': _mas(c, .22), 'j': _mas(c, -.5), 't': const [Color(0xFF3D4259), Color(0xFF54443C), Color(0xFF2E3B3A)][p.id % 3], 'q': const Color(0xFF2B2024),
      };
      if (cama) {
        return (Lienzo(18, 7)
              ..pon(_dibujos['cama']!, 1, 1, t)
              ..contorno())
            .imagen(espejo: izquierda);
      }
      final l = Lienzo(28, 26), bebe = p.menor, falda = !bebe && (o == Oficio.sanador || o == Oficio.educador || o == Oficio.hogar || o == null && p.id.isEven);
      // De abajo arriba. Los pies, siempre en la fila 24.
      final pie = bebe ? 22 : 21, tronco = bebe ? 19 : 16, cab = tronco - 6;
      if (o == Oficio.explorador) l.pon(const ['.mmm', 'mMMM', 'mMlM', 'mMMM', 'mmmm', '.mmm'], 6, tronco - 1, t);
      if (rizo > 2 && !bebe && !espaldas) l.pon(const ['hh', 'hh', 'hh', 'hh'], 9, cab + 4, t);
      l
        ..pon(bebe ? _piernas[paso].sublist(1) : falda ? (paso == 1 ? [..._tunica.take(3), 'q...q..'] : _tunica) : _piernas[paso], 10, pie, t)
        ..pon(bebe ? _torso.sublist(1, 4) : _torso, 10, tronco, t);
      if (!espaldas) {
        if (o == Oficio.carnicero) l.pon(const ['www', 'wwwn', 'wwrn', 'wwwn'], 13, tronco + 1, t);
        if (o == Oficio.herrero) l.pon(const ['mm', 'mmmm', 'mmmm', 'mmmm', 'mmmm', 'mm.m'], 13, tronco, t);
        if (o == Oficio.hogar) l.pon(const ['ww', 'wwww', 'wwww', 'wwwn', 'wwwn'], 13, tronco + 2, t);
        if (o == Oficio.guardia) l.pon(const ['y', 'y', 'y'], 14, tronco + 1, t);
        if (o == Oficio.lenador) l.pon(const ['m..m', 'm..m', 'm..m'], 12, tronco, t);
      }
      l.pon(espaldas ? _nuca : _cara, 10, cab, t);
      if (!espaldas && !bebe && p.id % 3 == 1) l.pon(const ['.hhhh', 'hhhhh', '.hhh'], 12, cab + 4, t);
      if (p.rebelde) {
        l.pon(const ['.......', 'rrrrrrr', 'rRrrrrr', 'r'], 10, cab - 1, t);
        l.caja(8, cab + 1, 2, 1, rojoA);
      } else if (_gorros[o] case final (List<String>, int, int) g) {
        l.pon(espaldas && o == Oficio.inventor ? const ['', 'YYYYYYY'] : g.$1, 10 + g.$2, cab + g.$3, t);
      }
      if (panuelo != null) {
        l.caja(10, tronco - 1, 7, 2, panuelo);
        l.caja(9, tronco, 2, 3, _mas(panuelo, -.2));
      }
      // Los brazos, y lo que llevan en la mano.
      final cosa = arma != null ? _armas[arma]! : util ? _utiles[o] : null, brazo = bebe ? tronco : tronco + 1;
      if (cosa == null) {
        final d = paso == 1 ? 1 : 0;
        l
          ..pon(const ['C', 'C', 'S'], 9 - d, brazo, t)
          ..pon(const ['c', 'c', 's'], 17 + d, brazo, t);
      } else {
        l.pon(const ['C', 'C', 'S'], 9, brazo, t);
        if (golpe || arma == Arma.mosquete || arma == Arma.ballesta) {
          final f = _tumba(cosa);
          l
            ..pon(f, 18, brazo + 1 - f.length ~/ 2, t)
            ..pon(const ['cccs'], 15, brazo + 1, t);
        } else {
          l
            ..pon(cosa, 18, max(1, brazo + 4 - cosa.length), t)
            ..pon(const ['.c.', 'ccs'], 16, brazo, t);
        }
      }
      l.contorno();
      return l.imagen(espejo: izquierda);
    }();
  }

  /// Un muerto. Brazos por delante y la ropa que llevaba.
  static ui.Image zombi(int paso, [Muerto m = Muerto.normal, int id = 0, bool izquierda = false]) => _hechos['z${m.name}$paso${id % 5}$izquierda'] ??= () {
        final c = const [Color(0xFF5E6478), Color(0xFF7A3B33), Color(0xFF4F6B57), Color(0xFF6B5846), Color(0xFF55507A)][id % 5], piel = switch (m) { Muerto.normal => const Color(0xFF8FB07C), Muerto.corredor => const Color(0xFFD0C08C), Muerto.bruto => const Color(0xFF6F9468) };
        final t = {..._tinte, 'z': piel, 's': piel, 'S': _mas(piel, -.25), 'f': piel, 'h': const Color(0xFF3A3A3E), 'e': const Color(0xFFFF4B4B), 'c': c, 'C': _mas(c, -.3), 'L': _mas(c, .15), 'D': c, 'j': _mas(c, -.45), 't': const Color(0xFF35384A), 'q': _mas(piel, -.3)};
        if (m == Muerto.bruto) {
          return (Lienzo(28, 26)
                ..pon(_dibujos['bruto$paso']!, 5, 8, t)
                ..contorno())
              .imagen(espejo: izquierda);
        }
        final l = Lienzo(28, 26), d = m == Muerto.corredor ? 2 : 1;
        l
          ..pon(_piernas[paso + 1], 10, 21, t)
          ..pon(const ['.CccccL', 'CCcrccL', 'CCcrr.L', 'CC.cccL', '.j.jj.j'], 10, 16, t)
          ..pon(const ['.h.hh..', 'hhhhhs.', 'hssssss', 'sssesef', 'sSsssss', '.Sskkk.'], 10 + d, 10, t)
          ..pon(paso == 0 ? const ['cccssss', '.....s.'] : const ['cccsss', '.....ss'], 15 + d, 17, t)
          ..pon(const ['CCSSS'], 14 + d, 19 + paso, t)
          ..contorno();
        return l.imagen(espejo: izquierda);
      }();

  /// Un edificio por fuera. `parte` es cuánto lleva levantado, de 0 a 4; menos de 4, con andamio.
  static ui.Image edificio(Edificio e, {int parte = 4}) => _hechos['e${e.name}$parte'] ??= () {
        final l = _fachada(e)..contorno();
        if (parte >= 4) return l.imagen();
        final alto = l.h - (l.h * (parte + .6) / 4.6).round();
        l.caja(0, 0, l.w, alto, null);
        for (var x = 1; x < l.w - 1; x += 9) {
          l.caja(x, max(0, alto - 6), 2, l.h, const Color(0xFFC08A57));
          l.caja(x + 1, max(0, alto - 6), 1, l.h, const Color(0xFF6B4632));
        }
        for (var y = alto - 3; y < l.h; y += 9) {
          l.caja(0, y, l.w, 2, const Color(0xFF94623F));
          l.caja(0, y + 1, l.w, 1, const Color(0xFF6B4632));
        }
        return l.imagen();
      }();

  static Lienzo _fachada(Edificio e) {
    const tronco = Color(0xFFA9703F), piedra = Color(0xFF8D94A6), cal = Color(0xFFEFE8DA);
    switch (e) {
      case Edificio.tienda:
        final l = Lienzo(26, 30);
        for (var j = 0; j < 23; j++) {
          final m = (j * .5).floor() + 1;
          for (var i = -m; i <= m; i++) {
            final franja = j > 5 && j < 10 && (i.abs() + j) % 5 < 3 && j - 5 > 0, abajo = j > 19;
            l.punto(12 + i, 5 + j, franja ? const Color(0xFFB5532F) : abajo ? const Color(0xFFB08A5C) : i > m * .35 ? const Color(0xFFC9B48E) : i < -m * .6 ? const Color(0xFFFFF7E6) : const Color(0xFFE9D9B6));
          }
        }
        for (var j = 0; j < 11; j++) {
          l.caja(12 - j ~/ 3, 17 + j, 1 + j ~/ 3 * 2, 1, const Color(0xFF3A2A28));
        }
        l
          ..pon(const ['m...m', '.M.M.', '..M..', '.M.M.'], 10, 1)
          ..caja(9, 6, 3, 2, Colors.white);
        return l;
      case Edificio.cabana:
        return Lienzo(36, 34)
          ..caja(26, 2, 5, 12, piedra)
          ..caja(25, 2, 7, 2, _mas(piedra, -.3))
          ..caja(25, 1, 7, 1, Colors.white)
          ..pared(4, 19, 28, 13, tronco)
          ..tejado(1, 5, 34, 16, .62, const Color(0xFF8A4B35))
          ..ventana(7, 24)
          ..ventana(25, 24)
          ..puerta(15, 22, 7, 10)
          ..pon(const ['MlMlM', 'lMlMl'], 26, 30);
      case Edificio.almacen:
        return Lienzo(38, 34)
          ..pared(4, 17, 30, 15, const Color(0xFFB34A3A))
          ..tejado(1, 5, 36, 14, .34, const Color(0xFF6E4A3A), nevado: .5)
          ..puerta(12, 20, 14, 12, const Color(0xFF94623F))
          ..pon(const ['w..........w', '.w........w.', '..w......w..', '...w....w...', '....w..w....', '.....ww.....', '....w..w....', '...w....w...', '..w......w..', '.w........w.'], 13, 21)
          ..caja(17, 11, 4, 4, const Color(0xFFFFD27A))
          ..pon(_dibujos['barril']!, 5, 26)
          ..pon(_dibujos['barril']!, 28, 26)
          ..pon(_dibujos['saco']!, 32, 28);
      case Edificio.taller:
        return Lienzo(38, 38)
          ..caja(4, 2, 8, 20, const Color(0xFFA0513F))
          ..pared(4, 2, 8, 20, const Color(0xFFA0513F), piedra: true)
          ..caja(3, 2, 10, 2, _mas(piedra, -.35))
          ..caja(3, 1, 10, 1, Colors.white)
          ..pared(3, 22, 32, 14, piedra, piedra: true)
          ..tejado(9, 9, 28, 15, .5, const Color(0xFF4F5B7A))
          ..caja(6, 25, 11, 11, tintaA)
          ..caja(7, 26, 9, 10, const Color(0xFF7A2B1C))
          ..pon(const ['...oo....', '..oyyo.o.', '.oyyyyoo.', 'oyywwyyo.', 'dddddddd.', 'dddddddd.'], 7, 30)
          ..ventana(27, 26, 4, 4)
          ..pon(const ['ggggggk', 'kggggg.', '..gg...', '.kggk..'], 18, 32);
      case Edificio.enfermeria:
        return Lienzo(36, 34)
          ..pared(4, 18, 28, 14, cal, lisa: true)
          ..tejado(1, 5, 34, 15, .55, const Color(0xFF2F8C86))
          ..caja(13, 9, 10, 9, Colors.white)
          ..caja(17, 10, 2, 7, rojoA)
          ..caja(14, 12, 8, 2, rojoA)
          ..ventana(7, 23)
          ..ventana(25, 23)
          ..puerta(15, 22, 7, 10, const Color(0xFF2F8C86));
      case Edificio.escuela:
        return Lienzo(38, 42)
          ..pared(14, 10, 10, 12, cal, lisa: true)
          ..caja(16, 12, 6, 6, tintaA)
          ..pon(const ['.yy.', 'yYYy', 'yyyy'], 17, 14)
          ..tejado(12, 2, 14, 9, .75, const Color(0xFF3E5FA0))
          ..pared(4, 27, 30, 13, const Color(0xFFE0B25A), lisa: true)
          ..tejado(1, 16, 36, 13, .5, const Color(0xFF3E5FA0), nevado: .35)
          ..ventana(7, 32, 5, 4)
          ..ventana(26, 32, 5, 4)
          ..puerta(15, 30, 8, 10, const Color(0xFF3E5FA0));
      case Edificio.torre:
        return Lienzo(24, 50)
          ..caja(5, 24, 3, 25, const Color(0xFF94623F))
          ..caja(16, 24, 3, 25, const Color(0xFF6B4632))
          ..pared(8, 26, 8, 23, const Color(0xFF8A5C3A))
          ..pon(const ['l......l', '.l....l.', '..l..l..', '...ll...', '..l..l..', '.l....l.', 'l......l'], 8, 30)
          ..pon(const ['l......l', '.l....l.', '..l..l..', '...ll...', '..l..l..', '.l....l.', 'l......l'], 8, 39)
          ..pared(2, 19, 20, 7, tronco)
          ..caja(4, 12, 16, 7, const Color(0xFF3A2A28))
          ..caja(3, 12, 2, 8, const Color(0xFFC08A57))
          ..caja(19, 12, 2, 8, const Color(0xFF94623F))
          ..caja(10, 14, 4, 4, const Color(0xFFFFD27A))
          ..tejado(1, 4, 22, 9, .9, const Color(0xFF34477F))
          ..pon(const ['Mrrrr', 'Mrrr.', 'M....'], 12, 1);
      case Edificio.huerto:
        final l = Lienzo(38, 30);
        for (var j = 0; j < 26; j++) {
          final a = (sqrt(max(0, 1 - pow((26 - j) / 26, 2))) * 17).floor();
          for (var i = -a; i <= a; i++) {
            l.punto(18 + i, 3 + j, i == 0 || i % 7 == 0 || j % 8 == 7 ? Colors.white : i < -a * .45 && j < 16 ? const Color(0xFFE8FAFA) : const Color(0xFFA9DBDD));
          }
        }
        l.caja(2, 26, 33, 3, const Color(0xFF6B4632));
        for (final (x, y) in const [(4, 22), (10, 22), (22, 22), (28, 22), (7, 17), (25, 17)]) {
          l.pon(_dibujos['mata']!, x, y);
        }
        return l
          ..pon(const ['r.r', '.v.', '.V.'], 13, 23)
          ..puerta(15, 18, 7, 11, const Color(0xFF58A06B));
      case Edificio.calabozo:
        final l = Lienzo(30, 32)..pared(3, 9, 24, 21, const Color(0xFF737B90), piedra: true);
        for (var x = 2; x < 27; x += 6) {
          l
            ..caja(x, 4, 4, 6, const Color(0xFF8D94A6))
            ..caja(x, 4, 4, 2, Colors.white);
        }
        return l
          ..caja(6, 14, 6, 5, tintaA)
          ..caja(18, 14, 6, 5, tintaA)
          ..pon(const ['g.g.g.', 'g.g.g.', 'g.g.g.', 'g.g.g.', 'g.g.g.'], 6, 14)
          ..pon(const ['g.g.g.', 'g.g.g.', 'g.g.g.', 'g.g.g.', 'g.g.g.'], 18, 14)
          ..puerta(11, 20, 8, 10, const Color(0xFF454A5C));
      case Edificio.hoguera:
        return Lienzo(14, 12)..pon(_dibujos['fuego0']!, 1, 1);
    }
  }

  /// Por dentro, sin tejado: paredes, suelo de tablas y muebles. Se ve al acercarse.
  static ui.Image interior(Edificio e) => _hechos['i${e.name}'] ??= () {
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
        caja(1, 1, a - 2, 2, const Color(0xFFFFFFFF));
        caja(1, 3, a - 2, b - 4, huerto ? const Color(0xFFCDE6E8) : const Color(0xFF5E3527));
        caja(2, 3, a - 4, b - 5, huerto ? const Color(0xFF8A6A4C) : e == Edificio.calabozo ? pizarra : const Color(0xFFB9743F));
        if (!huerto) {
          for (var y = 6.0; y < b - 3; y += 3) {
            caja(2, y, a - 4, 1, const Color(0x33401C0C));
            for (var x = 4 + y * 7 % 9; x < a - 3; x += 9) {
              caja(x, y - 2, 1, 2, const Color(0x33401C0C));
            }
          }
        }
        // La puerta.
        caja(a / 2 - 2, b - 2, 5, 2, const Color(0xFFE2A868));
        for (final (n, x, y) in cosas) {
          c.drawImage(de(n), Offset(x.toDouble(), y.toDouble()), q);
        }
        if (e == Edificio.torre) {
          caja(3, 4, 10, 7, const Color(0xFF94623F));
          caja(5, 5, 6, 4, tintaA);
        }
        return r.endRecording().toImageSync(w, h);
      }();

  /// Lo que no cambia en toda la partida: nieve, lago, ruinas, caminos y bosque. Se pinta una vez.
  static ui.Image terreno(int semilla, {bool verde = false}) => _hechos['terreno$semilla$verde'] ??= () {
        // En primavera, el mismo sitio sin nieve.
        final nieve = verde ? const Color(0xFF9DBB5C) : _nieve, nieve2 = verde ? const Color(0xFF86A84C) : _nieve2, sombraNieve = verde ? const Color(0xFF6F9142) : _sombra;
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
            if (d < n) p(lx + x, ly + y, d > n - 2 ? (verde ? const Color(0xFFD9C98F) : Colors.white) : d > n - 5 ? (verde ? const Color(0xFF8CC7C4) : const Color(0xFFCFE3EC)) : d > n - 11 ? const Color(0xFF6FA9BF) : (x + sin(y * .9) * 6).round() % 23 < 5 && y % 6 == 0 ? const Color(0xFF7DB8CC) : d < n * .55 ? const Color(0xFF3B7391) : const Color(0xFF4B88A5));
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
          verde && h % 3 == 0 ? _roble(p, x, y, h) : _pino(p, z, x, y, h, verde);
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
  static void _pino(void Function(double, double, Color, [double, double]) p, Random z, double x, double y, int h, bool verde) {
    for (var k = 0; k < h; k++) {
      final base = k * .36, w = (base - (k % 4 == 0 ? 2 : k % 4 == 1 ? 1 : 0)).clamp(0, 9).floor() + (k > 2 ? z.nextInt(2) : 0);
      for (var i = -w; i <= w; i++) {
        p(x + i, y - h + k, (i + k) % 2 == 0 || i.abs() == w || z.nextInt(5) == 0 ? tintaA : verde ? (i < 0 ? const Color(0xFF4F8A4A) : const Color(0xFF2C5A3C)) : i < 0 ? Colors.white : pizarra);
      }
    }
    p(x, y, tintaA, 1, 2);
  }

  /// Un árbol de copa redonda, para la primavera.
  static void _roble(void Function(double, double, Color, [double, double]) p, double x, double y, int h) {
    final r = h * .36;
    p(x - 1, y - 3, const Color(0xFF6B4632), 2, 4);
    for (var j = -r; j <= r; j++) {
      for (var i = -r; i <= r; i++) {
        final d = sqrt(i * i + j * j) + sin(i * 2 + j) * .5;
        if (d <= r) p(x + i, y - r - 2 + j, d > r - 1.1 ? tintaA : i + j < -r * .5 ? const Color(0xFF9CCB5A) : i + j > r * .6 ? const Color(0xFF3F7F45) : const Color(0xFF66A34C));
      }
    }
  }
}
