part of 'aldea_reglas.dart';

/// Las otras aldeas por dentro: su gente, lo que te cuentan, lo que se ve al pasear y los tratos.
/// Un tema nuevo es una entrada en `temasAjenos`; algo que pase al llegar, una en `escenasAjenas`.

const nombresAjenos = [
  'Benita', 'Cosme', 'Delfina', 'Eulalia', 'Fermín', 'Gonzalo', 'Hortensia', 'Isidro', 'Jacinta', 'Lorenzo', 'Maruja', 'Néstor', 'Otilia', 'Paco', 'Quino', 'Remedios', 'Saturnino', 'Tecla', 'Urbano', 'Virtudes', 'Wenceslao', 'Ximena', 'Zacarías', 'Perpetua', //
  'Anacleto', 'Basilia', 'Crispín', 'Dorotea', 'Efrén', 'Filomena',
];

/// Algo que pasa cuando estás allí. `hace` recibe lo que contestas y devuelve qué pasa.
class Escena {
  const Escena(this.clave, this.titulo, this.vale, this.texto, this.opciones, this.hace);
  final String clave, titulo;
  final bool Function(Aldea a, Vecina v) vale;
  final String Function(Aldea a, Vecina v) texto;
  final List<(String, String)> opciones;
  final String Function(Aldea a, Vecina v, int i) hace;
}

extension Ajenas on Aldea {
  Vecina? get anfitriona => visita == null || !visita!.esAldea ? null : vecinas[visita!.aldea];
  bool esAjena(Persona p) => anfitriona?.paisanos.contains(p) ?? false;
  void _quiere(Vecina v, double n) => v.trato = (v.trato + n).clamp(-100, 100);

  /// Quien manda y cuatro personas más. Se quedan para siempre: la próxima vez se acordarán de ti.
  void _creaPaisanos(Vecina v) {
    if (v.paisanos.isNotEmpty) return;
    Persona una(double edad, Oficio? o, [String? nombre]) {
      final usados = {for (final x in vecinas) ...x.paisanos.map((p) => p.nombre), ...v.paisanos.map((p) => p.nombre), ...todos.map((p) => p.nombre)};
      final p = _crea(nombre != null ? [nombre] : [for (final n in nombresAjenos) if (!usados.contains(n)) n], edad)
        ..oficio = o
        ..carino = v.trato * .35 + z.nextInt(11) - 5
        ..animo = 35 + v.riqueza * .4
        ..hambre = v.riqueza < 30 ? 40 : 5;
      if (o != null) p.mana[o] = 1.1 + z.nextDouble() * .3;
      v.paisanos.add(p);
      return p;
    }

    una(38.0 + z.nextInt(26), null, v.lider).carisma = .8;
    una(24.0 + z.nextInt(30), _uno(maneras.keys.toList()));
    una(26.0 + z.nextInt(30), _uno(const [Oficio.sanador, Oficio.herrero, Oficio.educador, Oficio.inventor]));
    una(67.0 + z.nextInt(12), Oficio.hogar);
    una(7.0 + z.nextInt(6), null);
  }

  List<Persona> _paseantesDe(Vecina v, Random a) {
    final n = min(9, max(2, v.gente ~/ 3 - 4));
    return [
      for (var k = 0; k < n; k++)
        Persona(-1000 - k - a.nextInt(80) * 100, '', k % 4 == 3 ? 9.0 : a.nextInt(35) + 25.0, Punto(a.nextInt(13) + 5.0, a.nextInt(12) + 7.0))
          ..oficio = k % 4 == 3 ? null : Oficio.values[a.nextInt(Oficio.values.length)]
          ..animo = 35 + v.riqueza * .45,
    ];
  }

  List<Rincon> _rinconesDe(Vecina v) {
    final casa = v.riqueza < 32 ? 'casa0' : v.riqueza < 62 ? 'casa1' : 'casa2';
    return [
      Rincon('plaza_${v.gobierno.name}', const {Gobierno.democracia: 'El corro de la asamblea', Gobierno.dictadura: 'La estatua', Gobierno.comunismo: 'La olla de todos'}[v.gobierno]!, const Punto(11.6, 11.8), 1.6, 0),
      Rincon('almacen', 'El almacén', const Punto(18.6, 7), 1.9, 0),
      Rincon('puesto_${v.vende}', 'El puesto', const Punto(8.4, 18), 1.4, 0),
      Rincon('arcos', 'El muro y la guardia', const Punto(19.4, 13.6), 1.1, 0),
      for (final (x, y) in v.gente > 21 ? const [(4.6, 4.6), (11.4, 4.0), (4.0, 11.2)] : const [(4.6, 4.6), (11.4, 4.0)]) Rincon(casa, '', Punto(x, y), 1.8, 0),
    ];
  }

  void _pasaEnAldea(Visita v) {
    final o = vecinas[v.aldea];
    for (final (k, p) in [...o.paisanos, ...v.paseantes, ...tuya!.gente].indexed) {
      final mira = v.aQuien == p.id || v.tu.a(p.sitio) < 1.8;
      if (p.destino == null) {
        if (!mira && _pasa(k == 0 ? .012 : .03)) p.destino = k == 0 ? _cerca(const Punto(11.8, 14.4), 1.2) : Punto(4 + z.nextDouble() * 15, 7 + z.nextDouble() * 13);
        continue;
      }
      final s = _rodea(v, p.sitio, p.destino!, .2);
      if (mira || s.a(p.destino!) < .3 || s.a(p.sitio) < .04) p.destino = null;
      p.sitio = s;
    }
    if (v.minuto > amanece + 45 && !v.escena) {
      v.escena = true;
      final l = [for (final e in escenasAjenas) if (e.vale(this, o) && (marcas['e_${e.clave}'] ?? 0) <= dia) e];
      if (l.isEmpty) return;
      final e = l[v.semilla % l.length];
      marcas['e_${e.clave}'] = dia + 14;
      asuntos.add(Asunto('ajena_${e.clave}', e.titulo, e.texto(this, o), e.opciones, dato: v.aldea));
    } else if (v.minuto >= cierran) {
      despedida();
    }
  }

