part of 'aldea_dibujos.dart';

/// La gente de Empalizada: menuda, con la cabeza grande y el oficio a la espalda. Mide doce píxeles.
///
/// Se monta por capas: mochila, piernas, abrigo, cabeza, cara, gorro y lo que lleva en la mano; el contorno se pone solo.
/// Para un oficio nuevo basta una línea en `ropa`, `_gorros`, `_mochilas` y `_utiles`, y otra en `_sombrero` para el retrato.

/// La cara que pone. Se ve en el mapa y en el retrato.
enum Cara { normal, alegre, triste, enfado, susto }

Cara caraDe(Persona p) => p.miedo > 55 || p.hace == Hace.huye
    ? Cara.susto
    : p.fase > 0 || p.rebelde || p.hace == Hace.pelea || p.hace == Hace.protesta || p.huelga > 0 && p.apoyo < 30
        ? Cara.enfado
        : p.hace == Hace.duelo || p.animo < 45 || p.enferma
            ? Cara.triste
            : p.animo > 72 || p.hace == Hace.boda
                ? Cara.alegre
                : Cara.normal;

/// Lo que cada cual está haciendo con el cuerpo. `golpea` sirve para talar, picar, martillear y pelear.
enum Pose { pie, golpea, agachada, sentada }

/// El abrigo de quien gobierna, a elegir.
const abrigos = [Color(0xFFC62F3B), Color(0xFF2F6FB0), Color(0xFFE0A63E), Color(0xFF7D62A8), Color(0xFF2F8C6E), Color(0xFF2B2E3D)];

const _gorros = <Oficio, (List<String>, int, int)>{
  Oficio.cazador: (['..MMM..', '.MlMMM.', 'mmmmmmm'], -1, -1),
  Oficio.pescador: (['..yyyy..', '.yyyyyy.', 'YYYYYYYY'], -1, -1),
  Oficio.carnicero: (['.wwww', '.wwwn'], 0, -1),
  Oficio.lenador: (['..ww..', '.rrrr.', 'rrrrrr', 'RRRRRR'], 0, -2),
  Oficio.constructor: (['..ll...', '.lyyll.', 'lllllllM'], -1, -1),
  Oficio.herrero: (['kddddk', 'ddddd.'], 0, 0),
  Oficio.guardia: (['..rr..', '.gwgg.', 'gwgggd', 'g....d'], 0, -1),
  Oficio.sanador: (['.wwww.', 'wwwrww', 'ww....', 'ww....'], 0, 0),
  Oficio.educador: (['.PPPPP.', 'PPPPPPP'], -1, -1),
  Oficio.inventor: (['', '', 'YYBYBY'], 0, 0),
  Oficio.explorador: (['..vvv..', '.vvvvv.', 'Vvvvvvv', 'Vv.....', 'Vv.....'], -1, -1),
  Oficio.hogar: (['.pppp.', 'pppwpp', 'pp....'], 0, 0),
  Oficio.cantero: (['.dggg..', 'dddggyy'], 0, -1),
};

/// Lo que cada oficio lleva a la espalda: es lo que se reconoce de lejos.
const _mochilas = <Oficio, List<String>>{
  Oficio.cazador: ['w.w.', 'r.r.', 'MMMl', 'mMMl', 'mMMl', '.mm.'],
  Oficio.pescador: ['.Bb.', 'BbBb', 'lMlM', 'MlMl', 'lMlM', '.mm.'],
  Oficio.carnicero: ['.ll.', 'rrwr', 'rwRr', 'rRRr', 'RRRR'],
  Oficio.lenador: ['.ll.', 'lyMM', 'MMMM', 'lyMM', 'MMMM', '.mm.'],
  Oficio.constructor: ['l.l.', 'l.lM', 'lMlM', 'lMlM', 'lMlM', 'l.l.'],
  Oficio.herrero: ['gddd', 'gddd', 'dddk', '.MM.', '.MM.', '.MM.'],
  Oficio.guardia: ['.gg.', 'grrg', 'rwwr', 'rwwr', 'grrg', '.gg.'],
  Oficio.sanador: ['wwww', 'wrrw', 'rrrr', 'wrrw', 'nnnn'],
  Oficio.educador: ['yrb.', 'yrbv', 'yrbv', 'yrbv', 'mmmm'],
  Oficio.inventor: ['.y..', 'yBy.', '.yd.', 'gddg', 'dyyd', 'gddg'],
  Oficio.explorador: ['xXxX', 'XxXx', 'vVVv', 'vllv', 'VvvV', 'VVVV'],
  Oficio.hogar: ['.v.v', 'vVvV', 'lMlM', 'MlMl', '.mm.'],
  Oficio.cantero: ['M.wM', 'Mgwg', 'gggd', 'Mgdd', 'MMMM'],
};
const _hatillo = ['.xx.', 'xXXx', 'xXXx', 'XXXX'], _capa = ['kk..', 'kkkk', 'kkkk', 'kkkk'];

