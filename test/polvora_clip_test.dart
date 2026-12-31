import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/gif.dart';
import 'package:sobremesa/polvora_clip.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';

/// Los colores con los que se queda el GIF: cinco bits de cada uno.
int _corto(int v) => v >> 3 << 3 | v >> 3 >> 2;

void main() {
  setUpAll(cargaLetras);


  testWidgets('un GIF se lee igual que se guardó, también con mucho ruido', (t) async {
    await t.runAsync(() async {
      const w = 97, h = 61;
      final g = Gif(w, h), l = <Uint8List>[];
      for (var n = 0; n < 4; n++) {
        final m = Uint8List(w * h * 4);
        for (var i = 0; i < w * h; i++) {
          // La última imagen es igual que la anterior: no tiene nada que guardar.
          final v = (i * i * (min3(n) + 3) + i ~/ 7) % 200;
          m.setAll(i * 4, [v, 255 - v, v ~/ 2, 255]);
        }
        l.add(m);
        g.pon(m, 5);
      }
      final c = await ui.instantiateImageCodec(g.cierra());
      expect(c.frameCount, 4);
      for (final m in l) {
        final q = (await (await c.getNextFrame()).image.toByteData())!.buffer.asUint8List();
        expect(q, [for (var i = 0; i < m.length; i++) i % 4 == 3 ? 255 : _corto(m[i])]);
      }
    });
  });

  for (final (nombre, filas, jugada, arma) in [
    ('rey', const ['....r...', '........', '........', '........', '....T...', '........', 'PPP.....', '....R...'], (36, 4), null),
    for (final x in [Arma.pistola, Arma.escopeta, Arma.rifle, Arma.bumeran, Arma.metralleta]) (x.name, const ['.......r', '........', '...ta...', '........', '........', '........', 'PPP.....', '....R...'], (0, 0), x),
  ]) {
    testWidgets('el golpe de $nombre se guarda para mandarlo', (t) async {
      await t.runAsync(() async {
        final a = Arena.dibujada(filas, partes: Parte.grande(99))..hechas = 9;
        var m = jugada;
        if (arma != null) {
          final (de, hasta) = switch (arma) { Arma.escopeta => (26, 19), Arma.bumeran => (36, 19), Arma.metralleta => (35, 19), _ => (43, 19) };
          a.tab[de] = conArma(codigo(0, Ficha.dama), arma);
          m = (de, hasta);
        }
        expect(a.jugadas, contains(m));
        final r = Stopwatch()..start(), g = await clipDe(Proeza(a, m, 30, 'Berta'));
        expect(String.fromCharCodes(g.take(6)), 'GIF89a');
        final c = await ui.instantiateImageCodec(g);
        expect(c.frameCount, greaterThan(15));
        expect(g.length, lessThan(4 << 20));
        if (Platform.environment['FOTOS'] case final d?) {
          File('$d/golpe_$nombre.gif').writeAsBytesSync(g);
          // ignore: avoid_print
          print('$nombre: ${c.frameCount} imágenes, ${g.length ~/ 1024} KB, ${r.elapsedMilliseconds} ms');
        }
      });
    });
  }
}

int min3(int n) => n == 3 ? 2 : n;
