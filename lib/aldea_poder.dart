part of 'aldea_reglas.dart';

/// Gente que piensa parecido y se ha organizado sin pedirte permiso.
class Faccion {
  Faccion(this.bando, this.lider, this.dia, {this.secreta = false, this.trato = 0});
  final Bando bando;
  final int dia;
  int lider;

  /// Lo que piensan de ti, de -100 a 100.
  double trato;

  /// Se reúnen a escondidas. Solo lo sabes con informantes, o si la prohibiste tú.
  bool secreta, prohibida = false, consejera = false;

  /// Lo que les prometiste (ley por diez, más opción) y hasta qué día. Sin promesa, -1.
  int promesa = -1, plazo = 0;
  Map<String, dynamic> aJson() => {'b': bando.name, 'l': lider, 'd': dia, 't': trato, 's': secreta, 'x': prohibida, 'c': consejera, 'p': promesa, 'z': plazo};
  static Faccion de(Map<String, dynamic> j) => Faccion(Bando.values.byName(j['b'] as String), j['l'] as int, j['d'] as int, secreta: j['s'] as bool, trato: (j['t'] as num).toDouble())
    ..prohibida = j['x'] as bool
    ..consejera = j['c'] as bool
    ..promesa = j['p'] as int
    ..plazo = j['z'] as int;
}

/// El plan del comunismo: cuánto hay que producir, de qué y para cuándo.
class Plan {
  Plan(this.que, this.meta, this.hasta, this.ambicioso, [this.hecho = 0]);
  final String que;
  final double meta;
  final int hasta;
  final bool ambicioso;
  double hecho;
  List<Object> aJson() => [que, meta, hasta, ambicioso, hecho];
  static Plan de(List<dynamic> j) => Plan(j[0] as String, (j[1] as num).toDouble(), j[2] as int, j[3] as bool, (j[4] as num).toDouble());
}

/// Quién manda además de ti: facciones, consejo de oficios y plan.
extension Poder on Aldea {
  // ---------------------------------------------------------------- Facciones

  Faccion? faccion(Bando? b) => b == null ? null : facciones.where((f) => f.bando == b).firstOrNull;
  /// Quién habla por la facción. Si quien lideraba falta, quien más carisma tenga.
  Persona? jefe(Faccion f) {
    final l = miembros(f.bando);
    return l.where((p) => p.id == f.lider).firstOrNull ?? (l.isEmpty ? null : l.reduce((a, b) => a.carisma > b.carisma ? a : b));
  }

  List<Persona> miembros(Bando b) => [for (final p in gente) if (p.bando == b) p];

  /// Las que conoce quien gobierna.
  List<Faccion> get conocidas => [for (final f in facciones) if (!f.secreta || f.prohibida || ley(Ley.informantes) == 1) f];
  bool aconseja(Bando b) => facciones.any((f) => f.bando == b && f.consejera);

  /// Cuánto tira una facción de alguien, de 0 a 1 más o menos.
  double afinidad(Persona p, Bando b) => switch (b) {
        Bando.libres => p.libertad,
        Bando.iguales => p.igualdad,
        Bando.firmes => p.orden + p.miedo / 400,
        Bando.callados => p.miedo / 110 + (p.recuerdos.any((r) => r.texto.startsWith('Perdió a') && r.queda(dia, false) > .3) ? .35 : 0),
      } +
      (55 - p.apoyo).clamp(-30, 30) / 250;
  double _gustaBando(Bando b, Opcion o) => b.libertad * o.libertad + b.igualdad * o.igualdad + b.orden * o.orden;

  /// Lo que más desea cambiar una facción, si hay algo.
  (Ley, int)? desea(Bando b) {
    (Ley, int)? mejor;
    var n = .3;
    for (final l in Ley.values) {
      if (!rige(l) || fija(l) || l == Ley.informantes) continue;
      for (var i = 0; i < l.opciones.length; i++) {
        final d = _gustaBando(b, l.opciones[i]) - _gustaBando(b, opcion(l));
        if (d > n) {
          n = d;
          mejor = (l, i);
        }
      }
    }
    return mejor;
  }

