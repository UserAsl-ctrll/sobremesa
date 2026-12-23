/// Piezas de «Un plato de más»: plano de la casa, retratos, notas y relato.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'plato_reglas.dart';

/// Letra de la máquina de escribir. La «e» está torcida a propósito: es una pista.
TextStyle maquina(double t) => TextStyle(fontFamily: 'MaquinaCoja', fontSize: t, height: 1.4, color: tinta);

class Retrato extends StatelessWidget {
  const Retrato(this.id, this.lado, {super.key, this.muerto = false, this.elegido = false});
  final String id;
  final double lado;
  final bool muerto, elegido;
  @override
  Widget build(BuildContext context) => Container(
        width: lado,
        height: lado,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: muerto ? const Color(0xFF8E1F1C) : crema, borderRadius: BorderRadius.circular(lado * .22)),
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(lado * .22), border: Border.all(color: elegido ? amarillo : tinta, width: elegido ? 4 : 2)),
        child: Stack(children: [
          Positioned(left: lado * .04, top: lado * .1, child: dibujo('g_$id', lado * .92)),
          if (muerto) Positioned(right: lado * .06, top: lado * .06, child: Icon(Icons.close_rounded, size: lado * .34, color: Colors.white)),
        ]),
      );
}

/// Nota escrita a máquina sobre papel.
class Nota extends StatelessWidget {
  const Nota(this.t, {super.key});
  final String t;
  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -.012,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: const BoxDecoration(color: crema, boxShadow: [BoxShadow(color: Color(0x80000000), offset: Offset(5, 6))]),
          child: Text(t, style: maquina(17)),
        ),
      );
}

/// La historia, página a página. Cada toque añade una línea.
class Relato extends StatefulWidget {
  const Relato(this.lineas, {super.key, required this.nombre, this.retrato = _retrato, required this.boton, required this.alAcabar, this.titulo, this.sub, this.color = rojo});
  final List<Linea> lineas;

  /// Cómo se llama y cómo se dibuja quien habla.
  final String Function(String) nombre;
  final Widget Function(String) retrato;
  static Widget _retrato(String q) => Retrato(q, 62);
  final String boton;
  final String? titulo, sub;
  final Color color;
  final VoidCallback alAcabar;
  @override
  State<Relato> createState() => _RelatoState();
}

class _RelatoState extends State<Relato> {
  int n = 1;
  @override
  Widget build(BuildContext context) {
    final fin = n >= widget.lineas.length;
    void sigue() {
      if (fin) return widget.alAcabar();
      toque('papel');
      setState(() => n++);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: fin ? null : sigue,
      child: Column(children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, k) => SingleChildScrollView(
              // Al revés para que la última línea quede siempre a la vista.
              reverse: true,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: k.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (widget.titulo case final t?) ...[
                      if (widget.sub case final s?) Text(s, style: titular(64, color: widget.color)),
                      Text(t, textAlign: TextAlign.center, style: titular(widget.sub == null ? 46 : 34, color: widget.sub == null ? widget.color : crema)),
                      const SizedBox(height: 18),
                    ],
                    for (final (i, l) in widget.lineas.take(n).indexed) _Aparece(key: ValueKey(i), child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: _linea(l))),
                  ]),
                ),
              ),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 14), child: Boton(fin ? widget.boton : 'Seguir', sigue, key: const ValueKey('sigue'), color: fin ? amarillo : pizarra)),
      ]),
    );
  }

  Widget _linea(Linea l) => switch (l.$1) {
        '' => Text(l.$2, textAlign: TextAlign.center, style: letra(19)),
        'nota' => Nota(l.$2),
        final q => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            widget.retrato(q),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(color: pizarra, borderRadius: BorderRadius.only(topRight: Radius.circular(18), bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.nombre(q), style: letra(14, color: tenue)), Text(l.$2, style: letra(18))]),
              ),
            ),
          ]),
      };
}

class _Aparece extends StatelessWidget {
  const _Aparece({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic, builder: (_, v, w) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: w)), child: child);
}

/// Suelo, muros, puertas y ventanas. Es la misma casa en los seis casos; cambia el color.
class Casa extends CustomPainter {
  Casa(this.plato, this.color, this.luces, this.huecos);
  final Plato plato;
  final Color color;

  /// Habitaciones con la luz encendida.
  final Set<String> luces;
  final Set<int> huecos;

  static const _claro = {'B': .12, 'S': .5, 'C': .3, 'D': .62, 'K': .42, 'I': .22};

  /// Casilla donde se escribe el nombre de cada habitación.
  static const _rotulo = {'B': 0, 'S': 3, 'C': 13, 'D': 24, 'K': 32, 'I': 22};
  static const _puertas = [(7, 13), (2, 3), (9, 15), (18, 19), (21, 27), (21, 22), (34, 35)];
  static const _ventanas = [0, 4, 17, 23, 30, 33];
  static Rect _r(int x, double u) => Rect.fromLTWH((x % lado) * u, (x ~/ lado) * u, u, u);

