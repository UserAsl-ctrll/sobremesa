/// Las reglas de La mazmorra: un rey solo, un mazo de movimientos y nueve sótanos hasta la salida.
///
/// En cada turno juegas cartas mientras te quede pólvora. Al acabar, quien te alcance te golpea y los demás se acercan.
/// No hay nada oculto: las casillas donde te van a dar se saben siempre. Solo baraja la suerte, y sale de `semilla`.
library;

import 'dart:math';

import 'polvora_reglas.dart' show Arma, Evento, Ficha, Suceso, codigo, conArma, enjaulada;

/// Las cartas. Las de moverse comen a quien haya en la casilla.
enum Truco {
  paso('Paso', 'Una casilla, hacia donde quieras.', 1, 'rey'),
  salto('Salto', 'En L, por encima de todo.', 2, 'caballo'),
  sesgo('Sesgo', 'En diagonal, hasta que algo te pare.', 2, 'alfil'),
  carrera('Carrera', 'En línea recta, hasta que algo te pare.', 2, 'torre'),
  reina('Reina', 'Recto o en diagonal, hasta que algo te pare.', 3, 'dama'),
  cuchillo('Cuchillo', 'Ataca a alguien de al lado sin moverte.', 1, 'navaja'),
  disparo('Disparo', 'Le da al primero que haya en línea recta. También a un barril.', 2, 'pistola'),
  chaleco('Chaleco', 'Para el primer golpe de este turno.', 1, 'chaleco'),
  empujon('Empujón', 'Aparta dos casillas a quien tengas al lado.', 1, 'bayoneta'),
  trago('Trago', 'Roba dos cartas.', 0, 'manzana'),
  mecha('Mecha', 'Uno de pólvora más, solo este turno.', 0, 'polvora'),
  jaula('Jaula', 'Elige a alguien: este turno ni golpea ni se mueve.', 1, 'cesta'),
  reloj('Reloj', 'Un turno más de mecha y robas una carta.', 1, 'reloj');

  const Truco(this.nombre, this.texto, this.coste, this.dibujo);
  final String nombre, texto, dibujo;
  final int coste;

  bool get mueve => index <= reina.index;

  /// Se juega sin elegir casilla.
  bool get directa => this == chaleco || this == empujon || this == trago || this == mecha || this == reloj;
}

/// Quién baja. Cada cual tiene su mazo y una maña que cambia la manera de jugar. `desde` es lo hondo que hay que haber llegado.
enum Maestro {
  destronado('Rey sin trono', 'La primera baja de cada turno te da una carta.', 0, null, [Truco.paso, Truco.paso, Truco.paso, Truco.paso, Truco.paso, Truco.salto, Truco.salto, Truco.sesgo, Truco.sesgo, Truco.carrera, Truco.carrera, Truco.cuchillo]),
  estratega('La Estratega', 'Empiezas cada sótano con dos cartas más en la mano.', 3, Ficha.rey, [Truco.paso, Truco.paso, Truco.paso, Truco.paso, Truco.salto, Truco.sesgo, Truco.sesgo, Truco.carrera, Truco.reina, Truco.jaula, Truco.cuchillo, Truco.trago]),
  jinete('Jinete', 'La primera baja con Salto de cada turno devuelve uno de pólvora más.', 5, Ficha.caballo, [Truco.paso, Truco.paso, Truco.paso, Truco.paso, Truco.paso, Truco.salto, Truco.salto, Truco.salto, Truco.salto, Truco.sesgo, Truco.cuchillo, Truco.empujon]),
  relojera('La Relojera', 'La mecha dura un turno más.', 7, Ficha.alfil, [Truco.paso, Truco.paso, Truco.paso, Truco.paso, Truco.paso, Truco.salto, Truco.salto, Truco.sesgo, Truco.carrera, Truco.chaleco, Truco.reloj, Truco.trago]);

  const Maestro(this.nombre, this.mana, this.desde, this.gorro, this.mazo);
  final String nombre, mana;
  final int desde;

  /// Lo que lleva en la cabeza.
  final Ficha? gorro;
  final List<Truco> mazo;
}

/// Lo que se pide en cada sótano. Quien lo cumple se lleva dos cartas en vez de una.
enum Encargo {
  ileso('sal sin un rasguño'),
  deprisa('sal en cuatro turnos'),
  limpio('no dejes a nadie en pie');

  const Encargo(this.texto);
  final String texto;
}

