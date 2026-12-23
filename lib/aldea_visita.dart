part of 'aldea_reglas.dart';

/// Estar allí en persona: un sitio pequeño por el que andas, con su propio reloj. Cada toque de `ticSitio` es un minuto.
/// En las ruinas se busca, se hace ruido y vienen muertos. En las aldeas se mira, se habla y se hacen tratos.
/// Un sitio nuevo es una entrada en `_parajes`, y su dibujo, un caso en `aldea_paraje`.

const ladoSitio = 24.0, entrada = Punto(20.5, 20.5), amanece = 9 * 60, anochece = 18 * 60, cierran = 20 * 60;

/// Un sitio donde pararse: qué se dibuja, dónde, y lo que hay.
class Rincon {
  Rincon(this.que, this.nombre, this.sitio, this.radio, this.minutos) : falta = minutos.toDouble();
  final String que, nombre;
  final Punto sitio;
  final double radio;

  /// Lo que se tarda en buscar bien. Sin nada que buscar, 0.
  final int minutos;
  Map<String, double> hay = {};
  String caso = '';
  double falta;
  bool prisa = false, hecho = false;
}

/// (dibujo, nombre, x, y, radio, minutos)
typedef _R = (String, String, double, double, double, int);
const _parajes = <Sitio, List<_R>>{
  Sitio.barrio: [('piso', 'Bloque de pisos', 5, 5, 2.3, 80), ('tiendita', 'Ultramarinos', 12.6, 4.4, 1.7, 55), ('casa', 'Casa sin tejado', 4.6, 12.6, 1.9, 50), ('coche', 'Coche a medio cargar', 12, 12, 1.2, 25), ('garaje', 'Garaje', 19.2, 8.6, 1.7, 60), ('caravana', 'Caravana', 8.6, 19, 1.4, 35)],
  Sitio.granja: [('granero', 'Granero', 5, 5.4, 2.1, 75), ('silo', 'Silo', 11.6, 3.8, 1.3, 45), ('casita', 'Casa de la granja', 4.6, 13, 1.9, 60), ('tractor', 'Tractor', 12, 12, 1.2, 25), ('pozo', 'Pozo', 18.6, 8, 1, 30), ('gallinas', 'Gallinero', 9.4, 19, 1.3, 35)],
  Sitio.hospital: [('hospital', 'Urgencias', 6, 5.6, 2.9, 90), ('farmacia', 'Farmacia', 14, 4.4, 1.7, 55), ('ambulancia', 'Ambulancia', 12.4, 12.4, 1.4, 25), ('contenedor', 'Almacén de lencería', 4.4, 13.6, 1.5, 40), ('garaje', 'Cocheras', 19.4, 9, 1.7, 45), ('tiendas', 'Tiendas de campaña', 9, 19.2, 1.5, 40)],
  Sitio.biblioteca: [('biblioteca', 'Sala grande', 6, 5.8, 2.7, 90), ('quiosco', 'Quiosco', 14, 5, 1.2, 25), ('autobus', 'Autobús de los libros', 12.4, 12.6, 1.7, 45), ('casa', 'Cafetería', 4.6, 14, 1.9, 45), ('estatua', 'Estatua de alguien leyendo', 18.8, 9.4, 1.1, 20), ('garaje', 'Archivo', 9, 19.2, 1.7, 70)],
  Sitio.cuartel: [('barracon', 'Barracones', 5.4, 5.4, 2.1, 70), ('torreta', 'Torre de vigilancia', 12.8, 3.6, 1.3, 35), ('contenedor', 'Polvorín', 4.4, 13, 1.5, 65), ('camion', 'Camión', 12, 12, 1.5, 30), ('barracon', 'Comedor', 19.2, 8.4, 2, 50), ('tiendas', 'Puesto de mando', 9, 19, 1.5, 45)],
  Sitio.isla: [('iglu', 'Refugio de hielo', 5, 5, 1.7, 45), ('focas', 'Rocas de las focas', 13, 4, 1.7, 75), ('cueva', 'Cueva', 4.4, 13, 1.9, 60), ('varada', 'Barca varada', 12, 12, 1.5, 35), ('secadero', 'Secadero', 19, 8.6, 1.4, 45), ('tiendas', 'Campamento de alguien', 8.8, 19, 1.5, 40)],
  Sitio.faro: [('faro', 'Faro', 5.4, 5.4, 1.8, 85), ('casita', 'Casa del faro', 13, 4.4, 1.9, 60), ('contenedor', 'Contenedor', 4.4, 13, 1.5, 45), ('varada', 'Barca rota', 12, 12, 1.5, 30), ('garaje', 'Cuarto del generador', 19.2, 8.6, 1.7, 55), ('secadero', 'Redes puestas a secar', 8.8, 19, 1.4, 35)],
};

