part of 'aldea_reglas.dart';

/// Lo que cada persona se propone por su cuenta. Nadie se lo manda: le nace de lo que es y de lo que ha vivido,
/// le dedica el rato libre de la tarde y acaba bien, mal o dejándolo.
/// `dias` es lo que cuesta si le dedica todas las tardes; `icono`, lo que se le ve encima mientras está en ello.
enum Afan {
  mandar('Quiere tu puesto', 'Va de corro en corro preguntando qué haría falta', 'chisme', 9, turbio: true),
  vengar('Quiere que %c lo pague', 'Le sigue con la mirada, y a veces con los pies', 'rayo', 7, turbio: true),
  amar('Quiere a %c, y todavía no se lo ha dicho', 'Busca cualquier excusa para ponerse a su lado', 'amor', 6),
  dominar('Quiere que nadie le gane en su oficio', 'Sigue practicando cuando los demás paran', 'mazo', 10),
  proteger('No quiere enterrar a nadie más', 'Da vueltas al muro cuando acaba la jornada', 'escudo', 9),
  escribir('Quiere dejar escrito lo que sabéis', 'Pregunta, apunta y vuelve a preguntar', 'pluma', 10),
  irse('Quiere irse de aquí', 'Guarda comida y mira la puerta del sur', 'hatillo', 8, turbio: true),
  ensenar('Quiere que %c aprenda lo que sabe', 'Se lo explica las veces que haga falta', 'idea', 6),
  unir('Quiere que %c y %d hagan las paces', 'Habla con cada parte por separado', 'bien', 5),
  recordar('Quiere despedirse bien de quien perdió', 'Pasa la tarde junto a las tumbas', 'llanto', 5);

  const Afan(this.quiere, this.hace, this.icono, this.dias, {this.turbio = false});
  final String quiere, hace, icono;
  final int dias;

  /// Si le sale bien, a ti te sale mal.
  final bool turbio;
}

/// Un propósito en marcha: hacia quién, cuánto lleva (de 0 a 1), desde cuándo, y qué lo empezó.
class Proposito {
  Proposito(this.que, this.desde, this.porque, {this.con = -1, this.y = -1});
  final Afan que;
  final int desde, con, y;
  final String porque;
  double va = 0;

  /// Hoy le ha dedicado un rato. Y si ya le echaste una mano o le pediste que lo dejara.
  bool hoy = false, hablado = false;
  List<Object> aJson() => [que.name, desde, porque, con, y, (va * 100).round(), hablado ? 1 : 0];
  static Proposito? de(Object? j) {
    if (j is! List) return null;
    final q = Afan.values.asNameMap()[j[0]];
    if (q == null) return null;
    return Proposito(q, j[1] as int, j[2] as String, con: j[3] as int, y: j[4] as int)
      ..va = (j[5] as int) / 100
      ..hablado = j[6] == 1;
  }
}

extension Afanes on Aldea {
  String quiere(Persona p) => conNombres(p, p.afan!.que.quiere);
  String conNombres(Persona p, String t) => t.replaceAll('%c', persona(p.afan!.con)?.nombre ?? 'alguien').replaceAll('%d', persona(p.afan!.y)?.nombre ?? 'alguien');

  /// Lo sabes si te lo cuenta, si se le nota, o si tienes quien escuche por ti.
  bool sabesAfan(Persona p) => p.afan != null && (p.carino >= 12 || ley(Ley.informantes) == 1 || p.afan!.hablado || p.afan!.va > .7);

  bool _tardeLibre(Persona p, double h) => p.afan != null && h >= 18 && h < 20 && !p.enferma && !ventisca && pensando;