/// Herramientas en vertical, con el mango abajo. Tumbadas, se giran solas.
const _utiles = <Oficio, List<String>>{
  Oficio.cazador: ['M..', 'wM.', 'w.M', 'w.M', 'wM.', 'M..'],
  Oficio.pescador: ['..B', '.MB', '.M', '.M', 'M', 'M', 'M'],
  Oficio.carnicero: ['gw', 'gw', 'm', 'm'],
  Oficio.lenador: ['Mgw', 'Mgw', 'M', 'M', 'M'],
  Oficio.constructor: ['dgd', '.M', '.M', '.M'],
  Oficio.herrero: ['ddg', 'kdd', '.M', '.M'],
  Oficio.sanador: ['.r.', 'rwr', '.r.'],
  Oficio.educador: ['rw', 'rw'],
  Oficio.inventor: ['yBy', '.g'],
  Oficio.explorador: ['.k.', 'oyo', '.k.'],
  Oficio.hogar: ['l', 'l', 'l', 'll'],
  Oficio.cantero: ['ggggg', 'g.M.g', '..M', '..M', '..M'],
};
const _armas = <Arma, List<String>>{
  Arma.palo: ['lM', 'MM', '.M', '.M'],
  Arma.cuchillo: ['w', 'w', 'm'],
  Arma.lanza: ['w', 'g', 'M', 'M', 'M', 'M', 'M', 'M'],
  Arma.hacha: ['gwM', 'gwM', '..M', '..M', '..M'],
  Arma.arco: ['M..', 'wM.', 'w.M', 'w.M', 'wM.', 'M..'],
  Arma.ballesta: ['w.w', 'MgM', '.M', '.m'],
  Arma.mosquete: ['g', 'd', 'd', 'dM', 'M', 'm'],
};

/// Lo que se lleva encima: dibujo y sitio respecto al cuello.
const _cargas = <String, (List<String>, int, int)>{
  'madera': (['.llllllll', 'lyMMMMMMl', '.mmmmmmm.'], -3, -1),
  'tabla': (['lllllllllll', 'MMMMMMMMMMM'], -4, 0),
  'ciervo': (['m.m......', '.mMMMMMn.', '..Ml..lM.'], -2, -2),
  'pescado': (['.bB.B.', 'lMlMlM', 'MlMlMl'], 1, 2),
  'piedra': (['.gwgg.', 'lMlMlM', 'MlMlMl'], 1, 2),
};

const _cabeza = ['.hhhh.', 'hhhhhh', 'hhssss', 'hsssss', '.Ssss.'], _nuca = ['.hhhh.', 'hhhhhh', 'hhhhhh', 'hhhhhh', '.hhhh.'], _abrigo = ['CcccL', 'CcccL', 'CccCL'];
const _piernas = <List<String>>[
  ['.t.t.', '.q.q.'],
  ['.t.t.', 'q..q.'],
  ['..tt.', '..qq.'],
  ['.t.t.', '.q..q'],
];

/// Los pelos de punta de cada especie. Se dibujan mirando a la derecha, con dos pasos.
const _fauna = <Especie, List<List<String>>>{
  Especie.perro: [['.....a.a', '.....aAk', 'a...aaae', '.aaaaaa.', '.aAaaA..', '.a.a.a..'], ['a....a.a', '.....aAk', '.a..aaae', '.aaaaaa.', '.aAaaA..', 'a..a.a..']],
  Especie.gallina: [['...r.', 'w.wky', 'wwww.', '.ww..', '..Y..'], ['.....', 'w..r.', 'wwwky', '.wwwy', '.Y...']],
  Especie.cabra: [['.....m.m', '.....www', '.....wkw', 'wwwwwww.', 'wnwwwnx.', 'w.w.w.w.'], ['.....m.m', '.....www', '.....wkw', 'wwwwwww.', 'wnwwwnx.', '.ww..ww.']],
  Especie.ciervo: [['.....m.m.m', '......mmm.', '......MMk.', 'n....MMMM.', '.MMMMMM...', '.MlMMlM...', '.M.M.M.M..', '.m.m.m.m..'], ['.....m.m.m', '......mmm.', '......MMk.', 'n....MMMM.', '.MMMMMM...', '.MlMMlM...', 'M..M.M..M.', 'm...m....m']],
  Especie.conejo: [['..x.x', '..xxx', 'xxxkx', 'xxxx.'], ['...xx', 'x.xxx', 'xxxkx', '.x..x']],
  Especie.lobo: [['......d.d', '......ddd', 'd....ddyk', '.dddddddd', '.dgddgd..', '.d.d.d.d.'], ['d.....d.d', '......ddd', '.d...ddyk', '.dddddddd', '.dgddgd..', 'd..d..d.d']],
  Especie.cuervo: [['..kk.', 'kkkyo', '.kk..'], ['k.kk.', '.kkyo', '.k.k.']],
};
const _bruto = [['....kddddk....', '....zzzzzz....', '....zezzez....', '....zkwkwz....', '.DDDDDDDDDDDD.', 'zDDDrDDDDDDDDz', 'zzDDrrDDDDDDzz', 'zz.DDDDDDDD.zz', 'zz.mmmmmmmm.zz', '...ttt..ttt...', '...ttt..ttt...', '...qqq..qqqq..'], ['....kddddk....', '....zzzzzz....', '....zezzez....', '....zkwkwz..z.', '.DDDDDDDDDDDzz', 'zDDDrDDDDDDDDz', 'zzDDrrDDDDDD..', 'zz.DDDDDDDD...', 'zz.mmmmmmmm...', '...tttttttt...', '..ttt...ttt...', '..qqq...qqqq..']];

