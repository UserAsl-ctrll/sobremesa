part of 'aldea_reglas.dart';

/// Lo que te dice la gente. Añadir un tema es añadir una entrada a `temas`:
/// cuándo sale, cómo lo dice (llano, cálido y seco) y qué puedes contestar.
/// Nadie habla de algo que no le esté pasando.
class Tema {
  const Tema(this.clave, this.urge, this.dice, this.responde, {this.menor = false, this.cada = 10});
  final String clave;

  /// De 0, no viene a cuento, a 1, no puede esperar.
  final double Function(Aldea a, Persona p) urge;
  final List<String> Function(Aldea a, Persona p) dice;
  final List<Respuesta> Function(Aldea a, Persona p) responde;

  /// De quién es: de mayores, de menores, o de cualquiera si no se dice (`null`).
  final bool? menor;

  /// Días que pasan hasta que se puede volver a hablar de lo mismo.
  final int cada;
}

/// Una respuesta tuya. `hace` la aplica y devuelve lo que te contesta.
class Respuesta {
  const Respuesta(this.texto, this.hace, {this.sub = '', this.promete = false});
  final String texto, sub;
  final bool promete;
  final String Function() hace;
}

class Charla {
  Charla(this.p, this.tema, this.saludo, this.texto, this.respuestas);
  final Persona p;
  final Tema tema;
  final String saludo, texto;
  final List<Respuesta> respuestas;
}

String _min(String t) => t[0].toLowerCase() + t.substring(1);

extension Charlas on Aldea {
  /// Cómo habla: 0, llano; 1, cálido; 2, seco.
  int voz(Persona p) => p.es(Rasgo.grunon) || p.es(Rasgo.rebelde) || p.es(Rasgo.rencoroso) || p.carino < -25 ? 2 : p.es(Rasgo.alegre) || p.es(Rasgo.generoso) || p.carino > 40 ? 1 : 0;

  bool puedeCharlar(Persona p) => p.edad >= 4 && ((p.charlado['charla'] ?? -9) < dia || debeHablar(p)) && p.preso == 0 && (esAjena(p) || !ataque && !guerra);
  String porQueNoCharla(Persona p) => p.edad < 4 ? 'Todavía no habla' : p.preso > 0 ? 'No puede recibir a nadie' : ataque || guerra ? 'Ahora no es momento' : 'Ya habéis hablado hoy';

  Tema? _temaPara(Persona p) {
    Tema? r;
    var n = .02;
    for (final (k, t) in (esAjena(p) ? temasAjenos : temas).indexed) {
      if (t.menor == !p.menor || dia < (p.charlado[t.clave] ?? 0)) continue;
      // Un poco de azar que no cambia en todo el día: así cada cual tiene sus manías.
      final u = t.urge(this, p), v = u <= 0 ? 0.0 : u + ((p.id * 31 + dia * 17 + k * 47) % 23) / 160;
      if (v > n) {
        n = v;
        r = t;
      }
    }
    return r;
  }

  String? temaDe(Persona p) => _temaPara(p)?.clave;

  /// Empieza una conversación. Siempre hay algo de lo que hablar.
  Charla conversa(Persona p) {
    final t = (debeHablar(p) ? temaPuerta : null) ?? _temaPara(p) ?? (p.menor ? temaPeque : temaTiempo), v = voz(p), dichos = t.dice(this, p);
    return Charla(p, t, _saludo(p), dichos[v % dichos.length], t.responde(this, p));
  }

  String _saludo(Persona p) {
    if (esAjena(p)) return _saludoAjeno(p);
    final l = switch (lazo(p)) {
      Lazo.enemistad => const ['No levanta la vista.', 'Se cruza de brazos.', 'Te deja hablando al aire un buen rato.'],
      Lazo.recelo => const ['«¿Qué quieres?»', 'Mira hacia la puerta antes de contestar.', '«Tengo prisa.»'],
      Lazo.desconocido => const ['«Buenas.»', '«Ah, hola.»', 'Se limpia las manos y espera.'],
      Lazo.trato => const ['«Por fin sales del despacho.»', '«Hola. ¿Todo bien?»', '«Ven, que aquí no da el viento.»'],
      Lazo.amistad => const ['Se le ilumina la cara al verte.', '«Siéntate, que te guardo sitio.»', '«Te estaba esperando.»'],
      Lazo.lealtad => const ['Te abraza sin decir nada.', '«Dime qué hace falta y se hace.»', '«Aquí me tienes. Como siempre.»'],
    };
    return p.busca > 0 ? '«Te estaba buscando.»' : l[(p.id + dia) % l.length];
  }

  /// Contestas. Devuelve lo que te dice.
  String contesta(Charla c, Respuesta r) {
    final p = c.p, antes = p.charlado['charla'] ?? -9;
    _caso = ((dia - antes) / 2).clamp(.5, 1);
    if (p.busca > 0) {
      p.busca = 0;
      _carino(p, 2);
    }
    // Preguntar por la puerta no gasta la charla del día.
    if (c.tema != temaPuerta) p.charlado['charla'] = dia;
    p.charlado[c.tema.clave] = dia + c.tema.cada;
    _gana(p, 1.5);
    final t = r.hace();
    if (visita case final v?) v.minuto += 35;
    yo.ocupado = max(yo.ocupado, paso + 2);
    return t;
  }

  /// Lo que se gana hablando. Todos los días lo mismo, cansa.
  void _gana(Persona p, double n) => _carino(p, n > 0 ? n * _caso : n);

  Recuerdo? _mem(Persona p, String empieza, [double queda = .35]) => p.recuerdos.where((r) => r.texto.startsWith(empieza) && r.queda(dia, p.es(Rasgo.rencoroso)) > queda).lastOrNull;
  String _quien(Recuerdo? r) => r == null ? '' : r.texto.replaceFirst('Perdió a ', '').replaceFirst('Nació ', '');

  /// La persona a la que no puede ver, y la que le gusta.
  Persona? _rivalDe(Persona p) {
    final l = [for (final q in gente) if (!q.menor && p.con(q.id) < -30) q];
    return l.isEmpty ? null : l.reduce((a, b) => p.con(a.id) < p.con(b.id) ? a : b);
  }

  Persona? _leGusta(Persona p) {
    if (p.pareja >= 0 || p.edad < 18) return null;
    final l = [for (final q in adultos) if (q != p && q.pareja < 0 && q.edad > 17 && (q.edad - p.edad).abs() < 14 && p.con(q.id) > 28 && !p.padres.contains(q.id) && !q.padres.contains(p.id)) q];
    return l.isEmpty ? null : l.reduce((a, b) => p.con(a.id) > p.con(b.id) ? a : b);
  }

  Ley? _leyMala(Persona p) {
    Ley? r;
    var n = -.38;
    for (final l in Ley.values) {
      if (!rige(l) || fija(l)) continue;
      if (_ley(p, l, ley(l)) < n) {
        n = _ley(p, l, ley(l));
        r = l;
      }
    }
    return r;
  }

  /// Quien puede mediar: te aprecia a ti, y se lleva bien con esa persona.
  Persona? mediador(Persona p) => adultos.where((q) => q != p && q.carino > 40 && p.con(q.id) > 25).firstOrNull;

  Recuerdo? _agravio(Persona p) {
    final l = [for (final r in p.recuerdos) if (r.apoyo < -4) r];
    return l.isEmpty ? null : l.reduce((a, b) => a.apoyo * a.queda(dia, true) < b.apoyo * b.queda(dia, true) ? a : b);
  }

  Recuerdo? _favor(Persona p) {
    final l = [for (final r in p.recuerdos) if (r.apoyo > 6) r];
    return l.isEmpty ? null : l.reduce((a, b) => a.apoyo * a.queda(dia, true) > b.apoyo * b.queda(dia, true) ? a : b);
  }

  // ---------------------------------------------------------------- Preguntas que siempre puedes hacer

  /// Qué se cuenta por ahí. Cuanto más te aprecian, más te dicen.
  String pregunta(Persona p) {
    p.charlado['pregunta'] = dia + 1;
    if (esAjena(p)) return _cuentaAjeno(p);
    final malos = [for (final q in enemigos) if (q != p) q];
    if (p.carino < 12) return '«Yo no me meto en la vida de nadie.» Y se calla lo que sabe.';
    if (p.carino > 40 && malos.isNotEmpty) {
      final q = malos.first, r = _agravio(q);
      q.charlado['sabido'] = dia;
      return '«Ten cuidado con ${q.nombre}.» ${r == null ? '' : 'Te lo cuenta bajito: no se le olvida aquello. ${r.texto}. '}«Si vas a hablarle, ve con tiempo.»';
    }
    final f = facciones.where((f) => f.secreta && !f.prohibida).firstOrNull;
    if (p.carino > 40 && f != null && p.bando != f.bando) {
      f.secreta = false;
      return '«Se juntan de noche, detrás del almacén. Se hacen llamar ${f.bando.nombre}.» Ya sabes que existen.';
    }
    final otras = [for (final q in gente) if (q != p && !q.sabes && p.con(q.id) > 10 && !q.menor) q];
    if (otras.isNotEmpty && (dia + p.id).isEven) {
      final q = otras[(dia + p.id) % otras.length];
      q.sabes = true;
      return '«¿Quieres quedar bien con ${q.nombre}? Llévale ${_min(gusto(q).nombre)}. Hazme caso.»';
    }
    final rotos = [for (final q in adultos) if (q != p && _rivalDe(q) != null) q];
    if (rotos.isNotEmpty) {
      final q = rotos[(dia + p.id) % rotos.length];
      return '«${q.nombre} y ${_rivalDe(q)!.nombre} no se pueden ni ver. Cualquier noche acaban mal.»';
    }
    final am = [for (final q in adultos) if (q != p && _leGusta(q) != null) q];
    if (am.isNotEmpty) return '«${am.first.nombre} mira a ${_leGusta(am.first)!.nombre} como si hubiera vuelto el verano. No digas que te lo he dicho.»';
    return '«Está la cosa tranquila. Ya sé que suena raro.»';
  }

