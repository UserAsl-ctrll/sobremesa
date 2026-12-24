/// Los sitios del valle: las ruinas, la granja, el faro, las otras aldeas. Las mismas piezas valen para el mapa y para la visita.
///
/// Todas se pintan en `herramientas/pintor/lugares.py` y llevan el nombre que usa `aldea_visita`, con una `l_` delante.
library;

import 'package:material_ui/material_ui.dart';

import 'aldea_pincel.dart';

/// La pieza de un sitio. Las casas de las otras aldeas son como las vuestras.
String lugar(String que) => switch (que) { 'casa0' => 'tienda1', 'casa1' => 'cabana11', 'casa2' => 'cabana20z', 'almacen' => 'almacen1', 'torreta' => 'torre1', _ => 'l_$que' };

void ponLugar(Canvas c, String que, Offset o, bool nevado, {double esc = 1}) => c.cosa(lugar(que), o, esc: esc, nevada: nevado);