  String _respondeAjena(Asunto a, int i) {
    final e = escenasAjenas.firstWhere((e) => 'ajena_${e.clave}' == a.tipo), t = e.hace(this, vecinas[a.dato], i);
    visita!
      ..minuto += 20
      ..dice(t);
    return t;
  }

  /// La hora de irse, porque se hace de noche o porque quieres.
  void despedida() {
    final v = visita!, o = vecinas[v.aldea];
    asuntos.add(Asunto('despedida', v.minuto >= cierran ? 'Cierran la puerta' : 'Hora de irse', '${o.lider} os acompaña hasta la entrada. ${o.trato > 30 ? '«Quedaos a cenar. No es una pregunta.»' : '«Tened cuidado con el camino.»'}', [
      if (o.trato > 0) ('Quedarse a cenar', 'Un día más fuera. Mucho mejor trato, y descanso para quienes van contigo'),
      ('Salir ya', 'A casa'),
    ]));
  }

  String _teDespides(int i) {
    final e = tuya!, o = vecinas[e.aldea];
    marchaos();
    if (o.trato <= 0 || i == 1) return 'Desde el camino, el humo de ${o.nombre} parece el de casa.';
    e.vuelve++;
    _quiere(o, 12);
    for (final p in o.paisanos) {
      _carino(p, 6);
    }
    yo.salud = min(100, yo.salud + 30);
    for (final p in e.gente) {
      p
        ..salud = min(100, p.salud + 25)
        ..animo = min(100, p.animo + 10);
      recuerda(p, 'Aquella cena en ${o.nombre}', animo: 7, apoyo: 3);
    }
    return 'Hay tres clases de sopa y las tres saben a lo mismo. Os quedáis hasta que se acaba la leña.';
  }

  // ---------------------------------------------------------------- Mirar

  void _mira(Visita v, Rincon r) {
    if (r.nombre.isEmpty) return;
    final o = vecinas[v.aldea], bien = o.riqueza > 60, mal = o.riqueza < 30;
    if (!r.hecho) _quiere(o, 2);
    r.hecho = true;
    v
      ..minuto += 10
      ..dice(switch (r.que) {
        'plaza_democracia' => 'Un corro de piedras, una por persona. ${mal ? 'Hay varias tumbadas.' : 'Votan levantando la cuchara. Quien se olvida la cuchara, no vota.'}',
        'plaza_dictadura' => 'Una estatua de ${o.lider}, a caballo. ${o.lider} no tiene caballo. ${mal ? 'Alguien le ha tirado nieve a la cara, y nadie la quita.' : 'La nariz se cayó en otoño y nadie se atreve a decírselo.'}',
        'plaza_comunismo' => 'Una olla en la que cabría un caballo. ${mal ? 'Hoy es agua con una zanahoria. La zanahoria la turnan.' : 'Cada cual echa lo que tiene y come lo que necesita. Hay una lista de turnos de once páginas.'}',
        'almacen' => bien ? 'Sacos hasta el techo. ${o.lider} lo enseña con orgullo y luego cierra con dos llaves.' : mal ? 'Estantes vacíos y muy limpios. Alguien los barre todos los días.' : 'Hay para unas semanas. Les sobra ${falta(o.vende)}, y se nota.',
        'arcos' => () {
            final n = fuerzaDe(_guardias) * 2 + maquinas.length * 5;
            return '${(o.gente * .3).round()} personas de guardia, y ${mal ? 'tres con botas' : 'todas con buenas botas'}. ${o.fuerza > n * 1.2 ? 'Si vinieran a por vosotros, sería un problema.' : o.fuerza < n * .7 ? 'En casa sois bastante más fuertes.' : 'Más o menos como vosotros.'}';
          }(),
        _ => 'Venden ${cosas[o.vende]!.replaceFirst('de ', '')} y un señor vende también consejos. Los consejos son peores. Lo que buscan es ${falta(o.compra)}.',
      });
  }

  static const _dePaso = [
    '¿Tú eres quien manda en lo de la empalizada?', 'Bonito abrigo', 'No toques la olla', 'Cierra al salir', 'Dicen que allí coméis caliente', '¿Traes sal?', 'Mi cuñado se fue con vosotros', 'Aquí se vive bien. Creo', 'No me mires, que estoy de servicio', 'Cuidado con la gallina', //
    '¿Es verdad que tenéis perros?', 'Yo te conozco de algo', 'Hoy hay zanahoria', 'Perdona, ese sitio está ocupado', 'Buenas', '¡Forasteros!',
  ];

  /// Alguien que pasa por allí y dice una sola cosa.
  void saluda(Persona p) {
    final v = visita!;
    if (tuya!.gente.contains(p)) {
      v.voces[p.id] = (p.salud < 35 ? 'Me duele hasta el nombre' : v.deNoche && !v.esAldea ? '¿Nos vamos ya?' : v.esAldea ? 'Aquí también huele a sopa' : v.zombis.isEmpty ? 'Demasiado tranquilo' : 'Chist. Bajito', v.minuto + 25);
      return;
    }
    final mal = v.esAldea && vecinas[v.aldea].trato < -12;
    v.voces[p.id] = (p.menor ? const ['¡A que no me pillas!', '¿Eres importante?', 'Tienes nieve en la cabeza'][-p.id % 3] : mal ? const ['Aquí no se os ha perdido nada', 'Mmm', 'Ya sé quién eres'][-p.id % 3] : _dePaso[(-p.id + v.minuto ~/ 30) % _dePaso.length], v.minuto + 30);
  }