  /// Hacia dónde va su opinión de ti con las leyes de ahora.
  double _destino(Faccion f) {
    var n = _gustaBando(f.bando, gobierno.o) * 25;
    for (final l in Ley.values) {
      if (!rige(l)) continue;
      final g = [for (final o in l.opciones) _gustaBando(f.bando, o)];
      n += (_gustaBando(f.bando, opcion(l)) - g.reduce((a, b) => a + b) / g.length) * 22;
    }
    return (n - 12 - exigencia + (f.consejera ? 22 : 0) - (f.prohibida ? 45 : 0)).clamp(-90, 80);
  }

  void _mueve(Faccion? f, double n) => f?.trato = (f.trato + n).clamp(-100, 100);
  void _dicen(Bando b, String t, double apoyo) => _opinan((p) => p.bando == b, t, apoyo);

  /// En la velada se convence a los amigos, y los contrarios se miran mal.
  void _convence(Persona a, Persona b) {
    if (a.bando == null) return;
    if (b.bando == null) {
      if (a.con(b.id) > 0 && afinidad(b, a.bando!) > .5 && _pasa((.2 + .35 * a.carisma) * (ley(Ley.reunion) == 1 ? .4 : 1))) b.bando = a.bando;
    } else if (b.bando == a.bando) {
      _trato(a, b, 3);
    } else if (a.bando!.contrario == b.bando || b.bando!.contrario == a.bando) {
      _trato(a, b, -6);
    }
  }

  /// Cada mañana: nacen, crecen, se rompen, piden, regalan o golpean.
  void _facciones() {
    for (final f in [...facciones]) {
      for (final p in miembros(f.bando)) {
        if (p.id != f.lider && afinidad(p, f.bando) < .4) p.bando = null;
      }
      final l = miembros(f.bando);
      if (l.length < 2) {
        for (final p in l) {
          p.bando = null;
        }
        facciones.remove(f);
        if (!f.secreta) cuenta('${f.bando.nombre} se deshace.');
        continue;
      }
      if (!l.any((p) => p.id == f.lider)) {
        final p = l.reduce((a, b) => a.carisma > b.carisma ? a : b);
        f.lider = p.id;
        if (!f.secreta) cuenta('${p.nombre} encabeza ahora ${f.bando.nombre}.');
      }
      if (!f.prohibida) f.secreta = f.secreta && ley(Ley.reunion) == 1;
      _mueve(f, (_destino(f) - f.trato) * .12);
    }
    for (final b in Bando.values) {
      if (dia < 3 || faccion(b) != null || dia < (marcas['nace'] ?? 0)) continue;
      final l = [for (final p in adultos) if (p.bando == null && p.preso == 0 && afinidad(p, b) > .58) p];
      if (l.length < 3 || !_pasa(.4)) continue;
      final p = l.reduce((x, y) => x.carisma * afinidad(x, b) > y.carisma * afinidad(y, b) ? x : y);
      l
        ..remove(p)
        ..sort((x, y) => y.con(p.id).compareTo(x.con(p.id)));
      for (final q in [p, ...l.take(2)]) {
        q.bando = b;
      }
      final f = Faccion(b, p.id, dia, secreta: ley(Ley.reunion) == 1);
      f.trato = _destino(f) * .5;
      facciones.add(f);
      marcas['nace'] = dia + 3;
      if (!f.secreta) cuenta('${p.nombre} y otras dos personas se organizan. Se llaman ${b.nombre}.', gordo: true);
      break;
    }
    for (final f in facciones) {
      if (f.promesa < 0) continue;
      if (ley(Ley.values[f.promesa ~/ 10]) == f.promesa % 10) {
        f.promesa = -1;
        _mueve(f, 20);
        _dicen(f.bando, 'Cumpliste lo que prometiste', 9);
        cuenta('Cumples tu promesa con ${f.bando.nombre}.', gordo: true);
      } else if (dia > f.plazo) {
        f.promesa = -1;
        _mueve(f, -32);
        _dicen(f.bando, 'Rompiste tu promesa', -13);
        cuenta('Se acaba el plazo y no has cumplido con ${f.bando.nombre}.', gordo: true);
      }
    }
    if (asuntos.isNotEmpty || facciones.isEmpty || dia < (marcas['faccion'] ?? 0)) return;
    final f = _uno(facciones), l = miembros(f.bando), c = faccion(f.bando.contrario), p = jefe(f)!;
    if (l.length < 3 || p.preso > 0) return;
    marcas['faccion'] = dia + 2;
    if (c != null && _pasa(.3) && miembros(c.bando).length > 2 && jefe(c)?.preso == 0) {
      final q = jefe(c)!;
      asuntos.add(Asunto('choque', '${f.bando.nombre} contra ${c.bando.nombre}', 'La gente de ${p.nombre} y la de ${q.nombre} se han encontrado junto al fuego. Empezó con insultos y ya hay palos.', [
        ('Ponerte en medio', 'Puede calmarlos o salir mal. Cuenta cuánto te respetan'),
        ('Dar la razón a ${f.bando.nombre}', '${c.bando.nombre} no lo olvidará'),
        ('Dar la razón a ${c.bando.nombre}', '${f.bando.nombre} no lo olvidará'),
        ('Que los separe la guardia', 'Se acaba rápido. Se enfadan los dos'),
      ], quien: p.id, otro: q.id));
    } else if (f.trato < -30) {
      f.secreta && _pasa(.7) || _pasa(.25) ? _sabotea(f) : asuntos.add(_huelga(f, p, l.length));
    } else if (f.trato > 32 && dia >= (marcas['regalo_${f.bando.name}'] ?? 0)) {
      marcas['regalo_${f.bando.name}'] = dia + 7;
      _regala(f);
    } else if (f.promesa < 0 && !f.secreta) {
      final x = _exige(f, p, l.length);
      if (x != null) asuntos.add(x);
    }
  }

