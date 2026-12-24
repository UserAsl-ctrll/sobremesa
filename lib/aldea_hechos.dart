part of 'aldea_reglas.dart';

/// Lo que pasa en la aldea y lo que cada persona entiende.
///
/// Un hecho es siempre el mismo; lo que cambia es la lectura. Cada cual se queda con la que mejor encaja
/// con lo que valora, su carácter, lo que siente por ti y quién se lo ha contado. Luego la repite a los suyos.
/// Añadir un hecho es añadir una entrada a `sucesos` y llamar a `sucede` donde pase.

/// Una manera de entender un hecho. Todo son números sencillos: se suman y gana la más alta.
class Lectura {
  const Lectura(this.dice, this.recuerdo, this.apoyo, {this.base = 0, this.valora = (0, 0, 0), this.si = const {}, this.miedo = 0, this.carino = 0, this.ocurre = '', this.empuja = (0, 0, 0), this.animo = 0, this.asusta = 0, this.fe});

  /// Cómo lo cuenta, y lo que recordará. En los dos, `%q` y `%o` son las personas del hecho.
  final String dice, recuerdo;

  /// Lo que le hace pensar de ti, lo que le pesa y lo que le asusta.
  final double apoyo, animo, asusta;

  /// Con quién encaja: lo que valora (libertad, igualdad, orden), sus rasgos, el miedo que tiene y lo que te aprecia.
  final double base, miedo, carino;
  final (double, double, double) valora;
  final Map<Rasgo, double> si;

  /// Solo si el hecho trae esta marca: por ejemplo, que había hambre.
  final String ocurre;

  /// Hacia dónde le lleva creérselo.
  final (double, double, double) empuja;

  /// Lo que le dice de tu palabra: 1, que cumples; 0, que no.
  final double? fe;
}

/// Algo que se comenta: cómo se titula y qué se puede entender.
class Suceso {
  const Suceso(this.titulo, this.lecturas);
  final String titulo;
  final List<Lectura> lecturas;
}

const _otraVez = Lectura('Sus razones habrá', '', 0, base: .3);

