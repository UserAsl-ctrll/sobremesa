import 'dart:async';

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
  static final _voces = <String, AudioPlayer>{};

  static AudioPlayer? _disco;
  static String? _suena, _pedida;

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
      await v.play(AssetSource('sonidos/$n.wav'), volume: .35, ctx: AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
    } catch (_) {
      // Sin música también se juega.
    }
  }

  static void toca(String nombre) {
    if (activo) unawaited(_toca(nombre));
  }

  static Future<void> _toca(String nombre) async {
    try {
      final v = _voces[nombre] ??= AudioPlayer();
      await v.stop();
      await v.play(AssetSource('sonidos/$nombre.wav'), volume: .7, ctx: AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
    } catch (_) {
      // Un efecto perdido no debe interrumpir la partida.
    }
  }
}
