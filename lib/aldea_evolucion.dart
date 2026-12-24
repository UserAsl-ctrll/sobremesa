part of 'aldea_reglas.dart';

/// Lo que la aldea hace por su cuenta: quién trabaja en qué, qué se levanta, cómo crece el muro, quién vive dónde y qué bosque queda.
/// Quien gobierna solo reparte esfuerzo entre sectores y dice cuánta leña no se toca.

// ---------------------------------------------------------------- El terreno

/// Menos de 1, dentro del lago.
double lago(double x, double y) {
  final a = x * 8 - 50, b = y * 8 - 392, g = atan2(b, a);
  return sqrt(a * a * .8 + b * b * 1.5) / (78 + 9 * sin(g * 3 + 1) + 5 * sin(g * 7));
}

/// Los cerros: centro, radio y altura de cada escalón, en píxeles.
const _cerros = [(7.0, 4.5, 9.0, [11.0, 24.0, 38.0]), (21.0, 2.0, 3.8, [8.0, 15.0]), (3.0, 17.0, 3.6, [8.0, 14.0]), (54.0, 19.5, 3.4, [9.0])];

/// Lo alto que está el suelo.
double relieve(double x, double y) {
  var r = 0.0;
  for (final (cx, cy, radio, pasos) in _cerros) {
    final a = x - cx, b = y - cy, d = sqrt(a * a + b * b);
    if (d > radio + 1.2) continue;
    final g = atan2(b, a), t = d + .55 * sin(g * 3 + cx) + .3 * sin(g * 7 + cy);
    for (final (k, h) in pasos.indexed) {
      if (t < radio * (1 - k * .32)) r = max(r, h);
    }
  }
  return r;
}

final _bosques = <int, List<(double, double, int)>>{};

/// Dónde hay árboles (talla 0 a 4) y piedras (talla 9). Con talla -1 no hay nada: es un claro, y solo guarda el número.
/// El número de cada uno es su sitio en la lista, y va en las partidas guardadas: la lista no puede encoger.
List<(double, double, int)> bosqueDe(int semilla) => _bosques[semilla] ??= () {
      final z = Random(semilla), l = <(double, double, int)>[];
      for (var k = 0; k < 2800 && l.length < 330; k++) {
        final x = .6 + z.nextDouble() * (lado - 1.2), y = .6 + z.nextDouble() * (lado - 1.2), s = Punto(x, y), d = s.a(centro);
        if (x > 14.8 && x < 41.4 && y > 14.8 && y < 42.6) continue;
        if (lago(x, y) < 1.12 || s.a(const Punto(47, 8)) < 9 || s.a(const Punto(47, 47)) < 5.4 || s.a(cantera) < 3.6) continue;
        // Nunca justo delante de un cortado, que lo taparía.
        if (relieve(x, y) != relieve(x + .8, y + .8)) continue;
        if ((x - 28).abs() < 1.6 || (y - 27).abs() < 1.6 || l.any((o) => (o.$1 - x).abs() + (o.$2 - y).abs() < 1.1)) continue;
        // Más espeso cuanto más lejos.
        if (z.nextDouble() > (d - 11) / 15) continue;
        final t = z.nextInt(5);
        // Los árboles van a corros, con mucha nieve vacía entre medias.
        final corro = sin(x * .43 + semilla) + sin(y * .47 + semilla * 1.7) + sin((x + y) * .29 + semilla * .6);
        // A un lado del camino del sur, nada: por ahí se ve llegar a quien viene.
        final abierto = y > 38 && x > 28 && x < 37;
        l.add((x, y, abierto ? -1 : k % 17 == 0 ? (k % 3 == 0 ? 9 : -1) : corro > .25 || k % 9 == 0 ? t : -1));
      }
      return l;
    }();

/// El centro de cada cama, respecto al de la casa. De la séptima en adelante son literas de arriba.
const catres = [Punto(-.87, -1.05), Punto(-.87, -.35), Punto(-.87, .35), Punto(.82, -1.05), Punto(.82, -.35), Punto(.82, .35)];
const _catresTienda = [Punto(-.5, -.5), Punto(-.5, .2), Punto(.5, -.5), Punto(.5, .2)];

/// Lo que se compensa por el tiempo que se va en llevar la carga al almacén.
const viajes = 1.3;

/// Cuánto carga cada cual antes de volver.
double cupo(Oficio o) => switch (o) { Oficio.lenador => 6, Oficio.cazador => 5, Oficio.pescador || Oficio.cantero => 4, _ => 1e9 };

Punto _tumba(int n) => Punto(44.2 + (n % 5) * 1.6, 44.2 + n ~/ 5 * 1.8);

/// Algo que la aldea quiere hacer: una casa nueva, que una crezca o ensanchar el muro.
class Proyecto {
  Proyecto(this.nombre, this.peso, this.por, this.madera, this.piedra, this.obra, {this.que, this.casa, this.quien = -1});
  final String nombre, por;
  final double peso, obra;
  final int madera, piedra;
  final Edificio? que;
  final Casa? casa;
  int quien;
}

const _ancho = lado + 1, _lejos = 60000;
int _celda(Punto p) => p.y.round().clamp(0, lado) * _ancho + p.x.round().clamp(0, lado);

extension Evolucion on Aldea {
  // ---------------------------------------------------------------- El muro

