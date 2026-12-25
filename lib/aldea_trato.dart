part of 'aldea_reglas.dart';

/// Lo que una persona es para quien gobierna, de peor a mejor. `desde` es el cariño que hace falta.
enum Lazo {
  enemistad('No te puede ver', -101),
  recelo('No se fía de ti', -50),
  desconocido('Apenas os conocéis', -15),
  trato('Os lleváis bien', 15),
  amistad('Hay amistad', 45),
  lealtad('Daría la cara por ti', 75);

  const Lazo(this.nombre, this.desde);
  final String nombre;
  final double desde;
}

/// Lo que se puede regalar. A cada persona le gusta de verdad una cosa.
enum Regalo {
  dulce('Un dulce', 'Cuesta 3 raciones'),
  talla('Una figura de madera', 'Cuesta 4 de madera'),
  amuleto('Un amuleto de hierro', 'Cuesta 1 de hierro'),
  infusion('Una infusión buena', 'Cuesta 1 medicina');

  const Regalo(this.nombre, this.precio);
  final String nombre, precio;
}

/// Algo que has prometido. Se cumple solo si lo que dijiste pasa antes de que acabe el plazo.
class Promesa {
  Promesa(this.quien, this.que, this.hasta, [this.dato = 0]);
  final int quien, hasta, dato;
  final String que;
  List<Object> aJson() => [quien, que, hasta, dato];
  static Promesa de(List<dynamic> j) => Promesa(j[0] as int, j[1] as String, j[2] as int, j[3] as int);
}

/// Lo que vas a hacer cuando llegues.
enum Quiere { nada, hablar, ayudar, regalar, bicho }

/// Tu figura en la aldea.
class Yo {
  Punto sitio = const Punto(28, 31.6);
  Punto? destino;
  double salud = 100;
  int color = 0;

  /// Hacia quién vas y para qué. Al llegar, `llegado` avisa a la pantalla.
  int con = -1;
  Quiere quiere = Quiere.nada;
  bool llegado = false;

  /// Hasta qué paso estás en algo, y desde cuándo no te tienes en pie.
  int ocupado = 0, caido = 0;
  bool ayuda = false;

  /// Lo que has aprendido de los demás, con la misma clave que `Persona.maneras`.
  Map<int, Creencia> maneras = {};
  Map<String, dynamic> aJson() => {'x': sitio.x, 'y': sitio.y, 's': salud, 'c': color, 'o': ocupado, 'k': caido, 'm': {for (final e in maneras.entries) '${e.key}': e.value.aJson()}};
  static Yo de(Map<String, dynamic> j) => Yo()
    ..sitio = Punto((j['x'] as num).toDouble(), (j['y'] as num).toDouble())
    ..salud = (j['s'] as num).toDouble()
    ..color = j['c'] as int
    ..ocupado = j['o'] as int
    ..caido = j['k'] as int
    ..maneras = {for (final e in (j['m'] as Map).entries) int.parse(e.key as String): Creencia.de(e.value as List)};
}

/// Ganarse a la gente, cumplir lo que se dice y no hacer enemigos.
extension Trato on Aldea {
  // ---------------------------------------------------------------- Lo que sois

  Lazo lazo(Persona p) => Lazo.values.lastWhere((l) => p.carino >= l.desde, orElse: () => Lazo.enemistad);

  /// Suma o resta cariño. Cuesta más cuanto más arriba, y a quien no olvida le duele el doble.
  void _carino(Persona p, double n) {
    if (n > 0) n *= 1.25 - max(0, p.carino) / 140;
    if (n < 0 && p.es(Rasgo.rencoroso)) n *= 1.4;
    p.carino = (p.carino + n).clamp(-100, 100);
  }

