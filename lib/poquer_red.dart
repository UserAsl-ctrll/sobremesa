/// La mesa de póker entre móviles. Quien la abre reparte y manda a cada cual solo lo que puede ver.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'poquer_reglas.dart';
import 'red.dart';

const puerto = 47113, asientos = 6, cuantosGestos = 8;

/// Quienes juegan cuando falta gente, con su cara.
const plantilla = [('Eli', 1), ('Jane', 2), ('Gina', 3), ('Steve', 4), ('Rose', 5)];

/// Lo que ve un asiento durante la partida. Lo prepara `Mesa.vista`.
extension type Vista(Mensaje j) {
  int get yo => j['yo'] as int;

  /// El tipo de esta mano, si va rotando y si ahora se tiran cartas en vez de apostar.
  Tipo get tipo => Tipo.values[j['tipo'] as int? ?? 0];
  bool get mixta => j['mixta'] as bool? ?? false;
  bool get cambio => j['cambio'] as bool? ?? false;
  List<Sitio> get sitios => [for (final x in j['jugadores'] as List) Sitio(x as Mensaje)];
  List<int> get comunes => (j['comunes'] as List).cast<int>();
  List<int> get brillan => (j['brillan'] as List).cast<int>();
  List<int> get subida => (j['subida'] as List).cast<int>();
  List<int> get ciegas => (j['ciegas'] as List).cast<int>();
  List<int> get puestos => (j['puestos'] as List).cast<int>();
  List<int> get mayorBote => (j['mayorBote'] as List).cast<int>();
  List<int> get farol => (j['farol'] as List).cast<int>();
  int get bote => j['bote'] as int;
  int get boton => j['boton'] as int;
  int get turno => j['turno'] as int;
  int get debe => j['debe'] as int;
  int get maxima => j['maxima'] as int;
  int get mano => j['mano'] as int;
  int get paso => j['paso'] as int;
  int get plazo => j['plazo'] as int;
  bool get fin => j['fin'] as bool;
  bool get acabada => j['acabada'] as bool;
  bool get listo => j['listo'] as bool;

  /// Última jugada: (asiento, qué, fichas).
  (int, String, int)? get ultimo => j['ultimo'] == null ? null : ((j['ultimo'] as List)[0] as int, (j['ultimo'] as List)[1] as String, (j['ultimo'] as List)[2] as int);
}

extension type Sitio(Mensaje j) {
  String get nombre => j['nombre'] as String;
  String get mano => j['mano'] as String;
  int get cara => j['cara'] as int;
  int get fichas => j['fichas'] as int;
  int get apuesta => j['apuesta'] as int;
  int get gana => j['gana'] as int;
  bool get fuera => j['fuera'] as bool;
  bool get juega => j['juega'] as bool;
  bool get ensena => j['ensena'] as bool;
  bool get ausente => j['ausente'] as bool? ?? false;
  List<int> get cartas => (j['cartas'] as List).cast<int>();
}

/// Un sitio en una mesa, sea propia o de otro móvil. Las pantallas solo conocen esto.
abstract class Silla extends ChangeNotifier {
  /// Quienes esperan antes de empezar: nombre, cara y si juega la app.
  List<Mensaje> sala = [];

  /// A qué se juega. Lo elige quien abre la mesa.
  Tipo tipo = Tipo.texas;
  Vista? vista;

  /// Por qué se ha acabado la conexión, si se ha acabado.
  String? get cerrada => null;
  bool get reconecta => false;
  bool _muerta = false;
  final _gestos = StreamController<(int, int)>.broadcast();
  Stream<(int asiento, int gesto)> get gestos => _gestos.stream;

  void manda(Mensaje m);
  void juega(String que, [int n = 0]) => manda({'t': 'juega', 'que': que, 'n': n, 'paso': vista?.paso ?? -1});
  void cambia(List<int> cartas) => manda({'t': 'juega', 'que': 'cambia', 'n': cartas, 'paso': vista?.paso ?? -1});
  void gesto(int n) => manda({'t': 'gesto', 'n': n});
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
  _Asiento(this.nombre, this.cara, this.id, [this.cable]);
  final String nombre, id;
  final int cara;
  Cable? cable;
}

/// La mesa en el móvil de quien la abre. Sin `abre`, es una partida en solitario contra la app.
class Anfitrion extends Silla {
  Anfitrion(this.yo, {int rivales = 0, Tipo tipo = Tipo.texas, Random? azar, this.ritmo = 1, this.alGuardar}) : _z = azar ?? Random.secure() {
    this.tipo = tipo;
    _gente.add(_Asiento(yo.nombre, yo.cara, yo.id));
    for (var i = 0; i < rivales; i++) {
      ponApp();
    }
  }

  /// Sigue una partida en solitario guardada.
  Anfitrion.sigue(this.yo, Mensaje j, {Random? azar, this.ritmo = 1, this.alGuardar}) : _z = azar ?? Random.secure() {
    final m = _m = Mesa.deJson(j, _z);
    tipo = m.elegido;
    _gente.addAll([for (final x in m.jugadores) _Asiento(x.nombre, x.cara, x.id)]);
    _reparte();
  }

  final Yo yo;
  final Random _z;

