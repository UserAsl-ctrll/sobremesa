/// La mesa de póker entre móviles. Quien la abre reparte y manda a cada cual solo lo que puede ver.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'poquer_casa.dart';
import 'poquer_maestro.dart' show Clase, Paso, caraMaestra, maestra;
import 'poquer_reglas.dart';
import 'poquer_vista.dart';
import 'red.dart';

export 'poquer_vista.dart';

/// Los gestos que se lanzan a alguien van detrás de los de cara.
const puerto = 47113, asientos = 6, cuantasCarasGesto = 8, cuantosGestos = 14;

/// Quienes juegan cuando falta gente, con su cara.
const plantilla = [('Eli', 1), ('Jane', 2), ('Gina', 3), ('Steve', 4), ('Rose', 5)];

/// Un sitio en una mesa, sea propia o de otro móvil. Las pantallas solo conocen esto.
abstract class Silla extends ChangeNotifier {
  /// Quienes esperan antes de empezar: nombre, cara y si juega la app.
  List<Mensaje> sala = [];

  /// A qué se juega y con qué normas. Lo elige quien abre la mesa.
  Tipo tipo = Tipo.texas;
  Ritmo ritmo = Ritmo.normal;
  Prenda prenda = Prenda.nada;
  Vista? vista;

  /// Por qué se ha acabado la conexión, si se ha acabado.
  String? get cerrada => null;
  bool get reconecta => false;
  bool _muerta = false;
  final _gestos = StreamController<(int, int, int?)>.broadcast();
  Stream<(int asiento, int gesto, int? a)> get gestos => _gestos.stream;

  void manda(Mensaje m);
  void juega(String que, [int n = 0]) => manda({'t': 'juega', 'que': que, 'n': n, 'paso': vista?.paso ?? -1});
  void cambia(List<int> cartas) => manda({'t': 'juega', 'que': 'cambia', 'n': cartas, 'paso': vista?.paso ?? -1});
  void gesto(int n, [int? a]) => manda({'t': 'gesto', 'n': n, 'a': ?a});
  void ayuda(Ayuda x) => manda({'t': 'ayuda', 'n': x.index});
  void otraMano() => manda({'t': 'otra'});

  void _avisa() {
    if (!_muerta) notifyListeners();
  }

  @override
  void dispose() {
    _muerta = true;
    _gestos.close();
    super.dispose();
  }
}

class _Asiento {
  _Asiento(this.nombre, this.cara, this.id, {this.cable, this.ayuda = Ayuda.nada});
  final String nombre, id;
  final int cara;
  Ayuda ayuda;
  Cable? cable;
}

/// La mesa en el móvil de quien la abre. Sin `abre`, es una partida en solitario contra la app.
class Anfitrion extends Silla {
  Anfitrion(this.yo, {int rivales = 0, Tipo tipo = Tipo.texas, Random? azar, this.prisa = 1, this.alGuardar, this.nivel = Nivel.normal, Ritmo dura = Ritmo.normal, Ayuda ayuda = Ayuda.nada}) : _z = azar ?? Random.secure() {
    this.tipo = tipo;
    ritmo = dura;
    _gente.add(_Asiento(yo.nombre, yo.cara, yo.id, ayuda: ayuda));
    for (var i = 0; i < rivales; i++) {
      ponApp();
    }
  }

  /// Un solo móvil que pasa de mano en mano.
  Anfitrion.corro(List<(String, int, Ayuda)> gente, {int rivales = 0, Tipo tipo = Tipo.texas, Random? azar, this.prisa = 1, this.alGuardar, this.nivel = Nivel.normal, Ritmo dura = Ritmo.normal, Prenda prenda = Prenda.nada})
      : yo = Yo('corro0', gente.first.$1, gente.first.$2),
        corro = true,
        _z = azar ?? Random.secure() {
    this.tipo = tipo;
    ritmo = dura;
    this.prenda = prenda;
    _gente.addAll([for (final (i, x) in gente.indexed) _Asiento(x.$1, x.$2, 'corro$i', ayuda: x.$3)]);
    for (var i = 0; i < rivales; i++) {
      ponApp();
    }
  }