  int get muroA => 28 - radio;
  int get muroB => 28 + radio;
  Punto get puertaSur => Punto(28, muroB.toDouble());
  bool dentro(Punto p) => p.x > muroA && p.x < muroB && p.y > muroA && p.y < muroB;

  /// La puerta que da a este lado del muro.
  Punto puertaDe(Punto p) => (p.x - 28).abs() > (p.y - 28).abs() ? Punto(p.x < 28 ? muroA.toDouble() : muroB.toDouble(), 28) : Punto(28, p.y < 28 ? muroA.toDouble() : muroB.toDouble());
  List<Tramo> _anillo(int r) {
    final a = 28.0 - r, b = 28.0 + r;
    return [
      for (var k = a; k <= b; k++) ...[
        Tramo(Punto(k, a)),
        Tramo(Punto(k, b)),
        if (k > a && k < b) ...[Tramo(Punto(a, k)), Tramo(Punto(b, k))],
      ],
    ];
  }

  /// Hasta dónde puede crecer el muro con lo que se sabe.
  int get muroPosible => !sabe(Invento.murallas) ? 1 : sabe(Invento.mortero) ? 3 : 2;
  Tramo? get _reforzable {
    if (madera - _apartada < 2) return null;
    final g = (marcas['flanco'] ?? 157) / 100, f = Punto(28 + cos(g) * radio, 28 + sin(g) * radio);
    Tramo? r;
    for (final t in muro) {
      if (t.nivel >= muroPosible || t.nivel == 2 && piedra < 1) continue;
      if (r == null || t.nivel * 40 + t.sitio.a(f) < r.nivel * 40 + r.sitio.a(f)) r = t;
    }
    return r;
  }

  void _ensancha() {
    radio = 14;
    muro = _anillo(radio);
    for (final (k, (x, y, _)) in bosqueDe(semilla).indexed) {
      if ((x - 28).abs() < radio + 2.6 && (y - 28).abs() < radio + 2.6) talados[k] = 99999;
    }
    cuenta('La aldea ya no cabía: el muro nuevo está en pie y hay sitio para catorce casas más.', gordo: true);
    for (final p in gente) {
      recuerda(p, 'Ensanchasteis el muro', animo: 6, apoyo: 3);
      p.destino = null;
    }
  }

  // ---------------------------------------------------------------- Quién hace qué

  void ajusta(Sector s, int n) {
    esfuerzo[s] = n.clamp(0, esfuerzos.length - 1);
    organiza();
  }

  static const _de = {
    Sector.comida: [Oficio.cazador, Oficio.pescador, Oficio.carnicero], Sector.calor: [Oficio.lenador], Sector.obras: [Oficio.constructor, Oficio.cantero], //
    Sector.defensa: [Oficio.guardia, Oficio.herrero], Sector.cuidados: [Oficio.sanador, Oficio.hogar], Sector.saber: [Oficio.inventor, Oficio.educador, Oficio.explorador],
  };
  List<Oficio> oficiosDe(Sector s) => _de[s]!;
  List<Persona> enSector(Sector s) => [for (final p in gente) if (p.oficio != null && _de[s]!.contains(p.oficio)) p];

  /// Cuántas manos tocan a cada oficio. La gente arrima el hombro donde aprieta, pero poco: lo demás es cosa de quien gobierna.
  Map<Oficio, int> _reparto(int manos) {
    final dias = comidaVista / max(1, gastoComida), m = maderaVista / max(1, gastoMadera), malos = gente.where((p) => p.enferma).length, hayObra = _obra != null || ensanche > 0 || meta != null || _reparable != null || _reforzable != null;
    final pide = {
      for (final s in Sector.values)
        s: s.parte * esfuerzos[esfuerzo[s]!].$2 * switch (s) {
              Sector.comida => dias < 2 ? 1.3 : dias > 9 ? .7 : 1,
              Sector.calor => m < 2 ? 1.4 : m > 14 ? .5 : 1,
              Sector.obras => hayObra ? 1 : .4,
              Sector.defensa => .85 + min(diaInv, 40) / 90,
              Sector.cuidados => malos > 3 ? 1.6 : 1,
              Sector.saber => 1,
            },
    };
    final suma = pide.values.fold(0.0, (a, b) => a + b), toca = <Sector, int>{};
    if (suma <= 0) return {};
    var quedan = manos;
    for (final s in Sector.values) {
      quedan -= toca[s] = (manos * pide[s]! / suma).floor();
    }
    double resto(Sector s) => manos * pide[s]! / suma - toca[s]!;
    for (; quedan > 0; quedan--) {
      final s = Sector.values.reduce((a, b) => resto(b) > resto(a) ? b : a);
      toca[s] = toca[s]! + 1;
    }
    final r = <Oficio, int>{};
    void da(Oficio o, int n) => r[o] = max(0, n);
    final c = toca[Sector.comida]!, carne = c > 5 ? 1 : 0, cazan = min(((c - carne) * ((marcas['veda'] ?? 0) > dia ? .15 : .5)).ceil(), (caza * 5).ceil());
    da(Oficio.carnicero, carne);
    da(Oficio.cazador, cazan);
    da(Oficio.pescador, c - carne - cazan);
    da(Oficio.lenador, toca[Sector.calor]!);
    final o = toca[Sector.obras]!, pican = piedra > (sabe(Invento.mortero) ? 110 : 50) ? 0 : hayObra && (_obra != null || _reparable != null || ensanche > 0) ? o ~/ 2 : (o + 1) ~/ 2;
    da(Oficio.cantero, pican);
    da(Oficio.constructor, o - pican);
    final d = toca[Sector.defensa]!, forja = d > 2 && mejorArma != Arma.palo && hierro >= mejorArma.hierro && (armas[mejorArma] ?? 0) < d + 2 ? 1 : 0;
    da(Oficio.herrero, forja);
    da(Oficio.guardia, d - forja);
    final k = toca[Sector.cuidados]!, sanan = malos == 0 && k > 1 ? 1 : (k / 2).ceil();
    da(Oficio.sanador, sanan);
    da(Oficio.hogar, k - sanan);
    final i = toca[Sector.saber]!, sale = i > 1 ? (i + 1) ~/ 3 : 0, educa = i > 2 && ley(Ley.menores) == 0 && gente.any((p) => p.menor) ? 1 : 0;
    da(Oficio.explorador, sale);
    da(Oficio.educador, educa);
    da(Oficio.inventor, i - sale - educa);
    return r;
  }

