import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_recortada_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart' show Ficha, Suceso;

import 'ayuda.dart';

/// Un asalto de 5 × 6 con el rey en la casilla 17 y lo que se diga.
Recortada _sala(List<Pieza> l, {int semilla = 1, int asalto = 0, List<Mia> mias = const [], List<Suya> suyas = const []}) => Recortada(semilla)
  ..asalto = asalto
  ..rey = 17
  ..piezas = [...l]
  ..mias = [...mias]
  ..suyas = [...suyas]
  ..cartuchos = 2
  ..empieza();

/// Lejos y sin prisa: solo para que el asalto no se acabe.
Pieza _jefe([int en = 0]) => Pieza(Ficha.rey, en, 9, 9);

/// La semilla con la que toca ese capitán.
int _semillaDe(Capitan x) => [0, 1, 2, 3, 4, 5, 6, 7].firstWhere((s) => Recortada(s).capitanDe(x.index ~/ 2 * 3 + 2) == x);

void main() {
  group('reglas', () {
    test('de cerca pega más, de lejos se abre y lo que sobra sigue', () {
      final torre = _sala([_jefe(), Pieza(Ficha.torre, 12, 3, 9)]);
      expect(torre.tiro(12), {12: 3});
      final lejos = _sala([_jefe(), Pieza(Ficha.torre, 7, 3, 9), Pieza(Ficha.peon, 6, 1, 9), Pieza(Ficha.peon, 8, 1, 9)]);
      expect(lejos.tiro(7), {7: 2, 6: 1, 8: 1});
      final fila = _sala([_jefe(), Pieza(Ficha.peon, 12, 1, 9), Pieza(Ficha.caballo, 7, 2, 9)]);
      expect(fila.tiro(12), {12: 3, 7: 2});
      expect(fila.tiro(6), isEmpty, reason: 'no está en línea');
    });

    test('andar mete un cartucho, y a quien le queda una vida se le remata a cuchillo', () {
      final r = _sala([_jefe(), Pieza(Ficha.peon, 11, 1, 9), Pieza(Ficha.torre, 13, 3, 9)])..cartuchos = 0;
      expect(r.pasos.contains(11), isTrue);
      expect(r.pasos.contains(13), isFalse);
      r.juega(anda(11));
      expect((r.rey, r.cartuchos, r.bajas), (11, 1, 1));
    });

    test('matar a quien tapaba a otro avisa: duele no se equivoca', () {
      // El peón tapa a la torre, que se mueve ya. Quitarlo abre la columna.
      final r = _sala([_jefe(), Pieza(Ficha.torre, 2, 3, 1), Pieza(Ficha.peon, 12, 1, 9)])..mias = [];
      r.piezas[1].vida = 9;
      expect(r.duele(tira(12)), isTrue);
      expect(r.duele(recarga), isFalse);
    });

    test('en cien partidas al azar, lo que dice la prueba es lo que pasa, y se guarda entero', () {
      final z = Random(4);
      var golpes = 0;
      for (var s = 0; s < 100; s++) {
        final r = Recortada(s, s % 6);
        while (r.paso != Paso.muerto && r.paso != Paso.gana && r.turnos < 250) {
          if (r.paso == Paso.presenta) r.empieza();
          if (r.paso == Paso.trato) {
            expect(r.oferta.map((x) => x.$1).toSet().length, 3);
            r.elige(z.nextInt(3));
            continue;
          }
          final l = r.acciones, bien = [for (final x in l) if (!r.duele(x)) x], x = bien.isEmpty || z.nextInt(12) == 0 ? l[z.nextInt(l.length)] : bien[z.nextInt(bien.length)];
          final duele = r.duele(x), antes = r.chalecos, y = r.prueba(x);
          r.juega(x);
          expect(jsonEncode(r.aJson()), jsonEncode(y.aJson()));
          expect(r.paso == Paso.muerto || r.paso == Paso.juega && r.chalecos < antes, duele);
          if (duele) golpes++;
          expect(r.piezas.map((p) => p.en).toSet().length, r.piezas.length);
          expect(r.piezas.any((p) => p.en == r.rey || r.huecos.contains(p.en)), isFalse);
          if (r.paso != Paso.muerto) expect(r.huecos.contains(r.rey), isFalse);
          expect(r.almas.length, lessThanOrEqualTo(r.bolsa));
        }
        expect(r.turnos, lessThan(250), reason: 'el suelo no deja que se eternice');
      }
      expect(golpes, greaterThan(50));
    });

    test('nadie golpea en el primer turno, y dos partidas no empiezan igual', () {
      for (var s = 0; s < 60; s++) {
        final r = Recortada(s, 5)..empieza();
        expect(r.peligro, isEmpty);
      }
      expect({for (var s = 0; s < 20; s++) Recortada(s).piezas.map((p) => p.en).join(',')}.length, greaterThan(15));
    });

    test('cada jefe tuerce su regla', () {
      // El Impaciente: una baja adelanta los relojes.
      var r = _sala([_jefe(), Pieza(Ficha.peon, 12, 1, 9), Pieza(Ficha.torre, 4, 3, 8)], semilla: _semillaDe(Capitan.impaciente), asalto: 2)..juega(tira(12));
      expect(r.piezas.last.reloj, 6);
      // Doña Espejo: tú a la izquierda, su rey a la derecha.
      r = _sala([_jefe(2)], semilla: _semillaDe(Capitan.espejo), asalto: 2)..juega(anda(16));
      expect(r.piezas.single.en, 3);
      // El Enterrador: se hunde donde cae alguien. En 6 × 7, 17 es la última de la tercera fila.
      r = _sala([_jefe(), Pieza(Ficha.peon, 16, 1, 9)], semilla: _semillaDe(Capitan.enterrador), asalto: 5)..juega(tira(16));
      expect(r.huecos, {16});
      // El Fullero: su rey aguanta y se cambia por el que esté más lejos.
      r = _sala([_jefe(16), Pieza(Ficha.torre, 36, 3, 9)], semilla: _semillaDe(Capitan.fullero), asalto: 5)..juega(tira(16));
      expect(r.piezas.first.en, 36);
      // El Blindado: de lejos, nada.
      r = _sala([_jefe(15)], semilla: _semillaDe(Capitan.blindado), asalto: 8);
      expect(r.blancos[15], 0);
      expect(r.juega(tira(15)).any((e) => e.$1 == Suceso.blinda), isTrue);
      // Los Mellizos: con uno no basta.
      r = _sala([Pieza(Ficha.rey, 16, 1, 9), _jefe()], semilla: _semillaDe(Capitan.mellizos), asalto: 8)..juega(tira(16));
      expect(r.paso, Paso.juega);
    });

    test('las parejas hacen lo que dicen', () {
      List<Mia> l(Pareja x) => [x.a, x.b];
      // Ráfaga: la primera baja no gasta turno; la segunda, sí.
      var r = _sala([_jefe(), Pieza(Ficha.peon, 12, 1, 9), Pieza(Ficha.peon, 16, 1, 9)], mias: l(Pareja.rafaga))..juega(tira(12));
      expect(r.piezas.first.reloj, 9);
      r.juega(tira(16));
      expect(r.piezas.first.reloj, 8);
      // Martillazo: contra otro, los dos pierden una, y se ve antes de tirar.
      r = _sala([_jefe(), Pieza(Ficha.torre, 12, 6, 9), Pieza(Ficha.torre, 7, 3, 9)], mias: l(Pareja.martillo));
      expect(r.efecto(12), {12: 5, 7: 1});
      r.juega(tira(12));
      expect((r.quien(12)!.vida, r.quien(7)!.vida), (1, 2));
      // Abanico: también pegado.
      r = _sala([_jefe(), Pieza(Ficha.torre, 12, 3, 9), Pieza(Ficha.torre, 13, 3, 9)], mias: l(Pareja.abanico));
      expect(r.tiro(12), {12: 3, 13: 2});
      // Degollador: a cuchillo se llena el cargador.
      r = _sala([_jefe(), Pieza(Ficha.peon, 12, 1, 9)], mias: l(Pareja.degollador))
        ..cartuchos = 0
        ..juega(anda(12));
      expect(r.cartuchos, 2);
      // Fantasma: el que iba a darte espera.
      r = _sala([_jefe(), Pieza(Ficha.torre, 2, 3, 1)], mias: l(Pareja.fantasma))..almas = [Ficha.torre];
      expect(r.duele(gastaAlma(0, 12)), isFalse);
      // Ojo por ojo: se lleva lo suyo.
      r = _sala([_jefe(), Pieza(Ficha.torre, 2, 3, 1)], mias: l(Pareja.ojo))..juega(recarga);
      expect((r.chalecos, r.quien(2)!.vida), (2, 1));
    });

    test('las suyas también, y contestan a lo que eliges', () {
      List<Suya> l(Liga x) => [x.a, x.b];
      expect(_sala([], suyas: l(Liga.ligera)).relojDe(Ficha.caballo), 1);
      var r = _sala([Pieza(Ficha.rey, 12, 9, 9), Pieza(Ficha.torre, 0, 3, 9)], suyas: l(Liga.enroque))..juega(tira(12));
      expect((r.piezas.first.en, r.piezas.last.en), (0, 12));
      r = _sala([Pieza(Ficha.rey, 12, 6, 9), Pieza(Ficha.alfil, 4, 3, 2)], suyas: l(Liga.misa))..juega(tira(12));
      expect(r.piezas.first.vida, 3);
      r.juega(recarga);
      expect(r.piezas.first.vida, 4);
      // Con Obispado, los alfiles no dejan alma.
      expect((_sala([_jefe(), Pieza(Ficha.alfil, 12, 3, 9)], suyas: [Suya.obispado])..juega(tira(12))).almas, isEmpty);
      for (var s = 0; s < 80; s++) {
        final r = Recortada(s)
          ..mias = [Mia.values[s % Mia.values.length]]
          ..paso = Paso.trato
          ..baraja();
        expect(r.oferta.any((x) => r.parejaCon(x.$1) != null), isTrue);
        expect(r.oferta.where((x) => respuestas[x.$1]!.contains(x.$2)).length, greaterThan(0));
      }
    });


    test('miran tu cargador: vacío se acercan, lleno no se ponen donde caen', () {
      // Una torre con una vida elige sitio tras tu jugada, en el último asalto. Se cuenta cuántas veces se queda donde un tiro la tumba.
      int expuestas(int cartuchos) => [
            for (var s = 0; s < 60; s++)
              Recortada(s)
                ..asalto = 7
                ..rey = 52
                ..piezas = [_jefe(4), Pieza(Ficha.torre, 7, 1, 1)]
                ..cartuchos = cartuchos
                ..empieza()
                ..juega(anda(45))
                ..cartuchos = 2
          ].where((r) => r.blancos.containsKey(r.piezas.last.en)).length;
      expect(expuestas(2), lessThan(6));
    });

    test('el heredero se corona una vez y nada más', () {
      final r = _sala([Pieza(Ficha.rey, 12, 1, 9), Pieza(Ficha.peon, 0, 1, 9), Pieza(Ficha.peon, 4, 1, 9)], suyas: [Suya.heredero])..juega(tira(12));
      expect(r.paso, Paso.juega);
      r.piezas.firstWhere((p) => p.f == Ficha.rey)
        ..en = 12
        ..vida = 1;
      r.juega(tira(12));
      expect(r.paso, Paso.trato);
    });

    test('el alma te mueve como quien cayó y recarga del todo', () {
      final r = _sala([_jefe(), Pieza(Ficha.caballo, 12, 2, 9)])..juega(tira(12));
      expect(r.almas, [Ficha.caballo]);
      expect(r.cartuchos, 1);
      r.juega(gastaAlma(0, r.vuelos(0).first));
      expect((r.almas.length, r.cartuchos), (0, 2));
    });
  });

  group('pantalla', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      PolvoraJuego.quieto = true;
    });
    Future<void> abre(WidgetTester t, Recortada r) async {
      SharedPreferences.setMockInitialValues({'polvora_recortada:a_medias': jsonEncode({'r': r.aJson(), 'atras': <String>[]})});
      await pon(t, (m) => MaterialApp(home: RecortadaPantalla(memoria: m)));
    }

    testWidgets('un tiro peligroso pide dos toques, y se puede volver atrás', (t) async {
      final r = _sala([_jefe(), Pieza(Ficha.torre, 2, 9, 1), Pieza(Ficha.peon, 12, 1, 9)]);
      await abre(t, r);
      await toca(t, 'c12');
      expect(find.textContaining('Así te dan'), findsOneWidget);
      await toca(t, 'c12');
      expect(find.textContaining('Así te dan'), findsNothing);
      final e = find.text('Atrás 3');
      expect(e, findsOneWidget);
      await t.tap(e);
      await t.pumpAndSettle();
      expect(find.text('Atrás 2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget, reason: 'los chalecos vuelven');
    });

    testWidgets('caer no es el final si queda una vuelta atrás, y otra partida empieza de cero', (t) async {
      final r = _sala([_jefe(), Pieza(Ficha.torre, 2, 9, 1)])..chalecos = 0;
      await abre(t, r);
      await toca(t, 'recarga');
      await toca(t, 'recarga');
      expect(find.text('Hasta aquí'), findsOneWidget);
      await toca(t, 'deshacer');
      expect(find.text('Hasta aquí'), findsNothing);
      await toca(t, 'recarga');
      await toca(t, 'recarga');
      await toca(t, 'otra');
      expect(find.text('La recortada'), findsOneWidget);
    });

    testWidgets('al ganar un asalto se elige entre tres tratos, y otra vez si no gustan', (t) async {
      await abre(t, _sala([Pieza(Ficha.rey, 12, 1, 9)]));
      await toca(t, 'c12');
      expect(find.text('Elige un trato'), findsOneWidget);
      await toca(t, 'baraja');
      expect(clave('baraja'), findsNothing);
      await toca(t, 'trato2');
      await toca(t, 'coge');
      expect(find.text('Asalto 2 de 9'), findsOneWidget);
      expect(clave('recarga'), findsOneWidget);
    });
  });
}
