/// Jugar entre móviles: un mensaje JSON por línea, de móvil a móvil. Por dónde van los mensajes lo decide una `Via`:
/// la wifi de casa está aquí, internet en `red_lejos.dart` y el Bluetooth en `red_cerca.dart`.
/// Un juego nuevo no necesita tocar nada de aquí: le basta con `red_duelo.dart`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'memoria.dart';

typedef Mensaje = Map<String, dynamic>;

const cuantasCaras = 18;

/// Quién eres. El identificador no se enseña a nadie: sirve para recuperar tu sitio si se corta la wifi.
class Yo {
  const Yo(this.id, this.nombre, this.cara);
  final String id, nombre;
  final int cara;

  /// Quien usa este móvil. Las claves se llaman así por un juego que ya no está: cambiarlas borraría el nombre de quien ya lo ha puesto.
  factory Yo.de(Memoria m, String nombre) {
    var id = m.aMedias('poquer_id');
    if (id == null) {
      final z = Random.secure();
      m.guarda('poquer_id', id = List.generate(24, (_) => z.nextInt(16).toRadixString(16)).join());
    }
    m.guarda('poquer_nombre', nombre.trim());
    return Yo(id, nombre.trim().isEmpty ? 'Tú' : nombre.trim(), m.numero('poquer_cara', 0));
  }
  static String nombreEn(Memoria m) => m.aMedias('poquer_nombre') ?? '';
  Mensaje saludo(String juego) => {'t': 'hola', 'v': 14, 'juego': juego, 'id': id, 'nombre': nombre, 'cara': cara};
}

/// Lo que dice quien llega, ya revisado: viene de otro móvil y no hay que fiarse.
class Llegada {
  Llegada(Mensaje m)
      : id = '${m['id']}',
        nombre = _limpia('${m['nombre']}'),
        cara = m['cara'] is int ? (m['cara'] as int).clamp(0, cuantasCaras - 1) : 0,
        version = m['v'] == 14,
        juego = '${m['juego'] ?? 'polvora'}';
  final String id, nombre, juego;
  final int cara;
  final bool version;
  bool get vale => id.length >= 8 && id.length <= 60;
  static String _limpia(String x) {
    final t = x.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
    return t.isEmpty ? 'Alguien' : String.fromCharCodes(t.runes.take(12));
  }
}

/// Por dónde viajan los mensajes entre dos móviles.
abstract class Via {
  Stream<List<int>> get llega;
  void manda(List<int> x);

  /// Espera a que haya salido todo lo mandado.
  Future<void> vacia();
  void cierra();

  /// Cada cuánto se dice «sigo aquí».
  Duration get pulso => const Duration(seconds: 4);
}

/// Otra entrada a la partida de quien abre, además de la wifi. Lleva a la `Puerta` a quien llega.
abstract class Boca {
  Future<void> abre();
  void cierra();
}

class ViaWifi extends Via {
  ViaWifi(this._s) {
    try {
      _s.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    _s.done.catchError((Object _) {});
  }
  final Socket _s;
  @override
  Stream<List<int>> get llega => _s.cast<List<int>>();
  @override
  void manda(List<int> x) => _s.add(x);
  @override
  Future<void> vacia() => _s.flush();
  @override
  void cierra() => _s.destroy();
}

/// Una conexión que habla en líneas de JSON y se da cuenta de que el otro lado ya no está.
class Cable {
  Cable(this._s, {required this.alLlegar, required this.alCortar}) {
    _s.llega.transform(const Utf8Decoder(allowMalformed: true)).listen(_lee, onError: (Object _) => corta(), onDone: corta, cancelOnError: true);
    _pulso = Timer.periodic(_s.pulso, (_) {
      if (_oido.elapsedMilliseconds > _s.pulso.inMilliseconds * 3.25) return corta();
      manda({'t': 'pulso'});
    });
  }
  final Via _s;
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
    // Nadie manda mensajes tan largos.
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
      _s.manda(utf8.encode('${jsonEncode(m)}\n'));
    } catch (_) {
      corta();
    }
  }

  void corta() {
    if (!vivo) return;
    vivo = false;
    _pulso.cancel();
    _s.cierra();
    alCortar(this);
  }

  /// Corta dejando salir lo último que se ha dicho.
  Future<void> despide(Mensaje m) async {
    manda(m);
    if (!vivo) return;
    vivo = false;
    _pulso.cancel();
    try {
      await _s.vacia().timeout(const Duration(seconds: 1));
    } catch (_) {}
    _s.cierra();
    alCortar(this);
  }
}