class Gente {
  static final _hechos = <String, ui.Image>{};

  /// Los colores de alguien: piel, pelo y ropa de su oficio.
  static Map<String, Color> tonos(Persona p) {
    final o = p.oficio, c = o == null ? (p.menor ? const Color(0xFFE0B04C) : humo) : ropa[o]!, piel = p.enferma || p.mordida >= 0 ? const Color(0xFF9CBF7F) : _pieles[p.id * 3 % 4];
    return {
      ..._tinte, 'h': p.mayor ? const Color(0xFFD5D8DE) : _pelos[p.id * 5 % 7 % 6], 's': piel, 'S': _mas(piel, -.2), 'f': _mas(piel, .15), 'e': tintaA, //
      'c': c, 'C': _mas(c, -.28), 'L': _mas(c, .22), 'j': _mas(c, -.5), 't': const [Color(0xFF3D4259), Color(0xFF54443C), Color(0xFF2E3B3A)][p.id % 3], 'q': const Color(0xFF2B2024),
    };
  }

  /// Dónde caen los pies dentro de la imagen de una persona.
  static const pie = Offset(12, 21);

  /// Los rasgos: dos ojos y lo que siente. `x` e `y`, la esquina de la cabeza.
  static void _rasgos(Lienzo l, int x, int y, Cara k, Map<String, Color> t) {
    final piel = t['s']!;
    l
      ..punto(x + 3, y + 3, tintaA)
      ..punto(x + 5, y + 3, tintaA);
    switch (k) {
      case Cara.normal:
        break;
      case Cara.alegre:
        l
          ..punto(x + 2, y + 4, Color.lerp(piel, rojoA, .45))
          ..punto(x + 4, y + 4, const Color(0xFF8E2230))
          ..punto(x + 3, y + 4, const Color(0xFF8E2230));
      case Cara.triste:
        l
          ..punto(x + 5, y + 4, const Color(0xFF6FB6E8))
          ..punto(x + 3, y + 4, const Color(0xFF6FB6E8));
      case Cara.enfado:
        l
          ..caja(x + 2, y + 2, 4, 1, Color.lerp(piel, rojoA, .55))
          ..punto(x + 3, y + 2, tintaA)
          ..punto(x + 5, y + 2, tintaA)
          ..punto(x + 4, y + 4, tintaA);
      case Cara.susto:
        l
          ..punto(x + 3, y + 2, Colors.white)
          ..punto(x + 5, y + 2, Colors.white)
          ..punto(x + 4, y + 4, tintaA);
    }
  }

  /// Alguien. `paso` es la pierna (0 quieto, 1 a 4 andando); `fase`, el momento del gesto: 0 coge impulso, 1 baja, 2 golpea, 3 recoge.
  static ui.Image persona(Persona p, {Cara cara = Cara.normal, int paso = 0, Pose pose = Pose.pie, int fase = 0, bool izquierda = false, bool espaldas = false, Arma? arma, bool util = false, String lleva = '', Color? panuelo}) {
    final o = p.oficio, malo = p.enferma || p.mordida >= 0;
    return _hechos['g${p.id % 84}${o?.index}$malo${p.mayor}${p.menor}${p.rebelde}${espaldas ? 0 : cara.index}$paso${pose.index}$fase$izquierda$espaldas${arma?.index}$util$lleva${panuelo?.toARGB32()}'] ??=
        _monta(tonos(p), o, id: p.id, menor: p.menor, rebelde: p.rebelde, cara: cara, paso: paso, pose: pose, fase: fase, izquierda: izquierda, espaldas: espaldas, arma: arma, util: util, lleva: lleva, panuelo: panuelo);
  }

