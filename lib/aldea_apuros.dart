part of 'aldea_reglas.dart';

/// Lo que pasa sin que la aldea se pare.
///
/// Hay dos clases de `Pendiente`. Un asunto espera una respuesta; si no llega a tiempo, alguien decide por ti.
/// Un apuro pasa en un sitio del mapa y se arregla mandando a alguien. Añadir un apuro es añadir una entrada a `apuros`.

class Pendiente {
  Pendiente(this.id, this.clave, this.desde, this.hasta, {this.asunto, this.sitio, this.otro = -1, this.quien = -1, this.faena = 0, this.visto = false});
  final int id, desde, otro;
  int hasta;

  /// El tipo del asunto, o la clave en `apuros`.
  final String clave;
  final Asunto? asunto;
  final Punto? sitio;

  /// A quién se ha mandado, y cuánto lleva trabajando allí.
  int quien, faena;

  /// Ya hubo quien se pensó ir por su cuenta.
  bool visto;
  bool get espera => asunto != null || quien < 0;
  List<Object?> aJson() => [id, clave, desde, hasta, asunto?.aJson(), sitio?.x, sitio?.y, otro, quien, faena, visto];
  static Pendiente de(List<dynamic> j) => Pendiente(j[0] as int, j[1] as String, j[2] as int, j[3] as int,
      asunto: j[4] == null ? null : Asunto.de(j[4] as Map<String, dynamic>), sitio: j[5] == null ? null : Punto((j[5] as num).toDouble(), (j[6] as num).toDouble()), otro: j[7] as int, quien: j[8] as int, faena: j[9] as int, visto: j[10] as bool);
}

/// Un apuro: quién lo hace bien, a quién le cuesta y qué pasa en cada caso.
class Apuro {
  const Apuro(this.icono, this.titulo, this.texto, {required this.horas, required this.oficio, required this.anima, required this.frena, required this.donde, required this.bien, required this.mal, required this.nada, this.si, this.otro, this.dice});
  final String icono, titulo, texto;

  /// Lo que se puede tardar en mandar a alguien.
  final int horas;
  final Oficio oficio;
  final Rasgo anima, frena;

  /// Dónde es, o nada si ahora no puede pasar. La persona es la de `otro`, si la hay.
  final Punto? Function(Aldea a, Persona? q) donde;
  final String Function(Aldea a, Persona p, Persona? q) bien, mal;
  final String Function(Aldea a, Persona? q) nada;
  final bool Function(Aldea a)? si;

  /// A quién le pasa.
  final Persona? Function(Aldea a)? otro;

  /// El texto, cuando depende de a quién le pasa.
  final String Function(Aldea a, Persona? q)? dice;
}

