/// El motor de Empalizada: una aldea en invierno, rodeada de muertos que andan, y quien la gobierna.
/// Dart puro, sin pantallas. Todo sale de una semilla: la misma semilla y las mismas decisiones dan la misma historia.
///
/// La regla de oro: nadie siente nada sin motivo. El ánimo y el apoyo se calculan sumando `razones`,
/// y la pantalla enseña esas mismas razones. Los recuerdos son razones que se van apagando.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'aldea_datos.dart';

export 'aldea_datos.dart';

part 'aldea_afan.dart';
part 'aldea_ajena.dart';
part 'aldea_animales.dart';
part 'aldea_apuros.dart';
part 'aldea_anos.dart';
part 'aldea_aprende.dart';
part 'aldea_caso.dart';
part 'aldea_charla.dart';
part 'aldea_cicatrices.dart';
part 'aldea_cola.dart';
part 'aldea_cronica.dart';
part 'aldea_evolucion.dart';
part 'aldea_fundacion.dart';
part 'aldea_hechos.dart';
part 'aldea_jornada.dart';
part 'aldea_mente.dart';
part 'aldea_mundo.dart';
part 'aldea_poder.dart';
part 'aldea_rollo.dart';
part 'aldea_salida.dart';
part 'aldea_sueltos.dart';
part 'aldea_terreno.dart';
part 'aldea_trama.dart';
part 'aldea_trato.dart';
part 'aldea_cerebro.dart';
part 'aldea_conciencia.dart';
part 'aldea_hordas.dart';
part 'aldea_ventajas.dart';
part 'aldea_vida.dart';
part 'aldea_visita.dart';

/// Un paso son diez minutos.
const pasosPorHora = 6, pasosPorDia = 24 * pasosPorHora;

/// El mapa y el muro, en casillas.
const lado = 56, centro = Punto(28, 28), orilla = Punto(13, 45), ruinas = Punto(47, 9), plaza = Punto(28, 32.5), cantera = Punto(15.9, 8.4), despensa = Punto(32, 27.9);

/// El invierno dura cuarenta días. Llegar a la primavera es ganar; luego se sigue lo que se quiera.
const finInvierno = 40, cadaEleccion = 12, diasPlan = 7;

class Punto {
  const Punto(this.x, this.y);
  final double x, y;
  double a(Punto p) => sqrt((x - p.x) * (x - p.x) + (y - p.y) * (y - p.y));
  Punto mas(double dx, double dy) => Punto(x + dx, y + dy);
  Punto hacia(Punto p, double n) {
    final d = a(p);
    return d <= n ? p : Punto(x + (p.x - x) / d * n, y + (p.y - y) / d * n);
  }
}

/// Azar que se puede guardar a media partida.
class Azar implements Random {
  Azar(int semilla) : estado = (semilla * 2654435761 + 1013904223) & 0xFFFFFFFF | 1;
  int estado;
  int _mas() {
    var x = estado;
    x ^= x << 13 & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= x << 5 & 0xFFFFFFFF;
    return estado = x & 0xFFFFFFFF;
  }

  @override
  int nextInt(int max) => _mas() % max;
  @override
  double nextDouble() => _mas() / 0x100000000;
  @override
  bool nextBool() => _mas() & 64 == 0;
}

/// Con cuatro decimales sobra para guardar.
double _corta(double x) => (x * 1e4).roundToDouble() / 1e4;

/// Lo que alguien no olvida. `apoyo` y `animo` son su peso el primer día.
class Recuerdo {
  Recuerdo(this.dia, this.texto, {this.apoyo = 0, this.animo = 0, this.con = -1});
  final int dia, con;
  final String texto;
  final double apoyo, animo;

  /// Cuántas veces ha pasado, y el último día que se acordó.
  int veces = 1;
  late int visto = dia;

  /// Se apaga a la mitad cada nueve días. A quien no olvida, cada treinta. Lo que se repite dura más, y acordarse lo refresca.
  double queda(int hoy, bool rencor) => pow(.5, (hoy - dia - (visto - dia) * .4) / ((rencor ? 30 : 9) * min(1.6, .85 + .15 * veces))).toDouble();
  List<Object> aJson() => [dia, texto, _corta(apoyo), _corta(animo), con, if (veces > 1 || visto > dia) ...[veces, visto - dia]];
  static Recuerdo de(List<dynamic> j) {
    final r = Recuerdo(j[0] as int, j[1] as String, apoyo: (j[2] as num).toDouble(), animo: (j[3] as num).toDouble(), con: j[4] as int);
    if (j.length > 5) {
      r
        ..veces = j[5] as int
        ..visto = r.dia + (j[6] as int);
    }
    return r;
  }
}

enum Hace { duerme, trabaja, entrega, fuego, casa, escuela, protesta, encierro, pelea, huye, cama, busca, charla, pasea, duelo, boda, corrillo, afan, pica, ronda, cuida, rescate, almuerzo }

class Persona {
  Persona(this.id, this.nombre, this.edad, this.sitio);
  final int id;
  final String nombre;
  double edad;
  Punto sitio;
  Oficio? oficio, prefiere;
  List<Rasgo> rasgos = [];

  /// Lo que valora, de 0 a 1.
  double libertad = .5, igualdad = .5, orden = .5, carisma = .5;
  double salud = 100, hambre = 0, animo = 55, apoyo = 55, miedo = 10;

  /// Días que le quedan de enfermedad, pasos desde la mordedura (-1 si no), días de encierro y hasta cuándo no se contagia.
  double enfermedad = 0;
  int mordida = -1, preso = 0, inmune = 0;
  int pareja = -1;
  List<int> padres = [];
  final Map<int, double> trato = {};
  final Map<Oficio, double> mana = {};
  List<Recuerdo> recuerdos = [];

  /// Con quienes se levantan contra ti.
  bool rebelde = false;

  /// En qué parcela vive y qué cama es la suya. Sin casa, -1.
  int hogar = -1, plaza = -1;

  /// El oficio se lo has dado tú: nadie se lo cambia.
  bool fijo = false;

  /// Lo que lleva encima hasta dejarlo en el almacén.
  String lleva = '';
  double carga = 0;

  /// Con quién está, y hasta qué día no trabaja en protesta.
  Bando? bando;
  int huelga = 0;

  /// Lo que siente por ti, de -100 a 100, y si cree que cumples lo que dices.
  double carino = 0;
  Creencia palabra = Creencia(.6);

  /// Lo que ha comprobado de cada manera de trabajar, y la que usa hoy.
  Map<int, Creencia> maneras = {};
  int manera = -1, truco = -1;

  /// Lo que ya no pesa pero no se olvida: (día, qué).
  List<(int, String)> vida = [];

  /// De qué habéis hablado, y desde qué día se puede repetir.
  Map<String, int> charlado = {};

  /// Cuánto se ha torcido con quien manda (de 0 a 3) y desde cuándo; hasta qué día se le vigila; desde cuándo admite otro regalo; si sabes qué le gusta.
  int fase = 0, desde = 0, vigilado = -1, regalo = 0;
  bool sabes = false;

  /// Cómo era al llegar (o al nacer aquí), lo de hoy que aún no se ha asentado, y qué ha pesado más en cada cosa.
  List<double> origen = [.5, .5, .5];
  final List<double> poso = [0, 0, 0];
  final List<String> porque = ['', '', ''];

  /// Hacia dónde se le está torciendo el carácter, y las veces que ha cambiado: (día, antes, ahora, por qué).
  final Map<Rasgo, (double, String)> nervio = {};
  List<(int, Rasgo, Rasgo, String)> giros = [];

  /// Lo que le dejó huella para siempre, tres como mucho, y lo que todavía está abierto.
  List<Cicatriz> marcas = [];
  Cicatriz? herida;

  /// Lo que se ha propuesto, hasta cuándo descansa después, cuándo cambió por última vez y qué día nació aquí (-1, vino de fuera).
  Proposito? afan;
  int descansa = 0, giro = -99, nacida = -1;
  bool get deAqui => nacida >= 0;

  /// Cuánto siente que le obligas (de 0 a 100), desde qué día lo sabe (-1, no lo sabe) y hasta qué día aceptó lo que le pediste.
  double yugo = 0;
  int sabe_ = -1, acepta = 0;

  /// Lo que va concluyendo, y lo que ya tiene claro.
  final Map<Cree, double> ideas = {};
  final Set<Cree> firmes = {};

  /// Lo que piensa y lo que ha aprendido. Se crea la primera vez que hace falta.
  Seso? seso;

  // Lo de este momento. De esto solo se guarda en qué andaba: si volvía a casa, su tramo de muro y su árbol.
  /// Hasta qué paso te anda buscando, y de quién está aprendiendo.
  int busca = 0, maestro = -1, junto = -1;

  /// Hasta qué paso está volviendo a casa desde el bosque, y qué tramo del muro está levantando.
  int regresa = 0, pieza = -1;
  Hace hace = Hace.duerme;
  Punto? destino;
  int arbol = -1, faena = 0;

  /// Desde qué paso hace lo que hace.
  int cambio = 0;
  bool get techo => hogar >= 0;
  String globo = '';
  int globoHasta = 0;

  bool get menor => edad < 14;
  bool get mayor => edad >= 66;
  bool es(Rasgo r) => rasgos.contains(r);
  bool get enferma => enfermedad > 0;
  double con(int otro) => trato[otro] ?? 0;
  double sabe(Oficio o) => mana[o] ?? .6;

  Map<String, dynamic> aJson() => {
        'id': id, 'n': nombre, 'e': edad, 'x': sitio.x, 'y': sitio.y, 'o': oficio?.name, 'p': prefiere?.name, 'r': [for (final r in rasgos) r.name],
        'v': [libertad, igualdad, orden, carisma, salud, hambre, animo, apoyo, miedo, enfermedad], 'i': [mordida, preso, inmune, pareja], 'pa': padres,
        't': {for (final e in trato.entries) '${e.key}': e.value.roundToDouble()}, 'm': {for (final e in mana.entries) e.key.name: _corta(e.value)}, 're': [for (final r in recuerdos) r.aJson()], 'rb': rebelde, 'bd': bando?.name, 'hg': huelga, 'ho': [hogar, plaza], 'fj': fijo, 'll': lleva, 'cg': carga, 'hc': [hace.name, cambio, faena], //
        'tu': [(carino * 10).round() / 10, ...palabra.aJson(), manera, truco, fase, desde, vigilado, regalo, sabes ? 1 : 0], 'mn': {for (final e in maneras.entries) '${e.key}': e.value.aJson()}, 'vi': [for (final (d, t) in vida) [d, t]], 'ch': charlado, //
        if (yugo > 0 || acepta > 0 || ideas.isNotEmpty) 'co': [yugo.round(), sabe_, acepta, [for (final e in ideas.entries) ...[e.key.index, (e.value * 100).round()]], [for (final c in firmes) c.index]],
        if (marcas.isNotEmpty || herida != null) 'cz': [herida?.aJson(), for (final c in marcas) c.aJson()],
        if (regresa > 0 || pieza >= 0 || arbol >= 0) 'mo': [regresa, pieza, arbol],
        'ce': seso?.aJson(), 'me': [[for (final x in [...origen, ...poso]) (x * 1000).round()], porque, {for (final e in nervio.entries) e.key.name: [(e.value.$1 * 100).round(), e.value.$2]}, [for (final (d, a, b, t) in giros) [d, a.name, b.name, t]], afan?.aJson(), descansa, giro, nacida],
      };
  static Persona de(Map<String, dynamic> j) {
    final p = Persona(j['id'] as int, j['n'] as String, (j['e'] as num).toDouble(), Punto((j['x'] as num).toDouble(), (j['y'] as num).toDouble())), v = [for (final x in j['v'] as List) (x as num).toDouble()], i = (j['i'] as List).cast<int>();
    p
      ..oficio = Oficio.values.asNameMap()[j['o']]
      ..prefiere = Oficio.values.asNameMap()[j['p']]
      ..rasgos = [for (final r in j['r'] as List) Rasgo.values.byName(r as String)]
      ..libertad = v[0]
      ..igualdad = v[1]
      ..orden = v[2]
      ..carisma = v[3]
      ..salud = v[4]
      ..hambre = v[5]
      ..animo = v[6]
      ..apoyo = v[7]
      ..miedo = v[8]
      ..enfermedad = v[9]
      ..mordida = i[0]
      ..preso = i[1]
      ..inmune = i[2]
      ..pareja = i[3]
      ..padres = (j['pa'] as List).cast<int>()
      ..recuerdos = [for (final r in j['re'] as List) Recuerdo.de(r as List)]
      ..rebelde = j['rb'] as bool
      ..bando = Bando.values.asNameMap()[j['bd']]
      ..huelga = j['hg'] as int? ?? 0
      ..fijo = j['fj'] as bool? ?? false
      ..lleva = j['ll'] as String? ?? ''
      ..carga = (j['cg'] as num? ?? 0).toDouble();
    if (j['cz'] case [final h, ...final l]) {
      p
        ..herida = h == null ? null : Cicatriz.de(h as List)
        ..marcas = [for (final c in l) ?Cicatriz.de(c as List)];
    }
    if (j['ho'] case [final int h, final int c]) {
      p
        ..hogar = h
        ..plaza = c;
    }
    if (j['hc'] case [final String h, final int c, final int f]) {
      p
        ..hace = Hace.values.asNameMap()[h] ?? Hace.duerme
        ..cambio = c
        ..faena = f;
    }
    if (j['tu'] case final List<dynamic> t) {
      p
        ..carino = (t[0] as num).toDouble()
        ..palabra = Creencia((t[1] as num).toDouble(), t[2] as int)
        ..manera = t[3] as int
        ..truco = t[4] as int
        ..fase = t[5] as int
        ..desde = t[6] as int
        ..vigilado = t[7] as int
        ..regalo = t[8] as int
        ..sabes = t[9] == 1
        ..maneras = {for (final e in (j['mn'] as Map).entries) int.parse(e.key as String): Creencia.de(e.value as List)}
        ..vida = [for (final x in (j['vi'] as List).cast<List<dynamic>>()) (x[0] as int, x[1] as String)]
        ..charlado = (j['ch'] as Map).cast<String, int>();
    }
    if (j['mo'] case [final int r, final int m, final int t]) {
      p
        ..regresa = r
        ..pieza = m
        ..arbol = t;
    }
    p.seso = Seso.de(j['ce']);
    if (j['co'] case final List<dynamic> c) {
      final l = (c[3] as List).cast<int>();
      p
        ..yugo = (c[0] as num).toDouble()
        ..sabe_ = c[1] as int
        ..acepta = c[2] as int
        ..ideas.addAll({for (var k = 0; k < l.length; k += 2) Cree.values[l[k]]: l[k + 1] / 100})
        ..firmes.addAll([for (final k in c[4] as List) Cree.values[k as int]]);
    }
    if (j['me'] case final List<dynamic> m) {
      final x = [for (final n in m[0] as List) (n as num) / 1000];
      p
        ..origen = x.sublist(0, 3)
        ..poso.setAll(0, x.sublist(3))
        ..porque.setAll(0, (m[1] as List).cast<String>())
        ..nervio.addAll({for (final e in (m[2] as Map).entries) Rasgo.values.byName(e.key as String): (((e.value as List)[0] as int) / 100, e.value[1] as String)})
        ..giros = [for (final g in (m[3] as List).cast<List<dynamic>>()) (g[0] as int, Rasgo.values.byName(g[1] as String), Rasgo.values.byName(g[2] as String), g[3] as String)]
        ..afan = Proposito.de(m[4])
        ..descansa = m[5] as int
        ..giro = m[6] as int
        ..nacida = m[7] as int;
    } else {
      // Antes de la versión 7 nadie cambiaba: se empieza a contar desde aquí.
      p.origen = [p.libertad, p.igualdad, p.orden];
    }
    (j['t'] as Map).forEach((k, x) => p.trato[int.parse(k as String)] = (x as num).toDouble());
    (j['m'] as Map).forEach((k, x) => p.mana[Oficio.values.byName(k as String)] = (x as num).toDouble());
    return p;
  }
}

class Zombi {
  Zombi(this.id, this.sitio, [this.vida = 3, this.tipo = Muerto.normal]);
  final int id;
  final Muerto tipo;
  Punto sitio;
  double vida;

  /// Hasta qué paso corre porque ha oído un grito, y si ya se ha levantado una vez.
  int prisa = 0;
  bool vuelto = false;
}