  /// Velocidad de las esperas. Las pruebas la ponen casi a cero.
  final double ritmo;
  final void Function(String?)? alGuardar;
  final _gente = <_Asiento>[];
  final _listos = <int>{};
  final _ultimoGesto = <int, DateTime>{};
  Mesa? _m;
  Timer? _t;
  late final _puerta = Puerta(alLlegar: _oye, alCortar: _corta, conocido: (c) => _gente.any((x) => x.cable == c));
  bool deRed = false;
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
      _gente.add(_Asiento(nombre, cara, id, c));
    } else {
      // Quien llega tarde ocupa el sitio de alguien que lleva la app, con sus fichas.
      final m = _m!;
      i = [for (final (k, x) in m.jugadores.indexed) if (x.app && (x.fichas > 0 || x.dentro)) k].firstOrNull ?? -1;
      if (i < 0) return unawaited(c.despide({'t': 'no', 'por': 'La partida ya ha empezado y no queda sitio.'}));
      _gente[i] = _Asiento(nombre, cara, id, c);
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

  void empieza() {
    if (_gente.length < 2) return;
    _m = Mesa([for (final x in _gente) Jugador(x.nombre, x.cara, id: x.id)], _z, elegido: tipo);
    _reparte();
  }

  /// Vuelve a la sala con quienes sigan ahí; en solitario se reparte otra vez.
  void revancha() {
    _t?.cancel();
    _m = null;
    vista = null;
    _ultimo = null;
    _listos.clear();
    _gente.removeWhere((x) => x.id.isNotEmpty && x.id != yo.id && x.cable == null);
    deRed ? _emite() : empieza();
  }

  // -------------------------------------------------------------- La partida

  bool _persona(int i) => i == 0 || _gente[i].cable != null;
  Iterable<int> get _presentes => [for (var i = 0; i < _gente.length; i++) if (_persona(i)) i];

  /// Se acaba cuando gana alguien o cuando ya no queda ninguna persona con fichas.
  bool get _acabada => _m!.acabada || _m!.calle == Calle.fin && !_m!.vivos.any((i) => !_m!.jugadores[i].app);

  void _reparte() {
    _listos.clear();
    _ultimo = null;
    _m!.reparte();
    if (!deRed) alGuardar?.call(jsonEncode(_m!.aJson()));
    _cambia();
  }

  void _cambia() {
    _paso++;
    if (_m!.calle == Calle.fin && !deRed) alGuardar?.call(_acabada ? null : jsonEncode(_m!.aJson()));
    _emite();
    _programa();
  }

  void _espera(int ms, void Function() f) => _t = Timer(Duration(milliseconds: (ms * ritmo).round()), () => _muerta || _m == null ? null : f());

  void _programa() {
    _t?.cancel();
    final m = _m;
    if (m == null || _muerta) return;
    if (m.calle == Calle.fin) {
      // En solitario se espera a que toques; con más gente, sigue sola.
      if (!_acabada && _presentes.length > 1) _espera(9000, _reparte);
    } else if (m.cerrada) {
      _espera(m.descubierta ? 1500 : 900, () {
        m.avanza();
        _cambia();
      });
    } else {
      final i = m.turno;
      if (m.jugadores[i].app) {
        _espera(650 + _z.nextInt(750), () => _hace(i, () => juegaApp(m, _z)));
      } else if (m.cambio && (!_persona(i) || _presentes.length > 1)) {
        // A quien no contesta, la app le elige las cartas.
        _espera(_persona(i) ? _plazo * 1000 : 7000, () => _hace(i, () => juegaApp(m, _z)));
      } else if (!_persona(i) || _presentes.length > 1) {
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
        _listos.containsAll(_presentes) ? _reparte() : _emite();
      case 'gesto' when n is int && n >= 0 && n < cuantosGestos:
        final ya = DateTime.now();
        if (ya.difference(_ultimoGesto[i] ?? DateTime(2000)).inMilliseconds < 600) return;
        _ultimoGesto[i] = ya;
        if (!_muerta) _gestos.add((i, n));
        for (final x in _gente) {
          x.cable?.manda({'t': 'gesto', 'i': i, 'n': n});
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
  void manda(Mensaje m) => _orden(0, m);

  Vista _para(int i) {
    final m = _m!, v = m.vista(i);
    for (final (k, x) in (v['jugadores'] as List).indexed) {
      (x as Mensaje)['ausente'] = !m.jugadores[k].app && !_persona(k);
    }
    v['paso'] = _paso;
    v['listo'] = _listos.contains(i);
    v['ultimo'] = _ultimo == null ? null : [_ultimo!.$1, _ultimo!.$2, _ultimo!.$3];
    v['plazo'] = m.turno >= 0 && !m.jugadores[m.turno].app && _presentes.length > 1 ? _plazo : 0;
    if (_acabada) {
      v['acabada'] = true;
      v['puestos'] = m.clasificacion;
    }
    return Vista(v);
  }

  void _emite() {
    if (_muerta) return;
    sala = [for (final x in _gente) {'nombre': x.nombre, 'cara': x.cara, 'app': x.id.isEmpty}];
    if (_m != null) vista = _para(0);
    for (final (i, x) in _gente.indexed) {
      x.cable?.manda(_m == null ? {'t': 'sala', 'gente': sala, 'tipo': tipo.index} : {'t': 'vista', 'v': _para(i).j});
    }
    _avisa();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
    _puerta.cierra();
  }
}

/// Un sitio en la mesa de otro móvil.
class Invitado extends Silla {
  Invitado(Yo yo, InternetAddress donde, {int enPuerto = puerto, Duration paciencia = const Duration(seconds: 60)}) {
    _enlace = Enlace(donde, enPuerto, saluda: yo.saludo, alLlegar: _oye, alCambiar: _avisa, paciencia: paciencia);
  }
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
        vista = null;
      case 'vista':
        vista = Vista(m['v'] as Mensaje);
      case 'gesto':
        if (!_muerta) _gestos.add((m['i'] as int, m['n'] as int));
        return;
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