final apuros = <String, Apuro>{
  'herida': _apuroHerida,
  'tejado': Apuro('i_obra', 'Cruje un tejado', 'La nieve pesa demasiado. Alguien tiene que subir a quitarla.',
      horas: 7, oficio: Oficio.constructor, anima: Rasgo.trabajador, frena: Rasgo.miedoso, si: (a) => !a.verde && a.diaInv > 4, //
      donde: (a, _) {
        final l = [for (final c in a.casas) if (c.hecha && const {Edificio.cabana, Edificio.almacen, Edificio.taller, Edificio.enfermeria, Edificio.escuela}.contains(c.que)) c];
        return l.isEmpty ? null : a._delante(a._uno(l));
      },
      bien: (a, p, _) => 'baja la nieve a paladas y el tejado aguanta.',
      mal: (a, p, _) {
        a._golpe(p, 20, 'Se cayó de un tejado');
        return 'resbala y baja con toda la nieve. El tejado aguanta. Su tobillo, no.';
      },
      nada: (a, _) => 'Se hunde parte de un tejado. Remendarlo cuesta ${a._pierde('madera', 9)} de madera.'),
  'redes': Apuro('i_comida', 'Se hunden las redes', 'El hielo se ha abierto junto a la orilla y tira de ellas.',
      horas: 5, oficio: Oficio.pescador, anima: Rasgo.valiente, frena: Rasgo.miedoso, si: (a) => !a.verde && a.cuantos(Oficio.pescador) > 0, donde: (a, _) => a.terreno.orilla, //
      bien: (a, p, _) {
        a.comida += 6;
        return 'saca las redes. Con peces.';
      },
      mal: (a, p, _) {
        a._golpe(p, 16, 'Cayó al agua helada');
        return 'acaba en el agua hasta la cintura. Las redes, en el fondo.';
      },
      nada: (a, _) => 'El lago se queda las redes, y con ellas ${a._pierde('comida', 5)} raciones.'),
  'chispa': Apuro('v_fuego', 'Huele a quemado', 'Ha saltado una chispa a la leña. Todavía es poco humo.',
      horas: 3, oficio: Oficio.lenador, anima: Rasgo.valiente, frena: Rasgo.vago, si: (a) => a.madera > 20, donde: (a, _) => a._junto(despensa), //
      bien: (a, p, _) => 'lo apaga a pisotones. Y luego baila un poco, por si acaso.',
      mal: (a, p, _) {
        a._golpe(p, 14, 'Se quemó las manos');
        return 'lo apaga, con las manos quemadas. Se pierden ${a._pierde('madera', 6)} de madera.';
      },
      nada: (a, _) => 'Arde un montón de leña. Se pierden ${a._pierde('madera', 16)} de madera.'),
  'ronda': Apuro('b_lobo', 'Algo ronda la despensa', 'Ha dejado pelo en la puerta. Sigue cerca: se le oye respirar.',
      horas: 6, oficio: Oficio.guardia, anima: Rasgo.valiente, frena: Rasgo.miedoso, si: (a) => a.comida > 15, donde: (a, _) => a._junto(despensa), //
      bien: (a, p, _) {
        a._todos('Echaron al lobo de la despensa', animo: 2);
        return 'le mira a los ojos y no parpadea. El lobo se va primero.';
      },
      mal: (a, p, _) {
        a._golpe(p, 22, 'Le mordió un lobo');
        return 'vuelve con un mordisco en el brazo. El lobo, con un jamón.';
      },
      nada: (a, _) => 'El lobo cena antes que nadie: faltan ${a._pierde('comida', 8)} raciones.'),
  'gotera': Apuro('v_barril', 'Gotea sobre la comida', 'Hay que mover todos los barriles antes de que se moje el grano.',
      horas: 8, oficio: Oficio.hogar, anima: Rasgo.trabajador, frena: Rasgo.vago, si: (a) => a.comida > 20, donde: (a, _) => a._junto(despensa), //
      bien: (a, p, _) => 'cambia de sitio veinte barriles. Los cuenta en voz alta para que conste.',
      mal: (a, p, _) => 'mueve los barriles… debajo de otra gotera. Se pierden ${a._pierde('comida', 4)} raciones.',
      nada: (a, _) => 'El grano se ha mojado. Se tiran ${a._pierde('comida', 6)} raciones.'),
  'tronco': Apuro('v_martillo', 'Baila un tronco del muro', 'Se mueve con el viento. Si empujan por ahí, cede.',
      horas: 9, oficio: Oficio.constructor, anima: Rasgo.trabajador, frena: Rasgo.vago, //
      donde: (a, _) => a._tramoFlojo?.sitio.hacia(centro, 1.6),
      bien: (a, p, _) {
        a._tramoFlojo?.vida = 1;
        return 'lo clava tan hondo que ese tronco ya no se mueve en la vida.';
      },
      mal: (a, p, _) {
        a._golpe(p, 12, 'Se machacó la mano');
        return 'se da en el pulgar. El tronco sigue bailando, pero menos.';
      },
      nada: (a, _) {
        if (a._tramoFlojo case final t?) t.vida = max(.05, t.vida - .4);
        return 'El tronco suelto se tumba de madrugada. Ahí el muro está débil.';
      }),
  'trineo': Apuro('trineo', 'Un trineo volcado', 'Asoma entre los árboles, cargado. No se ve a nadie.',
      horas: 8, oficio: Oficio.explorador, anima: Rasgo.curioso, frena: Rasgo.miedoso, donde: (a, _) => a._lindero(), //
      bien: (a, p, _) {
        a
          ..madera += 8
          ..comida += 6
          ..hierro += 2;
        return 'vuelve tirando del trineo: 8 de madera, 6 raciones y 2 de hierro.';
      },
      mal: (a, p, _) {
        a._golpe(p, 18, 'Le asaltaron en el bosque');
        return 'encuentra el trineo vacío, y a quien lo vació. Vuelve corriendo.';
      },
      nada: (a, _) => 'El trineo ya no está. Había huellas de botas alrededor.'),
  'luz': Apuro('v_farolillo', 'Una luz en el bosque', 'Se enciende y se apaga. Tres veces. Se para. Otras tres.',
      horas: 5, oficio: Oficio.explorador, anima: Rasgo.curioso, frena: Rasgo.miedoso, si: (a) => a.dia > 3, donde: (a, _) => a._lindero(), //
      bien: (a, p, _) {
        if (a.todos.length < maxGente - 6) {
          final x = a._nace(18.0 + a.z.nextInt(30), donde: p.sitio);
          x.apoyo = 65;
          a
            .._trato(x, p, 40)
            ..recuerda(x, '${p.nombre} vio tu luz y fue a buscarte', apoyo: 12, animo: 10, con: p.id);
          return 'vuelve con ${x.nombre}, que llevaba dos noches haciendo señales.';
        }
        a.medicina += 3;
        return 'encuentra un farol, una mochila y 3 medicinas. A nadie más.';
      },
      mal: (a, p, _) {
        a.recuerda(p, 'Se perdió en el bosque', animo: -10);
        return 'da vueltas hasta perderse. Era la luna en el hielo.';
      },
      nada: (a, _) => 'La luz del bosque hoy no se ha encendido.'),
  'cepo': Apuro('v_cepo', 'Algo tira de un cepo', 'Es grande y está de muy mal humor.',
      horas: 6, oficio: Oficio.cazador, anima: Rasgo.valiente, frena: Rasgo.generoso, si: (a) => a.cuantos(Oficio.cazador) > 0, donde: (a, _) => a._lindero(), //
      bien: (a, p, _) {
        a.comida += 10;
        return 'trae un jabalí: 10 raciones. Ya le ha puesto nombre.';
      },
      mal: (a, p, _) {
        a._golpe(p, 16, 'Le coceó un jabalí');
        return 'suelta el cepo sin querer. El jabalí se despide de una coz.';
      },
      nada: (a, _) => 'Los cuervos han llegado antes al cepo.'),
  'cama': Apuro('i_cama', 'Hoy no se ha levantado', 'No ha bajado a desayunar y no contesta.',
      horas: 8, oficio: Oficio.sanador, anima: Rasgo.generoso, frena: Rasgo.grunon, //
      otro: (a) {
        final l = [for (final p in a.adultos) if (p.preso == 0 && !p.rebelde && p.mordida < 0 && p.animo < 62) p];
        return l.isEmpty ? null : a._uno(l);
      },
      donde: (a, q) => q == null ? null : a.camaDe(q),
      bien: (a, p, q) {
        q!.animo = min(100, q.animo + 16);
        a
          .._trato(p, q, 18)
          ..recuerda(q, '${p.nombre} vino a sentarse a tu lado', apoyo: 5, animo: 4, con: p.id);
        return 'se sienta al lado de ${q.nombre} y no dice nada. Era justo eso.';
      },
      mal: (a, p, q) {
        a._trato(p, q!, -12);
        return 'le dice a ${q.nombre} que hay gente peor. Una bota le pasa rozando la oreja.';
      },
      nada: (a, q) {
        a.recuerda(q!, 'Pasaste un mal día y no vino nadie', apoyo: -6, animo: -12);
        return '${q.nombre} se levanta al anochecer. Nadie había ido a ver.';
      }),
  'cubo': Apuro('v_copo', 'Se ha helado el agua', 'El cubo no baja. Media aldea espera con la jarra en la mano.',
      horas: 6, oficio: Oficio.herrero, anima: Rasgo.trabajador, frena: Rasgo.vago, si: (a) => !a.verde && a.diaInv > 5, donde: (a, _) => plaza, //
      bien: (a, p, _) {
        a._todos('Hubo agua aunque estaba todo helado', animo: 2);
        return 'baja una piedra caliente atada al cubo. Aplauden hasta los gruñones.';
      },
      mal: (a, p, _) => 'rompe el hielo. Y el cubo. Hoy se bebe nieve.',
      nada: (a, _) {
        a._todos('Se bebió nieve todo el día', animo: -3);
        return 'Hoy se ha bebido nieve derretida. Sabe a calcetín.';
      }),
  'sombra': Apuro('v_vela', 'Hay un monstruo en la plaza', 'Quienes tienen menos de diez años no piensan salir de debajo de la mesa.',
      horas: 5, oficio: Oficio.educador, anima: Rasgo.alegre, frena: Rasgo.grunon, si: (a) => a.gente.where((p) => p.menor).length > 1, donde: (a, _) => plaza, //
      bien: (a, p, _) {
        a._chicos(12);
        return 'descubre que el monstruo es una manta tendida. Ahora se llama Paco y es de todos.';
      },
      mal: (a, p, _) {
        a._chicos(-3);
        return 'grita «¡bu!» para quitarle hierro. No ha sido buena idea.';
      },
      nada: (a, _) {
        a._chicos(-9);
        return 'Hoy las criaturas duermen con la luz encendida.';
      }),
};