  /// Dónde se pone para lo suyo.
  Punto _lugarAfan(Persona p) {
    final x = p.afan!, q = persona(x.con), t = (dia * 7 + p.id * 3) % 10 / 10;
    Punto junto(Persona? q, double r) => q == null ? _alFuego(p) : Punto(q.sitio.x + (p.id.isEven ? r : -r), q.sitio.y + .3);
    return switch (x.que) {
      Afan.amar || Afan.ensenar => junto(q, .8),
      Afan.vengar => junto(q, 2.6),
      Afan.unir => junto(p.id.isEven ? q : persona(x.y), .8),
      Afan.mandar => Punto(plaza.x - 2 + t * 4, plaza.y + .6),
      Afan.dominar => Punto(despensa.x - 1.6 + t * 2, despensa.y + 2.4),
      Afan.proteger => _ronda(t + paso * .0045, radio, 1.4),
      Afan.escribir => Punto(24.6 + t, 29.2),
      Afan.irse => Punto(28.6 + t, muroB - 1.4),
      Afan.recordar => Punto(_tumbaNueva.x - .9 + t, _tumbaNueva.y + 1.3),
    };
  }

  /// De noche, a quien no tiene nada entre manos le puede nacer algo. Al principio de todo, solo se sobrevive.
  void _nacen() {
    if (!pensando || dia - inicio < 4 && ciclo == 1 || guerra) return;
    var van = gente.where((p) => p.afan != null).length;
    for (final p in [...adultos]..sort((a, b) => (a.id * 37 + dia * 11) % 97 - (b.id * 37 + dia * 11) % 97)) {
      if (van * 5 > gente.length * 2) return;
      if (p.afan != null || dia < p.descansa || p.preso > 0 || p.mordida >= 0 || !_pasa(.16)) continue;
      final l = [for (final (x, n) in _posibles(p)) if (n > .3) (x, n)];
      if (l.isEmpty) continue;
      // Casi siempre, lo que más le llama.
      l.sort((a, b) => b.$2.compareTo(a.$2));
      p.afan = l[_pasa(.75) ? 0 : min(1, l.length - 1)].$1;
      van++;
      _globo(p, p.afan!.que.icono, 3);
    }
  }

