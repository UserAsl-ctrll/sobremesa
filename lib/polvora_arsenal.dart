/// El arsenal de Pólvora: cartas de guerra que se eligen, se compran con monedas o se ganan pujando. Solo en el tablero de 8 × 8.
/// Para añadir una: un valor más en `Ataque`, su caso en `blancosDe`, `zonaDe` y `_ataca`, y su dibujo `guerra_nombre` en `polvora_sprites.dart`.
part of 'polvora_reglas.dart';

enum Ataque {
  aereo('Ataque aéreo', 'Marca tres casillas. Las bombas caen tras el próximo turno del rival', 7),
  dron('Dron', 'Marca a un rival y explota ahí tras su próximo turno. A la dama y al rey no los apunta', 3),
  tanque('Tanque', 'Marca una columna. Tras el próximo turno del rival la sube, aplasta al primero que pille y se queda de barrera', 4),
  gas('Nube tóxica', 'Tres por tres casillas durante tres jugadas. Quien empieza su turno dentro se marea y no se mueve, tampoco los tuyos', 3),
  mina('Mina', 'Explota cuando la pisa un rival. Los tuyos pasan sin peligro', 1),
  muro('Muro', 'Tres barreras seguidas. No gasta el turno', 3);

  const Ataque(this.nombre, this.texto, this.precio);
  final String nombre, texto;
  final int precio;
  String get dibujo => 'guerra_$name';
}

/// Usar una carta es `guerra` más la carta, y la casilla. Quedarse con la de salida, `escoge` más la carta.
const guerra = 500, escoge = 600;
bool esGuerra(Jugada m) => m.$1 >= guerra && m.$1 < escoge;
bool esEscoge(Jugada m) => m.$1 >= escoge;

extension Arsenal on Arena {
  static const maxMinas = 3, maxMonedas = 20, deSalida = 4, dura = 3, cadaPuja = 12;

  bool get hayArsenal => grande && hay(Parte.arsenal);
  bool minada(int i) => minas.any((x) => x ~/ 2 == i);
  bool gaseada(int i) => nubes.any((x) => x ~/ 16 == i);

  /// Si un bando tiene esa carta o le llega para comprarla.
  bool puede(int b, Ataque x) => mano[b].contains(x.index) || monedas[b] >= x.precio;

  /// Jugadas que faltan para la próxima puja.
  int get paraPuja => cadaPuja - hechas % cadaPuja;

  /// Lo que una carta puede dañar: quien sea del otro bando, menos el rey, que va blindado.
  bool _tocable(int i, int b) => _enemiga(i, b) && tipoDe(tab[i]) != 6;

  /// Dónde se puede usar una carta.
  List<int> blancosDe(Ataque x, int b) => switch (x) {
        Ataque.aereo => [for (var i = ancho; i < tab.length - ancho; i++) if (zonaDe(x, i, b).any((z) => _tocable(z, b))) i],
        Ataque.dron => [for (var i = 0; i < tab.length; i++) if (_tocable(i, b) && tipoDe(tab[i]) != 5) i],
        Ataque.tanque => [for (var k = 0; k < ancho; k++) ?_choque(k, b)],
        Ataque.gas => [for (var i = ancho; i < tab.length - ancho; i++) if (i % ancho > 0 && i % ancho < ancho - 1 && zonaDe(x, i, b).any((z) => _tocable(z, b))) i],
        Ataque.mina => minas.where((x) => x % 2 == b).length >= maxMinas ? const [] : solares(b),
        Ataque.muro => solares(b),
      };

  /// Las casillas a las que afecta. Es lo mismo que se enseña antes de usarla.
  Set<int> zonaDe(Ataque x, int z, int b) => switch (x) {
        Ataque.aereo => {for (final f in const [-1, 0, 1]) if (z + f * ancho >= 0 && z + f * ancho < tab.length) z + f * ancho},
        Ataque.dron || Ataque.mina => {z},
        Ataque.tanque => {for (var i = z; i >= 0 && i < tab.length; i += b == 0 ? ancho : -ancho) i},
        Ataque.gas => {z, for (final (df, dk) in _todas) ?_paso(z, df, dk)},
        Ataque.muro => {for (final k in const [0, -1, 1]) if (z % ancho + k >= 0 && z % ancho + k < ancho && solares(b).contains(z + k)) z + k},
      };

  /// El primer rival que se encontraría un tanque en esa columna. Los suyos se apartan, y barreras y barriles los atraviesa.
  int? _choque(int k, int b) {
    for (var n = 0; n < alto; n++) {
      final i = (b == 0 ? alto - 1 - n : n) * ancho + k;
      if (_hueco[i]) return null;
      if (_enemiga(i, b)) return _tocable(i, b) ? i : null;
    }
    return null;
  }

  /// Lo que hay marcado: a qué casillas les va a caer algo al acabar el turno del otro.
  Set<int> zonaMarcada(int x) {
    final q = Ataque.values[x ~/ 128], z = x ~/ 2 % 64, b = x % 2;
    if (q != Ataque.tanque) return zonaDe(q, z, b);
    return switch (_choque(z % ancho, b)) { final i? => zonaDe(q, i, b), _ => {z} };
  }