  /// Sigue una partida guardada, a solas o en corro.
  Anfitrion.sigue(this.yo, Mensaje j, {Random? azar, this.prisa = 1, this.alGuardar}) : nivel = Nivel.normal, _z = azar ?? Random.secure() {
    final m = _m = Mesa.deJson(j, _z);
    tipo = m.elegido;
    ritmo = m.ritmo;
    nivel = Nivel.values.asNameMap()[j['nivel']] ?? Nivel.normal;
    prenda = Prenda.values.asNameMap()[j['prenda']] ?? Prenda.nada;
    corro = j['corro'] == true;
    final a = (j['ayudas'] as List? ?? const []).cast<int>();
    _gente.addAll([for (final (i, x) in m.jugadores.indexed) _Asiento(x.nombre, x.cara, x.id, ayuda: i < a.length ? Ayuda.values[a[i]] : Ayuda.nada)]);
    _reparte();
  }

  final Yo yo;
  final Random _z;

  /// Velocidad de las esperas. Las pruebas la ponen casi a cero.
  final double prisa;
  final void Function(String?)? alGuardar;
  final _gente = <_Asiento>[];
  final _listos = <int>{};
  final _ultimoGesto = <int, DateTime>{};
  Mesa? _m;
  Timer? _t;
  late final _puerta = Puerta(alLlegar: _oye, alCortar: _corta, conocido: (c) => _gente.any((x) => x.cable == c));
  bool deRed = false, corro = false;
  Nivel nivel;

  /// En corro, de quién son las cartas que se han visto las últimas.
  int _mira = 0;
  String? _toca;
  int _paso = 0;
  (int, String, int)? _ultimo;

  // -------------------------------------------------------------- La sala

  Future<void> abre({int enPuerto = puerto}) async {
    deRed = true;
    await _puerta.abre(enPuerto);
    _emite();
  }

  int? get enPuerto => _puerta.numero;

  void _corta(Cable c) {
    if (_muerta) return;
    final i = _gente.indexWhere((x) => x.cable == c);
    if (i < 0) return;
    _gente[i].cable = null;
    if (_m == null) _gente.removeAt(i);
    _emite();
    // Si le tocaba, no se le espera el plazo entero.
    _programa();
  }

  void _oye(Cable c, Mensaje m) {
    if (m['t'] == 'quien') return c.manda({'t': 'soy', 'nombre': yo.nombre, 'cara': yo.cara, 'cuantos': _gente.length, 'empezada': _m != null});
    if (m['t'] == 'hola') return _sienta(c, m);
    final i = _gente.indexWhere((x) => x.cable == c);
    if (i >= 0) _orden(i, m);
  }

  void _sienta(Cable c, Mensaje m) {
    final Llegada(:id, :nombre, :cara, :version, :vale) = Llegada(m);
    if (!version) return unawaited(c.despide({'t': 'no', 'por': 'Las dos apps tienen que tener la misma versión.'}));
    if (!vale || id == yo.id) return c.corta();
    var i = _gente.indexWhere((x) => x.id == id);
    if (i >= 0) {
      final viejo = _gente[i].cable;
      _gente[i].cable = c;
      if (viejo != c) viejo?.corta();
    } else if (_m == null) {
      if (_gente.length >= asientos) i = _gente.lastIndexWhere((x) => x.id.isEmpty);
      if (_gente.length >= asientos && i < 0) return unawaited(c.despide({'t': 'no', 'por': 'La mesa está llena.'}));
      if (i >= 0) _gente.removeAt(i);
      _gente.add(_Asiento(nombre, cara, id, cable: c));
    } else {
      // Quien llega tarde ocupa el sitio de alguien que lleva la app, con sus fichas.
      final m = _m!;
      i = [for (final (k, x) in m.jugadores.indexed) if (x.app && (x.fichas > 0 || x.dentro)) k].firstOrNull ?? -1;
      if (i < 0) return unawaited(c.despide({'t': 'no', 'por': 'La partida ya ha empezado y no queda sitio.'}));
      _gente[i] = _Asiento(nombre, cara, id, cable: c);
      m.jugadores[i]
        ..nombre = nombre
        ..cara = cara
        ..id = id;
    }
    _emite();
    _programa();
  }