/// Alguien que te busca. `id` no cambia nunca, para poder seguirlo por la pantalla.
class Rival {
  Rival(this.id, this.f, this.en, {this.vida = 1, this.llave = false, this.preso = false});
  final int id;
  final Ficha f;
  int en, vida;
  bool llave, preso;

  /// Cómo se dibuja: quien aguanta dos golpes lleva chaleco.
  int get aspecto => enjaulada(codigo(1, f, chaleco: vida > 1), preso);
  List<Object> aJson() => [id, f.index, en, vida, llave, preso];
  static Rival deJson(List<dynamic> j) => Rival(j[0] as int, Ficha.values[j[1] as int], j[2] as int, vida: j[3] as int, llave: j[4] as bool, preso: j[5] as bool);
}

enum Momento { juega, premio, muerto, libre }

class Mazmorra {
  Mazmorra._(this.semilla, this.nivel, this.maestro);

  /// Una bajada nueva, con el mazo de empezar.
  factory Mazmorra(int semilla, [int nivel = 0, Maestro maestro = Maestro.destronado]) {
    final m = Mazmorra._(semilla, nivel, maestro)..mazo.addAll(maestro.mazo);
    return m.._piso();
  }

  static const ancho = 6, alto = 7, casillas = ancho * alto, sotanos = 9, vidas = 3, carga = 2, enMano = 4, minimo = 8, prisa = 4, version = 2;

  /// Cada vez que se sale, la siguiente bajada es un poco más dura: turnos de mecha, rivales de entrada y cuántos más por sótano.
  static const niveles = [(6, 3, 3), (5, 4, 4), (5, 5, 5), (4, 5, 5)];

  final int semilla, nivel;
  final Maestro maestro;
  int _tiradas = 0;
  int piso = 0, vida = vidas, polvora = carga, rey = 0, salida = 0, bajas = 0, turnos = 0;

  /// Los turnos que quedan antes de que el techo empiece a caer. Desde cero, cada turno cuesta una vida.
  int mecha = 0;
  int get mechaLarga => niveles[nivel].$1 + (maestro == Maestro.relojera ? 1 : 0) + (conRejas ? 1 : 0);

  /// Dónde está la llave en el suelo. -1 si la lleva alguien.
  int llaveEn = -1;
  bool llave = false, chaleco = false;
  Momento momento = Momento.juega;
  List<Truco> mazo = [], mano = [], descarte = [], oferta = [];
  List<Rival> rivales = [];
  Set<int> muros = {}, barriles = {};

  /// Las rejas cierran la trampilla hasta que alguien pisa el engranaje. Los escudos del suelo paran un golpe, cuando llegue.
  Set<int> rejas = {}, escudos = {};
  int engranaje = -1;
  bool escudo = false;

  /// Lo que se pide en este sótano, y por dónde va.
  Encargo encargo = Encargo.ileso;
  int rasgunos = 0, turnosAqui = 0;

  /// Cuántas cartas se pueden coger todavía al bajar.
  int premios = 1;

  /// Lo que la maña ya ha dado este turno.
  bool _mana = false;
  bool get cumple => switch (encargo) { Encargo.ileso => rasgunos == 0, Encargo.deprisa => turnosAqui < prisa, Encargo.limpio => rivales.isEmpty };

  /// Si el encargo ya no se puede cumplir.
  bool get fallado => switch (encargo) { Encargo.ileso => rasgunos > 0, Encargo.deprisa => turnosAqui >= prisa, Encargo.limpio => false };

  /// En los sótanos 2, 5 y 8, la trampilla está tras una reja.
  bool get conRejas => piso % 3 == 1;

  /// En los sótanos 3, 6 y 9, la llave la lleva alguien.
  bool get conJefe => piso % 3 == 2;
  int get cartas => mazo.length + mano.length + descarte.length;

  /// El mazo entero, ordenado.
  List<Truco> get todas => [...mazo, ...mano, ...descarte]..sort((a, b) => a.index - b.index);

  int _azar(int n) => Random(semilla * 7919 + _tiradas++).nextInt(n);
  void _baraja(List<Object> l) {
    for (var i = l.length - 1; i > 0; i--) {
      final j = _azar(i + 1), x = l[i];
      l[i] = l[j];
      l[j] = x;
    }
  }

  // ------------------------------------------------------------ Preparar un sótano