  /// Lo que le gusta de verdad.
  Regalo gusto(Persona p) => Regalo.values[(p.id * 7 + semilla * 3) % 4];
  bool puedeRegalar(Persona p) => dia >= p.regalo;
  bool tengo(Regalo r) => switch (r) { Regalo.dulce => comida > 6, Regalo.talla => madera > 8, Regalo.amuleto => hierro >= 1, Regalo.infusion => medicina >= 1 };
  String regala(Persona p, Regalo r) {
    if (!puedeRegalar(p) || !tengo(r)) return '';
    switch (r) {
      case Regalo.dulce:
        comida -= 3;
      case Regalo.talla:
        madera -= 4;
      case Regalo.amuleto:
        hierro -= 1;
      case Regalo.infusion:
        medicina -= 1;
    }
    p.regalo = dia + 4;
    final bien = r == gusto(p);
    _carino(p, bien ? 17 : 4);
    if (bien) p.sabes = true;
    recuerda(p, bien ? 'Le regalaste justo lo que quería' : 'Le regalaste algo', animo: bien ? 8 : 2, apoyo: bien ? 3 : 1);
    _globo(p, bien ? 'amor' : 'bien', 4);
    return bien ? '«¿Cómo lo sabías?» Lo guarda como si fuera de cristal.' : '«Gracias.» Lo agradece, pero no era lo suyo.';
  }

  // ---------------------------------------------------------------- Promesas

  static const _dicho = {
    'cama': 'tendría cama', 'comida': 'no volvería a acostarse con hambre', 'lena': 'no faltaría leña', 'oficio': 'tendría el trabajo que quiere', //
    'ley': 'cambiarías una ley', 'fiesta': 'habría fiesta', 'perro': 'tendría un perro', 'visita': 'volverías a hablar', 'muro': 'arreglarías el muro', 'enfermeria': 'habría enfermería', 'escuela': 'habría escuela',
  };
  void promete(Persona p, String que, int dias, [int dato = 0]) {
    promesas.removeWhere((x) => x.quien == p.id && x.que == que);
    promesas.add(Promesa(p.id, que, dia + dias, dato));
  }

  String diceDe(Promesa x) => x.que == 'ley' ? 'cambiarías «${Ley.values[x.dato ~/ 10].nombre.toLowerCase()}»' : _dicho[x.que]!;
  bool _cumplida(Promesa x, Persona p) => switch (x.que) {
        'cama' => p.techo,
        'comida' => dia >= x.hasta - 1 && p.hambre < 12,
        'lena' => dia >= x.hasta - 1 && madera > gastoMadera,
        'oficio' => p.oficio == p.prefiere,
        'ley' => ley(Ley.values[x.dato ~/ 10]) != x.dato % 10,
        'fiesta' => (marcas['fiesta'] ?? 0) > dia,
        'perro' => bichos.any((b) => b.dueno == p.id),
        'visita' => (p.charlado['charla'] ?? -9) > x.dato,
        'muro' => !muro.any((t) => t.vida < .4),
        'enfermeria' => hay(Edificio.enfermeria),
        _ => hay(Edificio.escuela),
      };

  void _promesas() {
    for (final x in [...promesas]) {
      final p = persona(x.quien);
      if (p == null) {
        if (!todos.any((q) => q.id == x.quien)) promesas.remove(x);
        continue;
      }
      final si = _cumplida(x, p);
      if (!si && dia < x.hasta) continue;
      promesas.remove(x);
      p.palabra.prueba(si ? 1 : 0);
      if (si) {
        _carino(p, 13);
        recuerda(p, 'Cumpliste: le dijiste que ${diceDe(x)}', apoyo: 9, animo: 5);
        _globo(p, 'bien', 5);
      } else {
        _carino(p, -20);
        recuerda(p, 'No cumpliste: le dijiste que ${diceDe(x)}', apoyo: -13, animo: -5);
        _globo(p, 'mal', 6);
        cuenta('Le dijiste a ${p.nombre} que ${diceDe(x)}. Hoy se acababa el plazo.');
      }
      // Lo que se cumple se queda entre amigos. Lo que no, corre por toda la aldea.
      if (!si) sucede('promesa_no', quien: p, ven: 0);
      for (final q in gente) {
        if (si && q != p && !q.menor && p.con(q.id) > 40) q.palabra.oye(Creencia(1, 1), .15);
      }
    }
  }

  // ---------------------------------------------------------------- Enemistades