/// Lo que además se encuentra. No sirve para nada, y se recuerda siempre.
const _hallazgos = [
  'Y un teléfono con un 3 % de batería. Nadie se atreve a apagarlo.', 'Y cuarenta sobres de azúcar de cuarenta bares distintos.', 'Y una postal: «Aquí todo bien. Hace calor».', 'Y un gato, que os ha mirado y ha seguido a lo suyo.', 'Y una lista de la compra. Alguien quería hacer croquetas.', //
  'Y un disfraz de plátano. Se queda donde está. De momento.', 'Y un reloj que todavía da la hora. La que quiere.', 'Y un pez de plástico que canta si pasas por delante. Casi os mata del susto.', 'Y unas llaves con un cartel: «Las buenas».', 'Y un trofeo de bolos: segundo puesto.', //
  'Y un diente de leche en una cajita.', 'Y una silla de oficina, de las cómodas. Discutís un rato por ella.', 'Y una foto de clase. Alguien ha dibujado bigotes a todo el mundo.', 'Y una carta sin abrir. La dejáis sin abrir.', 'Y un manual de instrucciones de algo que ya no existe.', 'Y una guitarra con dos cuerdas. Suena mejor de lo que parece.', //
];

/// Lo que fue dejando escrito alguien que buscaba a su perro. Un trozo en cada salida.
const _diario = [
  '«A quien lea esto: me llamo M. He dejado la puerta abierta por si vuelve Lunes. Es un perro marrón, tonto y muy educado. Si le ves, dile que voy hacia el norte.»',
  '«Día 11. Huellas de Lunes junto a la fuente. O de un lobo. Prefiero pensar que son de Lunes. Le he dejado media galleta. M.»',
  '«Día 19. Ya no me quedan botas. Lunes ladra por las noches, lejos, o lo sueño. Hoy he colgado mi bufanda en un clavo, para que me huela. M.»',
  'Una bufanda roja, colgada de un clavo. Debajo, un perro flaco que se levanta y mueve el rabo. En el collar pone LUNES. A su lado, una nota: «Si has llegado hasta aquí, cuídale tú. Le gustan las galletas y que le digan que lo ha hecho bien. M.»',
];

/// Dónde estás y todo lo que pasa allí.
class Visita {
  Visita._(this.semilla);
  final int semilla;

  /// La aldea, si es una. En una ruina, -1.
  int aldea = -1;
  int minuto = amanece;
  Punto tu = const Punto(19, 19.6);
  Punto? destino;

  /// A qué rincón o a quién vas. Sin nada, -1.
  int aRincon = -1, aQuien = -1;

  /// Has llegado junto a quien buscabas: lo recoge la pantalla.
  bool llegado = false;
  double ruido = 0;
  List<Rincon> rincones = [];
  List<Zombi> zombis = [];
  Set<int> despiertos = {};

  /// Quién busca dónde. Tú eres el -2.
  Map<int, int> tareas = {};

  /// A quien habéis encontrado y aún no sabe si se viene.
  Persona? encontrada;

  /// Gente de la aldea que va a lo suyo. Sale de la semilla.
  List<Persona> paseantes = [];

  /// En las aldeas, lo que ya se ha hecho hoy, y cómo va el regateo.
  bool escena = false, propuesto = false, regateado = false;
  double regateo = 1;

  /// Lo que se va viendo y diciendo: (minuto, qué). Y lo que alguien dice en voz alta, con el minuto en que se calla.
  List<(int, String)> dicho = [];
  final Map<int, (String, int)> voces = {};

  /// Golpes de este momento, para dibujarlos: dónde y cuándo.
  final List<(Punto, int)> golpes = [];

  static const tuNumero = -2;
  bool get esAldea => aldea >= 0;
  double get hora => minuto / 60;
  bool get deNoche => minuto >= anochece;
  int get hechos => rincones.where((r) => r.hecho).length;
  void dice(String t) {
    dicho.add((minuto, t));
    if (dicho.length > 30) dicho.removeAt(0);
  }

  Map<String, dynamic> aJson() => {
        's': semilla, 'a': aldea, 'm': minuto, 'x': tu.x, 'y': tu.y, 'r': ruido, 'q': [for (final r in rincones) [r.falta, r.prisa, r.hecho, r.caso]], 'z': [for (final x in zombis) [x.id, x.sitio.x, x.sitio.y, x.vida, x.tipo.name, despiertos.contains(x.id)]], //
        'e': encontrada?.aJson(), 'b': [escena, propuesto, regateado], 'g': regateo, 't': [for (final MapEntry(:key, :value) in tareas.entries) [key, value]], 'd': [for (final (m, t) in dicho) [m, t]],
      };
  static Visita de(Aldea a, Map<String, dynamic> j) {
    double n(Object? x) => (x! as num).toDouble();
    final v = a._monta(j['s'] as int, j['a'] as int), b = (j['b'] as List).cast<bool>();
    for (final (k, r) in (j['q'] as List).cast<List<dynamic>>().indexed) {
      v.rincones[k]
        ..falta = n(r[0])
        ..prisa = r[1] as bool
        ..hecho = r[2] as bool
        ..caso = r[3] as String;
    }
    v.zombis.clear();
    v.despiertos.clear();
    for (final x in (j['z'] as List).cast<List<dynamic>>()) {
      v.zombis.add(Zombi(x[0] as int, Punto(n(x[1]), n(x[2])), n(x[3]), Muerto.values.byName(x[4] as String)));
      if (x[5] as bool) v.despiertos.add(x[0] as int);
    }
    for (final x in [...?j['t'] as List?].cast<List<dynamic>>()) {
      v.tareas[x[0] as int] = x[1] as int;
    }
    return v
      ..minuto = j['m'] as int
      ..tu = Punto(n(j['x']), n(j['y']))
      ..ruido = n(j['r'])
      ..encontrada = j['e'] == null ? null : Persona.de(j['e'] as Map<String, dynamic>)
      ..escena = b[0]
      ..propuesto = b[1]
      ..regateado = b[2]
      ..regateo = n(j['g'])
      ..dicho = [for (final x in (j['d'] as List).cast<List<dynamic>>()) (x[0] as int, x[1] as String)];
  }
}

