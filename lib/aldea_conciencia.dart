part of 'aldea_reglas.dart';

/// Memoria y conciencia: lo que alguien recuerda, lo que concluye de ello, y si sabe que le obligas.
///
/// 1. **Recordar.** A la cabeza viene lo reciente, lo que más pesó y lo que viene a cuento (`evoca`). Lo que se repite, o se
///    vuelve a hablar, tarda más en borrarse (`Recuerdo.queda`).
/// 2. **Concluir.** De noche cada cual junta sus recuerdos y saca una idea general (`Cree`). Esa idea cambia lo que siente y hace.
/// 3. **Darse cuenta.** `ataduras` es la lista de lo que hace sin querer, con su peso. De ahí sale `yugo`, y de `yugo`, su `Postura`.
///
/// Para añadir una conclusión: una línea en `Cree`. Para una atadura nueva: una línea en `ataduras`. Lo que cuenta como obligar
/// está en `_aLaFuerza`, por cómo empieza el recuerdo.
enum Cree {
  obliga('Aquí se hace lo que tú digas, quiera o no', _aLaFuerza, ['Le preguntaste', 'Le dejaste elegir', 'Le pediste perdón', 'Protestó y le hiciste caso']),
  cuentan('Aquí se cuenta con la gente', ['Le preguntaste', 'Le dejaste elegir', 'Le explicaste', 'Protestó y le hiciste caso', 'Le escuchaste', 'Le diste el trabajo', 'Cambiaste «'], _aLaFuerza),
  cuidan('Cuando algo va mal, estás ahí', ['Le diste', 'Le salvaste', 'Te quedaste cuando', 'Le abriste', 'Trabajaste a su lado', 'Cumpliste'], ['No cumpliste', 'Rompiste', 'Te buscó y no', 'Se fue a dormir sin cenar', 'Pasó la fiebre a solas']),
  castigan('Contigo, más vale no equivocarse', ['Le encerraste', 'Encerraste a', 'Mandaste matar', 'Echaste a', 'Le llamaste la atención', 'La guardia cargó', 'Un guardia le golpeó'], ['Le perdonaste', 'Le pillaste y no', 'Le dijiste que lo hacía bien', 'Perdonaste']),
  muerte('Este sitio se lleva a la gente', ['Perdió a', 'Salió con heridas', 'La guerra dentro'], ['Nació', 'Se casó', 'Defendió el muro', 'Le salvaste']),
  casa('Por este sitio merece la pena luchar', ['Nació', 'Empezó a vivir', 'Se casó', 'La boda de', 'La fiesta', 'Domina su oficio', 'Enseñó lo que sabe', 'Descubrió', 'Hizo las paces', 'Defendió el muro'], ['Se fue a dormir sin cenar', 'Perdió a']);

  const Cree(this.dice, this.pruebas, this.contra);
  final String dice;

  /// Cómo empiezan los recuerdos que llevan a pensarlo, y los que lo desmienten.
  final List<String> pruebas, contra;
}

/// Lo que se hace a alguien sin contar con lo que quiere.
const _aLaFuerza = ['Le impusiste', 'Le mandaste', 'Le obligaste', 'Le negaste', 'Le encerraste', 'La guardia cargó', 'Un guardia le golpeó'];

/// Cómo cumple. `rinde` es la parte de su trabajo que sale.
enum Postura {
  suya('Lo hace porque quiere', 1.04),
  cumple('Cumple sin pensarlo mucho', 1),
  desgana('Sabe que le obligas, y lo hace de mala gana', .88),
  finge('Hace como que obedece. Cuando no miras, para', .8),
  planta('No piensa obedecer más', .7);

  const Postura(this.nombre, this.rinde);
  final String nombre;
  final double rinde;
}

extension Conciencia on Aldea {
  static bool _es(Recuerdo r, List<String> l) => l.any(r.texto.startsWith);
  double _pesa(Persona p, Recuerdo r) => min(1.0, (r.apoyo.abs() + r.animo.abs()) / 15);
  double _queda(Persona p, Recuerdo r) => r.queda(dia, p.es(Rasgo.rencoroso));

