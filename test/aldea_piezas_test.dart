/// Todo lo que el juego puede pintar tiene su imagen en `assets/valle`: cada edificio, nivel, obra, muro, sitio, ficha y animal, con nieve y sin ella.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_casas.dart';
import 'package:sobremesa/aldea_lugares.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_minions.dart';
import 'package:sobremesa/aldea_pincel.dart';
import 'package:sobremesa/aldea_reglas.dart';

import 'ayuda_aldea.dart';

const _sitios = ['piso', 'casa', 'coche', 'garaje', 'caravana', 'granero', 'silo', 'casita', 'tractor', 'pozo', 'gallinas', 'hospital', 'farmacia', 'tiendita', 'ambulancia', 'contenedor', 'tiendas', 'biblioteca', 'quiosco', 'autobus', 'estatua', 'barracon', 'torreta', 'camion', 'iglu', 'focas', 'cueva', 'varada', 'secadero', 'faro', 'plaza_democracia', 'plaza_dictadura', 'plaza_comunismo', 'arcos', 'casa0', 'casa1', 'casa2', 'almacen'];

/// Aquí no cuaja la nieve: arde, es de hielo o la pisan sin parar.
const _sinNieve = {'hoguera1_n', 'l_iglu_n', 'l_focas_n', 'l_secadero_n', 'l_plaza_comunismo_n'};
Set<String> get _faltan => Estampa.faltan.difference(_sinNieve);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await Texturas.carga();
    Estampa.faltan.clear();
  });
  void pinta(void Function(Canvas c) f) {
    final g = PictureRecorder();
    f(Canvas(g));
    g.endRecording().dispose();
  }

  test('no falta ninguna pieza', () {
    const o = Offset.zero;
    pinta((c) {
      for (final nevado in [false, true]) {
        for (final e in Edificio.values) {
          for (var n = 1; n <= 1 + e.crece.length; n++) {
            for (var k = 0; k < parcelas.length; k++) {
              c.cosa(casa(e, n, k), o, nevada: nevado);
            }
          }
        }
        for (var k = 0; k <= 10; k++) {
          puerta(c, o, 0, k / 10, nevado);
          for (var n = 1; n <= 3; n++) {
            trozoDeMuro(c, const Offset(17, 20), const Offset(17, 21), n, k / 10, k, nevado);
          }
        }
        for (final s in _sitios) {
          ponLugar(c, s, o, nevado);
        }
        // Lo que se levanta, a medio hacer.
        for (final n in ['solar', 'palada0', 'palada1', 'andamio']) {
          c.cosa(n, o);
        }
        for (final e in Edificio.values) {
          for (var k = 0; k < parcelas.length && e != Edificio.hoguera; k++) {
            c
              ..cosa('${casa(e, 1, k)}_a', o)
              ..cosa('${casa(e, 1, k)}_b', o);
          }
        }
      }
      for (final m in Maquina.values) {
        for (var k = 0; k <= 10; k++) {
          maquina(c, m, o, k * .6, k / 10);
        }
      }
      for (var g = 0; g < Plaga.values.length; g++) {
        for (final (k, x) in Muerto.values.indexed) {
          criatura(c, o, x, g, k, anda: 1.2);
        }
      }
      for (final e in Especie.values) {
        for (var k = 0; k < 6; k++) {
          bicho(c, o, e, k, anda: k * .5);
        }
      }
      final a = Aldea(semilla: 4, fundada: true);
      for (final (k, p) in a.gente.indexed) {
        for (final x in Oficio.values) {
          p.oficio = x;
          minion(c, o, Pinta.de(p), pose: Pose.values[k % 4], util: x, arma: Arma.values[k % Arma.values.length], lleva: const ['madera', 'tabla', 'pescado', 'piedra', 'hierro', 'medicina', 'comida'][k % 7]);
        }
        durmiente(c, o, Pinta.de(p), saco: k.isEven);
      }
    });
    expect(_faltan, isEmpty);
  });

  test('cada cual tiene su cama dibujada, y ninguna se pisa con otra', () {
    for (final (e, n, son) in [(Edificio.tienda, 1, 4), (Edificio.cabana, 1, 6), (Edificio.cabana, 2, 8), (Edificio.cabana, 3, 12), (Edificio.enfermeria, 1, 4), (Edificio.enfermeria, 2, 5), (Edificio.enfermeria, 3, 6), (Edificio.calabozo, 1, 3)]) {
      for (var k = 0; k < parcelas.length; k++) {
        final l = [for (final (o, _) in Estampa.camasDe(casa(e, n, k))) o];
        final (a, b) = planta(e, n);
        expect(l, hasLength(son), reason: '$e $n $k');
        for (final (i, o) in l.indexed) {
          expect(o.dx.abs() < a && o.dy.abs() < b, isTrue, reason: '$e $n $k cama $i');
          for (final q in l.skip(i + 1)) {
            expect((o - q).distance, greaterThan(.25), reason: '$e $n $k cama $i');
          }
        }
      }
    }
  });

  test('ni en el mapa de verdad: otoño, nieve, noche y de lejos', () {
    const s = Size(390, 844);
    for (final (semilla, dia, hora) in [(3, 1, 9), (5, 4, 22), (7, 16, 12), (11, 26, 23)]) {
      final a = Aldea(semilla: semilla, invierno: Invierno.suave);
      hasta(a, dia);
      while (a.hora < hora && a.final_ == null) {
        a.asuntos.isEmpty ? a.tic() : a.responde(0);
      }
      final m = Mundo(a, semilla);
      for (final e in [m.delValle(s), m.justa(s)]) {
        m.escala = e;
        for (var k = 0; k < 6; k++) {
          pinta((c) => MapaPintor(m).paint(c, s));
        }
      }
      m.dispose();
    }
    expect(_faltan, isEmpty);
  });

  test('las imágenes y su lista van a la par, y pesan poco', () {
    final l = (jsonDecode(File('assets/valle/piezas.json').readAsStringSync()) as Map<String, dynamic>).keys, hay = {for (final f in Directory('assets/valle').listSync()) f.uri.pathSegments.last};
    expect([for (final n in l) if (!hay.contains('$n.webp')) n], isEmpty);
    expect(Directory('assets/valle').listSync().whereType<File>().fold(0, (n, f) => n + f.lengthSync()), lessThan(12 * 1024 * 1024));
  });
}