/// Las tablas. Escritas a mano, una vez; en la partida solo se consultan.
const sucesos = <String, Suceso>{
  'perdon': Suceso('Perdonaste el robo de %q', [
    Lectura('Tenía hambre. Cualquiera habría hecho lo mismo', 'Perdonaste a quien robó por hambre', 7, valora: (.2, 1, -.2), si: {Rasgo.generoso: .3}, base: .15, ocurre: 'hambre', empuja: (0, .025, -.01)),
    Lectura('Aquí robar sale gratis', 'Dejaste sin castigo un robo', -8, valora: (0, 0, 1), si: {Rasgo.envidioso: .3, Rasgo.trabajador: .2}, carino: -.3, empuja: (0, 0, .025)),
    Lectura('Todo el mundo merece otra oportunidad', 'Diste otra oportunidad a %q', 4, valora: (.7, .2, -.5), si: {Rasgo.leal: .1, Rasgo.alegre: .2}, carino: .3, empuja: (.015, 0, 0)),
  ]),
  'encierro': Suceso('Encerraste a %q por robar', [
    Lectura('Quien la hace, la paga. Así se duerme en paz', 'Castigaste un robo', 5, valora: (-.2, 0, 1), miedo: .3, empuja: (0, 0, .02)),
    Lectura('Encerrar a quien tiene hambre no quita el hambre', 'Encerraste a alguien por tener hambre', -7, valora: (.2, 1, -.3), si: {Rasgo.generoso: .3}, base: .1, ocurre: 'hambre', empuja: (.01, .025, 0)),
    Lectura('Hoy ha sido %q. Mañana puedo ser yo', 'Encerraste a %q y pensó en sí', -4, valora: (.8, 0, -.5), si: {Rasgo.miedoso: .3, Rasgo.rebelde: .3}, carino: -.3, asusta: 6, empuja: (.02, 0, 0)),
  ]),
  'destierro': Suceso('Echaste a %q de la aldea', [
    Lectura('Echar a alguien en pleno invierno es matar sin mancharse', 'Echaste a %q al bosque por robar', -10, valora: (.5, .7, -.4), si: {Rasgo.generoso: .3}, base: .2, empuja: (.02, .02, -.02)),
    Lectura('Un ejemplo así no se olvida. Y hacía falta', 'Echaste a quien robaba', 5, valora: (-.4, -.3, 1), si: {Rasgo.valiente: .1}, empuja: (0, 0, .025)),
    Lectura('Mejor no destacar en nada', 'Aprendió a no hacer ruido', -3, miedo: 1, si: {Rasgo.miedoso: .5}, asusta: 9, empuja: (-.02, 0, .01)),
  ]),
  'puerta_deja': Suceso('No quisiste saber quién abrió la puerta', [
    Lectura('Duermo al lado de quien lo hizo, y no sé quién es', 'Dejaste sin aclarar lo de la puerta', -7, valora: (0, 0, .8), miedo: .5, si: {Rasgo.miedoso: .4}, base: .2, asusta: 7, empuja: (0, 0, .02)),
    Lectura('Mejor así. Buscar culpables nos habría roto', 'No quisiste repartir culpas', 4, valora: (.7, .2, -.6), carino: .3, empuja: (.015, 0, 0)),
  ]),
  'puerta_error': Suceso('Señalaste a %q, que no había sido', [
    Lectura('Hoy ha sido %q. Mañana, cualquiera', 'Señalaste a %q sin razón y te callaste', -9, valora: (.7, .3, -.2), si: {Rasgo.miedoso: .2, Rasgo.rebelde: .2}, base: .25, asusta: 5, empuja: (.025, 0, 0), fe: 0),
    Lectura('Se equivocó. Alguien tenía que decir algo', 'Te equivocaste con %q', -2, valora: (0, 0, .5), carino: .5, si: {Rasgo.leal: .3}),
  ]),
  'puerta_perdon': Suceso('Perdonaste a %q lo de la puerta', [
    Lectura('Podríamos haber muerto, y aquí no ha pasado nada', 'Perdonaste a quien abrió la puerta', -8, valora: (0, 0, 1), miedo: .3, si: {Rasgo.rencoroso: .4}, base: .1, empuja: (0, 0, .025)),
    Lectura('Si se perdona eso, aquí cabemos todos', 'Perdonaste lo peor que se ha hecho aquí', 7, valora: (.6, .6, -.4), si: {Rasgo.generoso: .3, Rasgo.alegre: .2}, base: .1, carino: .3, empuja: (.01, .01, -.01)),
  ]),
  'puerta_encierro': Suceso('Encerraste a %q por abrir la puerta', [
    Lectura('Tres días. Ni más ni menos', 'Castigaste con cabeza a quien abrió la puerta', 6, valora: (0, .1, .8), base: .25, empuja: (0, 0, .015)),
    Lectura('Casi nos matan, y tres días', 'Te quedaste corto con quien abrió la puerta', -4, valora: (0, 0, .6), miedo: .4, si: {Rasgo.rencoroso: .5}, empuja: (0, 0, .02)),
    Lectura('Nadie pregunta por qué lo hizo', 'Encerraste a %q sin arreglar nada', -4, valora: (.6, .4, -.4), si: {Rasgo.generoso: .3}, empuja: (.015, .01, 0)),
  ]),
  'puerta_destierro': Suceso('Echaste a %q por abrir la puerta', [
    Lectura('Quien abre a los de fuera, que se vaya con ellos', 'Echaste a quien abrió la puerta', 6, valora: (-.4, -.2, 1), miedo: .3, base: .15, empuja: (0, 0, .025)),
    Lectura('Echar a alguien en pleno invierno es matar sin mancharse', 'Echaste a %q al bosque', -10, valora: (.5, .7, -.4), si: {Rasgo.generoso: .3}, base: .2, empuja: (.02, .02, -.02)),
  ]),
  'abre': Suceso('Abriste la puerta a gente de fuera', [
    Lectura('Nosotros también llegamos así una vez', 'Acogiste a quien no tenía a nadie', 5, valora: (.2, 1, -.2), si: {Rasgo.generoso: .3, Rasgo.alegre: .1}, empuja: (0, .02, 0)),
    Lectura('Más bocas y la misma olla', 'Metiste más bocas con la despensa vacía', -8, valora: (0, -.6, .3), si: {Rasgo.envidioso: .4}, base: .35, ocurre: 'escasez', empuja: (0, -.015, .01)),
    Lectura('¿Quién sabe lo que traen consigo?', 'Dejaste entrar a desconocidos', -4, valora: (0, -.3, .7), si: {Rasgo.miedoso: .4}, miedo: .4, asusta: 4, empuja: (0, 0, .015)),
    Lectura('Más manos. Buena falta hacían', 'Trajiste manos nuevas', 3, si: {Rasgo.trabajador: .5, Rasgo.curioso: .4}, valora: (.3, 0, 0)),
  ]),
  'cierra': Suceso('No abriste a quien llamaba', [
    Lectura('Oí cómo se alejaban. No he dormido', 'Cerraste la puerta a quien pedía ayuda', -6, valora: (.2, 1, -.2), si: {Rasgo.generoso: .4}, empuja: (0, .02, 0)),
    Lectura('Primero, los de dentro', 'No dejaste entrar a desconocidos', 4, valora: (0, -.4, .7), miedo: .7, si: {Rasgo.miedoso: .2}, empuja: (0, -.015, .015)),
  ]),
  'carga': Suceso('La guardia cargó contra la plaza', [
    Lectura('Pegaron a gente que solo pedía hablar', 'Mandaste a la guardia contra la gente', -14, valora: (.6, .3, -.3), base: .75, empuja: (.045, .01, -.03)),
    Lectura('Si dejas la plaza, dejas el muro', 'Pusiste orden en la plaza', 3, valora: (-.6, -.2, 1.2), carino: .5, empuja: (-.01, 0, .03)),
    Lectura('Se me quitaron las ganas de protestar', 'Vio lo que pasa por protestar', -9, miedo: 1.1, si: {Rasgo.miedoso: .7}, base: .25, asusta: 14, empuja: (-.03, 0, .01)),
  ]),
  'ejecuta': Suceso('%q murió en la plaza por orden tuya', [
    Lectura('Eso no fue orden. Fue un asesinato', 'Mandaste matar a %q', -14, base: 1, valora: (.3, .3, -.3), empuja: (.05, .01, -.04)),
    Lectura('Nadie quería que acabara así', 'Vio morir a %q en la plaza', -6, carino: 1.2, valora: (-.3, 0, .5), base: .5, animo: -6),
  ]),
  'cede': Suceso('Cediste ante la plaza', [
    Lectura('Cuando la gente se junta, se la escucha', 'Escuchaste a la plaza', 5, valora: (1, .3, -.3), si: {Rasgo.rebelde: .3}, empuja: (.025, 0, -.01)),
    Lectura('Quien grita más, manda', 'Cediste ante una protesta', -5, valora: (-.3, 0, 1), empuja: (0, 0, .02)),
  ]),
  'justicia': Suceso('Castigaste a %q, de la guardia', [
    Lectura('Por fin alguien les para los pies', 'Paraste los pies a la guardia', 7, valora: (.6, .4, 0), base: .5, empuja: (.015, .01, 0)),
    Lectura('Si la guardia duda, ¿quién nos defiende?', 'Humillaste a la guardia', -5, valora: (-.3, 0, .8), miedo: .6, empuja: (0, 0, .015)),
  ]),
  'silencio': Suceso('Un guardia pegó a %o y callaste', [
    Lectura('La guardia pega y no pasa nada', 'La guardia pega y tú callas', -10, valora: (.6, .4, -.2), base: .45, empuja: (.035, .01, -.03)),
    Lectura('%o algo haría', 'Prefirió no preguntar por %o', 0, valora: (-.4, -.3, .7), miedo: .4, asusta: 7, empuja: (-.015, 0, .015)),
  ]),
  'urnas': Suceso('No reconociste las elecciones', [
    Lectura('Nos robaron el voto', 'Robaste unas elecciones', -23, base: .8, valora: (.8, .3, -.3), empuja: (.06, 0, -.03)),
    Lectura('En invierno no se cambia de mando', 'Prefirió que siguieras', 3, valora: (-.8, 0, .8), carino: .8, empuja: (-.02, 0, .02)),
  ]),
  'purga': Suceso('Encerraste a quien votó en contra', [
    Lectura('El consejo ya no es de nadie', 'Hiciste una purga', -16, base: .7, valora: (.8, .2, -.3), empuja: (.05, 0, -.03)),
    Lectura('La causa necesita mano dura', 'Creyó en la mano dura', 3, valora: (-.8, .5, .7), carino: .4, empuja: (-.03, .01, .02)),
  ]),
  'trama': Suceso('Se llevaron a %q de madrugada', [
    Lectura('Se han llevado a %q por hablar', 'Te llevaste a %q de noche', -9, valora: (1, .2, -.3), base: .35, empuja: (.035, 0, -.02)),
    Lectura('Algo estaría preparando', 'Paraste a tiempo a %q', 2, valora: (-.6, 0, .8), carino: .5, empuja: (0, 0, .015)),
    Lectura('Yo no he visto nada', 'No vio nada', -2, miedo: 1.2, si: {Rasgo.miedoso: .5}, asusta: 9, empuja: (-.03, 0, 0)),
  ]),
  'golpes': Suceso('Rompiste la huelga a golpes', [
    Lectura('A palos trabaja cualquiera. Un día', 'Rompiste una huelga a golpes', -9, valora: (.7, .4, -.3), base: .4, empuja: (.03, .015, -.02)),
    Lectura('Mientras paraban, el resto tiraba del carro', 'Acabaste con una huelga', 4, valora: (-.3, -.3, .8), si: {Rasgo.trabajador: .4}, empuja: (0, -.01, .02)),
  ]),
  'saqueo': Suceso('Volvisteis cargados de %q', [
    Lectura('Esa comida era de alguien', 'Mandaste saquear %q', -13, valora: (.3, .9, -.1), base: .3, si: {Rasgo.generoso: .3}, empuja: (0, .025, 0)),
    Lectura('Ellos o nosotros', 'Trajiste lo que hacía falta, por las malas', 5, valora: (-.1, -.7, .6), si: {Rasgo.valiente: .2}, empuja: (0, -.025, .015)),
    Lectura('Vendrán a devolvernos la visita', 'Teme que %q se vengue', -5, miedo: 1, si: {Rasgo.miedoso: .5}, asusta: 8),
  ]),
  'tributo': Suceso('Pagaste el tributo de %q', [
    Lectura('Hoy un saco. Mañana, dos', 'Pagaste tributo a %q', -7, valora: (.4, 0, .7), si: {Rasgo.valiente: .4}, base: .1, empuja: (0, 0, .015)),
    Lectura('Mejor perder grano que gente', 'Evitaste una pelea con %q', 4, miedo: .8, valora: (0, .3, -.2), si: {Rasgo.miedoso: .4}, base: .15),
  ]),
  'planta': Suceso('Plantaste cara a %q', [
    Lectura('Con la cabeza alta', 'Plantaste cara a %q', 6, valora: (.4, 0, .3), si: {Rasgo.valiente: .5}, base: .4, empuja: (.01, 0, 0)),
    Lectura('El orgullo no para una flecha', 'Te jugaste la aldea por orgullo', -3, miedo: 1.1, si: {Rasgo.miedoso: .5}, asusta: 6),
  ]),
  'cura': Suceso('Intentaste salvar a %q', [
    Lectura('Si me toca a mí, también lo intentará', 'Intentaste salvar a %q', 6, valora: (0, .6, 0), base: .45, carino: .2, empuja: (0, .015, 0)),
    Lectura('Gastar medicina en una mordedura es tirarla', 'Gastaste medicina en una mordedura', -4, valora: (0, -.6, .7), miedo: .4, empuja: (0, 0, .01)),
  ]),
  'fuera': Suceso('Mandaste a %q al otro lado del muro', [
    Lectura('Seguía siendo %q', 'Echaste a %q aún con vida', -8, valora: (.3, .8, -.3), base: .25, empuja: (0, .02, 0)),
    Lectura('Era %q o el resto', 'Protegiste a la aldea', 4, valora: (0, -.3, .8), miedo: .6, empuja: (0, 0, .015)),
  ]),
  'muerte': Suceso('Ha muerto %q', [
    Lectura('Dio la vida por el resto', 'No olvida a quien defendió el muro', 1, base: .3, ocurre: 'muro', valora: (0, .2, .4), si: {Rasgo.valiente: .4}, empuja: (0, .01, .02)),
    Lectura('Esto se podía haber evitado', 'Cree que %q murió por tu culpa', -7, carino: -1.3, valora: (.4, .2, 0), si: {Rasgo.rencoroso: .3, Rasgo.rebelde: .2}, base: .05, empuja: (.015, 0, 0)),
    Lectura('Los muertos se cobran lo suyo', 'Cree que los muertos se cobran lo suyo', 0, miedo: 1, valora: (-.3, 0, .2), si: {Rasgo.miedoso: .3}, asusta: 6, empuja: (-.02, 0, .02)),
  ]),
  'promesa_no': Suceso('No cumpliste lo que le dijiste a %q', [
    Lectura('Sus palabras no valen nada', '', 0, base: .6, carino: -.8, si: {Rasgo.rebelde: .3}, fe: 0),
    Lectura('No habrá podido', '', 0, carino: 1.2, si: {Rasgo.leal: .5}, base: .1),
  ]),
  'rumor': Suceso('Dicen que guardas comida para ti', [
    Lectura('Lo que faltaba. Y el resto, apretando el cinturón', 'Oyó cosas feas de ti', -7, valora: (0, .8, 0), carino: -1.2, si: {Rasgo.envidioso: .4, Rasgo.rencoroso: .2}, base: .3, empuja: (0, .02, 0)),
    Lectura('Eso lo dice quien te tiene ganas', 'No se creyó lo que decían de ti', 1, carino: 1.3, si: {Rasgo.leal: .4}, base: .1),
  ]),
};