  bool puedePreguntar(Persona p) => (p.charlado['pregunta'] ?? 0) <= dia && !p.menor;

  // Efectos que se repiten.
  String _da(Persona p, double carino, String dice, {double animo = 0, String? recuerdo, double apoyo = 0}) {
    _gana(p, carino);
    p.animo = (p.animo + animo).clamp(0, 100);
    if (recuerdo != null) recuerda(p, recuerdo, apoyo: apoyo, animo: animo);
    return dice;
  }

  String _prometo(Persona p, String que, int dias, [int dato = 0]) {
    promete(p, que, dias, dato);
    _gana(p, 5);
    final plazo = 'Tienes hasta el día ${cuando(dia + dias)}.';
    return p.palabra.n < 2
        ? '«Te tomo la palabra.» $plazo'
        : p.palabra.media > .7
            ? '«Si lo dices tú, está hecho.» $plazo'
            : '«Eso ya lo he oído antes.» Aun así, se lo apunta. $plazo';
  }
}

double _si(bool b, double n) => b ? n : 0;

/// Cuando no hay nada mejor.
/// Cómo lo cuenta quien se ha propuesto algo: llano, cálido y seco.
const _confiesa = <Afan, List<String>>{
  Afan.mandar: ['«Te lo digo a la cara: creo que yo lo haría mejor que tú.»', '«No es nada personal. Pero hay cosas que yo haría de otra manera. Desde tu silla.»', '«Disfruta de la silla mientras puedas.»'],
  Afan.vengar: ['«Lo de %c no se me olvida. Un día de estos lo arreglo.»', '«He intentado perdonar a %c. De verdad. No me sale.»', '«%c y yo tenemos una cuenta pendiente. Tú no has oído nada.»'],
  Afan.amar: ['«¿A ti %c te ha dicho algo de mí? Por saber.»', '«Llevo tres días pensando qué decirle a %c. Solo se me ocurre «hola».»', '«Es por %c. Y como te rías, no te vuelvo a hablar.»'],
  Afan.dominar: ['«Me quedo un rato más cada tarde. Quiero que se me dé bien de verdad.»', '«Hoy me ha salido casi perfecto. Casi. Mañana, perfecto.»', '«Aquí todo el mundo cumple. Yo quiero ser quien mejor lo haga.»'],
  Afan.proteger: ['«Por las tardes doy una vuelta al muro. Así duermo.»', '«No quiero cavar más tumbas. Por eso me ves ahí fuera.»', '«Alguien tiene que mirar esos troncos. Ya que nadie lo hace…»'],
  Afan.escribir: ['«Estoy apuntando cómo se hace cada cosa. Por si un día no estamos.»', '«He llenado medio cuaderno. ¡No sabes la de cosas que sabemos!»', '«Escribo. Sí, con este frío. No, no sales.»'],
  Afan.irse: ['«Me voy. En cuanto tenga comida para tres días.»', '«No quería irme sin decírtelo. Aquí ya no encuentro mi sitio.»', '«Un día vas a mirar y no voy a estar.»'],
  Afan.ensenar: ['«Le estoy enseñando a %c lo que sé. Tiene buenas manos.»', '«Cuando %c lo hace bien, me siento diez años más joven.»', '«%c aprende despacio. Pero aprende, que ya es más que el resto.»'],
  Afan.unir: ['«%c y %d no se hablan. Voy a ver si lo arreglo.»', '«Quiero a %c y quiero a %d. No puede ser que coman en mesas distintas.»', '«Voy a encerrar a %c y a %d en el almacén hasta que hablen.»'],
  Afan.recordar: ['«Por las tardes voy un rato donde las tumbas. Me falta decir adiós.»', '«Le cuento cómo va todo. Sé que no me oye. Me da igual.»', '«Déjame a mi aire por las tardes. Ya se me pasará.»'],
};

final temaTiempo = Tema('tiempo', (_, _) => .01, (a, p) => [
      a.ventisca ? '«Menudo día. No se ve ni la mano delante de la cara.»' : '«Hace ${a.verde ? 'buen tiempo' : 'frío'}. Aunque eso ya lo sabías.»',
      '«¿Has visto el cielo esta mañana? Casi se olvida lo que hay fuera.»',
      '«Aquí andamos. Que no es poco.»',
    ], (a, p) => [
      Respuesta('Quedarte un rato', () => a._da(p, 4, 'No decís mucho. No hace falta.', animo: 2)),
      Respuesta('Preguntar cómo está', () => a._da(p, 5, p.animo > 60 ? '«Pues bien. Hacía tiempo que no me lo preguntaba nadie.»' : '«Tirando.» Luego te cuenta un poco más.', animo: 3)),
    ], cada: 1);
final temaPeque = Tema('peque', (_, _) => .01, (a, p) => ['«¿Tú mandas mucho?»', '«¡Mira qué piedra! Es la mejor de todas.»', '«No me gusta la sopa.»'], (a, p) => [
      Respuesta('Seguirle el juego', () => a._da(p, 7, 'Se parte de risa. Mañana se lo contará a todo el mundo.', animo: 6)),
      Respuesta('Contestar en serio', () => a._da(p, 5, 'Escucha con los ojos muy abiertos y asiente como si lo entendiera todo.', animo: 2)),
    ], menor: true, cada: 1);