  /// La gente se reparte sola: quien mejor lo hace y a quien más le gusta. No toca a quien le diste tú el oficio.
  void organiza() {
    final toca = _reparto(gente.where((p) => p.oficio != null || _puede(p)).length);
    int quiere(Oficio o) => toca[o] ?? 0;
    for (final o in Oficio.values) {
      while (cuantos(o) > quiere(o) && pon(o, -1)) {}
    }
    for (final o in Oficio.values) {
      while (cuantos(o) < quiere(o) && pon(o, 1, enSilencio: true)) {}
    }
    // Cambios de puesto que convienen a los dos.
    double vale(Persona p, Oficio o) => p.sabe(o) + (p.prefiere == o ? .5 : 0);
    final l = [for (final p in gente) if (p.oficio != null && !p.fijo) p];
    for (final p in l) {
      for (final q in l) {
        final a = p.oficio!, b = q.oficio!;
        if (a == b || vale(p, b) + vale(q, a) - vale(p, a) - vale(q, b) < .3) continue;
        p.oficio = b;
        q.oficio = a;
      }
    }
  }

  // ---------------------------------------------------------------- Qué se levanta

  int _nivel(Edificio e) => casas.fold(0, (n, c) => c.que == e ? max(n, c.nivel) : n);

  /// Lo que ayuda un edificio según lo que ha crecido.
  double _poder(Edificio e) => const [0.0, 1.0, 1.3, 1.55][_nivel(e)];

  /// Lo que se pierde de la despensa, según dónde se guarde.
  double get _guarda => const [1.0, 1.0, .6, .35][_nivel(Edificio.almacen)];
  double get _apartada => reservas[reserva] * gastoMadera;

  /// La madera que se puede gastar en obras sin tocar la reserva.
  double get maderaLibre => max(0, madera - _apartada);

  /// Cada aldea tiene sus manías: con la misma necesidad, unas levantan una cosa y otras otra.
  double _gusto(Edificio e) => ((semilla * 31 + e.index * 977) * 2654435761 >> 9 & 1023) / 1023;
  int get _hueco {
    for (var k = 0; k < (radio > 11 ? parcelas.length : parcelasDentro); k++) {
      if (!casas.any((c) => c.parcela == k)) return k;
    }
    return -1;
  }

