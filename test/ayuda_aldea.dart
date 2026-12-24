/// Lo que comparten las pruebas de Empalizada.
library;

import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_mapa.dart';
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
    if (a.oferta.isNotEmpty) a.ningunaVentaja();
  }
}

String foto(Aldea a) => jsonEncode(a.aJson());

/// Abre uno de los paneles, que están detrás de «Más».
Future<void> manda(WidgetTester t, String panel) async {
  await t.tap(find.byKey(const ValueKey('mandar')));
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(ValueKey(panel)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(panel)));
  await t.pumpAndSettle();
}

/// El mundo que se está pintando.
Mundo mundoDe(WidgetTester t) => (t.widget<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is MapaPintor)).painter! as MapaPintor).m;

/// Baja del valle a la aldea.
Future<void> baja(WidgetTester t) async {
  if (!mundoDe(t).enValle) return;
  await t.tap(find.byKey(const ValueKey('lupa0')));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}
