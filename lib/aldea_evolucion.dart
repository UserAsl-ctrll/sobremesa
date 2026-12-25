part of 'aldea_reglas.dart';

/// Lo que la aldea hace por su cuenta: quién trabaja en qué, qué se levanta, cómo crece el muro, quién vive dónde y qué bosque queda.
/// Quien gobierna solo reparte esfuerzo entre sectores y dice cuánta leña no se toca.

/// El centro de cada cama, respecto al de la casa. De la séptima en adelante son literas de arriba.
const catres = [Punto(-.87, -1.05), Punto(-.87, -.35), Punto(-.87, .35), Punto(.82, -1.05), Punto(.82, -.35), Punto(.82, .35)];
const _catresTienda = [Punto(-.5, -.5), Punto(-.5, .2), Punto(.5, -.5), Punto(.5, .2)];

/// Lo que se compensa por el tiempo que se va en llevar la carga al almacén. Es la perilla de cuánto da cada trabajo.
double viajes(Oficio o) => switch (o) { Oficio.lenador => 1.15, Oficio.cantero => .75, _ => .8 };

/// Cuánto carga cada cual antes de volver.
double cupo(Oficio o) => switch (o) { Oficio.lenador => 9, Oficio.cazador => 7.5, Oficio.pescador || Oficio.cantero => 6, _ => 1e9 };

/// Algo que la aldea quiere hacer: una casa nueva, que una crezca o ensanchar el muro.
class Proyecto {
  Proyecto(this.nombre, this.peso, this.por, this.madera, this.piedra, this.obra, {this.que, this.casa, this.muro = false, this.quien = -1});
  final String nombre, por;
  final double peso, obra;
  final int madera, piedra;
  final Edificio? que;
  final Casa? casa;

  /// No es una casa sino el muro: cerrarlo, mientras se funda, o reforzarlo. Se paga tronco a tronco.
  final bool muro;
  int quien;

  /// Siempre la misma para la misma obra: sirve para pedirla y para guardarla.
  String get clave => muro ? 'muro' : casa != null ? 'crece_${casa!.parcela}' : que != null ? 'nueva_${que!.name}' : 'ensanche';

  /// Lo que da, con números.
  String get efecto {
    if (muro) return madera > 0 ? 'Cada tramo reforzado aguanta el doble de golpes' : 'Sin huecos, tardan media noche en entrar';
    final n = casa == null || casa!.que == Edificio.tienda ? 1 : casa!.nivel + 1;
    return switch (que ?? (casa?.que == Edificio.tienda ? Edificio.cabana : casa?.que)) {
      Edificio.hoguera => 'Calor para todo el mundo',
      Edificio.almacen => const ['La comida se estropea la mitad', 'Se pierde un 40 % menos de comida', 'Se pierde un 65 % menos de comida'][n - 1],
      Edificio.tienda => '4 camas',
      Edificio.cabana => casa == null ? '6 camas calientes' : n == 1 ? '2 camas más, y calientes' : n == 2 ? '2 camas más' : '4 camas más',
      Edificio.taller => 'Inventar y forjar, ${const ['el doble', 'un 14 % más', 'otro 11 % más'][n - 1]} de rápido',
      Edificio.enfermeria => n == 1 ? 'Se atiende a 3 más al día, y un 25 % menos de contagios' : 'Se atiende a 2 más al día',
      Edificio.escuela => 'Los menores aprenden un ${const [70, 91, 108][n - 1]} % más rápido',
      Edificio.torre => 'La guardia alcanza ${const ['una casilla y media', 'media casilla', 'media casilla'][n - 1]} más',
      Edificio.huerto => '3 raciones más cada día, sin salir',
      Edificio.calabozo => 'Encerrar a alguien impone el doble',
      null => 'Sitio para 14 casas más',
    };
  }
}

