import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

void toque([String sonido = 'nota1']) {
  HapticFeedback.selectionClick();
  Sonido.toca(sonido);
}

void golpe(String sonido) {
  HapticFeedback.heavyImpact();
  Sonido.toca(sonido);
}

/// Efectos de sonido. Si el móvil no puede reproducirlos, el juego sigue en silencio.
class Sonido {
  static bool activo = true;

  /// Para las pruebas y para grabar: oye lo que sonaría, con su fuerza, y entonces no suena nada. Los bucles llegan con `true`.
  static void Function(String nombre, double fuerza, bool bucle)? espia;
  static final _voces = <String, AudioPlayer>{};

  static AudioPlayer? _disco;
  static String? _suena, _pedida;

  /// Un nombre suelto es un `.wav`; si no, trae su carpeta y su final.
  static AssetSource _de(String n) => AssetSource('sonidos/${n.contains('.') ? n : '$n.wav'}');
  static final _mezcla = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();

  static final _capas = <String, _Capa>{};

  /// Varios bucles a la vez, cada uno a su volumen, de 0 a 1. Hay que llamar cada poco con lo que se quiere oír y lo que ha pasado
  /// desde la última vez: cada capa sube o baja despacio hasta su sitio. La que llega a cero se para, y al volver sigue por donde iba.
  static void fondo(Map<String, double> quiere, double dt, {double tarda = 2}) {
    if (espia case final e?) return quiere.forEach((n, x) => e(n, x, true));
    for (final n in {...quiere.keys, ..._capas.keys}) {
      final va = activo ? (quiere[n] ?? 0).clamp(0.0, 1.0) : 0.0;
      if (va <= 0 && _capas[n] == null) continue;
      (_capas[n] ??= _Capa(_de(n))).acerca(va, dt / tarda);
    }
  }

  /// Se acabó el fondo: fuera todas las capas.
  static void sinFondo() {
    for (final c in _capas.values) {
      c.cierra();
    }
    _capas.clear();
  }

  /// Al salir de la app la música calla, y vuelve al regresar.
  static void pausa(bool si) {
    final q = _pedida;
    musica(si ? null : q);
    _pedida = q;
  }

  /// Música de fondo en bucle, o silencio con `null`. Repetir la misma no la reinicia.
  static void musica(String? nombre) {
    _pedida = nombre;
    final n = activo ? nombre : null;
    if (n == _suena) return;
    _suena = n;
    unawaited(_musica(n));
  }

  static Future<void> _musica(String? n) async {
    try {
      if (n == null) return await _disco?.stop();
      final v = _disco ??= AudioPlayer();
      await v.setReleaseMode(ReleaseMode.loop);
      await v.play(_de(n), volume: .35, ctx: _mezcla);
    } catch (_) {
      // Sin música también se juega.
    }
  }

  /// `fuerza`, de 0 a 1. Con `seco`, para golpes cortos que se repiten: suena antes, pero no sirve para nada largo.
  static void toca(String nombre, {double fuerza = 1, bool seco = false}) {
    if (espia case final e?) return e(nombre, fuerza, false);
    if (activo && fuerza > .02) unawaited(_toca(nombre, fuerza, seco));
  }

  static Future<void> _toca(String nombre, double fuerza, bool seco) async {
    try {
      final v = _voces[nombre] ??= AudioPlayer();
      await v.stop();
      await v.play(_de(nombre), volume: .7 * fuerza, ctx: _mezcla, mode: seco ? PlayerMode.lowLatency : PlayerMode.mediaPlayer);
    } catch (_) {
      // Un efecto perdido no debe interrumpir la partida.
    }
  }
}

/// Una capa del fondo: un bucle que sube, baja y se para solo.
class _Capa {
  _Capa(this._que);
  final AssetSource _que;
  final _v = AudioPlayer();
  double _vol = 0, _puesto = 0;
  bool _suena = false, _lista = false;

  void acerca(double va, double paso) {
    if (_vol == va) return;
    _vol = va > _vol ? min(va, _vol + paso) : max(va, _vol - paso);
    // El oído no distingue pasos más finos, y cada uno es un recado al móvil.
    if ((_vol - _puesto).abs() < .012 && _vol != va) return;
    _puesto = _vol;
    unawaited(_pon(_vol));
  }

  Future<void> _pon(double x) async {
    try {
      if (x <= 0) {
        _suena = false;
        await _v.setVolume(0);
        return await _v.pause();
      }
      if (_suena) return await _v.setVolume(x);
      _suena = true;
      if (_lista) {
        await _v.setVolume(x);
        return await _v.resume();
      }
      _lista = true;
      await _v.setReleaseMode(ReleaseMode.loop);
      await _v.play(_que, volume: x, ctx: Sonido._mezcla);
      // Mientras cargaba puede haberse pedido silencio.
      if (!_suena) await _v.pause();
    } catch (_) {
      // Sin fondo también se juega.
    }
  }

  void cierra() {
    _suena = false;
    unawaited(_v.dispose().catchError((Object _) {}));
  }
}
