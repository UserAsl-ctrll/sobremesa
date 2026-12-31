/// Las reglas de La recortada: un rey solo con una escopeta contra una escuadra en cada asalto.
///
/// Haces una cosa por turno: andar, disparar, gastar un alma o recargar. Después corren los relojes, y quien llega a cero se mueve.
/// No hay suerte escondida: lo que hace cada tiro y dónde te van a dar se sabe antes de tocar. `prueba` juega de mentira y es exacta.
library;

import 'dart:math';

import 'polvora_reglas.dart' show Arma, Evento, Ficha, Suceso, codigo, conArma;

/// Lo que te llevas en un trato. Todas funcionan siempre: aquí no hay «una de cada cuatro veces».
enum Mia {
  cargador('Cargador', 'Un cartucho más, y al andar metes dos.', 'recarga', 2),
  postas('Postas', 'Pegado haces un punto más de daño.', 'escopeta', 2),
  canon('Cañón largo', 'Llegas una casilla más lejos y nunca haces menos de 2.', 'rifle', 1),
  boca('Boca ancha', 'A los lados del blanco haces el doble de daño.', 'bazuca', 1),
  culatazo('Culatazo', 'A quien aguante el tiro lo echas atrás y pierde un turno.', 'bayoneta', 1),
  navaja('Navaja larga', 'A cuchillo rematas también a quien le queden dos vidas.', 'navaja', 1),
  sed('Vaina caliente', 'Cada baja de un tiro te devuelve un cartucho.', 'metralleta', 1),
  espiritista('Espiritista', 'Puedes guardar un alma más.', 'relicario', 2),
  chaleco('Doble forro', 'Dos chalecos más, ahora mismo.', 'chaleco', 2),
  sigilo('Sigilo', 'Todos sus relojes empiezan con un turno más.', 'reloj', 2),
  botas('Botas', 'También puedes andar dos casillas en línea recta.', 'botas', 1);

  const Mia(this.nombre, this.texto, this.dibujo, this.tope);
  final String nombre, texto, dibujo;
  final int tope;
}

/// Lo que se lleva el rival en ese mismo trato.
enum Suya {
  leva('Leva', 'Dos peones más.', 'peon', 4),
  establo('Establo', 'Un caballo más.', 'caballo', 3),
  obispado('Obispado', 'Un alfil más. Todos aguantan un punto más y no dejan alma.', 'alfil', 3),
  torreon('Torreón', 'Una torre más.', 'torre', 3),
  cota('Cota de malla', 'Sus peones aguantan un punto más.', 'escudo', 1),
  corona('Corona de hierro', 'Su rey aguanta dos puntos más.', 'rey', 3),
  espuelas('Espuelas', 'Sus peones se mueven un turno antes.', 'reloj', 1),
  dama('La invitada', 'Una dama más.', 'dama', 1),
  heredero('El heredero', 'Al caer su rey, un peón se pone la corona. Solo una vez.', 'ascenso', 1);

  const Suya(this.nombre, this.texto, this.dibujo, this.tope);
  final String nombre, texto, dibujo;
  final int tope;
}

/// Dos cartas tuyas que juntas hacen algo más. Se avisa al elegir.
enum Pareja {
  rafaga('Ráfaga', 'Una vez por asalto, una baja de un tiro no gasta turno.', Mia.cargador, Mia.sed),
  martillo('Martillazo', 'Si el culatazo lo estampa contra otro, los dos pierden una vida.', Mia.postas, Mia.culatazo),
  abanico('Abanico', 'Pegado también das a los de los lados.', Mia.canon, Mia.boca),
  degollador('Degollador', 'Cada baja a cuchillo te llena el cargador.', Mia.navaja, Mia.botas),
  fantasma('Fantasma', 'Gastar un alma atrasa un turno a quien iba a moverse ya.', Mia.espiritista, Mia.sigilo),
  ojo('Ojo por ojo', 'Quien te quite un chaleco pierde dos vidas.', Mia.chaleco, Mia.postas);

  const Pareja(this.nombre, this.texto, this.a, this.b);
  final String nombre, texto;
  final Mia a, b;
}

/// Lo mismo, pero suyo.
enum Liga {
  ligera('Caballería ligera', 'Sus caballos se mueven cada turno.', Suya.establo, Suya.espuelas),
  enroque('Enroque', 'La primera herida de su rey en cada asalto lo cambia por una torre.', Suya.torreon, Suya.corona),
  misa('Misa de campaña', 'Cuando se mueve un alfil, su rey recupera una vida.', Suya.obispado, Suya.corona);

  const Liga(this.nombre, this.texto, this.a, this.b);
  final String nombre, texto;
  final Suya a, b;
}

