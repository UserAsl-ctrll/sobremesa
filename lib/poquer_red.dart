/// La mesa de póker entre móviles. Quien la abre reparte y manda a cada cual solo lo que puede ver.
/// Todo va por la wifi, de móvil a móvil: un mensaje JSON por línea. No hay servidor.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'poquer_reglas.dart';

typedef Mensaje = Map<String, dynamic>;

const puerto = 47113, asientos = 6, cuantasCaras = 18, cuantosGestos = 8;

/// Quienes juegan cuando falta gente, con su cara.
const plantilla = [('Eli', 1), ('Jane', 2), ('Gina', 3), ('Steve', 4), ('Rose', 5)];

/// Quién eres. El identificador no se enseña a nadie: sirve para recuperar tu sitio si se corta la wifi.
class Yo {
  const Yo(this.id, this.nombre, this.cara);
  final String id, nombre;
  final int cara;
}

/// Lo que ve un asiento durante la partida. Lo prepara `Mesa.vista`.
extension type Vista(Mensaje j) {
  int get yo => j['yo'] as int;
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
  Vista? vista;

  /// Por qué se ha acabado la conexión, si se ha acabado.
  String? cerrada;
  bool reconecta = false, _muerta = false;
  final _gestos = StreamController<(int, int)>.broadcast();
  Stream<(int asiento, int gesto)> get gestos => _gestos.stream;