  @override
  void paint(Canvas c, Size z) {
    final u = z.width / lado, trazo = Paint()..color = const Color(0x24000000)..strokeWidth = 1.4, m = plato.casa;
    for (var x = 0; x < m.length; x++) {
      final r = _r(x, u), s = m[x];
      if (s == '#') continue;
      c.drawRect(r.inflate(.4), Paint()..color = Color.lerp(color, crema, _claro[s]!)!);
      c.save();
      c.clipRect(r);
      switch (s) {
        case 'B':
          for (var k = 0; k < 5; k++) {
            c.drawLine(r.topLeft + Offset(0, k * u / 5), r.topRight + Offset(0, k * u / 5), trazo);
            c.drawLine(r.topLeft + Offset(k.isEven ? u * .3 : u * .75, k * u / 5), r.topLeft + Offset(k.isEven ? u * .3 : u * .75, (k + 1) * u / 5), trazo);
          }
        case 'S':
          for (var k = -2; k < 5; k++) {
            c.drawLine(r.topLeft + Offset(k * u / 2, 0), r.topLeft + Offset(k * u / 2 + u, u), trazo);
            c.drawLine(r.topRight - Offset(k * u / 2, 0), r.topRight + Offset(-k * u / 2 - u, u), trazo);
          }
        case 'C':
          for (var k = 0; k < 16; k++) {
            if ((k ~/ 4 + k).isEven) c.drawRect(Rect.fromLTWH(r.left + k % 4 * u / 4, r.top + k ~/ 4 * u / 4, u / 4, u / 4), Paint()..color = const Color(0x12000000));
          }
        case 'D':
          for (var k = 0; k < 9; k++) {
            c.drawCircle(r.topLeft + Offset((k % 3 + .5) * u / 3, (k ~/ 3 + .5) * u / 3), 1.7, trazo);
          }
        case 'K':
          for (var k = 0; k < 3; k++) {
            c.drawLine(r.topLeft + Offset(0, k * u / 3), r.topRight + Offset(0, k * u / 3), trazo);
            c.drawLine(r.topLeft + Offset(k * u / 3, 0), r.bottomLeft + Offset(k * u / 3, 0), trazo);
          }
        case 'I':
          for (var k = 0; k < 4; k++) {
            final o = r.topLeft + Offset((k % 2 + .5) * u / 2, (k ~/ 2 + .5) * u / 2);
            c.drawPath(Path()..moveTo(o.dx, o.dy - 7)..quadraticBezierTo(o.dx + 7, o.dy, o.dx, o.dy + 7)..quadraticBezierTo(o.dx - 7, o.dy, o.dx, o.dy - 7), trazo);
          }
      }
      c.drawRect(r, Paint()..color = const Color(0x1A000000)..style = PaintingStyle.stroke);
      c.restore();
    }
    // Los nombres van sobre el suelo y debajo de la penumbra.
    for (final e in _rotulo.entries) {
      final p = TextPainter(textDirection: TextDirection.ltr, text: TextSpan(text: plato.salas[e.key]!.split(' ').last.toUpperCase(), style: letra(max(9, u * .16), color: tinta, peso: FontWeight.w800)))..layout();
      p.paint(c, _r(e.value, u).topLeft + Offset(e.value % lado == 0 ? 11 : 6, e.value < lado ? 9 : 4));
      p.dispose();
    }
    for (var x = 0; x < m.length; x++) {
      if (m[x] != '#' && !luces.contains(m[x])) c.drawRect(_r(x, u).inflate(.4), Paint()..color = const Color(0x85141013));
    }
    // Sombra dura de los muros y, encima, los muros: así el plano parece cartón recortado.
    final muros = Path();
    void muro(Offset a, Offset b) => muros.addRect(Rect.fromPoints(a, b).inflate(3.5));
    for (var x = 0; x < m.length; x++) {
      final r = _r(x, u);
      if (x % lado < lado - 1 && m[x] != m[x + 1]) muro(r.topRight, r.bottomRight);
      if (x < lado * (lado - 1) && m[x] != m[x + lado]) muro(r.bottomLeft, r.bottomRight);
    }
    c.save();
    c.clipRect(Offset.zero & z);
    c.drawPath(muros.shift(const Offset(4, 5)), Paint()..color = const Color(0x40000000));
    c.drawPath(muros, Paint()..color = tinta);
    for (var x = 0; x < m.length; x++) {
      if (m[x] != '#') continue;
      final r = _r(x, u);
      c.drawRect(r, Paint()..color = tinta);
      c.save();
      c.clipRect(r.deflate(2));
      if (huecos.contains(x)) {
        c.drawRect(r.deflate(6), Paint()..shader = RadialGradient(colors: [amarillo, const Color(0xFF6B4A12)]).createShader(r));
      } else {
        for (var k = -u; k < u; k += 9) {
          c.drawLine(r.bottomLeft + Offset(k, 0), r.bottomLeft + Offset(k + u, -u), Paint()..color = const Color(0xFF7D7672)..strokeWidth = 2.4);
        }
      }
      c.restore();
    }
    c.restore();
    for (final (a, b) in _puertas) {
      final r = _r(a, u), h = b == a + 1;
      final o = h ? r.centerRight : r.bottomCenter;
      c.drawRect(Rect.fromCenter(center: o, width: h ? 8 : u * .42, height: h ? u * .42 : 8), Paint()..color = const Color(0xFFD9B98C));
    }
    c.drawRect((Offset.zero & z).deflate(2.5), Paint()..color = tinta..style = PaintingStyle.stroke..strokeWidth = 9);
    c.drawRRect(RRect.fromRectAndRadius((Offset.zero & z).inflate(1), const Radius.circular(3)), Paint()..color = crema..style = PaintingStyle.stroke..strokeWidth = 3);
    for (final x in _ventanas) {
      final r = _r(x, u);
      final (o, h) = x < lado ? (r.topCenter + const Offset(0, 2.5), true) : (x >= 30 ? (r.bottomCenter - const Offset(0, 2.5), true) : (r.centerRight - const Offset(2.5, 0), false));
      c.drawRect(Rect.fromCenter(center: o, width: h ? u * .5 : 4, height: h ? 4 : u * .5), Paint()..color = const Color(0xFFBFE3EA));
    }
  }

