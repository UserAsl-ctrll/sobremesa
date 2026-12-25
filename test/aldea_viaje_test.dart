/// La pantalla de tus viajes: salir desde Mundo, el camino, las ruinas, las otras aldeas y la vuelta.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'aldea_salida_test.dart' show llega, sale;
import 'ayuda.dart';
import 'ayuda_aldea.dart';
import 'medidas.dart';

/// Con `FOTOS=carpeta` guarda además una imagen de cada paso.
final _dir = Platform.environment['FOTOS'];
Future<void> foto(WidgetTester t, String n) async {
  if (_dir == null) return;
  await t.runAsync(() async {
    final i = await (t.renderObject(find.byKey(const ValueKey('foto'))) as RenderRepaintBoundary).toImage(pixelRatio: 2);
    File('$_dir/$n.png').writeAsBytesSync((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  });
}

/// Aquí el reloj no para nunca, así que no se espera a que todo esté quieto.
Future<void> pulsa(WidgetTester t, String k) async {
  await t.ensureVisible(clave(k));
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(clave(k));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> pasa(WidgetTester t, double seg, [bool Function()? hasta]) async {
  for (var k = 0; k < seg * 10 && !(hasta?.call() ?? false); k++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> abre(WidgetTester t, Aldea a, Size s, double letra) async {
  final m = await pon(t, (m) => const SizedBox(), tam: s, letra: letra);
  await t.pumpWidget(RepaintBoundary(key: const ValueKey('foto'), child: MaterialApp(debugShowCheckedModeBanner: false, home: AldeaJuego(aldea: a, semilla: a.semilla, memoria: m))));
  await t.pump(const Duration(milliseconds: 100));
}

SitioPintor pintor(WidgetTester t) => t.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<SitioPintor>().single;

/// Toca un punto del sitio, esté donde esté la cámara.
Future<void> tocaSitio(WidgetTester t, Punto p) async {
  final e = pintor(t).m, s = t.getSize(clave('sitio'));
  e
    ..suelta = true
    ..vista = deP(p);
  await t.pump(const Duration(milliseconds: 50));
  final o = (deP(p) - e.vista) * e.escala + s.center(Offset.zero);
  await t.tapAt(o);
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({'aldea_guia': 1, 'aldea_saludo': 9, 'aldea_consejos': 4095}));

  for (final (n, (s, letra)) in tamanos.indexed) {
    testWidgets('sales en persona, rebuscas y vuelves ($n)', (t) async {
      final a = Aldea(semilla: 7, gobierno: Gobierno.democracia, fundada: true, invierno: Invierno.suave);
      hasta(a, 5);
      // Con un ataque no se sale: se espera a la mañana.
      while (a.ataque || a.hora < 8) {
        a.asuntos.clear();
        a.tic();
      }
      a.asuntos.clear();
      a.expediciones.clear();
      a
        ..comida = 300
        ..madera = 200;
      await abre(t, a, s, letra);
      await manda(t, 'panel_mundo');
      await pulsa(t, 'lugar1');
      await pulsa(t, 'voy');
      final va = a.disponibles.take(2).toList();
      for (final p in va) {
        await pulsa(t, 'va${p.id}');
      }
      final queda = a.suplentes(va)[1];
      await pulsa(t, 'manda${queda.id}');
      await comprueba(t, 'v_panel');
      await foto(t, 'v_panel$n');
      await pulsa(t, 'sale');
      expect(a.fuera, isTrue);
      expect(a.alMando, queda);
      await pasa(t, 2);
      expect(clave('en_camino'), findsOneWidget);
      expect(t.takeException(), isNull);
      await comprueba(t, 'v_camino');
      await foto(t, 'v_camino$n');
      for (var k = 0; k < 40 && a.visita == null; k++) {
        await pasa(t, 1, () => a.asuntos.isNotEmpty || a.visita != null);
        if (a.asuntos.isNotEmpty) {
          await comprueba(t, 'v_fogata');
 await foto(t, 'v_fogata$n');
          await pulsa(t, 'opcion0');
        }
      }
      expect(a.visita, isNotNull);
      await t.pump(const Duration(milliseconds: 300));
      expect(clave('sitio'), findsOneWidget);
      final v = a.visita!..zombis.clear();
      // Andas, mandas a alguien y te pones a buscar.
      await tocaSitio(t, const Punto(15.5, 16.5));
      expect(v.destino, isNotNull);
      await tocaSitio(t, v.rincones[3].sitio);
      expect(clave('barra_rincon'), findsOneWidget);
      await comprueba(t, 'v_rincon');
      await foto(t, 'v_rincon$n');
      await pulsa(t, 'cuidado');
      await tocaSitio(t, v.rincones[4].sitio);
      await pulsa(t, 'manda_rincon');
      expect(v.tareas.length, 1);
      await pasa(t, 5, () => a.asuntos.isNotEmpty);
      if (a.asuntos.isEmpty) {
        pintor(t).m.suelta = false;
        await pasa(t, .5);
        await comprueba(t, 'v_busca');
        await foto(t, 'v_busca$n');
        expect(clave('juntaos'), findsOneWidget);
      }
      for (var k = 0; k < 60 && !v.rincones[3].hecho && a.visita != null; k++) {
        await pasa(t, 1, () => a.asuntos.isNotEmpty);
        if (a.asuntos.isNotEmpty) {
          await comprueba(t, 'v_caso');
          await foto(t, 'v_caso$n');
          await pulsa(t, 'opcion0');
        }
        v.zombis.clear();
      }
      expect(v.rincones[3].hecho, isTrue);
      expect(t.takeException(), isNull);
      while (a.asuntos.isNotEmpty) {
        await pulsa(t, 'opcion0');
      }
      await pulsa(t, 'sitio_sale');
      expect(a.visita, isNull);
      expect(clave('en_camino'), findsOneWidget);
      for (var k = 0; k < 60 && a.fuera; k++) {
        await pasa(t, 1, () => a.asuntos.isNotEmpty);
        if (a.asuntos.isNotEmpty && a.fuera) await pulsa(t, 'opcion0');
      }
      await pasa(t, 1, () => a.asuntos.isNotEmpty);
      expect(a.asuntos.first.tipo, 'vuelta');
      await t.pump(const Duration(milliseconds: 300));
      await comprueba(t, 'v_vuelta');
      await foto(t, 'v_vuelta$n');
      await pulsa(t, 'opcion0');
      expect(clave('mapa'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('en otra aldea se pasea, se habla y se cambia ($n)', (t) async {
      final a = sale(aldea: 0, trato: 45);
      llega(a);
      final v = a.visita!..escena = true, o = a.anfitriona!;
      a.tuya!.carga[o.compra] = 12;
      await abre(t, a, s, letra);
      await foto(t, 'w_aldea$n');
      // Que nadie tape el rincón que se va a tocar.
      for (final p in [...o.paisanos, ...v.paseantes, ...a.tuya!.gente]) {
        if (p.sitio.a(v.rincones[0].sitio) < 5) p.sitio = const Punto(4, 20);
      }
      await tocaSitio(t, v.rincones[0].sitio);
      await pulsa(t, 'mirar');
      await pasa(t, 20, () => v.rincones[0].hecho);
      expect(v.rincones[0].hecho, isTrue);
      // Alguien que pasa dice algo.
      final otra = v.paseantes.first;
      await tocaSitio(t, otra.sitio);
      await foto(t, 'w_voz$n');
      final lider = o.paisanos.first;
      for (final p in [...o.paisanos, ...v.paseantes, ...a.tuya!.gente]) {
        if (p != lider) p.sitio = const Punto(20, 5);
      }
      await tocaSitio(t, lider.sitio);
      expect(v.aQuien == lider.id || clave('lider_hablar').evaluate().isNotEmpty, isTrue, reason: 'o vas, o ya estabas al lado');
      await pasa(t, 25, () => clave('lider_hablar').evaluate().isNotEmpty);
      await t.pump(const Duration(milliseconds: 400));
      await foto(t, 'w_lider$n');
      await pulsa(t, 'lider_hablar');
      await foto(t, 'w_habla$n');
      await pulsa(t, 'responde0');
      await pulsa(t, 'despide');
      await pulsa(t, 'regatea');
      await pulsa(t, 'cambia');
      expect(a.tuya!.carga[o.vende], greaterThan(0));
      await pulsa(t, 'alianza');
      await pulsa(t, 'lider_cierra');
      expect(t.takeException(), isNull);
      a.asuntos.add(Asunto('ajena_mascota', escenasAjenas[3].titulo, escenasAjenas[3].texto(a, o), escenasAjenas[3].opciones, dato: 0));
      await pasa(t, .5);
      await foto(t, 'w_escena$n');
      await pulsa(t, 'opcion2');
      await pulsa(t, 'sitio_sale');
      await foto(t, 'w_despedida$n');
      await pulsa(t, 'opcion0');
      expect(a.visita, isNull);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
