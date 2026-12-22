import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'memoria.dart';
import 'migas_reglas.dart';

const _reglas = [
  'Las hormigas van a por tu cesta. Vence a la reina antes de quedarte sin los tres bocadillos.',
  'En cada turno juegas una ficha con sus dos órdenes, en el orden que quieras. Después se mueven las hormigas.',
  'Al chocar, los dos dados se restan: un 5 contra un 3 queda en 2. Si empatan, caen los dos.',
  'Las flechas rojas dicen exactamente lo que van a hacer. Si cambias el mapa, cambian ellas.',
  'Mover: una casilla. Atacar: a una vecina. Crecer: suma 2, hasta 6. Miel: deja pegada a una hormiga o a la reina ese turno.',
  'Cada bocadillo que salves es una estrella.',
];
const _consejos = ['Toca media ficha y después a quien la cumple', 'Las flechas dicen lo que harán las hormigas. Ponte en medio', 'Con miel, la reina no saca hormigas ese turno'];
const _rendicion = ['Vale, vale. Nos vamos al pícnic de al lado.', 'Solo queríamos una miga. Una por hormiga. Somos ocho mil.', 'Esto no lo pone en ninguna fábula.', 'Exijo hablar con la cigarra.', 'Me retiro. Pero ese queso huele de maravilla.'];

class Migas extends StatefulWidget {
  const Migas(this.mapas, this.i, this.memoria, {super.key, this.azar});
  final List<Mapa> mapas;
  final int i;
  final Memoria memoria;
  final Random? azar;
  @override
  State<Migas> createState() => _MigasState();
}

class _MigasState extends State<Migas> {
  late final Mapa mapa = widget.mapas[widget.i];
  late Campo campo;
  late Mazo mazo;

  /// Identidad de la pieza de cada casilla, para que se la vea deslizarse.
  late Map<int, int> ids;
  int _siguiente = 0;

  /// Situaciones anteriores dentro del turno, para deshacer.
  final antes = <({Campo campo, Map<int, int> ids, int media})>[];
  int? ficha, media, desde;
  bool moviendo = false;
  String? aviso;

  bool get fin => campo.ganado || campo.perdido;
  Orden orden(int m) => m == 0 ? mazo.mano[ficha!].a : mazo.mano[ficha!].b;
  List<({int de, int a})> get opciones => ficha == null || media == null || fin || moviendo ? const [] : campo.opciones(orden(media!));

  @override
  void initState() {
    super.initState();
    _empieza();
  }

  void _empieza() {
    campo = Campo.de(mapa);
    mazo = Mazo(widget.azar ?? Random());
    ids = {for (final i in campo.piezas.keys) i: _siguiente++};
    antes.clear();
    ficha = media = desde = aviso = null;
    moviendo = false;
  }

  void _elige(int f, int m) {
    if (fin || moviendo || (antes.isNotEmpty && f != ficha) || antes.any((x) => x.media == m)) return;
    toque('carta');
    setState(() {
      ficha = f;
      _activa(m);
    });
  }

  void _activa(int? m) {
    media = m;
    aviso = null;
    final de = {for (final o in opciones) o.de};
    desde = de.length == 1 ? de.single : null;
  }

  void _toca(int x) {
    final op = opciones, directas = [for (final o in op) if (o.a == x && (desde == null || o.de == desde)) o];
    if (directas.length == 1 && (directas.single.de == directas.single.a || !op.any((o) => o.de == x))) return _cumple(directas.single);
    if (op.any((o) => o.de == x)) {
      toque();
      setState(() => desde = x);
    } else if (directas.length > 1) {
      setState(() => aviso = 'Toca antes a quien quieras usar');
    }
  }

  void _cumple(({int de, int a}) o) {
    final x = orden(media!);
    toque(x == Orden.atacar ? 'encaja' : 'nota${antes.length + 1}');
    setState(() {
      antes.add((campo: campo, ids: {...ids}, media: media!));
      campo = campo.ordena(x, o.de, o.a);
      if (x == Orden.mover) ids[o.a] = ids.remove(o.de)!;
      ids.removeWhere((i, _) => !campo.piezas.containsKey(i));
      final otra = 1 - media!;
      _activa(antes.length < 2 && !fin && campo.opciones(orden(otra)).isNotEmpty ? otra : null);
    });
    if (fin) _acaba();
  }

  void _deshaz() => setState(() {
        final x = antes.removeLast();
        campo = x.campo;
        ids = x.ids;
        _activa(x.media);
      });