  @override
  bool shouldRepaint(Casa o) => o.luces.length != luces.length || o.huecos.length != huecos.length || o.color != color;
}

/// Lluvia sobre el techo de cristal del invernadero.
class Lluvia extends StatefulWidget {
  const Lluvia(this.casa, {super.key});
  final String casa;

  /// Las pruebas la apagan: una animación sin fin no las deja terminar.
  static bool activa = true;
  @override
  State<Lluvia> createState() => _LluviaState();
}

class _LluviaState extends State<Lluvia> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(seconds: 2));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Lluvia.activa && !MediaQuery.disableAnimationsOf(context)) {
      if (!_t.isAnimating) _t.repeat();
    } else {
      _t.stop();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _Gotas(widget.casa, _t), size: Size.infinite)));
}

class _Gotas extends CustomPainter {
  _Gotas(this.casa, this.t) : super(repaint: t);
  final String casa;
  final Animation<double> t;
  static final _azar = _gotas();
  static List<(double, double, int)> _gotas() {
    final r = Random(4);
    return [for (var i = 0; i < 44; i++) (r.nextDouble(), r.nextDouble(), 1 + r.nextInt(2))];
  }

  @override
  void paint(Canvas c, Size z) {
    final u = z.width / lado, zona = Path(), q = Paint()..color = const Color(0x66FFFFFF)..strokeWidth = 1.5..strokeCap = StrokeCap.round;
    for (var x = 0; x < casa.length; x++) {
      if (casa[x] == 'I') zona.addRect(Casa._r(x, u));
    }
    c.clipPath(zona);
    for (final (x, y, v) in _azar) {
      final o = Offset(z.width * (.66 + x * .36), z.height * (.3 + (y + t.value * v) % 1 * .74));
      c.drawLine(o, o + const Offset(-3, 11), q);
    }
  }

  @override
  bool shouldRepaint(_Gotas o) => false;
}

/// Plano resuelto en pequeño. Las filas y columnas ocupadas se apagan; brilla la casilla que sobra.
class PlanoSobrante extends StatelessWidget {
  const PlanoSobrante(this.plato, this.caso, {super.key});
  final Plato plato;
  final CasoPlato caso;
  @override
  Widget build(BuildContext context) => Semantics(
        label: '${caso.ano}: sobran la fila ${caso.cruce ~/ lado + 1} y la columna ${caso.cruce % lado + 1}. Se cruzan en un muro',
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox.square(dimension: 88, child: CustomPaint(painter: _Sobra(plato.casa, caso))),
          ExcludeSemantics(child: Text('${caso.ano}', textScaler: TextScaler.noScaling, style: letra(13, color: tenue))),
        ]),
      );
}

class _Sobra extends CustomPainter {
  const _Sobra(this.casa, this.caso);
  final String casa;
  final CasoPlato caso;
  @override
  void paint(Canvas c, Size z) {
    final u = z.width / lado, k = caso.cruce, gente = caso.sitios.values.toSet();
    for (var x = 0; x < casa.length; x++) {
      final r = Casa._r(x, u).deflate(.8), sobra = x ~/ lado == k ~/ lado || x % lado == k % lado;
      c.drawRect(r, Paint()..color = x == k ? amarillo : (sobra ? const Color(0xFF8A7A4C) : (casa[x] == '#' ? Colors.black : Color.lerp(Color(caso.color), carbon, .55)!)));
      if (gente.contains(x)) c.drawCircle(r.center, u * .3, Paint()..color = crema);
    }
  }

  @override
  bool shouldRepaint(_Sobra o) => false;
}