/// El móvil que abre: escucha y avisa de quién llega y quién se corta.
class Puerta {
  Puerta({required this.alLlegar, required this.alCortar, required this.conocido});
  final void Function(Cable, Mensaje) alLlegar;
  final void Function(Cable) alCortar;

  /// Si ese cable ya tiene sitio en la partida.
  final bool Function(Cable) conocido;
  final _cables = <Cable>{};
  ServerSocket? _s;
  bool _cerrada = false;
  int? get numero => _s?.port;

  Future<void> abre(int puerto) async {
    final s = await ServerSocket.bind(InternetAddress.anyIPv4, puerto);
    if (_cerrada) {
      await s.close();
      return;
    }
    _s = s;
    s.listen((x) => llega(ViaWifi(x)), onError: (Object _) {}, onDone: () {
      // El sistema puede cerrar la puerta si la app pasa un rato en segundo plano.
      if (!_cerrada) Timer(const Duration(seconds: 1), () => _cerrada ? null : abre(s.port).catchError((Object _) {}));
    });
  }

  /// Alguien llega, por donde sea.
  void llega(Via s) {
    if (_cerrada || _cables.length > 30) return s.cierra();
    final c = Cable(s, alLlegar: alLlegar, alCortar: (c) {
      _cables.remove(c);
      if (!_cerrada) alCortar(c);
    });
    _cables.add(c);
    // Quien no se presenta, fuera.
    Timer(const Duration(seconds: 6), () => conocido(c) ? null : c.corta());
  }

  void cierra() {
    _cerrada = true;
    _s?.close();
    for (final c in [..._cables]) {
      unawaited(c.despide({'t': 'cierra'}));
    }
  }
}

/// No se puede entrar, y se sabe por qué: se le dice a quien juega.
class NoSePuede implements Exception {
  const NoSePuede(this.por);
  final String por;
}

/// Quien abrió volverá: se sigue llamando un rato.
class AunNo implements Exception {
  const AunNo();
}

/// El móvil que entra: saluda, y si se corta vuelve a entrar solo.
class Enlace {
  Enlace(InternetAddress donde, int puerto, {required Mensaje saluda, required void Function(Mensaje) alLlegar, required void Function() alCambiar, Duration paciencia = const Duration(seconds: 60)})
      : this.por(() async => ViaWifi(await Socket.connect(donde, puerto, timeout: const Duration(seconds: 4))), saluda: saluda, alLlegar: alLlegar, alCambiar: alCambiar, paciencia: paciencia);

  /// Entrar por otro camino. `llama` abre una vía nueva cada vez que hace falta.
  Enlace.por(this.llama, {required this.saluda, required this.alLlegar, required this.alCambiar, this.paciencia = const Duration(seconds: 60)}) {
    _conecta();
  }
  final Future<Via> Function() llama;
  final Mensaje saluda;
  final void Function(Mensaje) alLlegar;
  final void Function() alCambiar;
  final Duration paciencia;

  /// Por qué se ha acabado, si se ha acabado.
  String? cerrada;
  bool reconecta = false;
  bool _dentro = false, _muerto = false;
  final _sin = Stopwatch()..start();
  Cable? _c;
  Timer? _t;
  bool get vivo => _c?.vivo ?? false;