extension Apuros on Aldea {
  /// Lo que se cuenta con el tiempo parado: escenas, votaciones y lo que decides lejos de casa.
  static bool _para(Asunto a) => _soloTuyo.contains(a.tipo) || a.tipo.startsWith('puerta') || a.tipo.startsWith('sitio_') || a.tipo.startsWith('ajena_');

  /// Las horas que hay para contestar. Lo demás, diez.
  static const _plazos = {'pelea': 4, 'choque': 4, 'mordida': 5, 'protesta': 8, 'plan': 16, 'oficio': 16};

  /// Ya hay algo que contestar: lo siguiente espera su turno.
  bool get _ocupa => asuntos.isNotEmpty || pendientes.any((x) => x.asunto != null);

  /// Desde ahora, los asuntos no paran la aldea. Es lo que hace la pantalla al empezar.
  void sinParar() {
    alPaso = true;
    _aparta();
  }

  void _aparta() {
    if (fuera) return;
    for (final a in [...asuntos]) {
      if (_para(a)) continue;
      asuntos.remove(a);
      pendientes.add(Pendiente(_ids++, a.tipo, paso, paso + (a.tipo.startsWith('trama_') ? 30 : _plazos[a.tipo] ?? 10) * pasosPorHora, asunto: a, otro: persona(a.quien) == null ? -1 : a.quien));
    }
  }

