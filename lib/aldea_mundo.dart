part of 'aldea_reglas.dart';

/// Un sitio del mapa grande. `queda` es lo que falta por llevarse, y cada partida empieza con otra cantidad.
class Lugar {
  Lugar(this.sitio, this.x, this.y, this.queda);
  final Sitio sitio;
  final double x, y;
  double queda;
}

/// Otra aldea. Vive su propia historia, la mires o no.
class Vecina {
  Vecina(this.nombre, this.lider, this.x, this.y, this.gobierno, this.vende, this.compra);
  final String nombre, lider, vende, compra;
  final double x, y;
  Gobierno gobierno;

  /// Cuánta gente son, lo bien que comen (0 a 100) y lo que piensan de ti (-100 a 100).
  double gente = 20, riqueza = 50, trato = 0;
  bool conocida = false, aliada = false, caida = false;

  /// Con quienes se puede hablar allí. La primera es quien manda. Nacen la primera vez que vas.
  List<Persona> paisanos = [];

  /// Ya os han enseñado lo que sabían hacer.
  bool ensenado = false;
  double get fuerza => gente * (.35 + riqueza / 250);
  List<Object> aJson() => [nombre, lider, x, y, gobierno.name, vende, compra, gente, riqueza, trato, conocida, aliada, caida, [for (final p in paisanos) p.aJson()], ensenado];
  static Vecina de(List<dynamic> j) {
    double n(int i) => (j[i] as num).toDouble();
    return Vecina(j[0] as String, j[1] as String, n(2), n(3), Gobierno.values.byName(j[4] as String), j[5] as String, j[6] as String)
      ..gente = n(7)
      ..riqueza = n(8)
      ..trato = n(9)
      ..conocida = j[10] as bool
      ..aliada = j[11] as bool
      ..caida = j[12] as bool
      ..paisanos = [if (j.length > 13) for (final p in j[13] as List) Persona.de(p as Map<String, dynamic>)]
      ..ensenado = j.length > 14 && j[14] as bool;
  }
}

/// Gente que ha salido. Mientras tanto no come, no trabaja y no vota en la aldea.
class Expedicion {
  Expedicion(this.lugar, this.aldea, this.mision, this.viaje, this.sale, this.llega, this.vuelve, this.gente);

  /// El número del sitio o de la aldea. El otro, -1.
  final int lugar, aldea;
  final Mision mision;
  final Viaje viaje;
  final int sale;
  int llega, vuelve;
  final List<Persona> gente;

  /// Quienes no volverán. En casa no se sabe hasta el regreso.
  List<Persona> caidos = [];
  Map<String, double> carga = {};
  bool llegado = false;
  int nuevos = 0;

  /// Vas tú. `nuevas` son quienes se han unido por el camino, y `rebuscado`, los rincones que habéis vaciado.
  bool vas = false, malherido = false;
  List<int> nuevas = [];
  int rebuscado = 0;

  /// De quienes han caído, la persona a la que más quería alguien. O nadie.
  Persona? lloradas(Persona p) => caidos.where((x) => p.vida.any((v) => v.$2 == 'Perdió a ${x.nombre}') || p.recuerdos.any((r) => r.con == x.id && r.texto.startsWith('Perdió'))).firstOrNull;

  /// Lo que cabe en total.
  double get cabe => (gente.length + (vas ? 1 : 0)) * viaje.carga;
  Persona? get jefe => gente.isEmpty ? null : gente.reduce((a, b) => a.carisma >= b.carisma ? a : b);
  Map<String, dynamic> aJson() => {'l': lugar, 'a': aldea, 'm': mision.name, 'v': viaje.name, 's': sale, 'll': llega, 'r': vuelve, 'g': [for (final p in gente) p.aJson()], 'c': [for (final p in caidos) p.aJson()], 'k': carga, 'h': llegado, 'n': nuevos, if (vas) ...{'y': true, 'mh': malherido, 'nn': nuevas, 'rb': rebuscado}};
  static Expedicion de(Map<String, dynamic> j) {
    List<Persona> l(String k) => [for (final p in j[k] as List) Persona.de(p as Map<String, dynamic>)];
    return Expedicion(j['l'] as int, j['a'] as int, Mision.values.byName(j['m'] as String), Viaje.values.byName(j['v'] as String), j['s'] as int, j['ll'] as int, j['r'] as int, l('g'))
      ..caidos = l('c')
      ..carga = {for (final e in (j['k'] as Map).entries) e.key as String: (e.value as num).toDouble()}
      ..llegado = j['h'] as bool
      ..nuevos = j['n'] as int
      ..vas = j['y'] == true
      ..malherido = j['mh'] == true
      ..nuevas = [...?(j['nn'] as List?)?.cast<int>()]
      ..rebuscado = j['rb'] as int? ?? 0;
  }
}