  /// Quienes ya van contra ti: 1, te da la espalda; 2, habla mal de ti; 3, ya ha hecho algo.
  List<Persona> get enemigos => [for (final p in gente) if (p.fase > 0) p];
  bool vigilada(Persona p) => p.vigilado >= dia;
  void vigila(Persona p) => p.vigilado = dia + 8;

  void _enemistades() {
    for (final p in [...adultos]) {
      final harta = p.carino < -45 || p.carino < -28 && p.palabra.n > 2 && p.palabra.media < .4;
      if (p.fase == 0) {
        if (harta && p.preso == 0) {
          p
            ..fase = 1
            ..desde = dia;
          cuenta('${p.nombre} ya no te saluda.');
        }
        continue;
      }
      if (p.carino > -20) {
        p.fase = 0;
        recuerda(p, 'Hicisteis las paces', animo: 6, apoyo: 6);
        cuenta('${p.nombre} te vuelve a mirar a la cara.', gordo: true);
        continue;
      }
      if (p.preso > 0 || dia < p.desde + 2) continue;
      final amigas = [for (final q in adultos) if (q != p && p.con(q.id) > 15) q];
      if (p.fase == 1) {
        p
          ..fase = 2
          ..desde = dia;
        cuenta('${p.nombre} habla mal de ti por las esquinas${amigas.isEmpty ? '' : ', sobre todo con ${_uno(amigas).nombre}'}.', gordo: true);
        continue;
      }
      for (final q in amigas.take(3)) {
        _carino(q, -3);
      }
      if (dia < p.desde + 3 || !_pasa(.45)) continue;
      p
        ..fase = 3
        ..desde = dia;
      _actua(p, amigas);
    }
  }

  void _actua(Persona p, List<Persona> amigas) {
    if (vigilada(p) && asuntos.isEmpty) {
      asuntos.add(Asunto('pillado', 'Han pillado a ${p.nombre}', 'Quien vigilaba le ha visto soltar los troncos del muro de noche. ${_porque(p)} La aldea espera a ver qué haces.', const [
        ('Hablar a solas', 'Le escuchas y le das otra oportunidad. Puede cambiarlo todo'),
        ('Encerrar tres días', 'Lo entiende todo el mundo, menos su gente'),
        ('Desterrar', 'Un problema menos. Quien le quería no lo olvida'),
      ], quien: p.id));
      return;
    }
    switch (z.nextInt(3)) {
      case 0 when amigas.isNotEmpty:
        // Una mentira corre igual que una verdad: cada cual decide si se la cree.
        sucede('rumor', ven: 0);
        final h = hechos.last..lee[p.id] = 0;
        var n = 0;
        for (final q in amigas) {
          _entera(h, q, p);
          if (h.lee[q.id] != 0) continue;
          _carino(q, -8);
          n++;
        }
        cuenta('Corre un rumor sobre ti: que guardas comida. ${n == 0 ? 'De momento, nadie se lo cree.' : n == 1 ? 'Una persona se lo ha creído.' : '$n personas se lo han creído.'}', gordo: true);
      case 1:
        final n = min(comida, 6.0 + z.nextInt(5));
        comida -= n;
        cuenta('Faltan ${n.round()} raciones en el almacén. No ha sido por hambre.', gordo: true);
      default:
        final l = muro.where((t) => t.vida > .3).toList();
        if (l.isEmpty) return;
        final t = _uno(l);
        for (final x in muro) {
          if (x.sitio.a(t.sitio) < 1.6) x.vida = min(x.vida, .12);
        }
        cuenta('Alguien ha aflojado los troncos del muro por la noche. Desde dentro.', gordo: true);
    }
  }

  // ---------------------------------------------------------------- Tu figura

  bool get enPie => ausencia == null && paso >= yo.caido;
  bool get libre => enPie && paso >= yo.ocupado;

  /// Va a un sitio del mapa.
  void ve(Punto p) {
    if (!enPie) return;
    if (yo.ayuda) deja();
    yo
      ..destino = _seco(Punto(p.x.clamp(1, lado - 1).toDouble(), p.y.clamp(1, lado - 1).toDouble()))
      ..con = -1
      ..quiere = Quiere.nada
      ..llegado = false;
  }