  Future<void> _conecta() async {
    try {
      final s = await llama();
      if (_muerto || cerrada != null) return s.cierra();
      _c = Cable(s, alLlegar: _oye, alCortar: (_) => _reintenta())..manda(saluda);
    } on AunNo {
      if (_muerto || cerrada != null) return;
      if (_sin.elapsed > paciencia) return cierra('Quien te ha invitado no está en el juego. Avísale y prueba otra vez.');
      _t = Timer(const Duration(seconds: 3), _conecta);
    } on NoSePuede catch (e) {
      _dentro ? _reintenta() : cierra(e.por);
    } catch (_) {
      _reintenta();
    }
  }

  void _reintenta() {
    _c = null;
    if (_muerto || cerrada != null) return;
    // Si nunca se llegó a entrar, no hay nada que esperar.
    if (!_dentro) return cierra('No se ha podido entrar en la partida.');
    if (!reconecta) _sin.reset();
    if (_sin.elapsed > paciencia) return cierra('Se ha perdido la partida.');
    reconecta = true;
    alCambiar();
    _t = Timer(const Duration(seconds: 2), _conecta);
  }

  /// Se acaba, y se dice por qué.
  void cierra(String por) {
    cerrada = por;
    reconecta = false;
    final c = _c;
    _c = null;
    c?.corta();
    alCambiar();
  }

  void _oye(Cable c, Mensaje m) {
    if (_muerto || cerrada != null) return;
    if (m['t'] == 'no' || m['t'] == 'cierra') {
      return cierra(m['t'] == 'no' ? '${m['por']}' : 'Quien abrió la partida la ha cerrado.');
    }
    _dentro = true;
    reconecta = false;
    alLlegar(m);
  }

  void manda(Mensaje m) => _c?.manda(m);

  void deja() {
    _muerto = true;
    _t?.cancel();
    final c = _c;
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

Future<Hallada?> pregunta(InternetAddress a, int enPuerto, {Duration espera = const Duration(milliseconds: 700)}) async {
  try {
    final s = await Socket.connect(a, enPuerto, timeout: espera), r = Completer<Hallada?>();
    final c = Cable(ViaWifi(s), alCortar: (_) => r.isCompleted ? null : r.complete(), alLlegar: (_, m) {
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

/// Pregunta casa por casa en la wifi quién tiene una partida abierta. Así no hacen falta permisos especiales.
Future<List<Hallada>> busca(int enPuerto) async {
  final hay = <Hallada>[];
  for (final yo in (await redes()).take(2)) {
    final [a, b, c, d] = yo.rawAddress;
    for (var k = 1; k < 255; k += 64) {
      final l = await Future.wait([for (var x = k; x < min(255, k + 64); x++) if (x != d) pregunta(InternetAddress('$a.$b.$c.$x'), enPuerto)]);
      hay.addAll(l.nonNulls);
    }
  }
  return hay;
}

/// Repite la búsqueda mientras la pantalla está abierta.
class Rastreador extends ChangeNotifier {
  Rastreador({required this.con, this.mias = redes}) {
    _mira();
  }
  final Future<List<Hallada>> Function() con;
  final Future<List<InternetAddress>> Function() mias;
  List<Hallada> hay = [];
  bool sinRed = false, _muerto = false;
  Timer? _t;

  /// Lo que falla del código que se está escribiendo.
  String? error;

  Future<void> _mira() async {
    final sin = (await mias()).isEmpty, l = sin ? <Hallada>[] : await con();
    if (_muerto) return;
    sinRed = sin;
    hay = l;
    notifyListeners();
    _t = Timer(const Duration(seconds: 3), _mira);
  }

  /// La dirección del código, cuando ya está entero y puede ser.
  Future<InternetAddress?> codigo(String c) async {
    error = null;
    InternetAddress? a;
    if (c.length >= 4) {
      final r = await mias();
      a = r.isEmpty ? null : direccionDe(c, r.first);
      if (a == null) error = r.isEmpty ? 'No estás en ninguna wifi.' : 'Ese código no existe. Revísalo.';
    }
    if (!_muerto) notifyListeners();
    return a;
  }

  @override
  void dispose() {
    _muerto = true;
    _t?.cancel();
    super.dispose();
  }
}
