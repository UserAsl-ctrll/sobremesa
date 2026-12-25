part of 'aldea_reglas.dart';

/// Los primeros días: sois cinco en un claro, el resto anda perdido por el bosque y no hay nada en pie.
///
/// `hitos` son los cinco pasos para tener un sitio donde vivir. Mientras falta alguno (`fundando`), todo el mundo arrima el hombro a
/// las obras, no hay política ni visitas, y los muertos vienen de uno en uno.

/// Un grupo que no encuentra el camino. `trae` es lo que llevan encima: comida, madera, medicina, hierro o nada.
class Perdidos {
  Perdidos(this.id, this.sitio, this.gente, this.grito, {this.trae = '', this.quien = -1});
  final int id;
  final Punto sitio;
  final List<Persona> gente;
  final String grito, trae;

  /// El minion que va a buscarlos, -1 si nadie.
  int quien;
  List<Object> aJson() => [id, sitio.x, sitio.y, [for (final p in gente) p.aJson()], grito, trae, quien];
  static Perdidos de(List<dynamic> j) => Perdidos(j[0] as int, Punto((j[1] as num).toDouble(), (j[2] as num).toDouble()), [for (final p in j[3] as List) Persona.de(p as Map<String, dynamic>)], j[4] as String, trae: j[5] as String, quien: j[6] as int);
}

/// Un paso de la fundación. `avance` va de 0 a 1.
class Hito {
  const Hito(this.id, this.nombre, this.texto, this.avance);
  final String id, nombre, texto;
  final double avance;
  bool get hecho => avance >= 1;
}

/// Cuántas tiendas hacen falta para darse por instalados.
const tiendasFundacion = 4;

extension Fundacion on Aldea {
  bool get fundando => !marcas.containsKey('fundada');

  List<Hito> get hitos {
    double va(double x) => fundando ? x : 1;
    double obra(Edificio e) => hay(e) ? 1 : (casas.where((c) => c.que == e).firstOrNull?.avance ?? 0) * .99;
    final grupos = max(1, marcas['grupos'] ?? 1), bajoTecho = casas.fold(0.0, (n, c) => n + (c.que == Edificio.tienda ? (c.hecha ? 1 : c.avance * .99) : c.que == Edificio.cabana && c.hecha ? 1.5 : 0));
    return [
      Hito('fuego', 'Encender la hoguera', 'Sin fuego no hay noche que valga', va(obra(Edificio.hoguera))),
      Hito('reunirse', 'Encontrar al resto', perdidos.isEmpty ? 'Ya estáis todos' : 'Quedan ${perdidos.length == 1 ? 'un grupo perdido' : '${perdidos.length} grupos perdidos'}. Manda a alguien, o ve tú', va(1 - perdidos.length / grupos)),
      Hito('almacen', 'Levantar el almacén', 'Para que la comida no se estropee', va(obra(Edificio.almacen))),
      Hito('techo', 'Dormir bajo techo', 'Cuatro tiendas: dieciséis camas', va(min(1, bajoTecho / tiendasFundacion))),
      Hito('muro', 'Cerrar la empalizada', 'Tronco a tronco, sin dejar huecos', va(_muroEnPie)),
    ];
  }

  /// Un tramo cuenta como levantado cuando ya cuesta tirarlo.
  double get _muroEnPie => muro.fold(0.0, (n, t) => n + min(1, t.vida / .6)) / muro.length;

  // ---------------------------------------------------------------- El primer día

  /// Se queda aquí quien ya estaba contigo; el resto, a repartir por el bosque.
  void _dispersa(List<List<Persona>> familias, List<Persona> sueltos) {
    final pareja = z.nextBool(), grupos = [...familias.take(pareja ? 3 : 4)];
    if (pareja) {
      gente = [...familias.last, sueltos[2], sueltos[3]];
      grupos.addAll([[sueltos[0], sueltos[4]], [sueltos[1]], if (z.nextBool()) [sueltos[5]] else ...[]]);
      if (grupos.length == 5) grupos.last.add(sueltos[5]);
    } else {
      gente = sueltos.sublist(1, 5);
      z.nextBool() ? grupos.add([sueltos[0], sueltos[5]]) : grupos.addAll([[sueltos[0]], [sueltos[5]]]);
    }
    final traen = ['comida', 'madera', 'medicina', 'hierro', '', ''], g0 = z.nextDouble() * 2 * pi;
    for (var k = 0; k < grupos.length; k++) {
      final que = traen.removeAt(z.nextInt(traen.length)), l = grupos[k];
      perdidos.add(Perdidos(k, _escondite(g0 + k * 2 * pi / grupos.length, 10.0 + z.nextInt(4) + k * 1.4), l, _grito(l, que), trae: que));
      for (final p in l) {
        p.sitio = _cerca(perdidos.last.sitio, .6);
      }
    }
    marcas['grupos'] = grupos.length;
  }