  void _piso() {
    mazo = [...mazo, ...mano, ...descarte];
    mano = [];
    descarte = [];
    _baraja(mazo);
    momento = Momento.juega;
    llave = escudo = false;
    rasgunos = turnosAqui = 0;
    encargo = Encargo.values[_azar(3)];
    mecha = mechaLarga;
    do {
      _reparte();
    } while (!_seLlega());
    _turno();
    if (maestro == Maestro.estratega) _roba(2);
  }

  void _reparte() {
    rey = casillas - ancho + 1 + _azar(ancho - 2);
    salida = 1 + _azar(ancho - 2);
    rejas = {if (conRejas) for (final (x, y) in _todas) if (_da(salida, x, y) case final z when z >= 0) z};
    // La fila de la salida y las dos de abajo empiezan sin nadie; la de abajo, sin nada.
    final libres = [for (var i = ancho; i < casillas - ancho; i++) if (!rejas.contains(i)) i];
    _baraja(libres);
    muros = {for (var n = 0; n < 5 + piso % 3; n++) libres.removeLast()};
    barriles = {for (var n = 0; n < 1 + piso ~/ 4; n++) libres.removeLast()};
    libres.removeWhere((i) => i >= casillas - 2 * ancho);
    engranaje = conRejas ? libres.removeLast() : -1;
    escudos = {if (piso.isOdd) libres.removeLast()};
    var id = 1;
    rivales = [];
    if (conJefe) {
      final f = const [Ficha.torre, Ficha.dama, Ficha.rey][piso ~/ 3];
      llaveEn = -1;
      rivales.add(Rival(id++, f, libres.removeLast(), vida: 2, llave: true));
    } else {
      // La llave, lejos de la salida: hay que cruzar.
      llaveEn = libres.lastWhere((i) => (i % ancho - salida % ancho).abs() + i ~/ ancho >= 4);
      libres.remove(llaveEn);
    }
    const cuesta = {Ficha.peon: 1, Ficha.caballo: 2, Ficha.alfil: 2, Ficha.torre: 3, Ficha.dama: 5};
    var queda = niveles[nivel].$2 + piso * niveles[nivel].$3 ~/ 2 - (conJefe ? 2 : 0);
    while (queda > 0 && rivales.length < 9) {
      final l = [for (final MapEntry(:key, :value) in cuesta.entries) if (value <= queda && (key != Ficha.dama || piso > 6)) key], f = l[_azar(l.length)];
      queda -= cuesta[f]!;
      rivales.add(Rival(id++, f, libres.removeLast()));
    }
  }

  /// Que se pueda ir a pie hasta todas partes, para que no haya sótanos sin salida.
  bool _seLlega() {
    if (engranaje >= 0) {
      final r = rejas, l = _pies();
      rejas = {};
      final sin = _pies();
      rejas = r;
      return l.contains(engranaje) && sin.contains(salida) && (llaveEn < 0 || sin.contains(llaveEn)) && rivales.every((x) => sin.contains(x.en)) && escudos.every(sin.contains);
    }
    final vistas = _pies();
    return vistas.contains(salida) && (llaveEn < 0 || vistas.contains(llaveEn)) && rivales.every((r) => vistas.contains(r.en)) && escudos.every(vistas.contains);
  }

  /// Algo que no deja pasar.
  bool tapa(int z) => muros.contains(z) || barriles.contains(z) || rejas.contains(z);

  /// Todo adonde se llega andando desde el rey.
  Set<int> _pies() {
    final vistas = {rey}, cola = [rey];
    while (cola.isNotEmpty) {
      for (final d in _todas) {
        final z = _da(cola.first, d.$1, d.$2);
        if (z >= 0 && !tapa(z) && vistas.add(z)) cola.add(z);
      }
      cola.removeAt(0);
    }
    return vistas;
  }

  void _turno() {
    polvora = carga;
    chaleco = _mana = false;
    for (final r in rivales) {
      r.preso = false;
    }
    _roba(enMano);
  }

  void _roba(int n) {
    for (; n > 0; n--) {
      if (mazo.isEmpty) {
        mazo = descarte;
        descarte = [];
        _baraja(mazo);
      }
      if (mazo.isEmpty) return;
      mano.add(mazo.removeLast());
    }
  }

  // ------------------------------------------------------------ Moverse

  static const _rectas = [(0, -1), (1, 0), (0, 1), (-1, 0)], _diagonales = [(1, -1), (1, 1), (-1, 1), (-1, -1)], _todas = [..._rectas, ..._diagonales];
  static const _eles = [(1, -2), (2, -1), (2, 1), (1, 2), (-1, 2), (-2, 1), (-2, -1), (-1, -2)];