  /// Todo lo que se discute alrededor del fuego, de más a menos urgente.
  List<Proyecto> get proyectos {
    final l = <Proyecto>[], sin = alRaso.length, hueco = _hueco, dias = comidaVista / max(1, gastoComida), malos = gente.where((p) => p.enferma).length, menores = gente.where((p) => p.menor).length;
    final miedo = _media((p) => p.miedo), orden = _media((p) => p.orden), libertad = _media((p) => p.libertad);
    void nueva(Edificio e, double peso, String por) {
      if (hueco < 0 || casas.any((c) => c.que == e && !c.hecha)) return;
      final (m, p, o) = e.cuesta(1);
      l.add(Proyecto(e.nombre, peso + _gusto(e), por, m, p, o, que: e));
    }

    if (sin > 0) {
      nueva(Edificio.tienda, 6 + sin * .2, sin == 1 ? 'Hay alguien durmiendo al raso' : 'Hay $sin personas durmiendo al raso');
      nueva(Edificio.cabana, 5.6 + sin * .2, 'Con una cabaña dormirían ${min(6, sin)} bajo techo');
    }
    if (!hay(Edificio.taller)) nueva(Edificio.taller, 3 + libertad, 'Sin taller, inventar y forjar cuesta el doble');
    if (!hay(Edificio.torre)) nueva(Edificio.torre, 1.4 + miedo / 18 + orden + bajas / 60, 'De noche no se ve venir a nadie');
    if (!hay(Edificio.enfermeria)) nueva(Edificio.enfermeria, 1.5 + malos * .45, malos > 0 ? 'Hay ${malos == 1 ? 'una persona enferma' : '$malos personas enfermas'} y ningún sitio para curar' : 'Mejor tenerla antes de que haga falta');
    if (!hay(Edificio.escuela) && menores > 2) nueva(Edificio.escuela, 1 + menores * .22, '$menores menores pasan el día en la nieve');
    if (!hay(Edificio.huerto) && sabe(Invento.invernadero)) nueva(Edificio.huerto, dias < 4 ? 4.5 : 2.8, 'Ya sabéis cultivar en invierno');
    if (!hay(Edificio.calabozo) && ley(Ley.castigo) == 1) nueva(Edificio.calabozo, .6 + orden * 1.6, 'La ley dice encierro y no hay dónde');
    // Lo que ya hay, crece.
    final tope = !sabe(Invento.sierra) ? 1 : sabe(Invento.mortero) ? 3 : 2;
    for (final c in casas) {
      if (!c.hecha || c.enObra) continue;
      if (c.que == Edificio.tienda) {
        final (m, p, o) = Edificio.cabana.cuesta(1);
        l.add(Proyecto('Cabaña', 2.2 + diaInv / 20 + c.parcela * .001, 'Aquí ya nadie quiere vivir en una tienda', m, p, o, casa: c));
      } else if (c.nivel < min(tope, c.que.crece.length + 1)) {
        final (m, p, o) = c.que.cuesta(c.nivel + 1);
        final (peso, por) = switch (c.que) {
          Edificio.cabana => (gente.length > techo - 3 ? 3.2 : 1.5, 'Más camas en el mismo sitio'),
          Edificio.almacen => (dias > 5 ? 2.6 : 1.0, 'La comida se estropea y las ratas entran'),
          Edificio.taller => (1.8 + libertad, 'El taller se ha quedado pequeño'),
          Edificio.torre => (1 + miedo / 20, 'Desde más alto se dispara más lejos'),
          Edificio.enfermeria => (1 + malos * .4, 'No hay camas para tanta fiebre'),
          Edificio.huerto => (dias < 5 ? 3.0 : 1.6, 'Da de comer cada día sin salir del muro'),
          _ => (1.0 + menores * .12, 'Los pequeños aprenden más rápido con sitio'),
        };
        l.add(Proyecto(c.que.nombreEn(c.nivel + 1), peso + _gusto(c.que) - c.nivel * .5 - c.parcela * .001, por, m, p, o, casa: c));
      }
    }
    if (radio == 11 && ensanche <= 0 && (hueco < 0 || gente.length > 27 && casas.length > 12)) l.add(Proyecto('Muro más ancho', hueco < 0 ? 5 : 3.4, 'No cabe una casa más', 60, 0, 60));
    return l..sort((a, b) => b.peso.compareTo(a.peso));
  }

  bool _alcanza(Proyecto p) => maderaLibre >= p.madera && piedra >= p.piedra;

  /// Lo siguiente que quieren hacer, se pueda pagar o no. Nada, si ya hay una obra en marcha.
  Proyecto? get meta {
    if (_obra != null || ensanche > 0) return null;
    final l = proyectos;
    if (l.isEmpty) return null;
    // Si lo primero no se puede pagar y hay algo casi igual de urgente que sí, se hace eso.
    final p = _alcanza(l.first) ? l.first : l.firstWhere((x) => _alcanza(x) && x.peso > l.first.peso - .8, orElse: () => l.first);
    return p..quien = _autor(p);
  }

  /// Quién lo ha propuesto: a quien más le importa, y sabe contarlo.
  int _autor(Proyecto x) {
    final e = x.que ?? (x.casa?.que == Edificio.tienda ? Edificio.cabana : x.casa?.que);
    double pesa(Persona p) =>
        p.carisma +
        switch (e) {
          Edificio.tienda || Edificio.cabana => p.techo ? 0 : 2,
          Edificio.taller => p.oficio == Oficio.inventor || p.oficio == Oficio.herrero ? 2 : p.es(Rasgo.curioso) ? 1 : 0,
          Edificio.enfermeria => p.oficio == Oficio.sanador ? 2 : p.enferma ? 1 : 0,
          Edificio.escuela => p.oficio == Oficio.educador ? 2 : _hijos(p).any((h) => h.menor) ? 1.5 : 0,
          Edificio.almacen || Edificio.huerto => p.oficio == Oficio.carnicero || p.oficio == Oficio.hogar ? 1.5 : 0,
          _ => p.oficio == Oficio.guardia ? 1.5 : p.orden,
        };
    final l = adultos.toList();
    return l.isEmpty ? -1 : l.reduce((a, b) => pesa(b) > pesa(a) ? b : a).id;
  }

  /// Qué le falta a un proyecto para empezar, dicho en claro.
  String loQueFalta(Proyecto p) {
    final m = (p.madera - maderaLibre).ceil(), r = (p.piedra - piedra).ceil();
    if (m <= 0 && r <= 0) return 'Hay material para «${p.nombre.toLowerCase()}». Empiezan enseguida.';
    return 'Para «${p.nombre.toLowerCase()}» ${m + r == 1 ? 'falta' : 'faltan'} ${[if (m > 0) '$m de madera', if (r > 0) '$r de piedra'].join(' y ')}${m > 0 && madera >= p.madera ? ', o bajar la reserva de leña' : ''}.';
  }

