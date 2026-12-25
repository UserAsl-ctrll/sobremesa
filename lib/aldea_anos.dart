part of 'aldea_reglas.dart';

/// El tiempo largo: inviernos que se suceden, gente que nace, crece y muere, qué clase de pueblo sois y lo que queda de ti.

/// Cuánto se salta cada vez, y cuántos inviernos puede vivir quien gobierna.
const anosEntre = 6, ultimoInvierno = 5;

/// Más gente no cabe: ni en el muro, ni en la cabeza de quien juega.
const maxGente = 44;

/// Qué clase de pueblo sois. No depende de las casas sino de cómo vivís: hay que cumplirlo todo a la vez una noche.
enum Epoca {
  refugio('Refugio', 'Gente que se ha juntado para no morir', ''),
  comunidad('Comunidad', 'Ya no sois desconocidos con el mismo miedo', 'Todo el mundo tiene un poco más de ánimo'),
  ley('Pueblo con ley', 'Las normas se cumplen porque son vuestras', 'La gente te discute menos'),
  oficios('Pueblo de oficios', 'Hay quien sabe hacer las cosas, y quien aprende', 'Se investiga un 20 % más rápido'),
  memoria('Pueblo con memoria', 'Lo que sois ya no depende de ti', 'Quien nace aquí aprende el doble');

  const Epoca(this.nombre, this.texto, this.da);
  final String nombre, texto, da;
}

/// Lo que trae cada invierno a partir del segundo. Se sabe desde la primavera: da tiempo a prepararse.
enum Prueba {
  hambre('El del hambre', 'En el bosque queda la mitad de caza, y el lago da menos', 'Llenad la despensa y cuidad el huerto'),
  hielo('El del hielo', 'Hace mucho más frío y hay ventiscas cada pocos días', 'Hará falta casi el doble de leña'),
  fiebre('El de la fiebre', 'La tos pasa de casa en casa el doble de rápido', 'Guardad medicinas y formad a quien cure'),
  hordas('El de las hordas', 'Los muertos vienen en horda cada cinco días', 'Reforzad el muro y armad a la guardia');

  const Prueba(this.nombre, this.texto, this.consejo);
  final String nombre, texto, consejo;
}

extension Anos on Aldea {
  /// La prueba de un invierno. El primero no trae ninguna; los demás, una distinta cada vez.
  Prueba? pruebaDe(int c) => c < 2 ? null : Prueba.values[(semilla + c) % Prueba.values.length];
  Prueba? get prueba => verde ? null : pruebaDe(ciclo);

  int get ciclo => inicios.length;
  int get inicio => inicios.last;

  /// El día de este invierno. `dia` cuenta desde el principio de la partida y nunca vuelve atrás.
  int get diaInv => dia - inicio;
  bool get verde => diaInv > finInvierno;

  /// Cada invierno viene un poco peor que el anterior.
  double get fuerza => invierno.fuerza * (1 + .4 * (ciclo - 1));

  /// Cómo se dice un día: «5», o «5 del invierno 2» si no es de este.
  String cuando(int d) {
    final k = inicios.lastIndexWhere((x) => d > x), n = d - inicios[max(0, k)];
    return ciclo == 1 || k == ciclo - 1 ? '$n' : '$n del invierno ${max(0, k) + 1}';
  }

  /// Años que han pasado desde que llegasteis, sin contar los días.
  int get anos => (ciclo - 1) * anosEntre;

  // ---------------------------------------------------------------- Qué pueblo sois

