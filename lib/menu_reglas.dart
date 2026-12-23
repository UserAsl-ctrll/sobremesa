/// Eres lo que comiste, la historia: ajedrez de sigilo en solitario. Sin interfaz.
///
/// Te mueves como la pieza de «Ahora». Lo que comes entra en «Luego» y lo que había en «Luego» pasa a «Ahora».
/// Si paras donde una pieza alcanza, te come, salvo que ahora parezcas de su clase.
/// Después de cada jugada tuya, las que hacen la ronda dan un paso.
library;

import 'dart:collection';

import 'bocado_reglas.dart' show Pieza;

export 'bocado_reglas.dart' show Pieza;

/// La mesa mide 7 × 8. El tablero son las 5 × 6 casillas de dentro; lo de alrededor es mantel.
const ancho = 7, alto = 8, casillas = ancho * alto;
const _recto = [(0, 1), (0, -1), (1, 0), (-1, 0)], _diagonal = [(1, 1), (1, -1), (-1, 1), (-1, -1)];
const _salto = [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)];

bool esMantel(int i) => i ~/ ancho == 0 || i ~/ ancho == alto - 1 || i % ancho == 0 || i % ancho == ancho - 1;

class Guardia {
  const Guardia(this.tipo, this.parece, this.ruta);
  Guardia.deJson(List<dynamic> j) : this(Pieza.values[j[0] as int], Pieza.values[j[1] as int], (j[2] as List).cast<int>());
  List<Object> aJson() => [tipo.index, parece.index, ruta];

  /// Lo que es y lo que aparenta. Casi siempre coinciden.
  final Pieza tipo, parece;

  /// Casillas de su ronda, en bucle. Con una sola, no se mueve.
  final List<int> ruta;
}

class Mesa {
  const Mesa(this.inicio, this.ahora, this.luego, this.guardias, this.cosas, {this.mantel = false, this.par = 0});
  Mesa.deJson(Map<String, dynamic> j)
      : this(j['i'] as int, Pieza.values[(j['s'] as List)[0] as int], Pieza.values[(j['s'] as List)[1] as int], [for (final g in j['g'] as List) Guardia.deJson(g as List)], (j['c'] as List).cast<int>(),
            mantel: j['m'] as bool, par: j['par'] as int);
  Map<String, Object> aJson() => {'i': inicio, 's': [ahora.index, luego.index], 'g': [for (final g in guardias) g.aJson()], 'c': cosas, 'm': mantel, 'par': par};
  final int inicio, par;
  final Pieza ahora, luego;

  /// La primera es la del plato: comértela gana la mesa.
  final List<Guardia> guardias;

  /// Casillas ocupadas por el salero, la taza… No se cruzan, salvo saltando.
  final List<int> cosas;

  /// Si se puede salir del tablero.
  final bool mantel;

  Mesa como({bool? mantel, int? par, List<Guardia>? guardias}) => Mesa(inicio, ahora, luego, guardias ?? this.guardias, cosas, mantel: mantel ?? this.mantel, par: par ?? this.par);

  /// La mesa tal como se ve: cada pieza es lo que aparenta.
  Mesa get aparente => como(guardias: [for (final g in guardias) Guardia(g.parece, g.parece, g.ruta)]);
}

/// Reglas que se pueden apagar para comprobar que un tablero depende de ellas.
class Reglas {
  const Reglas({this.disfraz = true, this.rondas = true, this.reyMuerde = false, this.mansas = const {}});
  final bool disfraz, rondas;

  /// Lo que cualquiera espera de un rey. Es falso: contigo no se atreve.
  final bool reyMuerde;

  /// Piezas que no muerden. Solo se usa para lo que cree quien juega.
  final Set<int> mansas;
}

class Estado {
  const Estado(this.mesa, this.yo, this.ahora, this.luego, this.pasos, {this.reglas = const Reglas()});
  Estado.de(Mesa m, {Reglas reglas = const Reglas()}) : this(m, m.inicio, m.ahora, m.luego, List.filled(m.guardias.length, 0), reglas: reglas);
  final Mesa mesa;
  final Reglas reglas;
  final int yo;
  final Pieza ahora, luego;

  /// Punto de la ronda de cada pieza; -1 si ya te la has comido.
  final List<int> pasos;

  bool get ganado => pasos[0] < 0;
  int? sitio(int g) => pasos[g] < 0 ? null : mesa.guardias[g].ruta[pasos[g]];
  int? quien(int casilla) {
    for (var g = 0; g < pasos.length; g++) {
      if (sitio(g) == casilla) return g;
    }
    return null;
  }