  Future<void> _turno() async {
    final r = campo.hormigas();
    setState(() {
      moviendo = true;
      desde = media = null;
      for (final s in r.sucesos) {
        if (s.hace == Hace.avanza) ids[s.a] = ids.remove(s.de)!;
        if (s.hace == Hace.come) ids.remove(s.de);
        if (s.hace == Hace.nace) ids[s.a] = _siguiente++;
      }
      final caidos = [for (final i in campo.mios) if (r.campo.piezas[i]?.quien != campo.piezas[i]!.quien) nombres[campo.piezas[i]!.quien]], robados = campo.quedan - r.campo.quedan;
      campo = r.campo;
      ids.removeWhere((i, _) => !campo.piezas.containsKey(i));
      mazo.gasta(ficha!);
      ficha = null;
      antes.clear();
      aviso = robados > 0 ? (robados == 1 ? 'Se han llevado un bocadillo' : 'Se han llevado $robados bocadillos') : (caidos.isNotEmpty ? '${caidos.join(' y ')} fuera de combate' : null);
    });
    aviso == null ? toque('nota0') : golpe('peligro');
    await Future<void>.delayed(const Duration(milliseconds: 480));
    if (!mounted) return;
    setState(() => moviendo = false);
    if (fin) _acaba();
  }

  void _acaba() {
    golpe(campo.ganado ? 'campana' : 'peligro');
    if (campo.ganado) widget.memoria.gana('migas', widget.i, campo.quedan);
  }