/// Hasta dónde llega una zona de tala.
const zonaTala = 3.6;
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
    cola.removeWhere((e) => e.clave == 'ensanche');
    muro = _anillo(radio);
    for (final (k, (x, y, _)) in terreno.bosque.indexed) {
      if ((x - 28).abs() < radio + 2.6 && (y - 28).abs() < radio + 2.6) talados[k] = 99999;
    }
    _rueda(Toma.muro, 'La aldea ya no cabe. Muro nuevo, y más grande.');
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
        // Lo que has puesto en primer lugar tira un poco más que lo segundo. Mientras se funda, casi todo va a las obras.
        s: s.parte * esfuerzos[esfuerzo[s]!].$2 * (prioridades.firstOrNull == s ? 1.25 : 1) * (fundando ? const [1.0, 1.0, 3.2, .45, .4, 0.0][s.index] : 1) * switch (s) {
              Sector.comida => dias < 2 ? 1.3 : dias > 9 ? .7 : 1,
              Sector.calor => m < 2 ? 1.4 : m > 14 ? .5 : 1,
              Sector.obras => (hayObra ? 1 : .4) * (hayObra ? manosObra[brio].$2 : 1),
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
    // Mientras se funda hacen falta troncos, no piedras.
    final o = toca[Sector.obras]!, pican = fundando || piedra > (sabe(Invento.mortero) ? 110 : 50) ? 0 : brio == 2 ? o ~/ 4 : hayObra && (_obra != null || _reparable != null || ensanche > 0) ? o ~/ 2 : (o + 1) ~/ 2;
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
    double vale(Persona p, Oficio o) => p.sabe(o) + (p.prefiere == o ? .5 : 0) + _querencia(p, o);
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
  double get _guarda => const [1.8, 1.0, .6, .35][_nivel(Edificio.almacen)];
  double get _apartada => (fundando ? min(1, reserva) * .5 : reservas[reserva]) * gastoMadera;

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
    if (fundando) return _fundacionales;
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
    if (!hay(Edificio.almacen)) nueva(Edificio.almacen, 6, 'La comida se estropea');
    if (!hay(Edificio.taller)) nueva(Edificio.taller, 3 + libertad, 'Sin taller, inventar y forjar cuesta el doble');
    if (!hay(Edificio.torre)) nueva(Edificio.torre, 1.4 + miedo / 18 + orden + bajas / 60, 'De noche no se ve venir a nadie');
    if (!hay(Edificio.enfermeria)) nueva(Edificio.enfermeria, 1.5 + malos * .45, malos > 0 ? 'Hay ${malos == 1 ? 'una persona enferma' : '$malos personas enfermas'} y ningún sitio para curar' : 'Mejor tenerla antes de que haga falta');
    if (!hay(Edificio.escuela) && menores > 2) nueva(Edificio.escuela, 1 + menores * .22, '$menores menores pasan el día en la nieve');
    if (!hay(Edificio.huerto) && (sabe(Invento.invernadero) || tiene(Ventaja.semillas))) nueva(Edificio.huerto, dias < 4 ? 4.5 : 2.8, 'Ya sabéis cultivar en invierno');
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
    final flojos = muro.where((t) => t.nivel < muroPosible).length;
    if (flojos > 0) l.add(Proyecto(muroPosible == 2 ? 'Doblar la empalizada' : 'Muralla de piedra', 1.2 + miedo / 40, muroPosible == 2 ? 'Un solo tronco no va a bastar siempre' : 'La madera se rompe. La piedra, menos', muroPosible == 2 ? (flojos * .7).ceil() : 0, muroPosible == 2 ? 0 : flojos, 0, muro: true));
    if (radio == 11 && ensanche <= 0 && (hueco < 0 || gente.length > 27 && casas.length > 12)) l.add(Proyecto('Muro más ancho', hueco < 0 ? 5 : 3.4, 'No cabe una casa más', 60, 0, 60));
    return l..sort((a, b) => b.peso.compareTo(a.peso));
  }

  bool _alcanza(Proyecto p) => p.muro || maderaLibre >= p.madera && piedra >= p.piedra;
  bool alcanza(Proyecto p) => _alcanza(p);

  /// Lo que se puede pedir ahora: lo más sensato primero, sin repetir, se pueda pagar o no.
  List<Proyecto> get opcionesObra {
    final vistos = <String>{}, l = [for (final p in proyectos) if (vistos.add(p.nombre)) p], r = l.take(6).toList();
    // El muro siempre está entre lo que se puede elegir.
    final m = l.where((p) => p.muro).firstOrNull;
    if (m != null && !r.contains(m)) r.last = m;
    return r;
  }

  /// Las parcelas libres, de dentro a fuera.
  List<int> get solares => [for (var k = 0; k < (radio > 11 ? parcelas.length : parcelasDentro); k++) if (!casas.any((c) => c.parcela == k)) k];

  /// A cuánto del fuego vive alguien, si tiene casa.
  double? _viveA(Persona p) => p.hogar < 0 ? null : parcelas[p.hogar].a(centro);

  /// Lo que cambia por hacerlo ahí, dicho en claro. El camino al almacén se nota solo: es lo que tardan en acarrear.
  String porSitio(Edificio e, int k) {
    final d = parcelas[k].a(centro), lleva = parcelas[k].a(despensa);
    return switch (e) {
      Edificio.tienda || Edificio.cabana => d < 6.2 ? 'Junto al fuego: quien viva aquí estará más a gusto' : d > 10.4 ? 'Pegado al muro: quien viva aquí dormirá peor' : lleva < 9 ? 'Cerca del almacén: se levanta antes' : 'Lejos del almacén: se tarda más en acarrear',
      Edificio.torre => d > 10.4 ? 'Junto al muro: la guardia alcanza media casilla más' : 'Lejos del muro: desde el borde se dispara mejor',
      _ => lleva < 9 ? 'Cerca del almacén: se levanta antes' : 'Lejos del almacén: se tarda más en acarrear',
    };
  }

  /// Dónde se talará primero. Tocar otra vez el mismo sitio lo quita.
  void talaEn(Punto? s) {
    tala = s;
    for (final p in gente) {
      if (p.oficio != Oficio.lenador) continue;
      p.arbol = -1;
      if (p.carga <= 0) p.destino = null;
    }
  }

  // ---------------------------------------------------------------- Lo que va primero

  /// Pone un sector por delante de los demás, o lo quita si ya lo estaba. Caben dos.
  void prioriza(Sector s) {
    if (!prioridades.remove(s)) prioridades.insert(0, s);
    if (prioridades.length > 2) prioridades.removeLast();
    esfuerzo = {for (final x in Sector.values) x: prioridades.contains(x) ? 3 : 2};
    organiza();
  }

  /// Días seguidos que un sector lleva por delante. Baja igual de despacio cuando deja de estarlo: no vale quitarlo y ponerlo.
  int prisa(Sector s) => marcas['prisa_${s.name}'] ?? 0;
  void _pasaPrisa() {
    for (final s in Sector.values) {
      final n = prisa(s) + (prioridades.contains(s) ? 1 : -1);
      if (n >= 0) marcas['prisa_${s.name}'] = min(n, 8);
      if (n == 5 && prioridades.contains(s) && enSector(s).isNotEmpty) cuenta('Los de ${s.nombre.toLowerCase()} llevan cinco días sin parar. Rinden menos y se quejan más.');
    }
  }

  /// Lo que pesa la prisa en quien la lleva encima, de 0 a 4. Los cuatro primeros días se hacen con ganas.
  int agobio(Persona p) => p.oficio == null || fundando ? 0 : max(0, prisa(Sector.values.firstWhere((s) => _de[s]!.contains(p.oficio), orElse: () => Sector.saber)) - 4);

  /// Lo siguiente que quieren hacer, se pueda pagar o no. Nada, si ya hay una obra en marcha.
  Proyecto? get meta {
    if (_obra != null || ensanche > 0) return null;
    final todo = proyectos;
    if (cola.where((e) => !e.empezada || e.tajo == Turno.alMuro).firstOrNull case final e?) {
      if (proyectoDe(e.clave) case final p?) return p;
    }
    // Al muro se le van dedicando ratos: no espera turno, salvo que lo pidas.
    final l = [for (final p in todo) if (!p.muro) p];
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
    var toca = _turno();
    if (toca == null && cola.isEmpty) {
      // Sin nada pedido, eligen ellos.
      final p = meta;
      if (p == null || p.muro || !_alcanza(p)) return;
      cola.add(toca = Turno(p.clave, suyo: true));
    }
    if (toca == null) return;
    final p = proyectoDe(toca.clave)!;
    if (toca.suyo) p.quien = _autor(p);
    // Quien prefería otra cosa se lo toma regular.
    if (!toca.suyo && !fundando) {
      final otra = proyectos.where((x) => !x.muro).firstOrNull;
      if (otra != null && otra.clave != p.clave) {
        if (persona(_autor(otra)) case final q?) recuerda(q, 'Pidió ${_min(otra.nombre)} y elegiste otra obra', apoyo: -3);
      }
    }
    madera -= p.madera;
    piedra -= p.piedra;
    final quien = persona(p.quien);
    if (p.casa case final c?) {
      if (c.que == Edificio.tienda) c.futuro = Edificio.cabana;
      c
        ..acopio = 0
        ..falta = p.obra
        ..total = p.obra;
      toca.tajo = c.parcela;
    } else if (p.que case final e?) {
      casas.add(Casa(e, solares.contains(toca.solar) ? toca.solar : solaresLibres.firstOrNull ?? _hueco, p.obra));
      toca.tajo = casas.last.parcela;
      _despeja(casas.last.sitio, 2);
    } else {
      ensanche = p.obra;
      toca.tajo = Turno.ancho;
    }
    tajo = toca.tajo;
    marcas['autor'] = p.quien;
    cuenta('Empieza la obra: ${p.nombre.toLowerCase()}. ${!toca.suyo ? 'Lo has pedido tú. ' : quien == null ? '' : 'Lo pidió ${quien.nombre}. '}${p.por}.');
  }

  /// Un incendio o un sabotaje: se pierde un piso, o la casa entera.
  void _baja(Casa c) {
    c.nivel--;
    if (c.nivel == 0) {
      c
        ..acopio = .5
        ..total = c.que.obra.toDouble()
        ..falta = c.que.obra * .5;
    }
    _reparteCamas();
  }

  void _termina(Casa c) {
    c.falta = 0;
    cola.removeWhere((e) => e.tajo == c.parcela);
    tajo = Turno.libre;
    if (c.futuro case final f?) {
      c
        ..que = f
        ..nivel = 1
        ..futuro = null;
    } else {
      c.nivel++;
    }
    cuenta('Terminada: ${c.nombre.toLowerCase()}.', gordo: true);
    if (c.que != Edificio.hoguera && !rollo.tiene(Toma.casa) && rollo.desde < 48) _rueda(Toma.casa, 'El primer techo: ${c.nombre.toLowerCase()}.', dato: c.parcela);
    if (persona(marcas['autor'] ?? -1) case final p?) recuerda(p, 'Se levantó lo que pidió: ${c.nombre.toLowerCase()}', animo: 8, apoyo: 4);
    _reparteCamas();
  }

  /// Lo que toca hacer ahora a quien construye: un agujero, la obra, el muro nuevo, un arreglo o reforzar.
  Object? _faenaObra(Persona p) {
    if (fundando) return _faenaFundar(p);
    final roto = _reparable, pared = _reforzable;
    if (roto != null && roto.vida < .3) return roto;
    if (tajo == Turno.alMuro && pared != null) return pared;
    // Si hay más de una persona, una se queda con el muro.
    if (pared != null && ensanche <= 0 && _albaniles.length > 1 && _albaniles.last == p) return pared;
    // Y si está a punto de venir una horda, las casas esperan. Salvo que lo hayas pedido tú.
    if (diaInv % 7 > 3 && ensanche <= 0 && _mio == null && (roto ?? pared) != null) return roto ?? pared;
    return _obra ?? (ensanche > 0 ? 'ensanche' : roto ?? pared);
  }

  List<Persona> get _albaniles => [for (final p in gente) if (p.oficio == Oficio.constructor) p];

  /// Quien construye no se queda clavado: a ratos cambia de lado.
  Punto _alrededorDe(Punto s, int k) => Punto(s.x + const [-.8, 2.0, .7, -2.0, 2.0, -2.0][k % 6], s.y + const [2.0, .7, 2.0, .6, -.7, -.7][k % 6]);

  Punto _sitioObra(Persona p) => switch (_faenaObra(p)) {
        final Casa c => _alrededorDe(c.sitio, p.id + p.faena ~/ 14),
        final Tramo t => t.sitio.hacia(centro, 1).hacia(plaza, (p.id % 3) * .4),
        'ensanche' => _ronda(ensanche * .013 + p.id * .03, 14, -1.2),
        _ => _cerca(despensa, 1.2),
      };

  void _construye(Persona p, double n) {
    final obra = _faenaObra(p);
    void aPor() => p
      ..lleva = 'va'
      ..destino = null;
    // Ya está en el almacén: coge lo que haga falta y vuelve.
    if (p.lleva == 'va') {
      p
        ..lleva = 'tabla'
        ..destino = null;
      return;
    }
    if (p.lleva == 'tabla') {
      if (obra is Casa && obra.sitio.a(p.sitio) < 2.8) obra.acopio = min(1, obra.acopio + 1.001 / obra.viajes);
      p.lleva = '';
    }
    // En una casa manda el montón: sin material no se sigue, y alguien acarrea mientras otros trabajan. En el muro, un viaje de vez en cuando.
    if (obra is Casa) {
      if (obra.acopio < 1 && (obra.avance > obra.tope - .001 || _albaniles.indexOf(p).isOdd && obra.monton < .4 && p.faena % 4 == 3)) return aPor();
    } else if (p.faena % 20 == 19) {
      return aPor();
    }
    switch (obra) {
      case final Casa c:
        if (c.sitio.a(p.sitio) > 2.8 || p.faena % 14 == 0) p.destino = null;
        if (c.sitio.a(p.sitio) > 2.8) return;
        c.falta = max(c.falta - n * 1.6, c.total * (1 - c.tope)); // Lo que se pierde en paseos se gana al trabajar.
        if (c.falta <= 0) _termina(c);
      case final Tramo t:
        if (t.sitio.a(p.sitio) > 2.6) return p.destino = null;
        if (t.vida < (fundando ? 1 : .7)) {
          if (madera <= 0) return;
          if (t.roto) _despeja(t.sitio, 1);
          t.vida = min(1, t.vida + n * (fundando ? .64 : .32));
          madera = max(0, madera - n * .12);
        } else if (fundando) {
          p
            ..pieza = -1
            ..destino = null;
        } else if (_pasa(n * 1.1)) {
          t.nivel == 2 ? piedra = max(0, piedra - 1) : madera = max(0, madera - .7);
          t
            ..nivel += 1
            ..vida = 1;
          if (muro.every((x) => x.nivel >= muroPosible)) cola.removeWhere((e) => e.clave == 'muro');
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
      _rueda(Toma.villa, switch (etapa) { Etapa.aldea => 'Esto ya es una aldea.', Etapa.pueblo => 'Esto ya es un pueblo.', _ => 'Esto ya es una villa.' });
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
    talados.removeWhere((k, d) => dia - d > (tiene(Ventaja.rebrote) ? 4 : 30) && !dentro(Punto(terreno.bosque[k].$1, terreno.bosque[k].$2)));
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
    final l = [for (final c in casas) if (camasDe(c) > 0) c]..sort((a, b) => camasDe(b) != camasDe(a) ? camasDe(b) - camasDe(a) : a.parcela - b.parcela), libres = {for (final c in l) c: camasDe(c)}, familias = <int, List<Persona>>{};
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
          ..plaza = camasDe(c) - libres[c]!;
        libres[c] = libres[c]! - 1;
      }
    }
    for (final p in gente) {
      if (p.hace == Hace.duerme) p.destino = null;
    }
  }

  /// Las camas de una casa, con literas o sin ellas.
  int camasDe(Casa c) => c.camas == 0 || !tiene(Ventaja.literas) ? c.camas : c.camas + (c.que == Edificio.tienda ? 1 : 2);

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

  /// Despierto en casa, se está en la sala, junto al fuego. En una de cada tres cabañas queda a mano izquierda: lo dibuja `cabana`, en el pintor.
  Punto _enSala(Persona p) {
    final c = casaDe(p);
    if (c == null || c.que == Edificio.tienda) return camaDe(p);
    final k = p.plaza % 6, x = k.isEven ? -.5 : 0.0;
    return Punto(c.sitio.x + (c.parcela % 3 == 0 ? x : -x), c.sitio.y + .3 + k ~/ 2 * .38);
  }

  bool get deNoche => hora >= 22 || hora < 7;

  /// Las tres celdas del calabozo, donde las dibuja `calabozo`, en el pintor. De vez en cuando se dan un paseo: tres pasos.
  Punto? _enCelda(Persona p) {
    final c = _casa(Edificio.calabozo);
    if (c == null) return null;
    final n = [for (final q in gente) if (q.hace == Hace.encierro) q].indexOf(p);
    return Punto(c.sitio.x + (max(0, n) % 3 - 1) * .92 + (deNoche ? 0 : (paso ~/ 5 + p.id) % 3 - 1) * .18, c.sitio.y - .66);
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
        return _claro(_monte(n * 1.7 + dia + p.faena ~/ 24 * .31));
      case Oficio.lenador:
        p.arbol = _arbolPara(p);
        if (p.arbol < 0) return _monte(n * .9 + dia ~/ 3, radio + 5);
        final (x, y, _) = terreno.bosque[p.arbol];
        return Punto(x - .8, y + .5);
      case Oficio.pescador:
        final k = [for (final q in gente) if (q.oficio == Oficio.pescador) q].indexOf(p);
        return sabe(Invento.barca) ? terreno.vuelve(Punto(5.4 + k % 3 * 2.6, 45.6 + k ~/ 3 * 2.4 + k % 3 * .8)) : _orilla(k);
      case Oficio.explorador:
        // Rebusca por delante de la ruina, un rato en cada sitio.
        return _claro(terreno.vuelve(const [Punto(44.6, 16.3), Punto(48.2, 15.2), Punto(51.2, 14.9), Punto(41.4, 5.6), Punto(53.6, 14.8)][(n + paso ~/ 20) % 5]));
      case Oficio.cantero:
        final g = .16 + n % 5 * .16;
        return terreno.vuelve(Punto(7 + cos(g) * 10, 4.5 + sin(g) * 10));
      case Oficio.constructor:
        return p.lleva == 'va' ? _cerca(despensa, .6) : _sitioObra(p);
      case Oficio.guardia:
        return _ronda(n * .37 + paso ~/ pasosPorHora * .045, radio, 1.2);
      case Oficio.herrero || Oficio.inventor:
        return _ante(Edificio.taller, p);
      case Oficio.sanador:
        final c = _casa(Edificio.enfermeria), malo = gente.where((q) => q.hace == Hace.cama).firstOrNull;
        return malo == null || c == null ? _ante(Edificio.enfermeria, p) : Punto(c.sitio.x + n % 3 * .2 - .2, c.sitio.y - .3 + n % 2 * .6);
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
    return terreno.vuelve(Punto((28 + cos(a) * r).clamp(3, 53), (28 + sin(a) * r).clamp(3, 53)));
  }

  /// La orilla del lago, a sitio por persona.
  Punto _orilla(int k) {
    final g = -1.35 + k % 6 * .36;
    var d = 3.0 + k ~/ 6;
    Punto en() => terreno.vuelve(Punto(6.25 + cos(g) * d, 49 + sin(g) * d));
    while (terreno.lago(en().x, en().y) < 1.1) {
      d += .25;
    }
    return en();
  }

  static final _claros = <(int, int, int, int), Punto>{};

  /// El hueco más cercano desde el que se ve bien a alguien, sin un árbol delante.
  Punto _claro(Punto p) => _claros[(semilla, terreno.giro, (p.x * 4).round(), (p.y * 4).round())] ??= () {
        bool tapa(Punto q) => terreno.bosque.any((t) {
              final (x, y, talla) = t;
              if (talla < 0) return false;
              return (x - q.x).abs() < 1.1 && y - q.y > -.5 && y - q.y < 1.6;
            });
        for (var k = 0; k < 40; k++) {
          final g = k * 2.4, q = Punto((p.x + cos(g) * k * .13).clamp(2, 54), (p.y + sin(g) * k * .13).clamp(2, 54));
          if (!tapa(q) && terreno.lago(q.x, q.y) > 1.1 && terreno.relieve(q.x, q.y) == 0) return q;
        }
        return p;
      }();

  /// El árbol en pie más a mano que no esté cortando nadie.
  /// ¿Queda algo que talar por ahí?
  int arbolesEn(Punto s) => [for (final (k, (x, y, t)) in terreno.bosque.indexed) if (t >= 0 && t != 9 && !talados.containsKey(k) && Punto(x, y).a(s) < zonaTala && terreno.relieve(x, y) <= 0) k].length;

  int _arbolPara(Persona p) {
    final l = terreno.bosque, otros = {for (final q in gente) if (q != p && q.oficio == Oficio.lenador) q.arbol};
    if (p.arbol >= 0 && !talados.containsKey(p.arbol)) return p.arbol;
    // Cada cual tira hacia su lado del bosque.
    final g = p.id * 2.4, suyo = Punto(28 + cos(g) * 17, 28 + sin(g) * 17);
    var r = -1;
    var mejor = 1e9;
    for (final (k, (x, y, t)) in l.indexed) {
      if (t < 0 || t == 9 || talados.containsKey(k) || otros.contains(k) || terreno.relieve(x, y) > 0) continue;
      final s = Punto(x, y), d = (tala != null && s.a(tala!) < zonaTala ? s.a(tala!) - 90 : s.a(centro) + .45 * s.a(suyo)) - (hachazos[k] ?? 0);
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
    if (x < 9 + 3 * terreno.bosque[k].$3) return;
    hachazos.remove(k);
    talados[k] = dia;
    caidas
      ..removeWhere((c) => c.$2 < paso - 20)
      ..add((k, paso));
    p
      ..arbol = -1
      ..destino = null;
    if (tala != null && arbolesEn(tala!) == 0) {
      tala = null;
      cuenta('Donde dijiste que se talara ya no quedan árboles.', gordo: true);
    }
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

  /// Quien vuelve del bosque con troncos los suelta al pie de la obra, si allí hacen falta.
  Casa? _faltaEnObra(Persona p) => p.lleva == 'madera' && p.oficio == Oficio.lenador && !ventisca ? casas.where((c) => c.enObra && c.acopio < 1).firstOrNull : null;
  Punto _descarga(Persona p) => _faltaEnObra(p) is Casa ? _alrededorDe(_faltaEnObra(p)!.sitio, p.id) : _cerca(despensa, .7);

  /// Al llegar al almacén, suelta lo que traía.
  void _deja(Persona p) {
    if (p.hace != Hace.entrega && !(p.hace == Hace.trabaja && p.oficio != null && p.carga >= cupo(p.oficio!))) return;
    if (_faltaEnObra(p) case final c? when p.sitio.a(c.sitio) < 2.8) {
      c.acopio = min(1, c.acopio + 1.001 / c.viajes);
    } else if (p.sitio.a(despensa) > 1.3) {
      return;
    }
    _almacena(p);
    p.destino = null;
  }

  // ---------------------------------------------------------------- Por dónde se anda

  /// Qué hay en cada casilla: 0, paso libre; 1, muro; 2, agua; 3, cortado; de 4 en adelante, una casa.
  List<int> _suelo() {
    final r = List.filled(_ancho * _ancho, 0);
    for (var y = 0; y < _ancho; y++) {
      for (var x = 0; x < _ancho; x++) {
        r[y * _ancho + x] = terreno.lago(x.toDouble(), y.toDouble()) < 1 ? 2 : terreno.relieve(x.toDouble(), y.toDouble()) > 0 ? 3 : 0;
      }
    }
    for (final t in muro) {
      if (!t.roto && (t.sitio.x - 28).abs() > 1 && (t.sitio.y - 28).abs() > 1) r[_celda(t.sitio)] = 1;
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

  /// Por un tramo caído se pasa. Una vez por paso se mira cuáles son.
  void _miraHuecos() {
    var n = 0;
    for (final t in muro) {
      n = (n * 3 + (t.roto ? 1 : 0)) & 0xFFFFFFF;
    }
    _huecos = n;
  }

  void _mideSuelo() {
    final firma = casas.fold(radio + _huecos * 64, (n, c) => (n * 31 + c.parcela * 16 + c.que.index) & 0xFFFFFFF);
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