  /// Lo que hace falta para llegar a una época: qué, si ya está, y cuánto hay.
  List<(String, bool, String)> faltaPara(Epoca e) {
    (String, bool, String) n(String t, num hay, num falta) => (t, hay >= falta, '${min(hay, falta).floor()} de $falta');
    final amigos = adultos.where((p) => p.trato.values.where((t) => t > 45).length > 1).length;
    return switch (e) {
      Epoca.refugio => const [],
      Epoca.comunidad => [
          n('Ser veinte personas', gente.length, 20),
          ('Que nadie duerma al raso', alRaso.isEmpty, alRaso.isEmpty ? 'Hecho' : 'Faltan ${alRaso.length} camas'),
          n('Que haya diez personas con buenas amistades', amigos, 10),
        ],
      Epoca.ley => [
          n('Tener cuatro leyes que ya sean costumbre', Ley.values.where((l) => rige(l) && costumbre(l)).length, 4),
          ('Veinte días sin guerra dentro del muro', dia >= (marcas['guerra'] ?? -20) + 20, dia >= (marcas['guerra'] ?? -20) + 20 ? 'Hecho' : 'Faltan ${(marcas['guerra'] ?? 0) + 20 - dia} días'),
          n('Que la mitad se fíe de tu palabra', adultos.isEmpty ? 0 : adultos.where((p) => p.palabra.media > .55).length * 100 ~/ adultos.length, 50),
        ],
      Epoca.oficios => [
          ('Haber pasado un invierno en pie', ciclo > 1 || verde, ciclo > 1 || verde ? 'Hecho' : 'Faltan ${finInvierno + 1 - diaInv} días'),
          n('Saber hacer dieciséis inventos', inventos.length, 16),
          n('Que ocho personas dominen su oficio', adultos.where((p) => p.oficio != null && p.sabe(p.oficio!) >= 1.45).length, 8),
          ('Tener escuela', hay(Edificio.escuela), hay(Edificio.escuela) ? 'Hecho' : 'Falta'),
        ],
      Epoca.memoria => [
          n('Haber pasado dos inviernos', ciclo - (verde ? 0 : 1), 2),
          n('Que ocho personas hayan nacido aquí', gente.where((p) => p.deAqui).length, 8),
          n('Que alguien haya escrito lo que sabéis', hechosDe(Afan.escribir), 1),
        ],
    };
  }

  Epoca? get siguienteEpoca => epoca.index + 1 < Epoca.values.length ? Epoca.values[epoca.index + 1] : null;
  void _maduran() {
    final e = siguienteEpoca;
    if (e == null || !pensando || faltaPara(e).any((x) => !x.$2)) return;
    epoca = e;
    anales.add((ciclo, 'Desde entonces fuisteis ${_min(e.nombre)}.'));
    for (final p in gente) {
      recuerda(p, 'El día que fuisteis ${_min(e.nombre)}', animo: 8, apoyo: 4);
      _globo(p, 'fiesta', 5);
    }
    cuenta('${e.texto}. Ya sois ${_min(e.nombre)}. ${e.da}.', gordo: true);
  }

  // ---------------------------------------------------------------- Nacer aquí

  /// Quien nace aquí sale a los suyos, y también al sitio donde nace.
  void _sale(Persona n, Persona a, Persona b) {
    double mezcla(double x, double y) => ((x + y) / 2 + (z.nextDouble() - .5) * .3).clamp(0, 1);
    n
      ..nacida = dia
      ..libertad = mezcla(a.libertad, b.libertad)
      ..igualdad = mezcla(a.igualdad, b.igualdad)
      ..orden = mezcla(a.orden, b.orden);
    if (_pasa(.6)) {
      final r = _uno([...a.rasgos, ...b.rasgos]);
      if (n.rasgos.every((x) => x.index ~/ 2 != r.index ~/ 2)) n.rasgos = [r, n.rasgos.last];
    }
    n.origen = [n.libertad, n.igualdad, n.orden];
  }

  // ---------------------------------------------------------------- Dejar pasar los años

  /// Lo que impide dejar pasar los años. Nada, si se puede.
  String? get frenaAnos => !verde
      ? 'Solo cuando llega la primavera'
      : ciclo >= ultimoInvierno
          ? 'Has visto ya cinco inviernos. Toca dejar paso'
          : fuera || expediciones.isNotEmpty
              ? 'Hay gente fuera, y tiene que volver'
              : guerra || ataque
                  ? 'Ahora no es momento'
                  : gente.any((p) => p.rebelde)
                      ? 'Hay una protesta en la plaza'
                      : null;

  /// Si hay algo a medias, los años esperan a que se acabe.
  String esperaAnos() {
    if (frenaAnos case final t?) {
      marcas['salto'] = dia;
      return '$t. En cuanto se pueda, pasarán los años.';
    }
    pasanAnos();
    return '';
  }