  void ponApp() {
    if (_m != null || _gente.length >= asientos) return;
    final libre = plantilla.firstWhere((p) => !_gente.any((x) => x.id.isEmpty && x.nombre == p.$1));
    _gente.add(_Asiento(libre.$1, libre.$2, ''));
    _emite();
  }

  void quitaApp(int i) {
    if (_m != null || _gente[i].id.isNotEmpty) return;
    _gente.removeAt(i);
    _emite();
  }

  void elige(Tipo t) {
    if (_m != null) return;
    tipo = t;
    _emite();
  }

  void pon({Tipo? tipo, Ritmo? ritmo, Prenda? prenda, Nivel? nivel}) {
    if (_m != null) return;
    this.tipo = tipo ?? this.tipo;
    this.ritmo = ritmo ?? this.ritmo;
    this.prenda = prenda ?? this.prenda;
    this.nivel = nivel ?? this.nivel;
    _emite();
  }

  void empieza() {
    if (_gente.length < 2) return;
    _m = Mesa([for (final x in _gente) Jugador(x.nombre, x.cara, id: x.id)], _z, elegido: tipo, ritmo: ritmo);
    _reparte();
  }

  /// Vuelve a la sala con quienes sigan ahí; en solitario se reparte otra vez.
  void revancha() {
    _t?.cancel();
    _m = null;
    vista = null;
    _ultimo = null;
    _toca = null;
    _listos.clear();
    _gente.removeWhere((x) => x.id.isNotEmpty && x.id != yo.id && x.cable == null && !corro);
    deRed ? _emite() : empieza();
  }

  // -------------------------------------------------------------- La partida

  bool _persona(int i) => i == 0 || _gente[i].cable != null || corro && _gente[i].id.isNotEmpty;
  Iterable<int> get _presentes => [for (var i = 0; i < _gente.length; i++) if (_persona(i)) i];

  /// Se acaba cuando gana alguien o cuando ya no queda ninguna persona con fichas.
  bool get _acabada => _m!.acabada || _m!.calle == Calle.fin && !_m!.vivos.any((i) => !_m!.jugadores[i].app);

  /// Con más de un móvil no se espera eternamente a nadie.
  bool get _conPrisa => deRed && _presentes.length > 1;
  String get _guardado => jsonEncode({..._m!.aJson(), 'nivel': nivel.name, 'prenda': prenda.name, 'corro': corro, 'ayudas': [for (final x in _gente) x.ayuda.index]});

  void _reparte() {
    _listos.clear();
    _ultimo = null;
    _m!.reparte();
    if (!deRed) alGuardar?.call(_guardado);
    _cambia();
  }

  void _cambia() {
    _paso++;
    if (_m!.calle == Calle.fin && !deRed) alGuardar?.call(_acabada ? null : _guardado);
    _emite();
    _programa();
  }

  void _espera(int ms, void Function() f) => _t = Timer(Duration(milliseconds: (ms * prisa).round()), () => _muerta || _m == null ? null : f());