/// Con qué contestan a cada carta tuya: lo que más la estorba. Si ya no les queda ninguna, cualquiera.
const respuestas = {
  Mia.cargador: [Suya.torreon, Suya.corona],
  Mia.postas: [Suya.obispado, Suya.espuelas],
  Mia.canon: [Suya.establo, Suya.obispado],
  Mia.boca: [Suya.torreon, Suya.dama],
  Mia.culatazo: [Suya.leva, Suya.dama],
  Mia.navaja: [Suya.cota, Suya.torreon],
  Mia.sed: [Suya.cota, Suya.corona],
  Mia.espiritista: [Suya.leva, Suya.heredero],
  Mia.chaleco: [Suya.dama, Suya.establo],
  Mia.sigilo: [Suya.espuelas, Suya.leva],
  Mia.botas: [Suya.obispado, Suya.establo],
};

/// Quien manda en los asaltos 3, 6 y 9. Cada cual tuerce una sola regla, y se cuenta antes de entrar.
enum Capitan {
  impaciente('El Impaciente', 'Cada baja adelanta un turno todos sus relojes.', '¿Todavía estás vivo? ¡Venga, venga!'),
  espejo('Doña Espejo', 'Su rey se mueve cuando tú andas, y al lado contrario.', 'Lo que haces tú, lo hago yo. Mejor.'),
  enterrador('El Enterrador', 'Donde cae alguien de un tiro, se hunde el suelo.', 'Ya te he tomado las medidas.'),
  fullero('El Fullero', 'Si su rey aguanta un tiro, se cambia por la pieza que tenga más lejos.', 'Mira la carta. ¿Seguro que era esta?'),
  mellizos('Los Mellizos', 'Son dos reyes, y hay que acabar con los dos.', 'Donde cae uno, queda otro.'),
  blindado('El Blindado', 'A su rey solo le hace daño un tiro a bocajarro.', 'Acércate, que de lejos no te oigo.');

  const Capitan(this.nombre, this.regla, this.frase);
  final String nombre, regla, frase;
}

/// Alguien de la otra escuadra. `reloj` son los turnos que le quedan para moverse.
class Pieza {
  Pieza(this.f, this.en, this.vida, this.reloj);
  Ficha f;
  int en, vida, reloj;
  int get aspecto => codigo(1, f);
  Pieza copia() => Pieza(f, en, vida, reloj);
  List<int> aJson() => [f.index, en, vida, reloj];
  static Pieza deJson(List<dynamic> j) => Pieza(Ficha.values[j[0] as int], j[1] as int, j[2] as int, j[3] as int);
}

enum Hace { anda, tira, alma, recarga }

/// Una jugada: qué se hace, a qué casilla y, si es un alma, cuál.
typedef Accion = ({Hace que, int z, int n});
Accion anda(int z) => (que: Hace.anda, z: z, n: 0);
Accion tira(int z) => (que: Hace.tira, z: z, n: 0);
Accion gastaAlma(int n, int z) => (que: Hace.alma, z: z, n: n);
const Accion recarga = (que: Hace.recarga, z: -1, n: 0);

enum Paso { presenta, juega, trato, muerto, gana }

typedef Pacto = (Mia, Suya);

class Recortada {
  Recortada._(this.semilla, this.nivel);
  factory Recortada(int semilla, [int nivel = 0]) {
    final r = Recortada._(semilla, nivel);
    // Cada vez que se gana, la siguiente empieza con una carta más para ellos: cambia el rival, no te quita nada a ti.
    // A cambio, desde la tercera sales con un chaleco más.
    if (nivel > 2) r.chalecos++;
    for (var n = 0; n < min(nivel, topeNivel); n++) {
      r.suyas.add(r._unaSuya());
    }
    return r.._monta();
  }

  static const asaltos = 9, topeNivel = 5, moviolas = 3, paciencia = 7, trozo = 3, version = 1;
  static const _campo = [(5, 6), (6, 7), (7, 8)];

  /// Lo que aguanta y cada cuántos turnos se mueve cada pieza. En el orden de `Ficha`.
  static const vidas = {Ficha.peon: 1, Ficha.caballo: 2, Ficha.alfil: 2, Ficha.torre: 3, Ficha.dama: 4, Ficha.rey: 4};
  static const relojes = {Ficha.peon: 3, Ficha.caballo: 2, Ficha.alfil: 2, Ficha.torre: 2, Ficha.dama: 2, Ficha.rey: 3};
  static const escuadras = ['PPPC', 'PPPCA', 'PPPPCAT', 'PPPPCCAT', 'PPPPCCAAT', 'PPPPPCCAATT', 'PPPPPCCAATTD', 'PPPPPPCCAATTD', 'PPPPPPCCCAAATTD'];

  final int semilla, nivel;
  int _tiradas = 0;
  int asalto = 0, rey = 0, cartuchos = 0, chalecos = 3, bajas = 0, turnos = 0, quietos = 0, deshechas = 0;
  bool barajado = false, heredado = false;

