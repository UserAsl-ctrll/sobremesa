/// Un golpe de Pólvora en imágenes, para mandarlo: el tablero, la jugada con todos sus efectos y lo que valió.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'gif.dart';
import 'polvora_escena.dart';
import 'polvora_reglas.dart';
import 'polvora_traje.dart';

const _lado = 384.0, _arriba = 58.0, _abajo = 66.0, _maximo = 10.0;

/// Siete centésimas por imagen: los GIF no saben de quince por segundo.
const _paso = 7;

/// `vuelta` lo enseña desde el otro lado, como lo vio quien juega arriba.
Future<Uint8List> clipDe(Proeza x, {String Function(int)? nombra, bool vuelta = false}) async {
  final ev = <Evento>[], fin = x.antes.juega(x.jugada, ev);
  Arena ve(Arena a) => vuelta ? a.vuelta() : a;
  final a = ve(x.antes), alto = (_lado * a.alto / a.ancho).roundToDouble(), h = (_arriba + alto + _abajo).round();
  final escena = Escena.aMano()..pon(a);
  if (nombra != null) escena.nombra = nombra;
  final pintor = TableroPintor(escena, lugar: a.via >= 0 ? 2 : 0, via: a.via);
  final codec = await ui.instantiateImageCodec((await rootBundle.load('assets/logo/logo.webp')).buffer.asUint8List()), logo = (await codec.getNextFrame()).image;
  codec.dispose();
  final gif = Gif(_lado.round(), h), relato = '${x.relato[0].toUpperCase()}${x.relato.substring(1)}';

  TextPainter texto(String t, double tam, Color k) {
    TextPainter p(double tam) => TextPainter(text: TextSpan(text: t, style: tx(tam, color: k)), textDirection: TextDirection.ltr, maxLines: 1)..layout();
    final r = p(tam);
    return r.width <= _lado - 24 ? r : p(tam * (_lado - 24) / r.width);
  }

  final titulo = texto('Pólvora', 34, oro), linea = texto(x.autor.isEmpty ? relato : '${x.autor}: ${x.relato}', 23, hueso), puntos = texto('${x.puntos} puntos', 23, oro);
  Future<void> foto(int centesimas, bool acabado) async {
    final r = ui.PictureRecorder(), c = Canvas(r);
    c.drawRect(Rect.fromLTWH(0, 0, _lado, h.toDouble()), Paint()..color = noche);
    c.save();
    c.translate(0, _arriba);
    c.clipRect(Rect.fromLTWH(0, -14, _lado, alto + 14));
    pintor.paint(c, Size(_lado, alto));
    c.restore();
    c.drawRect(const Rect.fromLTWH(0, 0, _lado, _arriba - 14), Paint()..color = noche);
    final w = logo.width * 38 / logo.height, izq = (_lado - w - 10 - titulo.width) / 2;
    c.drawImageRect(logo, Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()), Rect.fromLTWH(izq, 5, w, 38), Paint()..filterQuality = FilterQuality.medium);
    titulo.paint(c, Offset(izq + w + 10, 24 - titulo.height / 2));
    if (acabado) {
      linea.paint(c, Offset((_lado - linea.width) / 2, _arriba + alto + 8));
      puntos.paint(c, Offset((_lado - puntos.width) / 2, _arriba + alto + 34));
    }
    final dibujo = r.endRecording(), m = await dibujo.toImage(_lado.round(), h);
    gif.pon((await m.toByteData())!.buffer.asUint8List(), centesimas);
    m.dispose();
    dibujo.dispose();
  }

  await foto(70, false);
  var acaba = false;
  unawaited(escena.representa(vuelta ? fin.sucesosVueltos(ev) : ev, ve(fin), x.antes.turno).whenComplete(() => acaba = true));
  for (var t = 0.0; !acaba && t < _maximo; t += _paso / 100) {
    // En dos pasos: la escena no deja pasar más de media décima de golpe sin perder detalle.
    for (var n = 0; n < 2; n++) {
      escena.avanza(_paso / 200);
      await Future<void>.delayed(Duration.zero);
    }
    await foto(_paso, false);
  }
  await foto(220, true);
  escena.dispose();
  for (final p in [titulo, linea, puntos]) {
    p.dispose();
  }
  logo.dispose();
  return compute(_cierra, gif);
}

Uint8List _cierra(Gif g) => g.cierra();