  /// Quien gobierna: capucha y abrigo del color elegido, bufanda blanca y nada de oficio.
  static ui.Image yo(int color, {int paso = 0, bool izquierda = false, bool espaldas = false, Pose pose = Pose.pie, int fase = 0, Oficio? ayuda}) => _hechos['yo$color$paso$izquierda$espaldas${pose.index}$fase${ayuda?.index}'] ??= () {
        final c = abrigos[color % abrigos.length], piel = _pieles[1];
        return _monta({..._tinte, 'h': _pelos[1], 's': piel, 'S': _mas(piel, -.2), 'e': tintaA, 'c': c, 'C': _mas(c, -.28), 'L': _mas(c, .22), 'k': _mas(c, -.35), 't': const Color(0xFF3D4259), 'q': const Color(0xFF2B2024)}, ayuda,
            tuyo: true, paso: paso, izquierda: izquierda, espaldas: espaldas, pose: pose, fase: fase, util: ayuda != null, panuelo: Colors.white);
      }();

  static ui.Image _monta(Map<String, Color> t, Oficio? o, {int id = 1, bool menor = false, bool rebelde = false, bool tuyo = false, Cara cara = Cara.normal, int paso = 0, Pose pose = Pose.pie, int fase = 0, bool izquierda = false, bool espaldas = false, Arma? arma, bool util = false, String lleva = '', Color? panuelo}) {
    final l = Lienzo(26, 23), golpe = pose == Pose.golpea, rizo = id * 7 % 5;
    // El cuerpo se echa hacia atrás para coger impulso y hacia delante al golpear.
    final inclina = golpe ? const [-1, 0, 1, 1][fase] : pose == Pose.agachada ? 1 : 0, baja = pose == Pose.sentada || pose == Pose.agachada ? 1 : golpe && fase == 2 ? 1 : paso.isEven && paso > 0 ? -1 : 0;
    // De abajo arriba. Los pies, siempre en la fila 20.
    final tronco = (menor ? 18 : 16) + baja, cab = tronco - 5, x = 10 + inclina, mochila = tuyo ? _capa : menor ? null : _mochilas[o] ?? _hatillo;
    if (mochila != null && !espaldas) l.pon(mochila, x - 4, tronco - (mochila.length > 4 ? 2 : 1), t);
    if (rizo > 2 && !espaldas) l.pon(const ['h', 'hh', 'h'], x - 1, cab + 3, t);
    final piernas = switch (pose) { Pose.sentada => const ['.tttt.', '...qq'], Pose.agachada => const ['.tttt', 'qq.qq'], Pose.golpea => const ['.t.t.', 'q...q'], _ => _piernas[const [0, 1, 2, 3, 2][paso]] };
    l
      ..pon(menor ? piernas.sublist(1) : piernas, 10, menor ? 20 : 19, t)
      ..pon(menor ? _abrigo.sublist(1) : _abrigo, x, tronco, t);
    // Los sanadores, quien enseña y quien cocina llevan abrigo largo.
    if (!menor && pose == Pose.pie && (o == Oficio.sanador || o == Oficio.educador || o == Oficio.hogar)) l.pon(const ['CccCL'], x, tronco + 3, t);
    if (!espaldas) {
      if (o == Oficio.carnicero || o == Oficio.hogar) l.pon(const ['www', 'wwn'], x + 2, tronco + 1, t);
      if (o == Oficio.herrero) l.pon(const ['mmm', 'mmm'], x + 2, tronco + 1, t);
      if (o == Oficio.guardia) l.pon(const ['y', 'y'], x + 3, tronco + 1, t);
    }
    l.pon(espaldas ? _nuca : _cabeza, x - 1, cab, t);
    if (!espaldas) {
      if (!menor && !tuyo && id % 3 == 1) l.pon(const ['.hhhh'], x, cab + 4, t);
      _rasgos(l, x - 1, cab, cara, t);
    }
    if (tuyo) {
      l.pon(espaldas ? const ['.cccc.', 'cccccc', 'cccccc', 'Cccccc', '.CCcc.'] : const ['.cccL.', 'cccccL', 'Cc....', 'Cc....', '.C....'], x - 1, cab, t);
      l.punto(x + 1, cab - 1, t['c']);
    } else if (rebelde) {
      l
        ..pon(const ['.rrrr.', 'rrrrrr'], x - 1, cab, t)
        ..caja(x - 3, cab + 1, 2, 1, rojoA);
    } else if (_gorros[o] case final (List<String>, int, int) g when !menor) {
      l.pon(espaldas && o == Oficio.inventor ? const [''] : g.$1, x - 1 + g.$2, cab + g.$3, t);
    } else if (menor) {
      // Gorro de lana con pompón, de un color distinto cada cual.
      final k = [rojoA, const Color(0xFF4E7FB5), const Color(0xFF58A06B), const Color(0xFFE38BA5)][id % 4];
      l
        ..caja(x, cab - 1, 4, 1, k)
        ..caja(x - 1, cab, 6, 1, k)
        ..caja(x + 1, cab - 2, 2, 1, Colors.white);
    }
    if (panuelo != null) {
      l
        ..caja(x, tronco, 5, 1, panuelo)
        ..punto(x - 1, tronco + 1, _mas(panuelo, -.15));
    }
    // De espaldas, lo que se ve es la mochila entera.
    if (espaldas && mochila != null) l.pon(mochila, x + (tuyo ? 0 : 1), tronco - (mochila.length > 5 ? 2 : 1), t);
    final cosa = arma != null ? _armas[arma]! : util ? _utiles[o] : null, brazo = tronco + 1;
    if (_cargas[lleva] case final (List<String>, int, int) g) {
      final alHombro = g.$3 < 2;
      l
        ..pon(g.$1, x + g.$2, tronco + g.$3 - (alHombro ? 1 : 1), t)
        ..pon(alHombro ? const ['s', 'c'] : const ['cs'], x + 4, tronco + (alHombro ? 0 : 1), t);
    } else if (golpe && cosa != null) {
      // La herramienta va por encima del hombro y baja con todo el cuerpo.
      final (mx, my, g) = const [(2.0, -2.0, -48.0), (5.0, -2.0, 18.0), (5.0, 1.0, 96.0), (5.0, 1.0, 78.0)][fase];
      l
        ..gira(cosa, x + mx, brazo + my, g, t)
        ..caja(x + 3 + (mx - 3) / 2, brazo + my / 2, 1, 1, t['c'])
        ..caja(x + mx, brazo + my, 1, 1, t['s']);
    } else if (pose == Pose.agachada) {
      l.pon(fase.isEven ? const ['c.', 'cs'] : const ['cs'], x + 5, brazo, t);
    } else if (pose == Pose.sentada) {
      l.pon(const ['cs'], x + 4, fase.isEven ? brazo : brazo + 1, t);
    } else if (cosa == null) {
      if (mochila == null || espaldas) l.pon(const ['C', 'S'], x - 1, brazo, t);
      l.pon(const ['c', 's'], x + 5, brazo + (paso.isOdd ? -1 : 0), t);
    } else if (arma == Arma.mosquete || arma == Arma.ballesta) {
      final f = _tumba(cosa);
      l
        ..pon(f, x + 5, brazo - f.length ~/ 2, t)
        ..pon(const ['cs'], x + 4, brazo, t);
    } else {
      l
        ..pon(cosa, x + 6, max(1, brazo + 3 - cosa.length), t)
        ..pon(const ['cs'], x + 5, brazo, t);
    }
    l.contorno();
    return l.imagen(espejo: izquierda);
  }

