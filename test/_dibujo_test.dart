import 'dart:math';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobremesa/aldea_bosque.dart';
import 'package:sobremesa/aldea_casas.dart';
import 'package:sobremesa/aldea_colores.dart' hide nieve;
import 'package:sobremesa/aldea_lugares.dart';
import 'package:sobremesa/aldea_mapa.dart' hide Valle;
import 'package:sobremesa/aldea_minions.dart';
import 'package:sobremesa/aldea_pincel.dart';
import 'package:sobremesa/aldea_trastos.dart';
import 'package:sobremesa/aldea_reglas.dart';
import 'package:sobremesa/aldea_suelo.dart';

import 'ayuda.dart';

const T = '/tmp/claude-0/s/219635311933/scratchpad/a/';
Future<void> foto(String n, int w, int h, void Function(Canvas) f) async {
  final g = ui.PictureRecorder();
  f(Canvas(g));
  final i = await g.endRecording().toImage(w, h), d = await i.toByteData(format: ui.ImageByteFormat.png);
  File('$T$n.png').writeAsBytesSync(d!.buffer.asUint8List());
}

void main() {
  test('nada', () {});
  testWidgets('bosque', (t) async {
    await t.runAsync(() async {
      await Texturas.carga();
      await foto('bosque', 1500, 1300, (c) {
        c.scale(48);
        for (final (j, e) in [Tiempo.primavera, Tiempo.otono, Tiempo.primeras, Tiempo.invierno].indexed) {
          c.drawRect(Rect.fromLTWH(0, j * 6.8, 32, 6.8), Texturas.de(const ['hierba', 'hierba', 'hierba', 'nieve'][j]));
          for (var v = 0; v < 9; v++) {
            final o = Offset(1.8 + v * 3.4, 2.0 + j * 6.8);
            c.sombrea(redondo(o, 1.3), 2);
            arbol(v, e).pon(c, o);
          }
          for (var v = 0; v < 7; v++) {
            final o = Offset(1.5 + v * 2.6, 5.2 + j * 6.8);
            c.sombrea(redondo(o, .85), .6);
            piedra(v, e.nevado).pon(c, o);
          }
          for (var v = 0; v < 4; v++) mata(v, e).pon(c, Offset(20.5 + v * 1.6, 5.2 + j * 6.8));
          tocon(e.nevado).pon(c, Offset(27, 5.2 + j * 6.8));
        }
      });
    });
  });
  for (final (n, sem, giro, z, px, e) in [
    ('valle0', 1, 0, valleTodo, 7.0, Tiempo.primavera), ('valle1', 5, 3, valleTodo, 7.0, Tiempo.invierno), //
    ('cerca0', 1, 0, const Rect.fromLTWH(0, 10, 40, 40), 32.0, Tiempo.otono), ('cerca1', 1, 0, const Rect.fromLTWH(-14, -34, 40, 40), 32.0, Tiempo.primeras), ('cerca2', 1, 0, const Rect.fromLTWH(-6, 32, 40, 40), 32.0, Tiempo.invierno), ('cerca3', 1, 0, const Rect.fromLTWH(-2, -4, 22, 22), 60.0, Tiempo.primavera), ('cerca4', 1, 0, const Rect.fromLTWH(4, 36, 22, 22), 60.0, Tiempo.primavera),
  ]) {
    testWidgets('suelo $n', (t) async {
      await t.runAsync(() async {
        await Texturas.carga();
        final v = Valle(Terreno(sem, giro)), r = Stopwatch()..start();
        await foto(n, (z.width * px).round(), (z.height * px).round(), (c) {
          c
            ..scale(px)
            ..translate(-z.left, -z.top);
          v.pinta(c, z, e, nivel: px > 40 ? 2 : px > 10 ? 1 : 0);
        });
        print('$n ${r.elapsedMilliseconds} ms');
      });
    });
  }
  testWidgets('casas', (t) async {
    await t.runAsync(() async {
      await Texturas.carga();
      await foto('casas', 1900, 1500, (c) {
        c.scale(42);
        c.drawRect(const Rect.fromLTWH(0, 0, 46, 24), Texturas.de('hierba'));
        c.drawRect(const Rect.fromLTWH(0, 24, 46, 24), Texturas.de('nieve'));
        final l = [(Edificio.tienda, 1), (Edificio.cabana, 1), (Edificio.cabana, 2), (Edificio.cabana, 3), (Edificio.almacen, 1), (Edificio.almacen, 2), (Edificio.almacen, 3), (Edificio.taller, 1), (Edificio.taller, 2), (Edificio.taller, 3), (Edificio.enfermeria, 1), (Edificio.enfermeria, 2), (Edificio.escuela, 1), (Edificio.escuela, 2), (Edificio.torre, 1), (Edificio.torre, 3), (Edificio.huerto, 1), (Edificio.huerto, 2), (Edificio.huerto, 3), (Edificio.calabozo, 1)];
        for (final (i, (e, n)) in l.indexed) {
          porFuera(e, n, false, i).pon(c, Offset(2.6 + i % 10 * 4.4, 2.6 + i ~/ 10 * 4.4));
          porDentro(e, n, i).pon(c, Offset(2.6 + i % 10 * 4.4, 11.8 + i ~/ 10 * 4.4));
          if (i < 10) porFuera(e, n, true, i + 1).pon(c, Offset(2.6 + i % 10 * 4.4, 26.6));
        }
        for (final (i, a) in [.1, .4, .7, .95].indexed) c.en(Offset(2.6 + i * 4.4, 31), () => obra(c, Edificio.cabana, a, i));
        for (final (i, m) in Maquina.values.indexed) c.en(Offset(20 + i * 3, 31), () => maquina(c, m, 0));
        c.en(const Offset(30, 31), () => puerta(c, 0, false));
        c.en(const Offset(36, 31), () => puerta(c, .9, true));
        for (var n = 1; n < 4; n++) {
          for (var i = 0; i < 9; i++) trozoDeMuro(c, Offset(1.0 + i + (n - 1) * 14, 34), Offset(2.0 + i + (n - 1) * 14, 34), n, i < 5 ? 1 : i < 7 ? .5 : .1, i, n == 2);
        }
      });
    });
  });
  testWidgets('gente', (t) async {
    await t.runAsync(() async {
      await Texturas.carga();
      await foto('gente', 1700, 1500, (c) {
        c.scale(100);
        c.drawRect(const Rect.fromLTWH(0, 0, 17, 15), Texturas.de('hierba'));
        final l = [for (final o in Oficio.values) Pinta(pieles[o.index % 4], pelos[o.index % 6], [const Color(0xFF8A6238), const Color(0xFF3E74A8), const Color(0xFFA34B4B), const Color(0xFFC2512F), const Color(0xFFD9A441), const Color(0xFF565C72), const Color(0xFF34477F), const Color(0xFFE9EDF2), const Color(0xFF7D62A8), const Color(0xFF2F8C86), const Color(0xFF6C8A3A), const Color(0xFFD98CA4), const Color(0xFF8C8470)][o.index % 13], oficio: o, barba: o.index % 3 == 0), Pinta.tuya(0), Pinta.tuya(1), Pinta(pieles[0], pelos[3], const Color(0xFFE0B04C), menor: true, gorro: const Color(0xFFD8434E))];
        for (final (i, p) in l.indexed) {
          minion(c, Offset(.9 + i, .9), p, util: p.oficio);
          minion(c, Offset(.9 + i, 2.1), p, giro: i * pi / 4, anda: i * .8, cara: Cara.values[i % 5]);
          minion(c, Offset(.9 + i, 3.3), p, giro: i.isEven ? 0 : pi, pose: Pose.golpea, golpe: (i % 4) / 3, util: p.oficio);
          durmiente(c, Offset(.9 + i, 4.4), p, saco: true, vuelta: i.isOdd);
        }
        for (var i = 0; i < 8; i++) {
          minion(c, Offset(.9 + i, 5.6), Pinta(pieles[i % 4], pelos[i % 6], const Color(0xFF7D869B), corte: i % 4), giro: i * pi / 4, cara: Cara.values[i % 5]);
          minion(c, Offset(8.9 + i, 5.6), l[3], giro: i * pi / 4, lleva: const ['madera', 'tabla', 'pescado', 'piedra', 'hierro', 'medicina', 'comida', ''][i], arma: Arma.values[i % 7]);
        }
        for (var g = 0; g < 3; g++) {
          var x = .9;
          for (final (i, n) in ['andante', 'corredor', 'andante', 'chillon', 'topo', 'hinchado', 'bruto', 'jefe', 'saqueador'].indexed) {
            criatura(c, Offset(x, 7.2 + g * 1.9), n, g, i, giro: const [pi / 2, 0.0, pi, pi / 4, -pi / 2, pi / 2, pi / 2, pi / 2, 0.0][i], anda: i * .9);
            x += n == 'bruto' || n == 'hinchado' ? 2.0 : n == 'jefe' ? 2.2 : 1.35;
          }
        }
        for (final (i, e) in Especie.values.indexed) {
          animal(c, Offset(1.0 + i * 2.2, 12.8), e, i, anda: null);
          animal(c, Offset(2.0 + i * 2.2, 14.0), e, i + 1, giro: 2.4, anda: 1.2);
        }
      });
    });
  });
  testWidgets('lugares', (t) async {
    await t.runAsync(() async {
      await Texturas.carga();
      await foto('lugares', 1920, 1536, (c) {
        c.scale(40);
        c.drawRect(const Rect.fromLTWH(0, 0, 48, 25.6), Texturas.de('hierba'));
        c.drawRect(const Rect.fromLTWH(0, 25.6, 48, 24), Texturas.de('nieve'));
        for (final (i, n) in ['piso','casa','coche','garaje','caravana','granero','silo','casita','tractor','pozo','gallinas','hospital','farmacia','tiendita','ambulancia','contenedor','tiendas','biblioteca','quiosco','autobus','estatua','barracon','torreta','camion','iglu','focas','cueva','varada','secadero','faro','plaza_democracia','plaza_dictadura','plaza_comunismo','arcos'].indexed) {
          pieza(n, i >= 32).pon(c, Offset(3.2 + i % 8 * 5.9, 3.1 + i ~/ 8 * 6.2));
          if (i % 2 == 1 && i < 32) pieza(n, true).pon(c, Offset(14.5 + (i ~/ 2) % 6 * 5.9, 28.5 + (i ~/ 2) ~/ 6 * 4));
        }
      });
    });
  });
  testWidgets('mapa', (t) async {
    await t.runAsync(() async {
      await cargaLetras();
      await Texturas.carga();
      Aldea hasta(int semilla, int dia, double hora) {
        final a = Aldea(semilla: semilla);
        while (a.dia < dia || a.hora < hora) {
          a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
          if (a.final_ != null) break;
        }
        return a;
      }
      final a = hasta(3, 2, 11), b = hasta(3, 16, 11), n = hasta(3, 16, 22);
      for (final (nombre, x, e, o) in [('m_lejos', a, 0.0, const Offset(28, 28)), ('m_aldea', a, 1.0, const Offset(28, 28)), ('m_cerca', a, 40.0, const Offset(27, 25)), ('m_nieve', b, 1.0, const Offset(28, 28)), ('m_nevlejos', b, 0.0, const Offset(28, 28)), ('m_noche', n, 1.0, const Offset(28, 28))]) {
        const s = Size(390, 844);
        final m = Mundo(x, 3)..vista = o..finura = 2;
        m.escala = e == 0 ? m.delValle(s) : e == 1 ? m.justa(s) : e;
        final w = Stopwatch()..start();
        await foto(nombre, 780, 1688, (c) {
          for (var k = 0; k < 12; k++) {
            final g = ui.PictureRecorder();
            MapaPintor(m, quieto: true).paint(Canvas(g), s);
            g.endRecording().dispose();
          }
          c.scale(2);
          final v = Stopwatch()..start();
          MapaPintor(m, quieto: true).paint(c, s);
          debugPrint('$nombre pinta ${v.elapsedMicroseconds / 1000} ms');
        });
        debugPrint('$nombre ${w.elapsedMilliseconds}');
      }
    });
  });
}