  /// Lo que se le puede ocurrir, y con cuántas ganas. Aquí está toda la psicología de los propósitos.
  Iterable<(Proposito, double)> _posibles(Persona p) sync* {
    Proposito a(Afan q, String por, {int con = -1, int y = -1}) => Proposito(q, dia, por, con: con, y: y);
    final trato = p.trato.entries.where((e) => persona(e.key) != null).toList();
    if (p.apoyo < 46) yield (a(Afan.mandar, 'Cree que lo haría mejor que tú'), p.carisma - .35 + (50 - p.apoyo) / 90 + _si(p.es(Rasgo.valiente), .15));
    if (trato.isNotEmpty) {
      final peor = trato.reduce((x, y) => x.value < y.value ? x : y), q = persona(peor.key)!;
      final culpa = p.recuerdos.where((r) => r.con == q.id && r.animo + r.apoyo < -4).lastOrNull;
      if (peor.value < -30) yield (a(Afan.vengar, culpa?.texto ?? 'Hace tiempo que no se soportan', con: q.id), -peor.value / 130 + _si(p.es(Rasgo.rencoroso), .3) - _si(p.es(Rasgo.miedoso) || p.es(Rasgo.alegre), .25));
      if (p.pareja < 0 && p.edad > 17) {
        final l = [for (final e in trato) if (persona(e.key) case final q? when q.pareja < 0 && q.edad > 17 && (q.edad - p.edad).abs() < 14 && !p.padres.contains(q.id) && !q.padres.contains(p.id) && !p.padres.any(q.padres.contains) && e.value > 22) q];
        if (l.isNotEmpty) yield (a(Afan.amar, 'Desde aquella noche junto al fuego', con: l.reduce((x, y) => p.con(x.id) > p.con(y.id) ? x : y).id), .55 + p.animo / 400);
      }
      final (g, h) = _renidos(p);
      if (g != null) yield (a(Afan.unir, 'Quiere a las dos personas y no soporta verlas así', con: g.id, y: h!.id), .4 + _si(p.es(Rasgo.generoso) || p.es(Rasgo.alegre), .3) + (p.igualdad - .5) * .3);
    }
    if (p.oficio != null && !p.mayor && p.sabe(p.oficio!) < 1.55) yield (a(Afan.dominar, p.oficio == p.prefiere ? 'Es lo que siempre quiso hacer' : 'Se cansó de que se le diera mal'), .28 + _si(p.oficio == p.prefiere, .22) + _si(p.es(Rasgo.trabajador), .25) - _si(p.es(Rasgo.vago), .4));
    final pena = p.recuerdos.where((r) => r.texto.startsWith('Perdió a') && r.animo < -9 && r.queda(dia, false) > .3).lastOrNull;
    if (pena != null && p.vida.every((v) => !v.$2.startsWith('Se despidió'))) yield (a(Afan.recordar, pena.texto), .75);
    if (pena != null || _hijos(p).any((x) => x.menor)) yield (a(Afan.proteger, pena?.texto ?? 'Tiene a quien cuidar'), .3 + _si(p.es(Rasgo.valiente), .35) + (p.orden - .5) * .5 + p.miedo / 260);
    if (p.edad > 15) yield (a(Afan.escribir, 'Se le ocurrió que alguien lo leerá'), .12 + _si(p.es(Rasgo.curioso), .45) + _si(p.oficio == Oficio.educador || p.oficio == Oficio.inventor, .2) - _si(hechosDe(Afan.escribir) > 2, .4));
    if (p.apoyo < 34 && p.pareja < 0 && _hijos(p).isEmpty && dia > 9) yield (a(Afan.irse, _peorMotivo(p)), (40 - p.apoyo) / 60 + (p.libertad - .4) * .7 + _si(p.es(Rasgo.rebelde), .15));
    if (p.oficio != null && p.sabe(p.oficio!) > 1.15 && (p.edad > 44 || p.es(Rasgo.generoso))) {
      final l = [for (final q in gente) if (q != p && q.edad > 9 && q.edad < p.edad - 8 && p.con(q.id) > 8 && q.sabe(p.oficio!) < p.sabe(p.oficio!) - .25) q];
      if (l.isNotEmpty) yield (a(Afan.ensenar, 'No quiere que se pierda lo que sabe', con: l.reduce((x, y) => p.con(x.id) + (x.oficio == p.oficio ? 40 : 0) > p.con(y.id) + (y.oficio == p.oficio ? 40 : 0) ? x : y).id), .42 + _si(p.mayor, .3) + _si(ley(Ley.ensenanza) == 1, .2) - _si(ley(Ley.ensenanza) == 2, .4));
    }
  }

  String _peorMotivo(Persona p) => razonesApoyo(p).where((r) => r.$2 < -3).firstOrNull?.$1 ?? 'Aquí no encuentra su sitio';
  int hechosDe(Afan q) => logros[q.name] ?? 0;

  /// Dos personas a las que alguien quiere y que no se hablan.
  (Persona?, Persona?) _renidos(Persona p) {
    final l = [for (final q in adultos) if (q != p && p.con(q.id) > 30) q];
    for (final x in l) {
      for (final y in l) {
        if (x.id < y.id && x.con(y.id) < -20) return (x, y);
      }
    }
    return (null, null);
  }