  /// Va hacia alguien (o hacia un animal) para algo.
  void veA(int id, Quiere q) {
    if (!enPie) return;
    if (yo.ayuda) deja();
    yo
      ..con = id
      ..quiere = q
      ..llegado = false
      ..destino = _donde_(id);
  }

  Punto? _donde_(int id) => persona(id)?.sitio ?? bichos.where((b) => b.id == id).firstOrNull?.sitio;

  void _yo() {
    if (!enPie) return;
    if (yo.caido > 0) {
      yo
        ..caido = 0
        ..salud = 60;
    }
    // Lo que tengas entre manos se acaba antes de echar a andar.
    final quieto = paso < yo.ocupado;
    if (yo.con >= 0 && !yo.llegado && !quieto) {
      final d = _donde_(yo.con);
      if (d == null) {
        _suelta();
      } else {
        yo.destino = d;
        // A quien está en su barca se le llama desde la orilla.
        if (yo.sitio.a(d) < (terreno.lago(d.x, d.y) < 1.05 ? 5 : 1.3)) {
          yo
            ..destino = null
            ..llegado = true;
          if (yo.quiere == Quiere.ayudar) _empiezaAyuda();
        }
      }
    }
    if (yo.destino case final d? when !quieto) {
      yo.sitio = _seco(_camina(yo.sitio, d, yo.salud < 40 ? 1.2 : 2.2));
      if (yo.sitio.a(d) < .3) yo.destino = null;
    }
    if (yo.ayuda) {
      final p = persona(yo.con);
      if (p == null || ataque || guerra) {
        yo.ayuda = false;
        _suelta();
      } else {
        // Vas donde vaya.
        if (p.sitio.a(yo.sitio) > 1.4) yo.sitio = _camina(yo.sitio, p.sitio, 1.5);
        if (paso >= yo.ocupado) _acabaAyuda(p);
      }
    }
    for (final x in [...zombis]) {
      if (x.sitio.a(yo.sitio) > 1.4) continue;
      if (_pasa(.25)) _dana(x, 1);
      if (_pasa(.12)) _teHieren(10 + z.nextInt(9).toDouble());
    }
    if (paso % pasosPorDia == 0) {
      yo.salud = min(100, yo.salud + 25);
      _pasaPrisa();
    }
  }

  /// Bordea el lago: nadie anda por el agua.
  Punto _seco(Punto p) {
    const c = Punto(6.25, 49);
    var q = p;
    for (var k = 0; k < 40 && terreno.lago(q.x, q.y) < 1.04; k++) {
      final d = max(.1, q.a(c));
      q = Punto((q.x + (q.x - c.x) / d * .4).clamp(.8, lado - .8), (q.y + (q.y - c.y) / d * .4 - (q.x < 2 ? .3 : 0)).clamp(.8, lado - .8));
    }
    return q;
  }

  /// Deja lo que ibas a hacer.
  void deja() {
    if (yo.ayuda) yo.ocupado = paso;
    yo.ayuda = false;
    _suelta();
  }

  void _suelta() => yo
    ..con = -1
    ..quiere = Quiere.nada
    ..llegado = false
    ..destino = null;

  void _teHieren(double n) {
    yo.salud -= n;
    if (yo.salud > 0) return;
    final l = adultos.where((p) => p.preso == 0 && p.carino > -15).toList(), q = l.isEmpty ? null : l.reduce((a, b) => a.carino > b.carino ? a : b), c = _casa(Edificio.enfermeria)?.sitio ?? const Punto(29.8, 30);
    _suelta();
    yo
      ..salud = 1
      ..ayuda = false
      ..sitio = Punto(c.x + .4, c.y + 1.9)
      ..caido = paso + 12 * pasosPorHora;
    if (q != null) {
      _carino(q, 6);
      recuerda(q, 'Te sacó de allí a cuestas', animo: 5, apoyo: 4);
    }
    cuenta(q == null ? 'Caes al suelo. Despiertas doce horas después, sin saber quién te ha traído.' : 'Caes al suelo. ${q.nombre} te lleva a cuestas hasta la aldea.', gordo: true);
  }

