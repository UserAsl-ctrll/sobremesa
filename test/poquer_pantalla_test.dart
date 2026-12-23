import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/poquer.dart';
import 'package:sobremesa/poquer_red.dart';
import 'package:sobremesa/poquer_reglas.dart' show Tipo;
import 'package:sobremesa/red.dart';

import 'ayuda.dart';
import 'medidas.dart';

/// La mesa de la maqueta: cinco rivales, tres cartas a la vista, pareja de jotas y te toca.
Vista maqueta() => Vista({
      'yo': 0,
      'jugadores': [
        for (final (i, (n, f, a)) in const [('Tú', 250, 0), ('Eli', 240, 0), ('Jane', 240, 0), ('Gina', 240, 0), ('Steve', 235, 5), ('Rose', 230, 10)].indexed)
          <String, dynamic>{'nombre': n, 'cara': i, 'app': i > 0, 'fichas': f, 'apuesta': a, 'fuera': false, 'juega': true, 'cartas': i == 0 ? [39, 36] : <int>[], 'ensena': false, 'gana': 0, 'mano': ''}
      ],
      'comunes': [0, 13, 26],
      'bote': 0, 'boton': 3, 'turno': 0, 'mano': 1, 'paso': 1, 'plazo': 0, 'debe': 10, 'maxima': 10,
      'ciegas': [5, 10], 'subida': [20, 250], 'puestos': <int>[], 'mayorBote': [-1, 0], 'farol': <int>[], 'brillan': <int>[],
      'fin': false, 'acabada': false, 'listo': false, 'ultimo': null,
    });