  /// El recuerdo que le viene a la cabeza al hablar de algo. Acordarse lo refresca.
  Recuerdo? evoca(Persona p, {Cree? sobre, int con = -1, bool fuerza = false}) {
    Recuerdo? r;
    var n = 0.0;
    for (final x in p.recuerdos) {
      final cuento = sobre != null && _es(x, sobre.pruebas) || con >= 0 && x.con == con || fuerza && _es(x, _aLaFuerza);
      if (!cuento && (sobre != null || con >= 0 || fuerza)) continue;
      final v = _queda(p, x) + _pesa(p, x);
      if (v > n) {
        n = v;
        r = x;
      }
    }
    return r?..visto = dia;
  }

  // ---------------------------------------------------------------- Lo que concluye

  bool cree(Persona p, Cree c) => p.firmes.contains(c);

  /// Lo que piensa de este sitio y de ti, con el recuerdo que más le ha llevado a ello.
  List<(Cree, Recuerdo?)> conclusiones(Persona p) => [
        for (final c in Cree.values)
          if (cree(p, c)) (c, p.recuerdos.where((r) => _es(r, c.pruebas)).fold<Recuerdo?>(null, (m, r) => m == null || _queda(p, r) + _pesa(p, r) > _queda(p, m) + _pesa(p, m) ? r : m)),
      ];

  /// De noche se junta lo vivido y se saca algo en claro. Una vez no basta: hacen falta pruebas.
  void _reflexiona() {
    if (!conciencia) return;
    for (final p in adultos) {
      for (final c in Cree.values) {
        var n = 0.0;
        for (final r in p.recuerdos) {
          final v = _queda(p, r) * (.35 + .65 * _pesa(p, r)) * min(2, r.veces);
          if (_es(r, c.pruebas)) n += v;
          if (_es(r, c.contra)) n -= v * .8;
        }
        final antes = p.ideas[c] ?? 0, x = antes + (min(1, max(0, n / 1.9)) - antes) * .4;
        x < .02 ? p.ideas.remove(c) : p.ideas[c] = x;
        // Cuesta llegar a una conclusión, y cuesta más soltarla.
        if (x > .5 && p.firmes.add(c)) {
          _alVivir(p, 'Llegó a una conclusión: «${c.dice}»');
          _globo(p, 'idea', 5);
        } else if (x < .25 && p.firmes.remove(c)) {
          _alVivir(p, 'Dejó de pensar que «${_min(c.dice)}»');
        }
      }
      _notaElYugo(p);
    }
  }

  // ---------------------------------------------------------------- Lo que hace sin querer