/// Tamaño del mapa grande, y dónde estáis en él.
const mundoAncho = 180.0, mundoAlto = 130.0, casaMundo = (90.0, 68.0);

/// Lo que hay al otro lado del bosque: máquinas en las puertas, expediciones y otras aldeas.
extension Fuera on Aldea {
  void _creaMundo() {
    // Los de tierra, alrededor; los de agua, al sudoeste, donde está el mar.
    const donde = {Sitio.barrio: (112.0, 46.0), Sitio.granja: (66.0, 48.0), Sitio.hospital: (134.0, 66.0), Sitio.biblioteca: (92.0, 24.0), Sitio.cuartel: (120.0, 98.0), Sitio.isla: (30.0, 104.0), Sitio.faro: (52.0, 118.0)};
    lugares = [for (final MapEntry(key: s, value: (x, y)) in donde.entries) Lugar(s, x + z.nextInt(9) - 4, y + z.nextInt(7) - 3, .7 + z.nextDouble() * .7)];
    final n = [...nombresVecinas], l = [...nombresLideres], g = [...Gobierno.values];
    String saca(List<String> x) => x.removeAt(z.nextInt(x.length));
    vecinas = [
      for (final (x, y) in const [(34.0, 28.0), (152.0, 28.0), (156.0, 108.0)])
        () {
          final que = ['comida', 'madera', 'hierro', 'medicina'], v = saca(que), c = saca(que);
          return Vecina(saca(n), saca(l), x + z.nextInt(13) - 6, y + z.nextInt(9) - 4, g.removeAt(z.nextInt(g.length)), v, c)
            ..gente = 14.0 + z.nextInt(16)
            ..riqueza = 35.0 + z.nextInt(35)
            ..trato = z.nextInt(41) - 20.0;
        }(),
    ];
  }

  // ---------------------------------------------------------------- Máquinas

  /// Dónde se plantan: junto a las puertas norte, sur, oeste y este.
  List<Punto> get puestos => [Punto(30.2, muroA + 2.6), Punto(30.2, muroB - 1.6), Punto(muroA + 2, 30.6), Punto(muroB - 2, 30.6)];

  /// Quienes pueden manejar una máquina ahora.
  int get artilleros => _guardias.where((p) => p.preso == 0 && !p.rebelde && p.salud > 35 && !p.enferma).length;
  bool conoce(Maquina m) => m.tras.any(sabe);
  bool puedeMontar(Maquina m, int puesto) => conoce(m) && maquinas[puesto] != m && madera >= m.madera && hierro >= m.hierro;
  void monta(Maquina m, int puesto) {
    if (!puedeMontar(m, puesto)) return;
    madera -= m.madera;
    hierro -= m.hierro;
    maquinas[puesto] = m;
    cuenta('Queda montada en la puerta ${const ['norte', 'sur', 'oeste', 'este'][puesto]}: ${m.nombre.toLowerCase()}.', gordo: true);
  }

  void _artilleria() {
    tiros.removeWhere((t) => t.$4 < paso - 3);
    if (guerra) return;
    var manos = artilleros;
    for (final e in [...maquinas.entries]) {
      if (manos-- <= 0) return;
      final m = e.value, de = puestos[e.key];
      if ((paso + e.key) % (tiene(Ventaja.catapulta) ? max(1, m.cada ~/ 2) : m.cada) != 0 || m == Maquina.escorpion && madera < 1 || m == Maquina.canon && hierro < .25) continue;
      // Nunca dentro del muro: ahí está la gente.
      final l = [for (final x in zombis) if (!dentro(x.sitio) && x.sitio.a(de) < m.alcance) x];
      if (l.isEmpty) continue;
      int juntos(Zombi x) => l.where((y) => y.sitio.a(x.sitio) <= m.radio).length;
      final x = l.reduce((a, b) => m == Maquina.escorpion ? (a.vida >= b.vida ? a : b) : (juntos(a) >= juntos(b) ? a : b)), al = x.sitio;
      if (m == Maquina.escorpion) madera -= 1;
      if (m == Maquina.canon) hierro -= .25;
      tiros.add((de, al, m, paso));
      for (final y in l) {
        if (y.sitio.a(al) <= m.radio) _dana(y, m.dano * (y == x ? 1 : .7));
      }
      if (m == Maquina.canon && _pasa(.012)) {
        maquinas.remove(e.key);
        cuenta('¡El cañón revienta! Hay humo, cejas quemadas y un agujero en la nieve.', gordo: true);
      }
    }
  }