  void _programa() {
    _t?.cancel();
    final m = _m;
    if (m == null || _muerta) return;
    if (m.calle == Calle.fin) {
      // En solitario se espera a que toques; con más gente, sigue sola.
      if (!_acabada && _conPrisa) _espera(9000, _reparte);
    } else if (m.cerrada) {
      _espera(m.descubierta ? 1500 : 900, () {
        m.avanza();
        _cambia();
      });
    } else {
      final i = m.turno;
      if (m.jugadores[i].app) {
        _espera(650 + _z.nextInt(750), () => _hace(i, () => juegaApp(m, _z, nivel: nivel)));
      } else if (m.cambio && (!_persona(i) || _conPrisa)) {
        // A quien no contesta, la app le elige las cartas.
        _espera(_persona(i) ? _plazo * 1000 : 7000, () => _hace(i, () => juegaApp(m, _z)));
      } else if (!_persona(i) || _conPrisa) {
        _espera(_persona(i) ? _plazo * 1000 : 7000, () => _hace(i, m.debe(i) == 0 ? m.sigue : m.noVa));
      }
    }
  }

  static const _plazo = 45;

  void _hace(int i, void Function() f) {
    final m = _m!, x = m.jugadores[i], antes = m.maxima, debia = m.debe(i), tenia = x.fichas, puesto = x.puesto, cambio = m.cambio, eran = x.cartas;
    f();
    if (cambio) {
      _ultimo = (i, m.tipo.conMesa ? 'tira' : 'cambia', eran.where((c) => !x.cartas.contains(c)).length);
      return _cambia();
    }
    final echa = x.puesto - puesto;
    _ultimo = (i, x.fuera ? 'fuera' : echa >= tenia && echa > 0 ? 'todo' : m.maxima > antes ? 'sube' : debia == 0 ? 'pasa' : 'iguala', m.maxima > antes ? m.maxima : echa);
    _cambia();
  }

  void _orden(int i, Mensaje o) {
    final m = _m, n = o['n'];
    switch (o['t']) {
      case 'juega' when m != null && m.turno == i && o['paso'] == _paso:
        final f = switch (o['que']) { 'cambia' when n is List && m.valeCambio(n.whereType<int>().toList()) => () => m.cambia(n.whereType<int>().toList()), _ when m.cambio => null, 'sigue' => m.sigue, 'fuera' => m.noVa, 'sube' when n is int => () => m.sube(n), _ => null };
        if (f != null) _hace(i, f);
      case 'otra' when m != null && m.calle == Calle.fin && !_acabada:
        _listos.add(i);
        corro || _listos.containsAll(_presentes) ? _reparte() : _emite();
      case 'ayuda' when n is int && n >= 0 && n < Ayuda.values.length:
        _gente[i].ayuda = Ayuda.values[n];
        _emite();
      case 'gesto' when n is int && n >= 0 && n < cuantosGestos:
        final a = o['a'];
        // Lo que se lanza necesita a quién, y no vale lanzárselo a sí.
        if (n >= cuantasCarasGesto && (a is! int || a < 0 || a >= _gente.length || a == i)) return;
        final int? hacia = n >= cuantasCarasGesto ? a as int : null;
        final ya = DateTime.now();
        if (ya.difference(_ultimoGesto[i] ?? DateTime(2000)).inMilliseconds < 600) return;
        _ultimoGesto[i] = ya;
        if (!_muerta) _gestos.add((i, n, hacia));
        if (m != null && hacia != null && m.jugadores[hacia].app) _contesta(hacia, i, n);
        for (final x in _gente) {
          x.cable?.manda({'t': 'gesto', 'i': i, 'n': n, 'a': ?hacia});
        }
      case 'adios' when i > 0:
        final c = _gente[i].cable;
        _gente[i].cable = null;
        if (m == null) {
          _gente.removeAt(i);
        } else {
          _gente[i] = _Asiento(_gente[i].nombre, _gente[i].cara, '');
          m.jugadores[i].id = '';
        }
        c?.corta();
        _emite();
        _programa();
    }
  }

  @override
  void manda(Mensaje m) => _orden(corro ? vista?.yo ?? 0 : 0, m);