  /// Un muerto. Brazos por delante y la ropa que llevaba.
  static ui.Image zombi(int paso, [Muerto m = Muerto.normal, int id = 0, bool izquierda = false]) => _hechos['z${m.name}$paso${id % 5}$izquierda'] ??= () {
        final c = const [Color(0xFF5E6478), Color(0xFF7A3B33), Color(0xFF4F6B57), Color(0xFF6B5846), Color(0xFF55507A)][id % 5], piel = switch (m) { Muerto.normal => const Color(0xFF8FB07C), Muerto.corredor => const Color(0xFFD0C08C), Muerto.bruto => const Color(0xFF6F9468), Muerto.saqueador => _pieles[id % 4] };
        final t = {..._tinte, 'z': piel, 's': piel, 'S': _mas(piel, -.25), 'h': const Color(0xFF3A3A3E), 'e': const Color(0xFFFF4B4B), 'c': c, 'C': _mas(c, -.3), 'L': _mas(c, .15), 'D': c, 'j': _mas(c, -.45), 't': const Color(0xFF35384A), 'q': _mas(piel, -.3)}, l = Lienzo(24, 22);
        switch (m) {
          case Muerto.bruto:
            l.pon(_bruto[paso], 5, 9, t);
          case Muerto.saqueador:
            l
              ..pon(const ['.lll', 'lMMl', 'lMMl', '.ll.'], 6, 15, t)
              ..pon(_piernas[paso * 2 + 1], 10, 19, t)
              ..pon(_abrigo, 10, 16, t)
              ..pon(_cabeza, 9, 11, t)
              ..pon(const ['.jjjj.', 'jjjjjj', 'jj....', 'j.....', 'jrrrrr'], 9, 11, t)
              ..punto(12, 14, tintaA)
              ..punto(14, 14, tintaA)
              ..pon(paso == 0 ? _armas[Arma.hacha]! : _tumba(_armas[Arma.hacha]!), 15, paso == 0 ? 14 : 16, t);
          default:
            final d = m == Muerto.corredor ? 2 : 1;
            l
              ..pon(_piernas[paso * 2 + 1], 10, 19, t)
              ..pon(const ['CcccL', 'CcrcL', 'C.rcL'], 10, 16, t)
              ..pon(m == Muerto.corredor ? const ['......', '.h.h..', 'zzzzzz', 'zzezez', '.zkkk.'] : const ['.hh.h.', 'hhhhz.', 'hzzzzz', 'zzezez', '.zzkk.'], 9 + d, 11, t)
              ..pon(paso == 0 ? const ['cczz', '....', 'czz'] : const ['cczz', 'czz.'], 14, 16, t);
        }
        l.contorno();
        return l.imagen(espejo: izquierda);
      }();