  void _proyecta() {
    if (cuantos(Oficio.constructor) == 0) return;
    final p = meta;
    if (p == null || !_alcanza(p)) return;
    madera -= p.madera;
    piedra -= p.piedra;
    final quien = persona(p.quien);
    if (p.casa case final c?) {
      if (c.que == Edificio.tienda) c.futuro = Edificio.cabana;
      c
        ..falta = p.obra
        ..total = p.obra;
    } else if (p.que case final e?) {
      casas.add(Casa(e, _hueco, p.obra));
    } else {
      ensanche = p.obra;
    }
    marcas['autor'] = p.quien;
    cuenta('Empieza la obra: ${p.nombre.toLowerCase()}. ${quien == null ? '' : 'Lo pidió ${quien.nombre}. '}${p.por}.');
  }

  /// Un incendio o un sabotaje: se pierde un piso, o la casa entera.
  void _baja(Casa c) {
    c.nivel--;
    if (c.nivel == 0) {
      c
        ..total = c.que.obra.toDouble()
        ..falta = c.que.obra * .5;
    }
    _reparteCamas();
  }

  void _termina(Casa c) {
    c.falta = 0;
    if (c.futuro case final f?) {
      c
        ..que = f
        ..nivel = 1
        ..futuro = null;
    } else {
      c.nivel++;
    }
    cuenta('Terminada: ${c.nombre.toLowerCase()}.', gordo: true);
    if (persona(marcas['autor'] ?? -1) case final p?) recuerda(p, 'Se levantó lo que pidió: ${c.nombre.toLowerCase()}', animo: 8, apoyo: 4);
    _reparteCamas();
  }

  /// Lo que toca hacer ahora a quien construye: un agujero, la obra, el muro nuevo, un arreglo o reforzar.
  Object? _faenaObra(Persona p) {
    final roto = _reparable, pared = _reforzable;
    if (roto != null && roto.vida < .3) return roto;
    // Si hay más de una persona, una se queda con el muro.
    if (pared != null && ensanche <= 0 && _albaniles.length > 1 && _albaniles.last == p) return pared;
    return _obra ?? (ensanche > 0 ? 'ensanche' : roto ?? pared);
  }

  List<Persona> get _albaniles => [for (final p in gente) if (p.oficio == Oficio.constructor) p];

  Punto _sitioObra(Persona p) => switch (_faenaObra(p)) {
        final Casa c => Punto(c.sitio.x + const [-.8, .7, 2.0, 2.0][p.id % 4], c.sitio.y + const [2.0, 2.0, .7, -.7][p.id % 4]),
        final Tramo t => t.sitio.hacia(centro, 1).hacia(plaza, (p.id % 3) * .4),
        'ensanche' => _ronda(ensanche * .013 + p.id * .03, 14, -1.2),
        _ => _cerca(despensa, 1.2),
      };

  void _construye(Persona p, double n) {
    // Cada poco va al almacén a por tablas.
    if (p.lleva == 'va') {
      p
        ..lleva = 'tabla'
        ..destino = null;
      return;
    }
    if (p.lleva == 'tabla') p.lleva = '';
    if (p.faena % 20 == 19) {
      p
        ..lleva = 'va'
        ..destino = null;
      return;
    }
    switch (_faenaObra(p)) {
      case final Casa c:
        if (c.sitio.a(p.sitio) > 2.8) return p.destino = null;
        c.falta -= n;
        if (c.falta <= 0) _termina(c);
      case final Tramo t:
        if (t.sitio.a(p.sitio) > 2.6) return p.destino = null;
        if (t.vida < .7) {
          if (madera <= 0) return;
          t.vida = min(1, t.vida + n * .32);
          madera = max(0, madera - n * .12);
        } else if (_pasa(n * 1.1)) {
          t.nivel == 2 ? piedra = max(0, piedra - 1) : madera = max(0, madera - .7);
          t
            ..nivel += 1
            ..vida = 1;
          if (muro.every((x) => x.nivel >= t.nivel) && _toca('muro${t.nivel}', 999)) cuenta(t.nivel == 2 ? 'La empalizada doble rodea toda la aldea.' : 'La muralla de piedra está acabada.', gordo: true);
        }
      case 'ensanche':
        ensanche = max(0, ensanche - n);
        if (p.faena % 6 == 0) p.destino = null;
        if (ensanche <= 0) zombis.isEmpty ? _ensancha() : ensanche = .1;
      default:
        p.destino = null;
    }
    if (p.hace == Hace.trabaja && _faenaObra(p) == null) p.destino = null;
  }

  // ---------------------------------------------------------------- Cuánto ha crecido

  int get desarrollo {
    final m = muro.fold(0, (n, t) => n + t.nivel - 1) / muro.length;
    return casas.fold(0, (n, c) => n + (c.que == Edificio.hoguera ? 0 : c.que == Edificio.tienda ? c.nivel : c.nivel * 2)) + (m * 5).round() + (radio > 11 ? 5 : 0);
  }

  Etapa get etapa => Etapa.values.lastWhere((e) => e.index == 0 || desarrollo >= e.desde || (marcas['etapa'] ?? 0) >= e.index);