  void _alPaso() {
    _aparta();
    // De noche, y mientras se pelea, los plazos esperan.
    if (ataque || guerra || hora < 6 || hora >= 22.5) {
      for (final x in pendientes) {
        x.hasta++;
      }
      return;
    }
    for (final x in [...pendientes]) {
      if (x.otro >= 0 && persona(x.otro) == null) {
        pendientes.remove(x);
      } else if (x.asunto != null) {
        if (paso >= x.hasta) _decideOtro(x);
      } else {
        _sigueApuro(x);
      }
    }
    if (paso % pasosPorHora == 0) _surge();
  }

  /// Contestas a algo que esperaba. Devuelve lo que ha pasado.
  String resuelve(Pendiente x, int i) {
    if (!pendientes.remove(x)) return '';
    asuntos.insert(0, x.asunto!);
    final r = responde(i);
    _aparta();
    return r;
  }

  /// Quién decide si tú no llegas.
  Persona? get _segunda => alMando ?? suplentes(const []).firstOrNull;

  void _decideOtro(Pendiente x) {
    final a = x.asunto!, s = _segunda, i = s == null || x.clave.startsWith('trama_') ? 0 : _decideSola(a, s);
    cuenta('${s?.nombre ?? 'Alguien'} no espera más y decide por ti: «${a.opciones[i].$1}».', gordo: true);
    resuelve(x, i);
  }