extension Visitas on Aldea {
  // ---------------------------------------------------------------- Llegar

  void _llegas(Expedicion e) {
    if (e.aldea >= 0) {
      final v = vecinas[e.aldea]..conocida = true;
      if (v.caida) {
        cuenta('Llegas a ${v.nombre} y no queda nadie. Dais media vuelta.', gordo: true);
        return;
      }
      if (v.trato < -45) {
        asuntos.add(Asunto('recelo', '${v.nombre} no abre la puerta', 'Hay arcos apuntando desde el muro. ${v.lider} se asoma: «Tenéis valor. Decid qué queréis y marchaos».', const [
          ('Dejar las armas en la nieve', 'Pides hablar, nada más. Puede que te crean'),
          ('Ofrecer doce raciones', 'Salen de vuestro almacén. Con eso abren'),
          ('Dar media vuelta', 'Dos días de camino para nada, pero sin heridas'),
        ]));
        return;
      }
    }
    _empieza(e);
  }

  void _empieza(Expedicion e) {
    if (e.aldea >= 0) _creaPaisanos(vecinas[e.aldea]);
    final v = visita = _monta(z.nextInt(1 << 30), e.aldea);
    for (final (k, p) in e.gente.indexed) {
      p
        ..sitio = Punto(19.6 + k % 3 * .8, 21 - k ~/ 3 * .8)
        ..destino = null;
    }
    if (v.esAldea) {
      final o = vecinas[v.aldea];
      for (final (k, p) in o.paisanos.indexed) {
        p
          ..sitio = const [Punto(13.6, 14.4), Punto(9, 15.6), Punto(16, 9.8), Punto(12.4, 7.6), Punto(16.4, 17)][k % 5]
          ..destino = null;
      }
      o.trato = min(100, o.trato + 4);
      v.dice('${o.nombre}. ${o.riqueza > 60 ? 'Huele a pan y hay luz en todas las ventanas.' : o.riqueza < 30 ? 'Hay más tiendas que casas, y poca gente mira a los ojos.' : 'Humo en las chimeneas y nieve apartada a los lados.'}');
    } else {
      v.dice('Son las nueve. A las seis se va la luz, y entonces vienen más.');
    }
  }

  String _enLaPuerta(int i) {
    final e = tuya!, v = vecinas[e.aldea];
    if (i == 2) return 'Dais media vuelta. Desde el muro, nadie dice nada.';
    if (i == 1) {
      comida = max(0, comida - 12);
      v.trato = min(100, v.trato + 18);
    } else if (!_pasa(.5 + v.trato / 300 + ((e.carga[v.compra] ?? 0) > 2 ? .25 : 0))) {
      v.trato = max(-100, v.trato - 3);
      return '«Pues ya habéis hablado.» Una flecha se clava a tus pies. Os marcháis.';
    } else {
      v.trato = min(100, v.trato + 12);
    }
    _empieza(e);
    return 'La puerta se abre lo justo para pasar.';
  }

