import 'package:material_ui/material_ui.dart';

import 'croqueta_reglas.dart';
import 'diseno.dart';
import 'memoria.dart';

const _salas = [Color(0xFFF28D87), Color(0xFF86D3E4), Color(0xFF83D6B0), Color(0xFFBBA0D6), crema];
const _letras = ['R', 'A', 'V', 'M', 'B'];
const _reglas = [
  'Coloca a los cuatro sospechosos y la croqueta. En cada fila y en cada columna va uno solo.',
  'Las fichas son pistas y todas son verdad.',
  'Quien esté en la misma sala que la croqueta, se la comió.',
  'Nadie se pone encima de un objeto. «Al lado» es arriba, abajo, izquierda o derecha, aunque haya una pared.',
  'Toca una casilla vacía para tacharla. Fallar o pedir una pista cuesta una estrella.',
];
const _confesiones = [
  ['Resbalé. Con la boca abierta.', 'Era ella o el frutero. Elegí ella.', 'La vi sola. A mí también me dejan para el final.'],
  ['Alguien dijo «quien la quiera que la coja». Yo cojo todo lo que me dicen.', 'La corona da derecho a la última. Está escrito. Lo escribí yo.', 'Estaba comprobando si llevaba piña. No llevaba. Seguí comprobando.'],
  ['Se me quedó pinchada. ¿Qué iba a hacer, devolverla?', 'Aguanto un mes sin agua. Sin croquetas, diez minutos.', 'Quise darle un abrazo. Salió regular para las dos partes.'],
  ['Mi momento perfecto dura cinco minutos. Había que aprovecharlo.', 'Es grasa de la buena. Lo leí en mi propia etiqueta.', 'Tengo un hueso enorme. Necesitaba algo blando dentro.'],
  ['Pan rallado por fuera. Era de la familia. No me juzguéis.', 'Estaba dorada por los dos lados. Me vi en ella.', 'Caí encima. Siempre caigo por el lado de la croqueta.'],
];

class Croqueta extends StatefulWidget {
  const Croqueta(this.planos, this.i, this.memoria, {super.key});
  final List<Plano> planos;
  final int i;
  final Memoria memoria;
  @override
  State<Croqueta> createState() => _CroquetaState();
}

class _CroquetaState extends State<Croqueta> {
  late final Plano plano = widget.planos[widget.i];
  final donde = List<int?>.filled(tam, null);
  final fijas = <int>{}, tachadas = <int>{}, malas = <int>{};
  int? elegida, fichaPista;
  int estrellas = 3;
  String? aviso;
  bool fin = false;

  String nombre(int p) => p == croqueta ? 'La croqueta' : nombres[plano.quienes[p]];
  Widget figura(int p, double l) => dibujo(p == croqueta ? 'croqueta' : caras[plano.quienes[p]], l);

  /// Quien ocupa ya la fila o la columna de una casilla, sin contar a `p`.
  int? estorba(int p, int x) => [for (var q = 0; q < tam; q++) if (q != p && donde[q] != null && (donde[q]! % tam == x % tam || donde[q]! ~/ tam == x ~/ tam)) q].firstOrNull;

  void _pon(int p, int x) {
    if (fin || fijas.contains(p) || plano.cosas.containsKey(x)) return;
    final q = estorba(p, x);
    setState(() {
      _limpia();
      if (q != null) {
        aviso = '${nombre(q)} ya ocupa esa fila o columna';
        return;
      }
      toque('nota$p');
      donde[p] = x;
      elegida = null;
    });
  }

  void _limpia() {
    malas.clear();
    aviso = null;
    fichaPista = null;
  }

  void _toca(int x) {
    if (fin || plano.cosas.containsKey(x)) return;
    if (elegida case final p?) return _pon(p, x);
    final p = donde.indexOf(x);
    if (p >= 0 && fijas.contains(p)) return;
    toque('carta');
    setState(() {
      _limpia();
      if (p >= 0) {
        donde[p] = null;
      } else if (!tachadas.remove(x)) {
        tachadas.add(x);
      }
    });
  }

  void _pide() {
    final paso = plano.razona()!.pasos.where((s) => donde[s.quien] != s.casilla).firstOrNull;
    if (paso == null) return;
    toque('encaja');
    setState(() {
      _limpia();
      // Quien esté mal puesto vuelve a la bandeja: una pista nunca deja un error en el plano.
      for (var q = 0; q < tam; q++) {
        if (donde[q] != plano.sitios[q]) donde[q] = null;
      }
      donde[paso.quien] = paso.casilla;
      fijas.add(paso.quien);
      tachadas.remove(paso.casilla);
      elegida = null;
      fichaPista = paso.ficha < 0 ? null : paso.ficha;
      estrellas = (estrellas - 1).clamp(1, 3);
      aviso = paso.ficha < 0 ? '${nombre(paso.quien)} solo cabe ahí por filas y columnas' : 'La ficha marcada coloca a ${paso.quien == croqueta ? 'la croqueta' : nombre(paso.quien)}';
    });
  }