  /// Lo que solo pasa una vez por asalto.
  bool rafagado = false, enrocado = false;
  Paso paso = Paso.presenta;
  Set<int> huecos = {};
  List<int> grietas = [];
  List<Ficha> almas = [];
  List<Pieza> piezas = [];
  List<Mia> mias = [];
  List<Suya> suyas = [];
  List<Pacto> oferta = [];

  int get ancho => _campo[asalto ~/ 3].$1;
  int get alto => _campo[asalto ~/ 3].$2;
  int get casillas => ancho * alto;
  Capitan? get capitan => capitanDe(asalto);

  /// En cada zona toca uno de dos, siempre el mismo en la misma partida.
  Capitan? capitanDe(int n) => n % 3 == 2 && n < asaltos ? Capitan.values[n ~/ 3 * 2 + (semilla >> n ~/ 3 & 1)] : null;

  int cuantas(Mia x) => mias.where((y) => y == x).length;
  int sus(Suya x) => suyas.where((y) => y == x).length;
  bool par(Pareja x) => mias.contains(x.a) && mias.contains(x.b);
  /// La pareja que cerraría esa carta, si cierra alguna.
  Pareja? parejaCon(Mia x) => mias.contains(x) ? null : Pareja.values.where((p) => p.a == x && mias.contains(p.b) || p.b == x && mias.contains(p.a)).firstOrNull;
  Liga? ligaCon(Suya x) => suyas.contains(x) ? null : Liga.values.where((p) => p.a == x && suyas.contains(p.b) || p.b == x && suyas.contains(p.a)).firstOrNull;
  bool liga(Liga x) => suyas.contains(x.a) && suyas.contains(x.b);
  int get cargador => 2 + cuantas(Mia.cargador);
  int get alcance => 3 + cuantas(Mia.canon);
  int get cuchillo => 1 + cuantas(Mia.navaja);
  int get bolsa => 1 + cuantas(Mia.espiritista);
  int get quedan => moviolas - deshechas;
  Pieza? quien(int z) => piezas.where((p) => p.en == z).firstOrNull;

  int _azar(int n) => Random(semilla * 7919 + _tiradas++).nextInt(n);

  int _vidaDe(Ficha f) => vidas[f]! + (f == Ficha.peon ? sus(Suya.cota) : 0) + (f == Ficha.alfil && suyas.contains(Suya.obispado) ? 1 : 0) + (f == Ficha.rey ? asalto ~/ 3 + 2 * sus(Suya.corona) : 0);
  int relojDe(Ficha f) => relojes[f]! - (f == Ficha.peon ? sus(Suya.espuelas) : f == Ficha.caballo && liga(Liga.ligera) ? 1 : 0);

  // ------------------------------------------------------------ Empezar un asalto

  void _monta() {
    piezas = [];
    huecos = {};
    grietas = [];
    almas = [];
    quietos = 0;
    heredado = rafagado = enrocado = false;
    cartuchos = cargador;
    rey = (alto - 1) * ancho + ancho ~/ 2;
    // Los peones delante y los demás detrás. Los sitios cambian en cada partida, así que no hay una apertura que aprenderse.
    final gente = [
      Ficha.rey,
      if (capitan == Capitan.mellizos) Ficha.rey,
      for (final x in escuadras[asalto].split('')) Ficha.values['PCATDR'.indexOf(x)],
      for (var n = 0; n < 2 * sus(Suya.leva); n++) Ficha.peon,
      for (var n = 0; n < sus(Suya.establo); n++) Ficha.caballo,
      for (var n = 0; n < sus(Suya.obispado); n++) Ficha.alfil,
      for (var n = 0; n < sus(Suya.torreon); n++) Ficha.torre,
      for (var n = 0; n < sus(Suya.dama); n++) Ficha.dama,
    ];
    for (final f in gente) {
      // Se busca sitio en su fila y, si no queda, en la siguiente. La última mitad del tablero es tuya.
      final filas = f == Ficha.peon ? [1, 2, 0] : [0, 1, 2];
      final l = filas.map((y) => [for (var x = 0; x < ancho; x++) if (quien(y * ancho + x) == null) y * ancho + x]).where((l) => l.isNotEmpty).firstOrNull;
      if (l == null) break;
      piezas.add(Pieza(f, l[_azar(l.length)], _vidaDe(f), relojDe(f) + cuantas(Mia.sigilo) + _azar(2)));
    }
    // Nadie amenaza de salida con el reloj a punto.
    for (final p in piezas) {
      p.reloj = max(2, p.reloj);
    }
    paso = Paso.presenta;
  }

  void empieza() => paso = Paso.juega;

  // ------------------------------------------------------------ Quién llega adónde