  /// Levanta el sitio. Con la misma semilla sale siempre igual, así que no hace falta guardarlo entero.
  Visita _monta(int semilla, int aldea) {
    final v = Visita._(semilla)..aldea = aldea, a = Random(semilla);
    if (aldea >= 0) {
      v
        ..rincones = _rinconesDe(vecinas[aldea])
        ..paseantes = _paseantesDe(vecinas[aldea], a);
      return v;
    }
    final l = lugares[tuya!.lugar], s = l.sitio;
    v.rincones = [for (final (q, n, x, y, r, m) in _parajes[s]!) Rincon(q, n, Punto(x, y), r, m * 17 ~/ 10)];
    // Se reparte lo que queda. Un sitio grande suele tener más, pero no siempre.
    final pesos = [for (final r in v.rincones) r.minutos * (.4 + a.nextDouble() * 1.2)], total = pesos.reduce((x, y) => x + y);
    for (final (k, r) in v.rincones.indexed) {
      s.botin.forEach((c, n) => r.hay[c] = n * l.queda * 1.75 * pesos[k] / total);
      final c = const ['comida', 'madera', 'medicina', 'hierro'][a.nextInt(4)];
      if (!s.botin.containsKey(c)) r.hay[c] = c == 'comida' || c == 'madera' ? 3.0 + a.nextInt(5) : 1;
    }
    final orden = [0, 1, 2, 3, 4, 5]..shuffle(a), casos = ['vivos', 'puerta', 'otros', 'trampa', 'cabra']..shuffle(a);
    if ((marcas['diario'] ?? 0) < _diario.length) casos.insert(0, 'diario');
    for (final (k, c) in casos.take(4).indexed) {
      v.rincones[orden[k]].caso = c;
    }
    final n = (s.peligro * 15 * invierno.fuerza).round();
    for (var k = 0; k < n; k++) {
      final r = v.rincones[a.nextInt(6)], g = a.nextDouble() * 6.28, d = r.radio + .8 + a.nextDouble() * 1.6;
      v.zombis.add(_nuevoMuerto(Punto((r.sitio.x + cos(g) * d).clamp(1.5, 22), (r.sitio.y + sin(g) * d).clamp(1.5, 22)), a.nextInt(12), id: -100 - k));
    }
    return v;
  }

  Zombi _nuevoMuerto(Punto p, int suerte, {int? id}) {
    final t = suerte == 0 ? Muerto.bruto : suerte < 3 ? Muerto.corredor : Muerto.normal;
    return Zombi(id ?? _ids++, p, t.vida, t);
  }

  // ---------------------------------------------------------------- Lo que puedes hacer

  /// Alguien que está aquí contigo: de los tuyos, de la aldea o recién encontrado.
  Persona? aqui(int id) {
    final v = visita;
    if (v == null) return null;
    return [...tuya!.gente, if (v.esAldea) ...vecinas[v.aldea].paisanos, ...v.paseantes, ?v.encontrada].where((p) => p.id == id).firstOrNull;
  }

  void vaSitio(Punto p) {
    final v = visita!;
    v.tareas.remove(Visita.tuNumero);
    v
      ..destino = Punto(p.x.clamp(1, ladoSitio - 1.2), p.y.clamp(1, ladoSitio - 1.2))
      ..aRincon = -1
      ..aQuien = -1
      ..llegado = false;
  }

  void vaRincon(int k, {bool prisa = false}) {
    final v = visita!, r = v.rincones[k]..prisa = prisa;
    vaSitio(r.sitio);
    v.aRincon = k;
  }

  void vaPersona(int id) {
    vaSitio(aqui(id)!.sitio);
    visita!.aQuien = id;
  }

  /// Quien iría a un rincón sin ti: con las manos libres y buena mano para buscar.
  Persona? puedeIr(int k) {
    final v = visita!, l = [for (final p in tuya!.gente) if (p.salud > 35 && !v.tareas.containsKey(p.id)) p];
    return l.isEmpty || v.esAldea || v.rincones[k].hecho ? null : l.reduce((a, b) => a.sabe(Oficio.explorador) >= b.sabe(Oficio.explorador) ? a : b);
  }

  void mandaRincon(int k, {bool prisa = false}) {
    final p = puedeIr(k);
    if (p == null) return;
    visita!
      ..rincones[k].prisa = prisa
      ..tareas[p.id] = k
      ..voces[p.id] = (p.es(Rasgo.miedoso) ? 'Vale, pero no os vayáis' : p.es(Rasgo.grunon) ? 'Siempre me toca' : 'Voy', visita!.minuto + 25);
  }

  /// Todo el mundo deja lo que hace y vuelve contigo.
  void juntaos() => visita!.tareas.clear();

  double get hueco => max(0, tuya!.cabe - tuya!.carga.values.fold(0.0, (n, x) => n + x));

  /// Se acaba la visita y se emprende el camino a casa.
  void marchaos() {
    final v = visita!, e = tuya!;
    e.rebuscado = v.hechos;
    for (final p in e.gente) {
      p.destino = null;
    }
    visita = null;
  }

  // ---------------------------------------------------------------- Un minuto

  /// Anda sin atravesar las casas: las rodea por el lado corto.
  Punto _rodea(Visita v, Punto s, Punto d, double n) {
    var q = s.hacia(d, n);
    for (final r in v.rincones) {
      final k = q.a(r.sitio);
      if (k >= r.radio || r.radio < 1) continue;
      final g = atan2(q.y - r.sitio.y, q.x - r.sitio.x), cruz = (q.x - r.sitio.x) * (d.y - r.sitio.y) - (q.y - r.sitio.y) * (d.x - r.sitio.x), w = g + (cruz >= 0 ? 1 : -1) * n / r.radio;
      q = Punto(r.sitio.x + cos(w) * r.radio, r.sitio.y + sin(w) * r.radio);
    }
    return Punto(q.x.clamp(.8, ladoSitio - .8), q.y.clamp(.8, ladoSitio - .8));
  }