  void _crece() {
    if (etapa.index > (marcas['etapa'] ?? 0)) {
      marcas['etapa'] = etapa.index;
      cuenta(switch (etapa) {
        Etapa.aldea => 'Ya no es un campamento. Esto es una aldea.',
        Etapa.pueblo => 'Hay calles, humo en las chimeneas y vecinos que se quejan. Ya es un pueblo.',
        _ => 'Piedra, tejas y un muro que impone. Ya es una villa.',
      }, gordo: true);
      for (final p in gente) {
        recuerda(p, 'Visteis crecer la aldea', animo: 9, apoyo: 5);
        _globo(p, 'fiesta', 4);
      }
    }
    // Los caminos que nadie pisa se borran. El bosque vuelve, despacio.
    for (var k = 0; k < pisadas.length; k++) {
      if (pisadas[k] > 0) pisadas[k] = (pisadas[k] * .93).floor();
    }
    talados.removeWhere((_, d) => dia - d > 30);
  }

  void _pisa(Punto p) {
    final x = (p.x * 2).floor(), y = (p.y * 2).floor();
    if (x < 0 || y < 0 || x >= lado * 2 || y >= lado * 2) return;
    final k = y * lado * 2 + x;
    if (pisadas[k] < 250) pisadas[k] += 2;
  }

  // ---------------------------------------------------------------- Dónde vive cada cual

  /// Quienes no tienen casa.
  List<Persona> get alRaso => [for (final p in gente) if (p.hogar < 0) p];

  /// Las familias van juntas y primero las que tienen menores; luego, el resto. Quien no cabe duerme junto al fuego.
  void _reparteCamas() {
    final l = [for (final c in casas) if (c.camas > 0) c]..sort((a, b) => b.camas != a.camas ? b.camas - a.camas : a.parcela - b.parcela), libres = {for (final c in l) c: c.camas}, familias = <int, List<Persona>>{};
    for (final p in gente) {
      (familias[[p.id, if (p.pareja >= 0) p.pareja, ...p.padres].reduce(min)] ??= []).add(p);
    }
    final orden = familias.entries.toList()
      ..sort((a, b) {
        final x = a.value.any((p) => p.menor) ? 0 : 1, y = b.value.any((p) => p.menor) ? 0 : 1;
        return x != y ? x - y : a.key - b.key;
      });
    for (final f in orden) {
      final junta = l.where((c) => libres[c]! >= f.value.length).firstOrNull;
      for (final p in f.value) {
        final c = junta ?? l.where((c) => libres[c]! > 0).firstOrNull;
        if (c == null) {
          p
            ..hogar = -1
            ..plaza = -1;
          continue;
        }
        p
          ..hogar = c.parcela
          ..plaza = c.camas - libres[c]!;
        libres[c] = libres[c]! - 1;
      }
    }
    for (final p in gente) {
      if (p.hace == Hace.duerme) p.destino = null;
    }
  }

  Casa? casaDe(Persona p) => p.hogar < 0 ? null : casas.where((c) => c.parcela == p.hogar && c.hecha).firstOrNull;

  /// La cama de cada cual, o su hueco junto al fuego.
  Punto camaDe(Persona p) {
    final c = casaDe(p);
    if (c == null) {
      final l = alRaso, g = .5 + max(0, l.indexOf(p)) * 2 * pi / max(7, l.length);
      return Punto(28 + cos(g) * 2.3, 27.7 + sin(g) * 2.3);
    }
    final d = c.que == Edificio.tienda ? _catresTienda[p.plaza % 4] : catres[p.plaza % 6];
    return Punto(c.sitio.x + d.x, c.sitio.y + d.y);
  }

  /// Quien está peor tiene cama en la enfermería.
  Punto? _camilla(Persona p) {
    final c = _casa(Edificio.enfermeria);
    if (c == null) return null;
    final n = [for (final q in gente) if (q.hace == Hace.cama) q].indexOf(p);
    return n < 0 || n >= min(6, 3 + c.nivel) ? null : Punto(c.sitio.x + catres[n].x, c.sitio.y + catres[n].y);
  }

  // ---------------------------------------------------------------- Dónde se trabaja

  /// Un punto del perímetro: `t` da la vuelta de 0 a 1 y `d` es lo que se mete hacia dentro.
  Punto _ronda(double t, int r, double d) {
    final u = (t % 1) * 4, f = u % 1, a = 28 - r + d, b = 28 + r - d, k = a + (b - a) * f;
    return switch (u.floor()) { 0 => Punto(k, a), 1 => Punto(b, k), 2 => Punto(b - (k - a), b), _ => Punto(a, b - (k - a)) };
  }