  static const _recto = [(-1, 0), (1, 0), (0, -1), (0, 1)], _sesgo = [(-1, -1), (-1, 1), (1, -1), (1, 1)], _todas = [..._recto, ..._sesgo];
  static const _ele = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)];

  /// La casilla a `df`, `dk` de `i`, o nada si se sale.
  int? _a(int i, int df, int dk) {
    final f = i ~/ ancho + df, k = i % ancho + dk;
    return f < 0 || k < 0 || f >= alto || k >= ancho ? null : f * ancho + k;
  }

  bool _libre(int z) => z != rey && !huecos.contains(z) && quien(z) == null;

  /// Adónde llega una pieza desde `i`. Se para en la primera casilla con alguien, que también cuenta. Nadie cruza un agujero, salvo el caballo.
  Iterable<int> _llega(Ficha f, int i) sync* {
    final pasos = switch (f) { Ficha.torre => _recto, Ficha.alfil => _sesgo, Ficha.caballo => _ele, _ => _todas };
    for (final (df, dk) in pasos) {
      var z = i;
      for (var n = 0; n < (f == Ficha.caballo || f == Ficha.rey ? 1 : 9); n++) {
        final y = _a(z, df, dk);
        if (y == null || huecos.contains(y)) break;
        yield y;
        if (!_libre(y)) break;
        z = y;
      }
    }
  }

  /// Las casillas que golpea una pieza desde donde está.
  Set<int> golpea(Pieza p, [int? desde]) {
    final i = desde ?? p.en;
    if (p.f == Ficha.peon) return {for (final dk in const [-1, 1]) if (_a(i, 1, dk) case final z? when !huecos.contains(z)) z};
    return {for (final z in _llega(p.f, i)) if (z == rey || quien(z) == null || quien(z) == p) z};
  }

  /// Donde te darían al acabar este turno: lo que alcanza quien tiene el reloj a uno.
  Set<int> get peligro => {for (final p in piezas) if (p.reloj == 1) ...golpea(p), ...grietas};

  // ------------------------------------------------------------ Lo que puedes hacer

  bool _pisable(int z, int filo) => !huecos.contains(z) && (quien(z) == null || quien(z)!.vida <= filo);

  Set<int> get pasos {
    final r = <int>{};
    for (final (df, dk) in _todas) {
      final z = _a(rey, df, dk);
      if (z == null || !_pisable(z, cuchillo)) continue;
      r.add(z);
      if (cuantas(Mia.botas) == 0 || quien(z) != null || df != 0 && dk != 0) continue;
      if (_a(rey, df * 2, dk * 2) case final y? when _pisable(y, cuchillo)) r.add(y);
    }
    return r;
  }

  Set<int> vuelos(int n) => {for (final z in _llega(almas[n], rey)) if (z != rey && _pisable(z, cuchillo)) z};

  /// Lo que haría un tiro hacia `z`: el daño en cada casilla. Vacío si no está en línea o no llega.
  ///
  /// Pegado hace todo el daño; cada casilla que se aleja pierde uno, y se abre: a los lados del blanco cae uno. Lo que le sobra a una baja sigue adelante.
  Map<int, int> tiro(int z) {
    final df = z ~/ ancho - rey ~/ ancho, dk = z % ancho - rey % ancho;
    if (df == 0 && dk == 0 || df != 0 && dk != 0 && df.abs() != dk.abs()) return const {};
    final f = df.sign, k = dk.sign, r = <int, int>{};
    var y = rey, fuerza = 3, primero = true;
    for (var d = 1; d <= alcance; d++) {
      final x = _a(y, f, k);
      if (x == null) break;
      y = x;
      final p = quien(x);
      if (p != null) {
        final dano = d == 1 ? 3 + cuantas(Mia.postas) : max(1 + cuantas(Mia.canon), fuerza);
        r[x] = dano;
        if (primero && (d > 1 || par(Pareja.abanico))) {
          for (final (a, b) in f != 0 && k != 0 ? [(-f, 0), (0, -k)] : [(k, f), (-k, -f)]) {
            if (_a(x, a, b) case final l? when quien(l) != null) r[l] = 1 + cuantas(Mia.boca);
          }
        }
        primero = false;
        // Lo que sobra tras tumbar a este sigue hacia el siguiente.
        if (_dano(p, dano, d) < p.vida || dano <= p.vida) break;
        fuerza = dano - p.vida;
      } else if (primero) {
        fuerza--;
      }
    }
    return r;
  }

  /// Al Blindado solo se le hace daño pegado.
  int _dano(Pieza p, int n, int d) => p.f == Ficha.rey && capitan == Capitan.blindado && d > 1 ? 0 : n;
  int _lejos(int a, int b) => max((a ~/ ancho - b ~/ ancho).abs(), (a % ancho - b % ancho).abs());

  /// El primero al que daría un tiro en cada dirección, y cuánto daño le haría.
  Map<int, int> get blancos {
    if (cartuchos == 0) return const {};
    final r = <int, int>{};
    for (final (df, dk) in _todas) {
      if (_a(rey, df, dk) case final z?) {
        if (tiro(z).entries.firstOrNull case final x?) r[x.key] = _dano(quien(x.key)!, x.value, _lejos(rey, x.key));
      }
    }
    return r;
  }

  /// Lo que perdería cada cual con ese tiro, rebotes y culatazos incluidos. Es exacto: se dispara de mentira.
  Map<int, int> efecto(int z) {
    final y = copia(), antes = [for (final p in y.piezas) (p, p.en, p.vida)];
    y._dispara(z, []);
    return {for (final (p, en, vida) in antes) if (!y.piezas.contains(p)) en: vida else if (p.vida < vida) en: vida - p.vida};
  }

  List<Accion> get acciones => paso != Paso.juega ? const [] : [for (final z in pasos) anda(z), for (final z in blancos.keys) tira(z), for (var n = 0; n < almas.length; n++) for (final z in vuelos(n)) gastaAlma(n, z), recarga];

  /// Cómo quedaría todo después, sin jugarlo.
  Recortada prueba(Accion x) => copia()..juega(x);

  /// Si con eso te dan. Es exacto: ni la baja de una pieza que tapaba a otra se escapa.
  bool duele(Accion x) {
    final y = prueba(x);
    return y.paso == Paso.muerto || y.paso == Paso.juega && y.chalecos < chalecos;
  }

  // ------------------------------------------------------------ Jugar

  /// Hace algo y luego corren los relojes. Devuelve lo que se ve, en orden.
  List<Evento> juega(Accion x) {
    final ev = <Evento>[], antes = bajas;
    turnos++;
    switch (x.que) {
      case Hace.recarga:
        cartuchos = min(cargador, cartuchos + 1);
      case Hace.anda:
        _ve(x.z, ev);
        cartuchos = min(cargador, cartuchos + (cuantas(Mia.cargador) > 0 ? 2 : 1));
      case Hace.alma:
        final f = almas.removeAt(x.n);
        _ve(x.z, ev, como: f);
        cartuchos = cargador;
        if (par(Pareja.fantasma)) {
          for (final p in piezas) {
            if (p.reloj == 1) p.reloj++;
          }
        }
      case Hace.tira:
        _dispara(x.z, ev);
    }
    if (_ganado(ev)) return ev;
    if (x.que == Hace.tira && bajas > antes && par(Pareja.rafaga) && !rafagado) {
      rafagado = true;
    } else {
      _corren(ev, x);
    }
    if (bajas > antes) quietos = 0;
    if (paso == Paso.juega) _ganado(ev);
    return ev;
  }

  void _dispara(int z0, List<Evento> ev) {
    cartuchos--;
    final l = tiro(z0), d0 = _lejos(rey, l.keys.first);
    ev.add((Suceso.dispara, rey, l.keys.first, conArma(codigo(0, Ficha.rey), Arma.escopeta)));
    // Primero caen todos y luego se cuentan: el tiro es uno solo.
    for (final (z, n) in [for (final e in l.entries) (e.key, e.value)]) {
      final p = quien(z);
      if (p == null) continue;
      final n2 = _dano(p, n, _lejos(rey, z));
      if (n2 == 0) {
        ev.add((Suceso.blinda, z, z, p.aspecto));
        continue;
      }
      p.vida -= n2;
      if (p.vida <= 0) {
        _cae(p, ev);
        if (cuantas(Mia.sed) > 0) cartuchos = min(cargador, cartuchos + 1);
      } else {
        ev.add((Suceso.herida, z, rey, n2));
        if (cuantas(Mia.culatazo) > 0) _aparta(p, ev);
        if (!piezas.contains(p)) continue;
        if (p.f == Ficha.rey && capitan == Capitan.fullero && d0 > 0) _cambiazo(p, ev);
        if (p.f == Ficha.rey && !enrocado && liga(Liga.enroque)) {
          enrocado = true;
          _cambiazo(p, ev, con: Ficha.torre);
        }
      }
    }
  }

  void _ve(int z, List<Evento> ev, {Ficha? como}) {
    final v = quien(z), yo = codigo(0, como ?? Ficha.rey);
    if (v != null) {
      ev.add((Suceso.dispara, rey, z, yo));
      _cae(v, ev, pisada: true);
      if (par(Pareja.degollador)) cartuchos = cargador;
    }
    ev.add((Suceso.mueve, rey, z, yo));
    _antes = rey;
    rey = z;
  }

  void _cae(Pieza p, List<Evento> ev, {bool pisada = false}) {
    piezas.remove(p);
    bajas++;
    ev.add((Suceso.muere, p.en, p.en, p.aspecto));
    if (p.f != Ficha.peon && p.f != Ficha.rey && (p.f != Ficha.alfil || !suyas.contains(Suya.obispado))) {
      almas.add(p.f);
      if (almas.length > bolsa) almas.removeAt(0);
    }
    if (capitan == Capitan.enterrador && !pisada) {
      huecos.add(p.en);
      grietas.remove(p.en);
      ev.add((Suceso.cae, p.en, p.en, 0));
    }
    if (capitan == Capitan.impaciente) {
      for (final o in piezas) {
        o.reloj = max(1, o.reloj - 1);
      }
    }
    if (p.f == Ficha.rey && sus(Suya.heredero) > 0 && !heredado && piezas.every((o) => o.f != Ficha.rey)) {
      if (piezas.where((o) => o.f == Ficha.peon).toList() case final l when l.isNotEmpty) {
        heredado = true;
        final h = l[_azar(l.length)]
          ..f = Ficha.rey
          ..vida = vidas[Ficha.rey]!
          ..reloj = relojDe(Ficha.rey);
        ev.add((Suceso.crece, h.en, h.en, h.aspecto));
      }
    }
  }

  /// El culatazo: una casilla hacia atrás, si cabe, y el reloj un turno más.
  void _aparta(Pieza p, List<Evento> ev) {
    p.reloj++;
    final z = _a(p.en, (p.en ~/ ancho - rey ~/ ancho).sign, (p.en % ancho - rey % ancho).sign);
    if (z == null) return;
    if (quien(z) case final o?) {
      if (!par(Pareja.martillo)) return;
      ev.add((Suceso.choca, p.en, z, p.aspecto));
      for (final y in [o, p]) {
        _pierde(y, 1, ev);
      }
      return;
    }
    ev.add((Suceso.empuja, p.en, z, p.aspecto));
    p.en = z;
    if (huecos.contains(z)) _cae(p, ev);
  }

  /// Un daño que no es del tiro.
  void _pierde(Pieza p, int n, List<Evento> ev) {
    if ((p.vida -= n) <= 0) {
      _cae(p, ev);
    } else {
      ev.add((Suceso.herida, p.en, rey, n));
    }
  }

  void _cambiazo(Pieza p, List<Evento> ev, {Ficha? con}) {
    final o = (piezas.where((o) => o != p && (con == null ? o.f != Ficha.rey : o.f == con)).toList()..sort((a, b) => _lejos(rey, b.en) - _lejos(rey, a.en))).firstOrNull;
    if (o == null || _lejos(rey, o.en) <= _lejos(rey, p.en)) return;
    ev
      ..add((Suceso.peonza, p.en, o.en, p.aspecto))
      ..add((Suceso.peonza, o.en, p.en, o.aspecto));
    final z = p.en;
    p.en = o.en;
    o.en = z;
  }

  bool _ganado(List<Evento> ev) {
    if (piezas.any((p) => p.f == Ficha.rey)) return false;
    if (asalto + 1 >= asaltos) {
      paso = Paso.gana;
    } else {
      paso = Paso.trato;
      _ofrece();
    }
    return true;
  }

  /// Corren los relojes: quien llega a cero te golpea si te alcanza y, si no, se acerca.
  void _corren(List<Evento> ev, Accion x) {
    if (capitan == Capitan.espejo && (x.que == Hace.anda || x.que == Hace.alma)) _refleja(ev);
    for (final p in [...piezas]) {
      if (!piezas.contains(p)) continue;
      if (p.f == Ficha.rey && capitan == Capitan.espejo) continue;
      if (--p.reloj > 0) continue;
      p.reloj = relojDe(p.f);
      if (golpea(p).contains(rey)) {
        ev.add((Suceso.dispara, p.en, rey, p.aspecto));
        if (_recibe(ev, p.en)) return;
        if (par(Pareja.ojo)) _pierde(p, 2, ev);
      } else {
        _mueve(p, ev);
        if (p.f == Ficha.alfil && liga(Liga.misa)) {
          if (piezas.where((o) => o.f == Ficha.rey).firstOrNull case final o? when o.vida < _vidaDe(Ficha.rey)) o.vida++;
        }
      }
    }
    // Sin bajas durante un rato, el suelo se agrieta y luego se hunde. Se ve un turno antes.
    if (grietas.isNotEmpty) {
      final l = grietas;
      grietas = [];
      huecos.addAll(l);
      for (final z in l) {
        if (quien(z) case final p?) _hunde(p);
        ev.add((Suceso.cae, z, z, 0));
      }
      if (l.contains(rey)) {
        // Sales a la casilla libre más cercana, pero te cuesta el chaleco.
        final s = [for (var z = 0; z < casillas; z++) if (z != rey && _libre(z)) z]..sort((a, b) => _lejos(rey, a) - _lejos(rey, b));
        if (s.isEmpty || _recibe(ev, -1)) {
          paso = Paso.muerto;
          return;
        }
        ev.add((Suceso.mueve, rey, s.first, codigo(0, Ficha.rey)));
        rey = s.first;
      }
    }
    if (++quietos >= paciencia) grietas = _siguientes();
  }

  void _hunde(Pieza p) {
    piezas.remove(p);
    bajas++;
  }

  /// De fuera adentro. Siempre quedan en pie las cuatro del medio.
  List<int> _siguientes() {
    int borde(int z) => min(min(z ~/ ancho, alto - 1 - z ~/ ancho), min(z % ancho, ancho - 1 - z % ancho));
    final l = [for (var z = 0; z < casillas; z++) if (!huecos.contains(z) && borde(z) < min(ancho, alto) ~/ 2 - 1 + ancho % 2) (borde(z) * 100 + Random(semilla + asalto * 97 + z).nextInt(99), z)]..sort((a, b) => a.$1 - b.$1);
    return [for (final (_, z) in l.take(trozo)) z];
  }

  bool _recibe(List<Evento> ev, int de) {
    if (chalecos == 0) {
      ev.add((Suceso.muere, rey, rey, codigo(0, Ficha.rey)));
      paso = Paso.muerto;
      return true;
    }
    chalecos--;
    ev.add((Suceso.herida, rey, de, 1));
    return false;
  }

  /// Doña Espejo: su rey va al lado contrario que tú.
  /// De dónde vienes. Solo hace falta durante la jugada.
  int _antes = -1;
  void _refleja(List<Evento> ev) {
    final p = piezas.where((p) => p.f == Ficha.rey).firstOrNull;
    if (p == null || _antes < 0) return;
    final z = _a(p.en, -(rey ~/ ancho - _antes ~/ ancho).sign, -(rey % ancho - _antes % ancho).sign);
    if (z == null || !_libre(z)) return;
    ev.add((Suceso.mueve, p.en, z, p.aspecto));
    p.en = z;
  }

  /// Lo que le harías a `p` si se pusiera en `z`, con las cartas que llevas y los cartuchos que te quedan. Con el cargador vacío se atreven.
  int _amenaza(Pieza p, int z) {
    final df = z ~/ ancho - rey ~/ ancho, dk = z % ancho - rey % ancho, d = _lejos(rey, z);
    if (df != 0 && dk != 0 && df.abs() != dk.abs()) return 0;
    for (var n = 1; n < d; n++) {
      final o = quien(rey + (df.sign * n) * ancho + dk.sign * n);
      if (o != null && o != p) return 0;
    }
    final pisa = p.vida <= cuchillo && (d == 1 || d == 2 && mias.contains(Mia.botas) && (df == 0 || dk == 0)) ? p.vida : 0;
    final tiro = cartuchos == 0 || d > alcance ? 0 : _dano(p, d == 1 ? 3 + cuantas(Mia.postas) : max(1 + cuantas(Mia.canon), 4 - d), d);
    return max(pisa, tiro);
  }

  /// Los que se mueven no van a ciegas: buscan amenazarte desde donde menos daño les harías. El rey huye.
  void _mueve(Pieza p, List<Evento> ev) {
    final l = [
      if (p.f == Ficha.peon) ...[if (_a(p.en, 1, 0) case final z? when _libre(z)) z] else for (final z in _llega(p.f, p.en)) if (_libre(z)) z,
    ];
    if (l.isEmpty) return;
    // Cuanto más hondo y más dura la partida, mejor cazan en grupo: te cierran las salidas que dejan los demás.
    final astucia = asalto / 16 + nivel * .04, otros = <int>{for (final o in piezas) if (o != p) ...golpea(o)}, salidas = [for (final (df, dk) in _todas) if (_a(rey, df, dk) case final z? when !huecos.contains(z) && !otros.contains(z)) z];
    double nota(int z) {
      final d = _lejos(rey, z);
      var n = _azar(100) / 400;
      if (grietas.contains(z)) n -= 20;
      final dano = _amenaza(p, z);
      if (p.f == Ficha.rey) return n + d * 1.5 - (dano > 0 ? 3 : 0);
      final cubre = golpea(p, z);
      if (cubre.contains(rey)) n += 6;
      // Al principio se lanzan aunque caigan. Según avanzas, prefieren esperar a tenerte sin cartuchos o desde donde no llegas.
      if (dano >= p.vida) n -= 3 + 8 * astucia;
      n += astucia * salidas.where((y) => y == z || cubre.contains(y)).length;
      // Con Boca ancha, juntos caen dos. Con Culatazo, un agujero a la espalda es una tumba.
      if (dano > 0 && mias.contains(Mia.boca) && piezas.any((o) => o != p && _lejos(o.en, z) == 1)) n -= 1;
      if (dano > 0 && mias.contains(Mia.culatazo)) {
        if (_a(z, (z ~/ ancho - rey ~/ ancho).sign, (z % ancho - rey % ancho).sign) case final y? when huecos.contains(y)) n -= 2;
      }
      return n - d * .7;
    }

    var mejor = l.first, m = -1e9;
    for (final z in l) {
      final n = nota(z);
      if (n > m) (mejor, m) = (z, n);
    }
    ev.add((Suceso.mueve, p.en, mejor, p.aspecto));
    p.en = mejor;
    if (p.f == Ficha.peon && mejor ~/ ancho == alto - 1) {
      p
        ..f = Ficha.dama
        ..vida = max(p.vida, vidas[Ficha.dama]!)
        ..reloj = relojDe(Ficha.dama);
      ev.add((Suceso.asciende, mejor, mejor, p.aspecto));
    }
  }

  // ------------------------------------------------------------ Los tratos

  Suya _unaSuya([Set<Suya> no = const {}]) {
    final l = [for (final x in Suya.values) if (sus(x) < x.tope && !no.contains(x) && (x != Suya.dama || asalto >= 3)) x];
    return l[_azar(l.length)];
  }

  /// Tres tratos. En cuanto llevas algo, uno al menos hace pareja con lo tuyo. A los dos primeros contestan con lo que más estorba;
  /// en el tercero buscan su propia pareja.
  void _ofrece() {
    final m = [for (final x in Mia.values) if (cuantas(x) < x.tope) x], s = <Suya>{}, l = <Mia>[];
    final buenas = [for (final x in m) if (parejaCon(x) != null) x];
    if (buenas.isNotEmpty) l.add(buenas[_azar(buenas.length)]);
    m.removeWhere(l.contains);
    while (l.length < 3) {
      l.add(m.removeAt(_azar(m.length)));
    }
    // Que la que hace pareja no salga siempre la primera.
    l.insert(_azar(3), l.removeAt(0));
    oferta = [];
    for (final (n, x) in l.indexed) {
      bool cabe(Suya y) => sus(y) < y.tope && !s.contains(y) && (y != Suya.dama || asalto >= 3);
      final c = n < 2 ? respuestas[x]!.where(cabe).toList() : [for (final y in Suya.values) if (cabe(y) && ligaCon(y) != null) y];
      final y = c.isEmpty ? _unaSuya(s) : c[_azar(c.length)];
      s.add(y);
      oferta.add((x, y));
    }
  }

  /// Otras tres. Una vez por partida, para todo el mundo.
  void baraja() {
    if (barajado) return;
    barajado = true;
    _ofrece();
  }

  void elige(int n) {
    mias.add(oferta[n].$1);
    // Los chalecos duran toda la partida. Tras cada jefe se cose uno.
    if (oferta[n].$1 == Mia.chaleco) chalecos += 2;
    if (asalto % 3 == 2) chalecos++;
    suyas.add(oferta[n].$2);
    oferta = [];
    asalto++;
    _monta();
  }

  // ------------------------------------------------------------ Guardar

  Recortada copia() => deJson(aJson());

  Map<String, dynamic> aJson() => {
        'v': version, 's': semilla, 'n': nivel, 't': _tiradas, 'a': asalto, 'r': rey, 'c': cartuchos, 'ch': chalecos, 'b': bajas, 'tu': turnos, 'q': quietos, 'd': deshechas, //
        'ba': barajado, 'he': heredado, 'ra': rafagado, 'en': enrocado, 'p': paso.index, 'h': [...huecos], 'g': [...grietas], 'al': [for (final x in almas) x.index], 'pz': [for (final x in piezas) x.aJson()],
        'm': [for (final x in mias) x.name], 'su': [for (final x in suyas) x.name], 'o': [for (final (a, b) in oferta) [a.name, b.name]],
      };

  static Recortada deJson(Map<String, dynamic> j) {
    if (j['v'] != version) throw const FormatException('otra versión');
    List<int> l(String k) => (j[k] as List).cast<int>();
    return Recortada._(j['s'] as int, j['n'] as int)
      .._tiradas = j['t'] as int
      ..asalto = j['a'] as int
      ..rey = j['r'] as int
      ..cartuchos = j['c'] as int
      ..chalecos = j['ch'] as int
      ..bajas = j['b'] as int
      ..turnos = j['tu'] as int
      ..quietos = j['q'] as int
      ..deshechas = j['d'] as int
      ..barajado = j['ba'] as bool
      ..heredado = j['he'] as bool
      ..rafagado = j['ra'] as bool? ?? false
      ..enrocado = j['en'] as bool? ?? false
      ..paso = Paso.values[j['p'] as int]
      ..huecos = l('h').toSet()
      ..grietas = [...l('g')]
      ..almas = [for (final x in l('al')) Ficha.values[x]]
      ..piezas = [for (final x in j['pz'] as List) Pieza.deJson(x as List)]
      ..mias = [for (final x in j['m'] as List) Mia.values.byName(x as String)]
      ..suyas = [for (final x in j['su'] as List) Suya.values.byName(x as String)]
      ..oferta = [for (final x in j['o'] as List) (Mia.values.byName((x as List)[0] as String), Suya.values.byName(x[1] as String))];
  }
}