  // ---------------------------------------------------------------- Expediciones

  Expedicion? enViaje(Viaje v) => expediciones.where((e) => e.viaje == v).firstOrNull;
  bool puedeViaje(Viaje v, {bool agua = false}) => enViaje(v) == null && (agua ? v == Viaje.barco && (sabe(Invento.redes) || sabe(Invento.barca)) : v != Viaje.barco);
  List<Persona> get disponibles => [for (final p in adultos) if (p.preso == 0 && !p.enferma && p.salud > 45 && p.mordida < 0 && !p.rebelde) p];
  /// Las tres personas que mejor lo harían, sin dejar el muro vacío.
  /// Quien iría aunque no se lo mandaras.
  bool quiereIr(Persona p) => !p.es(Rasgo.miedoso) && (p.es(Rasgo.valiente) || p.es(Rasgo.curioso) || p.prefiere == Oficio.explorador || p.carino > 35);

  /// Las tres personas más fuertes, y antes quien quiere ir.
  List<Persona> get equipo => ([...disponibles.where((p) => p.oficio != Oficio.guardia)]..sort((p, q) => (fuerzaDe([q]) * (quiereIr(q) ? 1.3 : 1)).compareTo(fuerzaDe([p]) * (quiereIr(p) ? 1.3 : 1)))).take(3).toList();
  int diasIda(int lugar) => lugar < 0 ? 2 : lugares[lugar].sitio.dias;
  double provisiones(int n, int lugar) => n * diasIda(lugar) * 2 * .8;

  /// Lo que valen juntas para salir del paso, con las armas que hay.
  double fuerzaDe(List<Persona> l) => l.fold(0.0, (n, p) => n + (.5 + .5 * max(p.sabe(Oficio.guardia), p.sabe(Oficio.explorador))) * (p.es(Rasgo.valiente) ? 1.25 : 1) * (p.salud / 100)) * (1 + mejorArma.dano * .22);

  /// Qué parte del peligro queda con esta gente: con más fuerza, menos.
  double riesgo(int lugar, List<Persona> l) => (lugar < 0 ? .1 : lugares[lugar].sitio.peligro) * 2.4 / (1 + fuerzaDe(l)) * (tiene(Ventaja.mapa) ? .5 : 1);

  /// Por qué no se puede salir, o nada si se puede.
  String? pega(int lugar, Viaje v, List<Persona> l, {bool vas = false}) {
    final n = l.length + (vas ? 1 : 0);
    if (guerra || ataque) return 'Ahora no se puede salir';
    if (vas && fuera) return 'Ya estás de viaje';
    if (vas && !enPie) return 'Todavía no te tienes en pie';
    if (n == 0) return 'Elige quién va';
    if (n > 6) return 'Como mucho, seis personas';
    if (adultos.length - l.length < 5) return 'Tienen que quedar cinco personas adultas en casa';
    if (!puedeViaje(v, agua: lugar >= 0 && lugares[lugar].sitio.agua)) return enViaje(v) != null ? 'Ya hay gente fuera así' : 'No se llega así';
    if (comida < provisiones(n, lugar)) return 'No hay comida para el viaje';
    return null;
  }

  /// Salen. Con `vas`, vas tú también, y `suplente` se queda al mando.
  bool manda(int lugar, int aldea, Mision m, Viaje v, List<Persona> l, {bool vas = false, int suplente = -1}) {
    if (pega(lugar, v, l, vas: vas) != null || aldea >= 0 && vecinas[aldea].caida || vas && m == Mision.saquear) return false;
    final n = l.length + (vas ? 1 : 0);
    comida -= provisiones(n, lugar);
    final ida = diasIda(lugar), e = Expedicion(lugar, aldea, m, v, dia, dia + ida, dia + ida * 2, [...l])..vas = vas;
    if (m == Mision.comerciar) {
      final q = vecinas[aldea].compra, lleva = min(_tengo(q) * .5, n * v.carga);
      _pon(q, -lleva);
      e.carga[q] = lleva;
    }
    for (final p in l) {
      recuerda(p, vas ? 'Salió de expedición contigo' : quiereIr(p) ? 'Salió a explorar porque quiso' : 'Le mandaste de expedición', apoyo: vas ? (p.es(Rasgo.miedoso) ? -1 : 6) : p.es(Rasgo.miedoso) ? -8 : quiereIr(p) ? 5 : p.apoyo < 40 ? -5 : -2);
      p
        ..destino = null
        ..huelga = 0;
      gente.remove(p);
    }
    expediciones.add(e);
    if (vas) _teVas(suplente >= 0 ? suplente : suplentes(l).firstOrNull?.id ?? -1);
    cuenta(vas ? 'Sales ${l.isEmpty ? 'sin compañía' : 'con ${_lista(l)}'} hacia ${_destinoDe(e)}. Se queda al mando ${alMando?.nombre ?? 'quien pueda'}.' : 'Salen ${_lista(l)} hacia ${_destinoDe(e)}. Volverán el día ${cuando(e.vuelve)}.', gordo: true);
    return true;
  }