/// Un trozo de muro. Entero vale 1. Nivel 1, empalizada; 2, doble y con pasarela; 3, de piedra.
class Tramo {
  Tramo(this.sitio, [this.vida = 1, this.nivel = 1]);
  final Punto sitio;
  double vida;
  int nivel;
  bool get roto => vida <= 0;
}

/// Un edificio en su parcela. Nivel 0, todavía en obras. Al crecer se sigue usando con el andamio puesto.
class Casa {
  Casa(this.que, this.parcela, [this.falta = 0, int? nivel])
      : nivel = nivel ?? (falta > 0 ? 0 : 1),
        total = falta;
  Edificio que;
  final int parcela;
  int nivel;

  /// Trabajo que le queda a la obra, y cuánto era al empezar.
  double falta, total;

  /// Cuánto material se ha llevado ya hasta la obra, de 0 a 1. Sin material no se avanza: hay que ir a por él.
  double acopio = 0;
  int get viajes => que == Edificio.hoguera ? 2 : (total / 6).round().clamp(2, 8);

  /// Hasta dónde se puede llegar con lo que hay al pie de la obra. Limpiar el solar no gasta nada.
  double get tope => acopio >= 1 ? 1 : limpiar + (.94 - limpiar) * acopio;

  /// Lo que queda amontonado al lado, de 0 a 1.
  double get monton => !enObra ? 0 : (acopio - ((avance - limpiar) / (.94 - limpiar)).clamp(0, 1)).clamp(0, 1);
  static const limpiar = .1;

  /// En qué se está convirtiendo, si cambia de clase.
  Edificio? futuro;
  bool get hecha => nivel > 0;
  bool get enObra => falta > 0;
  double get avance => total <= 0 ? 1 : (1 - falta / total).clamp(0, 1);
  int get camas => !hecha || que.camas.isEmpty ? 0 : que.camas[nivel - 1];
  Punto get sitio => parcelas[parcela];
  String get nombre => que.nombreEn(max(1, nivel));
}

/// Dónde se puede construir, de dentro a fuera. Las últimas, solo con el muro ensanchado.
const parcelas = [
  Punto(28, 27), Punto(32, 26), Punto(24, 26), Punto(24, 31), Punto(32, 31), Punto(28, 22), Punto(20, 28), Punto(36, 28), Punto(20, 23), Punto(36, 23), //
  Punto(24, 21), Punto(32, 21), Punto(20, 33), Punto(36, 33), Punto(24, 35.5), Punto(32, 35.5), Punto(20, 19.5), Punto(36, 19.5), Punto(28, 19), Punto(20, 36.8), Punto(36, 36.8), //
  Punto(16.6, 24), Punto(39.4, 24), Punto(16.6, 32), Punto(39.4, 32), Punto(24, 16.6), Punto(32, 16.6), Punto(16.6, 20), Punto(39.4, 20), Punto(24, 39.4), Punto(32, 39.4), Punto(16.6, 36), Punto(39.4, 36), Punto(20, 16.4), Punto(36, 16.4),
];
const parcelasDentro = 21;

/// Una decisión que espera a quien gobierna. Con la partida parada hasta que contesta.
class Asunto {
  Asunto(this.tipo, this.titulo, this.texto, this.opciones, {this.quien = -1, this.otro = -1, this.dato = 0});
  final String tipo, titulo, texto;

  /// Lo que se puede hacer y lo que se sabe que pasará.
  final List<(String, String)> opciones;
  final int quien, otro, dato;
  Map<String, dynamic> aJson() => {'t': tipo, 'ti': titulo, 'x': texto, 'o': [for (final (a, b) in opciones) [a, b]], 'q': quien, 'w': otro, 'd': dato};
  static Asunto de(Map<String, dynamic> j) => Asunto(j['t'] as String, j['ti'] as String, j['x'] as String, [for (final o in j['o'] as List) ((o as List)[0] as String, o[1] as String)], quien: j['q'] as int, otro: j['w'] as int, dato: j['d'] as int);
}

class Aldea {
  /// Con `fundada`, la aldea ya está en pie y con todo el mundo dentro: sirve para pruebas y medidas.
  Aldea({required this.semilla, this.gobierno = Gobierno.democracia, this.invierno = Invierno.duro, bool fundada = false}) : terreno = Terreno(semilla, Terreno.giroDe(semilla)), z = Azar(semilla) {
    _funda(fundada);
  }
  Aldea._(this.semilla, this.gobierno, this.invierno, int giro, int estado) : terreno = Terreno(semilla, giro), z = (Azar(1)..estado = estado);

  final Azar z;

  /// De aquí salen el bosque, el terreno y los gustos de cada aldea.
  final int semilla;

  /// El valle de esta partida.
  final Terreno terreno;

  /// Lo que manda quien gobierna: cuánto esfuerzo se lleva cada sector y cuánta leña no se toca.
  Map<Sector, int> esfuerzo = {for (final s in Sector.values) s: 2};

  /// Lo que has dicho que va antes: de 0 a 2 sectores, el primero manda más.
  List<Sector> prioridades = [];

  /// Las obras, por orden: la primera es la que se hace. Y en cuál se trabaja ahora, y con cuántas manos. Ver `aldea_cola.dart`.
  List<Turno> cola = [];
  int tajo = Turno.libre, brio = 1;

  /// En qué parte del bosque has dicho que se tale.
  Punto? tala;

  /// Quienes todavía andan por el bosque.
  List<Perdidos> perdidos = [];

  /// Las ventajas que tenéis y las tres que se ofrecen ahora. Vacía, no hay nada que elegir.
  List<Ventaja> ventajas = [], oferta = [];

  /// Qué sale del bosque en esta partida, y lo que viene esta noche: se sabe desde el mediodía.
  Plaga plaga = Plaga.muertos;
  List<(Muerto, int)> prevista = [];

  /// Dónde has plantado la bandera, y la segunda si la hay. La brea que arde: dónde, y en qué paso se apaga.
  Punto? bandera, bandera2;
  List<(Punto, int)> fuegos = [];

  /// Lo que acaba de pasar en la pelea, para dibujarlo: dónde, qué y en qué paso. No se guarda.
  final List<(Punto, String, int)> sucesos = [];

  /// La historia de esta partida, por qué capítulo va, lo que has ido decidiendo y lo que se contará.
  Trama trama = Trama.radio;
  int capitulo = 0;
  Map<String, int> pistas = {};
  List<String> diario = [];
  int reserva = 1;

  /// Medio lado del muro. Crece una vez, si la aldea no cabe. `ensanche` es el trabajo que le queda a esa obra.
  int radio = 11;
  double ensanche = 0;

  /// Los árboles caídos y qué día cayeron, los golpes que lleva cada uno, y los que caen ahora mismo.
  Map<int, int> talados = {};
  final Map<int, double> hachazos = {};
  final List<(int, int)> caidas = [];

  /// Por dónde se puede andar, y lo que falta hasta cada sitio. Se calcula solo cuando cambia algo.
  List<int> suelo = const [];
  final Map<int, List<int>> _campos = {};
  int _firmaSuelo = -1, _huecos = 0;

  /// Por dónde pisa la gente, a media casilla. De ahí salen los caminos.
  /// Quién abrió la puerta, mientras no se sepa. Nada, si no hay nada que averiguar.
  Caso? caso;
  List<int> pisadas = List.filled(lado * lado * 4, 0);

  /// Comida, madera y gente al acabar cada día.
  List<(int, int, int)> historia = [];

  /// Lo que se apunta para la película del invierno.
  late Rollo rollo = Rollo(horas);
  Gobierno gobierno;
  final Invierno invierno;
  List<Faccion> facciones = [];
  Plan? plan;
  List<Lugar> lugares = [];
  List<Vecina> vecinas = [];
  List<Expedicion> expediciones = [];

  /// Qué máquina hay en cada puesto.
  Map<int, Maquina> maquinas = {};

  /// Disparos de máquina, para dibujarlos. No se guardan.
  final List<(Punto, Punto, Maquina, int)> tiros = [];

  /// Lo que apuntan de más los encargados, y lo que se suele producir al día.
  Map<String, double> mentira = {}, media = {};

  /// Cuando se vive bien, se pide más: resta apoyo y ánimo.
  double exigencia = 0;

  /// Tu figura, lo que has prometido y los animales.
  Yo yo = Yo();
  List<Promesa> promesas = [];
  List<Bicho> bichos = [];

  /// Si te has ido, quién manda en casa. Y si ya has llegado, el sitio donde estás.
  Ausencia? ausencia;
  Visita? visita;

  /// Sin esto nadie aprende. Solo para medir cuánto importa.
  bool aprendiendo = true;

  /// Sin esto nadie cambia de carácter, ni se propone nada, ni hace suya una costumbre. También es solo para medir.
  bool pensando = true;

  /// Sin esto, en los ratos libres todo el mundo va al fuego. Para medir.
  bool cerebros = true;

  /// Sin esto nadie se da cuenta de que le obligan, ni saca conclusiones. Para medir.
  bool conciencia = true;

  /// Lo que se comenta estos días.
  List<Hecho> hechos = [];

  /// Cuánto se ha hecho costumbre cada ley, de 0 a 100.
  Map<Ley, double> arraigos = {};

  /// El día antes de cada invierno, qué clase de pueblo sois, lo que se contará de estos años y cuántas veces ha salido bien cada propósito.
  List<int> inicios = [0];
  Epoca epoca = Epoca.refugio;
  List<(int, String)> anales = [];
  Map<String, int> logros = {};

  /// Lo dejaste porque quisiste.
  bool retirada = false;

  /// Por qué se acabó. Mientras se juega, `primavera`.
  Causa causa = Causa.primavera;

  /// Lo que vale hoy una charla: hablar a diario con alguien cansa.
  double _caso = 1;

  /// Quién se sienta al lado de quién esta noche.
  List<int> corro = [];

  /// Pasos desde las ocho de la mañana del primer día.
  int paso = 0;
  List<Persona> gente = [];
  List<Zombi> zombis = [];
  List<Tramo> muro = [];
  List<Casa> casas = [];
  List<Punto> tumbas = [];
  Map<Ley, int> leyes = {for (final l in Ley.values) l: l.alEmpezar};
  Set<Invento> inventos = {};
  Rama mira = Rama.comida;
  Map<Arma, int> armas = {Arma.palo: 99};

  double comida = 62, madera = 46, piedra = 0, hierro = 4, medicina = 6, saber = 0;

  /// Cuánta caza queda en el bosque, de 0 a 1.
  double caza = 1;
  List<Asunto> asuntos = [];

  /// Lo que espera mientras la aldea sigue: asuntos con plazo y apuros en el mapa. Solo se usa con `alPaso`.
  List<Pendiente> pendientes = [];
  bool alPaso = false;
  String ultimoApuro = '';

  /// Lo que ha pasado, lo último al final: (día, qué, si es importante).
  List<(int, String, bool)> cronica = [];

  /// Cuánto queda para que la guardia gane o pierda. Solo en guerra civil.
  bool guerra = false;
  String? final_;
  bool primavera = false;

  /// Días en que toca o no se puede volver a algo.
  final Map<String, int> marcas = {};
  int muertos = 0, bajas = 0, _ids = 0;

  /// Lo que se come y se quema al día, y lo que ha entrado hoy y ayer. Para que la pantalla dé cuentas claras.
  Map<String, double> hoy = {}, ayer = {};

  int get dia => (paso + 8 * pasosPorHora) ~/ pasosPorDia + 1;
  double get hora => (paso + 8 * pasosPorHora) % pasosPorDia / pasosPorHora;
  bool get noche => hora < 6 || hora >= 20;
  /// Han entrado: entonces defiende casi todo el mundo.
  bool get _dentro => zombis.any((x) => dentro(x.sitio));
  bool get ataque => zombis.any((x) => x.sitio.a(centro) < 19);
  int ley(Ley l) => leyes[l]!;
  Opcion opcion(Ley l) => l.opciones[ley(l)];
  bool sabe(Invento i) => inventos.contains(i);
  Persona? persona(int id) => gente.where((p) => p.id == id).firstOrNull;
  /// También quienes están de expedición o andan perdidos.
  Iterable<Persona> get todos => [...gente, for (final e in expediciones) ...e.gente, for (final g in perdidos) ...g.gente];
  Iterable<Persona> get adultos => gente.where((p) => !p.menor);
  int cuantos(Oficio o) => gente.where((p) => p.oficio == o).length;
  bool hay(Edificio e) => casas.any((c) => c.que == e && c.hecha);
  int hechas(Edificio e) => casas.where((c) => c.que == e && c.hecha).length;
  int get techo => casas.fold(0, (n, c) => n + camasDe(c));
  double get gastoComida => gente.fold(0.0, (n, p) => n + (p.menor ? .6 : 1)) * (aconseja(Bando.iguales) ? .92 : 1) * (tiene(Ventaja.olla) ? .8 : 1);
  double get gastoMadera => gente.length * .3 * frio * (sabe(Invento.estufas) ? .5 : 1) * (ventisca ? 1.6 : 1) * (tiene(Ventaja.mantas) ? .6 : 1) * (tiene(Ventaja.hielo) ? 1.25 : 1);

  /// Lo que te dicen que hay. Con comunismo puede no ser verdad.
  double get comidaVista => comida + (mentira['comida'] ?? 0);
  double get maderaVista => madera + (mentira['madera'] ?? 0);
  bool get ventisca => dia >= (marcas['ventisca'] ?? 999) && dia <= (marcas['ventisca_fin'] ?? 0);

  /// Leyes que existen con este gobierno, y las que el gobierno no deja tocar.
  /// Las noticias y el saber se vuelven asunto de gobierno cuando ya hay de qué hablar y qué enseñar.
  bool rige(Ley l) => switch (l) {
        Ley.pregon => pensando && (marcas['hechos'] ?? 0) > 0 && (ciclo > 1 || dia > 6),
        Ley.ensenanza => pensando && (ciclo > 1 || dia > 13),
        _ => !l.soloDictadura || gobierno != Gobierno.democracia,
      };
  bool fija(Ley l) => gobierno == Gobierno.comunismo && l == Ley.bienes;

  /// La gente no dice lo que piensa.
  bool get callan => gobierno != Gobierno.democracia && ley(Ley.informantes) == 0;

  /// Aprieta hasta la mitad del invierno y luego afloja.
  double get frio => verde ? .3 : (.8 + .7 * sin(pi * diaInv / finInvierno)) * (.75 + .25 * fuerza) * (prueba == Prueba.hielo ? 1.5 : 1);

  /// El apoyo que ve quien gobierna. En dictadura, sin informantes, el miedo se hace pasar por cariño.
  double apoyoDe(Persona p) => callan ? min(100, p.apoyo + p.miedo * (gobierno == Gobierno.dictadura ? .55 : .35)) : p.apoyo;
  double _media(double Function(Persona) f) => adultos.isEmpty ? 0 : adultos.fold(0.0, (n, p) => n + f(p)) / adultos.length;
  double get apoyo => _media(apoyoDe);
  double get apoyoReal => _media((p) => p.apoyo);
  double get animo => gente.isEmpty ? 0 : gente.fold(0.0, (n, p) => n + p.animo) / gente.length;

  bool _pasa(double p) => z.nextDouble() < p;
  T _uno<T>(List<T> l) => l[z.nextInt(l.length)];
  Punto _cerca(Punto p, double r) => Punto(p.x + (z.nextDouble() - .5) * 2 * r, p.y + (z.nextDouble() - .5) * 2 * r);
  void cuenta(String t, {bool gordo = false}) {
    cronica.add((dia, t, gordo));
    if (cronica.length > 400) cronica.removeAt(0);
  }

  void _entra(String k, double n) {
    if (plan?.que == k) plan!.hecho += n;
    _suma(k, n);
  }

  void _suma(String k, double n) => hoy.update(k, (x) => x + n, ifAbsent: () => n);
  bool _toca(String k, int cada) {
    if (dia < (marcas[k] ?? 0)) return false;
    marcas[k] = dia + cada;
    return true;
  }

  // ---------------------------------------------------------------- Fundación

