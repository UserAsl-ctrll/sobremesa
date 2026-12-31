/// Hace un GIF que se repite, con imágenes de colores planos. Solo guarda lo que cambia de una a otra, así que pesa poco.
library;

import 'dart:math';
import 'dart:typed_data';

/// Va recibiendo imágenes y al final las junta. Cada una se guarda ya reducida a 32 768 colores, para no llenar la memoria.
class Gif {
  Gif(this.ancho, this.alto);
  final int ancho, alto;
  final _cuadros = <(Uint16List, int)>[];

  /// `rgba` tiene cuatro bytes por punto. `centesimas` es lo que se ve.
  void pon(Uint8List rgba, int centesimas) {
    final r = Uint16List(ancho * alto);
    for (var i = 0, j = 0; i < r.length; i++, j += 4) {
      r[i] = rgba[j] >> 3 << 10 | rgba[j + 1] >> 3 << 5 | rgba[j + 2] >> 3;
    }
    _cuadros.add((r, centesimas));
  }

  Uint8List cierra() {
    // Los 255 colores más usados, y el resto al que más se parezca. El último hueco es «igual que antes».
    final veces = Uint32List(32768);
    for (final (l, _) in _cuadros) {
      for (final x in l) {
        veces[x]++;
      }
    }
    final usados = [for (var i = 0; i < 32768; i++) if (veces[i] > 0) i]..sort((a, b) => veces[b].compareTo(veces[a]));
    final paleta = usados.take(255).toList(), cual = Uint8List(32768);
    for (final x in usados) {
      var mejor = 1 << 30;
      for (final (n, y) in paleta.indexed) {
        final r = (x >> 10) - (y >> 10), g = (x >> 5 & 31) - (y >> 5 & 31), b = (x & 31) - (y & 31), d = 2 * r * r + 4 * g * g + 3 * b * b;
        if (d >= mejor) continue;
        mejor = d;
        cual[x] = n;
        if (d == 0) break;
      }
    }
    final o = BytesBuilder(copy: false);
    void dos(int x) => o.add([x & 255, x >> 8]);
    o.add('GIF89a'.codeUnits);
    dos(ancho);
    dos(alto);
    o.add(const [0xF7, 0, 0]);
    for (var n = 0; n < 256; n++) {
      final x = n < paleta.length ? paleta[n] : 0;
      o.add([for (final v in [x >> 10, x >> 5 & 31, x & 31]) v << 3 | v >> 2]);
    }
    o.add([0x21, 0xFF, 11, ...'NETSCAPE2.0'.codeUnits, 3, 1, 0, 0, 0]);
    Uint8List? antes;
    for (final (l, t) in _cuadros) {
      final ya = Uint8List(l.length), sale = Uint8List(l.length);
      var x0 = ancho, y0 = alto, x1 = -1, y1 = -1;
      for (var i = 0; i < l.length; i++) {
        ya[i] = cual[l[i]];
        if (antes != null && antes[i] == ya[i]) {
          sale[i] = 255;
          continue;
        }
        sale[i] = ya[i];
        final x = i % ancho, y = i ~/ ancho;
        x0 = min(x0, x);
        x1 = max(x1, x);
        y0 = min(y0, y);
        y1 = max(y1, y);
      }
      if (x1 < 0) x0 = y0 = x1 = y1 = 0;
      final w = x1 - x0 + 1, h = y1 - y0 + 1, trozo = Uint8List(w * h);
      for (var y = 0; y < h; y++) {
        trozo.setRange(y * w, (y + 1) * w, sale, (y0 + y) * ancho + x0);
      }
      o.add(const [0x21, 0xF9, 4, 5]);
      dos(t);
      o.add(const [255, 0, 0x2C]);
      [x0, y0, w, h].forEach(dos);
      o.addByte(0);
      _aprieta(trozo, o);
      antes = ya;
    }
    o.addByte(0x3B);
    return o.takeBytes();
  }

  /// LZW, como lo pide el formato, en trozos de 255 bytes.
  static void _aprieta(Uint8List l, BytesBuilder o) {
    const limpia = 256, fin = 257;
    o.addByte(8);
    final trozo = <int>[];
    var bits = 0, cuantos = 0, ancho = 9, libre = 258;
    void byte(int x) {
      trozo.add(x);
      if (trozo.length < 255) return;
      o.addByte(255);
      o.add(Uint8List.fromList(trozo));
      trozo.clear();
    }

    void saca(int x) {
      bits |= x << cuantos;
      cuantos += ancho;
      while (cuantos >= 8) {
        byte(bits & 255);
        bits >>= 8;
        cuantos -= 8;
      }
    }

    final tabla = <int, int>{};
    saca(limpia);
    var va = l[0];
    for (var i = 1; i < l.length; i++) {
      final k = va << 8 | l[i], y = tabla[k];
      if (y != null) {
        va = y;
        continue;
      }
      saca(va);
      if (libre < 4096) {
        if (libre == 1 << ancho) ancho++;
        tabla[k] = libre++;
      } else {
        saca(limpia);
        tabla.clear();
        libre = 258;
        ancho = 9;
      }
      va = l[i];
    }
    saca(va);
    // Quien lo lee va un paso por detrás: si con ese código se llena el ancho, el siguiente ya es más largo.
    if (libre < 4096 && libre == 1 << ancho) ancho++;
    saca(fin);
    if (cuantos > 0) byte(bits & 255);
    if (trozo.isNotEmpty) {
      o.addByte(trozo.length);
      o.add(Uint8List.fromList(trozo));
    }
    o.addByte(0);
  }
}