  static ui.Image animal(Especie e, int id, {int paso = 0, bool izquierda = false}) => _hechos['b${e.index}${id % 5}$paso$izquierda'] ??= () {
        final pelo = const [Color(0xFFC58B52), Color(0xFF4A3B36), Color(0xFFE9DFC8), Color(0xFF8A8F9E), Color(0xFFA5552F)][id % 5], f = _fauna[e]![paso];
        final l = Lienzo(f.map((x) => x.length).reduce(max) + 2, f.length + 2)..pon(f, 1, 1, {..._tinte, 'a': pelo, 'A': _mas(pelo, -.3), 'e': _mas(pelo, .35)});
        l.contorno();
        return l.imagen(espejo: izquierda);
      }();

  // ---------------------------------------------------------------- El retrato

  static bool _conBarba(Persona p) => !p.menor && p.id % 3 > 0 && nombresConBarba.contains(p.nombre);

  /// El busto, de cuarenta píxeles, con la misma cara que en el mapa.
  static ui.Image busto(Persona p, Cara k, {bool parpadea = false}) => _hechos['r${p.id % 84}${_conBarba(p)}${p.oficio?.index}${p.enferma || p.mordida >= 0}${p.mayor}${p.menor}${p.rebelde}${k.index}$parpadea'] ??= () {
        final t = tonos(p), l = Lienzo(40, 40), piel = t['s']!, pelo = t['h']!, c = t['c']!, menor = p.menor, rizo = p.id * 7 % 5, cy = menor ? 22.0 : 20.0, barba = _conBarba(p);
        Color tono(Color b, double u, double v) => u < -.55 || v > .75 ? _mas(b, -.2) : u > .45 && v < .2 ? _mas(b, .12) : b;
        // Pelo largo, por detrás.
        if (rizo > 2 || menor && p.id.isEven) l.elipse(19, cy + 5, 12, 11, (u, v) => tono(_mas(pelo, -.12), u, v));
        // Los hombros y el cuello.
        l
          ..elipse(20, 43, menor ? 13 : 16, menor ? 11 : 13, (u, v) => tono(c, u, v))
          ..caja(17, cy + 8, 7, 4, _mas(piel, -.25))
          ..elipse(20, cy + 12, 7, 2.6, (u, v) => _mas(c, .28));
        // La cabeza, las orejas y la nariz.
        l
          ..elipse(10, cy + 1, 2.2, 3, (_, _) => _mas(piel, -.12))
          ..elipse(30, cy + 1, 2.2, 3, (_, _) => piel)
          ..elipse(20, cy, 10, 10.4, (u, v) => tono(piel, u, v));
        if (barba) l.elipse(20, cy + 5, 9.6, 6.2, (u, v) => v < -.35 && u.abs() < .75 ? null : tono(pelo, u, v));
        // El pelo, por delante.
        switch (rizo) {
          case 0:
            l.elipse(20, cy - 5, 10.6, 6.6, (u, v) => v > .1 + u * .5 ? null : tono(pelo, u, v));
          case 1:
            for (var i = 0; i < 6; i++) {
              l.elipse(11.5 + i * 3.4, cy - 7 + (i - 2.5).abs() * .9, 3.4, 3.6, (u, v) => tono(pelo, u, v));
            }
          case 2:
            l
              ..elipse(20, cy - 6, 10.4, 5.4, (u, v) => v > .2 ? null : tono(pelo, u, v))
              ..elipse(20, cy - 12, 3.8, 3.4, (u, v) => tono(pelo, u, v));
          case 3:
            l.elipse(20, cy - 4, 11, 7.6, (u, v) => v > .15 - u.abs() * .4 + (u.abs() > .8 ? 1 : 0) ? null : tono(pelo, u, v));
          default:
            l.elipse(20, cy - 5, 11, 7, (u, v) => v > .55 - (u - .1).abs() * .2 && u.abs() < .78 ? null : tono(pelo, u, v));
        }
        // Los ojos y las cejas dicen lo que siente.
        final ey = cy.toInt(), ojo = parpadea ? 1 : k == Cara.susto ? 4 : 3;
        for (final (x, d) in const [(14, 1), (23, -1)]) {
          if (parpadea || k == Cara.alegre && p.animo > 85) {
            l.caja(x, ey + 1, 4, 1, tintaA);
          } else {
            l
              ..caja(x, ey - ojo + 3, 4, ojo, Colors.white)
              ..caja(x + (d > 0 ? 1 : 0), ey - ojo + 3, k == Cara.susto ? 1 : 3, ojo, tintaA)
              ..punto(x + (d > 0 ? 1 : 0), ey - ojo + 3, Colors.white);
          }
          final ceja = _mas(pelo, -.35);
          for (var i = 0; i < 5; i++) {
            final dentro = d > 0 ? i : 4 - i, sube = switch (k) { Cara.enfado => dentro ~/ 2, Cara.triste || Cara.susto => -(dentro ~/ 2) + 1, Cara.alegre => i == 0 || i == 4 ? 0 : -1, _ => 0 };
            l.caja(x - .0 + i - (d > 0 ? 0 : 1), ey - 3 + sube, 1, k == Cara.enfado ? 2 : 1, ceja);
          }
        }
        l
          ..caja(19, ey + 3, 3, 1, _mas(piel, -.28))
          ..punto(21, ey + 2, _mas(piel, -.14));
        final by = ey + 6, labio = Color.lerp(piel, const Color(0xFF7A1F2A), .8)!;
        switch (k) {
          case Cara.normal:
            l.caja(17, by, 7, 1, labio);
          case Cara.alegre:
            l
              ..caja(16, by - 1, 9, 1, labio)
              ..caja(17, by, 7, 1, Colors.white)
              ..caja(18, by + 1, 5, 1, labio)
              ..elipse(13, ey + 4, 2, 1.4, (_, _) => Color.lerp(piel, rojoA, .35))
              ..elipse(27, ey + 4, 2, 1.4, (_, _) => Color.lerp(piel, rojoA, .35));
          case Cara.triste:
            l
              ..caja(18, by, 5, 1, labio)
              ..punto(17, by + 1, labio)
              ..punto(23, by + 1, labio)
              ..caja(15, ey + 4, 1, 3, const Color(0xFF6FB6E8));
          case Cara.enfado:
            l
              ..caja(17, by, 7, 2, labio)
              ..caja(18, by, 1, 2, Colors.white)
              ..caja(20, by, 1, 2, Colors.white)
              ..caja(22, by, 1, 2, Colors.white);
          case Cara.susto:
            l.elipse(20, by.toDouble() + .5, 2.4, 2, (_, _) => labio);
        }
        if (p.mayor) {
          l
            ..caja(12, ey + 5, 1, 3, _mas(piel, -.22))
            ..caja(28, ey + 5, 1, 3, _mas(piel, -.22))
            ..caja(16, ey - 6, 8, 1, _mas(piel, -.14));
        }
        if (menor) {
          for (final x in const [13, 15, 25, 27]) {
            l.punto(x, ey + 4 + x % 2, _mas(piel, -.3));
          }
        }
        if (p.enferma) l.caja(26, ey - 6, 2, 4, const Color(0xFF6FB6E8));
        _sombrero(l, p, cy);
        l.contorno();
        return l.imagen();
      }();