  /// A las ocho de la tarde se ve lo que ha dado de sí el rato libre. Con trece horas de jornada, nada.
  void _avanzan() {
    for (final p in [...adultos]) {
      final x = p.afan;
      if (x == null) continue;
      if (x.con >= 0 && persona(x.con) == null || x.y >= 0 && persona(x.y) == null || p.mordida >= 0) {
        p.afan = null;
        continue;
      }
      if (_seRinde(p, x)) continue;
      final n = (x.hoy ? 1.0 : .22) * switch (x.que) {
            Afan.mandar => .5 + p.carisma + (ley(Ley.reunion) == 1 ? -.35 : 0),
            Afan.amar => .6 + persona(x.con)!.con(p.id) / 80,
            Afan.unir => .6 + p.carisma * .7,
            Afan.irse => 1.0,
            Afan.vengar => vigilada(p) ? .25 : 1.0,
            _ => .75 + p.animo / 200,
          };
      x
        ..va += max(0, n) / x.que.dias
        ..hoy = false;
      // Mientras tanto, ya se nota.
      switch (x.que) {
        case Afan.dominar when p.oficio != null:
          p.mana[p.oficio!] = min(1.8, p.sabe(p.oficio!) + .014 * n);
        case Afan.proteger:
          for (final q in gente) {
            if (p.con(q.id) > 20) q.miedo = max(0, q.miedo - 1.5);
          }
          final t = _reparable;
          if (t != null) t.vida = min(1, t.vida + .05 * n);
        case Afan.mandar:
          for (final q in adultos) {
            if (q.apoyo < 55 && q.con(p.id) > 0 && _pasa(.3 * p.carisma)) _trato(q, p, 4);
          }
        case Afan.amar:
          _trato(p, persona(x.con)!, 3);
        default:
          break;
      }
      if (x.va >= 1) _logra(p, x);
    }
  }

  /// Hay motivos para dejarlo: que ya no haga falta, o que se le haya pasado.
  bool _seRinde(Persona p, Proposito x) {
    final deja = switch (x.que) {
      Afan.mandar => p.apoyo > 62,
      Afan.vengar => p.con(x.con) > -14,
      Afan.amar => persona(x.con)!.pareja >= 0 || p.pareja >= 0,
      Afan.unir => persona(x.con)!.con(x.y) > 0,
      Afan.irse => p.apoyo > 50 || p.pareja >= 0,
      Afan.dominar => p.oficio == null,
      _ => dia - x.desde > 30,
    };
    if (!deja) return false;
    p
      ..afan = null
      ..descansa = dia + 5;
    if (x.que == Afan.mandar && x.hablado) cuenta('${p.nombre} ya no quiere tu puesto. «Contigo vamos bien.»', gordo: true);
    if (x.que == Afan.irse) cuenta('${p.nombre} deshace la mochila. Se queda.', gordo: true);
    if (x.que == Afan.amar && p.pareja < 0) {
      recuerda(p, 'Llegó tarde: ${persona(x.con)!.nombre} ya tenía pareja', animo: -10, con: x.con);
      _globo(p, 'roto', 8);
    }
    return true;
  }

