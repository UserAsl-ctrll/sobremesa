import 'dart:math';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobremesa/aldea_bosque.dart';
import 'package:sobremesa/aldea_colores.dart' hide nieve;
import 'package:sobremesa/aldea_lugares.dart';
import 'package:sobremesa/aldea_mapa.dart' hide Valle;
import 'package:sobremesa/aldea_minions.dart';
import 'package:sobremesa/aldea_pincel.dart';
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
  testWidgets('gente', (t) async {
    await t.runAsync(() async {
      await Texturas.carga();
      await foto('gente', 1700, 1500, (c) {
        c.scale(100);
        c.drawRect(const Rect.fromLTWH(0, 0, 17, 15), Texturas.de('hierba'));
        final l = [for (final o in Oficio.values) Pinta(pieles[o.index % 4], pelos[o.index % 6], [const Color(0xFF8A6238), const Color(0xFF3E74A8), const Color(0xFFA34B4B), const Color(0xFFC2512F), const Color(0xFFD9A441), const Color(0xFF565C72), const Color(0xFF34477F), const Color(0xFFE9EDF2), const Color(0xFF7D62A8), const Color(0xFF2F8C86), const Color(0xFF6C8A3A), const Color(0xFFD98CA4), const Color(0xFF8C8470)][o.index % 13], oficio: o), Pinta.tuya(0), Pinta.tuya(1), Pinta(pieles[0], pelos[3], const Color(0xFFE0B04C), gorro: const Color(0xFFD8434E))];
        for (final (i, p) in l.indexed) {
          minion(c, Offset(.9 + i, .9), p, util: p.oficio);
          minion(c, Offset(.9 + i, 2.1), p, giro: i * pi / 4, anda: i * .8);
          minion(c, Offset(.9 + i, 3.3), p, giro: i.isEven ? 0 : pi, pose: Pose.golpea, golpe: (i % 4) / 3, util: p.oficio);
          durmiente(c, Offset(.9 + i, 4.4), p, saco: true, vuelta: i.isOdd);
        }
        for (var i = 0; i < 8; i++) {
          minion(c, Offset(.9 + i, 5.6), Pinta(pieles[i % 4], pelos[i % 6], const Color(0xFF7D869B), corte: i % 4), giro: i * pi / 4);
          minion(c, Offset(8.9 + i, 5.6), l[3], giro: i * pi / 4, lleva: const ['madera', 'tabla', 'pescado', 'piedra', 'hierro', 'medicina', 'comida', ''][i], arma: Arma.values[i % 7]);
        }
        for (var g = 0; g < 3; g++) {
          var x = .9;
          for (final (i, n) in [...Muerto.values].indexed) {
            criatura(c, Offset(x, 7.2 + g * 1.9), n, g, i, giro: const [pi / 2, 0.0, pi, pi / 4, -pi / 2, pi / 2, pi / 2, pi / 2, 0.0][i], anda: i * .9);
            x += n == Muerto.bruto || n == Muerto.hinchado ? 2.0 : n == Muerto.jefe ? 2.2 : 1.35;
          }
        }
        for (final (i, e) in Especie.values.indexed) {
          bicho(c, Offset(1.0 + i * 2.2, 12.8), e, i, anda: null);
          bicho(c, Offset(2.0 + i * 2.2, 14.0), e, i + 1, giro: 2.4, anda: 1.2);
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
          ponLugar(c, n, Offset(3.2 + i % 8 * 5.9, 3.1 + i ~/ 8 * 6.2), i >= 32);
          if (i % 2 == 1 && i < 32) ponLugar(c, n, Offset(14.5 + (i ~/ 2) % 6 * 5.9, 28.5 + (i ~/ 2) ~/ 6 * 4), true);
        }
      });
    });
  });
  for (final (nombre, dia, hora, e, o) in [('m_lejos', 2, 11.0, 0.0, const Offset(28, 28)), ('m_aldea', 2, 11.0, 1.0, const Offset(28, 28)), ('m_cerca', 2, 11.0, 40.0, const Offset(27, 25)), ('m_nieve', 16, 11.0, 1.0, const Offset(28, 28)), ('m_nevlejos', 16, 11.0, 0.0, const Offset(28, 28)), ('m_noche', 16, 22.0, 1.0, const Offset(28, 28))]) {
    testWidgets('mapa $nombre', (t) async {
      await t.runAsync(() async {
        await cargaLetras();
        await Texturas.carga();
        final w = Stopwatch()..start(), a = Aldea(semilla: 3);
        while (a.dia < dia || a.hora < hora) {
          a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
          if (a.final_ != null) break;
        }
        debugPrint('$nombre simula ${w.elapsedMilliseconds}');
        const s = Size(390, 844);
        final m = Mundo(a, 3)..vista = o..finura = 2;
        m.escala = e == 0 ? m.delValle(s) : e == 1 ? m.justa(s) : e;
        for (var k = 0; k < 40; k++) {
          final g = ui.PictureRecorder();
          MapaPintor(m, quieto: true).paint(Canvas(g), s);
          g.endRecording().dispose();
        }
        debugPrint('$nombre losas ${w.elapsedMilliseconds}');
        await foto(nombre, 780, 1688, (c) {
          c.scale(2);
          MapaPintor(m, quieto: true).paint(Canvas(ui.PictureRecorder()), s);
          final v = Stopwatch()..start();
          MapaPintor(m, quieto: true).paint(c, s);
          debugPrint('$nombre pinta ${v.elapsedMicroseconds / 1000} ms');
        });
        debugPrint('$nombre ${w.elapsedMilliseconds}');
      });
    });
  }
  for (final (nombre, dia, hora, e, k) in [('s_granja', 2, 11.0, 15.0, Sitio.granja), ('s_barrio', 2, 11.0, 15.0, Sitio.barrio), ('s_hospital', 16, 11.0, 15.0, Sitio.hospital), ('s_cuartel', 2, 11.0, 15.0, Sitio.cuartel), ('s_faro', 2, 11.0, 15.0, Sitio.faro), ('s_horda', 20, 11.0, 30.0, null)]) {
    testWidgets('sitio $nombre', (t) async {
      await t.runAsync(() async {
        await cargaLetras();
        await Texturas.carga();
        final a = Aldea(semilla: 5);
        while (a.final_ == null && (k == null ? !(a.dia > 10 && a.zombis.length > 8 && a.zombis.where((z) => z.sitio.a(const Punto(28, 28)) < 18).length > 4) : a.dia < dia || a.hora < hora)) {
          a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
        }
        debugPrint('$nombre dia ${a.dia} hora ${a.hora} zombis ${a.zombis.length} ${a.final_}');
        const s = Size(390, 844);
        final m = Mundo(a, 3)..finura = 2;
        debugPrint('zombis en ${a.zombis.map((z) => '${z.tipo.name} ${z.sitio.x.round()},${z.sitio.y.round()}').join(' ')}');
        final v = m.valle;
        m.vista = k == null ? deP(a.zombis.reduce((p, q) => p.sitio.a(const Punto(28, 28)) < q.sitio.a(const Punto(28, 28)) ? p : q).sitio) : v.sitio(k);
        for (final (n, _) in a.lugares.indexed) {
          a.marcas['visto$n'] = 1;
        }
        m.escala = e;
        for (var j = 0; j < 30; j++) {
          final g = ui.PictureRecorder();
          MapaPintor(m, quieto: true).paint(Canvas(g), s);
          g.endRecording().dispose();
        }
        await foto(nombre, 780, 1688, (c) {
          c.scale(2);
          MapaPintor(m, quieto: true).paint(c, s);
        });
      });
    });
  }
}
