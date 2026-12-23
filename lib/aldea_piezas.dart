part of 'aldea.dart';

/// Los colores de la interfaz: papel, tinta y unos pocos acentos.
const papel = Color(0xFFF7F1E3), papel2 = Color(0xFFE6DCC6), naranjaA = Color(0xFFF2A65A), salvia = Color(0xFF9CCBAE), _naranja = Color(0xFFA9501A);

TextStyle ax(double t, {Color color = tintaA}) => TextStyle(fontFamily: 'Jersey15', fontSize: t * 1.15, height: 1.14, color: color, fontWeight: FontWeight.w400);

/// Un rectángulo con las esquinas mordidas, como de píxel gordo.
class Muesca extends ShapeBorder {
  const Muesca({this.borde = tintaA, this.grosor = 2, this.m = 4});
  final Color borde;
  final double grosor, m;
  Path _hoja(Rect r, double m) => Path()
    ..addPolygon([
      Offset(r.left + m, r.top), Offset(r.right - m, r.top), Offset(r.right - m, r.top + m), Offset(r.right, r.top + m), Offset(r.right, r.bottom - m), Offset(r.right - m, r.bottom - m), //
      Offset(r.right - m, r.bottom), Offset(r.left + m, r.bottom), Offset(r.left + m, r.bottom - m), Offset(r.left, r.bottom - m), Offset(r.left, r.top + m), Offset(r.left + m, r.top + m),
    ], true);
  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(grosor);
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _hoja(rect.deflate(grosor), m);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _hoja(rect, m);
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) => canvas.drawPath(Path.combine(PathOperation.difference, getOuterPath(rect), getInnerPath(rect)), Paint()..color = borde);
  @override
  ShapeBorder scale(double t) => Muesca(borde: borde, grosor: grosor * t, m: m * t);
}

Decoration _hoja(Color c, {Color borde = tintaA, double sombra = 0}) => ShapeDecoration(color: c, shape: Muesca(borde: borde), shadows: sombra > 0 ? [BoxShadow(color: tintaA, offset: Offset(0, sombra))] : null);

/// Un icono de píxel. Los dibujos están en `aldea_dibujos`, con el nombre que empieza por `i_`.
class Icono extends StatelessWidget {
  const Icono(this.n, [this.tam = 24, Key? key]) : super(key: key);
  final String n;
  final double tam;
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: tam, child: RawImage(image: Dibujos.de(n), fit: BoxFit.contain, filterQuality: FilterQuality.none));
}

/// Algo que se hunde al pulsarlo.
class Tecla extends StatefulWidget {
  const Tecla({super.key, required this.child, required this.alTocar, this.color = Colors.white, this.dice, this.elegida = false, this.relleno = const EdgeInsets.symmetric(horizontal: 12, vertical: 8), this.minimo = 48});
  final Widget child;
  final VoidCallback? alTocar;
  final Color color;
  final String? dice;
  final bool elegida;
  final EdgeInsets relleno;
  final double minimo;
  @override
  State<Tecla> createState() => _TeclaState();
}

class _TeclaState extends State<Tecla> {
  bool _baja = false;
  @override
  Widget build(BuildContext context) {
    final vale = widget.alTocar != null, hundida = _baja || widget.elegida || !vale;
    return Semantics(
      button: true,
      enabled: vale,
      selected: widget.elegida ? true : null,
      label: widget.dice,
      child: Padding(
        padding: EdgeInsets.only(top: hundida ? 3 : 0, bottom: hundida ? 0 : 3),
        child: DecoratedBox(
          decoration: _hoja(vale ? widget.color : papel2, borde: vale ? tintaA : const Color(0xFFBDB197), sombra: hundida ? 0 : 3),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const Muesca(),
              onTap: widget.alTocar,
              onHighlightChanged: (x) => setState(() => _baja = x),
              child: ConstrainedBox(constraints: BoxConstraints(minHeight: widget.minimo - 3, minWidth: widget.minimo - 6), child: Padding(padding: widget.relleno, child: widget.child)),
            ),
          ),
        ),
      ),
    );
  }
}

/// El botón de siempre: una frase y, debajo, qué pasará.
class Boton extends StatelessWidget {
  const Boton(this.t, this.alTocar, {super.key, this.sub, this.fuerte = true, this.peligro = false, this.dibujo});
  final String t;
  final String? sub;
  final VoidCallback? alTocar;
  final bool fuerte, peligro;
  final Widget? dibujo;
  @override
  Widget build(BuildContext context) {
    final vale = alTocar != null, letra = !vale ? const Color(0xFF6A6250) : peligro ? Colors.white : tintaA;
    final texto = Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: sub == null ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
      Text(t, textAlign: sub == null ? TextAlign.center : TextAlign.start, style: ax(19, color: letra)),
      if (sub != null) Text(sub!, style: ax(15, color: vale && !peligro ? const Color(0xFF4F4A5C) : letra)),
    ]);
    return Tecla(
      alTocar: alTocar,
      color: peligro ? rojoA : fuerte ? naranjaA : Colors.white,
      relleno: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: dibujo == null ? texto : Row(children: [dibujo!, const SizedBox(width: 12), Expanded(child: texto)]),
    );
  }
}

