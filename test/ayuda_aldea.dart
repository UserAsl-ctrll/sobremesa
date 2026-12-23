/// Lo que comparten las pruebas de Empalizada.
library;

import 'dart:convert';

import 'package:sobremesa/aldea_reglas.dart';

/// Quien gobierna mira las reservas y mueve el esfuerzo.
void economia(Aldea a, {int guardias = 4}) {
  a
    ..ajusta(Sector.comida, a.comida < a.gastoComida * 3 ? 3 : 2)
    ..ajusta(Sector.calor, a.madera < a.gastoMadera * 3 ? 3 : 2)
    ..ajusta(Sector.defensa, guardias > 3 ? 3 : guardias > 1 ? 2 : 0);
}

/// Juega hasta un día contestando siempre lo mismo.
void hasta(Aldea a, int dia, {int r = 0, bool reparte = true}) {
  while (a.final_ == null && a.dia < dia) {
    if (a.asuntos.isNotEmpty) {
      a.responde(r.clamp(0, a.asuntos.first.opciones.length - 1));
    } else {
      if (reparte && a.paso % pasosPorDia == 0) economia(a, guardias: 4);
      a.tic();
    }
  }
}

String foto(Aldea a) => jsonEncode(a.aJson());