  /// Lo que lleva en la cabeza según el oficio.
  static void _sombrero(Lienzo l, Persona p, double cy) {
    Color s(Color b, double u, double v) => u < -.5 ? _mas(b, -.22) : u > .3 && v < 0 ? _mas(b, .16) : b;
    void casquete(Color k, {double alto = 9, double ancho = 11.4, double corta = .1}) => l.elipse(20, cy - 4.5, ancho, alto, (u, v) => v > corta ? null : s(k, u, v));
    void ala(Color k, double r, [double y = 0]) => l.elipse(20, cy - 4 + y, r, 2.1, (u, v) => s(_mas(k, -.12), u, v));
    if (p.rebelde) {
      casquete(rojoA, alto: 7);
      l
        ..caja(5, cy - 5, 5, 2, _mas(rojoA, -.2))
        ..caja(4, cy - 3, 3, 3, rojoA);
      return;
    }
    if (p.menor) {
      final k = [rojoA, const Color(0xFF4E7FB5), const Color(0xFF58A06B), const Color(0xFFE38BA5)][p.id % 4];
      casquete(k, alto: 9);
      l
        ..caja(9, cy - 5, 23, 3, _mas(k, .35))
        ..elipse(20, cy - 14, 3.2, 3, (_, _) => Colors.white);
      return;
    }
    switch (p.oficio) {
      case Oficio.cazador:
        casquete(const Color(0xFF8A5A38));
        ala(const Color(0xFF6B4632), 15);
        l.caja(9, cy - 7, 22, 2, const Color(0xFFD9A441));
        l.caja(28, cy - 14, 2, 7, rojoA);
      case Oficio.pescador:
        casquete(const Color(0xFFFFD27A), alto: 10);
        ala(const Color(0xFFE0A63E), 16.5);
      case Oficio.carnicero:
        casquete(Colors.white, alto: 7, ancho: 10.6);
        l.caja(10, cy - 6, 20, 2, const Color(0xFFDDE3E9));
      case Oficio.lenador:
        casquete(const Color(0xFFC2512F), alto: 11);
        l
          ..caja(9, cy - 6, 23, 3, const Color(0xFF8E3A22))
          ..elipse(20, cy - 15, 3, 2.8, (_, _) => Colors.white);
      case Oficio.constructor:
        casquete(const Color(0xFFE0A63E), alto: 10);
        l.caja(18, cy - 14, 4, 9, const Color(0xFFFFD27A));
        ala(const Color(0xFFC98F2F), 14.5);
      case Oficio.herrero:
        l.caja(9, cy - 7, 22, 3, const Color(0xFF3D4259));
        l
          ..elipse(15.5, cy - 8, 3.6, 3, (u, v) => u * u + v * v > .5 ? const Color(0xFF9A9FAF) : const Color(0xFF26304F))
          ..elipse(24.5, cy - 8, 3.6, 3, (u, v) => u * u + v * v > .5 ? const Color(0xFF9A9FAF) : const Color(0xFF26304F));
      case Oficio.guardia:
        casquete(const Color(0xFFA9B1C2), alto: 10.5, ancho: 12);
        l
          ..caja(8, cy - 6, 25, 2, const Color(0xFF666F86))
          ..caja(8, cy - 4, 3, 8, const Color(0xFF8D96AA))
          ..caja(30, cy - 4, 3, 8, const Color(0xFFA9B1C2))
          ..elipse(20, cy - 15, 2.6, 4, (_, _) => rojoA);
      case Oficio.sanador:
        casquete(Colors.white, alto: 10, ancho: 12, corta: .3);
        l
          ..caja(19, cy - 12, 2, 6, rojoA)
          ..caja(17, cy - 10, 6, 2, rojoA);
      case Oficio.educador:
        l
          ..elipse(20, cy - 9, 14, 4, (u, v) => s(const Color(0xFF7D62A8), u, v))
          ..caja(10, cy - 7, 20, 3, const Color(0xFF5C4585))
          ..caja(31, cy - 8, 1, 7, const Color(0xFFFFD27A));
      case Oficio.inventor:
        for (final x in const [15.5, 24.5]) {
          l.elipse(x, cy + 1, 4, 3.8, (u, v) => u * u + v * v > .55 ? const Color(0xFFE0A63E) : u + v < -.3 ? const Color(0x99FFFFFF) : null);
        }
        l
          ..caja(9, cy, 3, 1, const Color(0xFF6B4632))
          ..caja(28, cy, 3, 1, const Color(0xFF6B4632));
      case Oficio.explorador:
        casquete(const Color(0xFF6C8A3A), alto: 11, ancho: 12.6, corta: .25);
        l
          ..caja(7, cy - 4, 4, 11, const Color(0xFF557030))
          ..caja(30, cy - 4, 3, 11, const Color(0xFF7FA046));
      case Oficio.hogar:
        casquete(const Color(0xFFD98CA4), alto: 9.5, ancho: 12, corta: .25);
        for (var i = 0; i < 5; i++) {
          l.caja(12 + i * 4, cy - 9 + i % 2 * 3, 2, 2, Colors.white);
        }
      case Oficio.cantero:
        casquete(const Color(0xFF8C8470), alto: 9);
        ala(const Color(0xFF6E6858), 13);
        l.elipse(20, cy - 9, 3, 3, (_, _) => const Color(0xFFFFD27A));
      case null:
        break;
    }
  }

