import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Efectos de sonido. Si el móvil no puede reproducirlos, el juego sigue en silencio.
class Sonido {
  static bool activo = true;
  static final _voces = <String, AudioPlayer>{};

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