  /// Un sitio por el que se pueda andar, más o menos por ese lado y a esa distancia.
  Punto _escondite(double giro, double r) {
    _mideSuelo();
    for (var k = 0; k < 200; k++) {
      final g = giro + (z.nextDouble() - .5) * (.5 + k * .03), d = (r + (z.nextDouble() - .5) * (1 + k * .05)).clamp(9.2, 21.8), p = Punto(28 + cos(g) * d, 28 + sin(g) * d);
      if (suelo[_celda(p)] != 0 || terreno.lago(p.x, p.y) < 1.2 || _campo(centro, p)[_celda(p)] >= _lejos) continue;
      if (terreno.bosque.any((t) => t.$3 >= 0 && (t.$1 - p.x).abs() < .9 && (t.$2 - p.y).abs() < .9) || perdidos.any((g) => g.sitio.a(p) < 5)) continue;
      return p;
    }
    return Punto(28, 28 + r);
  }

  String _grito(List<Persona> l, String trae) => switch (trae) {
        'comida' => '¡Aquí! ¡Tenemos comida!',
        'madera' => '¿Hay alguien? Hemos hecho leña',
        'medicina' => '¡Eh! ¡Traemos medicinas!',
        'hierro' => '¡Por aquí! Y pesa lo que traemos',
        _ => l.any((p) => p.edad < 12) ? 'Canta alguien, muy bajito' : l.length == 1 ? (l.first.mayor ? 'No corráis, que os oigo' : '¿Hola? ¿Hay alguien?') : '¡Estamos aquí!',
      };

  // ---------------------------------------------------------------- Encontrarse

  bool _iria(Persona p) => !p.menor && !p.mayor && p.preso == 0 && !p.enferma && p.mordida < 0 && p.salud > 40 && p.regresa <= paso && !perdidos.any((g) => g.quien == p.id) && _encargo(p) == null;
  bool puedeBuscar(Perdidos g) => perdidos.contains(g) && g.quien < 0 && !ataque && hora >= 6 && hora < 20 && gente.any(_iria);

  /// Sale el minion libre que esté más cerca.
  Persona? busca(Perdidos g) {
    if (!puedeBuscar(g)) return null;
    final p = gente.where(_iria).reduce((a, b) => a.sitio.a(g.sitio) < b.sitio.a(g.sitio) ? a : b);
    g.quien = p.id;
    p.destino = null;
    return p;
  }

  /// A quién ha ido a buscar, si va de camino.
  Perdidos? _buscaA(Persona p) => perdidos.isEmpty ? null : perdidos.where((g) => g.quien == p.id).firstOrNull;

  void _encuentran() {
    for (final g in [...perdidos]) {
      final q = persona(g.quien);
      if (q == null) g.quien = -1;
      if (enPie && yo.sitio.a(g.sitio) < 2) {
        _seUnen(g, tu: true);
      } else if (q != null && q.sitio.a(g.sitio) < 1.6) {
        _seUnen(g, de: q);
      } else if (paso >= 2 * pasosPorDia + 36 + g.id * 22) {
        _seUnen(g);
      }
    }
  }