  String _lista(List<Persona> l) => l.length == 1 ? l.first.nombre : '${l.take(l.length - 1).map((p) => p.nombre).join(', ')} y ${l.last.nombre}';
  String _destinoDe(Expedicion e) => e.aldea >= 0 ? vecinas[e.aldea].nombre : lugares[e.lugar].sitio.conArticulo;
  double _tengo(String k) => switch (k) { 'comida' => comida, 'madera' => madera, 'hierro' => hierro, 'medicina' => medicina, _ => saber };
  void _pon(String k, double n) {
    switch (k) {
      case 'comida':
        comida = max(0, comida + n);
      case 'madera':
        madera = max(0, madera + n);
      case 'hierro':
        hierro = max(0, hierro + n);
      case 'medicina':
        medicina = max(0, medicina + n);
      default:
        saber = max(0, saber + n);
    }
    if (n > 0 && k != 'saber') _suma(k, n);
  }

  String _cuentaCarga(Map<String, double> c) {
    final l = [for (final e in c.entries) if (e.value >= 1) '${e.value.round()} ${cosas[e.key]}'];
    return l.isEmpty ? 'nada' : l.length == 1 ? l.first : '${l.take(l.length - 1).join(', ')} y ${l.last}';
  }

  /// Cada cual se la juega. Quien cae, no vuelve.
  void _apuro(Expedicion e, double p) {
    for (final x in [...e.gente]) {
      if (!_pasa(p)) continue;
      x.salud -= 28 + z.nextInt(50);
      x.miedo = min(100, x.miedo + 15);
      if (x.salud <= 0) {
        e.gente.remove(x);
        e.caidos.add(x);
      } else {
        recuerda(x, 'Salió con heridas de una expedición', animo: -5);
      }
    }
  }

  /// Cada mañana: llegar, contar lo que pasa y volver.
  void _viajes() {
    for (final e in [...expediciones]) {
      if (ventisca && _toca('tormenta_${e.sale}_${e.viaje.name}', 2)) {
        if (!e.llegado) e.llega++;
        e.vuelve++;
        continue;
      }
      if (!e.llegado && dia >= e.llega) {
        if (asuntos.isNotEmpty) {
          e.vuelve++;
          e.llega++;
          continue;
        }
        e.llegado = true;
        if (e.lugar >= 0) marcas['visto${e.lugar}'] = dia;
        if (e.vas) {
          _llegas(e);
          continue;
        }
        e.aldea >= 0 ? _enAldea(e) : _enSitio(e);
      } else if (e.llegado && dia >= e.vuelve) {
        _regresa(e);
      }
    }
  }

  void _enSitio(Expedicion e) {
    final l = lugares[e.lugar], j = e.jefe!, i = expediciones.indexOf(e);
    final cabe = e.gente.length * e.viaje.carga;
    var hueco = cabe;
    l.sitio.botin.forEach((k, n) {
      final x = min(hueco, n * l.queda * (.8 + z.nextDouble() * .4));
      e.carga[k] = x;
      hueco -= x;
    });
    _apuro(e, riesgo(e.lugar, e.gente) * .55);
    if (e.gente.isEmpty) return;
    final jefe = e.gente.contains(j) ? j : e.jefe!, donde = l.sitio.conArticulo;
    final que = z.nextInt(5);
    final (titulo, texto, opciones) = switch (que) {
      0 => ('Una puerta cerrada', 'Detrás se oye arañar. Por la ventana se ve el doble de lo que ya llevan.', const [('Entrar', 'Traerán bastante más. Si salen'), ('Dejarla cerrada', 'Con lo que hay, basta')]),
      1 => ('Hay alguien vivo', 'Han encontrado a gente escondida que pide irse con ellos. Los muertos están cerca.', const [('Sacarla de ahí', 'Más peligro ahora, más manos después'), ('Seguir su camino', 'Quienes van lo recordarán')]),
      2 => ('El puente está helado', 'Cruzarlo ahorra un día. Cruje solo de mirarlo.', const [('Cruzar', 'Vuelven un día antes, si aguanta'), ('Dar la vuelta', 'Tardan un día más, y llegan')]),
      3 => ('No están solos', 'Otro grupo busca lo mismo. Nadie ha levantado un arma, todavía.', const [('Repartir', 'La mitad para cada grupo'), ('Echarlos', 'Todo para vosotros. Habrá golpes'), ('Marcharse', 'Sin nada, y sin heridas')]),
      _ => ('Se hace de noche', 'Pueden dormir allí y buscar otra mañana, o salir ya con lo que tienen.', const [('Quedarse una noche', 'Un poco más de todo. Un día más'), ('Volver ya', 'Lo que hay, y a casa')]),
    };
    asuntos.add(Asunto('camino_${const ['puerta', 'vivos', 'puente', 'otros', 'noche'][que]}', titulo, 'Nota de ${jefe.nombre}, desde $donde: «${_dicho(jefe)}». $texto ${e.caidos.isEmpty ? '' : 'La letra tiembla: no dice por qué.'}'.trim(), opciones, dato: i));
  }