  // ---------------------------------------------------------------- Tratos

  /// Lo que dan por lo que lleváis: (cuánto dais, cuánto os dan). En persona se saca más.
  /// Si a la vuelta no cupiera todo, se cambia menos y el resto os lo quedáis.
  (double, double) cambio(double parte) {
    final o = anfitriona!, llevo = (tuya!.carga[o.compra] ?? 0) * parte, p = _precio(o) * 1.25 * (1 + o.paisanos.first.carino / 400) * visita!.regateo;
    final doy = p > 1 ? min(llevo, hueco / (p - 1)) : llevo;
    return (doy, doy * p);
  }

  String cambia(double parte) {
    final o = anfitriona!, e = tuya!;
    final (doy, dan) = cambio(parte);
    if (doy < 1) return hueco < 1 ? 'No cabe nada más.' : 'No lleváis ${falta(o.compra)}.';
    e.carga
      ..update(o.compra, (n) => n - doy)
      ..removeWhere((_, n) => n < .5)
      ..update(o.vende, (n) => n + dan, ifAbsent: () => dan);
    o.riqueza = min(100, o.riqueza + 6);
    _quiere(o, 8);
    _carino(o.paisanos.first, 4);
    visita!
      ..minuto += 30
      ..dice('Cambiáis ${_cuentaCarga({o.compra: doy})} por ${_cuentaCarga({o.vende: dan})}.');
    return 'Trato hecho. ${o.lider} te da la mano dos veces, por si la primera no contaba.';
  }

  /// Una vez por visita. Con quien te aprecia sale bien casi siempre.
  double get probRegateo => (.42 + anfitriona!.paisanos.first.carino / 160).clamp(.1, .92);
  String regatea() {
    final v = visita!, bien = _pasa(probRegateo);
    v
      ..regateado = true
      ..regateo = bien ? 1.25 : .92;
    if (!bien) _carino(anfitriona!.paisanos.first, -4);
    return bien ? '«Me vas a arruinar.» Se ríe. Una cuarta parte más.' : '«Eso es un insulto a mis zanahorias.» Ahora da algo menos.';
  }

  double get probAlianza {
    final o = anfitriona!;
    return ((o.trato + 30) / 95 + o.paisanos.first.carino / 160 + (o.gobierno == gobierno ? .12 : 0)).clamp(.03, .95);
  }

  String propone_() {
    final o = anfitriona!, si = _pasa(probAlianza);
    visita!
      ..propuesto = true
      ..minuto += 30;
    if (si) {
      o.aliada = true;
      _quiere(o, 22);
      cuenta('Firmas una alianza con ${o.nombre}, en persona.', gordo: true);
      return '«Si caéis vosotros, luego vamos nosotros. Así que hecho.» Lo firmáis en el reverso de un menú.';
    }
    _quiere(o, -2);
    return '«Todavía no. Vuelve cuando nos conozcamos mejor.» Lo dice sin enfado.';
  }

  /// Lo que saben hacer y vosotros no. Lo enseñan una vez, a quien aprecian.
  Invento? get ensenan {
    final o = anfitriona!;
    if (o.ensenado || posibles.isEmpty) return null;
    return posibles[(semilla + vecinas.indexOf(o) * 7) % posibles.length];
  }

  bool get puedeAprender => ensenan != null && anfitriona!.trato > 20 && comida >= 14;
  String aprende() {
    final i = ensenan!, o = anfitriona!;
    comida -= 14;
    inventos.add(i);
    o.ensenado = true;
    visita!
      ..minuto += 90
      ..dice('Aprendes de ${o.nombre}: ${i.nombre.toLowerCase()}.');
    cuenta('Traes aprendido de ${o.nombre}: ${i.nombre.toLowerCase()}. ${i.texto}.', gordo: true);
    return 'Hora y media de explicaciones, dos dibujos y una quemadura pequeña. ${i.nombre}: ya sabéis hacerlo.';
  }

  // ---------------------------------------------------------------- Hablar

  String _saludoAjeno(Persona p) {
    final l = p.carino > 40 ? const ['«¡Has vuelto!»', '«Ya era hora. Te he guardado sitio junto al fuego.»'] : p.carino < -15 ? const ['«Vosotros.» Lo dice como quien dice «goteras».', 'Sigue con lo suyo un buen rato antes de mirarte.'] : const ['«Así que tú eres quien manda allí.»', 'Te mira las botas, luego la cara.', '«Pasa, que se va el calor.»'];
    return l[(p.id + dia) % l.length];
  }

  String _cuentaAjeno(Persona p) {
    final o = anfitriona!;
    if (p.carino < 0) return '«¿Y a ti qué te importa?»';
    if (o.trato < -20) return '«Hay quien quiere ir a veros de noche, y no a cenar. Yo no te he dicho nada.»';
    final l = [...lugares]..sort((x, y) => y.queda.compareTo(x.queda)), otra = vecinas.where((x) => x != o && !x.caida).firstOrNull;
    if ((dia + p.id).isEven || otra == null) return '«Si buscas algo, ve a ${l.first.sitio.conArticulo}. En ${l.last.sitio.conArticulo} ya no quedan ni las puertas.»';
    otra.conocida = true;
    return '«Los de ${otra.nombre} viven en ${otra.gobierno.o.nombre.toLowerCase()} y les falta ${falta(otra.compra)}. ${otra.riqueza < 30 ? 'Lo están pasando mal.' : 'No se quejan.'}»';
  }

  /// Se viene a vivir con vosotros.
  String _seViene(Persona p) {
    final o = anfitriona!;
    o
      ..paisanos.remove(p)
      ..gente = max(4, o.gente - 1);
    _quiere(o, -9);
    p.charlado.clear();
    _seUne(p, 45, 'Dejó su aldea para venir contigo');
    return 'Tarda un minuto en hacer la maleta. Llevaba hecha desde el otoño.';
  }
}