  @override
  Widget build(BuildContext context) => Pantalla(
        titulo: 'Batalla ${widget.i + 1}',
        reglas: _reglas,
        extra: Semantics(label: '${campo.quedan} de $bocadillos bocadillos', child: Row(children: [for (var k = 0; k < bocadillos; k++) Padding(padding: const EdgeInsets.only(left: 4), child: Opacity(opacity: k < campo.quedan ? 1 : .2, child: dibujo('bocadillo', 26)))])),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: Column(children: [
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(22), child: CustomPaint(painter: _Mantel(mapa), child: LayoutBuilder(builder: (_, k) => _mapa(k.biggest))))),
            const SizedBox(height: 10),
            if (fin) ..._final() else ..._mando(),
          ]),
        ),
      );

  Widget _mapa(Size z) {
    final l = min(z.width * .165, z.height * .145), op = opciones;
    Offset punto(int i) => Offset(mapa.x[i] * z.width, mapa.y[i] * z.height);
    final marcadas = {for (final o in op) if (desde == null) o.de else if (o.de == desde) o.a};
    return Stack(clipBehavior: Clip.none, children: [
      for (var i = 0; i < mapa.x.length; i++)
        Positioned(
          left: punto(i).dx - l / 2,
          top: punto(i).dy - l / 2,
          width: l,
          height: l,
          child: DecoratedBox(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(l * .24), border: Border.all(color: tinta, width: 2.5)),
            child: i == mapa.cesta ? Padding(padding: EdgeInsets.all(l * .1), child: dibujo('cesta', l * .7)) : null,
          ),
        ),
      // El marco va debajo de las piezas para no tapar los dados.
      for (final i in {...marcadas, ?desde})
        Positioned(
          left: punto(i).dx - l * .7,
          top: punto(i).dy - l * .7,
          width: l * 1.4,
          height: l * 1.4,
          child: DecoratedBox(decoration: BoxDecoration(color: desde == i ? tinta : const Color(0xFFFF9F1C), borderRadius: BorderRadius.circular(l * .38))),
        ),
      for (final i in marcadas)
        if (!campo.piezas.containsKey(i)) Positioned(left: punto(i).dx - l * .5, top: punto(i).dy - l * .5, width: l, height: l, child: DecoratedBox(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(l * .24)), child: i == mapa.cesta ? Padding(padding: EdgeInsets.all(l * .1), child: dibujo('cesta', l * .7)) : null)),
      for (final e in ids.entries)
        AnimatedPositioned(
          key: ValueKey('pieza${e.value}'),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic,
          left: punto(e.key).dx - l * .56,
          top: punto(e.key).dy - l * .56,
          width: l * 1.12,
          height: l * 1.12,
          child: Rebote(child: _pieza(campo.piezas[e.key]!, l * 1.12)),
        ),
      if (campo.piezas.containsKey(mapa.cesta)) Positioned(left: punto(mapa.cesta).dx - l * .82, top: punto(mapa.cesta).dy + l * .12, child: Container(padding: EdgeInsets.all(l * .06), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(l * .16), border: Border.all(color: tinta, width: 2)), child: dibujo('cesta', l * .36))),
      if (!fin && !moviendo) Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Flechas([for (final s in campo.hormigas().sucesos) (punto(s.de), punto(s.a), s.hace)], l)))),
      for (var i = 0; i < mapa.x.length; i++)
        Positioned(
          left: punto(i).dx - l * .66,
          top: punto(i).dy - l * .66,
          width: l * 1.32,
          height: l * 1.32,
          child: Semantics(
            button: marcadas.contains(i),
            label: _describe(i),
            child: GestureDetector(
              key: ValueKey('c$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _toca(i),
            ),
          ),
        ),
    ]);
  }

  String _describe(int i) {
    final p = campo.piezas[i], v = mapa.vecinas[i].map((x) => x + 1).join(', ');
    final que = p == null ? (i == mapa.cesta ? 'la cesta' : 'libre') : '${p.quien >= 0 ? nombres[p.quien] : (p.quien == reina ? 'reina' : 'hormiga')}, fuerza ${p.fuerza}${p.pegada ? ', pegada' : ''}';
    return 'Casilla ${i + 1}: $que. Caminos a $v';
  }

  Widget _pieza(Pieza p, double l) => ExcludeSemantics(
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: l,
            height: l,
            alignment: const Alignment(0, -.3),
            decoration: BoxDecoration(color: p.pegada ? const Color(0xFFB87510) : (p.quien < 0 ? tinta : amarillo), borderRadius: BorderRadius.circular(l * .26), border: Border.all(color: tinta, width: 2.5), boxShadow: const [BoxShadow(color: Color(0x55000000), offset: Offset(0, 4))]),
            child: dibujo(p.quien >= 0 ? caras[p.quien] : (p.quien == reina ? 'reina' : 'hormiga'), l * .68),
          ),
          Positioned(right: -l * .08, bottom: -l * .1, child: Dado(p.fuerza, lado: l * .42, color: p.quien < 0 ? rojo : crema, punto: p.quien < 0 ? Colors.white : tinta)),
        ]),
      );

  List<Widget> _mando() {
    final op = opciones, m = media, listo = ficha != null && op.isEmpty;
    final t = aviso ??
        (ficha == null
            ? (campo.turno == 1 && widget.i < _consejos.length ? _consejos[widget.i] : 'Elige una ficha')
            : m == null
                ? 'Listo. Ahora les toca a las hormigas'
                : op.isEmpty
                    ? '${orden(m).nombre}: ahora no se puede'
                    : '${orden(m).nombre}: ${orden(m).ayuda.toLowerCase()}');
    final f = campo.faltan;
    return [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(child: Text(f == 1 ? 'Tras este turno sale una hormiga de' : 'En $f turnos sale una hormiga de', style: letra(15, color: tenue))),
        const SizedBox(width: 8),
        Dado(campo.cria, lado: 22, color: rojo, punto: Colors.white),
      ]),
      Container(constraints: const BoxConstraints(minHeight: 44), alignment: Alignment.center, child: Text(t, textAlign: TextAlign.center, style: letra(16, peso: FontWeight.w600, color: aviso != null ? const Color(0xFFFF9A94) : crema))),
      Row(children: [for (var k = 0; k < enMano; k++) Expanded(child: Padding(padding: EdgeInsets.only(left: k == 0 ? 0 : 5, right: k == enMano - 1 ? 0 : 5), child: _ficha(k)))]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: Boton('Deshacer', antes.isEmpty || moviendo ? null : _deshaz, key: const ValueKey('deshacer'))),
        const SizedBox(width: 12),
        Expanded(child: Boton('Acabar turno', ficha == null || moviendo ? null : _turno, key: const ValueKey('acabar'), color: listo ? amarillo : pizarra)),
      ]),
    ];
  }

  Widget _ficha(int k) {
    final f = mazo.mano[k], mia = ficha == k, apagada = moviendo || (antes.isNotEmpty && !mia);
    Widget mitad(int m, Orden o) {
      final usada = mia && antes.any((x) => x.media == m), activa = mia && media == m;
      return Expanded(
        child: Semantics(
          button: true,
          selected: activa,
          label: '${o.nombre}, ficha ${k + 1}${usada ? ', usada' : ''}',
          excludeSemantics: true,
          child: GestureDetector(
            key: ValueKey('mitad$k${m == 0 ? 'a' : 'b'}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _elige(k, m),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: activa ? amarillo : null, borderRadius: BorderRadius.circular(10)),
              child: Opacity(
                opacity: usada ? .25 : 1,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  dibujo(o.name, 26, color: tinta),
                  const SizedBox(height: 3),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(o.nombre, textScaler: TextScaler.noScaling, style: letra(13, color: tinta, peso: FontWeight.w700))),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: apagada ? .35 : 1,
      child: Container(
        height: 66,
        transform: Matrix4.translationValues(0, mia ? -4 : 0, 0),
        decoration: BoxDecoration(color: crema, borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Color(0xFF8F887C), offset: Offset(0, 4))]),
        child: CustomPaint(painter: const Raya(), child: Row(children: [mitad(0, f.a), mitad(1, f.b)])),
      ),
    );
  }

  List<Widget> _final() {
    final g = campo.ganado, ultimo = widget.i + 1 == widget.mapas.length;
    return [
      if (g) Rebote(child: Estrellas(campo.quedan, lado: 46)) else Rebote(child: dibujo('reina', 56)),
      const SizedBox(height: 4),
      Text(g ? 'Merienda a salvo' : (campo.quedan <= 0 ? 'Se acabó la merienda' : 'No queda nadie en pie'), textAlign: TextAlign.center, style: titular(24)),
      Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(g ? '«${_rendicion[widget.i % _rendicion.length]}»' : 'Las fichas salen distintas cada vez. Prueba otro plan', textAlign: TextAlign.center, style: letra(16))),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: Boton('Otra vez', key: const ValueKey('repite'), color: g ? pizarra : amarillo, () => setState(_empieza))),
        if (g) ...[
          const SizedBox(width: 12),
          Expanded(child: Boton(ultimo ? 'Volver' : 'Siguiente', key: const ValueKey('siguiente'), color: amarillo, () => ultimo ? Navigator.pop(context) : Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => Migas(widget.mapas, widget.i + 1, widget.memoria, azar: widget.azar))))),
        ],
      ]),
    ];
  }
}