  String _dicho(Persona p) => p.es(Rasgo.miedoso) ? 'Esto no me gusta nada' : p.es(Rasgo.alegre) ? 'Aquí hace un frío precioso' : p.es(Rasgo.grunon) ? 'La próxima vez vienes tú' : p.es(Rasgo.valiente) ? 'Todo bajo control' : p.apoyo < 40 ? 'Seguimos aquí, por si te importa' : 'Hemos llegado';

  void _enAldea(Expedicion e) {
    final v = vecinas[e.aldea];
    v.conocida = true;
    if (v.caida) {
      e.carga.clear();
      cuenta('La expedición llega a ${v.nombre} y no queda nadie.', gordo: true);
      return;
    }
    switch (e.mision) {
      case Mision.comerciar || Mision.buscar:
        final doy = e.carga[v.compra] ?? 0;
        e.carga = {v.vende: min(e.gente.length * e.viaje.carga * 1.2, doy * _precio(v))};
        v
          ..riqueza = min(100, v.riqueza + 6)
          ..trato = min(100, v.trato + 9);
        cuenta('En ${v.nombre} cambian ${_cuentaCarga({v.compra: doy})} por ${_cuentaCarga(e.carga)}.');
      case Mision.alianza:
        final si = _pasa((v.trato + 25) / 90 + e.jefe!.carisma * .3 + (v.gobierno == gobierno ? .15 : 0));
        v
          ..aliada = si
          ..trato = (v.trato + (si ? 25 : -4)).clamp(-100, 100);
        cuenta(si ? '${v.nombre} firma una alianza contigo.' : '${v.lider}, de ${v.nombre}, dice que todavía no hay confianza para una alianza.', gordo: true);
      case Mision.saquear:
        final suya = v.fuerza * (.7 + z.nextDouble() * .6), nuestra = fuerzaDe(e.gente) * 2.6, gana = nuestra > suya;
        _apuro(e, (suya / (nuestra + suya) * .8).clamp(.1, .75));
        if (gana && e.gente.isNotEmpty) {
          e.carga = {v.vende: min(e.gente.length * e.viaje.carga * .8, v.riqueza * .9), 'comida': v.vende == 'comida' ? 0 : v.riqueza * .3}..removeWhere((_, n) => n < 1);
          if (v.vende == 'comida') e.carga['comida'] = min(e.gente.length * e.viaje.carga, v.riqueza);
          v.riqueza *= .4;
        }
        v
          ..aliada = false
          ..trato = min(v.trato - 45, -45)
          ..gente = max(6, v.gente - 3);
        for (final o in vecinas) {
          if (o != v) o.trato = max(-100, o.trato - 12);
        }
        sucede('saqueo', q: v.nombre, ven: .3);
        cuenta(gana ? '${v.nombre} arde un rato. La expedición vuelve cargada.' : 'En ${v.nombre} os estaban esperando.', gordo: true);
    }
  }

  double _precio(Vecina v) => (v.compra == 'comida' || v.compra == 'madera' ? .35 : 2.2) * (v.vende == 'comida' || v.vende == 'madera' ? 2.6 : 1) * (.85 + v.trato / 250 + (v.aliada ? .15 : 0));