/// Lo que te cuentan fuera. Funciona igual que `temas`, y siempre hay una aldea detrás: `a.anfitriona!`.
final temasAjenos = <Tema>[
  // ---- Quien manda
  Tema('j_hola', (a, p) => _si(_manda(a, p), .3), (a, p) => ['«Mandar es sobre todo repartir la culpa. ¿Tú cómo lo llevas?»', '«Siéntate. Entre quienes mandamos no hay que fingir que dormimos bien.»', '«Aquí se hace lo que digo yo. Casi siempre. A veces.»'], (a, p) => [
        Respuesta('Contar lo que te quita el sueño', () {
          a._quiere(a.anfitriona!, 5);
          return a._da(p, 10, 'Os reís los dos de lo mismo, que no tiene ninguna gracia.', animo: 4);
        }),
        Respuesta('Decir que todo va de maravilla', () => a._da(p, a.apoyoReal > 60 ? 4 : -4, a.apoyoReal > 60 ? '«Se te nota en la cara. Qué envidia.»' : '«Ya.» Las noticias corren más que los trineos.')),
      ], cada: 4),
  Tema('j_miedo', (a, p) => _si(_manda(a, p) && a.anfitriona!.trato < -15, .7), (a, p) => ['«No sé si venís a hablar o a contar cuántos somos.»', '«La última vez que vino alguien tan amable, nos faltaron dos cabras.»', '«Di lo que tengas que decir.»'], (a, p) => [
        Respuesta('Pedir perdón por lo pasado', () {
          a._quiere(a.anfitriona!, 16);
          return a._da(p, 11, 'Se queda en silencio un rato largo. «Eso no lo esperaba.»');
        }),
        Respuesta('«Solo quiero vivir en paz»', () {
          a._quiere(a.anfitriona!, 8);
          return a._da(p, 6, '«En eso estamos de acuerdo. Algo es algo.»');
        }),
        Respuesta('Recordarle que sois más fuertes', () {
          final si = a.fuerzaDe(a._guardias) * 2 > a.anfitriona!.fuerza;
          a._quiere(a.anfitriona!, si ? -4 : -14);
          return a._da(p, -9, si ? '«Lo sé. Por eso duermo mal.»' : 'Mira a su guardia, mira a la tuya, y sonríe.');
        }),
      ], cada: 5),
  Tema('j_pobre', (a, p) => _si(_manda(a, p) && a.anfitriona!.riqueza < 32, .6), (a, p) => ['«No te voy a mentir: esta semana cenamos un día sí y un día no.»', '«Si la gente pregunta, di que me has visto con buena cara.»', '«Pasamos hambre. Ya está, ya lo he dicho.»'], (a, p) => [
        Respuesta('Mandar veinte raciones', () {
          if (a.comida < 20) return a._da(p, 2, '«Si tampoco tenéis vosotros… Gracias por pensarlo.»');
          a.comida -= 20;
          final v = a.anfitriona!..riqueza = min(100, a.anfitriona!.riqueza + 22);
          a._quiere(v, 26);
          for (final q in v.paisanos) {
            a._carino(q, 10);
          }
          return a._da(p, 14, 'Se le quiebra la voz a mitad del «gracias». Sale a contárselo a todo el mundo.', animo: 15);
        }, sub: 'Salen de vuestro almacén. Tenéis ${a.comida.floor()}'),
        Respuesta('Explicar cómo os organizáis', () {
          a.anfitriona!.riqueza = min(100, a.anfitriona!.riqueza + 7);
          a._quiere(a.anfitriona!, 7);
          return a._da(p, 7, 'Toma notas en la mano. Se queda sin mano y sigue por la manga.');
        }),
        Respuesta('«Es duro para todo el mundo»', () => a._da(p, -5, '«Sí. Para unos más que para otros.»')),
      ], cada: 6),
  Tema('j_gob', (a, p) => _si(_manda(a, p) && a.anfitriona!.gobierno != a.gobierno, .4), (a, p) => switch (a.anfitriona!.gobierno) {
        Gobierno.democracia => ['«Aquí votamos hasta el color de las cortinas. Llevamos sin cortinas desde octubre.»', '«¿Vosotros no votáis? ¿Y cuándo os enteráis de que os habéis equivocado?»', '«Mañana hay asamblea. Durará lo que dure. La última duró tres días.»'],
        Gobierno.dictadura => ['«Aquí decido yo y nos ahorramos las reuniones. Nadie se queja.» Nadie dice nada, desde luego.', '«Tanto preguntar a la gente… La gente quiere que le digan a qué hora se cena.»', '«Mi gente me adora. Pregúntaselo a quien quieras. Estaré al lado.»'],
        Gobierno.comunismo => ['«Aquí todo es de todos. Menos mi taza. Lo de la taza se votó.»', '«Hemos cumplido el plan al ciento cuatro por ciento. No preguntes de qué era el plan.»', '«¿En lo vuestro hay quien tiene más que otros? ¿Y duermen?»'],
      }, (a, p) => [
        Respuesta('Preguntar qué les funciona', () {
          a.saber += 5;
          a._quiere(a.anfitriona!, 5);
          return a._da(p, 9, 'Te lo cuenta con ejemplos, nombres y un gráfico en la nieve. Hay ideas buenas ahí.');
        }, sub: 'Traerás ideas a casa'),
        Respuesta('Defender vuestra manera', () => a._da(p, p.orden > .5 ? 3 : -2, 'Discutís una hora. Al final cada cual cree que ha ganado.', animo: 3)),
        Respuesta('«Os falta libertad»', () {
          a._quiere(a.anfitriona!, a.anfitriona!.gobierno == Gobierno.democracia ? 0 : -8);
          return a._da(p, -7, '«Y a vosotros os falta educación.»');
        }),
      ], cada: 8),
  Tema('j_fama', (a, p) => _si(_fama(a) != null, .42), (a, p) => ['«Aquí se habla de vosotros. ${_fama(a)!}»', '«¿Es verdad lo que cuentan? ${_fama(a)!}»', '«Me lo contó alguien de paso. ${_fama(a)!} No sé si creerlo.»'], (a, p) => [
        Respuesta('Decir la verdad', () {
          p.palabra.media = min(1, p.palabra.media + .15);
          return a._da(p, 8, '«Al menos no me has mentido. Hoy en día es mucho.»');
        }),
        Respuesta('«Exageran»', () => a._da(p, 0, '«Eso mismo diría yo.» No te quita ojo.')),
      ]),
  // ---- La gente
  Tema('j_irse', (a, p) => _si(!_manda(a, p) && p.edad > 13 && p.carino > 14 && (a.anfitriona!.riqueza < 45 || p.carino > 38), .62), (a, p) => ['«¿En tu aldea hay sitio para una persona más? Pregunto por preguntar.»', '«Yo aquí ya no tengo a nadie. ¿Allí la gente se saluda por la mañana?»', '«Si un día os falta alguien en ${_min((p.oficio ?? Oficio.hogar).nombre)}, yo sé hacerlo bien.»'], (a, p) => [
        Respuesta('«Vente con nosotros»', () => a.gente.length + a.tuya!.gente.length >= a.techo + 4 ? a._da(p, 3, '«¿Tenéis camas?» Te lo piensas. No, no hay camas. Quedáis en hablarlo.') : a._seViene(p), sub: 'En ${a.anfitriona!.nombre} no les hará gracia'),
        Respuesta('«Aquí te necesitan»', () {
          a._quiere(a.anfitriona!, 6);
          return a._da(p, 2, 'Mira la olla, mira las casas. «Sí. Supongo que sí.»');
        }),
      ], cada: 5),
  Tema('j_truco', (a, p) => _si(maneras.containsKey(p.oficio) && p.carino > 2, .55), (a, p) => ['«¿Cómo hacéis lo de ${_min(p.oficio!.nombre)} vosotros? Seguro que mal. No te ofendas.»', '«Llevo toda la vida en ${_min(p.oficio!.nombre)}. Mira qué manos.»', '«¿Quieres ver algo? Pero no lo cuentes.»'], (a, p) {
        final o = p.oficio!, m = [0, 1, 2, 3].reduce((x, y) => a.valeManera(o, x) > a.valeManera(o, y) ? x : y);
        return [
          Respuesta('Pedirle que te enseñe', () {
            a.yo.maneras[a._clave(o, m)] = Creencia(1.4, 4);
            a.visita!.minuto += 40;
            return a._da(p, 9, 'Salís un rato. En ${_min(o.nombre)}, el secreto es hacerlo ${maneras[o]![m]}. En casa podrás enseñarlo.', animo: 5);
          }, sub: 'Lo que aprendas, lo podrás enseñar en casa'),
          Respuesta('Contarle cómo lo hacéis', () {
            a.anfitriona!.riqueza = min(100, a.anfitriona!.riqueza + 4);
            return a._da(p, 7, '«Ah. Pues también.» Le ha gustado más de lo que admite.');
          }),
        ];
      }, cada: 9),
  Tema('j_hambre', (a, p) => _si(!_manda(a, p) && a.anfitriona!.riqueza < 32, .5), (a, p) => ['«Aquí la sopa se mira más que se come.»', '«He soñado con un huevo frito. Me he despertado llorando. En serio.»', '«No digas que te lo he dicho, pero estamos en las últimas.»'], (a, p) => [
        Respuesta('Darle de lo tuyo', () {
          a.yo.salud = max(20, a.yo.salud - 6);
          p.animo = min(100, p.animo + 15);
          return a._da(p, 14, 'Se guarda la mitad para alguien. Siempre se guarda la mitad para alguien.', recuerdo: 'Compartiste tu comida sin conocerle', apoyo: 5);
        }, sub: 'Hoy cenas menos'),
        Respuesta('Preguntar por qué', () => a._da(p, 5, '«${a.anfitriona!.gobierno == Gobierno.dictadura ? 'Quien pregunta eso aquí no lo pregunta dos veces.' : 'Dos cosechas malas y un reparto peor.'}»')),
      ]),
  Tema('j_jefe', (a, p) => _si(!_manda(a, p) && !p.menor, .3), (a, p) {
        final v = a.anfitriona!, bien = v.riqueza > 45;
        return [
          v.gobierno == Gobierno.dictadura ? '«${v.lider} es una persona estupenda.» Lo dice muy alto. Luego baja la voz: «Hay gente escuchando».' : bien ? '«${v.lider} lo hace bien. Una pesadilla en las reuniones, pero bien.»' : '«${v.lider} hace lo que puede. Puede poco.»',
          '«¿Tú a tu gente la escuchas? Lo digo porque aquí estaría bien.»',
          '«${v.lider} dijo que nos sacaría del invierno. No dijo de qué invierno.»',
        ];
      }, (a, p) => [
        Respuesta('Preguntar si vive bien aquí', () => a._da(p, 7, a.anfitriona!.riqueza > 45 ? '«Tengo cama, sopa y a quién contarle las cosas. No pido más.»' : '«Tengo cama. Lo otro va por días.»', animo: 4)),
        Respuesta('Hablar bien de ${a.anfitriona!.lider}', () {
          a._quiere(a.anfitriona!, 4);
          return a._da(p, 1, '«Ya se lo dirás tú. Le hace ilusión.»');
        }),
      ]),
  Tema('j_vieja', (a, p) => _si(p.mayor, .45), (a, p) => ['«Antes de todo esto, desde aquí se veía tu valle. Se veían las luces. Íbamos en verano.»', '«Yo cociné para una boda de doscientas personas. Ahora cocino para veinte y me sobra olla.»', '«Tienes cara de no haber comido. Todo el mundo tiene cara de no haber comido.»'], (a, p) => [
        Respuesta('Escuchar hasta el final', () {
          a.visita!.minuto += 20;
          return a._da(p, 12, 'Cuando acaba, te mete un trozo de queso en el bolsillo. «Para el camino.» No acepta un no.', animo: 8);
        }),
        Respuesta('Pedirle la receta', () {
          a.saber += 3;
          return a._da(p, 9, '«Lo que haya, sal, y que hierva el doble de lo que crees.» Te lo apuntas como si fuera un invento. Lo es.', animo: 5);
        }),
      ], cada: 6),
  Tema('j_visita', (a, p) => _si((p.charlado['charla'] ?? -9) > 0 && p.carino > 12, .4), (a, p) => ['«Has vuelto. Aposté media ración a que no.» Le has hecho perder media ración, y está feliz.', '«La última vez me dejaste pensando.»', '«Te has cortado el pelo. O te ha crecido. Algo.»'], (a, p) => [
        Respuesta('«Prometí que volvería»', () {
          a._quiere(a.anfitriona!, 6);
          return a._da(p, 11, '«No lo prometiste. Pero has venido, que es mejor.»', animo: 6);
        }),
        Respuesta('Preguntar qué hay de nuevo', () => a._da(p, 7, a._cuentaAjeno(p))),
      ], cada: 3),
  Tema('j_oficio', (a, p) => _si(const [Oficio.sanador, Oficio.herrero, Oficio.educador, Oficio.inventor].contains(p.oficio), .34), (a, p) => switch (p.oficio) {
        Oficio.sanador => ['«Lo curo todo con lo mismo: agua caliente y cara de saber lo que hago.»', '«¿Tenéis jabón? ¿Jabón de verdad?»', '«Hoy solo han venido dos. Uno quería que le curase el lunes.»'],
        Oficio.herrero => ['«¿Ves esa espada? Era una bicicleta.»', '«El hierro no se rompe. La gente lo rompe.»', '«Si traes hierro, hablamos. Si no, también, pero menos rato.»'],
        Oficio.educador => ['«Hoy he enseñado las capitales. Ya no hay capitales, pero son bonitas.»', '«Tengo nueve alumnos y un libro. El libro es de cocina. Leen muy bien las recetas.»', '«Me preguntan qué es un semáforo. Intenta tú explicarlo.»'],
        _ => ['«He inventado una trampa para muertos. De momento solo cae gente viva.»', '«Tengo una idea que lo cambia todo. Necesito un imán, un globo y que nadie pregunte.»', '«¿Tú sabes lo que es la electricidad? Yo casi.»'],
      }, (a, p) => [
        Respuesta('Quedarte a mirar', () {
          a.saber += 4;
          return a._da(p, 9, 'Aprendes dos cosas útiles y una que no deberías probar en casa.', animo: 5);
        }),
        Respuesta('Dejarle un poco de medicina', () {
          if (a.medicina < 1) return a._da(p, 2, 'Te registras los bolsillos. Pelusa. Lo que cuenta es la intención.');
          a.medicina -= 1;
          a._quiere(a.anfitriona!, 6);
          return a._da(p, 11, '«¿Sabes lo que vale esto?» Lo sabes. Por eso se lo das.');
        }, sub: 'Cuesta 1 medicina'),
      ], cada: 6),
  Tema('j_nieve', (a, p) => _si(!p.menor, .18), (a, p) => ['«¿Vosotros también tenéis a alguien que canta mientras hace guardia? ¿Cómo lo paráis?»', '«Dicen que fuera del valle hay una ciudad con luz. Lo dice siempre quien no ha ido.»', '«¿A vosotros también os suena todo a pasos por la noche?»'], (a, p) => [
        Respuesta('Contar una anécdota de casa', () {
          final q = a.gente.isEmpty ? null : a.gente[a.dia % a.gente.length];
          return a._da(p, 8, '${q == null ? 'La cuentas mal' : 'Cuentas lo de ${q.nombre} y la olla'}. Se ríe hasta quien no estaba escuchando.', animo: 6);
        }),
        Respuesta('«Nosotros igual»', () => a._da(p, 6, 'Resulta que tenéis los mismos problemas, con otros nombres.', animo: 3)),
      ], cada: 4),
  // ---- Los pequeños
  Tema('j_peque', (a, p) => _si(true, .3), (a, p) => ['«¿Es verdad que en tu aldea os coméis a los muertos?»', '«¿Tú mandas? Pues no lo parece.»', '«Yo de mayor quiero ser perro.»'], (a, p) => [
        Respuesta('Contestar muy en serio', () => a._da(p, 11, 'Asiente. Se va corriendo a contárselo al resto, con otra cara.', animo: 9)),
        Respuesta('Enseñarle a hacer un ángel en la nieve', () {
          a._quiere(a.anfitriona!, 5);
          return a._da(p, 14, 'A los cinco minutos hay once ángeles y una cabra tumbada en medio. Todo el mundo sale a mirar.', animo: 14);
        }),
      ], menor: true, cada: 3),
  Tema('j_peque2', (a, p) => _si(a.enCasa(Especie.perro) > 0, .34), (a, p) => ['«¿Tienes perro? ¿Cómo se llama? ¿Puede venir? ¿Por qué no?»', '«Aquí tuvimos un perro. Se fue. A lo mejor está con vosotros.»', '«Dibújame un perro.»'], (a, p) => [
        Respuesta('Dibujarle a ${a.bichos.firstWhere((b) => b.especie == Especie.perro && b.vive).nombre}', () => a._da(p, 13, 'Parece una patata con patas. Lo cuelga en la puerta igualmente.', animo: 10)),
        Respuesta('Prometer traerlo un día', () => a._da(p, 8, '«Lo has dicho. Lo ha oído la cabra.»', animo: 5)),
      ], menor: true, cada: 6),
];

