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

const _tinte = <String, Color>{
  'k': tintaA, 'w': Color(0xFFFFFFFF), 'g': Color(0xFFA9B1C2), 'd': Color(0xFF666F86), 'n': nieve2, //
  'm': Color(0xFF6B4632), 'M': Color(0xFF94623F), 'l': Color(0xFFC08A57), 'r': rojoA, 'R': Color(0xFF8E2230), 'o': brasa, 'y': Color(0xFFFFD27A), 'Y': Color(0xFFE0A63E), 'v': Color(0xFF58A06B), 'V': Color(0xFF2F6B4A), 'b': Color(0xFF4E7FB5), 'B': Color(0xFF8FC0DE), 'p': Color(0xFFE38BA5), 'P': Color(0xFF7D62A8), 'x': Color(0xFFE9DFC8), 'X': Color(0xFFB9AC92),
};

/// La ropa dice el oficio.
const ropa = <Oficio, Color>{
  Oficio.cazador: Color(0xFF8A6238), Oficio.pescador: Color(0xFF3E74A8), Oficio.carnicero: Color(0xFFA34B4B), Oficio.lenador: Color(0xFFC2512F), Oficio.constructor: Color(0xFFD9A441), Oficio.herrero: Color(0xFF565C72), //
  Oficio.guardia: Color(0xFF34477F), Oficio.sanador: Color(0xFFE9EDF2), Oficio.educador: Color(0xFF7D62A8), Oficio.inventor: Color(0xFF2F8C86), Oficio.explorador: Color(0xFF6C8A3A), Oficio.hogar: Color(0xFFD98CA4), Oficio.cantero: Color(0xFF8C8470),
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
  Oficio.cantero: (['..ddgg...', '.dddggyy.', 'dddddgyyg'], -1, -1),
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
  Oficio.hogar: ['.l', '.l', '.l', '.l', 'lll', 'lll'],
  Oficio.cantero: ['.ggggg.', 'gg.M.gg', 'g..M..g', '...M', '...M', '...M', '...M'],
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

/// Lo que cada cual está haciendo con el cuerpo. `golpea` sirve para talar, picar, martillear y pelear.
enum Pose { pie, golpea, agachada, sentada }

/// Lo que se lleva encima: dibujo y sitio respecto al cuello.
const _cargas = <String, (List<String>, int, int)>{
  'madera': (['.llllllllllll.', 'lyMMMMMMMMMMMl', 'lyMmMMMmMMMmMl', '.mmmmmmmmmmmm.'], -4, -1),
  'tabla': (['llllllllllllllll', 'MMMMMMMMMMMMMMMM'], -5, 0),
  'ciervo': (['m.m.........', '.mmMMMMMMMn.', '.kMMMMMMMMM.', '..Ml.....lM.', '..m.......m.'], -3, -3),
  'pescado': (['..bBb.B..', '.BbdBbBb.', 'lMlMlMlMl', 'MlMlMlMlM', '.MlMlMlM.'], 0, 4),
  'piedra': (['..gwg.g..', '.gwggdgg.', 'lMlMlMlMl', 'MlMlMlMlM', '.MlMlMlM.'], 0, 4),
};

/// Lo que se dibuja entero, letra a letra.
const _dibujos = <String, List<String>>{
  // Lo que hay por la aldea según se trabaja.
  'asiento': ['.llllllll.', 'lMMMMMMMMl', 'lMmMMmMMMl', '.mmmmmmmm.'],
  'caldero': ['.....m.....', '....mMm....', '...m.d.m...', '...m.d.m...', '..mddddd.m.', '..mkoyoykm.', '.m.ddddd.m.', '.m.ddddd..m', 'm...ddd...m', 'm..royor..m'],
  'tajo': ['...rRr.....', '..rrwrr.w..', 'llllllllllll', 'lMMMMMMMMMMl', '.MM......MM.', '.MM......MM.'],
  'banco': ['..gB...yy..', 'llllllllllll', 'MMMMMMMMMMMM', '.MM......MM.', '.MM......MM.'],
  'pizarra': ['MMMMMMMMMMM', 'MVVVwVVVVVM', 'MVwVwVwwwVM', 'MVVwVVVVVVM', 'MVVVVVwwVVM', 'MMMMMMMMMMM', '..M.....M..', '..M.....M..'],
  'tocon': ['.llll.', 'lyMMyl', 'MllllM', 'MMmMMm', 'MmMMmM'],
  'tronco': ['...............ll.', 'llllllllllllllyMyl', 'MMMmMMMMmMMMMMlMyl', 'mMMMMMmMMMMMmMyMyl', '.mmmmmmmmmmmmm.ll.'],
  'brote': ['...v...', '..vVv..', '.vVVVv.', '..vVv..', '.vVVVv.', 'vVVVVVv', '...m...'],
  'muneco': ['...kkk...', '...kkk...', '..kkkkk..', '...www...', '..wkwkw..', '..wwoow..', '...www...', '..rrrrr..', '.wwwwrww.', 'm.wkwww.m', '.wwwwwww.', '.wwkwwww.', '..wwwww..'],
  'boya': ['r', 'w'],
  'zeta': ['wwww', '..w.', '.w..', 'wwww'],
  'zetita': ['www', '.w.', 'www'],
  'nieve': ['.w.', 'www', '.w.'],
  'pez': ['.bBB..b', 'bBwBBbb', '.bBB..b'],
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
  // Iconos de la interfaz.
  'i_comida': ['.....rrrr..', '....rRrrrr.', '...rrrrrrr.', '...rrrrrwr.', '...RrrrrrR.', '....RrrrR..', '...lRRRR...', '..ll.......', 'lll........', 'wl.........', '.w.........'],
  'i_lena': ['...llll....', '..lMMMMl...', '..MlMMlMM..', '.lMMllMMMl.', '.MMMMMMMMM.', '..mmmmmmm..', '.llll.llll.', 'lMMMMlMMMMl', 'MMllMMMllMM', 'MMMMMMMMMMM', '.mmmm.mmmm.'],
  'i_gente': ['..kk...kk..', '.khhk.khhk.', '.kssk.kssk.', '.kssk.kssk.', '..kk...kk..', '.kbbk.krrk.', 'kbbbbkrrrrk', 'kbbbbkrrrrk', 'kbbbbkrrrrk', 'kbbbbkrrrrk', 'kkkkkkkkkkk'],
  'i_animo': ['...yyyyy...', '..yyyyyyy..', '.yyyyyyyyy.', 'yyykyyykyyy', 'yyykyyykyyy', 'yyyyyyyyyyy', 'yykyyyyykyy', 'YyykkkkkyyY', '.YyyyyyyyY.', '..YYyyyYY..', '...YYYYY...'],
  'i_apoyo': ['....ss.....', '....ss.....', '....ss.....', '.sssss.....', '.sssssssss.', 'rssssssssss', 'rrsssssssss', 'rrssssssss.', 'rrrssssss..', '.rrrr......', '..rr.......'],
  'i_oficio': ['..ddggg....', '.ddggggg...', '.ddggggg...', '..ddgMg....', '.....MM....', '.....MM....', '.....MM....', '.....MM....', '.....MM....', '.....MM....', '.....mm....'],
  'i_ley': ['.wwwwwwww..', 'wnwwwwwwwn.', '.nwkkkkwwn.', '..wwwwwww..', '..wkkkkkw..', '..wwwwwww..', '..wkkkwww..', '..wwwwrrw..', '.nwwwrrrrn.', 'nwwwwwrrww.', '.wwwwwwww..'],
  'i_obra': ['.....r.....', '....rrr....', '...rrrrr...', '..rrrrrrr..', '.rrrrrrrrr.', 'rRRRRRRRRRr', '..lllllll..', '..lyylMml..', '..lyylMml..', '..lllMMml..', '..MMMMMMM..'],
  'i_idea': ['....www....', '..wwyyyww..', '..wyyyyyw..', '.wyywyyyyw.', '.wyyyyyyyw.', '..wyyyyyw..', '..wYyyyYw..', '...YyyyY...', '...ggggg...', '...ddddd...', '....ddd....'],
  'i_mundo': ['vv.www.vvv.', 'vvvwwwvvvvv', 'vVvwnwVvvrv', 'vvvwwwvrvrv', 'vvbwnwvvrvv', 'vbbwwwvrvrv', 'bbvwnwvvvvv', 'bvvwwwvvVvv', 'vvvwnwvvvvv', '.vvwwwvvvv.', '...www.....'],
  'i_libro': ['.RRRRRRRR..', 'RrrrrrrrrR.', 'RrrrrrrrrR.', 'RrryyyyrrR.', 'RrryyyyrrR.', 'RrrrrrrrrR.', 'RrrrrrrrrR.', 'RrrrrrrrrR.', 'RwwwwwwwwR.', 'RnnnnnnnnR.', '.RRRRRRRRR.'],
  'i_cierra': ['kk.....kk', 'kkk...kkk', '.kkk.kkk.', '..kkkkk..', '...kkk...', '..kkkkk..', '.kkk.kkk.', 'kkk...kkk', 'kk.....kk'],
  'i_atras': ['....kk...', '...kkk...', '..kkk....', '.kkkkkkkk', 'kkkkkkkkk', '.kkkkkkkk', '..kkk....', '...kkk...', '....kk...'],
  'i_mas': ['...kkk...', '...kkk...', '...kkk...', 'kkkkkkkkk', 'kkkkkkkkk', 'kkkkkkkkk', '...kkk...', '...kkk...', '...kkk...'],
  'i_menos': ['.........', '.........', '.........', 'kkkkkkkkk', 'kkkkkkkkk', 'kkkkkkkkk', '.........', '.........', '.........'],
  'i_centro': ['....k....', '...kkk...', '..kkkkk..', '.kkkkkkk.', 'kkkkkkkkk', '.kkkkkkk.', '.kkk.kkk.', '.kkk.kkk.', '.kkk.kkk.'],
  'i_ayuda': ['..kkkkk..', '.kkkkkkk.', '.kk...kk.', '.....kkk.', '...kkkk..', '...kkk...', '.........', '...kkk...', '...kkk...'],
  'i_ritmo0': ['kkk...kkk', 'kkk...kkk', 'kkk...kkk', 'kkk...kkk', 'kkk...kkk', 'kkk...kkk', 'kkk...kkk', 'kkk...kkk', 'kkk...kkk'],
  'i_ritmo1': ['kk.......', 'kkkk.....', 'kkkkkk...', 'kkkkkkkk.', 'kkkkkkkkk', 'kkkkkkkk.', 'kkkkkk...', 'kkkk.....', 'kk.......'],
  'i_ritmo2': ['.........', 'k...k....', 'kk..kk...', 'kkk.kkk..', 'kkkkkkkkk', 'kkk.kkk..', 'kk..kk...', 'k...k....', '.........'],
  'i_ritmo3': ['.........', 'k..k..kkk', 'kk.kk.kkk', 'kkkkkkkkk', 'kkkkkkkkk', 'kkkkkkkkk', 'kk.kk.kkk', 'k..k..kkk', '.........'],
  'i_sol': ['....o....', '.o..o..o.', '..yyyyy..', '..yyyyy..', 'ooyyyyyoo', '..yyyyy..', '..yyyyy..', '.o..o..o.', '....o....'],
  'i_luna': ['...www...', '.wwww....', '.www.....', 'wwww.....', 'wwww.....', 'wwwwn....', '.wwwwwnn.', '.wwwwwwn.', '...www...'],
  'i_hierro': ['...........', '...ggggg...', '..gwwwgdd..', '.ggggggddd.', 'ggggg.ggggg', 'gwwgd.gwwgd', 'ggggd.ggggd', 'dddddddddd.'],
  'i_medicina': ['...kkkkk...', '...kwwwk...', '....kkk....', '...kwwwk...', '..kwwwwwk..', '..kwwrwwk..', '..kwrrrwk..', '..kwwrwwk..', '..krrrrrk..', '..krrrrrk..', '...kkkkk...'],
  'i_aviso': ['....kkk....', '....krk....', '...krrrk...', '...krwrk...', '..krrwrrk..', '..krrwrrk..', '.krrrwrrrk.', '.krrrrrrrk.', 'krrrrwrrrrk', 'krrrrrrrrrk', 'kkkkkkkkkkk'],
  'i_puerta': ['..kkkkkkk..', '.kMMMMMMMk.', '.kMlMlMlMk.', '.kMlMlMlMk.', '.kMlMlMlMk.', '.kMlMlMyMk.', '.kMlMlMyMk.', '.kMlMlMlMk.', '.kMlMlMlMk.', '.kMlMlMlMk.', 'kkkkkkkkkkk'],
  'i_cama': ['...........', 'k..........', 'k..........', 'kwwkkkkkkk.', 'kwwbbbbbbbk', 'kwwbbbbbbbk', 'kkkkkkkkkkk', 'k.........k', 'k.........k'],
  'i_caza': ['.m.......m.', '.mm.m.m.mm.', '..mmm.mmm..', '....mmm....', '...MMMMM...', '..MkMMMkM..', '..MMMMMMM..', '...MMMMM...', '....MkM....', '....kkk....'],
  'i_tumba': ['...kkkkk...', '..kgggggk..', '.kggkkkggk.', '.kgkgggkgk.', '.kggkkkggk.', '.kgggggggk.', '.kggkkkggk.', '.kgggggggk.', 'kkkkkkkkkkk'],
  'i_calavera': ['..kkkkkkk..', '.kwwwwwwwk.', 'kwwwwwwwwwk', 'kwkkwwwkkwk', 'kwkkwwwkkwk', 'kwwwwkwwwwk', '.kwwwwwwwk.', '..kwkwkwk..', '..kwkwkwk..', '...kkkkk...'],
  // Los sitios del mapa grande.
  'm_casa': ['.........r.....', '....k....rrr...', '...kwk...k.....', '..kwwwk.kwk....', '.kwwwwwkwwwk...', '.kkkkkkkkkkkk..', '..kwkwk.kwkwk..', 'k.kwkwk.kwkwk.k', 'lklklklklklklkl', 'MkMkMkMkMkMkMkM', 'MkMkMkMkMkMkMkM', 'kkkkkkkkkkkkkkk'],
  'm_aldea': ['....k..........', '...kwk....k....', '..kwwwk..kwk...', '.kwwwwwkkwwwk..', '.kkkkkkkwwwwwk.', '..kwwwk.kkkkkk.', '..kwkwk..kwkwk.', '..kkkkk..kkkkk.'],
  'm_caida': ['.........d.....', '....k...d..d...', '...kdk....d....', '..k..dk..k.....', '.k....k.kd..k..', '..kd.k..k..dk..', '..k.dk..kd.k...', '.kkkkkkkkkkkkk.'],
  'm_nose': ['.kkkkk.', 'kk...kk', '.....kk', '...kkk.', '...kk..', '.......', '...kk..', '...kk..'],
  'm_gente': ['.kk..kk.', '.kk..kk.', 'rrrrbbbb', 'rrrrbbbb', '.rr..bb.', '.kk..kk.', '.kk..kk.'],
  'm_barrio': ['..kkkk........', '..kwkk...k.k..', '..kwwk..kkkkk.', '..kkwk..kwkwk.', 'kkkwwk..kwwwk.', 'kwkkwkkkkwkwk.', 'kwwwwwkwkwwwk.', 'kkkkkkkkkkkkkk'],
  'm_granja': ['.....kkkk......', '....krrrrk.....', '...krrrrrrk....', '..kRRRRRRRRk...', '..krrwwwwrrk.yy', '..krrwrrwrrkyyy', '..krrwrrwrrkyYy', '..kkkkkkkkkkkkk'],
  'm_hospital': ['.kkkkkkkkkkk.', '.kwwwwrwwwwk.', '.kwwwwrwwwwk.', '.kwwrrrrrwwk.', '.kwwwwrwwwwk.', '.kwkwwrwwkwk.', '.kwwwwwwwwwk.', '.kwkwkkkwkwk.', 'kkkkkkkkkkkkk'],
  'm_biblioteca': ['......k......', '....kkwkk....', '..kkwwwwwkk..', 'kkkkkkkkkkkkk', '.kwkwkwkwkwk.', '.kwkwkwkwkwk.', '.kwkwkwkwkwk.', '.kwkwkwkwkwk.', 'kkkkkkkkkkkkk'],
  'm_cuartel': ['kk.kk.kk.kk.kk', 'kgkgkkgkkgkgkk', 'kggggggggggggk', 'kgkgggggggkggk', 'kgggggkkgggggk', 'kggggkddkggggk', 'kggggkddkggggk', 'kkkkkkkkkkkkkk'],
  'm_isla': ['......vv.vv....', '.....vVvVvVv...', '....v..mM..v...', '.......mM......', '..kkkkkmMkkk...', '.kyyyyymMyyyk..', 'kyYyyyyyyyYyyk.', '.kkkkkkkkkkkk..', 'B.BB.BBB.BB.BBB'],
  'm_faro': ['....y.....', '..kkykk...', 'y.kyyyk.y.', '..kkkkk...', '..krrrk...', '..kwwwk...', '..krrrk...', '..kwwwk...', '.kwwwwwk..', 'kddddddddk', 'B.BBB.BB.B'],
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
const _conContorno = {'asiento', 'caldero', 'tajo', 'banco', 'pizarra', 'tocon', 'tronco', 'brote', 'muneco', 'boya', 'pez', 'pancarta', 'bruto0', 'bruto1', 'tumba', 'poste', 'poste1', 'poste2', 'jamba', 'barco0', 'barco1', 'barco2', 'trineo', 'maquina0', 'maquina1', 'maquina2', 'ciervo'};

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

  Color? color(int x, int y) => _p[y * w + x];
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

  /// Un dibujo girado alrededor de su mango, que es el último píxel de abajo. 0, en vertical; 90, tumbado a la derecha.
  void gira(List<String> f, double x, double y, double grados, Map<String, Color> t) {
    final g = grados * pi / 180, s = sin(g), c = cos(g), fy = f.length - 1, fx = f.last.lastIndexOf(RegExp('[^.]'));
    for (var j = -16; j <= 16; j++) {
      for (var i = -16; i <= 16; i++) {
        final a = (i * c + j * s).round() + fx, b = (-i * s + j * c).round() + fy;
        if (b < 0 || b >= f.length || a < 0 || a >= f[b].length) continue;
        if (t[f[b][a]] case final k?) punto(x + i, y + j, k);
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

  ui.Image imagen({bool espejo = false, int desde = 0}) {
    final r = ui.PictureRecorder(), c = Canvas(r), q = Paint()..isAntiAlias = false;
    for (var y = desde; y < h; y++) {
      // Los píxeles seguidos del mismo color van juntos: así caben imágenes grandes.
      for (var x = 0, n = 1; x < w; x += n, n = 1) {
        final k = _p[y * w + x];
        while (x + n < w && _p[y * w + x + n] == k) {
          n++;
        }
        if (k != null) c.drawRect(Rect.fromLTWH((espejo ? w - x - n : x).toDouble(), y.toDouble(), n.toDouble(), 1), q..color = k);
      }
    }
    return r.endRecording().toImageSync(w, h);
  }
}

class Dibujos {
  static final _hechos = <String, ui.Image>{};
  static List<String> filas(String n) => _dibujos[n]!;
  static ui.Image de(String n) => _hechos[n] ??= () {
        final f = _dibujos[n]!, w = f.map((x) => x.length).reduce(max), o = _conContorno.contains(n) ? 1 : 0;
        final l = Lienzo(w + 2 * o, f.length + 2 * o)..pon(f, o, o, {..._tinte, 'h': tintaA, 's': _pieles[0], 'c': humo, 'C': pizarra, 'L': nieve2});
        if (o > 0) l.contorno();
        return l.imagen();
      }();

  /// Los colores de alguien: piel, pelo y ropa de su oficio.
  static Map<String, Color> tonos(Persona p) {
    final o = p.oficio, c = o == null ? (p.menor ? const Color(0xFFE0B04C) : humo) : ropa[o]!, piel = p.enferma || p.mordida >= 0 ? const Color(0xFF9CBF7F) : _pieles[p.id * 3 % 4];
    return {
      ..._tinte, 'h': p.mayor ? const Color(0xFFD5D8DE) : _pelos[p.id * 5 % 7 % 6], 's': piel, 'S': _mas(piel, -.2), 'f': _mas(piel, .15), 'e': tintaA, //
      'c': c, 'C': _mas(c, -.28), 'L': _mas(c, .22), 'j': _mas(c, -.5), 't': const [Color(0xFF3D4259), Color(0xFF54443C), Color(0xFF2E3B3A)][p.id % 3], 'q': const Color(0xFF2B2024),
    };
  }

  /// Dónde caen los pies dentro de la imagen de una persona.
  static const piePersona = Offset(17, 29);

  /// Alguien. `paso` es la pierna (0 quieto, 1 a 4 andando); `fase`, el momento del gesto: 0 coge impulso, 1 baja, 2 golpea, 3 recoge.
  static ui.Image persona(Persona p, {int paso = 0, Pose pose = Pose.pie, int fase = 0, bool izquierda = false, bool espaldas = false, Arma? arma, bool util = false, String lleva = '', Color? panuelo}) {
    final o = p.oficio, malo = p.enferma || p.mordida >= 0, rizo = p.id * 7 % 5;
    return _hechos['g${p.id % 84}${o?.index}$malo${p.mayor}${p.menor}${p.rebelde}$paso${pose.index}$fase$izquierda$espaldas${arma?.index}$util$lleva${panuelo?.toARGB32()}'] ??= () {
      final t = tonos(p), l = Lienzo(34, 30), bebe = p.menor, falda = !bebe && pose == Pose.pie && (o == Oficio.sanador || o == Oficio.educador || o == Oficio.hogar || o == null && p.id.isEven);
      // El cuerpo se echa hacia atrás para coger impulso y hacia delante al golpear.
      final golpe = pose == Pose.golpea, inclina = golpe ? const [-1, 0, 1, 1][fase] : pose == Pose.agachada ? 2 : 0, baja = pose == Pose.sentada ? 3 : pose == Pose.agachada ? 2 + fase % 2 : golpe && fase == 2 ? 1 : paso.isEven && paso > 0 ? -1 : 0;
      // De abajo arriba. Los pies, siempre en la fila 28.
      final pie = bebe ? 26 : 25, tronco = (bebe ? 23 : 20) + baja, cab = tronco - 6, x = 13 + inclina, y = cab;
      if (o == Oficio.explorador) l.pon(const ['.mmm', 'mMMM', 'mMlM', 'mMMM', 'mmmm', '.mmm'], x - 4, tronco - 1, t);
      if (rizo > 2 && !bebe && !espaldas) l.pon(const ['hh', 'hh', 'hh', 'hh'], x - 1, cab + 4, t);
      final pierna = switch (pose) {
        Pose.sentada => const ['', '.tttttt', '.ttttttt', '......qq'],
        Pose.agachada => const ['', '.tttttt', 'ttt.ttt', 'qqq.qqq'],
        Pose.golpea => const ['.tttt..', '.tt.tt.', 'tt...tt', 'qq...qqq'],
        _ => _piernas[const [0, 1, 0, 2, 0][paso]],
      };
      l
        ..pon(bebe ? pierna.sublist(1) : falda ? (paso.isOdd ? [..._tunica.take(3), 'q...q..'] : _tunica) : pierna, 13, pie, t)
        ..pon(bebe ? _torso.sublist(1, 4) : _torso, x, tronco, t);
      if (!espaldas) {
        if (o == Oficio.carnicero) l.pon(const ['www', 'wwwn', 'wwrn', 'wwwn'], x + 3, tronco + 1, t);
        if (o == Oficio.herrero) l.pon(const ['mm', 'mmmm', 'mmmm', 'mmmm', 'mmmm', 'mm.m'], x + 3, tronco, t);
        if (o == Oficio.hogar) l.pon(const ['ww', 'wwww', 'wwww', 'wwwn', 'wwwn'], x + 3, tronco + 2, t);
        if (o == Oficio.guardia) l.pon(const ['y', 'y', 'y'], x + 4, tronco + 1, t);
        if (o == Oficio.lenador || o == Oficio.cantero) l.pon(const ['m..m', 'm..m', 'm..m'], x + 2, tronco, t);
      }
      l.pon(espaldas ? _nuca : _cara, x, y, t);
      if (!espaldas && !bebe && p.id % 3 == 1) l.pon(const ['.hhhh', 'hhhhh', '.hhh'], x + 2, y + 4, t);
      if (p.rebelde) {
        l.pon(const ['.......', 'rrrrrrr', 'rRrrrrr', 'r'], x, y - 1, t);
        l.caja(x - 2, y + 1, 2, 1, rojoA);
      } else if (_gorros[o] case final (List<String>, int, int) g) {
        l.pon(espaldas && o == Oficio.inventor ? const ['', 'YYYYYYY'] : g.$1, x + g.$2, y + g.$3, t);
      }
      if (panuelo != null) {
        l.caja(x, tronco - 1, 7, 2, panuelo);
        l.caja(x - 1, tronco, 2, 3, _mas(panuelo, -.2));
      }
      // Los brazos, y lo que llevan en la mano.
      final cosa = arma != null ? _armas[arma]! : util ? _utiles[o] : null, brazo = bebe ? tronco : tronco + 1;
      if (_cargas[lleva] case final (List<String>, int, int) g) {
        final alHombro = g.$3 < 2;
        l
          ..pon(g.$1, x + g.$2, tronco + g.$3 - (alHombro ? 1 : 2), t)
          ..pon(alHombro ? const ['.s', '.c', 'cc'] : const ['cc', '.cs'], x + 5, tronco - (alHombro ? 1 : -1), t);
      } else if (golpe && cosa != null) {
        // La herramienta va por encima del hombro y baja con todo el cuerpo.
        final (mx, my, g) = const [(4.0, -3.0, -48.0), (7.0, -3.0, 18.0), (8.0, 3.0, 96.0), (8.0, 2.0, 78.0)][fase];
        l.gira(cosa, x + mx, brazo + my, g, t);
        for (var k = 0; k <= 3; k++) {
          l.caja(x + 4 + (mx - 4) * k / 3, brazo + my * k / 3, 2, 2, k == 3 ? t['s'] : t['c']);
        }
      } else if (pose == Pose.agachada) {
        l.pon(fase.isEven ? const ['cc..', '.cc.', '..cs'] : const ['cc..', '.ccs'], x + 5, brazo, t);
      } else if (pose == Pose.sentada) {
        l.pon(fase.isEven ? const ['ccs', '...'] : const ['cc.', '.cs'], x + 5, brazo, t);
      } else if (cosa == null) {
        final d = paso.isOdd ? 1 : 0;
        l
          ..pon(const ['C', 'C', 'S'], x - 1 - d, brazo, t)
          ..pon(const ['c', 'c', 's'], x + 7 + d, brazo, t);
      } else {
        l.pon(const ['C', 'C', 'S'], x - 1, brazo, t);
        if (arma == Arma.mosquete || arma == Arma.ballesta) {
          final f = _tumba(cosa);
          l
            ..pon(f, x + 8, brazo + 1 - f.length ~/ 2, t)
            ..pon(const ['cccs'], x + 5, brazo + 1, t);
        } else {
          l
            ..pon(cosa, x + 8, max(1, brazo + 4 - cosa.length), t)
            ..pon(const ['.c.', 'ccs'], x + 6, brazo, t);
        }
      }
      l.contorno();
      return l.imagen(espejo: izquierda);
    }();
  }

  /// Un muerto. Brazos por delante y la ropa que llevaba.
  static ui.Image zombi(int paso, [Muerto m = Muerto.normal, int id = 0, bool izquierda = false]) => _hechos['z${m.name}$paso${id % 5}$izquierda'] ??= () {
        final c = const [Color(0xFF5E6478), Color(0xFF7A3B33), Color(0xFF4F6B57), Color(0xFF6B5846), Color(0xFF55507A)][id % 5], piel = switch (m) { Muerto.normal => const Color(0xFF8FB07C), Muerto.corredor => const Color(0xFFD0C08C), Muerto.bruto => const Color(0xFF6F9468), Muerto.saqueador => _pieles[id % 4] };
        final t = {..._tinte, 'z': piel, 's': piel, 'S': _mas(piel, -.25), 'f': piel, 'h': const Color(0xFF3A3A3E), 'e': const Color(0xFFFF4B4B), 'c': c, 'C': _mas(c, -.3), 'L': _mas(c, .15), 'D': c, 'j': _mas(c, -.45), 't': const Color(0xFF35384A), 'q': _mas(piel, -.3)};
        if (m == Muerto.bruto) {
          return (Lienzo(28, 26)
                ..pon(_dibujos['bruto$paso']!, 5, 8, t)
                ..contorno())
              .imagen(espejo: izquierda);
        }
        if (m == Muerto.saqueador) {
          return (Lienzo(28, 26)
                ..pon(_piernas[paso + 1], 10, 21, t)
                ..pon(const ['.lll', 'lMMl', 'lMMl', '.ll.'], 6, 15, t)
                ..pon(_torso, 10, 16, t)
                ..pon(_cara, 10, 10, {...t, 'e': tintaA})
                ..pon(const ['..jjjj..', '.jjjjjj.', 'jjjj....', 'jjj.....', 'jjjrrrrr', 'jjjrrrr.'], 9, 9, t)
                ..pon(paso == 0 ? _armas[Arma.hacha]! : _tumba(_armas[Arma.hacha]!), 18, paso == 0 ? 13 : 16, t)
                ..pon(const ['ccs'], 16, 18, t)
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

  /// El mapa grande, como dibujado con pluma: sierras, bosques y el mar al sudoeste.
  static ui.Image mundo() => _hechos['mundo'] ??= () {
        final l = Lienzo(mundoAncho.toInt(), mundoAlto.toInt())..caja(0, 0, mundoAncho, mundoAlto, const Color(0xFFFBFAF6)), z = Random(7);
        double costa(double x) => 84 + x * .52 + sin(x * .17) * 4 + sin(x * .5) * 1.5;
        for (var x = 0; x < mundoAncho; x++) {
          for (var y = 0; y < mundoAlto; y++) {
            final d = y - costa(x.toDouble());
            if (d >= 0 && d < 1.3) l.punto(x, y, tintaA);
            if (d >= 1.3) l.punto(x, y, d < 5 ? const Color(0xFFE3EEF2) : (y % 5 == 0 && (x + y * 3) % 14 < 5) ? const Color(0xFF8FB4C4) : const Color(0xFFD3E4EB));
          }
        }
        void monte(int x, int y, int h) {
          for (var j = 0; j < h; j++) {
            final a = (j * .8 + sin(j * .9 + x) * 1.2).round(), b = (j * .95 + cos(j * .8 + x) * 1.2).round();
            l
              ..caja(x - a, y + j, a + b, 1, const Color(0xFFFBFAF6))
              ..punto(x - a, y + j, tintaA)
              ..punto(x + b, y + j, tintaA);
            // La ladera en sombra, a rayas.
            for (var i = 1; i < b; i++) {
              if ((i * 2 + j) % 5 == 0 && i > j * .15) l.punto(x + i, y + j, j % 3 == 0 ? humo : tintaA);
            }
            if (j > 3 && j % 4 == 1) l.punto(x - a ~/ 2, y + j, humo);
          }
        }

        for (final (x, y, h) in const [(64, 4, 20), (78, 8, 15), (52, 12, 14), (118, 6, 18), (106, 12, 12), (8, 44, 22), (20, 52, 17), (168, 54, 20), (156, 62, 15), (174, 68, 14), (88, 96, 15), (100, 102, 11), (134, 112, 14)]) {
          monte(x, y, h);
        }
        for (var k = 0; k < 150; k++) {
          final x = 4 + z.nextInt(172), y = 8 + z.nextInt(116);
          if (y > costa(x.toDouble()) - 6 || Punto(x.toDouble(), y.toDouble()).a(const Punto(90, 68)) < 15 || (x * .06 + y * .08).round().isEven && z.nextInt(3) > 0) continue;
          l.pon(const ['..k..', '.kkk.', '..k..', 'kkkkk', '..k..'], x - 2, y - 4);
        }
        return l.imagen();
      }();
}