  /// Pasan seis años de golpe: lo que hicisteis se vuelve costumbre, y quien era pequeño ya vota.
  void pasanAnos() {
    if (frenaAnos != null) return;
    final antes = gente.length, libro = <String>[], idos = <String>[], nacen = <String>[], parejas = <String>[];
    asuntos.clear();
    zombis.clear();
    promesas.clear();
    caso = null;
    for (var a = 0; a < anosEntre; a++) {
      for (final p in [...gente]) {
        p.edad++;
        if (p.edad > 58 && _pasa((p.edad - 55) * .017 * (hay(Edificio.enfermeria) ? .7 : 1)) && gente.length > 12) {
          idos.add(p.nombre);
          _seVa(p);
        } else if (p.pareja < 0 && p.edad > 19 && p.edad < 48 && _pasa(.3)) {
          final l = [for (final q in adultos) if (q != p && q.pareja < 0 && q.edad > 19 && (q.edad - p.edad).abs() < 13 && p.con(q.id) > 0 && !p.padres.contains(q.id) && !q.padres.contains(p.id) && !p.padres.any(q.padres.contains)) q];
          if (l.isNotEmpty) {
            final q = l.reduce((x, y) => p.con(x.id) > p.con(y.id) ? x : y);
            _empareja(p, q);
            parejas.add('${p.nombre} con ${q.nombre}');
          }
        }
      }
      for (final p in [...gente]) {
        final q = persona(p.pareja);
        if (q == null || p.id > q.id || p.edad > 43 || q.edad > 43 || p.menor || gente.length >= techo + 6 || gente.length >= maxGente || !_pasa(.3)) continue;
        final n = _nace(0, donde: centro)..padres = [p.id, q.id];
        _sale(n, p, q);
        for (final x in [p, q]) {
          _trato(x, n, 85);
        }
        nacen.add(n.nombre);
      }
      for (final p in gente) {
        for (var k = 0; k < 12; k++) {
          _costumbreEn(p);
        }
      }
      for (var k = 0; k < 6; k++) {
        _arraigaCallando();
      }
    }
    for (final p in gente) {
      // Lo que dolía queda como parte de su vida, no como herida.
      final fuerte = [for (final r in p.recuerdos) if (r.apoyo.abs() + r.animo.abs() > 9) r]..sort((x, y) => (y.apoyo.abs() + y.animo.abs()).compareTo(x.apoyo.abs() + x.animo.abs()));
      for (final r in fuerte.take(3).toList()..sort((x, y) => x.dia - y.dia)) {
        p.vida.add((r.dia, r.texto));
      }
      while (p.vida.length > 30) {
        p.vida.removeAt(0);
      }
      p
        ..recuerdos = []
        ..poso.fillRange(0, 3, 0)
        ..nervio.clear()
        ..salud = min(100, p.salud + 60)
        ..hambre = 0
        ..miedo = 6
        ..enfermedad = 0
        ..mordida = -1
        ..preso = 0
        ..huelga = 0
        ..fase = 0
        ..carino *= .6
        ..charlado = {}
        ..afan = null
        ..globoHasta = 0
        ..carga = 0
        ..destino = null
        ..animo = 60
        ..descansa = 0
        ..regalo = 0
        ..giro = 0
        ..inmune = 0;
      p.palabra.n = min(p.palabra.n, 3);
      p.trato.updateAll((_, x) => x * .85);
      for (final o in Oficio.values) {
        if (p.deAqui || p.edad < 24) p.mana[o] = min(1.2, p.sabe(o) + (cuantos(Oficio.educador) > 0 || hay(Edificio.escuela) ? .16 : .06) * (epoca == Epoca.memoria ? 2 : 1));
      }
      if (p.oficio case final o?) p.mana[o] = min(1.8, p.sabe(o) + .12);
      if (p.mayor) p.fijo = false;
      if (!_puede(p)) p.oficio = null;
    }
    // La aldea también crece: lo que tocaba levantar, levantado está.
    var obras = 0;
    for (var k = 0; k < 7; k++) {
      final m = meta;
      if (m == null) break;
      if (m.casa case final c?) {
        if (c.que == Edificio.tienda) c.futuro = Edificio.cabana;
        c.falta = 0;
        _alzada(c);
      } else if (m.que case final e?) {
        casas.add(Casa(e, _hueco));
      } else {
        _ensancha();
        ensanche = 0;
      }
      obras++;
    }
    for (final c in casas) {
      if (c.enObra) _alzada(c..falta = 0);
    }
    for (final t in muro) {
      t
        ..vida = 1
        ..nivel = max(t.nivel, muroPosible);
    }
    var ideas = 0;
    for (var k = 0; k < 3 && posibles.isNotEmpty; k++) {
      inventos.add(_uno([for (final i in posibles) for (var n = 0; n < (i.rama == mira ? 3 : 1); n++) i]));
      ideas++;
    }
    for (final v in vecinas) {
      if (v.caida) continue;
      v
        ..gente = (v.gente * (.75 + z.nextDouble() * .7)).clamp(8, 60)
        ..riqueza = (v.riqueza + (z.nextDouble() - .45) * 50).clamp(5, 100)
        ..trato *= .7;
    }
    for (final f in facciones) {
      f
        ..trato *= .4
        ..promesa = -1;
    }
    talados.removeWhere((_, d) => d < 9999);
    hachazos.clear();
    hechos.clear();
    tiros.clear();
    this.sucesos.clear();
    fuegos.clear();
    prevista = [];
    oferta = [];
    bandera = bandera2 = null;
    cola.clear();
    tajo = Turno.libre;
    _otraTrama();
    disparos.clear();
    mentira.clear();
    plan = null;
    caza = 1;
    exigencia = 0;
    cronica.removeWhere((x) => !x.$3);
    primavera = false;
    yo
      ..salud = 100
      ..con = -1
      ..ayuda = false
      ..destino = null
      ..ocupado = 0
      ..caido = 0;
    // A las ocho de la mañana del día siguiente empieza otro invierno.
    paso = dia * pasosPorDia;
    inicios.add(dia - 1);
    marcas.removeWhere((k, _) => !const {'etapa', 'autor', 'hechos', 'fundada'}.contains(k) && !k.startsWith('muro'));
    marcas
      ..['eleccion'] = dia + cadaEleccion
      ..['mandato'] = dia
      ..['ventisca'] = 9999;
    comida = min(gastoComida * 6, comida + gastoComida * 5);
    madera = min(gastoMadera * 14, madera + gastoMadera * 6);
    piedra += 20;
    hierro += 4;
    medicina = max(medicina, 6);
    _forja = 0;
    organiza();
    for (var k = 0; k < 2 * cuantos(Oficio.herrero) && mejorArma != Arma.palo; k++) {
      armas.update(mejorArma, (x) => x + 1, ifAbsent: () => 1);
    }
    _reparteCamas();
    _manadas();
    for (final p in gente) {
      p
        ..sitio = p.techo ? camaDe(p) : _cerca(centro, 5)
        ..apoyo = _llega(razonesApoyo(p)).toDouble();
    }
    _corrillo();
    String lista(List<String> l) => l.length < 5 ? _enFila(l) : '${l.take(3).join(', ')} y ${l.length - 3} más';
    libro
      ..add('Pasan $anosEntre años. Erais $antes y sois ${gente.length}.')
      ..addAll([if (nacen.isNotEmpty) 'Nacen ${lista(nacen)}.', if (idos.isNotEmpty) 'Se despiden, con muchos años, ${lista(idos)}.', if (parejas.isNotEmpty) 'Se juntan ${lista(parejas)}.', if (obras > 0) 'Se levantan $obras obras.', if (ideas > 0) 'Se descubre: ${_enFila([for (final i in inventos.toList().reversed.take(ideas)) _min(i.nombre)])}.']);
    final c = [for (final l in Ley.values) if (rige(l) && !l.soloDictadura && costumbre(l)) opcion(l).costumbre];
    if (c.isNotEmpty) libro.add('Quien es joven no conoce otra cosa: ${_enFila(c.take(3).toList())}.');
    for (final t in libro) {
      anales.add((ciclo, t));
    }
    _rueda(Toma.anos, 'Pasan seis años. Erais $antes y sois ${gente.length}.');
    cuenta('Empieza el invierno $ciclo. ${libro.join(' ')}', gordo: true);
    if (prueba case final x?) cuenta('Será un invierno de los que se recuerdan. ${x.nombre}: ${_min(x.texto)}.', gordo: true);
  }