  // ---------------------------------------------------------------- Mandar a alguien

  Pendiente? _encargo(Persona p) => pendientes.where((x) => x.asunto == null && x.quien == p.id).firstOrNull;
  bool puedeAcudir(Persona p) => _iria(p) && !p.rebelde && _encargo(p) == null;

  /// Lo bien que lo haría, de 0 a 1. Cuenta el oficio, el carácter y cómo está hoy.
  double cuadra(Pendiente x, Persona p) {
    final o = apuros[x.clave]!, q = persona(x.otro);
    return (.42 + (p.oficio == o.oficio ? .3 : .14 * p.sabe(o.oficio).clamp(0, 1)) + (p.es(o.anima) ? .22 : 0) - (p.es(o.frena) ? .28 : 0) + (p.salud - 70) / 300 + (p.animo - 50) / 400 + (q == null ? 0 : p.con(q.id) / 250) + _temple(p, x.clave)).clamp(.08, .96);
  }

  /// Cuatro caras: las dos que mejor lo harían, quien está más cerca y alguien más.
  List<Persona> candidatos(Pendiente x) {
    final l = [for (final p in gente) if (puedeAcudir(p) && p.id != x.otro) p]..sort((a, b) => cuadra(x, b).compareTo(cuadra(x, a)));
    if (l.length <= 4) return l;
    final r = l.take(2).toList(), resto = l.skip(2).toList(), cerca = resto.reduce((a, b) => a.sitio.a(x.sitio!) < b.sitio.a(x.sitio!) ? a : b);
    resto.remove(cerca);
    // Siempre en el mismo orden, que no es el de quién lo hace mejor.
    return [...r, cerca, resto[x.id % resto.length]]..sort((a, b) => (a.id * 7 + x.id) % 11 != (b.id * 7 + x.id) % 11 ? ((a.id * 7 + x.id) % 11).compareTo((b.id * 7 + x.id) % 11) : a.id.compareTo(b.id));
  }

  /// Alguien deja lo que está haciendo y va. Devuelve lo que se dice.
  String envia(Pendiente x, Persona p, {bool porSuCuenta = false}) {
    if (!pendientes.contains(x) || x.asunto != null || x.quien >= 0 || !puedeAcudir(p)) return 'Ahora no puede ir.';
    x.quien = p.id;
    p.destino = null;
    if (porSuCuenta) return '${p.nombre} va por su cuenta.';
    if (pesaEn(p, x.clave) != null) {
      recuerda(p, 'Le mandaste a donde menos quería ir', apoyo: -3, animo: -3);
      return '${p.nombre} traga saliva y va. Si sale bien, dejará de tener miedo.';
    }
    if (p.es(apuros[x.clave]!.frena)) {
      recuerda(p, 'Le mandaste a donde menos quería ir', apoyo: -3, animo: -3);
      return '${p.nombre} va, pero no le hace ninguna gracia.';
    }
    return '${p.nombre} va para allá.';
  }