final temas = <Tema>[
  // ---- Lo que aprieta
  Tema('afan', (a, p) => _si(a.sabesAfan(p) && !p.afan!.hablado, .62 + (p.afan?.va ?? 0) / 6), (a, p) => [for (final t in _confiesa[p.afan!.que]!) a.conNombres(p, t)], (a, p) {
        final x = p.afan!.que;
        return [
          Respuesta(switch (x) {
            Afan.mandar => 'Ofrecerle llevar parte del trabajo',
            Afan.vengar => '«Se lo ha buscado»',
            Afan.irse => 'Ayudarle a hacer la mochila',
            _ => 'Echarle una mano',
          }, () => a.apoyaAfan(p), sub: x.turbio ? 'Te lo agradecerá, pero lo hará antes' : 'Avanzará mucho más deprisa'),
          Respuesta('Escuchar y no decir nada', () => a._da(p, 5, 'Habla un buen rato. Al final te da las gracias por no opinar.', animo: 3)),
          Respuesta('Pedirle que lo deje', () => a.frenaAfan(p).$2, sub: p.carino > 35 ? 'Te aprecia: puede que te haga caso' : 'No tenéis tanta confianza'),
        ];
      }, cada: 6),
  Tema('hecho', (a, p) => _si(a.leRonda(p) != null, .56), (a, p) {
        final h = a.leRonda(p)!, d = h.dice(h.lee[p.id]!), t = d.endsWith('?') ? d : '$d.', q = h.titulo;
        return ['«He oído lo que pasó.» $q. «$t»', '«No dejo de darle vueltas.» $q. «$t Eso pienso yo.»', '$q. No te lo pregunta. «$t»'];
      }, (a, p) {
        final h = a.leRonda(p)!, k = h.lee[p.id]!, mia = a.tuVersion(h), m = a.persona(h.de[p.id] ?? -1);
        return [
          if (h.lectura(k).apoyo < 0 && mia != k)
            Respuesta('«${h.dice(mia)}»', () {
              if (a._convence1(h, p, mia, .25)) return a._da(p, 4, 'Se queda pensando. «Visto así…»');
              return a._da(p, -2, '«Eso lo dices tú.»');
            }, sub: 'Darle tu versión'),
          Respuesta('Darle la razón', () => a._da(p, 5, h.lectura(k).apoyo < 0 ? '«Bueno. Por lo menos lo reconoces.»' : '«Ya sabía yo que pensábamos igual.»')),
          Respuesta('«¿Quién te lo ha contado?»', () => a._da(p, 0, m == null ? '«Nadie. Lo vi yo.»' : m.carisma > .6 ? '«${m.nombre}. Y no soy la única persona a la que se lo ha contado.»' : '«${m.nombre}, anoche, junto al fuego.»')),
        ];
      }, cada: 3),
  Tema('cambia', (a, p) => _si(p.giros.isNotEmpty && a.dia - p.giros.last.$1 < 8, .5), (a, p) {
        final (_, antes, _, por) = p.giros.last;
        return ['«Me dicen que ya no soy la misma persona.» Se encoge de hombros. $por. «Algo así te cambia.»', '«Antes me llamaban «${_min(antes.nombre)}». ¿Te acuerdas? Yo casi no.»', '«No me mires así. $por. A ti también te habría cambiado.»'];
      }, (a, p) => [
        Respuesta('«Me gusta cómo eres ahora»', () => a._da(p, 7, 'Sonríe mirando al suelo. «Pues ve acostumbrándote.»', animo: 5)),
        Respuesta('«Te echo de menos»', () => a._da(p, p.carino > 30 ? 5 : -3, p.carino > 30 ? '«Yo también, a ratos.»' : '«Esa persona no te conocía de nada.»')),
        Respuesta('Preguntarle qué pasó', () => a._da(p, 6, '«${p.giros.last.$4}.» Lo cuenta despacio, desde el principio.', animo: 2)),
      ]),
  Tema('obligada', (a, p) => _si(p.yugo >= 45 && !a.esconde(p) && a.ataduras(p).isNotEmpty, .5 + p.yugo / 220), (a, p) {
        final que = a.ataduras(p).firstOrNull?.$1 ?? 'Aquí se hace lo que mandas', r = a.evoca(p, fuerza: true), y = r == null || r.texto == que ? '' : ' Se acuerda del día ${a.cuando(r.dia)}: ${_min(r.texto)}.';
        return ['«¿Sabes por qué hago esto? Porque me lo mandas. Por nada más.» $que.$y', '«No te lo digo a malas. Pero yo no he elegido esto, y lo sabes.» $que.$y', '«A mí no me lo preguntaste. Me lo mandaste.» $que.$y'];
      }, (a, p) => [
        if (p.fijo && p.prefiere != null) Respuesta('«Elige tú»', () => a.dejaElegir(p), sub: 'Pasará a ${_min(p.prefiere!.nombre)}'),
        if (p.oficio != null) Respuesta('Explicarle por qué hace falta', () => a.daMotivos(p), sub: a.haceFalta(p.oficio!) ? 'Ahora mismo es verdad, y se nota' : 'Ahora mismo no hace tanta falta, y lo sabe'),
        Respuesta('«Tienes razón. Perdona»', () => a._perdona(p), sub: 'Vale una vez. Si nada cambia, la segunda ya no'),
        Respuesta('«Aquí mando yo»', () => a._impone(p), sub: 'Obedecerá. No lo olvidará'),
      ], cada: 4),
  Tema('hambre', (a, p) => _si(p.hambre > 22, .55 + p.hambre / 200), (a, p) => [
        '«Anoche me acosté con hambre. Y no es la primera vez.»',
        '«No te lo digo por mí, pero en casa se está pasando hambre.»',
        '«Cuando a mí me rugen las tripas, ¿tú qué cenas?»',
      ], (a, p) => [
        if (a.comida > 4)
          Respuesta('Darle de tu parte', () {
            a.comida -= 2;
            p.hambre = max(0, p.hambre - 35);
            return a._da(p, 12, 'Come despacio, sin mirarte. Luego te mira.', recuerdo: 'Le diste de tu propia comida', apoyo: 9, animo: 5);
          }, sub: 'Cuesta 2 raciones'),
        Respuesta('Prometer que no se repetirá', () => a._prometo(p, 'comida', 3), sub: 'En tres días tiene que cenar bien', promete: true),
        Respuesta('«Pasamos hambre a la vez»', () => a._da(p, p.igualdad > .6 ? 2 : -5, p.igualdad > .6 ? '«Eso es verdad. A la vez.»' : '«Eso no se come.»')),
      ]),
  Tema('raso', (a, p) => _si(!p.techo, .8), (a, p) => [
        '«Llevo noches durmiendo al lado del fuego. Cuando se apaga, me despierto.»',
        '«Las estrellas son bonitas. Pero cambiaría todas por un tejado.»',
        '«¿Sabes a qué hora se congelan las botas? Yo sí. A las cuatro.»',
      ], (a, p) => [
        Respuesta('Dejarle tu manta', () {
          a.yo.salud = max(20, a.yo.salud - 12);
          return a._da(p, 11, 'No sabe qué decir. La dobla con mucho cuidado.', recuerdo: 'Le diste tu manta', apoyo: 8, animo: 7);
        }, sub: 'Pasarás frío: pierdes salud'),
        Respuesta('Prometer una cama', () => a._prometo(p, 'cama', 6), sub: 'Hará falta una casa más. Sube Obras', promete: true),
        Respuesta('Pedir paciencia', () => a._da(p, p.es(Rasgo.vago) ? 0 : -4, '«La paciencia no abriga.»')),
      ]),
  Tema('lena', (a, p) => _si(a.maderaVista < a.gastoMadera * 1.6, .6), (a, p) => [
        '«He contado los troncos del montón. No hay que contar mucho.»',
        '«Hoy hemos juntado las camas para darnos calor. Mañana no sé qué juntaremos.»',
        '«Si se apaga el fuego, no hará falta que vengan los muertos.»',
      ], (a, p) => [
        Respuesta('Prometer que habrá leña', () => a._prometo(p, 'lena', 3), sub: 'En tres días el montón tiene que durar', promete: true),
        Respuesta('Pedirle ayuda con el hacha', () {
          a._da(p, 3, '');
          p.mana[Oficio.lenador] = min(1.8, p.sabe(Oficio.lenador) + .05);
          a.madera += 4;
          return '«Venga. Mejor sudar que tiritar.» Vuelve con cuatro troncos.';
        }, sub: 'Trae 4 de madera'),
      ]),
  Tema('duelo', (a, p) => _si(a._mem(p, 'Perdió a', .4) != null, .74), (a, p) {
        final q = a._quien(a._mem(p, 'Perdió a', .4));
        return ['«Todavía pongo un plato de más. Para $q.»', '«Hoy he soñado con $q. Estábamos en verano.»', '«No me digas que el tiempo lo cura. Que no lo cura.»'];
      }, (a, p) {
        final q = a._quien(a._mem(p, 'Perdió a', .4));
        return [
          Respuesta('Callar y quedarte', () => a._da(p, 12, 'Al cabo de un rato apoya la cabeza en tu hombro.', recuerdo: 'Te quedaste cuando perdió a $q', apoyo: 7, animo: 9)),
          Respuesta('Pedirle que te hable de $q', () => a._da(p, 9, 'Empieza en voz baja y acaba riendo. Hacía días que no se reía.', animo: 11)),
          Respuesta('«Hay que seguir»', () => a._da(p, p.es(Rasgo.valiente) || p.es(Rasgo.grunon) ? 4 : -6, p.es(Rasgo.valiente) || p.es(Rasgo.grunon) ? '«Eso me digo yo cada mañana.»' : '«Seguir. Claro.» Se levanta y se va.')),
        ];
      }, cada: 8),
  Tema('oficio', (a, p) => _si(p.oficio != null && p.prefiere != p.oficio && p.animo < 62, .5), (a, p) => [
        '«${p.oficio!.nombre}. Todos los días lo mismo. Yo lo que quiero es ${_min(p.prefiere!.nombre)}.»',
        '«No me quejo, ¿eh? Pero en ${_min(p.prefiere!.nombre)} rendiría el doble.»',
        '«¿Quién decidió que yo valía para ${_min(p.oficio!.nombre)}? Porque se lució.»',
      ], (a, p) => [
        Respuesta('Cambiarle ahora mismo', () {
          a.asigna(p, p.prefiere);
          return a._da(p, 9, '«¿Desde ya? ¿De verdad?» Deja la herramienta donde está.');
        }, sub: 'Pasa a ${_min(p.prefiere!.nombre)}. Quien haga falta, lo cubrirá'),
        Respuesta('Prometer el cambio', () => a._prometo(p, 'oficio', 6), sub: 'Antes del día ${a.cuando(a.dia + 6)}', promete: true),
        Respuesta('«Te necesito donde estás»', () => a._da(p, p.es(Rasgo.leal) || p.orden > .7 ? 3 : -4, p.es(Rasgo.leal) || p.orden > .7 ? '«Si hace falta, hace falta.»' : '«Ya. Siempre hace falta.»')),
      ]),
  Tema('miedo', (a, p) => _si(p.miedo > 34, .4 + p.miedo / 260), (a, p) => [
        '«Por la noche los oigo rascar. ¿Tú no los oyes?»',
        '«Cierro los ojos y cuento hasta cien. Anoche llegué a cuatro mil.»',
        '«Si entran, ¿quién va a pararlos? ¿Tú?»',
      ], (a, p) => [
        Respuesta('Quedarte hasta que se duerma', () {
          p.miedo = max(0, p.miedo - 22);
          a.yo.ocupado = a.paso + pasosPorHora;
          return a._da(p, 9, 'Se le cierran los ojos a mitad de una frase.', recuerdo: 'Te quedaste cuando tenía miedo', apoyo: 5, animo: 6);
        }, sub: 'Una hora de tu tiempo'),
        if (a.muro.any((t) => t.vida < .4)) Respuesta('Prometer que arreglaréis el muro', () => a._prometo(p, 'muro', 4), sub: 'Hay tramos a punto de caer', promete: true),
        Respuesta('«Yo también tengo miedo»', () {
          p.miedo = max(0, p.miedo - 8);
          return a._da(p, p.es(Rasgo.miedoso) ? 8 : 4, 'Se queda pensando. «Pues lo disimulas muy bien.»');
        }),
        Respuesta('«El miedo es de cobardes»', () => a._da(p, p.es(Rasgo.valiente) ? 3 : -9, p.es(Rasgo.valiente) ? 'Endereza la espalda.' : 'Baja la cabeza. No te lo volverá a contar.')),
      ]),
  Tema('fiebre', (a, p) => _si(p.enferma, .7), (a, p) => ['Tirita debajo de la manta. «No te acerques mucho.»', '«Has venido.» Lo dice como si no se lo creyera.', '«Si vienes a ver si me he muerto, todavía no.»'], (a, p) => [
        if (a.medicina >= 1)
          Respuesta('Darle una medicina', () {
            a.medicina -= 1;
            p
              ..enfermedad = max(.1, p.enfermedad - 2.5)
              ..salud = min(100, p.salud + 14);
            return a._da(p, 13, 'Se la bebe de un trago y pone una cara horrible. «Gracias.»', recuerdo: 'Fuiste a verle con medicina', apoyo: 10, animo: 6);
          }, sub: 'Cuesta 1 medicina'),
        Respuesta('Hacerle compañía', () {
          if (a.yo.salud > 40) a.yo.salud -= 6;
          return a._da(p, 9, 'Le cuentas tonterías hasta que se duerme.', recuerdo: 'Le acompañaste con fiebre', apoyo: 6, animo: 7);
        }, sub: 'Te puede sentar mal'),
        Respuesta('Preguntar desde la puerta', () => a._da(p, 1, '«Tirando», te dice la manta.')),
      ], cada: 3),
  Tema('herida', (a, p) => _si(p.salud < 65 && !p.enferma && a._mem(p, 'Salió con heridas', .5) != null, .5), (a, p) => ['Se aprieta la venda. «No es nada.» Sí que es algo.', '«Lo peor no es que duela. Es que pica.»', '«La próxima vez que vayas tú delante.»'], (a, p) => [
        Respuesta('Darle dos días de descanso', () {
          p.salud = min(100, p.salud + 18);
          p.huelga = 0;
          return a._da(p, 9, '«¿Descansar? ¿Eso cómo se hacía?»', animo: 6, recuerdo: 'Le dejaste curarse sin prisas', apoyo: 5);
        }),
        Respuesta('Decirle que estás en deuda', () => a._da(p, 6, '«Pues no te olvides.»', animo: 3)),
      ]),
  Tema('hijo_malo', (a, p) => _si(a._hijos(p).any((h) => h.enferma || h.hambre > 30), .78), (a, p) {
        final h = a._hijos(p).firstWhere((h) => h.enferma || h.hambre > 30);
        return h.enferma
            ? ['«${h.nombre} arde de fiebre. Haz algo.»', '«No me separo de ${h.nombre} ni para dormir. ¿Queda algo de medicina?»', '«Si le pasa algo a ${h.nombre}, tú y yo hemos terminado.»']
            : ['«${h.nombre} me pide pan y no tengo qué darle.»', '«Le he dado mi parte a ${h.nombre}. Dos noches ya.»', '«Mírale las costillas a ${h.nombre} y luego me hablas de paciencia.»'];
      }, (a, p) {
        final h = a._hijos(p).firstWhere((h) => h.enferma || h.hambre > 30);
        return [
          if (h.enferma && a.medicina >= 1)
            Respuesta('Llevarle medicina a ${h.nombre}', () {
              a.medicina -= 1;
              h
                ..enfermedad = max(.1, h.enfermedad - 3)
                ..salud = min(100, h.salud + 15);
              a._carino(h, 8);
              return a._da(p, 18, 'Te agarra la mano y no te la suelta.', recuerdo: 'Curaste a ${h.nombre}', apoyo: 14, animo: 9);
            }, sub: 'Cuesta 1 medicina'),
          if (!h.enferma && a.comida > 5)
            Respuesta('Mandar comida a su casa', () {
              a.comida -= 3;
              h.hambre = 0;
              p.hambre = max(0, p.hambre - 20);
              return a._da(p, 16, 'Se tapa la cara con las manos. Luego sale corriendo hacia casa.', recuerdo: 'Diste de comer a ${h.nombre}', apoyo: 13, animo: 7);
            }, sub: 'Cuesta 3 raciones'),
          Respuesta('Ir a ver a ${h.nombre}', () => a._da(p, 7, '${h.nombre} te enseña un dibujo. Sales tú, con una cabeza enorme.', animo: 4)),
          Respuesta('Decir que no hay para nadie', () => a._da(p, -9, '«Para nadie no. Para mi familia.»')),
        ];
      }, cada: 4),
  // ---- Lo que piensa de ti
  Tema('agravio', (a, p) => _si(p.carino < -12 && a._agravio(p) != null, p.fase > 0 ? .95 : .66), (a, p) {
        final r = a._agravio(p)!;
        return ['«No se me olvida.» No hace falta que diga más. Día ${a.cuando(r.dia)}: ${_min(r.texto)}.', '«Me hiciste daño, ¿sabes? Día ${a.cuando(r.dia)}. ${r.texto}.»', '«Tienes mucha cara viniendo aquí. ${r.texto}. Eso no lo arregla una sonrisa.»'];
      }, (a, p) {
        final m = a.mediador(p);
        return [
          Respuesta('Escuchar hasta el final', () => a._da(p, 16, 'Habla mucho rato. Al final está más tranquilo el aire entre los dos.', recuerdo: 'Escuchaste su queja sin defenderte', apoyo: 6, animo: 3), sub: 'No arregla lo que pasó, pero cuenta'),
          Respuesta('Pedir perdón delante de la gente', () {
            for (final q in a.adultos) {
              if (q != p) a._carino(q, q.orden > .65 ? -2 : 2);
            }
            return a._da(p, 27, 'Se hace un silencio enorme en la plaza. Luego asiente, despacio.', recuerdo: 'Le pediste perdón delante de la gente', apoyo: 11, animo: 7);
          }, sub: 'Se te verá más débil quien valora el orden'),
          if (m != null)
            Respuesta('Que ${m.nombre} hable a tu favor', () {
              final bien = a._pasa(.45 + p.con(m.id) / 200);
              a._carino(m, -2);
              return a._da(p, bien ? 24 : 2, bien ? '${m.nombre} vuelve al rato. «Dice que vale. Que una más.»' : '${m.nombre} vuelve negando con la cabeza.');
            }, sub: 'Se llevan bien. Suele funcionar'),
          Respuesta('Mandarle callar', () {
            p.miedo = min(100, p.miedo + 15);
            return a._da(p, -14, 'Se calla. Eso es lo que da miedo.');
          }),
        ];
      }, cada: 3),
  Tema('no_cumples', (a, p) => _si(p.palabra.n > 2 && p.palabra.media < .45, .6), (a, p) => ['«Prometes muy bien. Lo otro se te da peor.»', '«Yo quiero creerte. Pero llevo la cuenta.»', '«¿Otra promesa? Guárdatela, que hace viento.»'], (a, p) => [
        Respuesta('Reconocerlo', () {
          p.palabra.media = min(1, p.palabra.media + .12);
          return a._da(p, 8, '«Bueno. Por lo menos no me mientes a la cara.»');
        }),
        Respuesta('Explicar por qué no pudo ser', () => a._da(p, p.es(Rasgo.leal) ? 5 : -2, p.es(Rasgo.leal) ? '«Me lo imaginaba.»' : '«Siempre hay un porqué.»')),
      ]),
  Tema('gracias', (a, p) => _si(p.carino > 8 && a._favor(p) != null, .42), (a, p) {
        final r = a._favor(p)!;
        return ['«Quería decírtelo desde hace días. ${r.texto}. Eso no lo hace cualquiera.»', '«Me acuerdo mucho de una cosa. ${r.texto}. Gracias.»', '«No soy de dar las gracias.» Mira al suelo. «${r.texto}. Pues eso.»'];
      }, (a, p) => [
        Respuesta('«No fue nada»', () => a._da(p, 5, '«Para ti no. Para mí sí.»', animo: 4)),
        Respuesta('Pedirle que hable bien de ti', () {
          final l = [for (final q in a.adultos) if (q != p && p.con(q.id) > 20) q];
          for (final q in l) {
            a._carino(q, 4);
          }
          return a._da(p, 1, l.isEmpty ? '«Lo haría, pero no me habla nadie.»' : '«Eso está hecho.» Esa noche se lo cuenta a ${l.length == 1 ? l.first.nombre : '${l.length} personas'}.');
        }, sub: 'Se lo contará a su gente'),
      ]),
  Tema('aviso', (a, p) => _si(p.carino > 38 && a.enemigos.any((q) => q != p && (q.charlado['sabido'] ?? -9) < a.dia - 6), .86), (a, p) {
        final q = a.enemigos.firstWhere((q) => q != p && (q.charlado['sabido'] ?? -9) < a.dia - 6);
        return ['«Tengo que contarte una cosa. ${q.nombre} va diciendo por ahí que contigo no llegamos a la primavera.»', '«No me gusta ser quien lo cuenta, pero ${q.nombre} te la está guardando.»', '«Vigila a ${q.nombre}. Y no me preguntes cómo lo sé.»'];
      }, (a, p) {
        final q = a.enemigos.firstWhere((q) => q != p && (q.charlado['sabido'] ?? -9) < a.dia - 6), r = a._agravio(q);
        return [
          Respuesta('Preguntar qué le pasa', () {
            q.charlado['sabido'] = a.dia;
            return a._da(p, 4, r == null ? '«No lo sé. Pregúntaselo.»' : '«Lo de siempre. ${r.texto}. No se lo quita de la cabeza.»');
          }),
          Respuesta('Poner vigilancia', () {
            q.charlado['sabido'] = a.dia;
            a.vigila(q);
            return a._da(p, 2, '«Bien. Que no se note.» Si intenta algo, le pillarán.');
          }, sub: 'Ocho días con un ojo encima'),
          Respuesta('Pedirle que medie', () {
            q.charlado['sabido'] = a.dia;
            final bien = p.con(q.id) > -10 && a._pasa(.5);
            a._carino(q, bien ? 15 : 0);
            return bien ? '«Lo intento.» Al día siguiente, ${q.nombre} te saluda con la barbilla. Es un principio.' : '«A mí no me escucha.»';
          }),
        ];
      }, cada: 5),
  Tema('ley', (a, p) => _si(a._leyMala(p) != null, .46), (a, p) {
        final l = a._leyMala(p)!, o = _min(a.opcion(l).nombre);
        return ['«Lo de «$o» no puede seguir así. A mí me está costando mucho.»', '«Entiendo que mandar es difícil. Pero «$o»… ¿de verdad hace falta?»', '«¿A quién se le ocurrió lo de «$o»? Ah, sí. A ti.»'];
      }, (a, p) {
        final l = a._leyMala(p)!;
        return [
          Respuesta('Prometer cambiarla', () => a._prometo(p, 'ley', 8, l.index * 10 + a.ley(l)), sub: '${l.nombre}. Hasta el día ${a.cuando(a.dia + 8)}', promete: true),
          Respuesta('Explicar por qué existe', () => a._da(p, p.orden > .55 || p.es(Rasgo.leal) ? 6 : 1, p.orden > .55 || p.es(Rasgo.leal) ? '«Visto así…» No le gusta, pero lo entiende.' : '«Te he escuchado. Ahora escúchame tú.»')),
          Respuesta('«La ley es la ley»', () => a._da(p, -5, '«Las leyes las escribe alguien.»')),
        ];
      }),
  Tema('gobierno', (a, p) => _si(a._gusta(p, a.gobierno.o) < -.25, .4), (a, p) => switch (a.gobierno) {
        Gobierno.democracia => ['«Tanto votar, tanto votar. Aquí hace falta alguien que decida.»', '«Las asambleas son muy bonitas. Y muy largas.»', '«Si vota todo el mundo, ¿quién tiene la culpa?»'],
        Gobierno.dictadura => ['Mira a los lados antes de hablar. «¿Volveremos a votar algún día?»', '«Yo te aprecio. Pero no me gusta que nadie mande sin preguntar.»', '«¿Puedo hablar? ¿O me va a costar tres días?»'],
        Gobierno.comunismo => ['«Trabajo el doble que otros y ceno lo mismo.»', '«Lo de compartir está bien. Lo del plan me quita el sueño.»', '«Todo es de todos. Menos las decisiones.»'],
      }, (a, p) => [
        Respuesta('Pedirle que siga hablando', () => a._da(p, 8, 'Se suelta. Tiene razón en más cosas de las que te gustaría.', recuerdo: 'Pudo decirte lo que piensa', apoyo: 6)),
        Respuesta('Defender lo que haces', () => a._da(p, 0, '«Ya. No esperaba otra cosa.»')),
        Respuesta('Advertirle', () {
          p.miedo = min(100, p.miedo + 12);
          return a._da(p, -9, '«No he dicho nada.»');
        }),
      ]),
  // ---- Su gente
  Tema('rival', (a, p) => _si(a._rivalDe(p) != null, .5), (a, p) {
        final q = a._rivalDe(p)!;
        return ['«O ${q.nombre} o yo. No aguanto más en la misma mesa.»', '«Lo he intentado con ${q.nombre}, te lo juro. No hay manera.»', '«Dile a ${q.nombre} que no me dirija la palabra.»'];
      }, (a, p) {
        final q = a._rivalDe(p)!;
        return [
          Respuesta('Sentarles a hablar', () {
            final bien = a._pasa(.35 + (p.carino + q.carino) / 260 + a.animo / 400);
            a._trato(p, q, bien ? 38 : -6);
            if (bien) {
              for (final x in [p, q]) {
                a.recuerda(x, 'Hizo las paces delante de ti', apoyo: 6, animo: 6);
              }
            }
            return a._da(p, 4, bien ? 'Media hora de gritos. Luego, silencio. Luego, ${q.nombre} le pasa el pan.' : 'Acaban peor que empezaron. Al menos lo has intentado.');
          }, sub: 'Funciona más si te aprecian los dos'),
          Respuesta('Darle la razón', () {
            a._carino(q, -7);
            a.recuerda(q, 'Te pusiste de parte de ${p.nombre}', apoyo: -5, con: p.id);
            return a._da(p, 9, '«Menos mal que alguien lo ve.» ${q.nombre} se va a enterar.');
          }, sub: 'A ${q.nombre} no le hará gracia'),
          Respuesta('«Arregladlo entre vosotros»', () => a._da(p, -1, '«Eso haremos.» No suena bien.')),
        ];
      }, cada: 7),
  Tema('amor', (a, p) => _si(a._leGusta(p) != null, .5), (a, p) {
        final q = a._leGusta(p)!;
        return ['«¿Tú crees que ${q.nombre}…? Nada. Déjalo.» Pero no lo deja.', '«Cuando ${q.nombre} se ríe, se me olvida el frío. ¿Eso es normal?»', '«Como le cuentes esto a alguien, te echo a los muertos. Me gusta ${q.nombre}.»'];
      }, (a, p) {
        final q = a._leGusta(p)!;
        return [
          Respuesta('«Díselo esta noche»', () {
            a._trato(p, q, 26);
            return a._da(p, 8, 'Se pone como un tomate. «¿Esta noche? ¿Esta?»', animo: 6);
          }, sub: 'Puede salir bien'),
          Respuesta('Hablarle bien a ${q.nombre}', () {
            a._trato(p, q, 16);
            a._carino(q, 2);
            return a._da(p, 9, '«¿Harías eso?» Ya lo estás haciendo.', animo: 4);
          }),
          Respuesta('«No es momento para eso»', () => a._da(p, -5, '«¿Y cuándo es momento?»', animo: -4)),
        ];
      }, cada: 6),
  Tema('pareja', (a, p) => _si(a._mem(p, 'Empezó a vivir con', .5) != null, .44), (a, p) {
        final q = a.persona(p.pareja)?.nombre ?? 'esa persona';
        return ['«Desde que estoy con $q, las noches son más cortas.»', '«¿Se me nota? Con $q se me nota todo.»', '«$q ronca. No lo cambiaría por nada.»'];
      }, (a, p) => [
        Respuesta('Alegrarte', () => a._da(p, 7, '«Que sepas que te toca bailar en la fiesta.»', animo: 6)),
        Respuesta('Pedir que te inviten a cenar', () {
          final q = a.persona(p.pareja);
          if (q != null) a._carino(q, 5);
          return a._da(p, 7, 'Cena para tres. Poca comida y mucha conversación.', animo: 4);
        }),
      ]),
  Tema('nace', (a, p) => _si(a._mem(p, 'Nació', .45) != null, .56), (a, p) {
        final q = a._quien(a._mem(p, 'Nació', .45));
        return ['«$q ha dormido cuatro horas seguidas. Es un milagro.»', '«¿Quieres coger a $q? Con cuidado, que se mueve.»', '«Nacer aquí. Con lo grande que es el mundo.» Pero no deja de mirar a $q.'];
      }, (a, p) => [
        Respuesta('Coger a la criatura', () => a._da(p, 9, 'Te agarra un dedo con una fuerza increíble.', animo: 6)),
        Respuesta('Prometer que habrá escuela', () => a._prometo(p, 'escuela', 14), sub: 'Antes del día ${a.cuando(a.dia + 14)}', promete: true),
      ]),
  Tema('soledad', (a, p) => _si(p.pareja < 0 && !p.trato.values.any((t) => t > 38), .4), (a, p) => ['«Aquí todo el mundo tiene a alguien. Yo tengo la estufa.»', '«A veces hablo con las gallinas. Escuchan bastante bien.»', '«No necesito a nadie.» Lo dice demasiado rápido.'], (a, p) => [
        Respuesta('Sentarle a cenar con más gente', () {
          final l = [for (final q in a.adultos) if (q != p && q.carino > -10) q]..sort((x, y) => y.carino.compareTo(x.carino));
          for (final q in l.take(2)) {
            a._trato(p, q, 24);
          }
          return a._da(p, 9, l.isEmpty ? 'Cenáis a solas. También vale.' : 'Con ${l.take(2).map((q) => q.nombre).join(' y ')} acaba contando un chiste. Malísimo.', animo: 8);
        }),
        Respuesta('Prometer que volverás', () => a._prometo(p, 'visita', 4, a.dia), sub: 'Hablar otra vez antes de cuatro días', promete: true),
      ]),
  Tema('hijo_sabe', (a, p) => _si(a._hijos(p).any((h) => h.menor) && a.cuantos(Oficio.educador) > 0, .24), (a, p) {
        final h = a._hijos(p).firstWhere((h) => h.menor).nombre;
        return ['«$h ya sabe leer el cartel de la puerta. Pone «no abrir».»', '«$h me ha corregido una suma esta mañana. ¡A mí!»', '«Mira, eso de la escuela no lo haces mal.»'];
      }, (a, p) => [
        Respuesta('Decirle que es mérito suyo', () => a._da(p, 6, 'Se le escapa una sonrisa de oreja a oreja.', animo: 4)),
        Respuesta('Preguntar qué más hace falta', () => a._da(p, 5, '«Tiza. Siempre hace falta tiza.»', animo: 2)),
      ]),
  Tema('escuela', (a, p) => _si(!a.hay(Edificio.escuela) && a._hijos(p).any((h) => h.menor), .3), (a, p) => ['«Los pequeños pasan el día en la nieve. Algo habrá que hacer con ellos.»', '«Me gustaría que mis hijos supieran algo más que correr.»', '«Van a crecer sabiendo afilar palos y nada más.»'], (a, p) => [
        Respuesta('Prometer una escuela', () => a._prometo(p, 'escuela', 14), sub: 'La levantará la gente si hay material', promete: true),
        Respuesta('Pedirle que les enseñe', () {
          for (final h in a._hijos(p)) {
            if (p.oficio != null) h.mana[p.oficio!] = min(1.3, h.sabe(p.oficio!) + .12);
          }
          return a._da(p, 5, '«¿Yo?» Esa tarde les explica lo que sabe.', animo: 3);
        }, sub: 'Aprenderán su oficio'),
      ]),
  // ---- El trabajo y la aldea
  Tema('gusta_oficio', (a, p) => _si(p.oficio != null && p.oficio == p.prefiere, .3), (a, p) {
        final l = a.loQueSabe(p), o = _min(p.oficio!.nombre);
        return ['«Lo mío es esto: $o. ${l.isEmpty ? 'No sabría estar en otro sitio' : 'Le he cogido el truco'}.»', '«¿Te enseño cómo se hace? Mira, mira.»', '«Se me da bien. No lo digo yo, lo dice el almacén.»'];
      }, (a, p) => [
        Respuesta('Pedirle que te enseñe', () {
          final o = p.oficio!, m = maneras.containsKey(o) ? a.mejorManera(p, o) : -1;
          if (m >= 0) (a.yo.maneras[a._clave(o, m)] ??= Creencia()).oye(a.creencia(p, o, m), .8);
          return a._da(p, 8, m < 0 ? 'Te explica un montón de cosas. Te quedas con la mitad.' : '«El secreto es hacerlo ${maneras[o]![m]}.» Ahora también lo sabes tú.', animo: 4);
        }, sub: 'Podrás enseñárselo a otras personas'),
        Respuesta('Decirle que se nota', () => a._da(p, 6, 'Hincha el pecho. Mañana trabajará el doble.', animo: 5)),
      ]),
  Tema('maestro', (a, p) => _si(p.maestro >= 0 && a.persona(p.maestro) != null, .28), (a, p) {
        final q = a.persona(p.maestro)!.nombre;
        return ['«Estoy aprendiendo mucho de $q. Mira y calla, me dice.»', '«$q tiene una paciencia conmigo… Yo no la tendría.»', '«$q se cree que lo sabe todo. Lo malo es que es verdad.»'];
      }, (a, p) {
        final q = a.persona(p.maestro)!;
        return [
          Respuesta('Animarle a seguir', () {
            p.mana[p.oficio ?? Oficio.hogar] = min(1.8, p.sabe(p.oficio ?? Oficio.hogar) + .06);
            return a._da(p, 6, '«A ver si un día le gano.»', animo: 3);
          }),
          Respuesta('Darle las gracias a ${q.nombre}', () {
            a._carino(q, 6);
            a._trato(p, q, 8);
            return a._da(p, 3, '${q.nombre} hace como que no le importa. Le importa.');
          }),
        ];
      }),
  Tema('obra', (a, p) => _si((a.meta?.quien ?? -1) == p.id, .5), (a, p) {
        final m = a.meta!;
        return ['«Hay que levantar una cosa: ${_min(m.nombre)}. ${m.por}.»', '«Lo he pensado bien. ${m.por}. ¿Y si hacemos ${_min(m.nombre)}?»', '«${m.por}. ¿Lo hacemos ya o esperamos a que se caiga el cielo?»'];
      }, (a, p) {
        final m = a.meta!;
        return [
          Respuesta('«Buena idea. Adelante»', () => a._da(p, 9, '${a.loQueFalta(m)} «Yo me encargo de convencer al resto.»', animo: 6)),
          Respuesta('Preguntar qué hace falta', () => a._da(p, 4, a.loQueFalta(m))),
          Respuesta('«Ahora no»', () => a._da(p, -3, '«Pues cuando nieve dentro, me avisas.»')),
        ];
      }, cada: 5),
  Tema('invento', (a, p) => _si(p.oficio == Oficio.inventor && a.posibles.isNotEmpty, .4), (a, p) => ['«Estoy a punto de dar con algo. ¿Hacia dónde tiro?»', '«¡Tengo una idea! Bueno, tengo cuatro. ¿Cuál te hace más falta?»', '«Necesito saber qué quieres. Leer mentes aún no lo he inventado.»'], (a, p) => [
        for (final (r, t) in const [(Rama.comida, 'Que nadie pase hambre'), (Rama.defensa, 'Que no entren'), (Rama.salud, 'Que nadie enferme'), (Rama.vida, 'Vivir mejor')])
          if (a.posibles.any((i) => i.rama == r))
            Respuesta(t, () {
              a.mira = r;
              a.saber += .6;
              return a._da(p, 6, '«Vale. Ya sé por dónde ir.» Se va hablando a solas.', animo: 4);
            }, sub: 'Se buscará por ahí'),
      ]),
  Tema('veda', (a, p) => _si(a.caza < .48 && (p.oficio == Oficio.cazador || p.oficio == Oficio.carnicero || p.es(Rasgo.curioso)) && (a.marcas['veda'] ?? 0) <= a.dia, .6), (a, p) => ['«He andado tres horas y no he visto ni una huella. Estamos vaciando el bosque.»', '«Los ciervos ya no bajan al arroyo. Los lobos sí. Eso no es buena señal.»', '«Sigue así y cenaremos lobo. O nos cenarán ellos.»'], (a, p) => [
        Respuesta('Dejar descansar el bosque', () {
          a.marcas['veda'] = a.dia + 7;
          a.organiza();
          return a._da(p, 7, '«Una semana. Con eso vuelven.» Mientras, a pescar.');
        }, sub: 'Siete días de poca caza y más pesca'),
        Respuesta('Seguir cazando', () => a._da(p, -2, '«Tú sabrás. Yo ya lo he dicho.»')),
      ], cada: 6),
  Tema('ventisca', (a, p) => _si(a.ventisca, .4), (a, p) => ['«He atado una cuerda de la puerta al almacén. Por si acaso.»', '«Hoy no sale nadie. Hoy se cuentan historias.»', '«Si alguien sale con esto, que no cuente conmigo para buscarle.»'], (a, p) => [
        Respuesta('Contar una historia', () => a._da(p, 7, 'Al final hay seis personas escuchando. Exageras un poco el final.', animo: 6)),
        Respuesta('Repasar las cuerdas a su lado', () => a._da(p, 6, 'Dos nudos más. Ahora sí.', animo: 2)),
      ]),
  Tema('muro', (a, p) => _si(a._mem(p, 'Defendió el muro', .6) != null, .4), (a, p) => ['«Anoche les vi los ojos. Estaban así de cerca.»', '«Aguantamos. No sé cómo, pero aguantamos.»', '«¿Y tú dónde estabas mientras tanto?»'], (a, p) => [
        Respuesta('«Gracias a ti ha dormido la aldea»', () => a._da(p, 8, 'No contesta. Pero anda con la cabeza alta el resto del día.', animo: 6)),
        Respuesta('Preguntar qué hace falta', () => a._da(p, 6, a.mejorArma == Arma.palo ? '«Algo mejor que un palo.»' : '«Más flechas y menos noches.»')),
        if (a.muro.any((t) => t.vida < .4)) Respuesta('Prometer arreglar el muro', () => a._prometo(p, 'muro', 4), promete: true, sub: 'Hay tramos a punto de caer'),
      ]),
  Tema('crece', (a, p) => _si(a._mem(p, 'Visteis crecer', .5) != null, .34), (a, p) => ['«¿Te acuerdas de cuando esto eran cuatro tiendas?»', '«Hoy he salido a la puerta solo para mirarla. ${a.etapa.nombre}. Suena bien.»', '«No está mal. Para lo que era.»'], (a, p) => [
        Respuesta('«Esto lo habéis hecho vosotros»', () => a._da(p, 7, '«Y tú algo habrás hecho también.»', animo: 5)),
        Respuesta('«Y lo que queda»', () => a._da(p, 5, '«Pues venga, que se va la luz.»', animo: 3)),
      ]),
  Tema('fiesta', (a, p) => _si(a.puedeFiesta && a.animo < 62 && a.dia > 5, .34), (a, p) => ['«Hace mucho que aquí no se canta.»', '«Con un poco de música, esto sería otra cosa. ¿Y si…?»', '«Estamos vivos y parecemos un entierro.»'], (a, p) => [
        Respuesta('Prometer una fiesta', () => a._prometo(p, 'fiesta', 5), sub: 'Cuesta ${a.costeFiesta.round()} raciones. Está en Leyes', promete: true),
        Respuesta('Celebrarla esta noche', () {
          a.fiesta();
          return a._da(p, 9, '«¿Esta noche?» Ya está buscando la guitarra.', animo: 5);
        }, sub: 'Cuesta ${a.costeFiesta.round()} raciones'),
        Respuesta('«No está la cosa para fiestas»', () => a._da(p, -2, '«Pues por eso.»')),
      ]),
  Tema('voto', (a, p) => _si(a.gobierno == Gobierno.democracia && (a.marcas['eleccion'] ?? 99) - a.dia < 4, .5), (a, p) => ['«Vienen elecciones. Todavía no sé qué hacer.»', '«La gente habla de ti. Y no todo es malo.»', '«A ver qué cuentas esta vez para que te votemos.»'], (a, p) => [
        Respuesta('Pedirle el voto', () {
          p.apoyo = (p.apoyo + p.carino / 5).clamp(0, 100);
          return a._da(p, p.carino > 20 ? 1 : -2, p.carino > 20 ? '«Ya lo tenías.»' : '«Me lo pensaré.»');
        }, sub: 'Cuenta lo que te aprecie'),
        Respuesta('«Vota lo que creas mejor»', () {
          p.palabra.media = min(1, p.palabra.media + .1);
          return a._da(p, 7, '«Eso no me lo había dicho nadie.»', recuerdo: 'No le pediste el voto', apoyo: 5);
        }),
      ]),
  Tema('vecinas', (a, p) => _si(a.vecinas.any((v) => v.conocida && !v.caida), .22), (a, p) {
        final v = a.vecinas.firstWhere((v) => v.conocida && !v.caida);
        return ['«¿Es verdad que en ${v.nombre} tienen pan blanco?»', '«Me gustaría ver ${v.nombre} alguna vez. Solo por ver otras caras.»', '«La gente de ${v.nombre} no me da buena espina.»'];
      }, (a, p) {
        final v = a.vecinas.firstWhere((v) => v.conocida && !v.caida);
        return [
          Respuesta('Contarle lo que sabes', () => a._da(p, 5, '«${v.lider}, ¿eh? Tiene nombre de mandar.»', animo: 3)),
          Respuesta('Preguntar qué haría', () => a._da(p, 6, p.es(Rasgo.miedoso) || p.es(Rasgo.envidioso) ? '«Contar las flechas y cerrar bien.»' : '«Llevarles algo. Se habla mejor con algo en la mano.»', animo: 2)),
        ];
      }),
  // ---- Cosas de cada cual
  Tema('sueno', (a, p) => _si((p.id * 7 + a.dia) % 6 == 0, .2), (a, p) => ['«He soñado que hacía calor. Me he despertado de mal humor.»', '«Anoche soñé con mi cocina de antes. Hasta olía a café.»', '«He soñado que eras una cabra. Mandabas igual.»'], (a, p) => [
        Respuesta('Reírte', () => a._da(p, 6, 'Os reís más de lo que tenía gracia. Hacía falta.', animo: 5)),
        Respuesta('Contar qué soñaste tú', () => a._da(p, 7, '«¿Un barco? Aquí el único barco es el de pescar, y hace agua.»', animo: 3)),
      ]),
  Tema('gallinas', (a, p) => _si(a.enCasa(Especie.gallina) > 0 && (p.id + a.dia) % 4 == 0, .2), (a, p) => ['«La gallina gorda me ha mirado raro. Trama algo.»', '«Les he puesto nombre a las gallinas. Sé que no debería.»', '«Un huevo entero para una persona. ¿Te acuerdas de eso?»'], (a, p) => [
        Respuesta('Preguntar los nombres', () => a._da(p, 7, '«Generala, Croqueta y la Otra. La Otra no se deja.»', animo: 5)),
        Respuesta('«Que no falten los huevos»', () => a._da(p, 2, '«Eso díselo a ellas.»')),
      ]),
  Tema('ronca', (a, p) => _si(a.hora < 13 && a.gente.any((q) => q.id != p.id && q.hogar == p.hogar && p.techo) && (p.id * 3 + a.dia) % 5 == 0, .22), (a, p) {
        final q = a.gente.firstWhere((q) => q.id != p.id && q.hogar == p.hogar).nombre;
        return ['«$q ronca como un oso. Esta noche casi salgo a dormir con los zombis.»', '«Dormir con $q es dormir con una sierra. Y encima dice que no.»', '«¿Hay sitio en tu tienda? Es por $q. No preguntes.»'];
      }, (a, p) => [
        Respuesta('Recomendar tapones de lana', () => a._da(p, 6, '«Lana en las orejas. Llevas media vida mandando para esto, ¿eh?»', animo: 4)),
        Respuesta('«Al menos ahuyenta a los muertos»', () => a._da(p, 7, 'Se ríe tan fuerte que se gira media plaza.', animo: 5)),
      ]),
  Tema('sopa', (a, p) => _si(a.comida > a.gastoComida * 2 && (p.id * 5 + a.dia) % 6 == 0, .2), (a, p) => ['«La sopa de hoy sabía a algo. No sé a qué, pero a algo.»', '«Llevamos dos semanas con lo mismo. Mi abuela lloraría.»', '«Si alguien vuelve a echar piñas a la sopa, me voy con los del bosque.»'], (a, p) => [
        Respuesta('Pedir su receta', () => a._da(p, 7, '«Cebolla, paciencia y no mirar mucho lo que cae dentro.»', animo: 4)),
        Respuesta('«Hay quien no come»', () => a._da(p, p.es(Rasgo.generoso) ? 4 : -3, p.es(Rasgo.generoso) ? '«Tienes razón. Mañana llevo un cuenco a quien lo necesite.»' : '«Ya. Siempre hay quien no come.»')),
      ]),
  Tema('antes', (a, p) => _si(p.edad > 30 && (p.id * 11 + a.dia) % 7 == 0, .22), (a, p) => ['«Yo antes vendía seguros. Mírame ahora, con las botas llenas de barro.»', '«¿Sabes lo que echo de menos? Quejarme del tráfico.»', '«Tenía un perro que se llamaba Lunes. No sé por qué me acuerdo hoy.»'], (a, p) => [
        Respuesta('Escuchar hasta el final', () => a._da(p, 8, 'Habla un buen rato. Cuando acaba, parece más ligera la tarde.', animo: 6)),
        Respuesta('«Ahora haces falta de verdad»', () => a._da(p, 6, '«Pues mira, eso sí que no me lo dijeron nunca en la oficina.»', animo: 4, apoyo: 2)),
      ]),
  Tema('muneco', (a, p) => _si(!a.verde && (p.id + a.dia * 2) % 7 == 0, .2), (a, p) => ['«Alguien le ha puesto tu cara al muñeco de nieve. Yo no he sido.»', '«El muñeco de nieve lleva aquí más que algunos y se queja menos.»', '«He saludado al muñeco pensando que era la guardia. Dos veces.»'], (a, p) => [
        Respuesta('Ir a verlo', () => a._da(p, 7, 'Se te parece. Sobre todo la nariz. Le ponéis una bufanda.', animo: 5)),
        Respuesta('«Que haga guardia, entonces»', () => a._da(p, 6, '«Pues peor que ${a.adultos.where((q) => q.id != p.id).firstOrNull?.nombre ?? 'yo'} no lo haría.» Miráis alrededor, por si acaso.', animo: 4)),
      ]),
  Tema('perro', (a, p) => _si(a.perroDe(p.id) != null, .3), (a, p) {
        final b = a.perroDe(p.id)!.nombre;
        return ['«$b me ha robado un calcetín. El bueno.»', '«$b sabe cuándo estoy mal. No me preguntes cómo.»', '«Este bicho come más que yo.» $b le mira con adoración.'];
      }, (a, p) => [
        Respuesta('Acariciar a ${a.perroDe(p.id)!.nombre}', () => a._da(p, 8, 'Panza arriba en dos segundos. No tiene ninguna dignidad.', animo: 5)),
        Respuesta('Darle un hueso', () {
          a.comida = max(0, a.comida - 1);
          return a._da(p, 10, 'Ya tienes a dos que te siguen por la aldea.', animo: 5);
        }, sub: 'Cuesta 1 ración'),
      ], menor: null),
  Tema('gusto', (a, p) => _si(!p.sabes && p.carino > 6, .3), (a, p) => [
        switch (a.gusto(p)) {
          Regalo.dulce => '«¿Sabes qué echo de menos? El azúcar. El azúcar y las persianas.»',
          Regalo.talla => '«Mi abuela tallaba pájaros de madera. Daría lo que fuera por tener uno.»',
          Regalo.amuleto => '«Tenía un colgante de hierro que me daba suerte. Lo perdí al venir.»',
          Regalo.infusion => '«Antes de todo esto, me tomaba una infusión mirando llover. Eso era vida.»',
        },
      ], (a, p) => [
        Respuesta('Quedarte con el dato', () {
          p.sabes = true;
          return a._da(p, 5, 'Ya sabes qué regalarle: ${_min(a.gusto(p).nombre)}.');
        }),
        Respuesta('Contarle qué echas de menos tú', () {
          p.sabes = true;
          return a._da(p, 8, 'Os quedáis en silencio, cada cual en su recuerdo. Ya sabes qué regalarle: ${_min(a.gusto(p).nombre)}.', animo: 3);
        }),
      ]),
  Tema('recuerda', (a, p) => _si(p.vida.isNotEmpty && a.dia > 9, .34), (a, p) {
        final (d, t) = p.vida[(a.dia * 7 + p.id) % p.vida.length];
        return ['«¿Te acuerdas del día ${a.cuando(d)}?» ${t.contains('Perdió') ? 'Lo dice mirando a otro lado' : 'Parece que hace años'}. $t.', '«El día ${a.cuando(d)} no se me va de la cabeza.» $t. «Ni para bien ni para mal. Solo me acuerdo.»', '«Día ${a.cuando(d)}.» Hace una pausa. $t. «¿Ves como sí me acuerdo de las cosas?»'];
      }, (a, p) => [
        Respuesta('Recordarlo a la vez', () => a._da(p, 7, 'Cada cual lo cuenta distinto. Seguramente las dos versiones son verdad.', animo: 4)),
        Respuesta('«Mejor mirar adelante»', () => a._da(p, p.es(Rasgo.alegre) ? 4 : 1, '«Adelante, sí. Pero sin olvidar.»')),
      ], cada: 9),
  Tema('primavera', (a, p) => _si(a.diaInv > 22 && !a.verde, .26), (a, p) => ['«¿Qué es lo primero que harás en primavera? Yo, quitarme las botas.»', '«Cuando se rompa el hielo, voy a meter los pies en el lago. Aunque me muera de frío.»', '«Primavera. Ya veremos quién la ve.»'], (a, p) => [
        Respuesta('Contarle tu plan', () => a._da(p, 7, '«Me gusta. ¿Puedo ir?»', animo: 5)),
        Respuesta('«Primero hay que llegar»', () => a._da(p, p.es(Rasgo.grunon) || p.orden > .6 ? 5 : 0, '«En eso estamos.»')),
      ]),
  Tema('vieja', (a, p) => _si(p.mayor, .36), (a, p) => ['«En el invierno grande, cuando yo no llegaba a la mesa, se pescaba de otra manera.»', '«Ven, siéntate. Que a mi edad las historias caducan.»', '«Nadie pregunta a la gente mayor. Y así os va.»'], (a, p) => [
        Respuesta('Escuchar la historia entera', () {
          final o = a._uno([Oficio.pescador, Oficio.cazador, Oficio.lenador, Oficio.cantero]), m = [0, 1, 2, 3].reduce((x, y) => a.valeManera(o, x) > a.valeManera(o, y) ? x : y);
          a.yo
            ..ocupado = a.paso + pasosPorHora
            ..maneras[a._clave(o, m)] = Creencia(1.35, 4);
          return a._da(p, 10, 'Dura una hora y tiene tres finales. Pero en medio hay oro: en ${_min(o.nombre)}, lo bueno es hacerlo ${maneras[o]![m]}.', animo: 9);
        }, sub: 'Una hora. Puede que aprendas algo'),
        Respuesta('Prometer que volverás', () => a._prometo(p, 'visita', 4, a.dia), promete: true, sub: 'Hablar otra vez antes de cuatro días'),
      ], cada: 7),
  Tema('tu_herida', (a, p) => _si(a.yo.salud < 60 && p.carino > -10, .5), (a, p) => ['«Tienes mala cara. ¿Has comido?»', '«Siéntate ahora mismo. No es una pregunta.»', '«Si te mueres tú, ¿a quién le echamos la culpa?»'], (a, p) => [
        Respuesta('Dejarte cuidar', () {
          a.yo.salud = min(100, a.yo.salud + 30);
          return a._da(p, 8, 'Caldo, manta y bronca. En ese orden.', animo: 4);
        }, sub: 'Recuperas salud'),
        Respuesta('«No es nada»', () => a._da(p, 0, '«Eso dice todo el mundo.»')),
      ]),
  Tema('enfermeria', (a, p) => _si(!a.hay(Edificio.enfermeria) && a.gente.where((q) => q.enferma).length > 1, .44), (a, p) => ['«Tenemos gente con fiebre en las tiendas. Eso se contagia.»', '«Ayer cuidé a tres. No tengo más manos.»', '«Curar en el suelo no es curar.»'], (a, p) => [
        Respuesta('Prometer una enfermería', () => a._prometo(p, 'enfermeria', 9), promete: true, sub: 'Antes del día ${a.cuando(a.dia + 9)}. Sube Obras'),
        Respuesta('Ayudar esa tarde', () {
          for (final q in a.gente.where((q) => q.enferma).take(3)) {
            q.salud = min(100, q.salud + 6);
            a._carino(q, 4);
          }
          return a._da(p, 8, 'Agua, paños y paciencia. Lo agradecen con la mirada.', animo: 3);
        }),
      ]),
  Tema('causa', (a, p) => _si(p.bando != null && a.conocidas.any((f) => f.bando == p.bando), .32), (a, p) {
        final f = a.faccion(p.bando)!, b = f.bando;
        return ['«En ${b.nombre} no queremos hacerte daño. Queremos que escuches.»', '«${b.texto}. ¿Tan raro te parece?»', '«Dicen que ${b.nombre} somos un problema. El problema ya estaba.»'];
      }, (a, p) {
        final f = a.faccion(p.bando)!;
        return [
          Respuesta('Preguntar qué piden', () {
            f.trato = min(100, f.trato + 4);
            final d = a.desea(f.bando);
            return a._da(p, 6, d == null ? '«Ahora mismo, que sigas así.»' : '«${d.$1.opciones[d.$2].nombre}. Eso pedimos.»');
          }, sub: '${f.bando.nombre} lo sabrá'),
          Respuesta('Pedirle que lo deje', () {
            final bien = p.carino > 45;
            if (bien) p.bando = null;
            return a._da(p, bien ? -2 : -8, bien ? '«Por ti. Solo por ti.» Se quita el pañuelo.' : '«No me conoces.»');
          }, sub: p.carino > 45 ? 'Puede que lo haga por ti' : 'No tenéis tanta confianza'),
        ];
      }),
  Tema('anima', (a, p) => _si(p.animo > 72 && p.carino > -5, .2), (a, p) => ['«Hoy me he despertado con ganas de todo. No sé qué me pasa.»', '«¡Qué bien huele la olla! Quédate, que hay para ti.»', '«No te acostumbres, pero hoy estoy de buenas.»'], (a, p) => [
        Respuesta('Aprovechar y charlar', () => a._da(p, 6, 'Se os va el rato sin daros cuenta.', animo: 3)),
        Respuesta('Pedirle que anime a alguien', () {
          final l = [...a.gente]..sort((x, y) => x.animo.compareTo(y.animo)), q = l.firstWhere((q) => q != p, orElse: () => p);
          q.animo = min(100, q.animo + 12);
          a._trato(p, q, 12);
          return a._da(p, 4, 'Al rato oyes reír a ${q.nombre}.');
        }, sub: 'Irá a ver a quien esté peor'),
      ]),
  Tema('triste', (a, p) => _si(p.animo < 47, .38), (a, p) => ['«No me pasa nada.» Pasa todo.', '«Hoy no tengo un buen día. Ni ayer. Ni el anterior.»', '«¿Para qué hacemos todo esto?»'], (a, p) {
        final r = a.razonesAnimo(p).where((x) => x.$2 < -2).firstOrNull;
        return [
          Respuesta('Preguntar qué le pesa', () => a._da(p, 9, r == null ? 'Se encoge de hombros. Pero no se va.' : 'Le cuesta decirlo. Es esto: ${_min(r.$1)}.', animo: 8)),
          Respuesta('Darle la tarde libre', () {
            p.carga = 0;
            return a._da(p, 8, '«¿Y qué hago yo con una tarde?» Dormir, sobre todo.', animo: 10, recuerdo: 'Le diste una tarde libre', apoyo: 4);
          }),
          Respuesta('«Anímate»', () => a._da(p, -3, '«Ah, claro. No se me había ocurrido.»')),
        ];
      }, cada: 5),
  Tema('trabaja_mal', (a, p) => _si(p.oficio != null && maneras.containsKey(p.oficio) && a.leEnsenas(p) >= 0, .5), (a, p) => ['«No doy más de mí. Debo de estar haciendo algo mal.»', '«Vuelvo cada día con menos que el resto. Me da vergüenza.»', '«Si sabes hacerlo mejor, ahí tienes la herramienta.»'], (a, p) {
        final k = a.leEnsenas(p);
        return [
          Respuesta('Enseñarle lo que sabes', () {
            a.ensena(p);
            return '«${maneras[p.oficio]![k][0].toUpperCase()}${maneras[p.oficio]![k].substring(1)}. Nunca se me habría ocurrido.» Mañana lo prueba.';
          }, sub: 'Hacerlo ${maneras[p.oficio]![k]}'),
          Respuesta('Decirle que lo hace bien', () => a._da(p, 4, 'No se lo cree, pero lo agradece.', animo: 3)),
        ];
      }, cada: 6),
  // ---- Los pequeños
  Tema('p_morir', (a, p) => _si(p.miedo > 26 || a.muertos > 2, .5), (a, p) => ['«¿Nos vamos a morir?»', '«¿Los muertos tienen frío?»', '«Si vienen, yo tengo un palo.»'], (a, p) => [
        Respuesta('«Mientras yo esté aquí, no»', () {
          p.miedo = max(0, p.miedo - 20);
          return a._da(p, 10, 'Te mira muy en serio. «Vale.»', animo: 8);
        }),
        Respuesta('Decirle la verdad', () {
          p.miedo = max(0, p.miedo - 8);
          return a._da(p, 8, '«Ya lo sabía. Quería ver si me mentías.»');
        }),
      ], menor: true),
  Tema('p_perro', (a, p) => _si(a.perroDe(p.id) == null && p.edad > 5, .4), (a, p) => ['«Yo quiero un perro. Le pondría Señor Bigotes.»', '«Hay un perro en el bosque. Le he visto. ¿Puede vivir aquí?»', '«Si tuviera un perro, haría los deberes.»'], (a, p) => [
        Respuesta('Prometer un perro', () => a._prometo(p, 'perro', 9), promete: true, sub: 'Hay que ganarse al del bosque con comida'),
        Respuesta('Llevarle a ver las gallinas', () => a._da(p, 7, 'Les pone nombre a todas. A todas el mismo.', animo: 6)),
        Respuesta('«Ya veremos»', () => a._da(p, -2, '«Eso es que no.»')),
      ], menor: true),
  Tema('p_juega', (a, p) => _si(true, .22), (a, p) => ['«¡Te toca! ¡A que no me pillas!»', '«¿Juegas? Tú eres el zombi.»', '«La gente mayor nunca juega.»'], (a, p) => [
        Respuesta('Jugar', () {
          a.yo.ocupado = a.paso + 3;
          return a._da(p, 11, 'Acabas con nieve hasta en las orejas. Se ha enterado toda la aldea.', animo: 11, recuerdo: 'Jugaste en la nieve a su lado', apoyo: 3);
        }, sub: 'Media hora'),
        Respuesta('«Luego, que tengo trabajo»', () => a._da(p, -3, '«Siempre dices luego.»')),
      ], menor: true, cada: 4),
  Tema('p_ayuda', (a, p) => _si(p.edad > 8, .26), (a, p) => ['«Yo ya puedo ayudar. Tengo ${p.edad.floor()} años.»', '«¿Me enseñas a mandar?»', '«Me aburro.»'], (a, p) => [
        Respuesta('Darle un encargo importante', () {
          p.mana[Oficio.hogar] = min(1.3, p.sabe(Oficio.hogar) + .08);
          return a._da(p, 9, 'Vigila la olla como si fuera un tesoro.', animo: 8);
        }),
        Respuesta('Mandarle a la escuela', () => a._da(p, a.cuantos(Oficio.educador) > 0 ? 2 : -1, a.cuantos(Oficio.educador) > 0 ? '«Jo.» Pero va.' : '«Si no hay quien dé clase.»')),
      ], menor: true),
];