Widget app(Widget w) => MaterialApp(key: UniqueKey(), debugShowCheckedModeBanner: false, theme: ThemeData(brightness: Brightness.dark), home: w);
Future<void> espera(WidgetTester t, [int ms = 900]) async {
  for (var i = 0; i < ms ~/ 60; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUpAll(cargaLetras);
  setUp(() => SharedPreferences.setMockInitialValues({'poquer_nombre:a_medias': 'Fer'}));

  for (final (tam, letra) in tamanos) {
    testWidgets('mesa, subir, no ir y gesto en $tam x$letra', (t) async {
      final hecho = <(String, int)>[];
      var gesto = 0;
      await pon(t, (m) => app(Scaffold(body: Tapete(v: maqueta(), juega: (q, n) => hecho.add((q, n)), otraMano: () {}, cambia: (_) {}, alTipo: () {}, alVolver: () {}, alMas: () {}, alGesto: () => gesto++))), tam: tam, letra: letra);
      for (final x in ['Igualar 10', 'Subir', 'No ir', 'Pareja', 'Gina', '235', '250']) {
        expect(find.text(x), findsWidgets, reason: x);
      }
      await toca(t, 'sigue');
      await toca(t, 'sube');
      expect(find.text('Subir a 20'), findsOneWidget);
      await toca(t, 'subir');
      await toca(t, 'todo');
      expect(find.text('Todo 250'), findsOneWidget);
      await toca(t, 'medio');
      await toca(t, 'subir');
      await toca(t, 'cierra_subir');
      expect(clave('barra'), findsNothing);
      await toca(t, 'novoy');
      await t.drag(clave('mano'), const Offset(0, -120));
      await t.pumpAndSettle();
      await toca(t, 'yo');
      expect(hecho.map((x) => x.$1), ['sigue', 'sube', 'sube', 'fuera', 'fuera']);
      expect([hecho[1].$2, hecho[2].$2, gesto], [20, 25, 1]);
    });
    testWidgets('del menú a una partida entera contra la app, en $tam x$letra', (t) async {
      final m = await pon(t, (m) => app(PoquerPantalla(memoria: m, azar: Random(7))), tam: tam, letra: letra);
      await toca(t, 'cara');
      await toca(t, 'cara4');
      await toca(t, 'listo');
      await toca(t, 'elige_tipo');
      await toca(t, 'como_va');
      await toca(t, 'entendido');
      await toca(t, 'tipo_texas');
      await toca(t, 'normas');
      await toca(t, 'rivales2');
      await toca(t, 'listo');
      await t.ensureVisible(clave('solo'));
      await t.tap(clave('solo'));
      await espera(t);
      expect(m.aMedias('poquer'), isNotNull);
      await t.tap(clave('yo'));
      await espera(t);
      await t.tap(clave('gesto0'));
      await espera(t, 3000);
      var manos = 0;
      for (var n = 0; n < 900 && clave('revancha').evaluate().isEmpty; n++) {
        await t.pump(const Duration(milliseconds: 300));
        if (clave('siguiente').evaluate().isNotEmpty) {
          manos++;
          await t.tap(clave('siguiente'));
        } else if (find.textContaining(RegExp(r'^(Igualar \d|Pasar|Todo)')).evaluate().isNotEmpty) {
          if (n.isEven && t.widget<AnimatedOpacity>(find.descendant(of: clave('sube'), matching: find.byType(AnimatedOpacity))).opacity == 1) {
            await t.tap(clave('sube'));
            await espera(t, 400);
            if (clave('todo').evaluate().isNotEmpty) {
              await t.tap(clave('todo'));
              await t.pump();
              await t.tap(clave('subir'));
            }
          } else {
            await t.tap(clave('sigue'));
          }
        }
      }
      expect(clave('revancha'), findsOneWidget);
      await comprueba(t, 'final');
      expect(manos, greaterThanOrEqualTo(0));
      expect([m.numero('poquer_jugadas', 0), m.aMedias('poquer')], [1, null]);
      await t.ensureVisible(clave('revancha'));
      await t.tap(clave('revancha'));
      await espera(t);
      expect(clave('mano'), findsOneWidget);
      await t.tap(clave('volver'));
      await espera(t);
      expect(clave('seguir'), findsOneWidget);
      await t.ensureVisible(clave('seguir'));
      await t.tap(clave('seguir'));
      await espera(t);
      expect(clave('mano'), findsOneWidget);
      await t.tap(clave('volver'));
      await espera(t);
    });
    testWidgets('los otros tipos se juegan desde la pantalla en $tam x$letra', (t) async {
      for (final tipo in Tipo.values.skip(1)) {
        final m = await pon(t, (m) => app(PoquerPantalla(memoria: m, azar: Random(3))), tam: tam, letra: letra);
        await toca(t, 'elige_tipo');
        await toca(t, 'tipo_${tipo.name}');
        await t.ensureVisible(clave('solo'));
        await t.tap(clave('solo'));
        await espera(t);
        expect(jsonDecode(m.aMedias('poquer')!)['tipo'], tipo.name);
        var cambios = 0, manos = 0;
        for (var n = 0; n < 260 && manos < 3 && clave('revancha').evaluate().isEmpty; n++) {
          await t.pump(const Duration(milliseconds: 300));
          if (clave('siguiente').evaluate().isNotEmpty) {
            manos++;
            await t.tap(clave('siguiente'));
          } else if (clave('cambia').evaluate().isNotEmpty) {
            await espera(t, 600);
            cambios++;
            await t.tap(clave('carta0'));
            await espera(t, 300);
            await t.tapAt(t.getTopLeft(clave('carta1')) + const Offset(8, 30));
            await espera(t, 300);
            expect(find.text(tipo == Tipo.cinco ? 'Cambiar 2' : 'Tirar'), findsOneWidget);
            await t.tap(clave('cambia'));
          } else if (find.textContaining(RegExp(r'^(Igualar \d|Pasar|Todo)')).evaluate().isNotEmpty) {
            await t.tap(clave('sigue'));
          }
        }
        if (tipo.tras != null) expect(cambios, greaterThan(0), reason: tipo.nombre);
        await t.tap(clave('volver'));
        await espera(t);
      }
    });
    testWidgets('sala, sin red y código en $tam x$letra', (t) async {
      final a = Anfitrion(const Yo('identificador', 'Fer', 0))..ponApp();
      await pon(t, (m) => app(Partida(silla: a, memoria: m, codigo: 'BKTR')), tam: tam, letra: letra);
      expect(find.text('B K T R'), findsOneWidget);
      await comprueba(t, 'sala');
      await toca(t, 'elige_tipo');
      await toca(t, 'tipo_omaha');
      expect(a.tipo, Tipo.omaha);
      await toca(t, 'sitio3');
      expect(a.sala.length, 3);
      await toca(t, 'sitio1');
      expect(a.sala.length, 2);
      InternetAddress? va;
      await pon(t, (m) => app(Builder(builder: (c) => TextButton(onPressed: () async => va = await Navigator.push<InternetAddress>(c, MaterialPageRoute(builder: (_) => Buscar(con: () async => [Hallada(InternetAddress('192.168.1.9'), 'Leo', 2, 3, false)], mias: () async => [InternetAddress('192.168.1.7')]))), child: const Text('busca')))), tam: tam, letra: letra);
      await t.tap(find.text('busca'));
      await t.pumpAndSettle();
      expect(find.text('La mesa de Leo'), findsOneWidget);
      await t.enterText(clave('escribe'), 'AAAA');
      await t.pumpAndSettle();
      expect(find.textContaining('no existe'), findsOneWidget);
      await t.enterText(clave('escribe'), codigoDe(InternetAddress('192.168.3.44')));
      await t.pumpAndSettle();
      expect(va?.address, '192.168.3.44');
    });
  }
}