  void ticSitio() {
    final v = visita;
    if (v == null || asuntos.isNotEmpty) return;
    v
      ..minuto += 1
      ..ruido = max(0, v.ruido - .25)
      ..golpes.removeWhere((g) => g.$2 < v.minuto - 6)
      ..voces.removeWhere((_, x) => x.$2 < v.minuto);
    _andas(v);
    if (visita == null) return;
    if (v.esAldea) return _pasaEnAldea(v);
    _compania(v);
    _buscan_(v);
    _muertos(v);
    if (v.minuto == anochece) v.dice('Se va la luz. Desde ahora, cada minuto cuenta.');
    if (v.minuto >= 22 * 60 && asuntos.isEmpty) asuntos.add(Asunto('sitio_noche', 'Ya no se ve nada', 'No queda luz ni para encontrar el trineo. Os vais con lo que hay.', const [('Volver a casa', '')]));
  }

  void _andas(Visita v) {
    if (v.aQuien >= 0 && !v.llegado) {
      final p = aqui(v.aQuien);
      if (p == null) {
        v.aQuien = -1;
      } else {
        v.destino = p.sitio;
        if (v.tu.a(p.sitio) < 1.4) {
          v
            ..destino = null
            ..llegado = true;
        }
      }
    }
    final d = v.destino;
    if (d == null) return;
    final antes = v.tu;
    v.tu = _rodea(v, v.tu, d, yo.salud < 35 ? .26 : .42);
    if (v.aRincon >= 0) {
      final r = v.rincones[v.aRincon];
      if (v.tu.a(r.sitio) > r.radio + .7) return;
      v.destino = null;
      if (v.esAldea) {
        _mira(v, r);
      } else if (!r.hecho) {
        v.tareas[Visita.tuNumero] = v.aRincon;
      }
      v.aRincon = -1;
    } else if (v.tu.a(d) < .3 || v.tu.a(antes) < .05) {
      v.destino = null;
    }
  }

  /// Quienes van contigo: te siguen, buscan donde les digas y pelean si hace falta.
  void _compania(Visita v) {
    for (final (k, p) in tuya!.gente.indexed) {
      final malo = _cercano(v, p.sitio), lejos = malo?.sitio.a(p.sitio) ?? 99, alcanza = max(1.3, min(mejorArma.alcance, 6)), planta = p.es(Rasgo.valiente) ? 6 : p.es(Rasgo.miedoso) ? 1.8 : 4;
      if (p.salud < 30) {
        p.sitio = _rodea(v, p.sitio, Punto(entrada.x - .8 + k * .4, entrada.y + .6), .3);
      } else if (malo != null && lejos < max(planta, alcanza)) {
        if (lejos > alcanza) p.sitio = _rodea(v, p.sitio, malo.sitio, .36);
        if (lejos <= alcanza && _pasa(.15)) {
          _hiereMuerto(v, malo, mejorArma.dano * (.6 + .6 * p.sabe(Oficio.guardia)));
          v.ruido = min(100, v.ruido + (mejorArma == Arma.mosquete ? 14 : 1.2));
        }
      } else if (v.tareas[p.id] case final int r?) {
        final o = v.rincones[r];
        if (p.sitio.a(o.sitio) > o.radio + .7) p.sitio = _rodea(v, p.sitio, o.sitio, .38);
      } else {
        // Detrás de ti, cada cual en su sitio.
        final g = k * 1.3 + .6, d = Punto(v.tu.x + cos(g) * 1.5, v.tu.y + sin(g) * 1.5);
        if (p.sitio.a(d) > .7) p.sitio = _rodea(v, p.sitio, d, .4);
      }
    }
  }

  void _buscan_(Visita v) {
    for (final MapEntry(key: id, value: k) in [...v.tareas.entries]) {
      final r = v.rincones[k], p = id == Visita.tuNumero ? null : aqui(id);
      if (id != Visita.tuNumero && p == null || r.hecho) {
        v.tareas.remove(id);
        continue;
      }
      final s = p?.sitio ?? v.tu;
      if (s.a(r.sitio) > r.radio + 1.1) continue;
      r.falta -= (p == null ? .95 : .7 + .5 * p.sabe(Oficio.explorador)) * (r.prisa ? 2.2 : 1);
      v.ruido = min(100, v.ruido + (r.prisa ? 1.4 : .27));
      if (r.falta <= 0) {
        _vacia(v, k, p);
        return;
      }
    }
  }

  void _vacia(Visita v, int k, Persona? p, {double parte = 1}) {
    final r = v.rincones[k], e = tuya!, coge = <String, double>{};
    r.hecho = true;
    v.tareas.removeWhere((_, x) => x == k);
    r.hay.forEach((c, n) {
      final x = min(hueco, n * parte * (r.prisa ? .7 : 1));
      if (x < .5) return;
      coge[c] = x;
      e.carga.update(c, (y) => y + x, ifAbsent: () => x);
    });
    if (p != null) p.mana[Oficio.explorador] = min(1.8, p.sabe(Oficio.explorador) + .03);
    final azar = _pasa(.45) ? ' ${_uno(_hallazgos)}' : '';
    v.dice('${r.nombre}: ${coge.isEmpty ? (hueco < 1 ? 'había cosas, pero ya no cabe nada' : 'nada que valga la pena') : _cuentaCarga(coge)}.$azar');
    if (r.caso.isNotEmpty) _caso(v, k, p);
  }