  void _sigueApuro(Pendiente x) {
    final o = apuros[x.clave]!, p = persona(x.quien), q = persona(x.otro);
    if (x.quien >= 0 && (p == null || p.preso > 0 || p.salud < 20 || p.mordida >= 0)) {
      x.quien = -1;
    } else if (p != null) {
      if (p.sitio.a(x.sitio!) > 1.6 || ++x.faena < 5) return;
      _acabaApuro(x, o, p, q);
      return;
    }
    // A mitad del plazo, quien lo ve claro y te aprecia no espera a que se lo digan.
    if (!x.visto && paso - x.desde > (x.hasta - x.desde) / 2) {
      x.visto = true;
      final l = [for (final p in candidatos(x)) if (p.apoyo > 62 && cuadra(x, p) > .72) p];
      if (l.isNotEmpty && _pasa(.4)) {
        envia(x, l.first, porSuCuenta: true);
        cuenta('${l.first.nombre} va a ver qué pasa sin que nadie se lo pida.');
        return;
      }
    }
    if (paso < x.hasta) return;
    pendientes.remove(x);
    cuenta(o.nada(this, q), gordo: true);
  }

  void _acabaApuro(Pendiente x, Apuro o, Persona p, Persona? q) {
    final sale = _pasa(cuadra(x, p));
    pendientes.remove(x);
    p.destino = null;
    cuenta('${p.nombre} ${(sale ? o.bien : o.mal)(this, p, q)}', gordo: true);
    recuerda(p, sale ? 'Contaste conmigo y salió bien' : 'Contaste conmigo y salió mal', apoyo: sale ? 4 : 0, animo: sale ? 6 : -4);
    if (sale) {
      _carino(p, 3);
      _vuelve(p, x.clave);
    }
    _globo(p, sale ? 'fiesta' : 'mal', 3);
  }

  /// De vez en cuando pasa algo: como mucho uno a la vez, de día y sin hordas cerca.
  void _surge() {
    if (fundando || dia < 2 || hora < 8 || hora > 17 || fuera || hordaCerca != null || dia < (marcas['apuro'] ?? 0) - (_herido == null ? 0 : 1) || pendientes.isNotEmpty || !_pasa(.22)) return;
    // Una herida abierta no espera a que le toque.
    final l = _herido != null ? ['herida'] : apuros.keys.where((k) => k != ultimoApuro && k != 'herida' && (apuros[k]!.si?.call(this) ?? true)).toList();
    if (l.isEmpty) return;
    final k = _uno(l), o = apuros[k]!, q = o.otro?.call(this);
    if (o.otro != null && q == null) return;
    final s = o.donde(this, q);
    if (s == null) return;
    marcas['apuro'] = dia + 1 + z.nextInt(2);
    ultimoApuro = k;
    pendientes.add(Pendiente(_ids++, k, paso, paso + o.horas * pasosPorHora, sitio: s, otro: q?.id ?? -1));
  }

  // ---------------------------------------------------------------- Ayudas

  /// Lo que se hace daño quien va y le sale mal. Nadie muere de un apuro.
  void _golpe(Persona p, double n, String que) {
    p.salud = max(min(p.salud, 22), p.salud - n);
    recuerda(p, que, animo: -6);
  }

  Punto _delante(Casa c) => Punto(c.sitio.x, c.sitio.y + 1.9);
  Punto _junto(Punto p) => Punto(p.x + 1.4, p.y + 1.2);

  Tramo? get _tramoFlojo => ([for (final t in muro) if (!t.roto) t]..sort((a, b) => a.vida.compareTo(b.vida))).firstOrNull;

  /// Un claro al otro lado del muro, donde se pueda pisar.
  Punto? _lindero() {
    for (var k = 0; k < 24; k++) {
      final g = z.nextDouble() * 2 * pi, r = radio + 4 + z.nextDouble() * 4, p = Punto(28 + cos(g) * r, 28 + sin(g) * r);
      if (p.x > 3 && p.y > 3 && p.x < lado - 3 && p.y < lado - 3 && terreno.relieve(p.x, p.y) == 0 && terreno.lago(p.x, p.y) > 1.15) return p;
    }
    return null;
  }

  int _pierde(String que, double n) {
    final x = min(_tengo(que) * .5, n).floorToDouble();
    _pon(que, -x);
    return x.round();
  }

  void _chicos(double n) {
    for (final p in gente) {
      if (p.menor) p.animo = (p.animo + n).clamp(0, 100);
    }
  }
}