/// Mantel con manchas verdes, trama de puntos y los caminos.
class _Mantel extends CustomPainter {
  const _Mantel(this.m);
  final Mapa m;
  @override
  void paint(Canvas c, Size z) {
    c.drawRect(Offset.zero & z, Paint()..color = const Color(0xFFF6E8D2));
    final r = Random(m.x.length * 31 + m.caminos.length), manchas = Path();
    for (var k = 0; k < 7; k++) {
      final o = Offset(r.nextDouble() * z.width, r.nextDouble() * z.height), t = z.width * (.12 + r.nextDouble() * .16), p = Path();
      for (var g = 0; g <= 9; g++) {
        final a = g * 2 * pi / 9, q = o + Offset(cos(a), sin(a)) * t * (g % 9 == 0 ? 1 : .75 + r.nextDouble() * .5);
        g == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      manchas.addPath(p..close(), Offset.zero);
    }
    c.drawPath(manchas, Paint()..color = const Color(0xFF8FD8B4));
    c.save();
    c.clipPath(manchas);
    final t = Paint()..color = const Color(0xFF63BE95);
    for (var y = 0.0, f = 0; y < z.height; y += 7, f++) {
      for (var x = f.isEven ? 0.0 : 5.0; x < z.width; x += 10) {
        c.drawCircle(Offset(x, y), 1.4, t);
      }
    }
    c.restore();
    for (final (ancho, color) in [(11.0, tinta), (6.0, const Color(0xFFFFFAF0))]) {
      final q = Paint()..color = color..strokeWidth = ancho..strokeCap = StrokeCap.round;
      for (final (a, b) in m.caminos) {
        c.drawLine(Offset(m.x[a] * z.width, m.y[a] * z.height), Offset(m.x[b] * z.width, m.y[b] * z.height), q);
      }
    }
  }

  @override
  bool shouldRepaint(_Mantel o) => o.m != m;
}

/// Lo que harán las hormigas. Discontinua: va a salir una nueva.
class _Flechas extends CustomPainter {
  const _Flechas(this.l, this.lado);
  final List<(Offset, Offset, Hace)> l;
  final double lado;
  @override
  void paint(Canvas c, Size z) {
    for (final (a, b, h) in l) {
      final d = b - a, u = d / d.distance, i = a + u * lado * .6, f = b - u * lado * (h == Hace.avanza || h == Hace.nace ? .3 : .55), n = Offset(-u.dy, u.dx), base = f - u * 15;
      for (final (color, extra) in [(Colors.white, 4.0), (const Color(0xFFD8322C), 0.0)]) {
        final q = Paint()..color = color..strokeWidth = 6 + extra..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
        final largo = (base - i).distance;
        if (h == Hace.nace) {
          for (var k = 0.0; k < largo; k += 12) {
            c.drawLine(i + u * k, i + u * min(k + 3, largo), q);
          }
        } else if ((base - i).dx * u.dx + (base - i).dy * u.dy > 0) {
          c.drawLine(i, base, q);
        }
        final punta = Path()..addPolygon([f, base + n * 11, base - n * 11], true);
        c.drawPath(punta, Paint()..color = color);
        if (extra > 0) c.drawPath(punta, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = extra..strokeJoin = StrokeJoin.round);
      }
    }
  }

  @override
  bool shouldRepaint(_Flechas o) => true;
}