/// Algo que ha pasado. `lee` dice quién lo sabe y con qué lectura se ha quedado; `de`, quién se lo contó (-1, lo vio).
class Hecho {
  Hecho(this.id, this.dia, this.tipo, this.q, this.o, this.marcas);
  final int id, dia;
  final String tipo, q, o;
  final Set<String> marcas;
  final Map<int, int> lee = {}, de = {};

  /// Si ya diste tu versión.
  bool explicado = false;
  Suceso get suceso => sucesos[tipo]!;
  String _pon(String t) => t.replaceAll('%q', q).replaceAll('%o', o);
  String get titulo => _pon(suceso.titulo);
  Lectura lectura(int k) => k < suceso.lecturas.length ? suceso.lecturas[k] : _otraVez;
  String dice(int k) => _pon(lectura(k).dice);
  String recuerdo(int k) => _pon(lectura(k).recuerdo);
  List<Object> aJson() => [id, dia, tipo, q, o, [...marcas], [for (final e in lee.entries) ...[e.key, e.value, de[e.key] ?? -1]], explicado ? 1 : 0];
  static Hecho? lee_(List<dynamic> j) {
    if (!sucesos.containsKey(j[2])) return null;
    final h = Hecho(j[0] as int, j[1] as int, j[2] as String, j[3] as String, j[4] as String, {for (final m in j[5] as List) m as String})..explicado = j[7] == 1, l = (j[6] as List).cast<int>();
    for (var k = 0; k + 2 < l.length; k += 3) {
      h.lee[l[k]] = min(l[k + 1], h.suceso.lecturas.length);
      h.de[l[k]] = l[k + 2];
    }
    return h;
  }
}