  Vista _para(int i) {
    final m = _m!, v = m.vista(i);
    for (final (k, x) in (v['jugadores'] as List).indexed) {
      (x as Mensaje)
        ..['ausente'] = !m.jugadores[k].app && !_persona(k)
        ..['ayuda'] = _gente[k].ayuda.index;
    }
    v['corro'] = corro;
    // En corro el móvil está a la vista de todo el mundo: las cartas solo se enseñan en su turno.
    if (corro && m.turno != i && !m.jugadores[i].ensena) (v['jugadores'] as List)[i]['cartas'] = [for (final _ in m.jugadores[i].cartas) -1];
    v['paso'] = _paso;
    v['listo'] = _listos.contains(i);
    v['ultimo'] = _ultimo == null ? null : [_ultimo!.$1, _ultimo!.$2, _ultimo!.$3];
    v['plazo'] = m.turno >= 0 && !m.jugadores[m.turno].app && _conPrisa ? _plazo : 0;
    if (_acabada) {
      v['acabada'] = true;
      v['puestos'] = m.clasificacion;
      final personas = [for (final k in m.clasificacion) if (!m.jugadores[k].app) k];
      if (prenda != Prenda.nada && personas.length > 1) v['prenda'] = [personas.last, _toca ??= prenda.lista[_z.nextInt(prenda.lista.length)]];
    }
    return Vista(v);
  }

  void _emite() {
    if (_muerta) return;
    sala = [for (final x in _gente) {'nombre': x.nombre, 'cara': x.cara, 'app': x.id.isEmpty}];
    if (corro && _m != null && _m!.turno >= 0 && !_m!.jugadores[_m!.turno].app) _mira = _m!.turno;
    if (_m != null) vista = _para(corro ? _mira : 0);
    for (final (i, x) in _gente.indexed) {
      x.cable?.manda(_m == null ? {'t': 'sala', 'gente': sala, 'tipo': tipo.index, 'ritmo': ritmo.index, 'prenda': prenda.index} : {'t': 'vista', 'v': _para(i).j});
    }
    _avisa();
  }

  /// La app no se queda callada: devuelve los tomates y agradece las rosas.
  Timer? _replica;
  void _contesta(int quien, int a, int que) {
    if (_replica?.isActive ?? false) return;
    final malo = que == 8 || que == 11 || que == 12, n = malo ? (_z.nextBool() ? que : [3, 4, 5][_z.nextInt(3)]) : [1, 10, 13][_z.nextInt(3)];
    _replica = Timer(Duration(milliseconds: (1500 * prisa).round()), () {
      if (_muerta || _m == null) return;
      final hacia = n >= cuantasCarasGesto ? a : null;
      _gestos.add((quien, n, hacia));
      for (final x in _gente) {
        x.cable?.manda({'t': 'gesto', 'i': quien, 'n': n, 'a': ?hacia});
      }
    });
  }

  /// Otra prenda, si la que ha salido no viene a cuento.
  void otraPrenda() {
    final l = [for (final x in prenda.lista) if (x != _toca) x];
    if (_toca == null || l.isEmpty) return;
    _toca = l[_z.nextInt(l.length)];
    _emite();
  }

  @override
  void dispose() {
    _t?.cancel();
    _replica?.cancel();
    super.dispose();
    _puerta.cierra();
  }
}

/// Una clase: mano a mano con la maestra, con las cartas y sus jugadas preparadas.
class Guiada extends Silla {
  Guiada(this.clase, Yo yo, {this.prisa = 1}) {
    final m = _m = Mesa([Jugador(yo.nombre, yo.cara, id: 'yo'), Jugador(maestra, caraMaestra)], Random(1))..boton = 1;
    final c = [...clase.mias, ...clase.suyas, ...clase.mesa];
    // Se reparte desde el final.
    m.reparte(baraja: [for (var k = 0; k < 52; k++) if (!c.contains(k)) k, ...c.reversed]);
    _emite();
  }
  final Clase clase;
  final double prisa;
  late final Mesa _m;
  Timer? _t;
  int _paso = 0, _van = 0, _suyos = 0;
  (int, String, int)? _ultimo;