/// Una tarjeta blanca. `viva` es la que hay que mirar primero.
Widget _caja(List<Widget> l, {bool viva = false}) => Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: _hoja(Colors.white, borde: viva ? tintaA : const Color(0xFFD5C9AE)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l),
    );

/// Una barra a trozos, para contar de un vistazo.
Widget _barra(double x, {Color color = tintaA, double alto = 14}) => SizedBox(height: alto, width: double.infinity, child: CustomPaint(painter: _BarraPintor(x.clamp(0, 1).toDouble(), color)));

class _BarraPintor extends CustomPainter {
  _BarraPintor(this.x, this.k);
  final double x;
  final Color k;
  @override
  bool shouldRepaint(_BarraPintor o) => o.x != x || o.k != k;
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = tintaA);
    c.drawRect((Offset.zero & s).deflate(2), Paint()..color = papel2);
    final w = s.width - 4, n = max(4, (w / 9).round()), lleno = x * n;
    for (var i = 0; i < n; i++) {
      final f = (lleno - i).clamp(0.0, 1.0);
      if (f <= 0) break;
      final r = Rect.fromLTWH(2 + i * w / n, 2, (w / n - 1) * f, s.height - 4);
      c
        ..drawRect(r, Paint()..color = k)
        ..drawRect(Rect.fromLTWH(r.left, r.top, r.width, 2), Paint()..color = Color.lerp(k, Colors.white, .35)!);
    }
  }
}

/// Una fila de opciones de las que solo vale una.
Widget _elige<T extends Enum>(List<(T, String)> l, T ahora, void Function(T) f) => Row(children: [
      for (final (i, (r, t)) in l.indexed) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: Tecla(
            key: ValueKey('elige_${r.name}'),
            elegida: ahora == r,
            color: ahora == r ? salvia : Colors.white,
            relleno: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            alTocar: () {
              toque();
              f(r);
            },
            child: Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: ax(18)))),
          ),
        ),
      ],
    ]);

/// Alguien en su marco, como un sello.
Widget _sello(Persona p, double tam, [Color fondo = salvia]) => Container(padding: const EdgeInsets.all(3), decoration: _hoja(fondo), child: Retrato(p, tam));

/// Un dibujo sobre un trozo de color.
Widget _lamina(Widget dibujo, {double ancho = 72, double alto = 72, Color fondo = salvia}) => Container(width: ancho, height: alto, padding: const EdgeInsets.all(5), decoration: _hoja(fondo), child: FittedBox(child: dibujo));

/// Un edificio en su lámina, recortado para que se vea grande.
Widget _planoDe(Edificio e) => Container(width: 88, height: e == Edificio.torre ? 118 : 88, padding: const EdgeInsets.all(3), decoration: _hoja(salvia), child: CustomPaint(painter: _Recorte(Maquetas.edificio(e), Rect.fromLTRB(4, e == Edificio.torre ? 12 : 34, 64, 96))));

class _Recorte extends CustomPainter {
  _Recorte(this.i, this.r);
  final ui.Image i;
  final Rect r;
  @override
  bool shouldRepaint(_Recorte o) => o.i != i;
  @override
  void paint(Canvas c, Size s) => c.drawImageRect(i, r, Alignment.center.inscribe(applyBoxFit(BoxFit.contain, r.size, s).destination, Offset.zero & s), Paint()..filterQuality = FilterQuality.none);
}

Widget _dibujo(String n) => RawImage(image: Dibujos.de(n), filterQuality: FilterQuality.none);

/// Una hoja desde abajo, con su cabecera de color. `pinta` recibe cómo volver a dibujarla cuando algo cambia dentro.
Future<T?> _panel<T>(BuildContext context, String titulo, List<Widget> Function(BuildContext, VoidCallback) pinta, {String icono = 'i_libro', Color color = naranjaA, Widget? sello}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: papel,
      barrierColor: const Color(0x99131C40),
      shape: const Muesca(grosor: 3, m: 6),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxWidth: 700),
      builder: (_) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: StatefulBuilder(
          builder: (x, pon) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(x).height * .88),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                margin: const EdgeInsets.fromLTRB(3, 3, 3, 0),
                padding: const EdgeInsets.fromLTRB(15, 9, 9, 9),
                decoration: BoxDecoration(color: color, border: const Border(bottom: BorderSide(color: tintaA, width: 3))),
                child: Row(children: [
                  sello ?? Icono(icono, 34),
                  const SizedBox(width: 12),
                  Expanded(child: Text(titulo, style: ax(27))),
                  Tecla(key: const ValueKey('cierra'), dice: 'Cerrar', relleno: const EdgeInsets.all(8), alTocar: () => Navigator.pop(x), child: const Icono('i_cierra', 22)),
                ]),
              ),
              Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 26), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: pinta(x, () => pon(() {}))))),
            ]),
          ),
        ),
      ),
    );

/// Un aviso corto, encima de todo.
Widget _dicho(String t) => Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: _hoja(const Color(0xFFFFE7B8)), child: Text(t, key: const ValueKey('dicho'), style: ax(18)));