  void _seUnen(Perdidos g, {Persona? de, bool tu = false}) {
    perdidos.remove(g);
    final solos = de == null && !tu;
    for (final p in g.gente) {
      p
        ..sitio = _cerca(g.sitio, .5)
        ..destino = null
        ..regresa = paso + 40;
      if (solos) {
        p
          ..salud = max(20, p.salud - 30)
          ..hambre = min(100, p.hambre + 35)
          ..miedo = min(100, p.miedo + 15);
      }
      recuerda(p, solos ? 'Nadie salió a buscarle' : tu ? 'Saliste a buscarle al bosque' : '${de!.nombre} le encontró en el bosque', apoyo: solos ? -9 : tu ? 12 : 7, animo: solos ? -8 : 7, con: de?.id ?? -1);
      for (final q in gente) {
        _trato(p, q, (z.nextDouble() - .4) * 40 + (q == de ? 30 : 0));
      }
    }
    gente.addAll(g.gente);
    de?.regresa = paso + 40;
    if (g.trae.isNotEmpty) _pon(g.trae, const {'comida': 14.0, 'madera': 12.0, 'medicina': 3.0, 'hierro': 4.0}[g.trae]!);
    _reparteCamas();
    organiza();
    cuenta(_presenta(g, solos), gordo: true);
    if (perdidos.isEmpty) {
      cuenta('Ya estáis todos: ${gente.length} minions, y tú.', gordo: true);
      _rueda(Toma.juntos, 'Aparece quien faltaba. Sois ${gente.length}, y tú.', quien: g.gente.take(3).toList());
    }
  }

  /// Quiénes son, qué se le da bien a alguien y cómo es.
  String _presenta(Perdidos g, bool solos) {
    final l = g.gente, p = l.where((p) => !p.menor).reduce((a, b) => a.sabe(a.prefiere!) > b.sabe(b.prefiere!) ? a : b), r = p.rasgos[(p.id + semilla) % p.rasgos.length], trae = const {'comida': ' Traen un saco de comida.', 'madera': ' Traen leña a la espalda.', 'medicina': ' Traen una caja de medicinas.', 'hierro': ' Traen chatarra de la buena.'}[g.trae] ?? '';
    return '${_lista(l)} ${l.length == 1 ? (solos ? 'llega por su cuenta, con la cara azul' : 'se une') : (solos ? 'llegan por su cuenta, con la cara azul' : 'se unen')}. ${l.length == 1 ? '' : '${p.nombre} '}${l.length == 1 ? _alInicio(_mano[p.prefiere]!) : _mano[p.prefiere]!} y ${_genio[r]!}.${l.length == 1 ? trae.replaceAll('Traen', 'Trae') : trae}';
  }

  String _alInicio(String t) => t[0].toUpperCase() + t.substring(1);

  static const _mano = {
    Oficio.cazador: 'caza sin hacer ruido', Oficio.pescador: 'pesca hasta en un charco', Oficio.carnicero: 'aprovecha hasta el hueso', Oficio.lenador: 'tala como quien se desahoga', //
    Oficio.constructor: 'levanta una pared mientras el resto lo discute', Oficio.herrero: 'arregla lo que otros tiran', Oficio.guardia: 'oye un paso a cien metros', Oficio.sanador: 'cose heridas sin mirar', //
    Oficio.educador: 'explica las cosas hasta que se entienden', Oficio.inventor: 'lleva los bolsillos llenos de tornillos', Oficio.explorador: 'no se pierde nunca, salvo esta vez', Oficio.hogar: 'hace sopa con casi nada', Oficio.cantero: 'sabe por dónde se parte una piedra',
  };
  static const _genio = {
    Rasgo.valiente: 'se ha metido con un lobo por el camino', Rasgo.miedoso: 'ya ha contado las salidas', Rasgo.generoso: 'reparte su última galleta', Rasgo.envidioso: 'pregunta quién tiene la mejor cama', //
    Rasgo.trabajador: 'pregunta qué hay que hacer antes que cómo te llamas', Rasgo.vago: 'ya ha encontrado dónde sentarse', Rasgo.leal: 'no deja atrás a nadie', Rasgo.rebelde: 'quiere saber quién te ha puesto al mando', //
    Rasgo.rencoroso: 'recuerda muy bien quién dijo «es por aquí»', Rasgo.alegre: 'venía cantando', Rasgo.grunon: 'opina que habéis tardado mucho', Rasgo.curioso: 'pregunta qué hay en esa caja',
  };

  // ---------------------------------------------------------------- Las primeras obras