  /// Todo lo que hace porque le obligas, y lo que lo alivia. De más a menos.
  List<(String, double)> ataduras(Persona p) {
    if (!conciencia || p.menor || esAjena(p)) return const [];
    final l = <(String, double)>[], libre = .55 + .9 * p.libertad;
    void pesa(String t, double n) {
      if (n >= 1) l.add((t, n * libre));
    }

    if (p.fijo && p.oficio != null && p.oficio != p.prefiere && p.acepta < dia) {
      pesa(p.acepta > 0 ? 'Aceptó un tiempo en ${_min(p.oficio!.nombre)}, y se ha hecho largo' : 'Le mandas a ${_min(p.oficio!.nombre)}, y quiere ${_min(p.prefiere!.nombre)}', p.acepta > 0 ? 24 : 44);
    }
    if (p.preso > 0) pesa('No le dejas salir', 40);
    for (final x in Ley.values) {
      if (!rige(x) || opcion(x).libertad >= 0) continue;
      final n = -_ley(p, x, ley(x));
      // Lo que se vota entre todo el mundo, o ya es costumbre, no se siente igual que una orden.
      if (n > .12) pesa('No quiere la norma «${x.nombre}: ${opcion(x).nombre.toLowerCase()}»', min(18, n * 22) * (gobierno == Gobierno.dictadura ? 1 : .55) * (1 - arraigo(x) / 220));
    }
    if (gobierno == Gobierno.dictadura) pesa('Nadie le pregunta nada', 9 * p.libertad);
    for (final r in p.recuerdos) {
      if (_es(r, _aLaFuerza)) pesa(r.texto, 13 * _queda(p, r) * (.4 + .6 * _pesa(p, r)) * min(1.6, .7 + .3 * r.veces));
    }
    // Ver cómo se lo hacen a quien quieres también cuenta.
    final suya = gente.where((q) => q != p && p.con(q.id) > 45 && q.yugo > 55).firstOrNull;
    if (suya != null) pesa('A ${suya.nombre} también le obligas', 7);
    if (cree(p, Cree.obliga)) pesa('Cree que aquí se hace lo que tú digas', 9);
    if (l.isEmpty) return l;
    if (p.es(Rasgo.rebelde)) l.add(('No soporta que le manden', 8));
    if (p.es(Rasgo.leal)) l.add(('Es leal', -8));
    if (cree(p, Cree.cuentan)) l.add(('Sabe que cuentas con la gente', -14));
    if (p.carino > 30) l.add(('Te aprecia', -p.carino * .16));
    return l..sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));
  }

  void _notaElYugo(Persona p) {
    final l = ataduras(p), meta = l.fold(0.0, (n, x) => n + x.$2).clamp(0.0, 100.0), antes = p.yugo;
    // Hay quien se da cuenta enseguida y quien tarda.
    p.yugo += (meta - antes) * (p.es(Rasgo.curioso) || p.es(Rasgo.rebelde) ? .42 : p.es(Rasgo.leal) || p.es(Rasgo.vago) ? .22 : .3);
    if (p.yugo < .5) p.yugo = 0;
    if (p.yugo < 45) {
      if (p.yugo < 30) p.sabe_ = -1;
      return;
    }
    if (p.sabe_ >= 0) return;
    p.sabe_ = dia;
    _alVivir(p, 'Se dio cuenta de que le obligas. ${l.first.$1}');
    _globo(p, 'cadena', 8);
    if (_toca('cadena', 2)) cuenta('${p.nombre} se ha dado cuenta de que no hace lo que quiere, sino lo que mandas.', gordo: true);
  }

  /// Lleva dos días sabiéndolo, como poco, antes de plantarse. Con miedo, nadie se planta: disimula.
  Postura postura(Persona p) => !conciencia || p.menor || p.oficio == null
      ? Postura.cumple
      : p.yugo >= 72 && p.miedo < 55 && p.sabe_ >= 0 && dia > p.sabe_ + 2
          ? Postura.planta
          : p.yugo >= 58
              ? Postura.finge
              : p.yugo >= 45
                  ? Postura.desgana
                  : p.yugo < 15 && (p.oficio == p.prefiere || p.acepta >= dia)
                      ? Postura.suya
                      : Postura.cumple;

  bool _miras(Persona p) => enPie && yo.sitio.a(p.sitio) < 6;

  /// Quien finge se para un rato de cada tres, si no andas cerca.
  bool _disimula(Persona p) => (paso ~/ 30 + p.id) % 3 == 0 && p.yugo >= 58 && !_miras(p) && postura(p).index >= Postura.finge.index;
  double _voluntad(Persona p) => _miras(p) && p.yugo >= 58 ? 1 : postura(p).rinde;

  /// Sabe que le obligas, pero no te lo va a decir.
  bool esconde(Persona p) => p.yugo >= 30 && (callan || p.miedo > 50 || cree(p, Cree.castigan) || p.carino < -25);

  // ---------------------------------------------------------------- Pedir en vez de mandar

  /// Si ese trabajo hace falta de verdad ahora mismo. Se nota, y convence más que cualquier frase.
  bool haceFalta(Oficio o) => switch (Sector.values.firstWhere((s) => oficiosDe(s).contains(o), orElse: () => Sector.saber)) {
        Sector.comida => comidaVista < gastoComida * 3.5,
        Sector.calor => maderaVista < gastoMadera * 3.5,
        Sector.obras => alRaso.isNotEmpty,
        Sector.defensa => diaInv % 7 > 3 || diaInv % 7 == 0 || cuantos(Oficio.guardia) < 3,
        Sector.cuidados => gente.where((p) => p.enferma).length > 1,
        Sector.saber => false,
      };

  double _dispuesta(Persona p, Oficio o) => .12 + p.carino / 90 + (p.palabra.media - .5) * .5 + p.orden * .3 - p.libertad * .15 + (haceFalta(o) ? .45 : 0) + (p.es(Rasgo.leal) ? .3 : 0) + (p.es(Rasgo.trabajador) ? .15 : 0) - (p.es(Rasgo.rebelde) ? .25 : 0) - (p.es(Rasgo.vago) ? .15 : 0) - p.yugo / 160 + (cree(p, Cree.cuentan) ? .15 : 0);
  bool diriaQueSi(Persona p, Oficio o) => o == p.prefiere || _dispuesta(p, o) > .4;
  bool puedeProponerle(Persona p) => (p.charlado['pide'] ?? 0) <= dia;

  /// Se lo pides. Puede decir que no, y no pasa nada. Devuelve si acepta y lo que contesta.
  (bool, String) proponle(Persona p, Oficio o) {
    p.charlado['pide'] = dia + 2;
    if (o == p.prefiere) {
      asigna(p, o);
      _alivia(p, 20);
      return (true, '«¿De verdad? Es justo lo que quería.»');
    }
    if (!diriaQueSi(p, o)) {
      recuerda(p, 'Le preguntaste antes de decidir', apoyo: 3, animo: 1);
      _alivia(p, 6);
      return (false, p.yugo > 40 ? '«Para una vez que me preguntas: no.»' : haceFalta(o) ? '«Sé que hace falta. Pero yo no valgo para eso.»' : '«Prefiero que no. ¿De verdad hace tanta falta?» Mira alrededor. No lo parece.');
    }
    asigna(p, o);
    p.acepta = dia + 10;
    recuerda(p, 'Le preguntaste antes de decidir', apoyo: 4, animo: 2);
    _alivia(p, 14);
    return (true, haceFalta(o) ? '«Si hace falta, voy. Gracias por preguntar.» Será por diez días.' : '«Venga, por ti. Pero no para siempre.» Será por diez días.');
  }

  /// Se lo mandas. Va siempre, y siempre se acuerda.
  String obliga(Persona p, Oficio o) {
    asigna(p, o);
    if (o == p.prefiere) return '«Eso quería yo.»';
    p.acepta = 0;
    recuerda(p, 'Le mandaste a ${_min(o.nombre)} sin preguntarle', apoyo: -4, animo: -3);
    if (conciencia) p.yugo = min(100, p.yugo + 9 * (.55 + .9 * p.libertad));
    _globo(p, 'cadena', 4);
    return p.miedo > 50 ? '«Lo que tú digas.» Baja la cabeza y va.' : '«¿Es una orden? Pues nada que hablar.» Va, pero no se le olvida.';
  }

  void _alivia(Persona p, double n) {
    p.yugo = max(0, p.yugo - n);
    if (p.yugo < 30) p.sabe_ = -1;
  }

  /// Vuelve a elegir por su cuenta.
  String dejaElegir(Persona p) {
    p.acepta = 0;
    if (p.fijo && p.prefiere != null) _coloca(p, p.prefiere!);
    p
      ..fijo = false
      ..recuerdos.removeWhere((r) => r.texto.startsWith('Le mandaste a '));
    _alivia(p, 40);
    recuerda(p, 'Le dejaste elegir', apoyo: 9, animo: 6);
    _globo(p, 'bien', 6);
    return '«¿Lo que yo quiera?» Tarda en creérselo. Luego deja la herramienta y se va casi corriendo.';
  }

  /// Contarle por qué hace falta. Solo convence si es verdad.
  String daMotivos(Persona p) {
    p.charlado['pide'] = dia + 2;
    final o = p.oficio, falta = o != null && haceFalta(o);
    if (falta && p.palabra.media + p.carino / 150 > .4) {
      p.acepta = dia + 10;
      _alivia(p, 30);
      recuerda(p, 'Le explicaste por qué hacía falta', apoyo: 6, animo: 2);
      return '«Vale. Eso sí lo entiendo.» Te pide una cosa: que sea por diez días y no más.';
    }
    _alivia(p, 4);
    return falta ? '«Eso dices tú.» No se fía de tu palabra. Todavía.' : '«Yo también sé mirar el almacén. Falta no hace.» Lo ha comprobado.';
  }

  /// Pedir perdón vale una vez. Sin cambiar nada, la segunda ya no.
  String _perdona(Persona p) {
    final ya = p.recuerdos.any((r) => r.texto.startsWith('Le pediste perdón') && dia - r.dia < 12);
    if (ya) return _da(p, -3, '«Eso ya me lo dijiste la otra vez.» Y todo sigue igual.');
    _alivia(p, 15);
    return _da(p, 6, 'No se lo esperaba. «Bueno. Es la primera vez que me lo dice alguien que manda.»', recuerdo: 'Le pediste perdón por obligarle', apoyo: 5);
  }

  String _impone(Persona p) {
    p.miedo = min(100, p.miedo + 14);
    recuerda(p, 'Le obligaste cuando dijo que no', apoyo: -12, animo: -6);
    if (conciencia) p.yugo = min(100, p.yugo + 10);
    for (final q in gente) {
      if (!q.menor && q != p && q.con(p.id) > 40) recuerda(q, 'Obligaste a ${p.nombre}', apoyo: -4, con: p.id);
    }
    return 'Aprieta los dientes y va. Mañana te dirá que sí a todo, y no será verdad.';
  }

  /// «¿Lo haces porque quieres?» Contesta la verdad quien no te teme.
  bool puedeSincerarse(Persona p) => conciencia && !p.menor && !esAjena(p) && p.oficio != null && (p.charlado['quiere'] ?? 0) <= dia;
  Charla leePreguntas(Persona p) {
    p.charlado['quiere'] = dia + 3;
    final t = temas.firstWhere((t) => t.clave == 'obligada'), manda = esconde(p), v = postura(p);
    if (p.yugo >= 30 && !manda) {
      _alivia(p, 3);
      return Charla(p, t, 'Se queda mirándote. No esperaba la pregunta.', t.dice(this, p)[voz(p)], t.responde(this, p));
    }
    final dice = manda
        ? '«Claro. Lo que tú digas.» Lo dice deprisa y sin mirarte a la cara.'
        : v == Postura.suya
            ? p.oficio == p.prefiere
                ? '«Nadie me lo ha mandado. Eso es lo bueno.»'
                : '«Me lo pediste y dije que sí. Así que sí.»'
            : '«Es lo que toca. Si un día no quiero, te lo diré.»';
    return Charla(p, t, manda ? 'Mira hacia la puerta antes de contestar.' : 'Se lo piensa un momento.', dice, [
      if (manda) Respuesta('«Puedes decirme la verdad»', () {
        p.miedo = max(0, p.miedo - 12);
        _alivia(p, 6);
        return _da(p, 5, 'Respira hondo. Hoy no te lo dice. Pero otro día, quizá.', recuerdo: 'Le escuchaste sin enfadarte', apoyo: 4);
      }, sub: 'Quien tiene miedo no contesta a la primera'),
      Respuesta('Darle las gracias', () => _da(p, manda ? 1 : 4, manda ? '«De nada», dice, y se va deprisa.' : 'Sonríe. «De nada. Alguien tiene que hacerlo.»', animo: manda ? 0 : 3)),
      Respuesta('«Si cambia, dímelo»', () => _da(p, 3, manda ? 'Asiente. No te lo va a decir.' : '«Hecho.»')),
    ]);
  }

  // ---------------------------------------------------------------- Plantarse

  Asunto? _planton() {
    if (!conciencia || dia < (marcas['planton'] ?? 0)) return null;
    final l = [for (final p in adultos) if (p.preso == 0 && !p.enferma && !p.rebelde && postura(p) == Postura.planta) p];
    if (l.isEmpty) return null;
    final p = l.reduce((a, b) => a.yugo > b.yugo ? a : b), que = ataduras(p).first.$1, r = evoca(p, fuerza: true);
    marcas['planton'] = dia + 5;
    return Asunto('planton', '${p.nombre} dice que no', 'Ha dejado la herramienta en el suelo, a tus pies. «No soy una pieza de tu tablero.» $que.${r == null || r.texto == que ? '' : ' Y no olvida lo del día ${cuando(r.dia)}: ${_min(r.texto)}.'} Quien está cerca ha dejado de trabajar para ver qué haces.', [
      ('Que decida', p.fijo ? 'Vuelve al trabajo que quiere. Y todo el mundo lo ve' : 'Le escuchas y le das la razón'),
      ('Explicarle por qué', p.oficio != null && haceFalta(p.oficio!) ? 'Ahora hace falta de verdad. Puede entenderlo' : 'Ahora no hace tanta falta, y lo sabe'),
      ('Obligarle', 'Irá. Con miedo, y sin olvidarlo'),
    ], quien: p.id);
  }

  String _respondePlanton(int i, Persona p) {
    if (i == 0) {
      _opinan((x) => x != p && x.libertad > .45, 'Le dejaste elegir a ${p.nombre}', 4);
      _opinan((x) => x != p && x.orden > .75, 'Cediste con ${p.nombre} delante de todo el mundo', -3);
      return dejaElegir(p);
    }
    if (i == 1) return daMotivos(p);
    return _impone(p);
  }
}