  void _resuelve() {
    final f = plano.fallos([for (final x in donde) x!]);
    setState(() {
      _limpia();
      elegida = null;
      if (f.isEmpty) {
        fin = true;
        return;
      }
      malas.addAll(f);
      estrellas = (estrellas - 1).clamp(1, 3);
      aviso = f.length == 1 ? 'Hay una ficha que no cuadra' : 'Hay ${f.length} fichas que no cuadran';
    });
    golpe(fin ? 'campana' : 'peligro');
    if (fin) widget.memoria.gana('croqueta', widget.i, estrellas);
  }

  @override
  Widget build(BuildContext context) {
    final ultimo = widget.i + 1 == widget.planos.length, listo = !donde.contains(null) && malas.isEmpty;
    final consejo = switch (widget.i) { 0 => 'Lleva cada figura al plano. Una por fila y una por columna', 1 => 'Quien comparta sala con la croqueta, se la comió', 2 => 'Toca una casilla vacía para tacharla', _ => null };
    return Pantalla(
      titulo: 'Caso ${widget.i + 1}',
      extra: Estrellas(estrellas),
      reglas: _reglas,
      child: LayoutBuilder(builder: (context, k) {
        final l = (k.maxHeight * .47).clamp(200.0, k.maxWidth - 32);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: Column(children: [
            SizedBox.square(dimension: l, child: _mapa(l / tam)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: fin
                    ? _confesion()
                    : Column(children: [
                        _bandeja(),
                        if (aviso ?? consejo case final t?) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t, textAlign: TextAlign.center, style: letra(15, color: malas.isNotEmpty ? const Color(0xFFFF9A94) : amarillo, peso: FontWeight.w600))),
                        for (final (i, f) in plano.fichas.indexed) _ficha(i, f),
                      ]),
              ),
            ),
            if (fin)
              Boton(ultimo ? 'Volver a los casos' : 'Siguiente caso', key: const ValueKey('siguiente'), color: amarillo, () => ultimo ? Navigator.pop(context) : Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => Croqueta(widget.planos, widget.i + 1, widget.memoria))))
            else
              Row(children: [
                Expanded(child: Boton('Pista', fijas.length < tam ? _pide : null, key: const ValueKey('pista'))),
                const SizedBox(width: 12),
                Expanded(child: Boton('Resolver', listo ? _resuelve : null, key: const ValueKey('resolver'), color: amarillo)),
              ]),
          ]),
        );
      }),
    );
  }

  Widget _mapa(double c) => Stack(children: [
        for (var x = 0; x < tam * tam; x++)
          Positioned(
            left: (x % tam) * c,
            top: (x ~/ tam) * c,
            width: c,
            height: c,
            child: DragTarget<int>(
              onWillAcceptWithDetails: (_) => !fin && !plano.cosas.containsKey(x),
              onAcceptWithDetails: (d) => _pon(d.data, x),
              builder: (_, encima, _) => _casilla(x, c, encima.isNotEmpty),
            ),
          ),
        Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Paredes(plano.salas)))),
      ]);

  Widget _casilla(int x, double c, bool encima) {
    final p = donde.indexOf(x), cosa = plano.cosas[x], sala = plano.salas[x];
    final apagada = !fin && p < 0 && cosa == null && estorba(-1, x) != null, delito = fin && sala == plano.salas[donde[croqueta]!];
    final fondo = _salas[sala];
    return Semantics(
      button: cosa == null,
      label: 'Fila ${x ~/ tam + 1}, columna ${x % tam + 1}, ${nombreSala[sala]}${cosa != null ? ', ${nombreCosa[cosa.index]}' : p >= 0 ? ', ${nombre(p)}' : tachadas.contains(x) ? ', tachada' : ''}',
      child: GestureDetector(
        key: ValueKey('c$x'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _toca(x),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          color: encima ? amarillo : (fin && !delito ? Color.lerp(fondo, carbon, .6) : (apagada ? Color.lerp(fondo, carbon, .3) : fondo)),
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: const Color(0x2E211F20))))),
            if (plano.salas.indexOf(sala) == x) Positioned(left: 7, top: 5, child: ExcludeSemantics(child: Text(_letras[sala], textScaler: TextScaler.noScaling, style: letra(12, color: tinta, peso: FontWeight.w800)))),
            if (cosa != null) dibujo(cosa.name, c * .6),
            if (p >= 0)
              Rebote(
                key: ValueKey('puesta$p$x'),
                child: Container(
                  width: c * .84,
                  height: c * .84,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: tinta, borderRadius: BorderRadius.circular(c * .22), border: fijas.contains(p) ? Border.all(color: amarillo, width: 2) : null),
                  child: fin || fijas.contains(p) ? figura(p, c * .66) : _mueve(p, figura(p, c * .66)),
                ),
              )
            else if (tachadas.contains(x))
              Icon(Icons.close_rounded, size: c * .5, color: const Color(0xB3211F20)),
          ]),
        ),
      ),
    );
  }

  Widget _mueve(int p, Widget w) => Draggable<int>(
        data: p,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Transform.translate(offset: const Offset(-34, -62), child: figura(p, 68)),
        childWhenDragging: Opacity(opacity: .3, child: w),
        onDragStarted: () => setState(() => elegida = null),
        child: w,
      );

  Widget _bandeja() => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (var p = 0; p < tam; p++)
          Semantics(
            button: true,
            selected: elegida == p,
            label: '${nombre(p)}${donde[p] == null ? '' : ', en el plano'}',
            child: GestureDetector(
              key: ValueKey('figura$p'),
              onTap: fijas.contains(p) ? null : () => setState(() => elegida = elegida == p ? null : p),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: elegida == p ? amarillo : pizarra, borderRadius: BorderRadius.circular(16)),
                child: Opacity(opacity: donde[p] == null || elegida == p ? 1 : .3, child: fijas.contains(p) ? figura(p, 42) : _mueve(p, figura(p, 42))),
              ),
            ),
          ),
      ]);

  Widget _ficha(int i, Ficha f) {
    final b = switch (f.tipo) {
      Tipo.sala || Tipo.nosala => Container(width: 28, height: 28, alignment: Alignment.center, decoration: BoxDecoration(color: _salas[f.b], border: Border.all(color: tinta, width: 3), borderRadius: BorderRadius.circular(6)), child: Text(_letras[f.b], textScaler: TextScaler.noScaling, style: letra(14, color: tinta, peso: FontWeight.w800))),
      Tipo.junto || Tipo.nojunto => dibujo(Cosa.values[f.b].name, 30),
      _ => figura(f.b, 32),
    };
    final no = f.tipo == Tipo.nosala || f.tipo == Tipo.nojunto, mala = malas.contains(i);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        ExcludeSemantics(
          child: Domino(figura(f.a, 32), no ? Stack(alignment: Alignment.center, children: [b, const Icon(Icons.close_rounded, size: 42, color: Color(0xFFC92A25))]) : b, alto: 42, color: fichaPista == i ? amarillo : crema),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(f.texto(nombre), style: letra(16, color: mala ? const Color(0xFFFF9A94) : crema))),
        if (mala) const Icon(Icons.close_rounded, color: Color(0xFFFF9A94), semanticLabel: 'No cuadra'),
      ]),
    );
  }

  Widget _confesion() {
    final q = plano.quienes[plano.culpable];
    return Column(children: [
      Rebote(child: dibujo(caras[q], 92)),
      const SizedBox(height: 6),
      Text('Fue ${nombres[q]}', style: titular(28)),
      const SizedBox(height: 6),
      Text('«${_confesiones[q][widget.i % 3]}»', textAlign: TextAlign.center, style: letra(17)),
      const SizedBox(height: 8),
      Estrellas(estrellas, lado: 34),
    ]);
  }
}

class _Paredes extends CustomPainter {
  const _Paredes(this.salas);
  final List<int> salas;
  @override
  void paint(Canvas c, Size z) {
    final u = z.width / tam, q = Paint()..color = const Color(0xFF100E0F)..strokeWidth = 5..strokeCap = StrokeCap.round;
    for (var x = 0; x < tam * tam; x++) {
      final a = (x % tam) * u, b = (x ~/ tam) * u;
      if (x % tam < tam - 1 && salas[x] != salas[x + 1]) c.drawLine(Offset(a + u, b), Offset(a + u, b + u), q);
      if (x < tam * (tam - 1) && salas[x] != salas[x + tam]) c.drawLine(Offset(a, b + u), Offset(a + u, b + u), q);
    }
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & z).deflate(1), const Radius.circular(6)), q..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_Paredes o) => false;
}