  static int _da(int i, int dx, int dy) {
    final x = i % ancho + dx, y = i ~/ ancho + dy;
    return x < 0 || y < 0 || x >= ancho || y >= alto ? -1 : y * ancho + x;
  }

  int get aspectoRey => codigo(0, Ficha.rey, chaleco: chaleco || escudo, alma: maestro.gorro);

  Rival? quien(int i) => rivales.where((r) => r.en == i).firstOrNull;

  /// Hasta dónde se llega desde `i`. Se para en lo primero que haya, y eso también cuenta.
  Iterable<int> _alcance(int i, List<(int, int)> dirs, {bool lejos = false}) sync* {
    for (final (dx, dy) in dirs) {
      var z = _da(i, dx, dy);
      while (z >= 0) {
        yield z;
        if (!lejos || tapa(z) || z == rey || quien(z) != null) break;
        z = _da(z, dx, dy);
      }
    }
  }

  Iterable<int> _de(Ficha f, int i) => switch (f) {
        Ficha.peon => _alcance(i, _diagonales),
        Ficha.caballo => _alcance(i, _eles),
        Ficha.alfil => _alcance(i, _diagonales, lejos: true),
        Ficha.torre => _alcance(i, _rectas, lejos: true),
        Ficha.dama => _alcance(i, _todas, lejos: true),
        Ficha.rey => _alcance(i, _todas),
      };

  /// Adónde llega el golpe de alguien, si el rey se pone ahí.
  Set<int> golpes(Rival r) => {for (final z in _de(r.f, r.en)) if (!tapa(z) && quien(z) == null) z};

  /// Todas las casillas donde el rey recibiría un golpe al acabar el turno.
  Set<int> get peligro {
    // El rey no se tapa a sí mismo: se mira el tablero como si ya se hubiera ido.
    final aqui = rey;
    rey = -1;
    final r = {for (final x in rivales) if (!x.preso) ...golpes(x)};
    rey = aqui;
    return r;
  }

  /// Dónde se puede jugar una carta. Las directas, sobre el propio rey.
  Set<int> destinos(Truco n) {
    bool pisa(int z) => !tapa(z);
    return switch (n) {
      Truco.paso => {..._de(Ficha.rey, rey).where(pisa)},
      Truco.salto => {..._de(Ficha.caballo, rey).where(pisa)},
      Truco.sesgo => {..._de(Ficha.alfil, rey).where(pisa)},
      Truco.carrera => {..._de(Ficha.torre, rey).where(pisa)},
      Truco.reina => {..._de(Ficha.dama, rey).where(pisa)},
      Truco.cuchillo => {..._de(Ficha.rey, rey).where((z) => quien(z) != null)},
      Truco.disparo => {..._de(Ficha.torre, rey).where((z) => quien(z) != null || barriles.contains(z))},
      Truco.jaula => {for (final r in rivales) if (!r.preso) r.en},
      Truco.empujon => {if (_todas.any((d) => quien(_da(rey, d.$1, d.$2)) != null)) rey},
      Truco.chaleco => {if (!chaleco) rey},
      Truco.trago || Truco.mecha || Truco.reloj => {rey},
    };
  }

  bool puede(int i) => momento == Momento.juega && mano[i].coste <= polvora && destinos(mano[i]).isNotEmpty;

  // ------------------------------------------------------------ Jugar

  /// Juega la carta `i` de la mano en la casilla `z`.
  List<Evento> juega(int i, int z) {
    final ev = <Evento>[], n = mano[i];
    if (!puede(i) || !destinos(n).contains(z)) return ev;
    mano.removeAt(i);
    descarte.add(n);
    polvora -= n.coste;
    switch (n) {
      case Truco.cuchillo || Truco.disparo:
        ev.add((Suceso.dispara, rey, z, n == Truco.disparo ? conArma(aspectoRey, Arma.pistola) : aspectoRey));
        _golpea(z, ev);
      case Truco.jaula:
        final r = quien(z)!..preso = true;
        ev.add((Suceso.enjaula, rey, z, r.aspecto));
      case Truco.chaleco:
        chaleco = true;
      case Truco.trago:
        _roba(2);
      case Truco.mecha:
        polvora += 1;
      case Truco.reloj:
        mecha += 1;
        _roba(1);
      case Truco.empujon:
        for (final (dx, dy) in _todas) {
          final r = quien(_da(rey, dx, dy)), antes = r?.en;
          for (var k = 0; r != null && k < 2; k++) {
            final a = _da(r.en, dx, dy);
            if (a < 0 || tapa(a) || quien(a) != null) break;
            r.en = a;
          }
          if (r != null && r.en != antes) ev.add((Suceso.empuja, antes!, r.en, r.aspecto));
        }
      default:
        // Contra quien aguanta más de un golpe, el rey se queda donde estaba.
        if (quien(z) != null) {
          ev.add((Suceso.dispara, rey, z, aspectoRey));
          _golpea(z, ev);
          if (n == Truco.salto && maestro == Maestro.jinete && !_mana && quien(z) == null) {
            _mana = true;
            polvora++;
          }
        }
        if (quien(z) == null && momento == Momento.juega) {
          ev.add((Suceso.mueve, rey, z, aspectoRey));
          _pisa(z);
        }
    }
    return ev;
  }