  Zombi? _cercano(Visita v, Punto p) {
    Zombi? r;
    for (final x in v.zombis) {
      if (v.despiertos.contains(x.id) && (r == null || x.sitio.a(p) < r.sitio.a(p))) r = x;
    }
    return r;
  }

  void _hiereMuerto(Visita v, Zombi x, double n) {
    x.vida -= n;
    v.golpes.add((x.sitio, v.minuto));
    v.despiertos.add(x.id);
    if (x.vida > 0) return;
    v.zombis.remove(x);
    v.despiertos.remove(x.id);
    bajas++;
  }

  void _muertos(Visita v) {
    final e = tuya!, noche_ = ((v.minuto - anochece) / 120).clamp(0.0, 1.0);
    if (_pasa((.0015 + v.ruido * .00026 + noche_ * .03) * invierno.fuerza) && v.zombis.length < 26) {
      final g = z.nextDouble() * ladoSitio, x = _nuevoMuerto(_pasa(.5) ? Punto(g, 1) : Punto(1, g), z.nextInt(12));
      v.zombis.add(x);
      v.despiertos.add(x.id);
    }
    for (final x in [...v.zombis]) {
      final todos_ = [(v.tu, null as Persona?), for (final p in e.gente) (p.sitio, p)]..sort((a, b) => a.$1.a(x.sitio).compareTo(b.$1.a(x.sitio)));
      final (s, p) = todos_.first;
      final d = s.a(x.sitio);
      if (!v.despiertos.contains(x.id)) {
        if (_pasa(v.ruido * .0006 + (d < 1.7 ? .025 : 0))) v.despiertos.add(x.id);
        continue;
      }
      if (d > 1) x.sitio = _rodea(v, x.sitio, s, x.tipo.paso * .3);
      if (d > 1.15) continue;
      if (p == null && _pasa(.13)) _hiereMuerto(v, x, 1.2);
      if (!_pasa(p == null ? .05 : .032)) continue;
      final n = (9 + z.nextInt(12)) * (x.tipo == Muerto.bruto ? 1.6 : 1);
      v.golpes.add((s, v.minuto));
      if (p == null) {
        yo.salud -= n;
        if (yo.salud <= 0) return _caesLejos(v);
        continue;
      }
      p
        ..salud -= n
        ..miedo = min(100, p.miedo + 6);
      v.voces[p.id] = (p.salud < 30 ? 'No puedo más' : '¡Aquí!', v.minuto + 12);
      if (p.salud <= 0) return _cae(v, p);
    }
  }

  void _cae(Visita v, Persona p) {
    final e = tuya!;
    e.gente.remove(p);
    e.caidos.add(p);
    v.tareas.remove(p.id);
    for (final q in e.gente) {
      recuerda(q, 'Vio caer a ${p.nombre}', animo: -14, con: p.id);
      q.miedo = min(100, q.miedo + 12);
    }
    // Más de la mitad de las veces sigue con vida. Lo que pase después lo decides tú.
    final vive = _pasa(.65);
    asuntos.add(Asunto('sitio_cae', 'Cae ${p.nombre}', '${vive ? 'Todavía respira, pero no puede andar.' : 'No ha gritado.'} ${_quienes(p)}', [
      vive ? ('Cargar con ${p.nombre}', 'Ocupa quince de carga. Se salvará') : const ('Llevar su cuerpo a casa', 'Ocupa quince de carga. Su gente podrá despedirse'),
      ('Dejar allí a ${p.nombre}', vive ? 'Nadie del grupo lo olvidará' : 'No hay tiempo. En casa habrá que contarlo'),
    ], quien: p.id, dato: vive ? 1 : 0));
  }

  void _caesLejos(Visita v) {
    final e = tuya!, l = [...e.gente]..sort((a, b) => b.carino.compareTo(a.carino)), q = l.firstOrNull;
    yo.salud = 20;
    e.malherido = true;
    if (q != null) {
      _carino(q, 8);
      recuerda(q, 'Te sacó a cuestas de entre los muertos', apoyo: 5, animo: 4);
      e.carga.updateAll((_, n) => n * .5);
    } else {
      e
        ..carga.clear()
        ..vuelve += 1;
    }
    asuntos.add(Asunto('sitio_caes', 'Todo se vuelve blanco', q == null ? 'Despiertas en la nieve, muy lejos, con el trineo vacío. No sabes cómo has salido.' : 'Oyes a ${q.nombre} gritar tu nombre. Luego, el trineo moviéndose. Han dejado la mitad de la carga para poder llevarte.', const [('Volver a casa', '')], quien: q?.id ?? -1));
  }

  // ---------------------------------------------------------------- Lo que sale al paso