  Asunto? _exige(Faccion f, Persona p, int n) {
    if (f.bando == Bando.callados) {
      return Asunto('exige', '${f.bando.nombre} pide una ofrenda', '${p.nombre} dice que los muertos son un castigo y que hay que dejarles comida al otro lado del muro. Le siguen $n personas, casi todas con miedo o de luto.', [
        ('Dejar la ofrenda', 'Cuesta ${gastoComida.round()} raciones. Calma a quien tiene miedo y enfada al resto'),
        ('Escuchar y no hacer nada', 'Se irán como han venido'),
        ('Reírte en su cara', 'Al resto le hará gracia'),
      ], quien: p.id, dato: -3);
    }
    final d = desea(f.bando);
    if (d == null) return null;
    final (l, i) = d;
    final que = '«${l.nombre.toLowerCase()}: ${l.opciones[i].nombre.toLowerCase()}»';
    return Asunto('exige', '${f.bando.nombre} pide un cambio', '${p.nombre} viene con $n personas detrás. ${f.bando.texto}. Quieren $que.', [
      ('Aceptar', gobierno == Gobierno.dictadura ? 'Lo ordenas ahora' : 'Se vota ahora. Estarían a favor ${aFavor(l, i).length} de $votan'),
      ('Prometerlo', 'Tienes cinco días para cumplir. Romper una promesa sale caro'),
      ('Negarte', 'Se irán con las manos vacías, y más unidos'),
    ], quien: p.id, dato: l.index * 10 + i);
  }

  Asunto _huelga(Faccion f, Persona p, int n) {
    final d = f.bando == Bando.callados ? null : desea(f.bando);
    return Asunto('huelga', '${f.bando.nombre} deja de trabajar', '$n personas han soltado las herramientas, con ${p.nombre} al frente. ${d == null ? 'Dicen que contigo no trabajan.' : 'No se moverán sin «${d.$1.nombre.toLowerCase()}: ${d.$1.opciones[d.$2].nombre.toLowerCase()}».'}', [
      d == null ? ('Darles una ración extra', 'Cuesta ${(n * 1.5).ceil()} raciones') : ('Ceder', 'Cambia la ley, sin votación. Otras facciones tomarán nota'),
      ('Aguantar', 'Tres días sin sus manos'),
      ('Obligarles a trabajar', 'Hoy trabajan. Te odiarán más'),
    ], quien: p.id, dato: d == null ? -1 : d.$1.index * 10 + d.$2);
  }