  void _regresa(Expedicion e) {
    // Si no queda nadie que vuelva, se espera un poco antes de darlo por perdido.
    if (e.gente.isEmpty && !e.vas && dia < e.vuelve + 2) return;
    expediciones.remove(e);
    for (final p in e.gente) {
      p
        ..sitio = _cerca(const Punto(28, 41), 1.5)
        ..destino = null
        ..hambre = min(100, p.hambre + 10);
      gente.add(p);
      final nueva = e.nuevas.contains(p.id);
      recuerda(p, nueva ? 'Llegó a la aldea contigo' : 'Volvió a casa de una expedición', animo: 9, apoyo: nueva ? 12 : 0);
      p.mana[Oficio.explorador] = min(1.8, p.sabe(Oficio.explorador) + .08);
      for (final q in e.gente) {
        if (p.id < q.id) _trato(p, q, 14);
      }
    }
    if (e.gente.isEmpty && !e.vas) {
      cuenta('Nadie ha vuelto ${'de ${_destinoDe(e)}'.replaceFirst('de el ', 'del ')}. Ya no se les espera.', gordo: true);
    } else {
      e.carga.forEach(_pon);
      if (e.lugar >= 0) {
        final l = lugares[e.lugar];
        l.queda = max(0, l.queda - (e.vas ? .1 * e.rebuscado : .4));
      }
      for (var k = 0; k < e.nuevos; k++) {
        final x = _nace(16.0 + z.nextInt(40), donde: const Punto(28, 41))..apoyo = 68;
        recuerda(x, 'Tu gente le sacó de entre los muertos', apoyo: 22, animo: 8);
        for (final y in gente) {
          if (y != x) _trato(x, y, e.gente.contains(y) ? 40 : 5);
        }
      }
      cuenta('${!e.vas ? 'Vuelven ${_lista(e.gente)}' : e.gente.isEmpty ? 'Vuelves' : 'Vuelves con ${_lista(e.gente)}, y'} con ${_cuentaCarga(e.carga)}${e.nuevos > 0 ? ' y ${e.nuevos == 1 ? 'una persona más' : '${e.nuevos} personas más'}' : ''}.', gordo: true);
      if (e.caidos.isEmpty) {
        for (final x in gente) {
          recuerda(x, 'La expedición volvió entera', animo: 5, apoyo: 3);
        }
      }
    }
    // Las malas noticias llegan con quienes vuelven.
    for (final p in e.caidos) {
      gente.add(p);
      _muere(p, 'lejos de casa');
    }
    if (e.vas) _vuelves(e);
  }

  // ---------------------------------------------------------------- Las otras aldeas

  void _vecindario() {
    for (final v in vecinas) {
      if (v.caida) continue;
      v
        ..riqueza = (v.riqueza + (z.nextDouble() - .5) * 9 + (50 - v.riqueza) * .03).clamp(5, 100)
        ..gente = max(4, v.gente + (v.riqueza > 60 ? .15 : v.riqueza < 25 ? -.4 : 0));
      final ideas = v.gobierno == gobierno ? 22 : v.gobierno == Gobierno.dictadura || gobierno == Gobierno.dictadura ? -16 : -4;
      v.trato = (v.trato + ((v.aliada ? 45 : ideas) - v.trato) * .025).clamp(-100, 100);
      if (_pasa(.012)) {
        v.gobierno = _uno([for (final g in Gobierno.values) if (g != v.gobierno) g]);
        if (v.conocida) cuenta('En ${v.nombre} ha caído el gobierno. Ahora mandan otros: ${v.gobierno.o.nombre.toLowerCase()}.', gordo: true);
      }
      if (diaInv > 10 && diaInv % 7 == 1 && _pasa((.3 - v.fuerza / 60) * fuerza)) {
        v
          ..caida = true
          ..aliada = false;
        final n = 1 + z.nextInt(4);
        cuenta('Hay humo en el horizonte. ${v.nombre} ha caído.', gordo: true);
        if (asuntos.isEmpty) asuntos.add(Asunto('forasteros', 'Vienen de ${v.nombre}', 'Su muro no aguantó. Llegan $n con lo puesto. Tenéis ${max(0, techo - gente.length)} camas libres.', const [('Abrir la puerta', 'Más manos y más bocas'), ('Tres días aparte', 'Entran más tarde y sin contagiar'), ('Que sigan su camino', 'No tienen otro sitio adonde ir')], dato: n * 100 + z.nextInt(100)));
      }
    }
    if (asuntos.isNotEmpty || dia < (marcas['vecinas'] ?? 5)) return;
    final l = [for (final v in vecinas) if (!v.caida) v];
    if (l.isEmpty) return;
    marcas['vecinas'] = dia + 2 + z.nextInt(3);
    final v = _uno(l), i = vecinas.indexOf(v), n = 8.0 + z.nextInt(10) + diaInv * .4 + (ciclo - 1) * 8;
    if (!v.conocida) {
      v.conocida = true;
      asuntos.add(Asunto('visita', '${v.lider}, de ${v.nombre}', 'Llega con dos personas y las manos a la vista. Son unas ${v.gente.round()} y viven en ${v.gobierno.o.nombre.toLowerCase()}. Les sobra ${falta(v.vende)} y les falta ${falta(v.compra)}.', [
        ('Cenar juntos', 'Cuesta 8 raciones. Se irán con buena impresión'),
        ('Hablar en la puerta', 'Educado y barato'),
        ('Que se marchen', 'Quien tiene miedo lo agradece'),
      ], dato: i));
    } else if (v.trato < -30) {
      asuntos.add(Asunto('tributo', '${v.nombre} exige tributo', '${v.lider} manda decir que quiere ${n.round()} raciones. Son unas ${v.gente.round()} personas y saben dónde estáis.', [
        ('Pagar', 'Se van. Y volverán a por más'),
        ('Negarte', 'Es probable que vengan a cogerlo'),
        ('Enseñarles las armas', _asusta(v) > .6 ? 'Parecéis más fuertes. Puede funcionar' : 'No parecéis más fuertes'),
      ], dato: i * 1000 + n.round()));
    } else if (v.aliada && _pasa(.4)) {
      asuntos.add(Asunto('socorro', '${v.nombre} pide ayuda', 'Una horda les rodea. Tenéis una alianza, y ${v.lider} te lo recuerda.', const [
        ('Mandar 18 raciones', 'Les ayudará a aguantar'),
        ('Mandar a tres guardias', 'Vuelven en cuatro días, si vuelven'),
        ('No hacer nada', 'Se acabó la alianza'),
      ], dato: i));
    } else {
      final doy = v.compra == 'comida' || v.compra == 'madera' ? 14.0 + z.nextInt(10) : 3.0 + z.nextInt(3);
      asuntos.add(Asunto('trueque', 'Un trineo de ${v.nombre}', 'Traen ${(doy * _precio(v)).round()} ${cosas[v.vende]} y quieren ${doy.round()} ${cosas[v.compra]}. Tenéis ${_tengo(v.compra).floor()}.', [
        ('Aceptar', 'Trato hecho'),
        ('Pedir más', 'Puede salir bien, o se van'),
        ('No, gracias', 'Otra vez será'),
      ], dato: i * 1000 + doy.round()));
    }
  }