extension Hechos on Aldea {
  /// Pasa algo de lo que se hablará. Lo ven quienes estaban; el resto se entera por ellos.
  void sucede(String tipo, {Persona? quien, Persona? otro, String? q, Set<String> marcas = const {}, double ven = .15, bool Function(Persona)? salvo}) {
    final h = Hecho(_ids++, dia, tipo, q ?? quien?.nombre ?? '', otro?.nombre ?? '', {...marcas});
    hechos.add(h);
    if (hechos.length > 10) hechos.removeAt(0);
    for (final p in adultos.toList()) {
      if (p == quien || p == otro || (salvo?.call(p) ?? false)) {
        // A quien le toca de cerca ya le ha pasado: no hace falta que se lo cuenten.
        h.lee[p.id] = h.suceso.lecturas.length;
      } else if (!pensando || _pasa(ven)) {
        _entera(h, p, null);
      }
    }
    if (pensando && this.marcas['hechos'] == null) cuenta('De esto se va a hablar, y no todo el mundo entenderá lo mismo. Míralo en Diario.', gordo: true);
    this.marcas['hechos'] = 1;
  }

  /// Lo que encaja una lectura con alguien. Es una suma, y se puede leer entera.
  double encaja(Hecho h, Lectura l, Persona p) {
    if (l.ocurre.isNotEmpty && !h.marcas.contains(l.ocurre)) return -9;
    var n = l.base + l.valora.$1 * (p.libertad - .5) * 2 + l.valora.$2 * (p.igualdad - .5) * 2 + l.valora.$3 * (p.orden - .5) * 2 + l.miedo * p.miedo / 100 + l.carino * p.carino / 100;
    for (final r in p.rasgos) {
      n += l.si[r] ?? 0;
    }
    return n;
  }

