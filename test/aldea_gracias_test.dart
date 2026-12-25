import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda.dart';
import 'ayuda_aldea.dart';

/// Las curiosidades de la nieve: están donde se pueden ver, salen una por día y se recuerdan las que has tocado.
void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({'aldea_guia': 1, 'aldea_saludo': 9, 'aldea_consejos': 4095}));

  test('cada una tiene su nombre y sale un día distinto', () {
    expect({for (final g in gracias) g.id}.length, gracias.length);
    final a = Aldea(semilla: 3, fundada: true), m = Mundo(a, 3);
    expect(m.cuantasGracias, 1);
    while (a.dia < 4) {
      a.asuntos.isEmpty ? a.tic() : a.responde(0);
    }
    expect(m.cuantasGracias, 4);
    expect(Mundo(Aldea(semilla: 3, fundada: true), 3, lejos: true).cuantasGracias, gracias.length);
  });

  test('en cualquier aldea caen fuera del muro, separadas, y se pueden tocar', () {
    for (final semilla in [1, 2, 3, 7, 11, 40, 99, 1234]) {
      final m = Mundo(Aldea(semilla: semilla, fundada: true), semilla, lejos: true)..escala = 24;
      for (var k = 0; k < gracias.length; k++) {
        final o = m.centroDe(k), p = aP(o);
        expect(p.x > 1 && p.y > 1 && p.x < lado - 1 && p.y < lado - 1, isTrue, reason: '$semilla ${gracias[k].id} $p');
        expect((p.x - 28).abs() > 14 || (p.y - 28).abs() > 14 || gracias[k].id == 'muneco', isTrue, reason: '$semilla ${gracias[k].id} dentro');
        for (var j = 0; j < k; j++) {
          expect((m.centroDe(j) - o).distance, greaterThan(gracias[k].id == 'muneco' || gracias[j].id == 'muneco' ? .8 : 1.5), reason: '$semilla ${gracias[k].id} encima de ${gracias[j].id}');
        }
        expect(m.graciaEn(o), k, reason: '$semilla ${gracias[k].id}');
      }
    }
  });

  test('el muñeco se acerca un poco cada día y no cruza el muro', () {
    final a = Aldea(semilla: 3, fundada: true), m = Mundo(a, 3, lejos: true), k = gracias.indexWhere((g) => g.id == 'muneco');
    var antes = 99.0;
    for (var d = 0; d < 30; d++) {
      final hoy = a.dia;
      while (a.dia == hoy && a.final_ == null) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      final y = m.centroDe(k).dy - a.muroB;
      expect(y, lessThanOrEqualTo(antes));
      expect(y, greaterThan(1));
      antes = y;
    }
  });

  testWidgets('tocar una la cuenta, y se recuerda', (t) async {
    final a = Aldea(semilla: 3, fundada: true);
    final memoria = await pon(t, (m) => MaterialApp(home: AldeaJuego(aldea: a, semilla: 3, memoria: m)));
    await baja(t);
    final m = mundoDe(t);
    m
      ..vista = m.centroDe(0)
      ..avisa();
    await t.pump();
    for (final p in a.gente) {
      p.sitio = const Punto(28, 28);
    }
    for (final b in a.bichos) {
      b.sitio = const Punto(28, 28);
    }
    final r = t.getRect(clave('mapa'));
    await t.tapAt(r.center + (m.centroDe(0) - m.vista) * m.escala);
    await t.pumpAndSettle();
    expect(find.textContaining('Curiosidad 1 de ${gracias.length + graciasValle.length}'), findsOneWidget);
    expect(find.textContaining('Te mira'), findsOneWidget);
    expect(memoria.numero('aldea_gracias', 0), 1);
    expect(a.yo.destino, isNull);
    await t.pumpWidget(const SizedBox());
  });
}