  void manda(Mensaje m);
  void juega(String que, [int n = 0]) => manda({'t': 'juega', 'que': que, 'n': n, 'paso': vista?.paso ?? -1});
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

/// Una conexión que habla en líneas de JSON y se da cuenta de que el otro lado ya no está.
class Cable {
  Cable(this._s, {required this.alLlegar, required this.alCortar}) {
    try {
      _s.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    _s.done.catchError((Object _) {});
    _s.cast<List<int>>().transform(const Utf8Decoder(allowMalformed: true)).listen(_lee, onError: (Object _) => corta(), onDone: corta, cancelOnError: true);
    _pulso = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_oido.elapsedMilliseconds > 13000) return corta();
      manda({'t': 'pulso'});
    });
  }
  final Socket _s;
  final void Function(Cable, Mensaje) alLlegar;
  final void Function(Cable) alCortar;
  final _oido = Stopwatch()..start();
  late final Timer _pulso;
  String _resto = '';
  bool vivo = true;

  void _lee(String x) {
    _oido.reset();
    _resto += x;
    final l = _resto.split('\n');
    _resto = l.removeLast();
    // Nadie de la mesa manda mensajes tan largos.
    if (_resto.length > 20000) return corta();
    for (final t in l) {
      if (!vivo) return;
      try {
        final m = jsonDecode(t);
        if (m is Mensaje && m['t'] != 'pulso') alLlegar(this, m);
      } catch (_) {
        // Un mensaje roto o de otra versión no debe parar la partida.
      }
    }
  }

  void manda(Mensaje m) {
    if (!vivo) return;
    try {
      _s.write('${jsonEncode(m)}\n');
    } catch (_) {
      corta();
    }
  }

  void corta() {
    if (!vivo) return;
    vivo = false;
    _pulso.cancel();
    _s.destroy();
    alCortar(this);
  }

  /// Corta dejando salir lo último que se ha dicho.
  Future<void> despide(Mensaje m) async {
    manda(m);
    if (!vivo) return;
    vivo = false;
    _pulso.cancel();
    try {
      await _s.flush().timeout(const Duration(seconds: 1));
    } catch (_) {}
    _s.destroy();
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
  Anfitrion(this.yo, {int rivales = 0, Random? azar, this.ritmo = 1, this.alGuardar}) : _z = azar ?? Random.secure() {
    _gente.add(_Asiento(yo.nombre, yo.cara, yo.id));
    for (var i = 0; i < rivales; i++) {
      ponApp();
    }
  }

  /// Sigue una partida en solitario guardada.
  Anfitrion.sigue(this.yo, Mensaje j, {Random? azar, this.ritmo = 1, this.alGuardar}) : _z = azar ?? Random.secure() {
    final m = _m = Mesa.deJson(j, _z);
    _gente.addAll([for (final x in m.jugadores) _Asiento(x.nombre, x.cara, x.id)]);
    _reparte();
  }

  final Yo yo;
  final Random _z;

  /// Velocidad de las esperas. Las pruebas la ponen casi a cero.
  final double ritmo;
  final void Function(String?)? alGuardar;
  final _gente = <_Asiento>[];
  final _cables = <Cable>{};
  final _listos = <int>{};
  final _ultimoGesto = <int, DateTime>{};
  Mesa? _m;
  Timer? _t;
  ServerSocket? _servidor;
  bool deRed = false;
  int _paso = 0;
  (int, String, int)? _ultimo;

  // -------------------------------------------------------------- La sala

  Future<void> abre({int enPuerto = puerto}) async {
    deRed = true;
    final s = _servidor = await ServerSocket.bind(InternetAddress.anyIPv4, enPuerto);
    if (_muerta) {
      await s.close();
      return;
    }
    s.listen(_llega, onError: (Object _) {}, onDone: () {
      // El sistema puede cerrar la puerta si la app pasa un rato en segundo plano.
      if (!_muerta && identical(_servidor, s)) Timer(const Duration(seconds: 1), () => _muerta ? null : abre(enPuerto: s.port).catchError((Object _) {}));
    });
    _emite();
  }

  int? get enPuerto => _servidor?.port;

  void _llega(Socket s) {
    if (_cables.length > 30) return s.destroy();
    final c = Cable(s, alLlegar: _oye, alCortar: _corta);
    _cables.add(c);
    // Quien no se presenta, fuera.
    Timer(const Duration(seconds: 6), () => _gente.any((x) => x.cable == c) ? null : c.corta());
  }

  void _corta(Cable c) {
    _cables.remove(c);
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
    final id = '${m['id']}', dice = '${m['nombre']}'.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
    final nombre = dice.isEmpty ? 'Alguien' : String.fromCharCodes(dice.runes.take(12)), cara = m['cara'] is int ? (m['cara'] as int).clamp(0, cuantasCaras - 1) : 0;
    if (m['v'] != 1) return unawaited(c.despide({'t': 'no', 'por': 'Las dos apps tienen que tener la misma versión.'}));
    if (id.length < 8 || id.length > 60 || id == yo.id) return c.corta();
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

  void empieza() {
    if (_gente.length < 2) return;
    _m = Mesa([for (final x in _gente) Jugador(x.nombre, x.cara, id: x.id)], _z);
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
      } else if (!_persona(i) || _presentes.length > 1) {
        _espera(_persona(i) ? _plazo * 1000 : 7000, () => _hace(i, m.debe(i) == 0 ? m.sigue : m.noVa));
      }
    }
  }

  static const _plazo = 45;

  void _hace(int i, void Function() f) {
    final m = _m!, x = m.jugadores[i], antes = m.maxima, debia = m.debe(i), tenia = x.fichas, puesto = x.puesto;
    f();
    final echa = x.puesto - puesto;
    _ultimo = (i, x.fuera ? 'fuera' : echa >= tenia && echa > 0 ? 'todo' : m.maxima > antes ? 'sube' : debia == 0 ? 'pasa' : 'iguala', m.maxima > antes ? m.maxima : echa);
    _cambia();
  }

  void _orden(int i, Mensaje o) {
    final m = _m, n = o['n'];
    switch (o['t']) {
      case 'juega' when m != null && m.turno == i && o['paso'] == _paso:
        final f = switch (o['que']) { 'sigue' => m.sigue, 'fuera' => m.noVa, 'sube' when n is int => () => m.sube(n), _ => null };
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
      x.cable?.manda(_m == null ? {'t': 'sala', 'gente': sala} : {'t': 'vista', 'v': _para(i).j});
    }
    _avisa();
  }

  @override
  void dispose() {
    _t?.cancel();
    final s = _servidor;
    _servidor = null;
    s?.close();
    super.dispose();
    for (final c in [..._cables]) {
      unawaited(c.despide({'t': 'cierra'}));
    }
  }
}

/// Un sitio en la mesa de otro móvil.
class Invitado extends Silla {
  Invitado(this.yo, this.donde, {this.enPuerto = puerto, this.paciencia = const Duration(seconds: 60)}) {
    _conecta();
  }
  final Yo yo;
  final InternetAddress donde;
  final int enPuerto;
  final Duration paciencia;
  final _sin = Stopwatch()..start();
  Cable? _c;
  Timer? _t;

  Future<void> _conecta() async {
    try {
      final s = await Socket.connect(donde, enPuerto, timeout: const Duration(seconds: 4));
      if (_muerta || cerrada != null) return s.destroy();
      _c = Cable(s, alLlegar: _oye, alCortar: (_) => _reintenta())..manda({'t': 'hola', 'v': 1, 'id': yo.id, 'nombre': yo.nombre, 'cara': yo.cara});
    } catch (_) {
      _reintenta();
    }
  }

  void _reintenta() {
    _c = null;
    if (_muerta || cerrada != null) return;
    if (!reconecta) _sin.reset();
    // Si nunca se llegó a entrar, no hay nada que esperar.
    if (_sin.elapsed > paciencia || sala.isEmpty && vista == null) return _cierra(sala.isEmpty && vista == null ? 'No se ha podido entrar en la mesa.' : 'Se ha perdido la mesa.');
    reconecta = true;
    _avisa();
    _t = Timer(const Duration(seconds: 2), _conecta);
  }