  /// Con qué se queda. Quien lo cuenta tira hacia lo suyo, más cuanto más se le quiere y mejor habla.
  int _lee(Hecho h, Persona p, Persona? cuenta, {int oficial = -1}) {
    var mejor = h.suceso.lecturas.length, n = _otraVez.base;
    for (final (k, l) in h.suceso.lecturas.indexed) {
      var x = encaja(h, l, p);
      if (cuenta != null && h.lee[cuenta.id] == k) x += .1 + max(0, p.con(cuenta.id)) / 260 + cuenta.carisma * .25;
      if (k == oficial) x += .7 * p.palabra.media + p.carino / 250;
      if (x > n) {
        n = x;
        mejor = k;
      }
    }
    return mejor;
  }

  void _entera(Hecho h, Persona p, Persona? cuenta, {int oficial = -1}) {
    if (h.lee.containsKey(p.id)) return;
    final k = _lee(h, p, cuenta, oficial: oficial), l = h.lectura(k);
    h.lee[p.id] = k;
    h.de[p.id] = cuenta?.id ?? -1;
    if (l.recuerdo.isNotEmpty) recuerda(p, h.recuerdo(k), apoyo: l.apoyo, animo: l.animo);
    if (l.fe case final f?) p.palabra.oye(Creencia(f, 1), .15);
    p.miedo = min(100, p.miedo + l.asusta);
    if (pensando) _empuja(p, h.recuerdo(k), l.empuja.$1, l.empuja.$2, l.empuja.$3);
  }