  Punto _tajo(Persona p) {
    final n = p.id;
    switch (p.oficio!) {
      case Oficio.cazador:
        return _claro(_monte(n * 1.7 + dia + p.faena ~/ 14 * .31));
      case Oficio.lenador:
        p.arbol = _arbolPara(p);
        if (p.arbol < 0) return _monte(n * .9 + dia ~/ 3, radio + 5);
        final (x, y, _) = bosqueDe(semilla)[p.arbol];
        return Punto(x - .35, y + .75);
      case Oficio.pescador:
        final k = [for (final q in gente) if (q.oficio == Oficio.pescador) q].indexOf(p);
        return sabe(Invento.barca) ? Punto(5.4 + k % 3 * 2.6, 45.6 + k ~/ 3 * 2.4 + k % 3 * .8) : _orilla(k);
      case Oficio.explorador:
        // Rebusca por delante de la ruina, un rato en cada sitio.
        return _claro(const [Punto(44.6, 16.3), Punto(48.2, 15.2), Punto(51.2, 14.9), Punto(41.4, 5.6), Punto(53.6, 14.8)][(n + paso ~/ 20) % 5]);
      case Oficio.cantero:
        final g = .16 + n % 5 * .16;
        return Punto(7 + cos(g) * 10, 4.5 + sin(g) * 10);
      case Oficio.constructor:
        return p.lleva == 'va' ? _cerca(despensa, .6) : _sitioObra(p);
      case Oficio.guardia:
        return _ronda(n * .37 + paso ~/ pasosPorHora * .045, radio, 1.2);
      case Oficio.herrero || Oficio.inventor:
        return _ante(Edificio.taller, p);
      case Oficio.sanador:
        final c = _casa(Edificio.enfermeria), malo = gente.where((q) => q.hace == Hace.cama).firstOrNull;
        return malo == null || c == null ? _ante(Edificio.enfermeria, p) : Punto(c.sitio.x + n % 3 * .3 - .1, c.sitio.y - .3 + n % 2 * .6);
      case Oficio.educador:
        final c = _casa(Edificio.escuela);
        return c == null ? const Punto(25.4, 33.4) : Punto(c.sitio.x - .2, c.sitio.y - 1);
      case Oficio.carnicero:
        return Punto(33.9 + n % 2 * .5, 27.6);
      case Oficio.hogar:
        return const [Punto(26.8, 30.2), Punto(27.7, 31.5), Punto(27.7, 29.2)][n % 3];
    }
  }

  Punto _pupitre(Persona p) {
    final c = _casa(Edificio.escuela), k = [for (final q in gente) if (q.hace == Hace.escuela) q].indexOf(p);
    return c == null ? Punto(24.4 + k % 4 * .8, 34.4 + k ~/ 4 * .8) : Punto(c.sitio.x - .7 + k % 2, c.sitio.y - .1 + k ~/ 2 % 2 * .9);
  }

  /// Los pequeños corren por la plaza.
  Punto _juego(Persona p) => _cerca(const Punto(30.4, 33.2), 1.7);
  Punto _monte(double giro, [double r = 19]) {
    // Un arco que evita el lago.
    final a = -2.5 + giro * 2.4 % 3.6;
    return Punto((28 + cos(a) * r).clamp(3, 53), (28 + sin(a) * r).clamp(3, 53));
  }

  /// La orilla del lago, a sitio por persona.
  Punto _orilla(int k) {
    final g = -1.35 + k % 6 * .36;
    var d = 3.0 + k ~/ 6;
    while (lago(6.25 + cos(g) * d, 49 + sin(g) * d) < 1.1) {
      d += .25;
    }
    return Punto(6.25 + cos(g) * d, 49 + sin(g) * d);
  }

  static final _claros = <(int, int, int), Punto>{};

  /// El hueco más cercano desde el que se ve bien a alguien, sin un árbol delante.
  Punto _claro(Punto p) => _claros[(semilla, (p.x * 4).round(), (p.y * 4).round())] ??= () {
        bool tapa(Punto q) => bosqueDe(semilla).any((t) {
              final (x, y, talla) = t;
              if (talla < 0) return false;
              final cerca = x + y - q.x - q.y;
              return cerca > -.6 && cerca < 8 && (x - y - q.x + q.y).abs() < 1.9;
            });
        for (var k = 0; k < 40; k++) {
          final g = k * 2.4, q = Punto((p.x + cos(g) * k * .13).clamp(2, 54), (p.y + sin(g) * k * .13).clamp(2, 54));
          if (!tapa(q) && lago(q.x, q.y) > 1.1 && relieve(q.x, q.y) == 0) return q;
        }
        return p;
      }();

  /// El árbol en pie más a mano que no esté cortando nadie.
  int _arbolPara(Persona p) {
    final l = bosqueDe(semilla), otros = {for (final q in gente) if (q != p && q.oficio == Oficio.lenador) q.arbol};
    if (p.arbol >= 0 && !talados.containsKey(p.arbol)) return p.arbol;
    // Cada cual tira hacia su lado del bosque.
    final g = p.id * 2.4, suyo = Punto(28 + cos(g) * 17, 28 + sin(g) * 17);
    var r = -1;
    var mejor = 1e9;
    for (final (k, (x, y, t)) in l.indexed) {
      if (t < 0 || t == 9 || talados.containsKey(k) || otros.contains(k) || relieve(x, y) > 0) continue;
      final s = Punto(x, y), d = s.a(centro) + .45 * s.a(suyo) - (hachazos[k] ?? 0);
      if (d < mejor) {
        mejor = d;
        r = k;
      }
    }
    return r;
  }

  void _hachazo(Persona p, double n) {
    final k = p.arbol;
    if (k < 0) return;
    final x = hachazos.update(k, (v) => v + n, ifAbsent: () => n);
    if (x < 9 + 3 * bosqueDe(semilla)[k].$3) return;
    hachazos.remove(k);
    talados[k] = dia;
    caidas
      ..removeWhere((c) => c.$2 < paso - 20)
      ..add((k, paso));
    p
      ..arbol = -1
      ..destino = null;
  }