  String _enFila(List<String> l) => l.length < 2 ? l.join() : '${l.take(l.length - 1).join(', ')} y ${l.last}';

  /// Acaba una obra sin contarlo: fue hace años.
  void _alzada(Casa c) {
    if (c.futuro case final f?) {
      c
        ..que = f
        ..nivel = 1
        ..futuro = null;
    } else {
      c.nivel = min(c.nivel + 1, 3);
    }
  }

  void _arraigaCallando() {
    for (final l in Ley.values) {
      if (rige(l) && !l.soloDictadura) arraigos[l] = min(100, arraigo(l) + 1.6);
    }
  }

  /// Muere en su cama, hace años. No hay entierro que ver, pero sí tumba.
  void _seVa(Persona p) {
    gente.remove(p);
    tumbas.add(terreno.tumba(tumbas.length));
    rollo.vecino(p.id)
      ?..hasta = horas
      ..muerto = true;
    for (final q in gente) {
      if (q.con(p.id) > 55) _alVivir(q, 'Perdió a ${p.nombre}, con muchos años');
      if (q.pareja == p.id) q.pareja = -1;
      q.trato.remove(p.id);
    }
    for (final b in bichos) {
      if (b.dueno == p.id) b.dueno = -1;
    }
  }

  // ---------------------------------------------------------------- Dejar el mando