bool _manda(Aldea a, Persona p) => a.anfitriona!.paisanos.first == p;

/// Lo que se cuenta de ti por ahí. Siempre es verdad: sale de cómo gobiernas.
String? _fama(Aldea a) {
  final l = [
    if (a.vecinas.any((v) => v != a.anfitriona && v.trato < -40)) 'Dicen que os habéis peleado con más de una aldea.',
    if (a.ley(Ley.jornada) == 2) 'Dicen que allí se trabaja trece horas.',
    if (a.ley(Ley.menores) == 1) 'Dicen que ponéis a trabajar a los críos.',
    if (a.ley(Ley.puertas) == 2) 'Dicen que no abrís la puerta a nadie.',
    if (a.ley(Ley.puertas) == 0) 'Dicen que abrís a quien llame.',
    if (a.muertos > 6) 'Dicen que habéis enterrado a ${a.muertos}.',
    if (a.callan) 'Dicen que allí la gente mira por encima del hombro antes de hablar.',
    if (a.bajas > 60) 'Dicen que habéis tumbado a más de ${a.bajas ~/ 10 * 10} muertos.',
    if (a.etapa.index > 1) 'Dicen que ya tenéis casas de dos pisos.',
    if (a.gente.length > 28) 'Dicen que sois casi treinta. O más.',
  ];
  return l.isEmpty ? null : l[(a.dia ~/ 3 + a.semilla) % l.length];
}