  void _sabotea(Faccion f) {
    final l = [for (final c in casas) if (c.hecha && c.que.obra > 0) c];
    if (l.isNotEmpty && _pasa(.5)) {
      final c = _uno(l);
      c.falta = c.que.obra * .5;
      cuenta('Arde de madrugada: ${c.que.nombre.toLowerCase()}. ${f.secreta ? 'Nadie ha visto nada.' : 'Todo el mundo mira a ${f.bando.nombre}.'}', gordo: true);
    } else {
      final n = comida * .2;
      comida -= n;
      cuenta('Desaparecen ${n.round()} raciones del almacén. ${f.secreta ? 'Nadie ha visto nada.' : 'Alguien ha pintado el nombre de ${f.bando.nombre}.'}', gordo: true);
    }
  }

  void _regala(Faccion f) {
    switch (f.bando) {
      case Bando.libres:
        saber += min(costeInvento, 50.0) * .5;
        cuenta('${f.bando.nombre} monta charlas por la noche. Salen ideas para investigar.', gordo: true);
      case Bando.iguales:
        final n = gastoComida * .8;
        comida += n;
        cuenta('${f.bando.nombre} sale a buscar comida para todo el mundo: ${n.round()} raciones.', gordo: true);
      case Bando.firmes:
        for (final t in muro) {
          t.vida = min(1, max(0, t.vida) + .3);
        }
        cuenta('${f.bando.nombre} repara el muro sin que nadie se lo pida.', gordo: true);
      case Bando.callados:
        for (final p in gente) {
          p.miedo = max(0, p.miedo - 14);
        }
        cuenta('${f.bando.nombre} reza por los muertos. La gente duerme mejor.', gordo: true);
    }
  }

  bool puedeHablar(Faccion f) => dia >= (marcas['habla_${f.bando.name}'] ?? 0);
  void habla(Faccion f) {
    final p = jefe(f);
    if (p == null || !puedeHablar(f)) return;
    marcas['habla_${f.bando.name}'] = dia + 5;
    _mueve(f, 9);
    recuerda(p, 'Fuiste a hablar y escuchaste', apoyo: 8);
    cuenta('Te sientas a hablar con ${p.nombre}, de ${f.bando.nombre}.');
  }

  bool get puedeNombrar => dia >= (marcas['consejera'] ?? 0);

  /// Solo hay un asiento a tu lado. Quien lo pierde se lo toma mal.
  void nombra(Faccion f) {
    if (!puedeNombrar || f.consejera) return;
    marcas['consejera'] = dia + 6;
    for (final x in facciones) {
      if (x.consejera) {
        x.consejera = false;
        _mueve(x, -25);
        _dicen(x.bando, 'Echaste a ${x.bando.nombre} de tu lado', -8);
      }
    }
    f
      ..consejera = true
      ..prohibida = false
      ..secreta = false;
    _mueve(f, 22);
    _dicen(f.bando, 'Diste un asiento a ${f.bando.nombre}', 9);
    final c = faccion(f.bando.contrario);
    _mueve(c, -16);
    if (c != null) _dicen(c.bando, 'Gobiernas con ${f.bando.nombre}', -8);
    cuenta('${jefe(f)?.nombre ?? 'Alguien'}, de ${f.bando.nombre}, se sienta a tu lado.', gordo: true);
  }

  void prohibe(Faccion f) {
    if (f.prohibida) return;
    f
      ..prohibida = true
      ..secreta = true
      ..consejera = false
      ..promesa = -1;
    _mueve(f, -40);
    _dicen(f.bando, 'Prohibiste ${f.bando.nombre}', -12);
    _opinan((p) => p.bando != f.bando && p.libertad > .5, 'Prohibiste ${f.bando.nombre}', -6);
    for (final p in miembros(f.bando)) {
      p.miedo = min(100, p.miedo + 14);
    }
    cuenta('Prohíbes ${f.bando.nombre}. Desde hoy se reúnen a escondidas.', gordo: true);
  }