  /// Lo que se puede levantar mientras se funda, en el orden en que lo harían.
  List<Proyecto> get _fundacionales {
    final hueco = _hueco, tiendas = casas.where((c) => c.que == Edificio.tienda).length;
    Proyecto casa(Edificio e, double peso, String por) {
      final (m, p, o) = e.cuesta(1);
      return Proyecto(e.nombre, peso, por, m, p, o, que: e);
    }

    if (!hay(Edificio.hoguera)) return [];
    return [
      if (hueco >= 0 && !casas.any((c) => c.que == Edificio.almacen)) casa(Edificio.almacen, 9, 'La comida se está mojando'),
      if (hueco >= 0 && tiendas < tiendasFundacion) casa(Edificio.tienda, 8, alRaso.isEmpty ? 'Faltan camas para quienes vienen' : 'Hay ${alRaso.length == 1 ? 'alguien' : '${alRaso.length} minions'} al raso'),
      if (_muroEnPie < 1) Proyecto('Empalizada', 7, 'Aquí entra cualquiera', 0, 0, 0, muro: true),
      if (hueco >= 0 && tiendas >= tiendasFundacion && !casas.any((c) => c.que == Edificio.taller)) casa(Edificio.taller, 3, 'Sin taller, inventar y forjar cuesta el doble'),
    ];
  }

  /// Todos los tramos que aún no están levantados, y a cuál va cada cual: el más cercano que no tenga ya quien lo levante.
  Tramo? _tramoPara(Persona p) {
    if (p.pieza >= 0 && p.pieza < muro.length && muro[p.pieza].vida < 1) return muro[p.pieza];
    final otros = {for (final q in _albaniles) if (q != p) q.pieza};
    var r = -1, n = 1e9;
    for (final (k, t) in muro.indexed) {
      if (t.vida >= .95 || otros.contains(k)) continue;
      final d = t.sitio.a(p.sitio) + (t.vida > 0 ? -3 : 0);
      if (d < n) {
        n = d;
        r = k;
      }
    }
    p.pieza = r;
    return r < 0 ? null : muro[r];
  }

  /// Primero, el fuego. Luego, dos de cada tres a la obra y el resto, al muro; o todo el mundo al muro, si lo has pedido.
  Object? _faenaFundar(Persona p) {
    final o = _obra, l = _albaniles, n = o == null ? 0 : o.que == Edificio.hoguera ? l.length : cola.firstOrNull?.clave == 'muro' ? 1 : (l.length * 2 / 3).ceil();
    return l.indexOf(p) < n ? o : _tramoPara(p) ?? o;
  }

  /// Quita los árboles y las piedras que estorban. La madera se aprovecha.
  void _despeja(Punto s, double r) {
    for (final (k, (x, y, t)) in terreno.bosque.indexed) {
      if ((x - s.x).abs() > r || (y - s.y).abs() > r || (talados[k] ?? 0) > 9999) continue;
      if (t >= 0 && t < 9 && !talados.containsKey(k)) {
        madera += 1 + t * .5;
        caidas.add((k, paso));
      }
      talados[k] = 99999;
    }
  }

  void _miraFundacion() {
    if (!fundando || !hitos.every((h) => h.hecho) && dia <= 6) return;
    final bien = hitos.every((h) => h.hecho);
    marcas['fundada'] = dia;
    cola.removeWhere((e) => e.clave == 'muro');
    for (final p in gente) {
      p
        ..pieza = -1
        ..destino = null;
      if (bien) {
        recuerda(p, 'Levantasteis todo esto desde cero', animo: 10, apoyo: 6);
        _globo(p, 'fiesta', 5);
      }
    }
    organiza();
    cuenta(bien ? 'Se clava el último tronco. Hay fuego, techo y puerta. Esto ya es un sitio.' : 'No está todo hecho, pero ya no hay tiempo para más. Os las arregláis con lo que hay.', gordo: true);
  }

  /// La aldea ya en pie, con todo el mundo dentro. Para pruebas y medidas.
  void _yaFundada() {
    for (final e in const [Edificio.almacen, Edificio.tienda, Edificio.tienda, Edificio.tienda, Edificio.tienda]) {
      casas.add(Casa(e, casas.length));
    }
    casas.first
      ..falta = 0
      ..nivel = 1;
    for (final t in muro) {
      t.vida = .75 + z.nextDouble() * .25;
    }
    for (final c in casas) {
      _despeja(c.sitio, 2);
    }
    for (final t in muro) {
      _despeja(t.sitio, 1);
    }
    caidas.clear();
    marcas['fundada'] = 0;
  }
}