  void _carga(Persona p, String k, double x) {
    if (p.lleva != k && p.carga > 0) _almacena(p);
    p
      ..lleva = k
      ..carga += x;
    if (p.carga >= cupo(p.oficio!)) p.destino = null;
  }

  void _almacena(Persona p) {
    final x = p.carga;
    switch (p.lleva) {
      case 'comida':
        comida += x;
      case 'madera':
        madera += x;
      case 'piedra':
        piedra += x;
    }
    _entra(p.lleva, x);
    p
      ..carga = 0
      ..lleva = '';
  }

  /// Al llegar al almacén, suelta lo que traía.
  void _deja(Persona p) {
    if (p.hace != Hace.entrega && !(p.hace == Hace.trabaja && p.oficio != null && p.carga >= cupo(p.oficio!)) || p.sitio.a(despensa) > 1.3) return;
    _almacena(p);
    p.destino = null;
  }

  // ---------------------------------------------------------------- Por dónde se anda

  /// Qué hay en cada casilla: 0, paso libre; 1, muro; 2, agua; 3, cortado; de 4 en adelante, una casa.
  List<int> _suelo() {
    final r = List.filled(_ancho * _ancho, 0);
    for (var y = 0; y < _ancho; y++) {
      for (var x = 0; x < _ancho; x++) {
        r[y * _ancho + x] = lago(x.toDouble(), y.toDouble()) < 1 ? 2 : relieve(x.toDouble(), y.toDouble()) > 0 ? 3 : 0;
      }
    }
    for (final t in muro) {
      if ((t.sitio.x - 28).abs() > 1 && (t.sitio.y - 28).abs() > 1) r[_celda(t.sitio)] = 1;
    }
    for (final c in casas) {
      final m = c.que == Edificio.hoguera ? .6 : c.que == Edificio.tienda ? .9 : 1.4, o = c.sitio;
      for (var y = (o.y - m).ceil(); y <= o.y + m; y++) {
        for (var x = (o.x - m).ceil(); x <= o.x + m; x++) {
          r[y * _ancho + x] = 4 + c.parcela;
        }
      }
    }
    return r;
  }

  void _mideSuelo() {
    final firma = casas.fold(radio, (n, c) => (n * 31 + c.parcela * 16 + c.que.index) & 0xFFFFFFF);
    if (firma == _firmaSuelo) return;
    _firmaSuelo = firma;
    _campos.clear();
    suelo = _suelo();
  }

  /// Lo que falta hasta un sitio desde cada casilla. De las casas se entra y se sale por delante.
  /// Se deja de calcular en cuanto llega a `desde`; si luego hace falta más lejos, se rehace.
  List<int> _campo(Punto d, Punto desde) {
    final meta = _celda(d), fin = _celda(desde);
    if (_campos[meta] case final c? when c[fin] < _lejos) return c;
    if (_campos.length > 220) _campos.clear();
    final r = Uint16List(_ancho * _ancho)..fillRange(0, _ancho * _ancho, _lejos), cola = [meta], suyo = suelo[meta];
    r[meta] = 0;
    for (var i = 0; i < cola.length; i++) {
      final c = cola[i], x = c % _ancho, y = c ~/ _ancho, q = suelo[c];
      if (r[c] > r[fin] + 14) break;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final nx = x + dx, ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= _ancho || ny >= _ancho) continue;
          final n = ny * _ancho + nx, s = suelo[n];
          // Se pisa lo libre, y lo ocupado solo si es de donde se viene o a donde se va.
          if (q != 0 && s != q && !(q == suyo && s == 0 && (q < 4 || dy > 0 || suelo[min(ny + 1, _ancho - 1) * _ancho + nx] != q && dy >= 0))) continue;
          final v = r[c] + (dx != 0 && dy != 0 ? 7 : 5);
          if (v >= r[n]) continue;
          r[n] = v;
          cola.add(n);
        }
      }
    }
    return _campos[meta] = r;
  }

  bool _derecho(Punto s, Punto d) {
    final n = (s.a(d) * 2.5).ceil();
    for (var k = 1; k < n; k++) {
      if (suelo[_celda(Punto(s.x + (d.x - s.x) * k / n, s.y + (d.y - s.y) * k / n))] != 0) return false;
    }
    return true;
  }

  /// Un paso hacia un sitio, por donde se puede pasar.
  Punto _camina(Punto s, Punto d, double paso) {
    _mideSuelo();
    if (_derecho(s, d)) return s.hacia(d, paso);
    final c = _campo(d, s);
    while (paso > .01) {
      final aqui = _celda(s);
      if (c[aqui] <= 7 || _derecho(s, d)) return s.hacia(d, paso);
      var mejor = aqui;
      final x = aqui % _ancho, y = aqui ~/ _ancho;
      for (var k = 0; k < 9; k++) {
        final nx = x + k % 3 - 1, ny = y + k ~/ 3 - 1;
        if (nx < 0 || ny < 0 || nx >= _ancho || ny >= _ancho) continue;
        final n = ny * _ancho + nx;
        if (c[n] < c[mejor]) mejor = n;
      }
      if (mejor == aqui) return s.hacia(d, paso);
      final q = Punto((mejor % _ancho).toDouble(), (mejor ~/ _ancho).toDouble()), l = s.a(q);
      if (l >= paso) return s.hacia(q, paso);
      s = q;
      paso -= l;
    }
    return s;
  }
}