  void _funda(bool fundada) {
    final dado = semilla * 2654435761;
    plaga = Plaga.values[(dado >> 14 & 1023) % 3];
    trama = Trama.values[(dado >> 6 & 1023) % 4];
    muro = _anillo(radio);
    for (final t in muro) {
      t.vida = 0;
    }
    casas.add(Casa(Edificio.hoguera, 0, Edificio.hoguera.obra.toDouble()));
    // Cuatro familias y seis por libre: dieciocho.
    final familias = <List<Persona>>[], sueltos = <Persona>[];
    for (final (a, b, hijos) in const [(34, 36, 2), (41, 29, 1), (52, 48, 1), (27, 25, 0)]) {
      final x = _nace(a.toDouble()), y = _nace(b.toDouble());
      _empareja(x, y);
      familias.add([x, y]);
      for (var h = 0; h < hijos; h++) {
        final n = _nace(4.0 + z.nextInt(9))..padres = [x.id, y.id];
        familias.last.add(n);
        for (final p in [x, y]) {
          _trato(p, n, 80);
        }
      }
    }
    for (final e in const [71, 23, 31, 38, 45, 19]) {
      sueltos.add(_nace(e.toDouble()));
    }
    fundada ? _yaFundada() : _dispersa(familias, sueltos);
    for (final p in gente) {
      for (final q in gente) {
        if (p.id < q.id && !p.trato.containsKey(q.id)) _trato(p, q, (z.nextDouble() - .4) * 40);
      }
    }
    _reparteCamas();
    organiza();
    for (final p in todos) {
      p
        ..animo = 55
        ..apoyo = _llega(razonesApoyo(p)).toDouble();
    }
    _creaMundo();
    _creaBichos();
    _corrillo();
    if (fundada) {
      cuenta('Quedáis ${gente.length} minions. Te han elegido para mandar. Empieza el invierno.', gordo: true);
    } else {
      _ofrece(deInicio: true);
      cuenta('Un claro, cuatro minions y tú. El resto se ha perdido por el bosque. Lo primero, un fuego.', gordo: true);
    }
  }

  Persona _nace(double edad, {Punto? donde}) {
    final libres = [for (final n in nombresAldea) if (!todos.any((p) => p.nombre == n)) n];
    final p = _crea(libres, edad, donde);
    gente.add(p);
    return p;
  }

  /// Alguien nuevo, con su carácter y sus manos. No entra en la aldea hasta que se añade a `gente`.
  Persona _crea(List<String> nombres, double edad, [Punto? donde]) {
    final p = Persona(_ids++, nombres.isEmpty ? 'Nadie $_ids' : _uno(nombres), edad, donde ?? _cerca(centro, 5));
    while (p.rasgos.length < 2) {
      final r = _uno(Rasgo.values), i = r.index;
      // Cada par de rasgos seguidos son contrarios.
      if (!p.rasgos.any((x) => x.index ~/ 2 == i ~/ 2)) p.rasgos.add(r);
    }
    double v() => (z.nextDouble() + z.nextDouble()) / 2;
    p
      ..libertad = (v() + (p.es(Rasgo.rebelde) ? .25 : 0)).clamp(0, 1)
      ..igualdad = (v() + (p.es(Rasgo.generoso) ? .25 : p.es(Rasgo.envidioso) ? .15 : 0)).clamp(0, 1)
      ..orden = (v() + (p.es(Rasgo.miedoso) ? .25 : p.es(Rasgo.leal) ? .1 : 0)).clamp(0, 1)
      ..carisma = z.nextDouble();
    for (final o in Oficio.values) {
      p.mana[o] = .45 + z.nextDouble() * .4;
    }
    p.prefiere = _uno(Oficio.values);
    p.mana[p.prefiere!] = 1 + z.nextDouble() * .35;
    p.origen = [p.libertad, p.igualdad, p.orden];
    return p;
  }

  void _empareja(Persona a, Persona b) {
    a.pareja = b.id;
    b.pareja = a.id;
    _trato(a, b, 75);
  }

  void _trato(Persona a, Persona b, double n) {
    a.trato[b.id] = (a.con(b.id) + n).clamp(-100, 100);
    b.trato[a.id] = (b.con(a.id) + n).clamp(-100, 100);
  }

  void recuerda(Persona p, String t, {double apoyo = 0, double animo = 0, int con = -1}) {
    // Lo que se repite no ocupa dos recuerdos: refuerza el que ya había.
    final ya = p.recuerdos.where((r) => r.texto == t).firstOrNull, q = ya == null ? 0.0 : ya.queda(dia, p.es(Rasgo.rencoroso)) * .5;
    p.recuerdos
      ..remove(ya)
      ..add(Recuerdo(dia, t, apoyo: apoyo + (ya?.apoyo ?? 0) * q, animo: animo + (ya?.animo ?? 0) * q, con: con)..veces = ya == null || ya.dia == dia ? ya?.veces ?? 1 : min(9, ya.veces + 1));
    // Se queda lo que más pesa.
    if (p.recuerdos.length > 14) {
      double peso(Recuerdo r) => (r.apoyo.abs() + r.animo.abs()) * r.queda(dia, p.es(Rasgo.rencoroso));
      final r = p.recuerdos.reduce((a, b) => peso(b) < peso(a) ? b : a);
      p.recuerdos.remove(r);
      if (r.apoyo.abs() + r.animo.abs() > 3) p.vida.add((r.dia, r.texto));
      if (p.vida.length > 30) p.vida.removeAt(0);
    }
    // Casi todo lo que cambia el apoyo lo has hecho tú: también cambia lo que siente por ti.
    if (apoyo != 0) _carino(p, apoyo * (apoyo > 0 ? .22 : .45));
    _huella(p, t, apoyo.abs() + animo.abs());
    _marca(p, t);
  }

  void _globo(Persona p, String que, [int horas = 2]) => p
    ..globo = que
    ..globoHasta = paso + horas * pasosPorHora;

  // ---------------------------------------------------------------- Lo que siente cada cual

  /// Lo mismo que alegra a una persona le molesta a otra: por debajo de .3, un valor cuenta al revés.
  double _gusta(Persona p, Opcion o) {
    // Con miedo, la seguridad pesa más y la libertad menos.
    final m = p.miedo / 100;
    return 1.5 * ((p.libertad - .3) * (1 - .6 * m) * o.libertad + (p.igualdad - .3) * o.igualdad + (p.orden - .3 + .5 * m) * o.orden);
  }

  /// Lo que una ley le hace a esta persona en concreto, más allá de lo que piense.
  double _leConviene(Persona p, Ley l, int i) => switch ((l, i)) {
        (Ley.raciones, 1) => p.oficio != null ? .25 : -.7,
        (Ley.raciones, 2) => p.oficio == Oficio.guardia ? .8 : -.35,
        (Ley.jornada, 0) => .15,
        (Ley.jornada, 2) => p.es(Rasgo.trabajador) ? -.05 : (p.es(Rasgo.vago) ? -.6 : -.35),
        (Ley.bienes, 1) => p.es(Rasgo.trabajador) ? .4 : (p.es(Rasgo.vago) ? -.3 : 0),
        (Ley.menores, 1) => _hijos(p).any((h) => h.menor) ? -.7 : 0,
        (Ley.puertas, 2) => comida < gastoComida * 2 ? .3 : 0,
        _ => 0,
      };
  Iterable<Persona> _hijos(Persona p) => gente.where((h) => h.padres.contains(p.id));

  double _ley(Persona p, Ley l, int i) => _gusta(p, l.opciones[i]) + _leConviene(p, l, i);

  /// Por qué apoya o no a quien gobierna. Se suma sobre 42.
  List<(String, double)> razonesApoyo(Persona p) {
    final l = <(String, double)>[(gobierno.o.nombre, 22 * _gusta(p, gobierno.o))];
    for (final x in Ley.values) {
      if (!rige(x)) continue;
      // Lo que ya es costumbre se discute menos.
      final n = _ley(p, x, ley(x));
      l.add(('${x.nombre}: ${opcion(x).nombre.toLowerCase()}', 13 * n * (n < 0 ? 1 - arraigo(x) / 220 : 1)));
    }
    if (epoca.index >= Epoca.ley.index) l.add(('Las normas son de la aldea', 4));
    if (p.hambre > 30) l.add(('Pasa hambre', -p.hambre * .3));
    if (comida > gastoComida * 4 && p.hambre < 10) l.add(('El almacén está lleno', 5));
    if (agobio(p) case final n when n > 1) l.add(('Le metes prisa todos los días', -n * .8));
    if (exigencia >= 1) l.add(('Se ha acostumbrado a vivir bien', -exigencia));
    if (faccion(p.bando) case final f? when f.trato.abs() > 8) l.add(('Lo que piensa ${f.bando.nombre}', f.trato * (f.trato < 0 ? .55 : .1)));
    // Gobernar desgasta. Ganar unas elecciones pone la cuenta a cero; a quien manda sin votos no le renueva nadie.
    final llevas = dia - (marcas['mandato'] ?? 0);
    if (llevas > 5) l.add(('Llevas $llevas días mandando${gobierno == Gobierno.dictadura ? ' sin votos' : ''}', -min(gobierno == Gobierno.dictadura ? 21.0 : 16.0, (llevas - 4) * .75)));
    if (!p.techo && !tiene(Ventaja.mantas)) l.add(('Duerme sin techo', fundando ? -3 : -10));
    if (_viveA(p) case final d? when d < 6.2) l.add(('Vive junto al fuego', 3));
    if (_viveA(p) case final d? when d > 10.4) l.add(('Vive pegado al muro', -3));
    l.add(('Su ánimo', (p.animo - 50) * .35));
    if (p.carino.abs() > 8) l.add((p.carino > 0 ? 'Te aprecia' : 'No te puede ver', p.carino * .17));
    if (p.palabra.n > 1) l.add((p.palabra.media >= .5 ? 'Se fía de tu palabra' : 'No se fía de tu palabra', (p.palabra.media - .5) * 16));
    if (p.yugo >= 45) l.add(('Sabe que le obligas', -p.yugo * .09));
    if (cree(p, Cree.cuentan)) l.add(('Cree que cuentas con la gente', 5));
    if (p.es(Rasgo.leal)) l.add(('Es leal', 8));
    if (p.es(Rasgo.rebelde)) l.add(('Es rebelde', -8));
    for (final r in p.recuerdos) {
      if (r.apoyo != 0) l.add((r.texto, r.apoyo * r.queda(dia, p.es(Rasgo.rencoroso))));
    }
    return _limpia(l);
  }

  /// Por qué está como está. Se suma sobre 55.
  List<(String, double)> razonesAnimo(Persona p) {
    final l = <(String, double)>[];
    if (p.hambre > 20) l.add(('Tiene hambre', -p.hambre * .35));
    if (p.enferma) l.add(('Está con fiebre', -14));
    if (p.herida != null) l.add(('Tiene una herida abierta', -8));
    if (teme(p, p.oficio)) l.add(('Trabaja donde se hizo daño', -6));
    if (exigencia >= 2) l.add(('Esperaba algo mejor', -exigencia * .5));
    if (plan != null && plan!.ambicioso) l.add(('El plan aprieta', p.igualdad > .65 ? -2 : -6));
    if (gobierno == Gobierno.comunismo && p.igualdad > .45) l.add(('Comparte con todo el mundo', 5));
    if (p.bando != null) l.add(('Tiene una causa', 3));
    if (cree(p, Cree.cuidan)) l.add(('Sabe que estarás ahí', 4));
    if (cree(p, Cree.casa)) l.add(('Cree en este sitio', 4));
    if (cree(p, Cree.muerte)) l.add(('Cree que este sitio se lleva a la gente', -4));
    if (agobio(p) case final n when n > 0) l.add(('Lleva días sin parar', -n * 1.5));
    if (p.yugo >= 45) l.add(('No hace lo que quiere', -p.yugo * .07));
    if (p.afan != null) l.add(('Tiene un propósito', p.afan!.que == Afan.irse ? -3 : 4));
    if (epoca.index >= Epoca.comunidad.index) l.add(('Este sitio ya es su casa', 3));
    if (p.salud < 60) l.add(('Tiene heridas o debilidad', (p.salud - 60) * .3));
    if (!p.techo && !tiene(Ventaja.mantas)) l.add(('No tiene cama', fundando ? -4 : -12));
    if (madera <= 0) l.add(('Pasa frío', -14));
    if (p.miedo > 25) l.add(('Tiene miedo', -(p.miedo - 25) * .3));
    if (p.preso > 0) l.add(('No puede salir', -22));
    if (p.pareja >= 0) l.add(('Tiene pareja', 6));
    if (perroDe(p.id) case final b?) l.add(('Tiene a ${b.nombre}', 6));
    final amigos = p.trato.values.where((x) => x > 45).length, malos = p.trato.values.where((x) => x < -45).length;
    if (amigos > 0) l.add(('Tiene gente cerca', min(9, amigos * 2.5)));
    if (malos > 0) l.add(('Hay a quien no puede ver', -min(9.0, malos * 3.0)));
    if (p.oficio != null && !p.menor) l.add(p.oficio == p.prefiere ? ('Hace lo que le gusta', 9.0) : p.sabe(p.oficio!) < .62 ? ('Su trabajo se le da mal', -6.0) : ('', 0.0));
    if (ley(Ley.jornada) == 2 && p.oficio != null) l.add(('Está sin fuerzas', p.es(Rasgo.trabajador) ? -3 : -9));
    if (ley(Ley.jornada) == 0 && p.oficio != null) l.add(('Tiene tiempo libre', 5));
    if (ley(Ley.toque) == 1) l.add(('Las noches son tristes', -4));
    final h = cuantos(Oficio.hogar);
    if (h > 0) l.add(('Alguien cuida de la casa', min(8, 60 * h / gente.length)));
    if (sabe(Invento.musica) && ley(Ley.toque) == 0) l.add(('Hay canciones en el fuego', 5));
    if (_hijos(p).any((x) => x.menor)) {
      if (ley(Ley.menores) == 1) l.add(('Ve trabajar a sus hijos', -9));
      if (ley(Ley.menores) == 0 && cuantos(Oficio.educador) > 0) l.add(('Sus hijos aprenden', 6));
    }
    if (p.es(Rasgo.alegre)) l.add(('Es alegre', 8));
    if (p.es(Rasgo.grunon)) l.add(('Es de mal humor', -7));
    for (final r in p.recuerdos) {
      if (r.animo != 0) l.add((r.texto, r.animo * r.queda(dia, p.es(Rasgo.rencoroso))));
    }
    return _limpia(l);
  }