  void _caso(Visita v, int k, Persona? p) {
    final r = v.rincones[k];
    final donde = r.nombre.toLowerCase();
    switch (r.caso) {
      case 'diario':
        final n = marcas['diario'] ?? 0;
        if (n >= _diario.length) return;
        asuntos.add(Asunto('sitio_diario', n == 3 ? 'El final de la historia' : 'Una nota en la pared', '${n == 3 ? '' : 'En ${_el(donde)}, escrito a lápiz: '}${_diario[n]}', n == 3 ? const [('«Lo has hecho muy bien, Lunes»', 'Se viene con vosotros')] : const [('Guardar la nota', 'Habrá más. Quizá en otro sitio')], dato: k));
      case 'puerta':
        asuntos.add(Asunto('sitio_puerta', 'Una puerta cerrada', 'Al fondo de ${_el(donde)} queda una puerta. Detrás se oye arañar. Por la rendija se ve casi tanto como lo que ya lleváis.', const [('Abrirla', 'Todo eso, y lo que araña'), ('Dejarla cerrada', 'Con lo que hay, basta')], dato: k));
      case 'trampa':
        final c = p ?? (tuya!.gente.isEmpty ? null : _uno(tuya!.gente));
        if (c == null) return;
        c.salud = max(12, c.salud - 18);
        asuntos.add(Asunto('sitio_trampa', 'El suelo cede', '${c.nombre} cae al sótano entre tablas rotas. Está en pie, pero no puede salir sin ayuda.', const [('Sacarle deprisa', 'A gritos y a tirones. Se oirá en todas partes'), ('Buscar una cuerda', 'Cuarenta minutos, y en silencio')], quien: c.id, dato: k));
      case 'cabra':
        asuntos.add(Asunto('sitio_cabra', 'Una cabra en el salón', 'Está encima de la mesa, mascando un calendario. Os mira como si llegarais tarde.', [('Llevárosla', hueco < 10 ? 'Habrá que dejar parte de la carga' : 'Ocupa diez de carga, y da leche'), const ('Dejarla con su calendario', 'Parece contenta')], dato: k));
      case 'otros':
        final l = [for (final (i, x) in vecinas.indexed) if (!x.caida) i];
        if (l.isEmpty) return;
        final i = l[v.semilla % l.length], o = vecinas[i], c = o.conocida;
        asuntos.add(Asunto('sitio_otros', 'No estáis solos', '${'Al salir de ${_el(donde)}'.replaceFirst('de el ', 'del ')} os encontráis de frente con otro grupo. ${c ? 'Son de ${o.nombre}.' : 'No los habíais visto nunca.'} Nadie levanta un arma, todavía.', const [('Repartir', 'La mitad para cada grupo, y quizá una amistad'), ('Que se busquen otro sitio', 'Todo para vosotros. Se acordarán'), ('Cambiar noticias y seguir', 'Media hora de charla. Algo se aprende')], dato: i));
      case 'vivos':
        final x = v.encontrada = _crea([for (final n in nombresAldea) if (!todos.any((q) => q.nombre == n)) n], 12.0 + z.nextInt(45), Punto(r.sitio.x + r.radio + .6, r.sitio.y + r.radio * .6));
        x.salud = 60;
        asuntos.add(Asunto('sitio_vivos', 'Alguien respira', 'Detrás de un armario, en ${_el(donde)}, hay alguien. Se llama ${x.nombre} y tiene ${x.edad.floor()} años. ${x.menor ? 'Lleva aquí nueve días. Ha contado cada uno.' : 'Lleva semanas aquí y habla muy bajito, por costumbre.'}', const [('«Te vienes con nosotros»', 'Una boca más, y dos manos más'), ('Darle comida y seguir', 'Tres raciones. Dirá que no necesita más')], quien: x.id, dato: k));
    }
  }

  String _el(String n) => '${const ['bloque', 'coche', 'garaje', 'silo', 'tractor', 'pozo', 'gallinero', 'almacén', 'quiosco', 'autobús', 'archivo', 'polvorín', 'camión', 'comedor', 'puesto', 'refugio', 'secadero', 'campamento', 'faro', 'contenedor', 'cuarto'].any(n.startsWith) ? 'el' : const ['ultramarinos', 'barracones'].any(n.startsWith) ? 'los' : const ['urgencias', 'cocheras', 'tiendas', 'rocas', 'redes'].any(n.startsWith) ? 'las' : 'la'} $n';