  bool _vale(int f, int c) => f >= 0 && c >= 0 && f < alto && c < ancho && (mesa.mantel || !esMantel(f * ancho + c)) && !mesa.cosas.contains(f * ancho + c);

  /// Adónde llega una pieza: casillas libres y ocupadas. `comiendo` solo importa al peón, que anda recto y come en diagonal.
  Set<int> alcance(int desde, Pieza p, {required bool comiendo}) {
    final r = <int>{};
    void mira(List<(int, int)> pasos, int max) {
      for (final (df, dc) in pasos) {
        for (var k = 1; k <= max; k++) {
          final f = desde ~/ ancho + df * k, c = desde % ancho + dc * k, i = f * ancho + c;
          if (!_vale(f, c)) break;
          r.add(i);
          if (i == yo || quien(i) != null) break;
        }
      }
    }

    switch (p) {
      case Pieza.peon:
        mira(comiendo ? _diagonal : _recto, 1);
      case Pieza.caballo:
        mira(_salto, 1);
      case Pieza.alfil:
        mira(_diagonal, alto);
      case Pieza.torre:
        mira(_recto, alto);
      case Pieza.dama:
        mira([..._recto, ..._diagonal], alto);
      case Pieza.rey:
        mira([..._recto, ..._diagonal], 1);
    }
    return r;
  }

  /// Tus jugadas: casillas libres a las que andas y piezas que te comes.
  Set<int> get jugadas => {
        for (final i in alcance(yo, ahora, comiendo: false)) if (quien(i) == null) i,
        for (final i in alcance(yo, ahora, comiendo: true)) if (quien(i) != null) i,
      };

  /// La pieza que te come donde estás, si la hay.
  int? get mordisco {
    for (final (g, x) in mesa.guardias.indexed) {
      if (pasos[g] < 0 || reglas.mansas.contains(g) || reglas.disfraz && x.tipo == ahora || x.tipo == Pieza.rey && !reglas.reyMuerde) continue;
      if (alcance(sitio(g)!, x.tipo, comiendo: true).contains(yo)) return g;
    }
    return null;
  }

  /// Tu parte de la jugada. Antes de seguir hay que mirar `ganado` y `mordisco`.
  Estado mueve(int a) {
    final g = quien(a);
    return g == null ? Estado(mesa, a, ahora, luego, pasos, reglas: reglas) : Estado(mesa, a, luego, mesa.guardias[g].tipo, [...pasos]..[g] = -1, reglas: reglas);
  }

  /// Las que hacen la ronda dan un paso; si tienen el sitio ocupado, esperan.
  Estado get ronda {
    if (!reglas.rondas) return this;
    var e = this;
    for (final (g, x) in mesa.guardias.indexed) {
      if (pasos[g] < 0 || x.ruta.length == 1) continue;
      final k = (pasos[g] + 1) % x.ruta.length, a = x.ruta[k];
      if (a == yo || e.quien(a) != null || !e.alcance(e.sitio(g)!, x.tipo, comiendo: false).contains(a)) continue;
      e = Estado(mesa, yo, ahora, luego, [...e.pasos]..[g] = k, reglas: reglas);
    }
    return e;
  }

  /// Jugada completa, o nada si acabas dentro de otra pieza.
  Estado? juega(int a) {
    final e = mueve(a);
    return e.ganado ? e : (e.mordisco != null ? null : e.ronda);
  }

  int get _clave {
    var k = (yo * 6 + ahora.index) * 6 + luego.index;
    for (final p in pasos) {
      k = k * 5 + p + 1;
    }
    return k;
  }

  /// El camino más corto desde aquí, o nada si ya no se puede.
  List<int>? get salida {
    final visto = {_clave}, cola = Queue.of([(this, null as _Paso?)]);
    while (cola.isNotEmpty) {
      final (e, p) = cola.removeFirst();
      for (final a in e.jugadas) {
        final n = e.juega(a);
        if (n == null) continue;
        final q = _Paso(a, p);
        if (n.ganado) return q.camino;
        if (visto.add(n._clave)) cola.add((n, q));
      }
    }
    return null;
  }
}

class _Paso {
  const _Paso(this.a, this.antes);
  final int a;
  final _Paso? antes;
  List<int> get camino => [...?antes?.camino, a];
}