  void _pisa(int z) {
    rey = z;
    if (z == llaveEn) {
      llave = true;
      llaveEn = -1;
    }
    if (z == engranaje) {
      rejas = {};
      engranaje = -1;
    }
    if (escudos.remove(z)) escudo = true;
    if (z == salida && llave) _baja();
  }

  /// Un golpe a lo que haya en `z`. Cada baja devuelve uno de pólvora.
  void _golpea(int z, List<Evento> ev) {
    if (barriles.remove(z)) {
      ev.add((Suceso.explota, z, z, 0));
      for (final (dx, dy) in _todas) {
        final a = _da(z, dx, dy);
        if (a < 0) continue;
        if (a == rey) _duele(ev);
        if (quien(a) != null || barriles.contains(a)) _golpea(a, ev);
      }
      return;
    }
    final r = quien(z);
    if (r == null) return;
    if (--r.vida > 0) return ev.add((Suceso.chaleco, z, z, r.aspecto));
    rivales.remove(r);
    bajas++;
    polvora++;
    if (maestro == Maestro.destronado && !_mana) {
      _mana = true;
      _roba(1);
    }
    ev.add((Suceso.muere, z, z, r.aspecto));
    if (r.llave) {
      // La llave cae donde estaba. Si el rey se pone ahí, la coge.
      llaveEn = z;
    }
    if (rivales.isEmpty && vida < vidas) {
      vida++;
    }
  }

  void _duele(List<Evento> ev) {
    if (chaleco) {
      chaleco = false;
      return ev.add((Suceso.chaleco, rey, rey, aspectoRey));
    }
    if (escudo) {
      escudo = false;
      return ev.add((Suceso.chaleco, rey, rey, aspectoRey));
    }
    vida--;
    rasgunos++;
    ev.add((Suceso.herida, rey, rey, aspectoRey));
    if (vida <= 0) momento = Momento.muerto;
  }

  void _baja() {
    if (piso == sotanos - 1) {
      momento = Momento.libre;
      return;
    }
    momento = Momento.premio;
    final l = [for (final n in Truco.values) if (n != Truco.paso) n];
    premios = cumple ? 2 : 1;
    _baraja(l);
    oferta = l.take(3).toList();
  }

  /// Se acaba el turno: primero los golpes, luego se mueven los demás.
  List<Evento> acaba() {
    final ev = <Evento>[];
    if (momento != Momento.juega) return ev;
    turnos++;
    turnosAqui++;
    final quietos = <Rival>{};
    for (final r in rivales) {
      if (r.preso) {
        quietos.add(r);
      } else if (_de(r.f, r.en).contains(rey)) {
        quietos.add(r);
        ev.add((Suceso.dispara, r.en, rey, r.aspecto));
        _duele(ev);
        if (momento == Momento.muerto) return ev;
      }
    }
    if (mecha > 0) {
      mecha--;
    } else {
      vida--;
      rasgunos++;
      ev.add((Suceso.herida, rey, -1, aspectoRey));
      if (vida <= 0) momento = Momento.muerto;
      if (momento == Momento.muerto) return ev;
    }
    for (final r in rivales) {
      final antes = r.en;
      if (quietos.contains(r)) continue;
      _acerca(r);
      if (r.en != antes) ev.add((Suceso.mueve, antes, r.en, r.aspecto));
    }
    descarte.addAll(mano);
    mano = [];
    _turno();
    return ev;
  }