  void _logra(Persona p, Proposito x) {
    final q = persona(x.con), y = persona(x.y);
    p
      ..afan = null
      ..descansa = dia + 7;
    logros.update(x.que.name, (n) => n + 1, ifAbsent: () => 1);
    switch (x.que) {
      case Afan.mandar:
        marcas['aspira'] = p.id;
        p.carisma = min(1, p.carisma + .1);
        final l = [for (final z in adultos) if (z != p && z.con(p.id) > 12 && z.apoyo < 62) z];
        for (final z in l) {
          recuerda(z, 'Cree que ${p.nombre} mandaría mejor', apoyo: -6);
        }
        _alVivir(p, 'Se plantó delante de todo el mundo y dijo que quería mandar');
        cuenta('${p.nombre} se sube a un barril y lo dice en voz alta: quiere tu puesto. ${l.isEmpty ? 'Nadie aplaude.' : l.length == 1 ? 'Alguien aplaude.' : 'Aplauden ${l.length} personas.'}', gordo: true);
      case Afan.vengar:
        q!.salud = max(12, q.salud - 24);
        _globo(q, 'sangre', 6);
        _globo(p, 'rayo', 4);
        _trato(p, q, -15);
        recuerda(q, 'Salió con heridas: fue ${p.nombre}', animo: -9, con: p.id);
        recuerda(p, 'Se vengó de ${q.nombre}', animo: p.es(Rasgo.rencoroso) ? 5 : -5, con: q.id);
        cuenta('${p.nombre} esperó a ${q.nombre} detrás del almacén. Venía de lejos: ${_min(x.porque)}.', gordo: true);
        if (asuntos.isEmpty && marcas['pelea'] != dia + 4) {
          marcas['pelea'] = dia + 4;
          asuntos.add(_pelea(p, q, 'algo que viene de lejos'));
        }
      case Afan.amar:
        if (q!.con(p.id) + (z.nextDouble() - .4) * 30 > 22) {
          _empareja(p, q);
          _juntan(p, q);
          cuenta('${p.nombre} se lo dice por fin. ${q.nombre} también llevaba días esperando. Mañana por la tarde lo celebran.', gordo: true);
        } else {
          recuerda(p, 'Le dijo que no: ${q.nombre}', animo: -16, con: q.id);
          _globo(p, 'roto', 12);
          _trato(p, q, -10);
          cuenta('${p.nombre} se lo dice a ${q.nombre}. ${q.nombre} le da un abrazo y le dice que no.', gordo: true);
        }
      case Afan.dominar:
        p.mana[p.oficio!] = min(1.85, p.sabe(p.oficio!) + .14);
        recuerda(p, 'Domina su oficio', animo: 13);
        _globo(p, 'idea', 8);
        cuenta('Nadie en la aldea hace ${_min(p.oficio!.nombre)} como ${p.nombre}. Se lo ha ganado tarde a tarde.', gordo: true);
      case Afan.proteger:
        for (final t in muro) {
          t.vida = min(1, max(0, t.vida) + .2);
        }
        for (final z in gente) {
          z.miedo = max(0, z.miedo - 10);
        }
        recuerda(p, 'Defendió el muro cuando nadie se lo pidió', animo: 8);
        cuenta('${p.nombre} ha revisado el muro tronco a tronco. Esta noche se duerme mejor.', gordo: true);
      case Afan.escribir:
        saber += min(costeInvento, 60.0) * .6;
        recuerda(p, 'Escribió lo que sabe la aldea', animo: 12);
        for (final z in gente) {
          // Lo que sabe quien mejor lo hace, al alcance de quien trabaja en lo mismo.
          final o = z.oficio;
          if (o == null || !maneras.containsKey(o)) continue;
          final m = gente.where((w) => mejorManera(w, o) >= 0).fold<Persona?>(null, (a, w) => a == null || creencia(w, o, mejorManera(w, o)).media > creencia(a, o, mejorManera(a, o)).media ? w : a);
          if (m != null) creencia(z, o, mejorManera(m, o)).oye(creencia(m, o, mejorManera(m, o)), .5);
        }
        cuenta('${p.nombre} acaba su cuaderno: lo que sabe cada oficio, con dibujos. Pasa de mano en mano.', gordo: true);
      case Afan.irse:
        _seMarcha(p, x.porque);
      case Afan.ensenar:
        final o = p.oficio ?? p.prefiere!, k = maneras.containsKey(o) ? mejorManera(p, o) : -1;
        q!.mana[o] = min(1.5, max(q.sabe(o) + .15, q.sabe(o) + (p.sabe(o) - q.sabe(o)) * .55));
        if (k >= 0) {
          creencia(q, o, k)
            ..oye(creencia(p, o, k), .8)
            ..n = 3;
        }
        _trato(p, q, 20);
        recuerda(q, '${p.nombre} le enseñó un oficio', animo: 9, con: p.id);
        recuerda(p, 'Enseñó lo que sabe a ${q.nombre}', animo: 10, con: q.id);
        cuenta('${p.nombre} ya puede descansar: ${q.nombre} ha aprendido ${_min(o.nombre)}.', gordo: true);
      case Afan.unir:
        final bien = _pasa(.4 + p.carisma * .4 + (q!.animo + y!.animo) / 500);
        if (bien) {
          _trato(q, y, 60);
          for (final z in [q, y]) {
            recuerda(z, 'Hizo las paces gracias a ${p.nombre}', animo: 8, con: p.id);
          }
          recuerda(p, 'Consiguió que hicieran las paces', animo: 8);
        } else {
          _trato(p, q, -8);
          _trato(p, y, -8);
        }
        cuenta(bien ? '${q.nombre} y ${y.nombre} vuelven a hablarse. Ha sido cosa de ${p.nombre}.' : '${p.nombre} intenta que ${q.nombre} y ${y.nombre} hagan las paces. Acaban los tres sin hablarse.', gordo: true);
      case Afan.recordar:
        p.recuerdos.removeWhere((r) => r.texto.startsWith('Perdió a'));
        recuerda(p, 'Dejó marchar a quien perdió', animo: 9);
        _alVivir(p, 'Se despidió: ${_min(x.porque)}');
        cuenta('${p.nombre} deja una piedra blanca sobre la tumba y vuelve a casa. Esta noche ha cenado con el resto.', gordo: true);
    }
  }