  /// Lo que dice la maestra ahora, y la tecla que señala. Al acabar, el resumen.
  String get dice => _m.calle == Calle.fin ? clase.fin : (_terco && toca != null ? toca!.no : toca?.texto ?? 'Mira qué hago…');
  bool _terco = false, acabada = false;
  Paso? get toca => _m.turno == 0 ? clase.pasos[min(_van, clase.pasos.length - 1)] : null;

  void _emite() {
    if (_muerta) return;
    _paso++;
    final v = _m.vista(0)
      ..['paso'] = _paso
      ..['listo'] = false
      ..['plazo'] = 0
      ..['acabada'] = false
      ..['ultimo'] = _ultimo == null ? null : [_ultimo!.$1, _ultimo!.$2, _ultimo!.$3];
    vista = Vista(v);
    _avisa();
    _t?.cancel();
    if (_m.calle == Calle.fin || _m.turno == 0) return;
    _t = Timer(Duration(milliseconds: ((_m.cerrada ? 900 : 1300) * prisa).round()), () {
      if (_muerta) return;
      if (_m.cerrada) {
        _m.avanza();
      } else {
        final que = _suyos < clase.ella.length ? clase.ella[_suyos++] : 'sigue';
        _hace(1, que is int ? () => _m.sube(que) : (que == 'fuera' ? _m.noVa : _m.sigue));
      }
      _emite();
    });
  }

  void _hace(int i, void Function() f) {
    final x = _m.jugadores[i], antes = _m.maxima, debia = _m.debe(i), puesto = x.puesto;
    f();
    _ultimo = (i, x.fuera ? 'fuera' : _m.maxima > antes ? 'sube' : debia == 0 ? 'pasa' : 'iguala', _m.maxima > antes ? _m.maxima : x.puesto - puesto);
  }

  @override
  void manda(Mensaje m) {
    if (m['t'] == 'otra') {
      acabada = true;
      return _avisa();
    }
    if (m['t'] == 'gesto') return _muerta ? null : _gestos.add((0, m['n'] as int, m['a'] as int?));
    if (m['t'] != 'juega' || _m.turno != 0) return;
    if (m['que'] != toca!.hace) {
      _terco = true;
      return _avisa();
    }
    _terco = false;
    _van++;
    _hace(0, switch (m['que']) { 'sube' => () => _m.sube(m['n'] as int), 'fuera' => _m.noVa, _ => _m.sigue });
    _emite();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }
}

/// Un sitio en la mesa de otro móvil.
class Invitado extends Silla {
  Invitado(Yo yo, InternetAddress donde, {this.quiere = Ayuda.nada, int enPuerto = puerto, Duration paciencia = const Duration(seconds: 60)}) {
    _enlace = Enlace(donde, enPuerto, saluda: yo.saludo, alLlegar: _oye, alCambiar: _avisa, paciencia: paciencia);
  }
  final Ayuda quiere;
  bool _dicho = false;
  late final Enlace _enlace;
  @override
  String? get cerrada => _enlace.cerrada;
  @override
  bool get reconecta => _enlace.reconecta;

  void _oye(Mensaje m) {
    switch (m['t']) {
      case 'sala':
        sala = (m['gente'] as List).cast<Mensaje>();
        tipo = Tipo.values[m['tipo'] as int];
        ritmo = Ritmo.values[m['ritmo'] as int];
        prenda = Prenda.values[m['prenda'] as int];
        vista = null;
      case 'vista':
        vista = Vista(m['v'] as Mensaje);
      case 'gesto':
        if (!_muerta) _gestos.add((m['i'] as int, m['n'] as int, m['a'] as int?));
        return;
    }
    // La ayuda que quiere esta persona se dice al sentarse. La mesa la recuerda.
    if (quiere != Ayuda.nada && !_dicho) {
      _dicho = true;
      ayuda(quiere);
    }
    _avisa();
  }

  @override
  void manda(Mensaje m) => _enlace.manda(m);

  @override
  void dispose() {
    super.dispose();
    _enlace.deja();
  }
}