  /// Con la carta en la mano no se paga. Nada de esto alcanza a un rey, tampoco de rebote.
  void _ataca(Ataque x, int z, List<Evento>? ev) {
    final b = turno;
    if (!mano[b].remove(x.index)) monedas[b] -= x.precio;
    final zona = zonaDe(x, z, b);
    ev?.add((Suceso.ataque, x == Ataque.tanque ? zona.last : z, z, x.index | b << 4));
    _blindados = true;
    switch (x) {
      // Lo que mata se marca y espera: quien lo ve tiene un turno para apartarse.
      case Ataque.aereo || Ataque.dron || Ataque.tanque:
        bombas.add(x.index * 128 + z * 2 + b);
      case Ataque.gas:
        nubes
          ..removeWhere((x) => zona.contains(x ~/ 16))
          ..addAll([for (final i in zona) if (!_hueco[i]) i * 16 + dura + 1]);
      case Ataque.mina:
        minas.add(z * 2 + b);
      case Ataque.muro:
        for (final i in zona) {
          tab[i] = barrera;
          ev?.add((Suceso.barrera, i, i, barrera));
        }
    }
    _blindados = false;
  }

  /// Lo que un bando dejó marcado cae cuando el otro ya ha jugado.
  void _bombardea(int b, List<Evento>? ev) {
    final l = [for (final x in bombas) if (x % 2 == b) x];
    if (l.isEmpty) return;
    bombas.removeWhere((x) => x % 2 == b);
    _blindados = true;
    for (final m in l) {
      final q = Ataque.values[m ~/ 128], z0 = m ~/ 2 % 64, c = b | q.index << 1;
      if (q != Ataque.tanque) {
        ev?.add((Suceso.bombardea, z0, z0, c));
        for (final i in zonaDe(q, z0, b)) {
          if (q == Ataque.aereo || !_mia(i, b)) _da(i, ev);
        }
        continue;
      }
      // El tanque se lleva a quien haya ahora en la columna. Si no queda nadie, pasa de largo.
      final z = _choque(z0 % ancho, b), zona = zonaDe(q, z ?? z0, b);
      ev?.add((Suceso.bombardea, zona.last, z ?? z0, c));
      if (z == null) continue;
      for (final i in zona.toList().reversed) {
        if (i == z) tab[i] &= ~(_bitChaleco | _bitForzudo | _bitLeyenda);
        if (i == z || tab[i] == barrera || tab[i] == barril) _da(i, ev);
      }
      if (tab[z] == 0) {
        tab[z] = barrera;
        ev?.add((Suceso.barrera, z, z, barrera));
      }
    }
    _blindados = false;
  }

  /// Quien ha acabado encima de una mina rival la hace saltar. El rey solo la desactiva.
  void _revisaMinas(List<Evento>? ev) {
    for (final x in [...minas]) {
      final i = x ~/ 2;
      if (_hueco[i] || tab[i] == barrera || tab[i] == barril) minas.remove(x);
      if (!_enemiga(i, x % 2)) continue;
      minas.remove(x);
      ev?.add((Suceso.mina, i, i, x % 2));
      _blindados = true;
      _da(i, ev);
      _blindados = false;
    }
  }

  /// Al empezar su turno, quien está en la nube se marea y no se mueve.
  void _marea() {
    for (final x in nubes) {
      final i = x ~/ 16;
      if (_mia(i, turno) && tipoDe(tab[i]) != 6) tab[i] |= _bitAtrapada;
    }
  }

  int _vale(int i, int b) => !esPieza(tab[i]) || tipoDe(tab[i]) == 6 ? 0 : (bandoDe(tab[i]) == b ? -1 : 1) * (fichaDe(tab[i]).valor + 1);

  /// Las cartas que merece la pena estudiar. Por delante no se miran: nada pega en el acto.
  List<Jugada> _utiles({required bool breve}) {
    if (breve || !hayArsenal || Ataque.values.every((x) => !puede(turno, x))) return const [];
    final b = turno, r = <Jugada>[];
    void mejores(Ataque x, int n, num Function(int) nota) {
      if (!puede(b, x)) return;
      final l = [for (final z in blancosDe(x, b)) (nota(z), z)]..sort((p, q) => q.$1.compareTo(p.$1));
      r.addAll([for (final (v, z) in l.take(n)) if (v > 0) (guerra + x.index, z)]);
    }

    mejores(Ataque.dron, 2, (z) => _vale(z, b) - (conChaleco(tab[z]) || esForzudo(tab[z]) ? 3 : 0));
    mejores(Ataque.tanque, 2, (z) => _vale(z, b));
    mejores(Ataque.aereo, 2, (z) {
      // De lo que pilla, lo mejor se irá a tiempo.
      final l = [for (final i in zonaDe(Ataque.aereo, z, b)) _vale(i, b)]..sort();
      return l.fold(0, (x, y) => x + y) - l.last * .7;
    });
    mejores(Ataque.gas, 1, (z) => zonaDe(Ataque.gas, z, b).fold(0, (x, i) => x + _vale(i, b)) - 5);
    if (puede(b, Ataque.mina)) {
      final pasan = <int, int>{};
      for (final (a, z) in (copia()..turno = 1 - b)._todasLas(false)) {
        if (a >= 0 && a < 99) pasan[z] = (pasan[z] ?? 0) + 1;
      }
      mejores(Ataque.mina, 2, (z) => minada(z) ? 0 : pasan[z] ?? 0);
    }
    final tapan = _murosUtiles().toSet();
    mejores(Ataque.muro, 1, (z) => zonaDe(Ataque.muro, z, b).where(tapan.contains).length);
    return r;
  }
}