  String _respondeSitio(Asunto a, int i) {
    final v = visita!, e = tuya!;
    void cabenMenos(double n) {
      final total = e.carga.values.fold(0.0, (s, x) => s + x), tope = max(0.0, e.cabe - n);
      if (total > tope) e.carga.updateAll((_, x) => x * tope / total);
    }

    String di(String t) {
      v.dice(t);
      return t;
    }

    switch (a.tipo) {
      case 'sitio_noche' || 'sitio_caes':
        marchaos();
        return '';
      case 'sitio_cae':
        final p = e.caidos.where((p) => p.id == a.quien).firstOrNull;
        if (p == null) return '';
        if (i == 0) cabenMenos(15);
        if (i == 0 && a.dato == 1) {
          e.caidos.remove(p);
          e.gente.add(p
            ..salud = 14
            ..sitio = const Punto(20, 21.4));
          _carino(p, 16);
          recuerda(p, 'Cargaste con tu gente cuando no podía andar', apoyo: 10, animo: 6);
          return di('Va en el trineo, bajo todas las mantas. «Ya puedo andar», dice. No puede.');
        }
        if (a.dato == 1) {
          for (final q in e.gente) {
            _carino(q, -9);
            recuerda(q, 'Dejaste atrás a ${p.nombre}, que aún respiraba', apoyo: -10, animo: -8);
          }
        }
        if (i == 0) {
          marcas['trae_${a.quien}'] = 1;
          return di('El cuerpo va en el trineo, bajo una manta.');
        }
        return di('Le cerráis los ojos a ${p.nombre}. Nadie dice nada hasta mucho después.');
      case 'sitio_diario':
        marcas.update('diario', (n) => n + 1, ifAbsent: () => 1);
        if (marcas['diario'] == _diario.length) {
          marcas['lunes'] = 1;
          for (final p in e.gente) {
            p.animo = min(100, p.animo + 12);
          }
          return di('Lunes os sigue pisando vuestras huellas, una por una.');
        }
        return di('Doblas la nota y la guardas en el bolsillo de dentro.');
      case 'sitio_puerta':
        final r = v.rincones[a.dato];
        if (i == 1) return di('Atrancáis la puerta con una silla. Por si acaso.');
        for (var k = 0; k < 2 + z.nextInt(2); k++) {
          final x = _nuevoMuerto(Punto(r.sitio.x + r.radio + .4 + k * .4, r.sitio.y + r.radio * .7), 3 + z.nextInt(9));
          v.zombis.add(x);
          v.despiertos.add(x.id);
        }
        v.ruido = min(100, v.ruido + 25);
        r
          ..caso = ''
          ..prisa = false;
        _vacia(v, a.dato, null, parte: .8);
        return 'La puerta se abre de golpe.';
      case 'sitio_trampa':
        final p = aqui(a.quien);
        if (i == 0) {
          v.ruido = min(100, v.ruido + 45);
          return di('Arriba de un tirón. El eco tarda en callarse.');
        }
        v.minuto += 40;
        if (p != null) {
          _carino(p, 5);
          recuerda(p, 'No le dejaste en aquel sótano', apoyo: 5);
        }
        return di('Sale con serrín hasta en las orejas. «¿Habéis visto mis gafas?» No llevaba gafas.');
      case 'sitio_cabra':
        if (i == 1) return di('La cabra pasa la página. Va por marzo.');
        cabenMenos(10);
        marcas['trae_cabra'] = 1;
        return di('Se sube al trineo ella sola. Se queda con el mejor sitio.');
      case 'sitio_otros':
        final o = vecinas[a.dato]..conocida = true;
        if (i == 0) {
          e.carga.updateAll((_, n) => n * .5);
          o.trato = min(100, o.trato + 20);
          return di('Partís todo por la mitad, con mucha ceremonia. Eran de ${o.nombre}.');
        }
        if (i == 1) {
          o.trato = max(-100, o.trato - 22);
          v.ruido = min(100, v.ruido + 25);
          return di('Se van despacio y mirando atrás. En ${o.nombre} lo sabrán.');
        }
        v.minuto += 30;
        o.trato = min(100, o.trato + 7);
        final l = [...lugares]..sort((x, y) => y.queda.compareTo(x.queda));
        return di('Son de ${o.nombre}. Dicen que donde más queda es en ${l.first.sitio.conArticulo}, y que ${l.last.sitio.conArticulo} ya no merece la pena.');
      case 'sitio_vivos':
        final p = v.encontrada;
        v.encontrada = null;
        if (p == null) return '';
        if (i == 1) {
          e.carga.update('comida', (n) => max(0, n - 3), ifAbsent: () => 0);
          for (final q in e.gente) {
            recuerda(q, 'Dejasteis a ${p.nombre} atrás', animo: -7, apoyo: q.igualdad > .5 ? -6 : -1);
          }
          return di('${p.nombre} dice que sí con la cabeza a todo. Al girarte, ya ha cerrado el armario.');
        }
        _seUne(p, 32, 'Le sacaste de entre los muertos');
        return di('${p.nombre} coge una mochila que ya tenía preparada.');
    }
    return '';
  }

  /// Alguien se une al grupo, y luego a la aldea.
  void _seUne(Persona p, double carino, String porque) {
    final e = tuya!;
    p
      ..carino = max(p.carino, carino)
      ..apoyo = 70;
    recuerda(p, porque, apoyo: 20, animo: 8);
    for (final q in e.gente) {
      _trato(p, q, 35);
    }
    e.gente.add(p);
    e.nuevas.add(p.id);
  }
}