  /// Tu retrato: capucha del color de tu abrigo.
  static ui.Image tuBusto(int color) => _hechos['yor$color'] ??= () {
        final c = abrigos[color % abrigos.length], piel = _pieles[1], l = Lienzo(40, 40);
        Color s(Color b, double u, double v) => u < -.5 ? _mas(b, -.25) : u > .4 && v < .2 ? _mas(b, .15) : b;
        l
          ..elipse(20, 43, 16, 13, (u, v) => s(c, u, v))
          ..elipse(20, 19, 14, 15, (u, v) => s(c, u, v))
          ..elipse(20, 21, 9.4, 10, (u, v) => _mas(c, -.5))
          ..elipse(20, 22, 8.6, 9, (u, v) => s(piel, u, v))
          ..elipse(20, 15.5, 8.4, 4, (u, v) => v > .3 ? null : _pelos[1])
          ..elipse(20, 33, 9, 3, (_, _) => Colors.white)
          ..caja(15, 20, 3, 3, tintaA)
          ..caja(23, 20, 3, 3, tintaA)
          ..punto(15, 20, Colors.white)
          ..punto(23, 20, Colors.white)
          ..caja(19, 24, 3, 1, _mas(piel, -.28))
          ..caja(17, 27, 6, 1, const Color(0xFF7A3B33))
          ..punto(23, 26, const Color(0xFF7A3B33))
          ..contorno();
        return l.imagen();
      }();
}

/// Una persona suelta, para las listas, las fichas y las conversaciones.
class Retrato extends StatelessWidget {
  const Retrato(this.p, this.tam, {super.key, this.cara});
  final Persona p;
  final double tam;
  final Cara? cara;
  @override
  Widget build(BuildContext context) => RawImage(image: Gente.busto(p, cara ?? caraDe(p)), width: tam, height: tam, fit: BoxFit.contain, filterQuality: tam < 60 ? FilterQuality.medium : FilterQuality.none);
}
