part of 'aldea_reglas.dart';

/// Las hordas: qué viene y por dónde, cómo pelea cada clase, y lo que mandas tú en mitad del jaleo.
///
/// Aprenden: vuelven por el lado del muro donde les fue mejor, hasta que les va mal. Es la misma idea que el cerebro de la gente, en
/// pequeño: probar, apuntar el resultado y repetir lo que funciona. Las cifras de cada plaga están en `Plaga` y `Muerto`.
const lados = ['este', 'sur', 'oeste', 'norte'];

extension Hordas on Aldea {
  /// Una de cada tres veces prueba por otro sitio; si no, por donde más daño hizo. Devuelve el ángulo, en centésimas.
  int _porDonde() {
    var l = z.nextInt(4);
    if (!_pasa(.34)) {
      for (var k = 0; k < 4; k++) {
        if ((marcas['mella$k'] ?? 0) > (marcas['mella$l'] ?? 0)) l = k;
      }
    }
    marcas['lado'] = l;
    return ((l * pi / 2 + (z.nextDouble() - .5) * .9) * 100).round();
  }

  /// Cuánto les falta por llegar: de 0, saliendo del bosque, a 1, en el muro. Nada, si no viene nadie.
  double? get hordaCerca => marcas.containsKey('por') && hora >= 12 ? ((hora - 12) / 10).clamp(0, 1) : null;
  double get hordaRumbo => (marcas['por'] ?? 0) / 100;
  String get hordaLado => lados[marcas['lado'] ?? 0];

  /// Una barricada delante del lado por el que vienen: esa noche, el muro sufre la mitad.
  static const maderaBarricada = 12;
  bool get puedeBarricada => hordaCerca != null && marcas['barricada'] != dia && madera >= maderaBarricada + gastoMadera;
  void barricada() {
    if (!puedeBarricada) return;
    madera -= maderaBarricada;
    marcas['barricada'] = dia;
    cuenta('Estacas y nieve prensada al $hordaLado. Que vengan.', gordo: true);
  }

  /// Dónde están clavadas las estacas, mientras duran.
  Iterable<Punto> get estacas sync* {
    if (marcas['barricada'] != dia && !(marcas['barricada'] == dia - 1 && hora < 12)) return;
    final l = marcas['lado'] ?? 0, d = radio + 3.0;
    for (var k = -4; k <= 4; k++) {
      final u = k * 1.5;
      yield switch (l) { 0 => Punto(28 + d, 28 + u), 1 => Punto(28 + u, 28 + d), 2 => Punto(28 - d, 28 + u), _ => Punto(28 + u, 28 - d) };
    }
  }

  /// Lo que aguanta el muro de más por ese lado.
  double _frena(Tramo t) => (marcas['barricada'] == dia || marcas['barricada'] == dia - 1 && hora < 8 ? .5 : 1) * (tiene(Ventaja.hielo) ? .5 : 1);

  /// Al acabar, hacen cuentas: muro roído y sangre.
  void _mella(double n) {
    final k = 'mella${marcas['lado'] ?? 0}';
    marcas[k] = ((marcas[k] ?? 0) * .5 + n * 50).round();
  }

  // ---------------------------------------------------------------- Lo que viene

  /// Cuántos vienen esta noche. Atrae la gente, y cada vez son más. Es la perilla de la dificultad: con esto, en invierno duro llega a
  /// primavera nueve de cada diez veces quien juega bien, y la mitad quien solo pulsa el botón (`herramientas/aldea.dart`).
  int get oleada => diaInv < 3 ? 0 : ((2 + min(diaInv, finInvierno) * .63 + gente.length * .15) * fuerza * plaga.cuantos * (tiene(Ventaja.cebo) ? 1.2 : 1)).floor();

  /// Cada siete días viene una horda.
  bool get _horda => diaInv % (prueba == Prueba.hordas ? 5 : 7) == 0;
  bool get _conJefe => _horda && (diaInv == 14 || diaInv == 28 || diaInv == 35 || prueba == Prueba.hordas && diaInv == 30);