  /// Quién seguiría si lo dejas: a quien más escuchan de quienes piensan como la aldea.
  Persona? get relevo {
    final l = [for (final p in adultos) if (p.preso == 0 && p.edad < 62) p];
    if (l.isEmpty) return null;
    double vale(Persona p) => p.carisma * 40 + p.trato.values.fold(0.0, (n, x) => n + x) / max(1, p.trato.length) + (p.id == marcas['aspira'] ? 25 : 0) + p.carino * .15;
    return l.reduce((a, b) => vale(a) >= vale(b) ? a : b);
  }

  /// Te vas porque quieres, que es lo raro.
  String retirate() {
    final p = relevo;
    retirada = true;
    causa = Causa.retirada;
    final_ = 'Dejas el mando por tu propio pie, después de ${ciclo == 1 ? 'un invierno' : '$ciclo inviernos'}. ${p == null ? 'La aldea decide por su cuenta' : '${p.nombre} ocupa tu sitio'}. Quedan ${gente.length} personas vivas.';
    return final_!;
  }

  /// Lo que queda de ti, dicho en claro. Sale de lo que ha pasado, no de una nota.
  List<String> get legado {
    final r = <String>[], c = [for (final l in Ley.values) if (rige(l) && !l.soloDictadura && costumbre(l)) opcion(l).costumbre], jefa = relevo;
    r.add(c.isEmpty ? 'Ninguna de tus leyes llegó a ser costumbre. La siguiente persona empezará de cero.' : 'Sin que nadie lo mande, seguirán con esto: ${_enFila(c.take(4).toList())}.');
    if (gente.isNotEmpty) {
      double m(int k) => gente.fold(0.0, (n, p) => n + eje(p, k)) / gente.length;
      double o(int k) => gente.fold(0.0, (n, p) => n + p.origen[k]) / gente.length;
      final k = [0, 1, 2].reduce((a, b) => (m(a) - o(a)).abs() > (m(b) - o(b)).abs() ? a : b), d = m(k) - o(k);
      if (d.abs() > .03) r.add('Contigo aprendieron a valorar ${d > 0 ? 'más' : 'menos'} ${ejes[k]}.');
      final giran = gente.where((p) => p.giros.isNotEmpty).length;
      if (giran > 0) r.add('${giran == 1 ? 'Una persona ya no es' : '$giran personas ya no son'} como cuando ${giran == 1 ? 'llegó' : 'llegaron'}.');
    }
    final quieren = adultos.where((p) => p.carino >= 45).length, no = adultos.where((p) => p.carino <= -30).length;
    r.add(quieren > no * 2 && quieren > 2 ? '$quieren personas hablarán bien de ti cuando no estés.' : no > quieren ? 'Tu nombre se dirá en voz baja: ${no == 1 ? 'hay quien no te perdona' : '$no personas no te perdonan'}.' : 'Hablarán de ti lo justo. Ni estatua ni insultos.');
    final hijos = gente.where((p) => p.deAqui).length;
    if (hijos > 0) r.add('${hijos == 1 ? 'Una persona que nació' : '$hijos personas que nacieron'} aquí ${hijos == 1 ? 'no conocerá' : 'no conocerán'} otro mundo.');
    if (retirada && jefa != null) {
      final x = jefa.orden > .6 && jefa.libertad < .5 ? 'Mandará con mano firme' : jefa.igualdad > .6 ? 'Lo repartirá todo' : jefa.libertad > .6 ? 'Mandará lo menos posible' : 'Irá con cuidado';
      r.add('$x ${jefa.nombre}, que ocupa tu sitio.');
    }
    if (epoca.index > 0) r.add('Llegasteis como un refugio. Ahora sois ${_min(epoca.nombre)}.');
    return r;
  }
}
