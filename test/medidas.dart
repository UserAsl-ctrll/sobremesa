/// Mide una pantalla como la ve el dedo y el ojo: tamaño de letra, de lo que se toca y lo que hay entre medias.
library;

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lo mínimo que se admite, en puntos lógicos.
const letraMinima = 13.0, dedo = 44.0;

/// En un móvil muy pequeño, las mesas se encogen enteras y se admite algo menos.
const letraChica = 11.0, dedoChico = 36.0;

/// Todo lo que está mal en la pantalla que se ve ahora: `(qué, dónde, cuánto)`.
List<(String, String, String)> mide(WidgetTester t) {
  final fallos = <(String, String, String)>[], pantalla = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio, chico = pantalla.width < 360, letra = chico ? letraChica : letraMinima, lado = chico ? dedoChico : dedo;
  void letras(RenderObject o) {
    if (o is RenderOffstage && o.offstage || o is RenderOpacity && o.opacity == 0) return;
    if (o is RenderParagraph && o.hasSize) {
      final m = o.getTransformTo(null), r = MatrixUtils.transformRect(m, Offset.zero & o.size);
      if (r.overlaps(pantalla)) {
        final escala = sqrt(m.storage[0] * m.storage[0] + m.storage[1] * m.storage[1]);
        o.text.visitChildren((s) {
          if (s is TextSpan && (s.text ?? '').trim().isNotEmpty && s.style?.fontFamily != 'MaterialIcons') {
            final l = o.textScaler.scale(s.style?.fontSize ?? 14) * escala;
            if (l < letra - .05) fallos.add(('letra', s.text!.replaceAll('\n', ' '), l.toStringAsFixed(1)));
            if (o.didExceedMaxLines) fallos.add(('cortado', s.text!, ''));
          }
          return true;
        });
      }
    }
    o.visitChildren(letras);
  }

  letras(t.binding.renderViews.first);
  final toques = <(String, Rect)>[];
  void nodos(SemanticsNode n, Matrix4 m, [Rect? lista]) {
    final w = m.multiplied(n.transform ?? Matrix4.identity()), d = n.getSemanticsData();
    final r = MatrixUtils.transformRect(w, n.rect), dentro = d.scrollExtentMax != null ? r : lista;
    // Lo que asoma por el borde de una lista no se mide: se ve entero al deslizar.
    final asoma = lista != null && (r.top <= lista.top + .5 || r.bottom >= lista.bottom - .5);
    if (d.hasAction(ui.SemanticsAction.tap) && !d.flagsCollection.isHidden && !asoma) toques.add(((d.label.isEmpty ? d.tooltip : d.label).replaceAll('\n', ' '), r));
    n.visitChildren((h) {
      nodos(h, w, dentro);
      return true;
    });
  }

  nodos(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!, Matrix4.diagonal3Values(1 / t.view.devicePixelRatio, 1 / t.view.devicePixelRatio, 1));
  for (final (n, r) in toques) {
    if (!r.overlaps(pantalla)) continue;
    final entero = pantalla.top <= r.top && pantalla.bottom - 1 > r.bottom;
    if (entero && (r.width < lado - .5 || r.height < lado - .5)) fallos.add(('dedo', n, '${r.width.round()}×${r.height.round()}'));
  }
  return fallos;
}

/// Falla si algo de la pantalla no se lee, no cabe o no se acierta con el dedo.
Future<void> comprueba(WidgetTester t, String nombre) async {
  final s = t.ensureSemantics();
  await t.pump();
  final mal = mide(t);
  s.dispose();
  expect(mal, isEmpty, reason: nombre);
}

/// Comprueba las medidas de la pantalla. Con `FOTOS=carpeta`, además la guarda.
Future<void> retrata(WidgetTester t, String nombre) async {
  await comprueba(t, nombre);
  final dir = Platform.environment['FOTOS'];
  if (dir == null) return;
  // Los dibujos se leen del disco: se espera a que estén.
  for (final e in find.byType(Image).evaluate().toList()) {
    await t.runAsync(() => precacheImage((e.widget as Image).image, e));
  }
  await t.pump();
  await t.runAsync(() async {
    final i = await (t.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(Offset.zero & t.view.physicalSize, pixelRatio: 2);
    File('$dir/$nombre.png').writeAsBytesSync((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  });
}