  /// Al mediodía se decide qué viene. Las hordas, además, se ven venir, y se sabe por qué lado.
  void _preve() {
    prevista = [];
    if (ventisca) return;
    var n = 0;
    if (ciclo == 1 && fundando && diaInv < 4) {
      // Las primeras noches, casi nada: uno, y otra noche dos.
      n = diaInv == 1 ? 1 : diaInv == 2 + semilla.abs() % 2 ? 2 : 0;
    } else if (diaInv >= 3 && _horda) {
      n = max(1, (oleada * (1.4 + min(diaInv, finInvierno) / 27) * (100 - _quita) / 100).round());
      marcas['por'] = _porDonde();
    } else if (diaInv >= 3 && _pasa(.42)) {
      n = fundando ? 1 + z.nextInt(2) : max(1, (oleada * (.6 + z.nextDouble() * .5)).round());
    }
    if (n == 0) return;
    var normales = n;
    for (final MapEntry(key: m, value: (parte, desde)) in plaga.reparto.entries) {
      final k = diaInv < desde ? 0 : min(normales, (n * parte + z.nextDouble()).floor());
      if (k == 0) continue;
      prevista.add((m, k));
      normales -= k;
    }
    if (normales > 0) prevista.insert(0, (Muerto.normal, normales));
    if (_conJefe) prevista.add((Muerto.jefe, 1));
  }

  /// Lo que la historia ha quitado (o puesto) a las hordas, en tanto por ciento. `menos` vale para una sola.
  int get _quita => ((pistas['menos'] ?? 0) + (pistas['siempre'] ?? 0)).clamp(-40, 60);

  void _oleada() {
    // Una partida de antes, guardada a media tarde: se sabía que venían, pero no qué.
    if (prevista.isEmpty && marcas.containsKey('por')) prevista = [(Muerto.normal, max(1, (oleada * 1.6).round()))];
    if (prevista.isEmpty) return;
    final a = (marcas.remove('por') ?? _porDonde()) / 100, gorda = _horda && !fundando;
    var n = 0, cepos = tiene(Ventaja.cepos) ? 8 : 0;
    for (final (t, cuantos) in prevista) {
      for (var k = 0; k < cuantos; k++) {
        final b = a + (z.nextDouble() - .5) * .8, d = 17.5 + z.nextDouble() * 9;
        zombis.add(Zombi(_ids++, Punto((28 + cos(b) * d).clamp(0, lado - 1), (28 + sin(b) * d).clamp(0, lado - 1)), t.vida * plaga.vida * (t != Muerto.jefe && cepos-- > 0 ? .5 : 1), t));
        n++;
      }
    }
    if (gorda) pistas.remove('menos');
    prevista = [];
    marcas
      ..['roido'] = 0
      ..['eran'] = n
      // Por donde vienen, se refuerza.
      ..['flanco'] = (a * 100).round();
    if (gorda) {
      marcas['tras'] = dia;
      _rueda(Toma.horda, 'Vienen $n de noche.', dato: n);
    }
    cuenta(gorda ? 'Una horda sale del bosque: son $n.' : n == 1 ? '${_alInicio(plaga.uno)} ronda por aquí.' : 'Se acercan $n ${plaga.varios}.', gordo: gorda);
    if (zombis.any((x) => x.tipo == Muerto.jefe)) cuenta('Con ellos viene ${_min(plaga.jefe)}. ${plaga.jefeHace}.', gordo: true);
    if (gorda) _ayudan();
    _tienta();
    for (final p in gente) {
      p.miedo = min(100, p.miedo + (p.es(Rasgo.miedoso) ? 9 : 5) * (gorda ? 2 : 1));
    }
  }

  // ---------------------------------------------------------------- Lo que mandas

  double get radioFuego => tiene(Ventaja.brea) ? 3.6 : 2.2;
  static const lenaFuego = 6;

  /// Suena la campana: pelea todo el mundo.
  bool get tocando => paso < (marcas['campana'] ?? 0);

  /// De 0, lista, a 1, recién usada.
  double espera(Orden o) {
    final t = o == Orden.campana && tiene(Ventaja.corneta) ? 30 : o.tarda, u = marcas['orden_${o.name}'];
    return t == 0 || u == null ? 0 : (1 - (paso - u) / t).clamp(0, 1);
  }

  /// Por qué no se puede, o nada si se puede.
  String? pegaOrden(Orden o) => !enPie || fuera
      ? 'Ahora no puedes dar órdenes'
      : zombis.isEmpty && (o != Orden.bandera || hordaCerca == null)
          ? 'Ahora no viene nadie'
          : espera(o) > 0
              ? 'Todavía no se puede repetir'
              : o == Orden.fuego && madera < lenaFuego
                  ? 'Hacen falta $lenaFuego de madera'
                  : null;