  /// Una cosa, con su artículo.
  String falta(String k) => k == 'medicina' ? 'la medicina' : k == 'hierro' ? 'el hierro' : k == 'saber' ? 'ideas' : 'la $k';

  /// De 0 a 1, cuánto les impresionáis.
  double _asusta(Vecina v) => (fuerzaDe(_guardias) * 2 + maquinas.length * 5) / (fuerzaDe(_guardias) * 2 + maquinas.length * 5 + v.fuerza);

  /// Vienen a robar. Son personas: no muerden, y si la cosa va mal, huyen.
  void _asalto(Vecina v) {
    final n = (v.fuerza * .6 * fuerza).round().clamp(4, 14), a = atan2(v.y - casaMundo.$2, v.x - casaMundo.$1);
    for (var k = 0; k < n; k++) {
      final b = a + (z.nextDouble() - .5) * .5;
      zombis.add(Zombi(_ids++, Punto((28 + cos(b) * 27).clamp(0, lado - 1), (28 + sin(b) * 27).clamp(0, lado - 1)), Muerto.saqueador.vida, Muerto.saqueador));
    }
    marcas['asalto'] = n;
    v.trato = min(0, v.trato + 25);
    cuenta('¡Vienen a robar! Son $n de ${v.nombre}, con palos y sacos.', gordo: true);
    for (final p in gente) {
      p.miedo = min(100, p.miedo + 8);
    }
  }

  /// Los aliados se llevan por delante a parte de la horda.
  void _ayudan() {
    for (final v in vecinas) {
      if (!v.aliada || v.caida || zombis.isEmpty) continue;
      final n = min(zombis.length - 1, (v.gente / 5).round());
      if (n < 1) continue;
      zombis.removeRange(0, n);
      bajas += n;
      cuenta('${v.nombre} cumple su palabra: ha parado a $n en el camino.', gordo: true);
    }
  }

  // ---------------------------------------------------------------- Respuestas