  /// Va adonde te tenga a tiro; si no puede, adonde esté más cerca.
  void _acerca(Rival r) {
    final antes = r.en;
    double pega(int z) {
      r.en = z;
      final d = max((z % ancho - rey % ancho).abs(), (z ~/ ancho - rey ~/ ancho).abs());
      return d + (_de(r.f, z).contains(rey) ? 0 : 10);
    }

    var mejor = antes, vale = pega(antes);
    r.en = antes;
    // El peón anda recto y ataca en diagonal.
    final van = [for (final z in r.f == Ficha.peon ? _alcance(antes, _rectas) : _de(r.f, antes)) if (z != rey && z != salida && !tapa(z) && quien(z) == null) z];
    for (final z in van) {
      final v = pega(z);
      if (v < vale) (mejor, vale) = (z, v);
    }
    r.en = mejor;
  }

  // ------------------------------------------------------------ Entre sótanos

  /// Te llevas una carta de la oferta, o ninguna, y bajas.
  void elige(Truco? n) {
    if (momento != Momento.premio) return;
    if (n != null && oferta.remove(n)) {
      descarte.add(n);
      if (--premios > 0) return;
    }
    _sigue();
  }

  /// Un mazo muy corto daría siempre lo mismo: por debajo de `minimo` no se quita nada.
  bool get puedeQuitar => cartas > minimo;
  void quita(Truco n) {
    if (momento != Momento.premio || !puedeQuitar) return;
    if ((mazo.remove(n) || mano.remove(n) || descarte.remove(n)) && --premios <= 0) _sigue();
  }

  void _sigue() {
    oferta = [];
    piso++;
    _piso();
  }

  // ------------------------------------------------------------ Guardar

  Mazmorra copia() => deJson(aJson());
  Map<String, dynamic> aJson() => {
        'version': version, 'semilla': semilla, 'nivel': nivel, 'maestro': maestro.index, 'encargo': encargo.index, 'rasgunos': rasgunos, 'turnosAqui': turnosAqui, 'premios': premios, 'mana': _mana, 'escudo': escudo, 'engranaje': engranaje, 'rejas': [...rejas], 'escudos': [...escudos], 'tiradas': _tiradas, 'piso': piso, 'vida': vida, 'polvora': polvora, 'rey': rey, 'salida': salida, 'bajas': bajas, 'turnos': turnos, 'mecha': mecha, 'llaveEn': llaveEn, 'llave': llave, 'chaleco': chaleco, 'momento': momento.index, //
        'mazo': [for (final n in mazo) n.index], 'mano': [for (final n in mano) n.index], 'descarte': [for (final n in descarte) n.index], 'oferta': [for (final n in oferta) n.index],
        'rivales': [for (final r in rivales) r.aJson()], 'muros': [...muros], 'barriles': [...barriles],
      };

  static Mazmorra deJson(Map<String, dynamic> j) {
    if (j['version'] != version) throw const FormatException('otra versión');
    List<int> l(String k) => (j[k] as List).cast<int>();
    List<Truco> n(String k) => [for (final i in l(k)) Truco.values[i]];
    return Mazmorra._(j['semilla'] as int, j['nivel'] as int, Maestro.values[j['maestro'] as int])
      ..encargo = Encargo.values[j['encargo'] as int]
      ..rasgunos = j['rasgunos'] as int
      ..turnosAqui = j['turnosAqui'] as int
      ..premios = j['premios'] as int
      .._mana = j['mana'] as bool
      ..escudo = j['escudo'] as bool
      ..engranaje = j['engranaje'] as int
      ..rejas = {...l('rejas')}
      ..escudos = {...l('escudos')}
      .._tiradas = j['tiradas'] as int
      ..piso = j['piso'] as int
      ..vida = j['vida'] as int
      ..polvora = j['polvora'] as int
      ..rey = j['rey'] as int
      ..salida = j['salida'] as int
      ..bajas = j['bajas'] as int
      ..turnos = j['turnos'] as int
      ..mecha = j['mecha'] as int
      ..llaveEn = j['llaveEn'] as int
      ..llave = j['llave'] as bool
      ..chaleco = j['chaleco'] as bool
      ..momento = Momento.values[j['momento'] as int]
      ..mazo = n('mazo')
      ..mano = n('mano')
      ..descarte = n('descarte')
      ..oferta = n('oferta')
      ..rivales = [for (final r in j['rivales'] as List) Rival.deJson(r as List)]
      ..muros = {...l('muros')}
      ..barriles = {...l('barriles')};
  }
}