  void _cierra(String por) {
    cerrada = por;
    reconecta = false;
    _avisa();
  }

  void _oye(Cable c, Mensaje m) {
    switch (m['t']) {
      case 'sala':
        sala = (m['gente'] as List).cast<Mensaje>();
        vista = null;
        reconecta = false;
      case 'vista':
        vista = Vista(m['v'] as Mensaje);
        reconecta = false;
      case 'gesto':
        if (!_muerta) _gestos.add((m['i'] as int, m['n'] as int));
        return;
      case 'no':
        _cierra('${m['por']}');
        return c.corta();
      case 'cierra':
        _cierra('Quien abrió la mesa la ha cerrado.');
        return c.corta();
    }
    _avisa();
  }

  @override
  void manda(Mensaje m) => _c?.manda(m);

  @override
  void dispose() {
    _t?.cancel();
    final c = _c;
    super.dispose();
    if (c != null) unawaited(c.despide({'t': 'adios'}));
  }
}

// -------------------------------------------------------------- Encontrarse

/// Direcciones de este móvil en redes de casa. Primero la wifi; los datos móviles no cuentan.
Future<List<InternetAddress>> redes() async {
  final l = <(int, InternetAddress)>[];
  try {
    for (final r in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
      if (RegExp(r'^(rmnet|ccmni|pdp|tun|utun|ipsec|dummy|clat|v4-)').hasMatch(r.name)) continue;
      for (final a in r.addresses) {
        final [x, y, ...] = a.rawAddress;
        if (x == 10 || x == 192 && y == 168 || x == 172 && y >= 16 && y < 32) l.add((RegExp(r'^(wlan|swlan|en|ap|bridge|eth)').hasMatch(r.name) ? 0 : 1, a));
      }
    }
  } catch (_) {}
  l.sort((a, b) => a.$1 - b.$1);
  return [for (final (_, a) in l) a];
}

const _letras = 'BCDFGHJKLMNPQRSTVWXZ';

/// El final de la dirección, en cuatro letras fáciles de dictar.
String codigoDe(InternetAddress a) {
  var n = a.rawAddress[2] << 8 | a.rawAddress[3];
  var s = '';
  for (var i = 0; i < 4; i++) {
    s = _letras[n % 20] + s;
    n ~/= 20;
  }
  return s;
}

/// La dirección de un código, vista desde una de las redes propias. Nada si el código no puede ser.
InternetAddress? direccionDe(String codigo, InternetAddress mia) {
  final c = codigo.trim().toUpperCase();
  if (c.length != 4) return null;
  var n = 0;
  for (final x in c.split('')) {
    final k = _letras.indexOf(x);
    if (k < 0) return null;
    n = n * 20 + k;
  }
  if (n > 0xffff) return null;
  return InternetAddress('${mia.rawAddress[0]}.${mia.rawAddress[1]}.${n >> 8}.${n & 255}');
}

class Hallada {
  const Hallada(this.donde, this.nombre, this.cara, this.cuantos, this.empezada);
  final InternetAddress donde;
  final String nombre;
  final int cara, cuantos;
  final bool empezada;
}

Future<Hallada?> pregunta(InternetAddress a, {int enPuerto = puerto, Duration espera = const Duration(milliseconds: 700)}) async {
  try {
    final s = await Socket.connect(a, enPuerto, timeout: espera), r = Completer<Hallada?>();
    final c = Cable(s, alCortar: (_) => r.isCompleted ? null : r.complete(), alLlegar: (_, m) {
      if (m['t'] == 'soy' && !r.isCompleted) r.complete(Hallada(a, '${m['nombre']}', (m['cara'] as int).clamp(0, cuantasCaras - 1), m['cuantos'] as int, m['empezada'] as bool));
    })
      ..manda({'t': 'quien'});
    final h = await r.future.timeout(const Duration(seconds: 2), onTimeout: () => null);
    c.corta();
    return h;
  } catch (_) {
    return null;
  }
}

/// Pregunta casa por casa en la wifi quién tiene una mesa abierta. Así no hacen falta permisos especiales.
Future<List<Hallada>> busca() async {
  final hay = <Hallada>[];
  for (final yo in (await redes()).take(2)) {
    final [a, b, c, d] = yo.rawAddress;
    for (var k = 1; k < 255; k += 64) {
      final l = await Future.wait([for (var x = k; x < min(255, k + 64); x++) if (x != d) pregunta(InternetAddress('$a.$b.$c.$x'))]);
      hay.addAll(l.nonNulls);
    }
  }
  return hay;
}
