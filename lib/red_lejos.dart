/// Jugar por internet: los dos móviles llaman a la misma sala y el servidor pasa los mensajes de uno a otro.
/// No entiende la partida ni guarda nada: `servidor/sala.js`. Sin dirección de servidor, esta manera de jugar no se ofrece.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'red.dart';

/// La dirección del servidor de salas, `wss://…`. Se puede cambiar al compilar con `--dart-define=SALAS=…`.
String servidorSalas = const String.fromEnvironment('SALAS');
bool get hayInternet => servidorSalas.isNotEmpty;

/// Seis letras fáciles de dictar, sin vocales: no se confunden ni forman palabras.
const letrasSala = 'BCDFGHJKLMNPQRSTVWXZ';
const largoSala = 6;
String _azar(int n) {
  final z = Random.secure();
  return List.generate(n, (_) => letrasSala[z.nextInt(letrasSala.length)]).join();
}

/// Lo que alguien ha escrito o pegado, si dentro hay un código. Sirve pegar la invitación entera.
String? codigoEn(String x) {
  final t = x.toUpperCase();
  return RegExp('(?<![A-ZÁÉÍÓÚÑ])[$letrasSala]{$largoSala}(?![A-ZÁÉÍÓÚÑ])').allMatches(t).lastOrNull?.group(0);
}

Future<WebSocket> _llama(String codigo, [String? llave]) => WebSocket.connect('$servidorSalas/sala/$codigo${llave == null ? '' : '?llave=$llave'}').timeout(const Duration(seconds: 10));

class ViaLejos extends Via {
  ViaLejos(this._w, this.llega);
  final WebSocket _w;
  @override
  final Stream<List<int>> llega;
  @override
  void manda(List<int> x) => _w.add(utf8.decode(x));
  @override
  Future<void> vacia() async {}
  @override
  void cierra() => unawaited(_w.close().catchError((Object _) {}));
  @override
  Duration get pulso => const Duration(seconds: 6);

  /// Entra en la sala de otra persona.
  static Future<Via> entra(String codigo) async {
    final WebSocket w;
    try {
      w = await _llama(codigo);
    } catch (_) {
      throw const NoSePuede('No se ha podido conectar. Mira si tienes internet y prueba otra vez.');
    }
    final hilo = StreamController<List<int>>(), listo = Completer<Via>();
    w.listen((x) {
      if (listo.isCompleted) return hilo.add(utf8.encode('$x'));
      // Lo primero que dice el servidor es si se puede entrar.
      switch (x) {
        case '+':
          listo.complete(ViaLejos(w, hilo.stream));
        case 'ausente':
          listo.completeError(const AunNo());
        default:
          listo.completeError(NoSePuede(x == 'llena' ? 'Ya hay dos personas en ese duelo.' : 'Ese duelo no existe o ya se ha cerrado.'));
      }
    }, onError: (Object _) {}, onDone: () {
      if (!listo.isCompleted) listo.completeError(const NoSePuede('Ese duelo no existe o ya se ha cerrado.'));
      unawaited(hilo.close());
    });
    return listo.future.timeout(const Duration(seconds: 10));
  }
}

/// La sala de quien abre. Si se corta internet, vuelve a llamar a la misma con su llave.
class Sala extends Boca {
  Sala(this.puerta);
  final Puerta puerta;
  String codigo = '';
  final _llave = _azar(20);
  WebSocket? _w;
  _ViaSala? _otro;
  Timer? _t;
  bool _cerrada = false;

  @override
  Future<void> abre() async {
    for (var n = 0; n < 4; n++) {
      codigo = _azar(largoSala);
      try {
        if (await _entra()) return;
      } catch (_) {
        break;
      }
    }
    throw const NoSePuede('No se ha podido conectar. Mira si tienes internet y prueba otra vez.');
  }

  /// Falso si ese código ya es de otra persona.
  Future<bool> _entra() async {
    final w = await _llama(codigo, _llave), listo = Completer<bool>();
    w.listen((x) {
      if (!listo.isCompleted) return listo.complete(x == 'abierta');
      switch (x) {
        case '+':
          _seVa();
          puerta.llega(_otro = _ViaSala(w, StreamController()));
        case '-':
          _seVa();
        default:
          _otro?.hilo.add(utf8.encode('$x'));
      }
    }, onError: (Object _) {}, onDone: () {
      if (!listo.isCompleted) return listo.complete(false);
      if (_w != w) return;
      _seVa();
      if (!_cerrada) _vuelve();
    });
    final si = await listo.future.timeout(const Duration(seconds: 10), onTimeout: () => false);
    if (!si || _cerrada) {
      unawaited(w.close().catchError((Object _) {}));
      return false;
    }
    // Que no se quede media conexión colgada si se pierde la cobertura.
    w.pingInterval = const Duration(seconds: 15);
    _w = w;
    return true;
  }

  void _seVa() {
    _otro?.dentro = false;
    unawaited(_otro?.hilo.close());
    _otro = null;
  }

  void _vuelve() {
    _t = Timer(const Duration(seconds: 2), () async {
      if (_cerrada) return;
      try {
        if (await _entra()) return;
      } catch (_) {}
      if (!_cerrada) _vuelve();
    });
  }

  /// Como si se perdiera la cobertura.
  @visibleForTesting
  void pierde() => unawaited(_w?.close());

  @override
  void cierra() {
    _cerrada = true;
    _t?.cancel();
    final w = _w;
    // Deja salir la despedida.
    if (w == null) return;
    Timer(const Duration(milliseconds: 300), () {
      w.add('x');
      unawaited(w.close().catchError((Object _) {}));
    });
  }
}

/// Quien está al otro lado de la sala. Cortarle a él no cierra la sala.
class _ViaSala extends ViaLejos {
  _ViaSala(WebSocket w, this.hilo) : super(w, hilo.stream);
  final StreamController<List<int>> hilo;

  /// Si aún es quien está dentro: a quien haya llegado después no hay que echarle.
  bool dentro = true;
  @override
  void manda(List<int> x) => dentro ? super.manda(x) : null;
  @override
  void cierra() {
    if (dentro) _w.add('-');
    dentro = false;
  }
}