  void ordena(Orden o, Punto p) {
    if (pegaOrden(o) != null) return;
    marcas['orden_${o.name}'] = paso;
    switch (o) {
      case Orden.bandera:
        // Se defiende desde dentro. Con dos, la vieja se queda donde estaba.
        if (tiene(Ventaja.banderas)) bandera2 = bandera;
        bandera = _enElMuro(p);
      case Orden.fuego:
        madera -= lenaFuego;
        fuegos.add((p, paso + (tiene(Ventaja.brea) ? 14 : 9)));
      case Orden.campana:
        marcas['campana'] = paso + 18;
        cuenta('Suena la campana. Todo el mundo fuera de la cama.', gordo: true);
        for (final q in adultos) {
          q.destino = null;
          if (tiene(Ventaja.corneta)) continue;
          q.miedo = min(100, q.miedo + 10);
          recuerda(q, 'La campana sonó en plena noche', animo: -6, apoyo: -1);
        }
    }
    for (final q in gente) {
      if (q.hace == Hace.pelea) q.destino = null;
    }
  }

  Punto _enElMuro(Punto p) => Punto(p.x.clamp(muroA + 1.2, muroB - 1.2), p.y.clamp(muroA + 1.2, muroB - 1.2));

  Zombi? _masCerca(Punto de, Punto alrededor, double r) {
    Zombi? x;
    for (final y in zombis) {
      if (y.sitio.a(alrededor) < r && (x == null || y.sitio.a(de) < x.sitio.a(de))) x = y;
    }
    return x;
  }

  /// Dónde se planta quien pelea. Con bandera, todo el mundo a ella; sin bandera, cada cual cuida de su trozo y tarda en enterarse.
  Punto _puesto(Persona p) {
    final b = bandera2 != null && p.id.isOdd ? bandera2 : bandera, entran = _dentro;
    Punto a(Zombi x) => dentro(x.sitio) || fundando ? x.sitio : _enElMuro(x.sitio);
    if (b != null) {
      if (_masCerca(p.sitio, b, 7) case final x?) return a(x);
      if (!entran) return Punto(b.x + cos(p.id * 2.4) * 1.3, b.y + sin(p.id * 2.4) * 1.3);
    }
    if (entran) return [for (final x in zombis) if (dentro(x.sitio)) x].reduce((x, y) => x.sitio.a(p.sitio) < y.sitio.a(p.sitio) ? x : y).sitio;
    if (_masCerca(p.sitio, p.sitio, p.oficio == Oficio.guardia && !fundando ? 8 : 15) case final x?) return a(x);
    return _ronda(p.id * .37, radio, 1.2);
  }

  // ---------------------------------------------------------------- La pelea

  double _velocidad(Zombi x) => x.tipo.paso * plaga.paso * (x.prisa > paso ? 1.8 : 1) * (tiene(Ventaja.zanja) && !dentro(x.sitio) && x.sitio.a(centro) < radio + 6 ? .5 : 1);

  void _zombis() {
    disparos.removeWhere((d) => d.$4 < paso - 2);
    this.sucesos.removeWhere((s) => s.$3 < paso - 4);
    _artilleria();
    if (fuegos.isNotEmpty) _arde();
    if (zombis.isEmpty) return;
    _pegan();
    if (tiene(Ventaja.perros)) _muerden();
    _huyen();
    for (final x in [...zombis]) {
      if (zombis.contains(x)) _mueve1(x);
    }
    // Al amanecer, los que quedan fuera se van.
    if (!noche) {
      zombis.removeWhere((x) => !dentro(x.sitio) && _pasa(x.tipo == Muerto.jefe ? .1 : .04));
      if (zombis.isEmpty) _aguanta();
    }
  }

