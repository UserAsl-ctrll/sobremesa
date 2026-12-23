/// Progreso guardado en el móvil. No se envía nada.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sonido.dart';

class Memoria extends ChangeNotifier {
  Memoria(this._p) {
    Sonido.activo = !(_p.getBool('silencio') ?? false);
  }
  final SharedPreferences _p;

  /// Mejores estrellas de un nivel; 0 si no se ha resuelto.
  int estrellas(String juego, int i) => _p.getInt('$juego$i') ?? 0;
  void gana(String juego, int i, int e) {
    if (e <= estrellas(juego, i)) return;
    _p.setInt('$juego$i', e);
    notifyListeners();
  }

  /// Ajustes y marcadores sueltos de un juego.
  int numero(String k, int si) => _p.getInt(k) ?? si;
  void ponNumero(String k, int v) => _p.setInt(k, v);

  /// Partida a medias, para seguir donde se dejó.
  String? aMedias(String k) => _p.getString('$k:a_medias');
  void guarda(String k, String? v) => v == null ? _p.remove('$k:a_medias') : _p.setString('$k:a_medias', v);

  void cambiaSonido() {
    Sonido.activo = !Sonido.activo;
    _p.setBool('silencio', !Sonido.activo);
    notifyListeners();
  }
}