final escenasAjenas = <Escena>[
  Escena('juicio', 'Un juicio en la plaza', (a, v) => true, (a, v) => 'Han pillado a alguien robando una gallina. La gallina está presente, y tranquila. ${v.lider} se gira hacia ti: «Tú que vienes de fuera, ¿qué harías?».', const [
    ('Perdonar, por esta vez', 'Quien tiene hambre lo entenderá'),
    ('Que devuelva dos gallinas', 'Ni mucho ni poco'),
    ('No meterte', 'No es tu aldea'),
  ], (a, v, i) {
    a._quiere(v, i == 2 ? -2 : i == 0 ? (v.gobierno == Gobierno.dictadura ? -4 : 9) : 7);
    for (final p in v.paisanos) {
      a._carino(p, i == 2 ? -1 : i == 0 ? 4 + p.igualdad * 6 : 3 + p.orden * 6);
    }
    return const ['Se oye un suspiro enorme. La gallina se va andando, como si no fuera con ella.', '«¿Y de dónde saca dos?» Risas. Al final le toca limpiar el corral una semana.', '«Qué manera de no decir nada», comenta alguien al fondo.'][i];
  }),
  Escena('bolas', 'Una emboscada', (a, v) => v.trato > -20, (a, v) => 'Una bola de nieve te da en toda la capucha. Detrás de un muro hay siete cabezas pequeñas y ninguna intención de disculparse.', const [
    ('Contraatacar', 'Tu dignidad ya estaba perdida'),
    ('Sacudirte y seguir', 'Vienes a cosas serias'),
  ], (a, v, i) {
    if (i == 1) return 'Otra bola. Y otra. Es un camino largo hasta la plaza.';
    a._quiere(v, 13);
    for (final p in v.paisanos) {
      a._carino(p, p.menor ? 18 : 6);
    }
    for (final p in a.tuya!.gente) {
      p.animo = min(100, p.animo + 12);
      a.recuerda(p, 'Aquella guerra de bolas de nieve', animo: 6, apoyo: 3);
    }
    return 'Dura veinte minutos y participa hasta la guardia. Perdéis. Os hacen prometer la revancha.';
  }),
  Escena('brindis', 'Una bebida de la casa', (a, v) => v.trato > -30, (a, v) => '${v.lider} te sirve un vaso de algo marrón que humea sin estar caliente. «Lo hacemos aquí.» Todo el mundo te mira.', const [
    ('Bebértelo de un trago', 'Que sea lo que tenga que ser'),
    ('Tirarlo a una planta con disimulo', 'Hay una planta cerca'),
    ('Decir que no, gracias', 'Con educación'),
  ], (a, v, i) {
    if (i == 0) {
      a.yo.salud = max(20, a.yo.salud - 8);
      a._quiere(v, 14);
      a._carino(v.paisanos.first, 12);
      return 'Durante un rato ves dos aldeas. Las dos te aplauden.';
    }
    if (i == 1 && a._pasa(.5)) {
      a._quiere(v, -6);
      return 'La planta se seca delante de todo el mundo.';
    }
    a._quiere(v, i == 1 ? 6 : -1);
    return i == 1 ? '«¡Otro!» Ahora hay que hacerlo dos veces.' : '«Más para mí», dice ${v.lider}, y se arrepiente enseguida.';
  }),
  Escena('mascota', 'Don Ramiro', (a, v) => v.riqueza > 25, (a, v) => 'En una jaula, junto a la leñera, hay un muerto con sombrero y pajarita. «Es Don Ramiro. Fue el cartero. Por Navidad le ponemos un gorro.»', const [
    ('Darle los buenos días', 'Se lo merece, fue cartero'),
    ('Avisar de que es peligroso', 'La jaula es de madera'),
    ('Preguntar por qué', 'Algo habrá detrás'),
  ], (a, v, i) {
    a._quiere(v, const [9.0, -3.0, 6.0][i]);
    for (final p in v.paisanos) {
      a._carino(p, const [5.0, -1.0, 8.0][i]);
    }
    return const ['Don Ramiro gruñe. «¡Le caes bien!» Nadie sabe cómo lo saben.', '«Ya lo sabemos.» Por la noche alguien cambia los barrotes. No te lo dirán nunca.', '«Trajo cartas hasta el último día. No supimos echarle.» Se quedan un momento en silencio. Don Ramiro también.'][i];
  }),
  Escena('cola', 'La cola de la sopa', (a, v) => v.riqueza < 34, (a, v) => 'Hay cola para la sopa, y la olla se acaba antes que la cola. Quedan seis personas con el cuenco vacío. Miran vuestras mochilas.', const [
    ('Repartir vuestra comida', 'Quienes van contigo volverán con hambre'),
    ('Prometer un envío', 'Doce raciones de vuestro almacén'),
    ('Mirar a otro lado', 'No podéis dar de comer a todo el mundo'),
  ], (a, v, i) {
    if (i == 2) {
      a._quiere(v, -9);
      return 'Nadie os dice nada. Es peor.';
    }
    if (i == 1) a.comida = max(0, a.comida - 12);
    if (i == 0) {
      for (final p in a.tuya!.gente) {
        p.hambre = min(100, p.hambre + 25);
        a.recuerda(p, 'Compartisteis la comida en ${v.nombre}', apoyo: p.igualdad > .5 ? 7 : -2, animo: 3);
      }
    }
    v.riqueza = min(100, v.riqueza + 9);
    a._quiere(v, i == 0 ? 22 : 15);
    for (final p in v.paisanos) {
      a._carino(p, i == 0 ? 11 : 6);
    }
    return i == 0 ? 'Os sentáis en el suelo a comer lo mismo. No llega para nadie y es la mejor comida en semanas.' : '«¿Lo dice de verdad?», pregunta alguien. Lo dices de verdad.';
  }),
  Escena('pulso', 'Un pulso', (a, v) => v.trato > -30 && a.tuya!.gente.isNotEmpty, (a, v) => 'Aquí los tratos empiezan con un pulso. Es la costumbre desde hace seis semanas. Su mejor brazo se sienta y se remanga.', const [
    ('Ir tú', 'Tienes poco que ganar y mucho que contar'),
    ('Que vaya la persona más fuerte', 'Para eso ha venido'),
    ('Proponer piedra, papel o tijera', 'Modernizarse o morir'),
  ], (a, v, i) {
    final p = a.tuya!.gente.reduce((x, y) => a.fuerzaDe([x]) > a.fuerzaDe([y]) ? x : y), gana = a._pasa(i == 0 ? .3 : i == 1 ? .4 + a.fuerzaDe([p]) * .12 : .5);
    a._quiere(v, gana ? 12 : 7);
    if (i == 1) a.recuerda(p, gana ? 'Ganó un pulso delante de una aldea entera' : 'Perdió un pulso con mucha dignidad', animo: gana ? 14 : 4, apoyo: 3);
    return i == 2
        ? 'Piedra. Piedra. Piedra. Os reconocéis como iguales. Desde hoy, la costumbre es esta.'
        : i == 1
            ? (gana ? '${p.nombre} gana y pide perdón. Le hacen repetir para comprobarlo.' : '${p.nombre} pierde por muy poco. Le invitan a sopa toda la tarde.')
            : (gana ? 'Ganas. No sabes cómo. No lo repitas nunca.' : 'Dura un segundo. Te aplauden igual, por ir.');
  }),
  Escena('caza', 'El monte de en medio', (a, v) => true, (a, v) => '${v.lider} despliega un mapa: «Vuestra gente caza en este monte, y la nuestra también. Un día alguien va a disparar a quien no debe».', const [
    ('Partirlo por la mitad', 'Menos caza para vosotros, y ningún susto'),
    ('Cazar por turnos', 'Un día cada aldea. Hay que fiarse'),
    ('«Ese monte es nuestro»', 'Más caza. Y un vecino menos'),
  ], (a, v, i) {
    a._quiere(v, const [16.0, 11.0, -20.0][i]);
    a.caza = (a.caza + const [-.06, 0.0, .16][i]).clamp(0, 1);
    return const ['La raya pasa justo por el mejor roble. Se queda el roble en medio, para nadie.', '«Los lunes, vosotros.» Nadie sabe qué día es hoy. Os ponéis de acuerdo en eso primero.', 'Dobla el mapa muy despacio. «Lo recordaré.»'][i];
  }),
  Escena('boda', 'Llegáis en plena boda', (a, v) => v.riqueza > 35, (a, v) => 'Hay guirnaldas hechas con latas, una tarta que es un pan con velas y toda la aldea bailando. Os empujan dentro antes de poder explicar nada.', const [
    ('Bailar', 'Mal, pero con ganas'),
    ('Hacer un regalo', 'Ocho de madera de vuestro almacén, para su casa'),
    ('Esperar fuera a que acabe', 'No conocéis a nadie'),
  ], (a, v, i) {
    if (i == 1) a.madera = max(0, a.madera - 8);
    a._quiere(v, const [13.0, 18.0, 0.0][i]);
    for (final p in v.paisanos) {
      a._carino(p, const [8.0, 7.0, 0.0][i]);
    }
    if (i == 0) {
      for (final p in a.tuya!.gente) {
        a.recuerda(p, 'Bailó en una boda de gente que no conocía', animo: 11, apoyo: 3);
      }
    }
    return const ['Pisas a media aldea. Media aldea te pisa a ti. Empatáis.', 'Lloran. Llora también quien ha traído la leña.', 'Alguien sale a traeros tarta igualmente. Es pan. Está buenísimo.'][i];
  }),
];