  String _respondeFuera(Asunto a, int i) {
    if (a.tipo.startsWith('camino_')) {
      if (a.dato >= expediciones.length) return '';
      final e = expediciones[a.dato], r = riesgo(e.lugar, e.gente);
      if (e.gente.isEmpty) return '';
      void mas(double x) => e.carga.updateAll((_, n) => min(n * x, e.gente.length * e.viaje.carga * 1.5));
      switch (a.tipo) {
        case 'camino_puerta' when i == 0:
          mas(1.7);
          _apuro(e, r * .8);
          return 'Mandas decir que entren.';
        case 'camino_vivos':
          if (i == 1) {
            for (final p in e.gente) {
              recuerda(p, 'Dejasteis a gente atrás', animo: -9, apoyo: p.igualdad > .5 ? -8 : -2);
            }
            return 'Siguen su camino sin mirar atrás.';
          }
          e.nuevos = 1 + z.nextInt(3);
          _apuro(e, r * .6);
          return 'Los sacan por una ventana.';
        case 'camino_puente':
          if (i == 1) {
            e.vuelve++;
            return 'Dan la vuelta por el bosque.';
          }
          e.vuelve = max(dia + 1, e.vuelve - 1);
          if (_pasa(.25)) {
            mas(.4);
            _apuro(e, .35);
            return 'El hielo se abre. Pierden buena parte de la carga.';
          }
          return 'El puente aguanta.';
        case 'camino_otros':
          if (i == 0) {
            mas(.5);
            final l = [for (final v in vecinas) if (!v.caida) v];
            if (l.isNotEmpty) {
              final v = _uno(l)..conocida = true;
              v.trato = min(100, v.trato + 14);
              return 'Se reparten todo. Eran de ${v.nombre}.';
            }
            return 'Se reparten todo.';
          }
          if (i == 1) {
            _apuro(e, r);
            return 'Hay golpes, y al final se quedan solos.';
          }
          e.carga.clear();
          return 'Se marchan con las manos vacías.';
        case 'camino_noche' when i == 0:
          e.vuelve++;
          mas(1.3);
          _apuro(e, r * .3);
          return 'Se quedan a pasar la noche.';
      }
      return 'Hacen caso.';
    }
    final comercia = a.tipo == 'tributo' || a.tipo == 'trueque', k = comercia ? a.dato ~/ 1000 : a.dato;
    if (k < 0 || k >= vecinas.length) return '';
    final v = vecinas[k], n = comercia ? a.dato % 1000 : 0;
    void trato(double x) => v.trato = (v.trato + x).clamp(-100, 100);
    switch (a.tipo) {
      case 'visita':
        if (i == 0) comida = max(0, comida - 8);
        trato(const [22.0, 5.0, -20.0][i]);
        if (i == 2) _opinan((x) => x.miedo > 30, 'No te fiaste de los de fuera', 4);
        return const ['Se cuentan historias hasta tarde.', 'Se despiden con la mano.', 'Se van sin decir nada.'][i];
      case 'tributo':
        if (i == 0) {
          comida = max(0, comida - n);
          trato(12);
          sucede('tributo', q: v.nombre);
          return 'Cargan los sacos y se van riendo.';
        }
        final p = i == 1 ? .25 : _asusta(v);
        if (_pasa(p)) {
          trato(i == 1 ? 5 : 15);
          sucede('planta', q: v.nombre, ven: .3);
          return '${v.lider} se lo piensa mejor.';
        }
        marcas['asalto_de'] = k;
        marcas['asalto_dia'] = dia;
        return '${v.lider} sonríe y se marcha. Esta noche habrá que vigilar.';
      case 'trueque':
        if (i == 2) return 'Se van por donde han venido.';
        if (_tengo(v.compra) < n) return 'No tenéis bastante. Se van.';
        if (i == 1 && !_pasa(.45 + v.trato / 200)) {
          trato(-3);
          return 'Se ofenden y se van.';
        }
        final r = n * _precio(v) * (i == 1 ? 1.35 : 1);
        _pon(v.compra, -n.toDouble());
        _pon(v.vende, r);
        trato(7);
        return 'Trato hecho: ${r.round()} ${cosas[v.vende]}.';
      case 'socorro':
        if (i == 0) {
          comida = max(0, comida - 18);
          v.riqueza = min(100, v.riqueza + 18);
          trato(15);
          return 'La comida sale antes del mediodía.';
        }
        final g = [for (final p in _guardias) if (disponibles.contains(p)) p].take(3).toList();
        if (i == 1 && g.length == 3 && adultos.length > 8) {
          for (final p in g) {
            gente.remove(p);
          }
          final e = Expedicion(-1, k, Mision.alianza, Viaje.pie, dia, dia + 2, dia + 4, g)..llegado = true;
          _apuro(e, .18);
          expediciones.add(e);
          v.gente += 2;
          trato(35);
          return 'Tres guardias salen a defender ${v.nombre}: ${_lista(g)}.';
        }
        v.aliada = false;
        trato(-40);
        return i == 1 ? 'No hay tres guardias que mandar. ${v.nombre} no lo entiende.' : 'Nadie sale. ${v.nombre} rompe la alianza.';
    }
    return '';
  }
}