  // ---------------------------------------------------------------- Comunismo: consejo, congreso y plan

  /// Una persona por oficio: la que más tira de sus compañeros.
  List<Persona> get delegados => [
        for (final o in Oficio.values)
          if ([for (final p in adultos) if (p.oficio == o && p.preso == 0) p] case final l when l.isNotEmpty) l.reduce((a, b) => a.carisma >= b.carisma ? a : b),
      ];

  /// Quién vota las leyes.
  List<Persona> get electores => gobierno == Gobierno.comunismo ? delegados : [for (final p in adultos) if (p.preso == 0) p];

  void _congreso() {
    marcas['eleccion'] = dia + cadaEleccion;
    final l = delegados, contra = [for (final p in l) if (!_respalda(p)) p], gana = contra.length * 2 <= l.length;
    asuntos.add(Asunto('congreso', gana ? 'El congreso te respalda' : 'El congreso te retira la confianza', 'Han hablado los ${l.length} oficios. ${l.length - contra.length} a favor y ${contra.length} en contra.', gana
        ? const [('Dar las gracias', 'Doce días más')]
        : [('Dejar el cargo', 'Se acaba tu mandato'), ('Hacer una purga', 'Encierras a quienes han votado en contra (${contra.length}) y sigues. El miedo sube mucho')], quien: contra.firstOrNull?.id ?? -1, dato: gana ? 1 : 0));
  }

  bool _respalda(Persona p) => p.apoyo + p.miedo * .2 + (faccion(p.bando)?.trato ?? 0) * .12 >= 50;

  void _plan() {
    final p = plan;
    if (p == null) {
      if (asuntos.isNotEmpty || dia < (marcas['plan'] ?? 0)) return;
      final c = max(gastoComida * 1.1, media['comida'] ?? 0) * diasPlan, m = max(gastoMadera * 1.2, media['madera'] ?? 0) * diasPlan;
      asuntos.add(Asunto('plan', 'Toca hacer el plan', 'El consejo espera un plan para los próximos $diasPlan días. Con un plan se trabaja más. Si no se cumple, habrá que explicarlo.', [
        ('Comida, lo que se pueda', 'Meta: ${c.round()} raciones'),
        ('Comida, a lo grande', 'Meta: ${(c * 1.3).round()} raciones. Se trabaja más y se vive peor'),
        ('Madera, a lo grande', 'Meta: ${(m * 1.3).round()} de madera. Se trabaja más y se vive peor'),
        ('Esta vez, sin plan', 'A quien cree en el comunismo no le gustará'),
      ]));
      return;
    }
    if (dia < p.hasta || asuntos.isNotEmpty) return;
    plan = null;
    marcas['plan'] = dia + 1;
    final falta = p.meta - p.hecho, miedo = adultos.isEmpty ? 0 : adultos.fold(0.0, (n, x) => n + x.miedo) / adultos.length;
    if (falta <= 0) {
      for (final x in adultos) {
        recuerda(x, 'Cumplisteis el plan', apoyo: 5 + 5 * x.igualdad, animo: 6);
      }
      cuenta('¡Plan cumplido! ${p.hecho.round()} de ${p.meta.round()}.', gordo: true);
    } else if (_pasa(.15 + miedo / 60 + (p.ambicioso ? .25 : 0))) {
      // Nadie se atreve a dar la mala noticia: lo que falta se apunta como si estuviera.
      mentira.update(p.que, (x) => x + falta, ifAbsent: () => falta);
      for (final x in adultos) {
        recuerda(x, 'Dicen que se cumplió el plan', apoyo: 3);
      }
      cuenta('¡Plan cumplido! ${p.meta.round()} de ${p.meta.round()}.', gordo: true);
    } else {
      asuntos.add(Asunto('plan_fallo', 'El plan no se ha cumplido', 'Se han conseguido ${p.hecho.round()} de ${p.meta.round()}. En el consejo se miran los zapatos. Al menos, te lo han dicho.', const [
        ('Decir la verdad', 'Decepciona un poco. Y la gente aprende que se puede hablar'),
        ('Buscar culpables', 'Encierras a alguien del consejo. La próxima vez nadie te dará una mala noticia'),
        ('Pedir más horas', 'La jornada pasa a trece horas'),
      ]));
    }
  }