  void _pegan() {
    final pelean = [for (final p in gente) if (p.hace == Hace.pelea && !guerra) p]..sort((a, b) => (b.oficio == Oficio.guardia ? 1 : 0) - (a.oficio == Oficio.guardia ? 1 : 0));
    // Las mejores armas, para la guardia.
    final arsenal = [for (final a in Arma.values.reversed) for (var k = 0; k < min(99, armas[a] ?? 0); k++) a];
    final rabia = tiene(Ventaja.venganza) && paso - (marcas['caido'] ?? -999) < 60 ? 2 : 1;
    for (final (k, p) in pelean.indexed) {
      final a = arsenal[min(k, arsenal.length - 1)], alcance = a.alcance + (hay(Edificio.torre) ? 1 + .5 * _nivel(Edificio.torre) + (casas.any((c) => c.que == Edificio.torre && c.hecha && c.sitio.a(centro) > 10.4) ? .5 : 0) : 0) + 1 + (tiene(Ventaja.punteria) ? 2 : 0), x = _masCerca(p.sitio, p.sitio, alcance);
      final juntos = bandera != null && p.sitio.a(bandera!) < 6 || bandera2 != null && p.sitio.a(bandera2!) < 6;
      if (x == null || !_pasa(.3 * (juntos ? 1.35 : 1) * (aconseja(Bando.firmes) ? 1.2 : 1) * (.6 + .4 * p.sabe(Oficio.guardia)))) continue;
      disparos.add((p.sitio, x.sitio, a, paso));
      _dana(x, a.dano * rabia * (a == Arma.palo && tiene(Ventaja.clavos) ? 2 : 1));
    }
  }

  void _muerden() {
    for (final b in bichos) {
      if (b.especie != Especie.perro || !b.vive) continue;
      final x = _masCerca(b.sitio, b.sitio, 3);
      if (x != null && _pasa(.4)) _dana(x, 1.5);
    }
  }

  /// La brea quema a quien la pisa, sea quien sea.
  void _arde() {
    fuegos.removeWhere((f) => f.$2 <= paso);
    for (final (s, _) in fuegos) {
      for (final x in [...zombis]) {
        if (x.sitio.a(s) < radioFuego) _dana(x, plaga == Plaga.setas ? 1.2 : .6);
      }
      for (final p in gente) {
        if (p.sitio.a(s) < radioFuego) p.salud = max(5, p.salud - 3);
      }
    }
  }

  /// Lo que hace uno en diez minutos.
  void _mueve1(Zombi x) {
    if (x.tipo == Muerto.saqueador && dentro(x.sitio) && x.sitio.a(despensa) < 1.6) {
      final n = min(comida, 9.0);
      comida -= n;
      zombis.remove(x);
      cuenta('Alguien salta el muro con ${n.round()} raciones al hombro.');
      return;
    }
    if (x.sitio.a(centro) < radio + 9) {
      if (x.tipo == Muerto.chillon && (paso + x.id) % 12 == 0) _chilla(x);
      if (x.tipo == Muerto.jefe && (paso + x.id) % 12 == 0) _manda(x);
    }
    final den = dentro(x.sitio), come = den && plaga == Plaga.bichos && x.tipo != Muerto.saqueador, ve = den ? (come ? 2.2 : 60.0) : 5.0;
    final cerca = [for (final p in gente) if (p.sitio.a(x.sitio) < ve && dentro(p.sitio) == den) p];
    // También van a por ti, si eres quien está más cerca.
    final tu = yo.sitio.a(x.sitio);
    if (enPie && dentro(yo.sitio) == den && tu < ve && cerca.every((p) => p.sitio.a(x.sitio) > tu)) {
      if (tu > 1.1) x.sitio = x.sitio.hacia(yo.sitio, _velocidad(x));
      return;
    }
    if (cerca.isNotEmpty) {
      final p = cerca.reduce((a, b) => a.sitio.a(x.sitio) < b.sitio.a(x.sitio) ? a : b);
      if (p.sitio.a(x.sitio) >= 1.1) {
        x.sitio = x.sitio.hacia(p.sitio, _velocidad(x));
      } else if (x.tipo == Muerto.hinchado) {
        _revienta(x);
      } else if (_pasa(p.hace == Hace.huye ? (pistas.containsKey('tunel') ? .017 : .05) : .1)) {
        this.sucesos.add((p.sitio, 'golpe', paso));
        _hiere(p, (13 + z.nextInt(14)) * (x.tipo == Muerto.jefe ? 1.8 : 1.0), p.hace == Hace.pelea ? 'defendiendo la aldea' : 'en el ataque', muerde: x.tipo == Muerto.saqueador ? 0 : plaga == Plaga.muertos ? .13 : .08);
      }
      return;
    }
    if (den) {
      final d = come || x.tipo == Muerto.saqueador ? despensa : centro;
      x.sitio = x.sitio.hacia(d, .4);
      if (come && x.sitio.a(despensa) < 1.6 && comida > 0) {
        comida = max(0, comida - .5);
        if (_toca('comen', 1)) cuenta('${_alInicio(plaga.varios)} en la despensa. Mastican hasta los sacos.', gordo: true);
      }
      return;
    }
    // Hacia el trozo de muro más cercano; si está roto, por el agujero. Una puerta abierta se ve de lejos.
    final abierta = puertaAbierta, t = abierta != null && abierta.a(x.sitio) < 6 ? muro.firstWhere((t) => t.sitio.a(abierta) < .1) : muro.reduce((a, b) => a.sitio.a(x.sitio) < b.sitio.a(x.sitio) ? a : b);
    if (t.sitio.a(x.sitio) > 1.1) {
      x.sitio = x.sitio.hacia(t.sitio, _velocidad(x));
    } else if (t.roto || abierta != null && t.sitio.a(abierta) < .1) {
      x.sitio = Punto(t.sitio.x + (centro.x - t.sitio.x).sign * (t.sitio.x == muroA || t.sitio.x == muroB ? 1.1 : 0), t.sitio.y + (centro.y - t.sitio.y).sign * (t.sitio.y == muroA || t.sitio.y == muroB ? 1.1 : 0));
    } else if (x.tipo == Muerto.hinchado) {
      _revienta(x);
    } else if (x.tipo == Muerto.topo) {
      x.sitio = t.sitio.hacia(centro, 3.5);
      this.sucesos.add((x.sitio, 'sale', paso));
      if (_toca('topo', 1)) cuenta('Se mueve la tierra dentro del muro. Algo sale de debajo.', gordo: true);
    } else {
      _roe(t, .014 * x.tipo.muro);
      if (_pasa(.12)) this.sucesos.add((t.sitio, 'golpe', paso));
      if (tiene(Ventaja.espinas)) _dana(x, .12);
    }
  }

