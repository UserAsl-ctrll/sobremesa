/// Lo que está despierto va en el APK y lo dormido no.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/main.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/portada.dart';

import 'ayuda.dart';

void main() {
  setUpAll(cargaLetras);

  test('cada juego con página lleva su carpeta solo si está despierto', () {
    final lineas = File('pubspec.yaml').readAsLinesSync().map((l) => l.trim());
    for (final k in const ['gravilla', 'dique', 'cencellada']) {
      expect(lineas.contains('- assets/$k/'), despiertos.contains(k), reason: k);
    }
  });

  testWidgets('con un solo juego la app se abre en él, sin flecha de volver, y no toca lo guardado de los dormidos', (t) async {
    SharedPreferences.setMockInitialValues({'dique:a_medias': 'mi ciudad', 'portada:a_medias': 'dique'});
    final p = await SharedPreferences.getInstance();
    await pon(t, App.new);
    expect(find.byType(PolvoraPantalla), findsOneWidget);
    expect(find.byType(Portada), findsNothing);
    expect(find.byTooltip('Volver'), findsNothing);
    await toca(t, 'mas');
    expect(find.byTooltip('Volver'), findsOneWidget);
    expect(p.getString('dique:a_medias'), 'mi ciudad');
  }, skip: despiertos.length > 1);
}