  void _juntan(Persona a, Persona b) {
    recuerda(a, 'Empezó a vivir con ${b.nombre}', animo: 16, con: b.id);
    recuerda(b, 'Empezó a vivir con ${a.nombre}', animo: 16, con: a.id);
    _globo(a, 'amor', 8);
    _globo(b, 'amor', 8);
    marcas
      ..['boda'] = dia + 1
      ..['novios'] = a.id * 10000 + b.id;
  }

  void _seMarcha(Persona p, String por) {
    gente.remove(p);
    _rueda(Toma.marcha, '${p.nombre} se va de madrugada y deja una nota.', quien: [p]);
    for (final x in todos) {
      final t = x.con(p.id);
      if (t > 30) {
        recuerda(x, 'Se fue ${p.nombre}', animo: t > 60 ? -14 : -6, apoyo: -4, con: p.id);
        _globo(x, 'llanto', 6);
      }
      x.trato.remove(p.id);
    }
    cuenta('Al amanecer falta ${p.nombre}. Ha dejado la cama hecha y una nota: «${por[0].toUpperCase()}${por.substring(1)}».', gordo: true);
    _quedaAlguien();
  }

  // ---------------------------------------------------------------- Lo que puedes hacer tú

  /// Echarle una mano con lo suyo. Lo que cueste, se ve en el botón.
  String apoyaAfan(Persona p) {
    final x = p.afan!;
    x
      ..hablado = true
      ..va = min(.99, x.va + .35);
    _carino(p, x.que.turbio ? 6 : 13);
    recuerda(p, 'Le ayudaste con lo que más quería', apoyo: 6, animo: 5);
    return switch (x.que) {
      Afan.mandar => '«¿Me lo dices en serio?» Se ríe. Esa tarde os repartís el trabajo.',
      Afan.vengar => 'Te mira un rato largo. «No esperaba oír eso de ti.»',
      Afan.amar => 'Se pone color tomate. Mañana lo intentará.',
      Afan.irse => 'Le das pan para tres días. No sabe si darte las gracias o quedarse.',
      _ => 'Se le ilumina la cara. Esa tarde avanza por tres.',
    };
  }

  /// Pedirle que lo deje. Solo te hace caso quien te aprecia o se fía de tu palabra.
  (bool, String) frenaAfan(Persona p) {
    final x = p.afan!, si = p.carino / 100 + p.palabra.media * .6 + (z.nextDouble() - .5) * .3 > (x.que.turbio ? .5 : .75);
    x.hablado = true;
    if (si) {
      p
        ..afan = null
        ..descansa = dia + 8;
      if (x.que == Afan.vengar) p.trato[x.con] = max(p.con(x.con), -30);
      if (!x.que.turbio) recuerda(p, 'Dejó lo que quería porque se lo pediste', animo: -9, apoyo: -4);
      return (true, x.que == Afan.irse ? '«Me quedo. Pero cambia algo, ¿eh?»' : x.que.turbio ? 'Baja los hombros. «Está bien. Lo dejo.»' : '«Bueno. Era una tontería.» No lo era.');
    }
    _carino(p, -6);
    return (false, '«Eso no es asunto tuyo.»');
  }
}