  /// Le quita vida a un trozo de muro.
  void _roe(Tramo t, double n) {
    if (t.roto) return;
    final x = n * const [1.0, 1.0, .5, .26][t.nivel] * _frena(t);
    t.vida = max(0, t.vida - x);
    marcas['roido'] = (marcas['roido'] ?? 0) + (x * 1000).round();
    if (t.roto && !fundando) cuenta('Han abierto un agujero en el muro.', gordo: true);
  }

  void _chilla(Zombi x) {
    this.sucesos.add((x.sitio, 'grita', paso));
    for (final y in zombis) {
      if (y != x && y.sitio.a(x.sitio) < 7) y.prisa = paso + 9;
    }
    for (final p in gente) {
      if (p.sitio.a(x.sitio) < 10) p.miedo = min(100, p.miedo + 3);
    }
  }

  /// Lo que hace quien los guía, según la plaga.
  void _manda(Zombi x) {
    this.sucesos.add((x.sitio, 'grita', paso));
    if (plaga == Plaga.setas) {
      for (final y in zombis) {
        if (y != x && y.sitio.a(x.sitio) < 6) y.vida = min(y.tipo.vida * plaga.vida, y.vida + 1.5);
      }
      return;
    }
    for (var k = 0; k < (plaga == Plaga.bichos ? 2 : 1); k++) {
      final s = _cerca(x.sitio, 1.6);
      if (dentro(s) != dentro(x.sitio)) continue;
      zombis.add(Zombi(_ids++, s, Muerto.normal.vida * plaga.vida * .7)..vuelto = true);
      this.sucesos.add((s, 'sale', paso));
    }
  }

  /// Lo que estalla no distingue: muro, gente y los suyos.
  void _revienta(Zombi x) {
    zombis.remove(x);
    this.sucesos.add((x.sitio, 'revienta', paso));
    for (final t in muro) {
      if (t.sitio.a(x.sitio) < 2) _roe(t, .5);
    }
    for (final p in [...gente]) {
      if (p.sitio.a(x.sitio) < 2) _hiere(p, 12 + z.nextInt(10).toDouble(), 'en una explosión');
    }
    for (final y in [...zombis]) {
      if (y.sitio.a(x.sitio) < 2.4) _dana(y, 2.5);
    }
  }

