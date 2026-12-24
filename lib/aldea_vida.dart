part of 'aldea_reglas.dart';

/// Lo que hace la gente cuando no trabaja: paseos, bodas, entierros, corrillos y con quién se sienta.
extension Vida on Aldea {
  Punto get _tumbaNueva => tumbas.isEmpty ? centro : tumbas.last;

  /// Hay entierro la tarde de una muerte, o la siguiente si ya era tarde.
  void _entierran(Persona p) {
    _hereda(p);
    _quedaSolo(p);
    marcas['entierro'] = hora < 16 ? dia : dia + 1;
  }

  bool get _hayEntierro => marcas['entierro'] == dia && hora >= 16.5 && hora < 19.5 && zombis.isEmpty && tumbas.isNotEmpty;
  bool get hayBoda => marcas['boda'] == dia && hora >= 19.5 && hora < 21 && novios.length == 2;
  List<Persona> get novios {
    final n = marcas['novios'] ?? -1;
    return n < 0 ? const [] : [?persona(n ~/ 10000), ?persona(n % 10000)];
  }

  Hace _ocio(Persona p, double h) {
    if (_hayEntierro) return Hace.duelo;
    if (hayBoda) return Hace.boda;
    if (_tardeLibre(p, h)) return Hace.afan;
    if (p.fase > 1 && h >= 12 && h < 22 && p.junto >= 0) return Hace.corrillo;
    if (!p.menor && gente.any((q) => q.fase > 1 && q.junto == p.id && q.hace == Hace.corrillo)) return Hace.corrillo;
    // Las parejas pasean al caer la tarde. Y a solas, quien prefiere estarlo.
    if (h >= 18 && h < 20 && !ventisca && p.pareja >= 0) {
      final q = persona(p.pareja);
      if (q != null && !q.enferma && q.preso == 0 && (dia + min(p.id, q.id)) % 2 == 0 && (q.hace == Hace.fuego || q.hace == Hace.pasea)) return Hace.pasea;
    }
    return p.menor ? Hace.fuego : _haceIdea(p, h) ?? Hace.fuego;
  }

  /// Dan la vuelta por dentro del muro, a la par.
  Punto _paseo(Persona p) {
    final guia = min(p.id, p.pareja), t = guia * .19 + paso * .0034, s = _ronda(t, radio, 2.6);
    return p.id == guia ? s : Punto(s.x + .55, s.y + .35);
  }

  Punto _ante2(Persona p) {
    final n = gente.indexOf(p), t = _tumbaNueva, g = .3 + n % 9 * .3, r = 1.6 + n ~/ 9 * .8;
    return Punto(t.x + cos(g) * r, t.y + sin(g) * r);
  }

  Punto _corroBoda(Persona p) {
    final l = novios, k = l.indexOf(p);
    if (k >= 0) return Punto(plaza.x - .35 + k * .7, plaza.y - k * .1);
    final n = gente.indexOf(p), g = n * 2 * pi / max(1, gente.length), r = 2.3 + n % 2 * .9;
    return Punto(plaza.x + cos(g) * r, plaza.y + sin(g) * r);
  }

  /// Detrás del almacén, donde nadie mira.
  Punto _apartado(Persona p) {
    final q = p.fase > 1 && p.junto >= 0 ? p : gente.firstWhere((q) => q.junto == p.id, orElse: () => p), s = Punto(21.9 + q.id % 2 * .3, 34.4 + q.id % 3 * 1.1);
    return q == p ? s : Punto(s.x + .9, s.y);
  }

  /// Cada tarde se decide quién se sienta con quién: al lado, a quien más se quiere.
  void _corrillo() {
    final quedan = [...gente]..sort((a, b) => b.carisma.compareTo(a.carisma));
    corro = [];
    while (quedan.isNotEmpty) {
      final antes = corro.isEmpty ? null : persona(corro.last);
      final p = antes == null ? quedan.first : quedan.reduce((a, b) => antes.con(a.id) >= antes.con(b.id) ? a : b);
      quedan.remove(p);
      corro.add(p.id);
    }
    for (final p in gente) {
      if (p.fase < 2) {
        p.junto = -1;
        continue;
      }
      final l = [for (final q in adultos) if (q != p && q.preso == 0 && !q.enferma) q];
      p.junto = l.isEmpty ? -1 : l.reduce((a, b) => p.con(a.id) >= p.con(b.id) ? a : b).id;
    }
  }

  /// Aparte del corro, que también se hace al abrir una partida: nadie se casa dos veces.
  void _casan() {
    if (marcas['boda'] != dia || novios.length != 2) return;
    final [a, b] = novios;
    cuenta('Se casan ${a.nombre} y ${b.nombre}. Hay música en la plaza.', gordo: true);
    _rueda(Toma.boda, 'Se casan ${a.nombre} y ${b.nombre}.', quien: [a, b]);
    for (final p in gente) {
      recuerda(p, p == a || p == b ? 'Se casó en la plaza' : 'La boda de ${a.nombre} y ${b.nombre}', animo: p == a || p == b ? 14 : 5);
      _globo(p, p == a || p == b ? 'amor' : 'fiesta', 4);
    }
  }

  /// Lo que no se cuida se enfría: el cariño vuelve despacio a cero.
  void _sueltaCarino() {
    for (final p in gente) {
      p.carino *= p.carino > 45 || p.carino < -50 ? .996 : .99;
    }
  }
}