  // ---------------------------------------------------------------- Echar una mano

  bool puedeAyudar(Persona p) => (p.charlado['ayuda'] ?? -1) != dia && !p.enferma && p.preso == 0 && !ataque && !guerra && hora >= 7 && hora < 21;
  void _empiezaAyuda() {
    final p = persona(yo.con);
    if (p == null || !puedeAyudar(p)) return _suelta();
    yo
      ..ayuda = true
      ..ocupado = paso + 2 * pasosPorHora;
  }

  void _acabaAyuda(Persona p) {
    yo.ayuda = false;
    _suelta();
    ayudado(p);
  }

  /// Dos horas a su lado: os conocéis, y te enseña lo que sabe hacer.
  void ayudado(Persona p) {
    p.charlado['ayuda'] = dia;
    final o = p.oficio, m = o == null || !maneras.containsKey(o) ? -1 : mejorManera(p, o);
    _carino(p, p.es(Rasgo.trabajador) ? 9 : 7);
    recuerda(p, p.menor ? 'Jugaste un rato a su lado' : o == null ? 'Pasaste la tarde a su lado' : 'Trabajaste a su lado', apoyo: 4, animo: 5);
    if (m >= 0) (yo.maneras[_clave(o!, m)] ??= Creencia()).oye(creencia(p, o, m), .8);
    if (p.fase > 0) _carino(p, 4);
  }

  /// Lo que sabes tú y a esa persona le vendría bien. Sin nada que enseñar, -1.
  int leEnsenas(Persona p) {
    final o = p.oficio;
    if (o == null || !maneras.containsKey(o)) return -1;
    var r = -1;
    for (var k = 0; k < 4; k++) {
      final c = yo.maneras[_clave(o, k)];
      if (c != null && c.media > 1.15 && mejorManera(p, o) != k && (r < 0 || c.media > yo.maneras[_clave(o, r)]!.media)) r = k;
    }
    return r;
  }

  void ensena(Persona p) {
    final k = leEnsenas(p);
    if (k < 0) return;
    creencia(p, p.oficio!, k)
      ..oye(yo.maneras[_clave(p.oficio!, k)]!, .8)
      ..n = 3;
    p.manera = k;
    _carino(p, 6);
    recuerda(p, 'Le enseñaste a trabajar mejor', apoyo: 4, animo: 4);
    _globo(p, 'idea', 4);
  }

  // ---------------------------------------------------------------- Vienen a buscarte

  /// Quien tiene algo urgente que decir se acerca. Dos veces al día, como mucho.
  void _buscan() {
    if (dia < 2 || !enPie || (marcas['buscan_$dia'] ?? 0) > 1 || gente.any((p) => p.busca > paso) || !_pasa(.3)) return;
    Persona? mejor;
    var n = .62;
    for (final p in gente) {
      if (p.preso > 0 || p.enferma || p.rebelde || p.fase > 1 || p.edad < 6 || (p.charlado['charla'] ?? -9) > dia - 2 || p.hace == Hace.duerme) continue;
      final t = _temaPara(p);
      // Quien no se fía de tu palabra no viene a pedir nada.
      final u = t == null ? 0 : t.urge(this, p) * (.6 + .6 * p.palabra.media) + p.carino / 400;
      if (u > n) {
        n = u.toDouble();
        mejor = p;
      }
    }
    if (mejor == null) return;
    marcas
      ..removeWhere((k, _) => k.startsWith('buscan_') && k != 'buscan_$dia')
      ..update('buscan_$dia', (x) => x + 1, ifAbsent: () => 1);
    mejor
      ..busca = paso + 3 * pasosPorHora
      ..destino = null;
    _globo(mejor, 'aviso', 3);
    cuenta('${mejor.nombre} te está buscando.');
  }

  void _espera(Persona p) {
    if (p.busca == 0) return;
    if (p.busca <= paso) {
      p.busca = 0;
      _carino(p, -3);
      recuerda(p, 'Te buscó y no le hiciste caso', apoyo: -3);
      return;
    }
    if (p.sitio.a(yo.sitio) > 1.6) p.destino = yo.sitio;
  }
}