  bool get puedeContar => dia >= (marcas['recuento'] ?? 0);

  /// Abrir el almacén y contar de verdad. A los encargados no les gusta que no te fíes.
  String cuentaDeVerdad() {
    if (!puedeContar) return '';
    marcas['recuento'] = dia + 4;
    final c = (mentira['comida'] ?? 0).round(), m = (mentira['madera'] ?? 0).round();
    mentira.clear();
    for (final p in delegados) {
      recuerda(p, 'No te fiaste de sus cuentas', apoyo: -4);
    }
    final t = c + m == 0 ? 'El recuento cuadra. Está todo lo que decían.' : 'El recuento no cuadra. ${[if (c > 0) 'Faltan $c raciones', if (m > 0) 'Faltan $m de madera'].join('. ')}. Nadie se atrevió a decírtelo.';
    cuenta(t, gordo: c + m > 0);
    return t;
  }

  // ---------------------------------------------------------------- Respuestas

  String _respondePoder(Asunto a, int i, Persona? p, Persona? q) {
    final f = faccion(p?.bando), g = faccion(q?.bando);
    switch (a.tipo) {
      case 'exige' when f != null && a.dato == -3:
        if (i == 0) {
          comida = max(0, comida - gastoComida);
          _mueve(f, 24);
          for (final x in gente) {
            x.miedo = max(0, x.miedo - (x.bando == f.bando ? 25 : 6));
          }
          _opinan((x) => x.bando != f.bando && x.miedo < 45, 'Tiraste comida a los muertos', -6);
          return 'Dejan la comida en la nieve. Por la mañana ya no está.';
        }
        _mueve(f, i == 1 ? -8 : -28);
        if (i == 2) {
          _dicen(f.bando, 'Te reíste de su dolor', -14);
          _opinan((x) => x.bando != f.bando && x.miedo < 30, 'Paraste los pies a ${f.bando.nombre}', 3);
        }
        return i == 1 ? '${p!.nombre} asiente y se va.' : 'Se van en silencio, como siempre.';
      case 'exige' when f != null:
        final l = Ley.values[a.dato ~/ 10], o = a.dato % 10;
        if (i == 0) {
          propone(l, o);
          final si = ley(l) == o;
          _mueve(f, si ? 22 : 5);
          _dicen(f.bando, si ? 'Hiciste caso a ${f.bando.nombre}' : 'Al menos llevaste a votación lo que pedían', si ? 8 : 3);
          if (si) _mueve(faccion(f.bando.contrario), -12);
          return cronica.last.$2;
        }
        if (i == 1) {
          f
            ..promesa = a.dato
            ..plazo = dia + 5;
          _mueve(f, 10);
          return 'Das tu palabra a ${f.bando.nombre}. Tienes hasta el día ${f.plazo}.';
        }
        _mueve(f, -14);
        _dicen(f.bando, 'Dijiste que no a ${f.bando.nombre}', -5);
        _mueve(faccion(f.bando.contrario), 6);
        return '';
      case 'huelga' when f != null:
        final l = miembros(f.bando);
        if (i == 0) {
          if (a.dato < 0) {
            comida = max(0, comida - (l.length * 1.5).ceil());
          } else {
            leyes[Ley.values[a.dato ~/ 10]] = a.dato % 10;
          }
          _mueve(f, 30);
          for (final x in facciones) {
            if (x != f) _mueve(x, -9);
          }
          _dicen(f.bando, 'La huelga sirvió', 10);
          return 'Se levantan de la nieve y vuelven al trabajo.';
        }
        if (i == 1) {
          for (final x in l) {
            x
              ..huelga = dia + 3
              ..destino = null;
          }
          _mueve(f, 8);
          return 'Nadie se mueve de la plaza.';
        }
        _mueve(f, -20);
        for (final x in l) {
          x.miedo = min(100, x.miedo + 16);
          if (_pasa(.12 * cuantos(Oficio.guardia))) x.salud = max(10, x.salud - 18);
        }
        _dicen(f.bando, 'Le obligaste a trabajar a golpes', -14);
        _opinan((x) => x.bando != f.bando && x.libertad > .5, 'Rompiste una huelga a golpes', -8);
        return 'Vuelven al trabajo mirando al suelo.';
      case 'choque' when f != null && g != null:
        var heridos = 2;
        String r;
        if (i == 0) {
          final bien = _pasa(.25 + apoyoReal / 130);
          if (bien) heridos = 0;
          _mueve(f, bien ? 8 : -5);
          _mueve(g, bien ? 8 : -5);
          r = bien ? 'Te escuchan los dos bandos. Se acaba en apretones de manos flojos.' : 'Te apartan de un empujón.';
        } else if (i == 3) {
          heridos = 0;
          _mueve(f, -9);
          _mueve(g, -9);
          for (final x in adultos) {
            x.miedo = min(100, x.miedo + 5);
          }
          r = 'La guardia los separa.';
        } else {
          final (s, n) = i == 1 ? (f, g) : (g, f);
          _mueve(s, 18);
          _mueve(n, -24);
          _dicen(n.bando, 'Te pusiste del lado de ${s.bando.nombre}', -10);
          _dicen(s.bando, 'Te pusiste de su lado', 7);
          r = 'Das la razón a ${s.bando.nombre}.';
        }
        for (final x in [...miembros(f.bando), ...miembros(g.bando)]..sort((x, y) => x.id % 5 - y.id % 5)) {
          if (heridos-- <= 0) break;
          x.salud = max(12, x.salud - 22);
          _globo(x, 'sangre', 5);
          recuerda(x, 'Salió con heridas de una pelea entre facciones', animo: -6);
        }
        return r;
      case 'congreso':
        if (a.dato == 1) {
          marcas['mandato'] = dia;
          return 'El congreso acaba entre aplausos.';
        }
        if (i == 0) {
          final_ = 'El congreso te retira la confianza el día $dia y dejas el cargo. El consejo se queda al mando de ${gente.length} personas vivas.';
          return final_!;
        }
        var n = 0;
        for (final x in delegados) {
          if (_respalda(x)) continue;
          _encierra(x);
          n++;
        }
        for (final x in adultos) {
          x.miedo = min(100, x.miedo + 26);
        }
        _opinan((x) => x.libertad > .35, 'Hiciste una purga', -15);
        return 'De madrugada desaparecen del consejo $n personas.';
      case 'plan':
        if (i == 3) {
          marcas['plan'] = dia + diasPlan;
          _opinan((x) => x.igualdad > .6, 'Os quedasteis sin plan', -5);
          return 'Esta vez no hay plan.';
        }
        final que = i == 2 ? 'madera' : 'comida', base = i == 2 ? max(gastoMadera * 1.2, media['madera'] ?? 0) : max(gastoComida * 1.1, media['comida'] ?? 0);
        plan = Plan(que, (base * diasPlan * (i == 0 ? 1 : 1.3)).roundToDouble(), dia + diasPlan, i > 0);
        return 'Plan aprobado: ${plan!.meta.round()} ${que == 'comida' ? 'raciones' : 'de madera'} antes del día ${plan!.hasta}.';
      case 'plan_fallo':
        if (i == 0) {
          for (final x in adultos) {
            recuerda(x, 'Reconociste que el plan falló', apoyo: x.igualdad > .6 ? -4 : 2);
            x.miedo = max(0, x.miedo - 6);
          }
          return 'Lo cuentas en la plaza. Hay silencio, y luego alguien pregunta qué hacemos mañana.';
        }
        if (i == 1) {
          final x = delegados.isEmpty ? null : delegados.reduce((x, y) => x.apoyo < y.apoyo ? x : y);
          if (x != null) _encierra(x);
          for (final y in adultos) {
            y.miedo = min(100, y.miedo + 14);
          }
          return x == null ? '' : '${x.nombre} carga con la culpa.';
        }
        _aprueba(Ley.jornada, 2, null);
        return 'Desde mañana, trece horas.';
    }
    return '';
  }
}