  void _dana(Zombi x, double n) {
    x.vida -= n;
    if (x.vida > 0 || !zombis.contains(x)) return;
    // Los de siempre tienen mal perder.
    if (plaga == Plaga.muertos && x.tipo == Muerto.normal && !x.vuelto && _pasa(.25)) {
      x
        ..vida = 1.5
        ..vuelto = true;
      this.sucesos.add((x.sitio, 'sale', paso));
      return;
    }
    zombis.remove(x);
    bajas++;
    if (x.tipo == Muerto.hinchado) {
      _revienta(x);
    } else {
      this.sucesos.add((x.sitio, 'muere', paso));
    }
    if (x.tipo == Muerto.jefe) _caeJefe();
    if (plaga == Plaga.setas && x.tipo != Muerto.saqueador) {
      for (final p in gente) {
        if (!p.enferma && dia >= p.inmune && p.sitio.a(x.sitio) < 2.6 && _pasa(.08)) p.enfermedad = 3;
      }
    }
    if (tiene(Ventaja.abono)) comida += .5;
    if (tiene(Ventaja.bolsillos) && _pasa(1 / 6)) hierro += 1;
    if (tiene(Ventaja.estacas) && x.tipo != Muerto.saqueador && zombis.isNotEmpty && zombis.length * 3 <= (marcas['eran'] ?? 0)) {
      cuenta('Miran las estacas, se miran entre ellos y dan media vuelta.', gordo: true);
      zombis.clear();
    }
    if (zombis.isEmpty) _aguanta();
  }

  void _caeJefe() {
    _rueda(Toma.jefe, 'Cae ${_min(plaga.jefe)}.');
    hierro += 6;
    cuenta('Cae ${_min(plaga.jefe)}. Llevaba hierro para seis armas encima.', gordo: true);
    for (final p in gente) {
      p.miedo = max(0, p.miedo - 25);
      recuerda(p, 'La noche que cayó ${_min(plaga.jefe)}', animo: 10, apoyo: 6);
    }
  }

  void _aguanta() {
    cuenta('El muro ha aguantado.');
    bandera = bandera2 = null;
    marcas.remove('campana');
    for (final q in gente) {
      if (q.hace == Hace.pelea) recuerda(q, 'Defendió el muro el día ${cuando(dia)}', animo: 4, apoyo: 2);
      q.destino = null;
    }
  }

  /// Quien viene a robar se va si caen demasiados.
  void _huyen() {
    final l = zombis.where((x) => x.tipo == Muerto.saqueador).length;
    if (l == 0 || l * 2 > (marcas['asalto'] ?? 0)) return;
    zombis.removeWhere((x) => x.tipo == Muerto.saqueador);
    cuenta('Los que venían a robar huyen por la nieve.', gordo: true);
    if (zombis.isEmpty) _aguanta();
  }

  // ---------------------------------------------------------------- La mañana siguiente

  /// Cada mañana, a las siete.
  void _amanece() {
    if (!tiene(Ventaja.hiedra)) return;
    for (final t in muro) {
      t.vida += (1 - t.vida) / 3;
    }
  }

  /// Se ha aguantado una horda y ya no queda ninguno: algo se ha aprendido.
  void _trasHorda() {
    marcas.remove('tras');
    _apunta('hordas');
    _ofrece();
    if (tiene(Ventaja.verbena)) {
      cuenta('Alguien saca un farol y otra persona canta. Se celebra que seguís aquí.', gordo: true);
      for (final p in gente) {
        recuerda(p, 'La verbena después de la horda', animo: 12, apoyo: 6);
        _globo(p, 'fiesta', 5);
      }
    }
    if (tiene(Ventaja.rumor)) {
      final l = [for (var k = 0; k < 2 && todos.length < maxGente - 2; k++) _nace(18.0 + z.nextInt(35), donde: Punto(28.0 + k, muroB + 2.0))];
      for (final p in l) {
        p.apoyo = 65;
        recuerda(p, 'Había oído hablar de vosotros', apoyo: 10, animo: 6);
        for (final q in gente) {
          if (q != p) _trato(p, q, 5);
        }
      }
      if (l.isNotEmpty) cuenta('Se corre la voz de que aquí se aguanta. ${l.length == 1 ? 'Llega' : 'Llegan'} ${_lista(l)}.', gordo: true);
      _reparteCamas();
    }
  }
}