  /// Dos personas hablan: lo que sabe una y no la otra, se cuenta.
  void _cotillea(Persona a, Persona b) {
    final prob = (ley(Ley.reunion) == 1 ? .16 : .42) * (ley(Ley.informantes) == 1 ? .6 : 1) * (a.con(b.id) < -20 ? .4 : 1);
    for (final h in hechos) {
      final sa = h.lee.containsKey(a.id), sb = h.lee.containsKey(b.id);
      if (sa == sb || !_pasa(prob)) continue;
      _entera(h, sa ? b : a, sa ? a : b);
    }
  }

  /// En casa, antes de dormir, se habla de todo. Ahí no hay prohibición que valga.
  void _enCasa() {
    for (final p in adultos.toList()) {
      final q = persona(p.pareja);
      if (q == null || p.id > q.id) continue;
      for (final h in hechos) {
        final sp = h.lee.containsKey(p.id), sq = h.lee.containsKey(q.id);
        if (sp != sq) _entera(h, sp ? q : p, sp ? p : q);
      }
    }
  }

  /// Lo que podrías defender en voz alta: las lecturas que vienen a cuento y no te dejan mal.
  List<int> versiones(Hecho h) {
    final l = [for (final (k, x) in h.suceso.lecturas.indexed) if (x.apoyo > 0 && (x.ocurre.isEmpty || h.marcas.contains(x.ocurre))) k];
    return l.isEmpty ? [tuVersion(h)] : l;
  }

  /// Más gente lo ha entendido en tu contra que a tu favor.
  bool vaMal(Hecho h) {
    var n = 0;
    for (final p in adultos) {
      if (h.lee[p.id] case final k?) n += h.lectura(k).apoyo.sign.toInt();
    }
    return n < -3;
  }

  /// La lectura que más te conviene.
  int tuVersion(Hecho h) {
    var r = 0;
    for (final (k, l) in h.suceso.lecturas.indexed) {
      if (l.ocurre.isNotEmpty && !h.marcas.contains(l.ocurre)) continue;
      double vale(Lectura l) => l.apoyo + (l.fe ?? .5) * 4;
      if (vale(l) > vale(h.suceso.lecturas[r]) || h.suceso.lecturas[r].ocurre.isNotEmpty && !h.marcas.contains(h.suceso.lecturas[r].ocurre)) r = k;
    }
    return r;
  }

