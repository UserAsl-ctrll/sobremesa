import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda.dart';
import 'ayuda_aldea.dart';

final _dir = Platform.environment['FOTOS'];
Future<void> foto(WidgetTester t, String n) async {
  if (_dir == null) return;
  await t.runAsync(() async {
    final i = await t.renderObject<RenderRepaintBoundary>(clave('foto')).toImage(pixelRatio: 2);
    File('$_dir/$n.png').writeAsBytesSync((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  });
}

Widget _app(Widget w) => RepaintBoundary(key: const ValueKey('foto'), child: MaterialApp(debugShowCheckedModeBanner: false, home: w));

/// Una primavera sin nada que impida dejar pasar los años.
Aldea _primavera() {
  for (var s = 0;; s++) {
    final a = Aldea(semilla: s, invierno: Invierno.suave, fundada: true);
    hasta(a, finInvierno);
    while (a.final_ == null && (a.asuntos.firstOrNull?.tipo != 'primavera' || a.frenaAnos != null) && a.dia < 45) {
      if (a.asuntos.firstOrNull?.tipo == 'primavera') break;
      a.asuntos.isEmpty ? a.tic() : a.responde(0);
    }
    if (a.final_ == null && a.asuntos.firstOrNull?.tipo == 'primavera' && a.frenaAnos == null) return a;
  }
}

void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({'aldea_guia': 1, 'aldea_saludo': 9, 'aldea_consejos': 4095}));

  for (final (n, (tam, letra)) in tamanos.indexed) {
    testWidgets('lo que piensan, lo que quieren y lo que se dice caben ($n)', (t) async {
      final a = Aldea(semilla: 3, fundada: true);
      hasta(a, 16);
      while (a.hora < 18.6) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      a.asuntos.clear();
      final p = a.adultos.firstWhere((p) => p.oficio != null && !p.enferma), q = a.adultos.firstWhere((q) => q != p);
      p
        ..carino = 60
        ..charlado.clear()
        ..giros = [(9, Rasgo.alegre, Rasgo.grunon, 'Perdió a ${q.nombre}')]
        ..libertad = .9
        ..origen = [.6, p.igualdad + .1, p.orden]
        ..porque[0] = 'La guardia cargó contra la plaza'
        ..afan = (Proposito(Afan.amar, 12, 'Desde aquella noche junto al fuego', con: q.id)..va = .4);
      a.sucede('perdon', quien: q, marcas: {'hambre'}, ven: 1);
      await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
      await foto(t, 'mapa$n');

      await manda(t, 'panel_gente');
      await toca(t, 'persona${p.id}');
      await toca(t, 'abre_afan');
      await toca(t, 'abre_piensa');
      expect(clave('afan'), findsOneWidget);
      expect(clave('giro9'), findsOneWidget);
      await t.ensureVisible(clave('afan'));
      await t.pumpAndSettle();
      await foto(t, 'ficha$n');
      await t.tap(clave('cierra').last);
      await t.pumpAndSettle();
      await toca(t, 'cierra');

      await manda(t, 'panel_gente');
      await toca(t, 'pagina1');
      final h = a.hechos.last;
      expect(clave('pliego_hecho${h.id}'), findsOneWidget);
      await foto(t, 'diario$n');
      await toca(t, 'explica${h.id}');
      await toca(t, 'version${a.versiones(h).first}');
      expect(h.explicado, isTrue);
      expect(clave('dicho'), findsOneWidget);
      await foto(t, 'version$n');
      await toca(t, 'cierra');

      await manda(t, 'panel_aldea');
      await toca(t, 'abre_epoca');
      await t.ensureVisible(clave('pliego_epoca'));
      await t.pumpAndSettle();
      await foto(t, 'epoca$n');
      await toca(t, 'cierra');
      await manda(t, 'panel_leyes');
      await t.ensureVisible(clave('pliego_ensenanza'));
      await t.pumpAndSettle();
      await foto(t, 'leyes$n');
      await toca(t, 'cierra');
      expect(t.takeException(), isNull);
    });

    testWidgets('con el buen tiempo pasan los años, se cuenta qué ha cambiado y se puede dejar el mando ($n)', (t) async {
      final a = _primavera();
      await pon(t, (m) => _app(AldeaJuego(aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
      await foto(t, 'primavera$n');
      await toca(t, 'opcion1');
      expect(a.ciclo, 2);
      expect(find.text('Seis años después'), findsOneWidget);
      await foto(t, 'anos$n');
      await toca(t, 'empieza_invierno');
      expect(clave('mapa'), findsOneWidget);
      if (clave('pausa').evaluate().isNotEmpty) await toca(t, 'pausa');
      await foto(t, 'invierno$n');
      a.asuntos.clear();

      // Otra primavera: ahora, desde el panel.
      a.inicios.last = a.dia - finInvierno - 1;
      await manda(t, 'panel_aldea');
      await foto(t, 'panel$n');
      await t.ensureVisible(clave('retirate'));
      await t.pumpAndSettle();
      await t.tap(clave('retirate'));
      for (var k = 0; k < 12; k++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      // Primero, la película de todo lo vivido.
      expect(find.byType(AldeaCine), findsOneWidget);
      await t.tap(clave('cine_salta'));
      await t.pumpAndSettle();
      await foto(t, 'cartel$n');
      await toca(t, 'cine_sigue');
      expect(find.text('Dejas la silla'), findsOneWidget);
      await t.scrollUntilVisible(clave('legado0'), 200);
      await t.pumpAndSettle();
      await foto(t, 'final$n');
      expect(t.takeException(), isNull);
    });
  }
}