  List<(String, double)> _limpia(List<(String, double)> l) => l.where((x) => x.$2.abs() >= .8).toList()..sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));
  double _llega(List<(String, double)> l, [double base = 42]) => l.fold(base, (n, x) => n + x.$2).clamp(0, 100);

  // ---------------------------------------------------------------- Lo que puede hacer quien gobierna

  /// Da (o quita) una persona a un oficio. Va quien mejor lo haría de quienes están libres.
  bool pon(Oficio o, int n, {bool enSilencio = false}) {
    if (n < 0) {
      final l = gente.where((p) => p.oficio == o && !p.fijo).toList()..sort((a, b) => a.sabe(o).compareTo(b.sabe(o)));
      if (l.isEmpty) return false;
      l.first.oficio = null;
      return true;
    }
    final l = gente.where((p) => p.oficio == null && _puede(p)).toList()..sort((a, b) => (b.sabe(o) + (b.prefiere == o ? .4 : 0) + _querencia(b, o)).compareTo(a.sabe(o) + (a.prefiere == o ? .4 : 0) + _querencia(a, o)));
    if (l.isEmpty) return false;
    _coloca(l.first, o, enSilencio);
    return true;
  }

  bool _puede(Persona p) => p.menor ? ley(Ley.menores) == 1 && p.edad >= 8 : p.edad < 80;
  int get libres => gente.where((p) => p.oficio == null && _puede(p)).length;
  void _coloca(Persona p, Oficio o, [bool enSilencio = false]) {
    if (p.oficio == o) return;
    p.oficio = o;
    if (!enSilencio && o == p.prefiere) recuerda(p, 'Le diste el trabajo que quería', apoyo: 7, animo: 5);
  }

  /// Darle a alguien un oficio concreto. Desde entonces no se lo cambia nadie; sin oficio, vuelve a elegir por su cuenta.
  void asigna(Persona p, Oficio? o) {
    p.fijo = o != null;
    o == null ? organiza() : _coloca(p, o);
  }

  /// Quién votaría a favor. En una asamblea, votan los adultos que no están presos.
  List<Persona> aFavor(Ley l, int i) => [for (final p in electores) if (_ley(p, l, i) - _ley(p, l, ley(l)) + (p.apoyo - 50) / 140 - (i == ley(l) ? 0 : arraigo(l) / 320) + (cree(p, Cree.cuentan) ? .1 : 0) + (p.bando == null ? 0 : .7 * (_gustaBando(p.bando!, l.opciones[i]) - _gustaBando(p.bando!, opcion(l)))) > 0) p];
  int get votan => electores.length;

  /// Cambia una ley. En democracia puede perder la votación: devuelve (a favor, en contra), o nada si se decide sin votar.
  (int, int)? propone(Ley l, int i) {
    if (ley(l) == i || fija(l)) return null;
    if (gobierno == Gobierno.dictadura) {
      _aprueba(l, i, null);
      return null;
    }
    final si = aFavor(l, i), n = votan;
    if (si.length * 2 > n) {
      _aprueba(l, i, si);
    } else {
      marcas['ley_${l.name}'] = dia + 3;
      cuenta('$_camara rechaza «${l.nombre}: ${l.opciones[i].nombre.toLowerCase()}» (${si.length} a ${n - si.length}).');
    }
    return (si.length, n - si.length);
  }

  /// Una ley que cambia por la fuerza, sin pasar por ti.
  void _cambia(Ley l, int i) {
    final antes = ley(l);
    leyes[l] = i;
    if (antes != i) _desarraiga(l, antes);
  }

  String get _camara => gobierno == Gobierno.comunismo ? 'El consejo' : 'La asamblea';
  bool puedeProponer(Ley l) => !fija(l) && dia >= (marcas['ley_${l.name}'] ?? 0);

  void _aprueba(Ley l, int i, List<Persona>? si) {
    final antes = ley(l);
    leyes[l] = i;
    marcas['ley_${l.name}'] = dia + 2;
    _desarraiga(l, antes);
    cuenta(si == null ? 'Ordenas: ${l.nombre.toLowerCase()}, ${l.opciones[i].nombre.toLowerCase()}.' : '$_camara aprueba «${l.nombre}: ${l.opciones[i].nombre.toLowerCase()}» (${si.length} a ${votan - si.length}).');
    for (final p in adultos) {
      final d = _ley(p, l, i) - _ley(p, l, antes);
      if (d.abs() < .35) continue;
      // Perder una votación duele menos que recibir una orden.
      final fuerza = si == null ? 9.0 : 5.0;
      recuerda(p, d > 0 ? 'Cambiaste «${l.nombre.toLowerCase()}» como quería' : '${si == null ? 'Le impusiste' : 'Perdió la votación sobre'} «${l.opciones[i].nombre.toLowerCase()}»', apoyo: (d * fuerza).clamp(-11, 9));
      _globo(p, d > 0 ? 'bien' : 'mal', 4);
    }
    if (l == Ley.menores && i == 0) {
      for (final p in gente) {
        if (p.menor) p.oficio = null;
      }
    }
  }

  /// Una noche de fiesta: cuesta comida y une a la gente.
  double get costeFiesta => (gastoComida * .8).roundToDouble();
  bool get puedeFiesta => comida > costeFiesta * 1.5 && dia >= (marcas['fiesta'] ?? 0) && !ataque && !guerra;
  void fiesta() {
    if (!puedeFiesta) return;
    comida -= costeFiesta;
    marcas['fiesta'] = dia + 6;
    for (final p in gente) {
      recuerda(p, 'La fiesta del día ${cuando(dia)}', animo: p.es(Rasgo.grunon) ? 4 : 9, apoyo: 3);
      _globo(p, 'fiesta', 5);
    }
    for (var k = 0; k < gente.length; k++) {
      _trato(_uno(gente), _uno(gente), 8);
    }
    cuenta('Fiesta alrededor del fuego.', gordo: true);
  }

  /// Dar un golpe, hacer la revolución o devolver la palabra a la gente.
  void cambiaGobierno(Gobierno a) {
    if (a == gobierno) return;
    // La leyenda pide haber mandado a solas y haberlo dejado.
    a == Gobierno.democracia && gobierno == Gobierno.dictadura ? marcas['devuelta'] = dia : marcas.remove('devuelta');
    gobierno = a;
    if (a == Gobierno.democracia) leyes[Ley.informantes] = 0;
    if (a == Gobierno.comunismo) leyes[Ley.bienes] = 0;
    plan = null;
    mentira.clear();
    marcas['eleccion'] = dia + cadaEleccion;
    marcas['plan'] = dia + 1;
    _rueda(Toma.mando, switch (a) { Gobierno.democracia => 'Devuelves el voto a la aldea.', Gobierno.dictadura => 'Desde hoy mandas a solas.', Gobierno.comunismo => 'Desde hoy, todo es de todos.' });
    final voto = a == Gobierno.democracia, t = switch (a) { Gobierno.democracia => 'Devolviste el voto a la aldea', Gobierno.dictadura => 'Te quedaste con todo el poder', Gobierno.comunismo => 'Hiciste la revolución' };
    for (final p in adultos) {
      final d = _gusta(p, a.o) * 18;
      recuerda(p, t, apoyo: voto ? max(3, d + 6) : a == Gobierno.dictadura ? min(-3, d - 6) : d);
      if (!voto) p.miedo = min(100, p.miedo + (a == Gobierno.dictadura ? 22 : 10));
      _globo(p, d > 0 || voto ? 'bien' : 'mal', 6);
    }
    cuenta(switch (a) {
      Gobierno.democracia => 'Convocas a la asamblea. La aldea vuelve a votar.',
      Gobierno.dictadura => 'Disuelves todo lo que votaba. Desde hoy, mandas a solas.',
      Gobierno.comunismo => 'Desde hoy, todo es de todos. Cada oficio elige a alguien para el consejo.',
    }, gordo: true);
  }

  // ---------------------------------------------------------------- El tiempo

  /// Avanza diez minutos.
  void tic() {
    // Mientras estás en otro sitio, aquí no pasa el tiempo: pasa allí.
    if (final_ != null || asuntos.isNotEmpty || visita != null) return;
    paso++;
    _miraHuecos();
    final h = hora;
    for (final p in [...gente]) {
      _decide(p, h);
      _anda(p);
      if (p.hace == Hace.trabaja) _trabaja(p);
      if (p.carga > 0) _deja(p);
    }
    _yo();
    if (caso != null && caso!.fase.index < Pesquisa.noche.index) _cerrojo();
    if (perdidos.isNotEmpty) _encuentran();
    _animales();
    _zombis();
    if (guerra) _guerra();
    if (paso % pasosPorHora == 0) _cadaHora(h.round());
    if (fuera) _suple();
    if (alPaso) _alPaso();
  }

  double get _iniJornada => tiene(Ventaja.madrugon) ? 6 : 8;
  double get _finJornada => 8 + const [8.0, 10.0, 13.0][ley(Ley.jornada)];

  void _decide(Persona p, double hora) {
    final h = _suHora(p, hora);
    final turnoNoche = p.oficio == Oficio.guardia && _guardias.indexOf(p).isOdd;
    final hace = p.preso > 0
        ? Hace.encierro
        : guerra && !p.menor && (p.rebelde || p.oficio == Oficio.guardia)
            ? Hace.pelea
            : perdidos.isNotEmpty && _buscaA(p) != null || p.regresa > paso || !ataque && pendientes.isNotEmpty && _encargo(p) != null
                ? Hace.rescate
            : ataque && !p.menor && (p.oficio == Oficio.guardia || tocando && p.salud > 30 || p.salud > 50 && (p.es(Rasgo.valiente) || (_dentro || fundando) && !p.es(Rasgo.miedoso) && !p.mayor))
                ? Hace.pelea
                : ataque || guerra
                    ? Hace.huye
                    : p.enferma || p.salud < 35 || p.mordida >= 0
                        ? Hace.cama
                    : p.busca > 0
                        ? Hace.busca
                    : yo.con == p.id && !yo.ayuda && yo.sitio.a(p.sitio) < 5
                        ? Hace.charla
                        : p.rebelde || p.huelga >= dia && !p.menor
                            ? (h >= 8 && h < 22 ? Hace.protesta : Hace.duerme)
                            : _almuerza(p)
                                ? Hace.almuerzo
                            : deLuto(p) && h >= 8
                                ? Hace.duelo
                            // Con ventisca no hay quien levante una pared. El muro, en cambio, se remienda siempre.
                            : ventisca && p.oficio == Oficio.constructor && !fundando && _faenaObra(p) is Casa && h >= _iniJornada && h < _finJornada
                                ? Hace.casa
                            : p.oficio != null && (turnoNoche ? h >= 20 || h < 7 : h >= _iniJornada && h < _finJornada)
                                ? (turnoNoche || p.oficio == Oficio.guardia ? null : _haceIdea(p, h)) ?? (_disimula(p) ? Hace.fuego : Hace.trabaja)
                                : p.carga > 0 && h >= 8 && h < 23
                                    ? Hace.entrega
                                : p.menor && h >= 9 && h < 14 && cuantos(Oficio.educador) > 0
                                    ? Hace.escuela
                                    : h >= 7 && h < (ley(Ley.toque) == 1 ? 20 : 23) && !turnoNoche
                                        ? _ocio(p, h)
                                        : Hace.duerme;
    if (hace == Hace.busca) _espera(p);
    if (hace != p.hace && paso - p.cambio < 3 && _ratos.contains(hace) && _ratos.contains(p.hace)) return;
    if (hace == p.hace && p.destino != null && hace != Hace.pelea && hace != Hace.pasea && hace != Hace.ronda && hace != Hace.afan && hace != Hace.rescate) return;
    if (hace == Hace.afan) p.afan!.hoy = true;
    if (hace != p.hace) {
      p
        ..faena = 0
        ..cambio = paso;
    }
    p.hace = hace;
    p.destino = _aLaPuerta(p) ?? _donde(p);
  }

  List<Persona> get _guardias => [for (final p in gente) if (p.oficio == Oficio.guardia) p];
  Tramo? get _reparable {
    Tramo? r;
    for (final t in muro) {
      if (t.vida < .7 && (r == null || t.vida < r.vida)) r = t;
    }
    return r;
  }

  Casa? _casa(Edificio e) => casas.where((c) => c.que == e && c.hecha).firstOrNull;
  Casa? get _obra => tajo == Turno.ancho && ensanche > 0 || tajo == Turno.alMuro ? null : casas.where((c) => c.parcela == tajo && c.enObra).firstOrNull ?? casas.where((c) => c.enObra).firstOrNull;

  /// Delante de la puerta de un edificio, o junto al fuego si no hay.
  Punto _ante(Edificio e, Persona p) => _casa(e) == null ? _alFuego(p) : Punto(_casa(e)!.sitio.x - .9 + p.id % 4 * .6, _casa(e)!.sitio.y + 1.9);

  /// Alrededor del fuego, cada cual en su hueco.
  Punto _alFuego(Persona p) {
    final n = corro.contains(p.id) ? corro.indexOf(p.id) : gente.indexOf(p), r = n.isEven ? 2.7 : 3.9, g = n * 2 * pi / max(10, gente.length) + (n.isEven ? 0 : .2);
    return Punto(28 + cos(g) * r, 27.6 + sin(g) * r);
  }

  Punto _donde(Persona p) => switch (p.hace) {
        Hace.duerme => camaDe(p),
        Hace.casa || Hace.huye => _enSala(p),
        Hace.cama => _camilla(p) ?? camaDe(p),
        Hace.fuego => p.menor && hora < 20 ? _juego(p) : _alFuego(p),
        Hace.busca => yo.sitio,
        Hace.rescate => _buscaA(p)?.sitio ?? _encargo(p)?.sitio ?? plaza,
        Hace.charla => p.sitio,
        Hace.almuerzo => _mantel(p),
        Hace.pasea => _paseo(p),
        Hace.pica => _cerca(despensa, .9),
        Hace.ronda => _ronda(p.id * .17 + paso * .004, radio, 1.8),
        Hace.cuida => _aQuienCuidar(p)?.sitio ?? _alFuego(p),
        Hace.duelo => _ante2(p),
        Hace.boda => _corroBoda(p),
        Hace.corrillo => _apartado(p),
        Hace.afan => _lugarAfan(p),
        Hace.escuela => _pupitre(p),
        Hace.protesta => _cerca(plaza, 2.6),
        Hace.encierro => _enCelda(p) ?? camaDe(p),
        Hace.pelea => guerra ? _contrario(p) ?? _cerca(puertaSur, 3) : _puesto(p),
        Hace.entrega => _descarga(p),
        Hace.trabaja => p.carga >= cupo(p.oficio!) ? _descarga(p) : _tajo(p),
      };
  /// En una guerra, quien esté más cerca del otro lado.
  Punto? _contrario(Persona p) {
    final l = gente.where((q) => q.id != p.id && !q.menor && q.preso == 0 && q.rebelde != p.rebelde && (q.rebelde || q.oficio == Oficio.guardia)).toList();
    return l.isEmpty ? null : l.reduce((a, b) => a.sitio.a(p.sitio) < b.sitio.a(p.sitio) ? a : b).sitio;
  }

  void _anda(Persona p) {
    final d = p.destino;
    if (d == null) return;
    final antes = p.sitio;
    p.sitio = _camina(antes, d, (p.salud < 40 ? .7 : p.carga > 2 ? 1.05 : 1.3) * (p.hace == Hace.rescate && tiene(Ventaja.mapa) ? 2 : 1));
    if (p.regresa > 0 && p.sitio.a(plaza) < 5) p.regresa = 0;
    if (p.sitio.a(antes) > .5) _pisa(p.sitio);
  }

  /// Lo que rinde ahora mismo, contando fuerzas, ganas y mana.
  double rinde(Persona p) {
    final o = p.oficio!, ganas = (1.04 - (p.seso?.cansa ?? 20) / 500) * (.55 + .3 * p.animo / 100 + .3 * (p.rebelde ? 0 : p.apoyo) / 100);
    return p.sabe(o) * ganas * _pulso(p) * (1 - .02 * agobio(p)) * _voluntad(p) * (.4 + .6 * p.salud / 100) * (1 - p.hambre / 200) * (p.menor || p.mayor ? .5 : 1) * (ley(Ley.bienes) == 1 ? 1.12 : .97) * (gobierno == Gobierno.comunismo ? .82 + .26 * p.igualdad : 1) * (plan == null ? 1 : plan!.ambicioso ? 1.14 : 1.06) * (p.es(Rasgo.trabajador) ? 1.15 : p.es(Rasgo.vago) ? .85 : 1) * const [1.12, 1.0, .9][ley(Ley.jornada)] * (p.sabe(o) > 1.2 ? const [1.0, .95, 1.09][ley(Ley.ensenanza)] : 1);
  }

  void _trabaja(Persona p) {
    if (p.destino == null || p.sitio.a(p.destino!) > 1.5 || p.carga >= cupo(p.oficio!)) return;
    final o = p.oficio!, n = rinde(p) * o.rinde / (10 * pasosPorHora) * 1.2 * _repuesto * (ventisca && const {Oficio.cazador, Oficio.pescador, Oficio.lenador, Oficio.explorador, Oficio.cantero}.contains(o) ? .3 : 1) * _tino(p) * (yo.ayuda && yo.con == p.id ? 1.5 : 1), taller = .55 + .45 * _poder(Edificio.taller);
    _practica(p);
    p.faena++;
    switch (o) {
      case Oficio.cazador:
        final x = n * viajes(o) * (.35 + .65 * caza) * (prueba == Prueba.hambre ? .55 : 1) * (1 + .15 * min(2, cuantos(Oficio.carnicero))) * (sabe(Invento.trampas) ? 1.25 : 1) * (sabe(Invento.arcos) ? 1.2 : 1) * (tiene(Ventaja.cebo) ? 2 : 1);
        caza = max(0, caza - x * .0045);
        _carga(p, 'comida', x);
        if (p.faena % 24 == 0) p.destino = null;
      case Oficio.pescador:
        _carga(p, 'comida', n * viajes(o) * (prueba == Prueba.hambre ? .7 : 1) * (sabe(Invento.redes) ? 1.25 : 1) * (sabe(Invento.barca) ? 1.35 : 1) * (pistas.containsKey('seco') ? .5 : pistas.containsKey('lleno') ? 1.7 : 1));
      case Oficio.lenador:
        final x = n * viajes(o) * 1.3 * (sabe(Invento.hachas) ? 1.3 : 1) * (tiene(Ventaja.rebrote) ? 1.5 : 1);
        _carga(p, 'madera', x);
        _hachazo(p, x);
      case Oficio.cantero:
        _carga(p, 'piedra', n * viajes(o));
        if (_pasa(n * .045)) hierro += 1;
      case Oficio.constructor:
        _construye(p, n * 1.7 * (fundando ? 2 : 1) * (tiene(Ventaja.herramientas) ? 1.6 : 1));
      case Oficio.herrero:
        final a = mejorArma;
        if (a == Arma.palo || hierro < a.hierro) return;
        _forja += n * taller;
        if (_forja >= 1) {
          _forja = 0;
          hierro -= a.hierro;
          armas.update(a, (x) => x + 1, ifAbsent: () => 1);
        }
      case Oficio.inventor:
        saber += n * taller * (sabe(Invento.imprenta) ? 1.35 : 1) * (p.es(Rasgo.curioso) ? 1.2 : 1) * (aconseja(Bando.libres) ? 1.25 : 1) * (epoca.index >= Epoca.oficios.index ? 1.2 : 1);
        _descubre(p);
      case Oficio.explorador:
        if (_pasa(n * .55)) hierro += 1;
        if (_pasa(n * .4)) medicina += 1;
        if (_pasa(.0007 * (p.es(Rasgo.valiente) ? .7 : 1))) _hiere(p, 25, 'en las ruinas', muerde: .35);
      case Oficio.sanador when sabe(Invento.infusiones):
        medicina += n * .5;
      default:
        break;
    }
    if (o == Oficio.cazador && _pasa(.00022)) _hiere(p, 22, 'en el bosque', muerde: .25);
  }

  double _forja = 0;
  Arma get mejorArma => [for (final i in inventos) ?i.arma].fold(Arma.palo, (a, b) => b.index > a.index ? b : a);

  /// Los que se pueden descubrir ahora.
  List<Invento> get posibles => [for (final i in Invento.values) if (!sabe(i) && i.tras.every(sabe)) i];
  double get costeInvento => posibles.isEmpty ? 1e9 : posibles.map((i) => i.saber).reduce((a, b) => a + b) / posibles.length * .8 * (tiene(Ventaja.luto) ? max(.5, 1 - .08 * muertos) : 1);
  void _descubre(Persona p) {
    if (posibles.isEmpty || saber < costeInvento) return;
    saber = 0;
    // Lo que se busca sale más, pero nunca es seguro. Construir mejor le interesa a todo el mundo.
    const obra = {Invento.sierra, Invento.murallas, Invento.mortero};
    final l = [for (final i in posibles) for (var k = 0; k < (i.rama == mira ? 4 : 1) + (obra.contains(i) ? 2 : 0); k++) i], i = _uno(l);
    inventos.add(i);
    recuerda(p, 'Descubrió: ${i.nombre.toLowerCase()}', animo: 14, apoyo: 4);
    _globo(p, 'idea', 8);
    if (i == Invento.murallas) {
      for (final t in muro) {
        t.vida = min(1, t.vida + .3);
      }
    }
    cuenta('${p.nombre} descubre algo: ${i.nombre.toLowerCase()}. ${i.texto}.', gordo: true);
  }

  // ---------------------------------------------------------------- Cada hora y cada día

  void _cadaHora(int h) {
    _anota();
    if (h == 0) return _cadaDia();
    _vive();
    if (h == 15 || h == 20) _escarmientan();
    if (h == 13) _piensan(true);
    if (h == 18) _piensan(false);
    for (final p in [...gente]) {
      if (p.hace == Hace.trabaja && p.oficio == Oficio.guardia || p.hace == Hace.fuego && p.menor) p.destino = null;
      p.animo += (_llega(razonesAnimo(p), 55) - p.animo) * .12;
      p.apoyo += (_llega(razonesApoyo(p)) - p.apoyo) * .12;
      p.miedo = max(0, p.miedo - (aconseja(Bando.callados) ? .7 : .35));
      if (p.mordida >= 0) {
        p.mordida += pasosPorHora;
        if (p.mordida > pasosPorDia * 1.6) _convierte(p);
      }
      if (p.salud <= 0) _muere(p, p.enferma ? 'de fiebre' : p.hambre > 60 ? 'de hambre' : 'por sus heridas');
    }
    if (h == 7 && marcas.containsKey('roido')) _mella(marcas.remove('roido')! / 1000);
    if (h == 7) _amanece();
    if (h >= 7 && h < 12 && marcas.containsKey('tras') && zombis.isEmpty) _trasHorda();
    _miraFundacion();
    _miraEncargo();
    if (h == 7 && !guerra) {
      organiza();
      for (final p in gente) {
        p.maestro = maestroDe(p)?.id ?? -1;
        if (p.manera < 0) _eligeManera(p);
      }
    }
    if (caso != null) _casoHora(h);
    if (h == 12 || h == 15) _saca();
    if (h == 9 || h == 14) {
      for (final p in gente) {
        if (p.yugo >= 45 && p.hace == Hace.trabaja && p.globoHasta <= paso) _globo(p, 'cadena', 2);
      }
    }
    if (h == 12 && !guerra) _pregona();
    if (h == 17) {
      _corrillo();
      _casan();
    }
    if (h > 8 && h < 21 && !ataque && !guerra) _buscan();
    if (h == 4) _lobosDeNoche();
    // Las hordas grandes se ven venir desde mediodía, y se sabe por qué lado.
    if (h == 12 && !marcas.containsKey('asalto_de')) _preve();
    if (h == 19) {
      marcas['viene'] = prevista.isEmpty ? 0 : 1;
      _ladran();
    }
    if (h > 7 && h < 19 && !guerra && !ataque) _proyecta();
    if (h == 10 && !guerra && !fundando) _facciones();
    if (h == 11 && !guerra && !fundando) _cuentaTrama();
    if (h == 11 && !guerra && gobierno == Gobierno.comunismo) _plan();
    if (h == 8 && !guerra) {
      _viajes();
      if (!fundando) _vecindario();
    }
    if (h == 20) {
      _cena();
      if (!guerra) _avanzan();
    }
    if (h == 23) _enCasa();
    if (h == 21 && !ataque && !guerra) _velada();
    if (h == 21 && fuera) _fogata();
    if (h == 22) {
      final k = marcas.remove('asalto_de');
      k != null && !vecinas[k].caida && zombis.isEmpty ? _asalto(vecinas[k]) : _oleada();
    }
    if (h == 9 && !guerra && !fundando) _asunto();
    if (h == 12 && !guerra && !fundando) _politica();
    // La primera vez, se pregunta cuando la gente ya ha llegado a la plaza.
    if (h == 14 && !guerra && marcas['plaza'] == dia && !_ocupa && gente.any((p) => p.rebelde)) asuntos.add(_protesta(_lider([for (final p in gente) if (p.rebelde) p])));
  }

  void _cena() {
    final tierno = 1 - .08 * (sabe(Invento.ahumado) ? .3 : 1) * (cuantos(Oficio.carnicero) > 0 ? .5 : 1) * _guarda;
    if (comida > gastoComida * 3) comida *= tierno;
    if (hay(Edificio.huerto)) {
      final x = casas.where((c) => c.que == Edificio.huerto).fold(0, (n, c) => n + c.nivel) * 3.2 * (tiene(Ventaja.semillas) ? 2 : 1);
      comida += x;
      _entra('comida', x);
    }
    final r = ley(Ley.raciones), orden = [...gente];
    int turno(Persona p) => switch (r) { 1 => p.menor ? 1 : p.oficio != null ? 0 : 2, 2 => p.oficio == Oficio.guardia ? 0 : 1, _ => 0 };
    var hambrientos = 0;
    for (final t in const [0, 1, 2]) {
      final l = [for (final p in orden) if (turno(p) == t) p];
      if (l.isEmpty) continue;
      final pide = l.fold(0.0, (n, p) => n + (p.menor ? .6 : 1)), parte = min(1.0, comida / pide);
      comida = max(0, comida - pide * parte);
      for (final p in l) {
        p.hambre = (p.hambre + (parte >= .95 ? -45 : (1 - parte) * 38)).clamp(0, 100);
        if (parte < .7) {
          hambrientos++;
          _globo(p, 'hambre', 8);
          if (p.recuerdos.every((x) => x.texto != 'Se fue a dormir sin cenar' || dia - x.dia > 3)) recuerda(p, 'Se fue a dormir sin cenar', apoyo: r == 0 ? -5 : -8, animo: -5);
        }
      }
    }
    if (hambrientos > 0 && _toca('hambre', 3)) cuenta('No hay cena para todos: $hambrientos se acuestan con hambre.', gordo: true);
    final quema = gastoMadera;
    if (madera < quema && _toca('frio', 3)) cuenta('Se apaga la hoguera. No queda leña.', gordo: true);
    madera = max(0, madera - quema);
    // La mentira dura hasta que se abre el almacén y no hay nada.
    if (comida <= 0 && (mentira.remove('comida') ?? 0) > 1) cuenta('Abren el almacén y está vacío. Las cuentas eran mentira.', gordo: true);
    if (madera <= 0 && (mentira.remove('madera') ?? 0) > 1) cuenta('La leñera está vacía. Las cuentas eran mentira.', gordo: true);
  }

  /// Alrededor del fuego la gente habla. De ahí salen amistades, amores y peleas.
  void _velada() {
    final l = [for (final p in gente) if (p.hace == Hace.fuego && !p.menor) p];
    final veces = ley(Ley.toque) == 1 ? l.length ~/ 3 : l.length;
    for (var k = 0; k < veces && l.length > 1; k++) {
      final a = _uno(l), b = _uno(l);
      if (a == b) continue;
      final piensan = 1 - (a.libertad - b.libertad).abs() - (a.igualdad - b.igualdad).abs() - (a.orden - b.orden).abs(), t = a.con(b.id);
      final n = piensan * 7 - 2.5 + (a.animo + b.animo - 100) * .07 + t * .04 + (z.nextDouble() - .5) * 14 - (ley(Ley.informantes) == 1 ? 3 : 0) - (a.es(Rasgo.envidioso) && ley(Ley.bienes) == 1 ? 3 : 0);
      _trato(a, b, n);
      _convence(a, b);
      _cuentaTrucos(a, b, t);
      _imita(a, b, t);
      _cotillea(a, b);
      if (n < -4 && t < -12) {
        final por = (a.igualdad - b.igualdad).abs() > .4 ? 'el reparto' : (a.libertad - b.libertad).abs() > .4 ? 'cómo mandas' : (a.hambre > 30 ? 'la comida' : 'una tontería');
        recuerda(a, 'Discutió con ${b.nombre} por $por', animo: -5, con: b.id);
        recuerda(b, 'Discutió con ${a.nombre} por $por', animo: -5, con: a.id);
        _globo(a, 'rayo', 3);
        _globo(b, 'rayo', 3);
        if (t < -30 && dia >= (marcas['pelea'] ?? 0)) {
          marcas['pelea'] = dia + 4;
          asuntos.add(_pelea(a, b, por));
        }
      } else if (t > 55 && n > 3 && a.pareja < 0 && b.pareja < 0 && (a.edad - b.edad).abs() < 14 && a.edad > 17 && b.edad > 17 && !a.padres.contains(b.id) && !b.padres.contains(a.id) && _pasa(.3)) {
        _empareja(a, b);
        _juntan(a, b);
        cuenta('${a.nombre} y ${b.nombre} son pareja. Mañana por la tarde lo celebran.', gordo: true);
      }
      // Se contagia lo que se piensa, más cuanto más carisma, y también la fiebre.
      if (ley(Ley.reunion) == 0 && t > 0) b.apoyo += (a.apoyo - b.apoyo) * .06 * a.carisma;
      if (a.enferma != b.enferma) _contagia(a.enferma ? b : a, .14);
    }
  }

  void _contagia(Persona p, double prob) {
    if (p.enferma || dia < p.inmune || !_pasa(prob * (prueba == Prueba.fiebre ? 2 : 1) * (sabe(Invento.jabon) ? .5 : 1) * (hay(Edificio.enfermeria) ? .75 : 1))) return;
    p.enfermedad = 4 + z.nextDouble() * 4;
    _globo(p, 'fiebre', 12);
  }

  void _cadaDia() {
    ayer = hoy;
    hoy = {};
    historia.add((comidaVista.round(), maderaVista.round(), gente.length));
    if (historia.length > 60) historia.removeAt(0);
    _crece();
    for (final k in const ['comida', 'madera']) {
      media[k] = (media[k] ?? ayer[k] ?? 0) * .6 + (ayer[k] ?? 0) * .4;
    }
    exigencia = (exigencia + (animo > 60 && comida > gastoComida * 2 ? .9 : -.8) * fuerza).clamp(0, 26 * fuerza);
    if (diaInv > 7 && diaInv < finInvierno && !ventisca && _pasa(.1 * fuerza * (prueba == Prueba.hielo ? 2 : 1)) && _toca('nubes', prueba == Prueba.hielo ? 4 : 7)) {
      marcas['ventisca'] = dia + 1;
      marcas['ventisca_fin'] = dia + 1 + z.nextInt(2);
      cuenta('El cielo se cierra. Mañana habrá ventisca.', gordo: true);
    }
    if (comida > gastoComida * 7 && _pasa(.25 * fuerza) && _toca('ratas', 6)) {
      final n = comida * (.18 + z.nextDouble() * .14) * _guarda;
      comida -= n;
      cuenta('Ratas en el almacén: se pierden ${n.round()} raciones. Guardar mucho las atrae.', gordo: true);
    }
    caza = min(1, caza + .015 + .03 * caza);
    _corral();
    _promesas();
    _enemistades();
    _sueltaCarino();
    _sedimenta();
    _cierran();
    _reflexiona();
    _nacen();
    // Curar: cada sanador atiende a cinco, con medicina.
    final malos = [for (final p in gente) if (p.enferma || p.salud < 90) p]..sort((a, b) => a.salud.compareTo(b.salud));
    var manos = (gente.where((p) => p.oficio == Oficio.sanador && !p.enferma).length * (hay(Edificio.enfermeria) ? 5.5 + 1.5 * _nivel(Edificio.enfermeria) : 4)).round();
    for (final p in [...gente]) {
      p.edad += 1 / 80;
      if (p.preso > 0) p.preso--;
      var cura = 7.0;
      if (malos.contains(p) && manos > 0) {
        manos--;
        final con = medicina >= .5;
        if (con) medicina -= .5;
        cura += con ? 14 : 6;
        if (p.enferma) p.enfermedad -= con ? 1.6 : .6;
      }
      if (p.enferma) {
        p.enfermedad -= 1;
        cura -= p.mayor || p.menor ? 22 : 17;
        for (final q in gente) {
          if (q != p && q.sitio.a(p.sitio) < 2.2) _contagia(q, .1);
        }
        if (p.enfermedad <= 0) {
          p
            ..enfermedad = 0
            ..inmune = dia + 18;
        }
      } else {
        final riesgo = .004 + (madera <= 0 ? .035 : 0) + (p.techo || tiene(Ventaja.mantas) ? 0 : fundando ? .008 : .025) + (p.hambre > 40 ? .02 : 0) + (ley(Ley.jornada) == 2 && p.oficio != null ? .01 : 0);
        _contagia(p, riesgo);
      }
      if (p.hambre > 50) cura -= p.hambre * .25;
      if (madera <= 0) cura -= p.menor || p.mayor ? 9 : 5;
      p.salud = (p.salud + cura).clamp(0, 100);
      if (p.menor && ley(Ley.menores) == 0 && cuantos(Oficio.educador) > 0) {
        for (final o in Oficio.values) {
          p.mana[o] = min(1.3, p.sabe(o) + .006 * (sabe(Invento.imprenta) ? 1.5 : 1) * (1 + .7 * _poder(Edificio.escuela)) * (epoca == Epoca.memoria && p.deAqui ? 2 : 1));
        }
      }
      if (p.pareja >= 0 && p.edad < 42 && p.id < p.pareja && gente.length < min(techo, maxGente) && p.hambre < 20 && p.animo > 55 && _pasa(.012)) {
        final q = persona(p.pareja);
        if (q != null && q.edad < 42) {
          final n = _nace(0, donde: p.sitio)..padres = [p.id, q.id];
          _sale(n, p, q);
          for (final x in [p, q]) {
            _trato(x, n, 85);
            recuerda(x, 'Nació ${n.nombre}', animo: 20, con: n.id);
          }
          cuenta('Nace ${n.nombre}, de ${p.nombre} y ${q.nombre}.', gordo: true);
          _rueda(Toma.nace, 'Nace ${n.nombre}, de ${p.nombre} y ${q.nombre}.', quien: [p, n, q]);
        }
      }
    }
    _reparteCamas();
    _maduran();
    final malitos = gente.where((p) => p.enferma).length;
    if (malitos * 5 > gente.length && malitos > 3 && _toca('plaga', 12)) {
      asuntos.add(Asunto('plaga', 'Se extiende la fiebre', 'Hay $malitos personas en cama y cada noche son más. ${cuantos(Oficio.sanador) == 0 ? 'Nadie se ocupa de curarlas.' : 'En sanidad no dan abasto.'}', const [
        ('Aislar a los enfermos', 'Se corta el contagio. Las familias, separadas'),
        ('Cerrar el fuego dos noches', 'Menos contagio y menos ánimo para todos'),
        ('Seguir como siempre', 'Que cada cual se cuide'),
      ]));
    }
    if (marcas['salto'] != null && frenaAnos == null) return pasanAnos();
    if (diaInv == finInvierno + 1 && !primavera) {
      primavera = true;
      cuenta('Se rompe el hielo del lago. Habéis llegado a la primavera ${gente.length} minions.', gordo: true);
      asuntos.add(Asunto('primavera', 'Primavera', 'El hielo se rompe y vuelven los pájaros. Quedáis ${gente.length}. Habéis enterrado a $muertos. ${switch (gobierno) { Gobierno.democracia => 'Y todavía se vota.', Gobierno.dictadura => 'Y mandas tú.', Gobierno.comunismo => 'Y todo sigue siendo de todos.' }}', [
        const ('Seguir gobernando', 'Día a día, como hasta ahora. Puedes dejar pasar los años más tarde, desde La aldea'),
        ciclo >= ultimoInvierno ? const ('Un verano más', 'Ya no tienes edad para otro invierno') : ('Dejar pasar los años', 'Seis años de golpe: quien es pequeño crece y tus leyes se vuelven costumbre. Luego, otro invierno. ${pruebaDe(ciclo + 1)!.nombre}: ${_min(pruebaDe(ciclo + 1)!.texto)}'),
        const ('Dejar el mando', 'Te vas por tu propio pie, y se ve lo que queda de ti'),
      ]));
    }
  }

  // ---------------------------------------------------------------- Heridas y muertes

  /// Golpes y disparos de ahora, para dibujarlos: de dónde, a dónde, con qué y cuándo.
  final List<(Punto, Punto, Arma, int)> disparos = [];

  void _hiere(Persona p, double n, String donde, {double muerde = 0}) {
    p.salud = max(0, p.salud - n * (tiene(Ventaja.escudos) && p.hace == Hace.pelea ? .5 : 1));
    p.miedo = min(100, p.miedo + 14);
    _globo(p, 'sangre', 3);
    if (p.salud <= 0) return _muere(p, donde);
    if (p.mordida < 0 && !fundando && _pasa(muerde)) {
      p.mordida = 0;
      asuntos.add(_mordedura(p, donde));
    } else if (p.recuerdos.every((r) => r.dia != dia || !r.texto.startsWith('Salió con heridas'))) {
      recuerda(p, 'Salió con heridas $donde', animo: -6);
    }
  }

  void _convierte(Persona p) {
    cuenta('${p.nombre} abre los ojos, pero ya no es ${p.nombre}.', gordo: true);
    final s = p.sitio;
    _muere(p, '', callado: true);
    zombis.add(Zombi(_ids++, s, 2.5));
    sucesos.add((s, 'sale', paso));
    for (final q in gente) {
      q
        ..destino = null
        ..miedo = min(100, q.miedo + 16);
    }
  }

  void _muere(Persona p, String como, {bool callado = false, bool culpa = false}) {
    if (!gente.remove(p)) return;
    muertos++;
    if (ataque) marcas['caido'] = paso;
    if (culpa) marcas['mano'] = dia;
    tumbas.add(terreno.tumba(tumbas.length));
    _rueda(Toma.muere, como.isEmpty ? '${p.nombre} abre los ojos, y ya no es ${p.nombre}.' : 'Muere ${p.nombre} $como.', quien: [p], dato: tumbas.length * 100 + min(99, todos.where((q) => q.con(p.id) > 30).length));
    rollo.vecino(p.id)!
      ..hasta = horas
      ..muerto = true;
    _entierran(p);
    if (!callado) cuenta('Muere ${p.nombre} $como. Tenía ${p.edad.floor()} años.', gordo: true);
    for (final q in todos) {
      final t = q.con(p.id);
      if (q.pareja == p.id) q.pareja = -1;
      final cerca = t > 60;
      if (t > 30) {
        recuerda(q, 'Perdió a ${p.nombre}', animo: cerca ? -26 : -11, apoyo: culpa ? (cerca ? -40 : -20) : (cerca ? -6 : -2), con: p.id);
        _globo(q, 'llanto', cerca ? 20 : 6);
      }
    }
    sucede(culpa ? 'ejecuta' : 'muerte', q: p.nombre, ven: .25, marcas: {if (como.contains('defendiendo')) 'muro'}, salvo: (q) => q.con(p.id) > 30);
    for (final q in todos) {
      q.trato.remove(p.id);
    }
    _quedaAlguien();
  }

  void _quedaAlguien() {
    if (final_ != null || todos.any((p) => !p.menor)) return;
    causa = Causa.vacia;
    final_ = gente.isEmpty ? 'La aldea se ha quedado vacía el día ${cuando(dia)}.' : 'El día ${cuando(dia)} ya no queda nadie adulto en la aldea vacía.';
    cuenta(final_!, gordo: true);
  }

  // ---------------------------------------------------------------- Asuntos que piden una decisión

  double get _cura => tiene(Ventaja.botiquin) ? (sabe(Invento.cirugia) ? .9 : .75) : sabe(Invento.cirugia) ? .7 : .25;
  Asunto _mordedura(Persona p, String donde) => Asunto('mordida', 'Han mordido a ${p.nombre}', 'Ha pasado $donde. En día y medio dejará de ser ${p.nombre}. ${_quienes(p)}', [
        ('Intentar curar', '${sabe(Invento.cirugia) ? 'Con cirugía sale' : 'Sale'} bien ${_cura >= .9 ? '9 de cada 10' : _cura >= .75 ? '3 de cada 4' : _cura >= .7 ? '7 de cada 10' : '1 de cada 4'} veces. Gasta 2 medicinas'),
        ('Encerrar y esperar', 'Si se convierte, será en el sitio de los encierros, con la guardia avisada'),
        ('Que se vaya', 'Al otro lado del muro. Nadie corre peligro, y nadie lo olvida'),
      ], quien: p.id);

  String _quienes(Persona p) {
    final q = persona(p.pareja), h = _hijos(p).length;
    return [if (q != null) '${q.nombre} no se separa de su lado.', if (h > 0) 'Tiene ${h == 1 ? 'un hijo o hija' : '$h hijos'} aquí.', if (q == null && h == 0) 'No tiene familia aquí.'].join(' ');
  }

  Asunto _pelea(Persona a, Persona b, String por) => Asunto('pelea', '${a.nombre} y ${b.nombre} han llegado a las manos', 'Todo empezó por $por. No es la primera vez. ${a.recuerdos.where((r) => r.con == b.id).length > 1 ? '${a.nombre} dice que ${b.nombre} se la tiene jurada.' : 'La gente ha hecho corro.'}', [
        ('Sentarlos a hablar', 'Puede arreglarse, o no. Depende del ánimo que tengan'),
        ('Dar la razón a ${a.nombre}', '${b.nombre} no te lo perdonará'),
        ('Dar la razón a ${b.nombre}', '${a.nombre} no te lo perdonará'),
        ('Encerrar a los dos', 'Tres días sin trabajar. Los demás toman nota'),
      ], quien: a.id, otro: b.id);

  /// Por la mañana llega como mucho un asunto, y siempre por algo que está pasando.
  void _asunto() {
    if (_ocupa) return;
    if (_planton() ?? _suelto() case final x?) {
      asuntos.add(x);
      return;
    }
    final con = <Asunto Function()>[];
    final ladron = [for (final p in adultos) if (p.preso == 0 && (p.hambre > 28 && (p.carino < 30 || p.palabra.media < .55) || ley(Ley.bienes) == 1 && p.es(Rasgo.envidioso) && p.animo < 50)) p];
    if (ladron.isNotEmpty && dia >= (marcas['robo'] ?? 0) && (ley(Ley.toque) == 0 || _pasa(.4))) {
      con.add(() {
        marcas['robo'] = dia + 5;
        final p = _uno(ladron), n = min(comida, 6.0).round(), h = _hijos(p).where((x) => x.menor).firstOrNull;
        comida = max(0, comida - n);
        return Asunto('robo', '${p.nombre} ha robado comida', 'Faltan $n raciones. ${h != null && p.hambre > 28 ? 'Dice que eran para ${h.nombre}, que lleva días con hambre.' : p.hambre > 28 ? 'Dice que tenía hambre, y se le nota.' : 'No tenía hambre. Tenía envidia.'} La justicia que has elegido es «${opcion(Ley.castigo).nombre.toLowerCase()}».', [
          ('Perdonar', p.hambre > 28 ? 'La mayoría lo entiende. Quien valora el orden, no' : 'Sin castigo, otros probarán suerte'),
          ('Encerrar tres días', 'Tres días sin sus manos'),
          ('Desterrar', 'Una boca menos. Y un ejemplo'),
        ], quien: p.id);
      });
    }
    if (dia > 3 && todos.length < maxGente - 6 && dia >= (marcas['forasteros'] ?? 0)) {
      con.add(() {
        marcas['forasteros'] = dia + 4 + z.nextInt(4);
        final n = 1 + z.nextInt(4), malo = z.nextInt(100);
        return Asunto('forasteros', n == 1 ? 'Alguien llama a la puerta' : '$n personas llaman a la puerta', '${n == 1 ? 'Viene' : 'Vienen'} de lejos y con frío. ${malo < 30 ? 'Alguien tose.' : 'No se ven heridas.'} Tenéis comida para ${(comida / gastoComida).toStringAsFixed(1).replaceAll('.', ',')} días y ${max(0, techo - gente.length)} camas libres. Lo normal sería: ${opcion(Ley.puertas).nombre.toLowerCase()}.', const [
          ('Abrir la puerta', 'Más manos y más bocas. Y lo que traigan'),
          ('Tres días aparte', 'Entran más tarde y sin contagiar'),
          ('Que sigan su camino', 'Nadie come de vuestra comida'),
        ], dato: n * 100 + malo);
      });
    }
    final quiere = [for (final p in adultos) if (p.oficio != null && p.prefiere != p.oficio && p.animo < 48 && p.preso == 0) p];
    if (quiere.isNotEmpty && dia >= (marcas['oficio'] ?? 0)) {
      con.add(() {
        marcas['oficio'] = dia + 6;
        final p = _uno(quiere);
        return Asunto('oficio', '${p.nombre} pide otro trabajo', 'Trabaja en ${p.oficio!.nombre.toLowerCase()} y no puede más. Quiere pasar a ${p.prefiere!.nombre.toLowerCase()}, y se le daría bien.', [
          ('Aceptar', 'Pasa a ${p.prefiere!.nombre.toLowerCase()}'),
          ('Ahora no', 'Hace falta donde está'),
        ], quien: p.id);
      });
    }
    if (gobierno != Gobierno.democracia && cuantos(Oficio.guardia) > 2 && adultos.any((p) => p.oficio != Oficio.guardia) && dia >= (marcas['abuso'] ?? 0)) {
      con.add(() {
        marcas['abuso'] = dia + 7;
        final g = _uno(_guardias), v = _uno([for (final p in adultos) if (p.oficio != Oficio.guardia) p]);
        return Asunto('abuso', 'Un guardia se ha pasado', '${g.nombre} ha golpeado a ${v.nombre} por contestar. ${v.nombre} pide justicia. La guardia te mira.', [
          ('Castigar a ${g.nombre}', 'La gente lo agradece. La guardia, no'),
          ('Mirar a otro lado', 'La guardia te debe una. ${v.nombre} no lo olvida'),
        ], quien: g.id, otro: v.id);
      });
    }
    if (con.isNotEmpty && _pasa(.62)) asuntos.add(_uno(con)());
  }

  /// Al mediodía se ve cómo respira la aldea: votos, protestas y conspiraciones.
  void _politica() {
    if (_ocupa) return;
    final contra = [for (final p in adultos) if (p.apoyo < 33 && p.preso == 0) p], parte = votan == 0 ? 0 : contra.length / votan;
    if (gobierno == Gobierno.democracia && dia >= (marcas['eleccion'] ??= cadaEleccion)) {
      marcas['eleccion'] = dia + cadaEleccion;
      final (si, no) = encuesta;
      final r = _rival;
      final gana = si >= no;
      marcas['margen'] = si - no;
      asuntos.add(Asunto('eleccion', gana ? 'Has ganado las elecciones' : 'Has perdido las elecciones', '${r?.nombre ?? 'Nadie'} se presentaba contra ti. $si votos para ti, $no para ${r?.nombre ?? 'el resto'}.', gana
          ? const [('Dar las gracias', 'Doce días más')]
          : [('Aceptar el resultado', '${r?.nombre} gobernará. Se acaba tu mandato'), ('No reconocerlo', 'Anulas la votación y mandas sin votos. Que se atrevan')], quien: r?.id ?? -1, dato: gana ? 1 : 0));
      return;
    }
    if (gobierno == Gobierno.comunismo && dia >= (marcas['eleccion'] ??= cadaEleccion)) return _congreso();
    final enMarcha = gente.any((p) => p.rebelde);
    if (enMarcha) {
      final l = [for (final p in gente) if (p.rebelde) p];
      // Se suma quien está harto y se va a casa quien ya no lo está.
      for (final p in adultos) {
        if (!p.rebelde && p.apoyo < 35 && p.preso == 0 && p.carino < 60 && _pasa(.5 - p.miedo / 250)) p.rebelde = true;
        if (p.rebelde && p.apoyo > 46) p.rebelde = false;
      }
      final van = gente.where((p) => p.rebelde).length;
      if (van == 0) {
        cuenta('La protesta se deshace sola.');
      } else if (van * 100 > votan * 42 && dia >= (marcas['aguante'] ?? 0)) {
        guerra = true;
        // Parte de la guardia se pasa al otro lado.
        for (final p in _guardias) {
          if (p.apoyo < 40) p.rebelde = true;
        }
        for (final p in gente) {
          p
            ..destino = null
            ..miedo = min(100, p.miedo + 25);
        }
        cuenta('La protesta coge palos y antorchas. Es una guerra dentro del muro.', gordo: true);
      } else if (dia >= (marcas['protesta'] ?? 0)) {
        asuntos.add(_protesta(l.first));
      }
      return;
    }
    // Hace falta gente harta y alguien que la mueva. El miedo y las prohibiciones lo retrasan, no lo arreglan.
    // Una facción harta sale sola, aunque al resto le vaya bien.
    final sola = [for (final f in facciones) if (contra.where((p) => p.bando == f.bando).length > 2) f.bando].firstOrNull;
    if (contra.length < 3 || dia < (marcas['protesta'] ?? 0)) return;
    final miedo = contra.fold(0.0, (n, p) => n + p.miedo) / contra.length, freno = miedo / 140 + (ley(Ley.reunion) == 1 ? .25 : 0) + (ley(Ley.informantes) == 1 ? .15 : 0);
    if (parte < (sola == null ? .26 : .12) || !_pasa(parte * 1.5 - freno)) {
      if (gobierno != Gobierno.democracia && parte > .3 && ley(Ley.informantes) == 1 && _toca('trama', 8)) {
        final p = _lider(contra);
        asuntos.add(Asunto('trama', 'Tus informantes han oído algo', '${p.nombre} se reúne de noche con otras ${contra.length - 1} personas. Hablan de ti. ${_porque(p)}', const [
          ('Detener a quien manda', 'Se quedan sin cabeza, y con más motivos'),
          ('Hablar en secreto', 'Le das algo de lo que pide'),
          ('Dejar que hablen', 'Hablar no es delito. Todavía'),
        ], quien: p.id));
      }
      return;
    }
    final p = _lider(parte < .26 ? [for (final q in contra) if (q.bando == sola) q] : contra);
    for (final q in contra) {
      if (q == p || _pasa(.75 - q.miedo / 200)) q.rebelde = true;
    }
    // Si quien empieza tiene una facción detrás, no viene en solitario.
    for (final q in adultos) {
      if (p.bando != null && q.bando == p.bando && q.preso == 0 && q.apoyo < 48 && _pasa(.7)) q.rebelde = true;
    }
    marcas['aguante'] = dia + 3;
    cuenta('${p.nombre} encabeza una protesta en la plaza${p.bando == null ? '' : ', con ${p.bando!.nombre}'}.', gordo: true);
    marcas['plaza'] = dia;
  }

  Persona _lider(List<Persona> l) => l.reduce((a, b) => a.carisma * (60 - a.apoyo) > b.carisma * (60 - b.apoyo) ? a : b);
  Persona? get _rival {
    final l = [for (final p in adultos) if (p.preso == 0) p];
    double tiron(Persona p) => p.carisma * 60 + (facciones.any((f) => f.lider == p.id) ? 15 - faccion(p.bando)!.trato * .3 : 0) - p.apoyo * .4 + p.trato.values.fold(0.0, (n, x) => n + x) / max(1, p.trato.length) + (p.id == marcas['aspira'] ? 30 : p.afan?.que == Afan.mandar ? 20 * p.afan!.va : 0);
    return l.isEmpty ? null : l.reduce((a, b) => tiron(a) > tiron(b) ? a : b);
  }

  /// Los votos que tendrías hoy, a favor y en contra.
  (int, int) get encuesta {
    final r = _rival, l = [for (final p in adultos) if (p.preso == 0) p], si = l.where((p) => p.id != r?.id && p.apoyo - (r == null ? 0 : p.con(r.id) * .15) + (faccion(p.bando)?.trato ?? 0) * .12 >= 50).length;
    return (si, l.length - si);
  }

  /// Lo que más le duele, con sus palabras.
  String _porque(Persona p) {
    final l = [for (final (t, n) in razonesApoyo(p)) if (n < -2) t[0].toLowerCase() + t.substring(1)].take(2).toList();
    return l.isEmpty ? '' : 'Lo que más pesa: ${l.join(' y ')}.';
  }

  /// Qué ley cambiaría más el apoyo de quienes protestan.
  (Ley, int)? _pide(List<Persona> l) {
    (Ley, int)? mejor;
    var n = .12 * l.length;
    for (final x in Ley.values) {
      if (!rige(x) || fija(x)) continue;
      for (var i = 0; i < x.opciones.length; i++) {
        final d = l.fold(0.0, (s, p) => s + _ley(p, x, i) - _ley(p, x, ley(x)));
        if (i != ley(x) && d > n) {
          n = d;
          mejor = (x, i);
        }
      }
    }
    return mejor;
  }

  Asunto _protesta(Persona p) {
    marcas['protesta'] = dia + 2;
    final l = [for (final q in gente) if (q.rebelde) q], pide = _pide(l), hambre = l.fold(0.0, (n, q) => n + q.hambre) / max(1, l.length) > 30;
    final que = hambre ? 'comida' : pide == null ? 'que te vayas' : '«${pide.$1.nombre.toLowerCase()}: ${pide.$1.opciones[pide.$2].nombre.toLowerCase()}»';
    return Asunto('protesta', '${l.length} personas en la plaza', 'Las encabeza ${p.nombre}. Piden $que. ${_porque(p)} Mientras protestan, no trabajan.', [
      hambre ? ('Repartir de la despensa', 'Doble ración hoy') : pide == null ? ('Convocar a la aldea', gobierno == Gobierno.democracia ? 'Elecciones mañana' : 'Vuelve la asamblea') : ('Ceder', 'Cambia la ley, sin votación'),
      ('Salir a hablar', 'Convencerás a más cuanto más te respeten'),
      ('Esperar', 'Se cansarán. O serán más'),
      ('Mandar a la guardia', '${cuantos(Oficio.guardia)} guardias. Habrá heridos, y nadie lo olvidará'),
    ], quien: p.id, dato: hambre ? -2 : pide == null ? -1 : pide.$1.index * 10 + pide.$2);
  }

  /// Contesta al primer asunto de la lista. Devuelve lo que ha pasado, en una frase.
  String responde(int i) {
    final a = asuntos.removeAt(0), p = persona(a.quien), q = persona(a.otro);
    final lejos = visita != null || a.tipo == 'fogata' || a.tipo == 'recelo', sola = fuera && !_soloTuyo.contains(a.tipo), r = _responde(a, i, p, q);
    // Lo que pasa lejos se queda allí: en casa no se enteran.
    if (r.isNotEmpty && !lejos) cuenta(sola ? '${alMando?.nombre ?? 'Alguien'} decide en tu nombre. $r' : r, gordo: true);
    return r;
  }

  void _opinan(bool Function(Persona) quien, String t, double apoyo) {
    for (final p in adultos) {
      if (quien(p)) recuerda(p, t, apoyo: apoyo);
    }
  }

  /// Saltarse la propia ley molesta a quien valora el orden.
  void _cumple(Ley l, int i) {
    if (i != ley(l)) _opinan((x) => x.orden > .5, 'No cumpliste tu propia ley: ${l.nombre.toLowerCase()}', -5);
  }

  void _encierra(Persona p) {
    marcas['mano'] = dia;
    p
      ..preso = 3
      ..rebelde = false
      ..destino = null;
    recuerda(p, 'Le encerraste', apoyo: -18, animo: -8);
    for (final x in adultos) {
      if (x.con(p.id) > 40) recuerda(x, 'Encerraste a ${p.nombre}', apoyo: -9, con: p.id);
      if (hay(Edificio.calabozo)) x.miedo = min(100, x.miedo + 5);
    }
  }

  void _destierra(Persona p, {String hecho = ''}) {
    marcas['mano'] = dia;
    gente.remove(p);
    _rueda(Toma.marcha, 'Echas a ${p.nombre} de la aldea.', quien: [p]);
    if (hecho.isNotEmpty) sucede(hecho, q: p.nombre, ven: .3, salvo: (x) => x.con(p.id) > 30);
    for (final x in todos) {
      final t = x.con(p.id);
      if (x.pareja == p.id) x.pareja = -1;
      if (t > 30) {
        recuerda(x, 'Echaste a ${p.nombre} al bosque', apoyo: t > 60 ? -34 : -15, animo: t > 60 ? -20 : -7, con: p.id);
        _globo(x, 'llanto', 12);
      }
      x
        ..trato.remove(p.id)
        ..miedo = min(100, x.miedo + 6);
    }
    _quedaAlguien();
  }

  String _responde(Asunto a, int i, Persona? p, Persona? q) {
    if (a.tipo.startsWith('trama_')) return _respondeTrama(i);
    if (a.tipo.startsWith('suelto_')) return _respondeSuelto(a, i);
    if (a.tipo.startsWith('puerta')) return _respondePuerta(a, i);
    switch (a.tipo) {
      case 'primavera':
        if (i == 1 && ciclo < ultimoInvierno) return esperaAnos();
        return i == 2 ? retirate() : '';
      case 'mordida' when p != null:
        if (i == 0) {
          medicina = max(0, medicina - 2);
          if (_pasa(_cura)) {
            p
              ..mordida = -1
              ..salud = 40;
            recuerda(p, 'Le salvaste la vida', apoyo: 30, animo: 12);
            _opinan((x) => x.con(p.id) > 40, 'Salvaste a ${p.nombre}', 12);
            return '${p.nombre} se salva.';
          }
          _opinan((x) => x.con(p.id) > 40, 'Intentaste salvar a ${p.nombre}', 5);
          sucede('cura', quien: p, salvo: (x) => x.con(p.id) > 40);
          return 'La herida de ${p.nombre} no mejora. Seguirá en cama hasta el final.';
        }
        if (i == 1) {
          p
            ..preso = 3
            ..destino = null;
          return 'Encierran a ${p.nombre} y ponen vigilancia.';
        }
        _destierra(p, hecho: 'fuera');
        return '${p.nombre} cruza la puerta sin mirar atrás.';
      case 'planton' when p != null:
        return _respondePlanton(i, p);
      case 'pillado' when p != null:
        p.fase = i == 0 ? 0 : 1;
        if (i == 0) {
          _carino(p, 45);
          recuerda(p, 'Le pillaste y no le castigaste', apoyo: 16, animo: 6);
          _opinan((x) => x != p && x.orden > .6, 'Perdonaste a quien aflojó el muro', -5);
          return 'Habláis hasta tarde. ${p.nombre} vuelve a poner los troncos con sus propias manos.';
        }
        if (i == 1) {
          _encierra(p);
          return '${p.nombre} pasa tres días sin salir.';
        }
        _destierra(p);
        return '${p.nombre} se va sin despedirse.';
      case 'pelea' when p != null && q != null:
        if (i == 0) {
          final bien = _pasa((p.animo + q.animo) / 170 + (p.con(q.id) + 50) / 200);
          _trato(p, q, bien ? 55 : -10);
          for (final x in [p, q]) {
            recuerda(x, bien ? 'Hizo las paces delante de ti' : 'Hablar no sirvió de nada', apoyo: bien ? 7 : -3, animo: bien ? 7 : -4);
          }
          return bien ? '${p.nombre} y ${q.nombre} se dan la mano.' : '${p.nombre} y ${q.nombre} salen peor que entraron.';
        }
        if (i == 3) {
          _encierra(p);
          _encierra(q);
          _opinan((x) => x.orden > .55, 'Pusiste orden en una pelea', 5);
          return 'Tres días de encierro para los dos.';
        }
        final (g, m) = i == 1 ? (p, q) : (q, p);
        recuerda(g, 'Te pusiste de su parte contra ${m.nombre}', apoyo: 13, animo: 5);
        recuerda(m, 'Diste la razón a ${g.nombre}', apoyo: -17, animo: -7, con: g.id);
        _trato(g, m, -20);
        return 'Das la razón a ${g.nombre}.';
      case 'robo' when p != null:
        _cumple(Ley.castigo, i);
        final hambre = p.hambre > 28;
        if (i == 0) {
          recuerda(p, 'Le perdonaste el robo', apoyo: 16);
          sucede('perdon', quien: p, marcas: {if (hambre) 'hambre'});
          return '${p.nombre} se va con un aviso.';
        }
        if (i == 1) {
          _encierra(p);
          sucede('encierro', quien: p, marcas: {if (hambre) 'hambre'}, salvo: (x) => x.con(p.id) > 40);
          return '${p.nombre} pasa tres días sin salir.';
        }
        _destierra(p, hecho: 'destierro');
        return '${p.nombre} se pierde entre los árboles.';
      case 'forasteros':
        _cumple(Ley.puertas, i);
        final n = a.dato ~/ 100, malo = a.dato % 100;
        if (i == 2) {
          sucede('cierra');
          return 'Se alejan por la nieve.';
        }
        final nuevos = _ids;
        for (var k = 0; k < n; k++) {
          final x = _nace(k == 2 ? 7.0 : 18.0 + z.nextInt(40), donde: const Punto(28, 41));
          for (final y in gente) {
            if (y != x) _trato(x, y, k > 0 && y.id >= x.id - k ? 35 : -5 + z.nextDouble() * 16 - (y.es(Rasgo.miedoso) ? 8 : 0));
          }
          recuerda(x, 'Le abriste la puerta en pleno invierno', apoyo: 20, animo: 8);
          x.apoyo = 65;
          if (i == 0 && malo < 30) x.enfermedad = 5;
          if (i == 1) x.preso = 3;
        }
        sucede('abre', ven: .3, marcas: {if (comida < gastoComida * 2) 'escasez'}, salvo: (x) => x.id >= nuevos);
        return i == 0 ? '${n == 1 ? 'Entra una persona' : 'Entran $n personas'}. Sois ${gente.length}.' : '${n == 1 ? 'Espera' : 'Esperan'} tres días aparte.';
      case 'oficio' when p != null:
        if (i == 0) {
          _coloca(p, p.prefiere!);
          return '${p.nombre} pasa a ${p.oficio!.nombre.toLowerCase()}.';
        }
        recuerda(p, 'Le negaste cambiar de trabajo', apoyo: -9, animo: -4);
        return '';
      case 'abuso' when p != null && q != null:
        if (i == 0) {
          for (final g in _guardias) {
            recuerda(g, 'Castigaste a ${p.nombre} delante de todos', apoyo: g == p ? -22 : -10);
          }
          recuerda(q, 'Hiciste justicia', apoyo: 18);
          sucede('justicia', quien: p, otro: q, ven: .3, salvo: (x) => x.oficio == Oficio.guardia);
          return '${p.nombre} pide perdón en la plaza.';
        }
        recuerda(q, 'Un guardia le golpeó y miraste a otro lado', apoyo: -28, animo: -12);
        sucede('silencio', quien: p, otro: q, ven: .12, salvo: (x) => x.oficio == Oficio.guardia);
        for (final g in _guardias) {
          recuerda(g, 'Cubriste a la guardia', apoyo: 8);
        }
        for (final x in adultos) {
          x.miedo = min(100, x.miedo + 8);
        }
        return 'Nadie vuelve a hablar del tema. En voz alta.';
      case 'plaga':
        if (i == 0) {
          for (final x in gente) {
            if (x.enferma) {
              x.preso = max(x.preso, 3);
              recuerda(x, 'Pasó la fiebre a solas', animo: -7, apoyo: -4);
            } else {
              x.inmune = max(x.inmune, dia + 5);
            }
          }
          return 'Los enfermos, aparte. Las familias se hablan a través de la tela.';
        }
        if (i == 1) {
          for (final x in gente) {
            if (_pasa(.6)) x.inmune = max(x.inmune, dia + 4);
            recuerda(x, 'Dos noches sin fuego por la fiebre', animo: -6);
          }
          return 'Dos noches sin fuego y sin canciones.';
        }
        _opinan((x) => x.orden > .5, 'No hiciste nada contra la fiebre', -7);
        return 'La vida sigue. La tos, también.';
      case 'eleccion':
        if (a.dato == 1) {
          marcas['mandato'] = dia;
          _opinan((x) => x.apoyo > 60, 'Celebró tu victoria', 4);
          return 'Ganas las elecciones.';
        }
        if (i == 0) {
          causa = Causa.urnas;
          final_ = 'Pierdes las elecciones el día ${cuando(dia)} y dejas el cargo. ${p?.nombre ?? 'Otra persona'} toma el mando de ${gente.length} personas vivas.';
          return final_!;
        }
        cambiaGobierno(Gobierno.dictadura);
        sucede('urnas', ven: .85);
        return 'No reconoces el resultado.';
      case 'trama' when p != null:
        if (i == 0) {
          _encierra(p);
          sucede('trama', quien: p, ven: .1, salvo: (x) => x.con(p.id) > 40);
          marcas['protesta'] = dia + 5;
          return 'De madrugada se llevan a ${p.nombre}.';
        }
        if (i == 1) {
          recuerda(p, 'Le escuchaste cuando pudiste encerrarle', apoyo: 20);
          return '${p.nombre} sale de tu casa pensando.';
        }
        return '';
      case 'protesta':
        final l = [for (final x in gente) if (x.rebelde) x];
        if (i == 0) {
          if (a.dato == -2) {
            comida = max(0, comida - gastoComida);
            for (final x in gente) {
              x.hambre = max(0, x.hambre - 40);
            }
          } else if (a.dato == -1) {
            gobierno != Gobierno.democracia ? cambiaGobierno(Gobierno.democracia) : marcas['eleccion'] = dia + 1;
          } else {
            _cambia(Ley.values[a.dato ~/ 10], a.dato % 10);
          }
          for (final x in l) {
            recuerda(x, 'Protestó y le hiciste caso', apoyo: 20, animo: 7);
            x.rebelde = false;
          }
          sucede('cede', ven: .4, salvo: l.contains);
          marcas['protesta'] = dia + 6;
          return 'Cedes. La plaza se vacía entre aplausos.';
        }
        if (i == 1) {
          var n = 0;
          for (final x in l) {
            if (_pasa(.2 + x.apoyo / 110 + apoyoReal / 400)) {
              recuerda(x, 'Saliste a dar la cara', apoyo: 13);
              x.rebelde = false;
              n++;
            }
          }
          marcas['aguante'] = dia + 2;
          return n == l.length ? 'Todos vuelven a casa.' : n == 0 ? 'No te dejan hablar.' : '$n de ${l.length} vuelven a casa.';
        }
        if (i == 2) return 'La plaza sigue llena.';
        final g = _guardias.where((x) => !x.rebelde && x.apoyo > 30).length;
        if (g == 0) return 'La guardia no se mueve. Te has quedado sin nadie que obedezca.';
        for (final x in l) {
          x.miedo = min(100, x.miedo + 28);
          recuerda(x, 'La guardia cargó contra la plaza', apoyo: -26, animo: -14);
          if (_pasa(.18 * g)) x.salud = max(5, x.salud - 30);
          if (_pasa(.3 + g * .1)) x.rebelde = false;
        }
        sucede('carga', ven: .5, salvo: (x) => l.contains(x) || x.oficio == Oficio.guardia);
        final cae = l.where((x) => x.salud < 45).toList();
        if (cae.isNotEmpty && _pasa(.12 * g)) {
          final m = _uno(cae);
          _muere(m, 'en la plaza, por orden tuya', culpa: true);
          return 'La plaza queda vacía. ${m.nombre} no se levanta.';
        }
        return 'La plaza queda vacía. Hay sangre en la nieve.';
    }
    return const {'visita', 'tributo', 'trueque', 'socorro'}.contains(a.tipo) || a.tipo.startsWith('camino_') ? _respondeFuera(a, i) : const {'fogata', 'vuelta', 'recelo', 'despedida'}.contains(a.tipo) || a.tipo.startsWith('sitio_') || a.tipo.startsWith('ajena_') ? _respondeViaje(a, i, p) : _respondePoder(a, i, p, q);
  }

  // ---------------------------------------------------------------- Guerra civil

  void _guerra() {
    disparos.removeWhere((d) => d.$4 < paso - 2);
    final l = [for (final p in gente) if (!p.menor && p.preso == 0 && p.hace == Hace.pelea) p], fuego = mejorArma;
    for (final p in [...l]) {
      if (!gente.contains(p)) continue;
      final e = [for (final q in l) if (gente.contains(q) && q.rebelde != p.rebelde && q.sitio.a(p.sitio) < 1.8) q];
      if (e.isEmpty || !_pasa(.1)) continue;
      final x = _uno(e), n = (p.rebelde ? 12 : 12 + 4 * min(3, fuego.dano)) * (.6 + z.nextDouble() * .8);
      disparos.add((p.sitio, x.sitio, p.rebelde ? Arma.palo : fuego, paso));
      x.salud -= n;
      if (x.salud <= 0) {
        _muere(x, 'a manos de ${p.nombre}');
      } else if (x.salud < 28 && _pasa(.5)) {
        // Hay quien suelta el palo.
        x.rebelde ? x.rebelde = false : x.oficio = null;
      }
    }
    final ellos = gente.where((p) => p.rebelde).length, tuyos = gente.where((p) => !p.rebelde && p.oficio == Oficio.guardia && p.preso == 0).length;
    if (ellos > 0 && tuyos > 0) return;
    guerra = false;
    marcas['guerra'] = dia;
    if (ellos > 0) {
      causa = Causa.levantamiento;
      final_ = 'El día ${cuando(dia)}, la aldea se levanta y te echa. ${switch (gobierno) { Gobierno.democracia => 'Ni los votos te salvaron.', Gobierno.dictadura => 'Mandabas sin votos.', Gobierno.comunismo => 'Lo hacen en nombre del pueblo, como tú.' }} Quedan ${gente.length} personas vivas.';
      cuenta(final_!, gordo: true);
      return;
    }
    for (final p in gente) {
      recuerda(p, 'La guerra dentro del muro', animo: -14, apoyo: -8);
      p
        ..destino = null
        ..miedo = min(100, p.miedo + 20);
    }
    marcas['protesta'] = dia + 7;
    cuenta('Tu guardia gana. Nadie lo celebra.', gordo: true);
  }

  // ---------------------------------------------------------------- Guardar

  Map<String, dynamic> aJson() => {
        'v': 8, 'ro': rollo.aJson(), 'cp': caso?.aJson(), 'ps': [for (final s in prioridades) s.name], 'cl': [for (final e in cola) e.aJson()], 'tj': tajo, if (brio != 1) 'mo': brio, 'tl': tala == null ? null : [tala!.x, tala!.y], 'pe': [for (final g in perdidos) g.aJson()], 'vj': [for (final v in ventajas) v.name], 'of': [for (final v in oferta) v.name], 'pg': plaga.name, 'pv': [for (final (m, n) in prevista) [m.name, n]], //
        'or': [for (final b in [bandera, bandera2]) b == null ? null : [b.x, b.y], [for (final (p, n) in fuegos) [p.x, p.y, n]]], 'tr': [trama.name, capitulo, pistas, diario], //
        'hc': [for (final h in hechos) h.aJson()], 'ar': {for (final e in arraigos.entries) e.key.name: (e.value * 10).round()}, 'ic': inicios, 'epoca': epoca.name, 'an': [for (final (c, t) in anales) [c, t]], 'lg': logros, 'rt': retirada, //
        'yo': yo.aJson(), 'au': ausencia?.aJson(), 'vt': visita?.aJson(), 'pm': [for (final x in promesas) x.aJson()], 'bi': [for (final b in bichos) b.aJson()], 'se': semilla, 'gi': terreno.giro, 'ef': [for (final s in Sector.values) esfuerzo[s]], 'rs': reserva, 'rd': radio, 'en': ensanche, 'ta': {for (final e in talados.entries) '${e.key}': e.value}, 'pi': [for (final (k, n) in pisadas.indexed) if (n > 5) ...[k, n]], 'hi': [for (final (c, m, g) in historia) [c, m, g]], 'lu': [for (final l in lugares) [l.sitio.name, l.x, l.y, l.queda]], 've': [for (final v in vecinas) v.aJson()], 'ep': [for (final e in expediciones) e.aJson()], 'mq': {for (final e in maquinas.entries) '${e.key}': e.value.name}, 'inv_': invierno.name, 'fa': [for (final f in facciones) f.aJson()], 'pl': plan?.aJson(), 'me': mentira, 'md': media, 'ex': exigencia, 'z': z.estado, 'g': gobierno.name, 'paso': paso, 'gente': [for (final p in gente) p.aJson()], 'zombis': [for (final x in zombis) [x.id, x.sitio.x, x.sitio.y, x.vida, x.tipo.name, if (x.prisa > 0 || x.vuelto) ...[x.prisa, x.vuelto]]], 'muro': [for (final t in muro) (t.vida * 1000).round() + 10000 * t.nivel],
        'casas': [for (final c in casas) [c.que.name, c.parcela, c.falta, c.nivel, c.total, c.futuro?.name, c.acopio]], 'tumbas': tumbas.length, 'leyes': {for (final e in leyes.entries) e.key.name: e.value}, 'inv': [for (final i in inventos) i.name], 'mira': mira.name, 'armas': {for (final e in armas.entries) e.key.name: e.value},
        'r': [comida, madera, hierro, medicina, saber, caza, _forja, piedra], 'as': [for (final a in asuntos) a.aJson()], 'al': [for (final x in pendientes) x.aJson()], 'ua': ultimoApuro, 'cr': [for (final (d, t, g) in cronica) [d, t, g]], 'gu': guerra, 'cf': causa.index, 'fin': final_, 'pr': primavera, 'ma': marcas, 'n': [muertos, bajas, _ids], 'hoy': hoy, 'ayer': ayer, //
      };
  factory Aldea.deJson(Map<String, dynamic> j) {
    // La versión 1 no tenía facciones ni inviernos: se sigue con el suave. La 2 no tenía mundo: se crea. En la 3 mandabas tú las obras.
    if (!const [1, 2, 3, 4, 5, 6, 7, 8].contains(j['v'])) throw const FormatException('Otra versión');
    final a = Aldea._(j['se'] as int? ?? j['mapa'] as int? ?? 1, Gobierno.values.byName(j['g'] as String), Invierno.values.asNameMap()[j['inv_']] ?? Invierno.suave, j['gi'] as int? ?? -1, j['z'] as int), r = [for (final x in j['r'] as List) (x as num).toDouble()], n = (j['n'] as List).cast<int>();
    Map<String, double> d(Object? m) => {for (final e in (m as Map).entries) e.key as String: (e.value as num).toDouble()};
    a.radio = j['rd'] as int? ?? 11;
    a.muro = a._anillo(a.radio);
    for (final (k, n) in (j['muro'] as List).cast<int>().indexed) {
      // Antes, los troncos dobles valían para todo el muro a la vez.
      a.muro[k]
        ..nivel = n >= 10000 ? n ~/ 10000 : (j['inv'] as List).contains('murallas') ? 2 : 1
        ..vida = n % 10000 / 1000;
    }
    a.caso = Caso.de(j['cp']);
    a.rollo = Rollo.de(j['ro']) ?? Rollo(((j['paso'] as int) + 8 * pasosPorHora) ~/ pasosPorHora + 24);
    a.pisadas = List.filled(lado * lado * 4, 0);
    final pi = (j['pi'] as List? ?? const []).cast<int>();
    for (var k = 0; k < pi.length; k += 2) {
      a.pisadas[pi[k]] = pi[k + 1];
    }
    if (j['pg'] case final String p) {
      Punto? b(int k) => j['or'][k] == null ? null : Punto((j['or'][k][0] as num).toDouble(), (j['or'][k][1] as num).toDouble());
      final t = j['tr'] as List;
      a
        ..plaga = Plaga.values.byName(p)
        ..prioridades = [for (final s in j['ps'] as List) Sector.values.byName(s as String)]
        ..cola = [for (final e in j['cl'] as List? ?? [if (j['pd'] != null) [j['pd'], (j['so'] as num?)?.toInt() ?? -1, -1, 0]]) Turno.de(e as List)]
        ..tajo = j['tj'] as int? ?? -1
        ..brio = j['mo'] as int? ?? 1
        ..tala = j['tl'] == null ? null : Punto(((j['tl'] as List)[0] as num).toDouble(), ((j['tl'] as List)[1] as num).toDouble())
        ..perdidos = [for (final g in j['pe'] as List) Perdidos.de(g as List)]
        ..ventajas = [for (final v in j['vj'] as List) ?Ventaja.values.asNameMap()[v]]
        ..oferta = [for (final v in j['of'] as List) ?Ventaja.values.asNameMap()[v]]
        ..prevista = [for (final x in (j['pv'] as List).cast<List<dynamic>>()) (Muerto.values.byName(x[0] as String), x[1] as int)]
        ..bandera = b(0)
        ..bandera2 = b(1)
        ..fuegos = [for (final f in (j['or'][2] as List).cast<List<dynamic>>()) (Punto((f[0] as num).toDouble(), (f[1] as num).toDouble()), f[2] as int)]
        ..trama = Trama.values.byName(t[0] as String)
        ..capitulo = t[1] as int
        ..pistas = (t[2] as Map).cast<String, int>()
        ..diario = (t[3] as List).cast<String>().toList();
    } else {
      // Hasta la versión 7 se empezaba con todo en pie y contra los muertos de siempre. La historia empieza ahora.
      a
        ..trama = Trama.values[a.semilla.abs() % 4]
        ..marcas['fundada'] = 0;
    }
    if (j['ef'] case final List<dynamic> l) a.esfuerzo = {for (final (k, x) in l.indexed) Sector.values[k]: x as int};
    a
      ..paso = j['paso'] as int
      ..gente = [for (final p in j['gente'] as List) Persona.de(p as Map<String, dynamic>)]
      ..zombis = [for (final x in (j['zombis'] as List).cast<List<dynamic>>()) Zombi(x[0] as int, Punto((x[1] as num).toDouble(), (x[2] as num).toDouble()), (x[3] as num).toDouble(), x.length > 4 ? Muerto.values.byName(x[4] as String) : Muerto.normal)..prisa = x.length > 5 ? x[5] as int : 0..vuelto = x.length > 5 && x[6] as bool]
      ..facciones = [for (final f in j['fa'] as List? ?? const []) Faccion.de(f as Map<String, dynamic>)]
      ..plan = j['pl'] == null ? null : Plan.de(j['pl'] as List)
      ..mentira = d(j['me'] ?? const {})
      ..media = d(j['md'] ?? const {})
      ..exigencia = (j['ex'] as num? ?? 0).toDouble()
      ..casas = [
        for (final c in (j['casas'] as List).cast<List<dynamic>>())
          Casa(Edificio.values.byName(c[0] as String), c[1] as int, max(0, (c[2] as num).toDouble()), c.length > 3 ? c[3] as int : null)
            ..acopio = c.length > 6 ? (c[6] as num).toDouble() : 1
            ..total = c.length > 4 ? (c[4] as num).toDouble() : Edificio.values.byName(c[0] as String).obra.toDouble()
            ..futuro = c.length > 5 ? Edificio.values.asNameMap()[c[5]] : null,
      ]
      ..reserva = j['rs'] as int? ?? 1
      ..ensanche = (j['en'] as num? ?? 0).toDouble()
      ..talados = {for (final e in (j['ta'] as Map? ?? const {}).entries) int.parse(e.key as String): e.value as int}
      ..historia = [for (final x in (j['hi'] as List? ?? const []).cast<List<dynamic>>()) (x[0] as int, x[1] as int, x[2] as int)]
      ..tumbas = [for (var t = 0; t < (j['tumbas'] as int); t++) a.terreno.tumba(t)]
      ..leyes = {for (final l in Ley.values) l: (j['leyes'] as Map)[l.name] as int? ?? l.alEmpezar}
      ..inventos = {for (final i in j['inv'] as List) Invento.values.byName(i as String)}
      ..mira = Rama.values.byName(j['mira'] as String)
      ..armas = {for (final e in (j['armas'] as Map).entries) Arma.values.byName(e.key as String): e.value as int}
      ..comida = r[0]
      ..madera = r[1]
      ..hierro = r[2]
      ..medicina = r[3]
      ..saber = r[4]
      ..caza = r[5]
      .._forja = r[6]
      ..piedra = r.length > 7 ? r[7] : 0
      ..asuntos = [for (final x in j['as'] as List) Asunto.de(x as Map<String, dynamic>)]
      ..pendientes = [for (final x in j['al'] as List? ?? const []) Pendiente.de(x as List)]
      ..ultimoApuro = j['ua'] as String? ?? ''
      ..cronica = [for (final x in (j['cr'] as List).cast<List<dynamic>>()) (x[0] as int, x[1] as String, x[2] as bool)]
      ..guerra = j['gu'] as bool
      ..final_ = j['fin'] as String?
      ..causa = Causa.values[j['cf'] as int? ?? (j['rt'] == true ? 1 : 0)]
      ..primavera = j['pr'] as bool
      ..muertos = n[0]
      ..bajas = n[1]
      .._ids = n[2]
      ..hoy = d(j['hoy'])
      ..ayer = d(j['ayer'])
      ..marcas.addAll((j['ma'] as Map).cast<String, int>());
    if (j['lu'] == null) {
      a._creaMundo();
    } else {
      a
        ..lugares = [for (final l in (j['lu'] as List).cast<List<dynamic>>()) Lugar(Sitio.values.byName(l[0] as String), (l[1] as num).toDouble(), (l[2] as num).toDouble(), (l[3] as num).toDouble())]
        ..vecinas = [for (final v in j['ve'] as List) Vecina.de(v as List)]
        ..expediciones = [for (final e in j['ep'] as List) Expedicion.de(e as Map<String, dynamic>)]
        ..maquinas = {for (final e in (j['mq'] as Map).entries) int.parse(e.key as String): Maquina.values.byName(e.value as String)};
    }
    if (j['ic'] case final List<dynamic> l) {
      a
        ..inicios = l.cast<int>().toList()
        ..hechos = [for (final h in j['hc'] as List) ?Hecho.lee_(h as List)]
        ..arraigos = {for (final e in (j['ar'] as Map).entries) Ley.values.byName(e.key as String): (e.value as int) / 10}
        ..epoca = Epoca.values.byName(j['epoca'] as String)
        ..anales = [for (final x in (j['an'] as List).cast<List<dynamic>>()) (x[0] as int, x[1] as String)]
        ..logros = (j['lg'] as Map).cast<String, int>()
        ..retirada = j['rt'] as bool;
    }
    if (j['yo'] == null) {
      // Hasta la versión 4 no estabas en el mapa, ni había animales.
      a._creaBichos();
    } else {
      a
        ..yo = Yo.de(j['yo'] as Map<String, dynamic>)
        ..promesas = [for (final x in j['pm'] as List) Promesa.de(x as List)]
        ..bichos = [for (final b in j['bi'] as List) Bicho.de(b as List)];
    }
    if (j['au'] case final Map<String, dynamic> x) a.ausencia = Ausencia.de(x);
    if (j['vt'] case final Map<String, dynamic> x) a.visita = Visita.de(a, x);
    if ((j['v'] as int) < 4) a._reparteCamas();
    a._corrillo();
    // Una partida de antes empieza a apuntar hoy, con lo que ya hay en pie.
    if (j['ro'] == null) a._anota();
    return a;
  }
}