  /// Al mediodía, si la ley lo manda, se cuenta en la plaza.
  void _pregona() {
    final como = ley(Ley.pregon);
    if (como == 0 || !pensando) return;
    for (final h in hechos) {
      if (h.dia < dia - 1 || h.marcas.contains('dicho')) continue;
      h.marcas.add('dicho');
      final mia = tuVersion(h);
      for (final p in adultos.toList()) {
        final ya = h.lee[p.id];
        if (como == 1) {
          p.palabra.oye(Creencia(1, 1), .05);
        } else if (ya != null && ya < h.suceso.lecturas.length && ya != mia) {
          // Lo vio con sus ojos, o se lo contó alguien de fiar, y ahora le dicen otra cosa.
          p.palabra.oye(Creencia(0, 1), .14);
        }
        _entera(h, p, null, oficial: como == 2 ? mia : -1);
      }
    }
  }

  // ---------------------------------------------------------------- Lo que se dice

  /// Cuántas personas lo saben, y cuántas se han quedado con cada lectura. La última es «ni fu ni fa».
  List<int> reparto(Hecho h) {
    final n = List.filled(h.suceso.lecturas.length + 1, 0);
    for (final p in adultos) {
      if (h.lee[p.id] case final k?) n[k]++;
    }
    return n;
  }

  /// Quien más ha hecho por que se crea una lectura: a cuánta gente se la ha pegado.
  Persona? quienLoMueve(Hecho h, int k) {
    final n = <int, int>{};
    for (final e in h.de.entries) {
      if (e.value >= 0 && h.lee[e.key] == k && h.lee[e.value] == k) n.update(e.value, (x) => x + 1, ifAbsent: () => 1);
    }
    if (n.isEmpty) return null;
    final m = n.entries.reduce((a, b) => b.value > a.value ? b : a);
    return m.value < 2 ? null : persona(m.key);
  }

  bool puedeExplicar(Hecho h) => !h.explicado && enPie && !ataque && !guerra && hora >= 8 && hora < 22 && dia >= (marcas['explica'] ?? 0);

  /// Te cree si lo que dices le encaja, se fía de ti y no lo tenía ya muy claro.
  bool _convence1(Hecho h, Persona p, int k, [double cerca = 0]) {
    final l = h.lectura(k), ya = h.lee[p.id], antes = ya == null ? _otraVez : h.lectura(ya);
    final gana = encaja(h, l, p) + .55 * p.palabra.media + p.carino / 130 + cerca - (ya == null ? 0 : max(_otraVez.base, encaja(h, antes, p)));
    if (gana <= .1 || encaja(h, l, p) < -5) return false;
    if (ya != null && antes.recuerdo.isNotEmpty) p.recuerdos.removeWhere((r) => r.texto == h.recuerdo(ya));
    h.lee[p.id] = k;
    h.de[p.id] = -1;
    if (l.recuerdo.isNotEmpty) recuerda(p, h.recuerdo(k), apoyo: l.apoyo * .8, animo: l.animo);
    _globo(p, 'bien', 3);
    return true;
  }

  /// Sales a dar tu versión. Convences a quien se fía de ti; quien no, te lo apunta.
  (int, int) explica(Hecho h, int k) {
    if (!puedeExplicar(h)) return (0, 0);
    h.explicado = true;
    marcas['explica'] = dia + 1;
    yo.ocupado = paso + pasosPorHora;
    var si = 0, no = 0;
    for (final p in adultos.toList()) {
      final ya = h.lee[p.id];
      if (p.preso > 0 || ya == k || h.q == p.nombre || h.o == p.nombre) continue;
      if (_convence1(h, p, k)) {
        si++;
      } else {
        if (ya == null) _entera(h, p, null);
        if (p.carino < 20) _carino(p, -2);
        if (ya != null && h.lectura(ya).apoyo < 0) {
          _globo(p, 'mal', 3);
          no++;
        }
      }
    }
    cuenta(si == 0 ? 'Das tu versión en la plaza. Nadie cambia de idea.' : 'Das tu versión en la plaza. ${si == 1 ? 'Una persona te cree' : '$si personas te creen'}${no == 0 ? '' : ' y $no se ${no == 1 ? 'va' : 'van'} moviendo la cabeza'}.');
    return (si, no);
  }

  /// El hecho que más le mueve por dentro a alguien, si lo hay.
  Hecho? leRonda(Persona p) {
    Hecho? r;
    var n = 3.0;
    for (final h in hechos) {
      final k = h.lee[p.id];
      if (k == null || dia - h.dia > 6) continue;
      final x = h.lectura(k).apoyo.abs() + h.lectura(k).asusta / 3;
      if (x > n) {
        n = x;
        r = h;
      }
    }
    return r;
  }
}
