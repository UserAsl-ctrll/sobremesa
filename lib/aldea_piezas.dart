part of 'aldea.dart';

/// Las piezas de la interfaz de Empalizada. Encima de un mapa lleno de detalle, calma: hojas blancas y redondas, como nieve recién caída, y un solo color de lumbre para lo que hay que pulsar.
///
/// Todos los paneles se montan con lo de aquí. Cambiar una pieza cambia el juego entero.

/// Nieve, tinta y lumbre.
const papel = Color(0xFFF7FAFC), papel2 = Color(0xFFE4EBF1), naranjaA = Color(0xFFFFA25E), salvia = Color(0xFFBFE4D2), _naranja = Color(0xFFB04A16);

/// Los demás tonos, con nombre de lo que significan. Ningún panel escribe un color a mano: se elige de aquí.
/// Cómo se usa cada uno está en `docs/empalizada-diseno.md`.
abstract final class Tono {
  // Fondos y líneas.
  static const crema = Color(0xFFFFEBD6), aviso = Color(0xFFFFE7C2), linea = Color(0xFFDCE5EC), apagado = Color(0xFFEBF0F4), letraApagada = Color(0xFF5F6B7C), letraSuave = Color(0xFF55607A);
  // La noche: mandos, telón y final triste.
  static const noche = Color(0xFF2B3A5C), nocheClara = Color(0xFF5A6A8C), telon = Color(0x8C16203A), punto = Color(0xFFF2473C);
  // Lo que se cuenta.
  static const comida = Color(0xFFB85C16), madera = Color(0xFF2F6F8C), saber = Color(0xFF2F8C86), plan = rojoA, peligro = Color(0xFFFFC4B8);
  // La cabecera de cada panel.
  static const economia = Color(0xFFFFDC8A), leyes = Color(0xFFBCD3F5), aldea = Color(0xFFFFC2AE), inventos = Color(0xFFB2E3DC), gente = Color(0xFFDCCBF3), diario = Color(0xFFF0D3B2);
}

/// Los cinco tamaños de letra. No hay más.
abstract final class Letra {
  static const nota = 13.5, texto = 15.0, boton = 16.0, titulo = 19.0, cabecera = 24.0;
}

/// La letra: Fraunces para lo que se nombra y Nunito para lo que se lee.
TextStyle ax(double t, {Color color = tintaA}) => t >= Letra.titulo
    ? TextStyle(fontFamily: 'Fraunces', fontSize: t, height: 1.18, color: color, fontWeight: FontWeight.w700)
    : TextStyle(fontFamily: 'Nunito', fontSize: t, height: 1.3, color: color, fontWeight: t >= Letra.boton ? FontWeight.w800 : FontWeight.w600, fontVariations: [FontVariation.weight(t >= Letra.boton ? 780 : 650)]);

const _curva = 18.0;

/// Una hoja: esquinas redondas y sombra suave. `sombra` es lo que se levanta del mapa.
Decoration _hoja(Color c, {Color? borde, double sombra = 0, double curva = _curva}) => BoxDecoration(
      color: c,
      gradient: c == naranjaA ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFB676), Color(0xFFFF9148)]) : null,
      borderRadius: BorderRadius.circular(curva),
      border: borde == null ? null : Border.all(color: borde, width: 1.5),
      boxShadow: sombra > 0 ? [BoxShadow(color: const Color(0x3316264A), blurRadius: 6 + sombra * 5, offset: Offset(0, sombra + 1)), const BoxShadow(color: Color(0x1A16264A), blurRadius: 2, offset: Offset(0, 1))] : null,
    );

/// Un icono. Los de mandar (cerrar, volver, más…) son trazos; los de las cosas, dibujos de `assets/aldea`.
class Icono extends StatelessWidget {
  const Icono(this.n, [this.tam = 24, Key? key]) : super(key: key);
  final String n;
  final double tam;
  static const _trazos = {
    'i_cierra': Icons.close_rounded, 'i_atras': Icons.arrow_back_rounded, 'i_abre': Icons.expand_more_rounded, 'i_mas': Icons.add_rounded, 'i_menos': Icons.remove_rounded, //
    'i_centro': Icons.my_location_rounded, 'i_ayuda': Icons.question_mark_rounded, 'i_ritmo0': Icons.pause_rounded, 'i_ritmo1': Icons.play_arrow_rounded, 'i_ritmo2': Icons.fast_forward_rounded, 'i_hecho': Icons.check_rounded,
  };
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: _trazos[n] != null
            ? Icon(_trazos[n], size: tam, color: tintaA)
            : Image.asset('assets/aldea/$n.webp', width: tam, height: tam, fit: BoxFit.contain, filterQuality: FilterQuality.medium, cacheWidth: (tam * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1, 112)),
      );
}

/// Aparece subiendo un poco. Con otra `key`, vuelve a aparecer.
class _Entra extends StatelessWidget {
  const _Entra({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          builder: (_, x, h) => Opacity(opacity: x, child: Transform.translate(offset: Offset(0, 14 * (1 - x)), child: h)),
          child: child,
        );
}

/// Algo que cede al pulsarlo.
class Tecla extends StatefulWidget {
  const Tecla({super.key, required this.child, required this.alTocar, this.color = Colors.white, this.dice, this.elegida = false, this.relleno = const EdgeInsets.symmetric(horizontal: 12, vertical: 8), this.minimo = 48, this.redonda = false});
  final Widget child;
  final VoidCallback? alTocar;
  final Color color;
  final String? dice;
  final bool elegida;
  final EdgeInsets relleno;
  final double minimo;

  /// Un círculo, para cerrar, volver y demás.
  final bool redonda;
  @override
  State<Tecla> createState() => _TeclaState();
}

class _TeclaState extends State<Tecla> {
  bool _baja = false;
  @override
  Widget build(BuildContext context) {
    final w = widget, vale = w.alTocar != null, curva = w.redonda ? w.minimo / 2 : _curva;
    return Semantics(
      button: true,
      enabled: vale,
      selected: w.elegida ? true : null,
      label: w.dice,
      child: AnimatedScale(
        scale: _baja ? .965 : 1,
        duration: const Duration(milliseconds: 90),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: _hoja(vale ? w.color : Tono.apagado, borde: w.elegida ? tintaA : w.color == Colors.white && vale ? Tono.linea : null, sombra: !vale || _baja || w.elegida ? 0 : 1.5, curva: curva),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(curva),
              onTap: w.alTocar,
              onHighlightChanged: (x) => setState(() => _baja = x),
              child: ConstrainedBox(constraints: BoxConstraints(minHeight: w.minimo, minWidth: w.minimo), child: Padding(padding: w.relleno, child: w.child)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un círculo con un trazo dentro: cerrar, volver, acercar.
Widget _redonda(String icono, String dice, VoidCallback? f, {Key? key, double tam = 48, Color color = Colors.white}) =>
    Tecla(key: key, dice: dice, minimo: tam, color: color, redonda: true, relleno: EdgeInsets.all((tam - 24) / 2), alTocar: f, child: Icono(icono));

/// El botón de siempre: una frase y, debajo, qué pasará.
class Boton extends StatelessWidget {
  const Boton(this.t, this.alTocar, {super.key, this.sub, this.fuerte = true, this.peligro = false, this.dibujo, this.aUnLado = false});
  final String t;
  final String? sub;
  final VoidCallback? alTocar;

  /// `aUnLado` pone la frase a la izquierda aunque vaya sola, para que una lista de respuestas quede alineada.
  final bool fuerte, peligro, aUnLado;
  final Widget? dibujo;
  @override
  Widget build(BuildContext context) {
    final vale = alTocar != null, letra = !vale ? Tono.letraApagada : peligro ? Colors.white : tintaA, centro = sub == null && dibujo == null && !aUnLado;
    final texto = Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: centro ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
      Text(t, textAlign: centro ? TextAlign.center : TextAlign.start, style: ax(Letra.boton, color: letra)),
      if (sub != null) Text(sub!, style: ax(Letra.nota, color: vale && !peligro ? (fuerte ? tintaA : Tono.letraSuave) : letra)),
    ]);
    return Tecla(
      alTocar: alTocar,
      minimo: 52,
      color: peligro ? rojoA : fuerte ? naranjaA : Colors.white,
      relleno: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: dibujo == null ? texto : Row(children: [dibujo!, const SizedBox(width: 14), Expanded(child: texto)]),
    );
  }
}

/// Una tarjeta blanca. `viva` es la que hay que mirar primero.
Widget _caja(List<Widget> l, {bool viva = false}) => Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: _hoja(Colors.white, borde: viva ? naranjaA : Tono.linea, curva: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l),
    );

/// Algo que se cuenta en una línea y se abre si interesa. Así cada panel cabe de un vistazo.
class _Pliego extends StatefulWidget {
  _Pliego(this.clave, this.titulo, this.resumen, this.dentro, {this.dibujo, this.viva = false, this.abierto = false, this.tono = pizarra}) : super(key: ValueKey('pliego_$clave'));
  final String clave, titulo, resumen;
  final List<Widget> dentro;
  final Widget? dibujo;
  final bool viva, abierto;

  /// El color del resumen: rojo o naranja si hay que mirarlo.
  final Color tono;
  @override
  State<_Pliego> createState() => _PliegoState();
}

class _PliegoState extends State<_Pliego> {
  late bool _abierto = widget.abierto;
  @override
  Widget build(BuildContext context) {
    final w = widget;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: _hoja(Colors.white, borde: w.viva ? naranjaA : Tono.linea, curva: 20),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
            button: true,
            expanded: _abierto,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey('abre_${w.clave}'),
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  toque();
                  setState(() => _abierto = !_abierto);
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                    child: Row(children: [
                      if (w.dibujo case final d?) ...[d, const SizedBox(width: 14)],
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(w.titulo, style: ax(Letra.boton)),
                          if (w.resumen.isNotEmpty) Text(w.resumen, style: ax(Letra.nota, color: w.tono)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(turns: _abierto ? .5 : 0, duration: const Duration(milliseconds: 200), child: const Icono('i_abre', 26)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          if (_abierto) Padding(padding: const EdgeInsets.fromLTRB(16, 2, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: w.dentro)),
        ]),
      ),
    );
  }
}

/// Un rótulo entre grupos.
Widget _rotulo(String t) => Padding(padding: const EdgeInsets.only(top: 24, bottom: 2), child: Text(t, style: ax(Letra.titulo, color: _naranja)));

/// Una barra que se llena, para contar de un vistazo.
Widget _barra(double x, {Color color = tintaA, double alto = 10}) => TweenAnimationBuilder<double>(
      tween: Tween(end: x.clamp(0, 1).toDouble()),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(height: alto, width: double.infinity, child: CustomPaint(painter: _BarraPintor(v, color))),
    );

class _BarraPintor extends CustomPainter {
  _BarraPintor(this.x, this.k);
  final double x;
  final Color k;
  @override
  bool shouldRepaint(_BarraPintor o) => o.x != x || o.k != k;
  @override
  void paint(Canvas c, Size s) {
    final r = Radius.circular(s.height / 2);
    c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, r), Paint()..color = papel2);
    if (x > 0) c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, max(s.height, s.width * x), s.height), r), Paint()..color = k);
  }
}

/// Una fila de opciones de las que solo vale una.
Widget _elige<T extends Enum>(List<(T, String)> l, T ahora, void Function(T) f) => Row(children: [
      for (final (i, (r, t)) in l.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Tecla(
            key: ValueKey('elige_${r.name}'),
            elegida: ahora == r,
            color: ahora == r ? salvia : Colors.white,
            relleno: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            alTocar: () {
              toque();
              f(r);
            },
            child: Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: ax(Letra.boton)))),
          ),
        ),
      ],
    ]);

/// Alguien en su marco redondo.
Widget _sello(Persona p, double tam, [Color fondo = salvia]) => Container(width: tam + 6, height: tam + 6, decoration: BoxDecoration(color: fondo, shape: BoxShape.circle), child: ClipOval(child: Retrato(p, tam + 6)));

/// Un dibujo sobre un trozo de color.
Widget _lamina(Widget dibujo, {double lado = 72, Color fondo = salvia}) => Container(width: lado, height: lado, padding: EdgeInsets.all(lado * .14), decoration: _hoja(fondo), child: FittedBox(child: dibujo));

/// Algo que se sube o se baja: qué es, cómo está y dos botones. Las claves acaban en `_menos` y `_mas`.
Widget _palanca(String clave, Widget dibujo, String titulo, String nota, int ahora, int tope, void Function(int) f, {Color tono = pizarra}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        dibujo,
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: ax(Letra.boton)),
            Text(nota, key: ValueKey('n_$clave'), style: ax(Letra.nota, color: tono)),
            const SizedBox(height: 5),
            ExcludeSemantics(
              child: Wrap(runSpacing: 3, children: [
                for (var i = 0; i < tope; i++) AnimatedContainer(duration: const Duration(milliseconds: 200), width: 20, height: 6, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: i < ahora ? naranjaA : papel2, borderRadius: BorderRadius.circular(3))),
              ]),
            ),
          ]),
        ),
        for (final (k, i, d, n) in [('menos', 'i_menos', 'Menos', ahora - 1), ('mas', 'i_mas', 'Más', ahora + 1)])
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: _redonda(i, '$d ${titulo.toLowerCase()}', n < 0 || n > tope ? null : () {
              toque();
              f(n);
            }, key: ValueKey('${clave}_$k')),
          ),
      ]),
    );

/// El dibujo de cada edificio. Las casas cambian al crecer; lo demás lleva sus puntos de nivel.
String _iconoDe(Edificio e, int nivel) => switch (e) {
      Edificio.hoguera => 'e_hoguera',
      Edificio.almacen => 'e_almacen',
      Edificio.tienda => 'e_tienda',
      Edificio.cabana => const ['e_cabana', 'm_casa', 'm_aldea'][(nivel - 1).clamp(0, 2)],
      Edificio.taller => 'i_oficio',
      Edificio.enfermeria => 'e_enfermeria',
      Edificio.escuela => 'e_escuela',
      Edificio.torre => 'e_torre',
      Edificio.huerto => 'e_huerto',
      Edificio.calabozo => 'cadena',
    };

/// Un edificio en su lámina, con un punto por nivel.
Widget _planoDe(Edificio e, [int nivel = 1, double lado = 80]) => Stack(alignment: Alignment.bottomCenter, children: [
      _lamina(Icono(_iconoDe(e, nivel), 56), lado: lado, fondo: Tono.inventos),
      if (nivel > 1) Positioned(bottom: 5, child: Row(children: [for (var i = 0; i < nivel; i++) Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: const BoxDecoration(color: _naranja, shape: BoxShape.circle))])),
    ]);

/// Un aviso redondo encima de algo.
Widget _punto([double tam = 12]) => Container(width: tam, height: tam, decoration: BoxDecoration(color: Tono.punto, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)));

typedef _Pinta = List<Widget> Function(BuildContext, VoidCallback);

/// Un panel: su nombre, su color y lo que lleva dentro.
class _Pagina {
  const _Pagina(this.titulo, this.pinta, {this.icono = 'i_libro', this.color = naranjaA});
  final String titulo, icono;
  final Color color;
  final _Pinta pinta;
}

/// Una hoja desde abajo, con su cabecera de color. `pinta` recibe cómo volver a dibujarla cuando algo cambia dentro.
Future<T?> _panel<T>(BuildContext context, String titulo, _Pinta pinta, {String icono = 'i_libro', Color color = Tono.crema}) => _paneles(context, [_Pagina(titulo, pinta, icono: icono, color: color)]);

/// Lo mismo con varias páginas, y sus pestañas arriba.
Future<T?> _paneles<T>(BuildContext context, List<_Pagina> l) {
  var cual = 0;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: papel,
    barrierColor: Tono.telon,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    clipBehavior: Clip.antiAlias,
    constraints: const BoxConstraints(maxWidth: 700),
    builder: (_) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: StatefulBuilder(builder: (x, pon) {
        final p = l[cual];
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(x).height * .88),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.color, Color.lerp(p.color, papel, .75)!])),
              child: Row(children: [
                Icono(p.icono, 38),
                const SizedBox(width: 12),
                Expanded(child: Text(p.titulo, style: ax(Letra.cabecera))),
                const SizedBox(width: 8),
                _redonda('i_cierra', 'Cerrar', () => Navigator.pop(x), key: const ValueKey('cierra')),
              ]),
            ),
            if (l.length > 1)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(4),
                decoration: _hoja(papel2, curva: 20),
                child: Row(children: [
                  for (final (i, q) in l.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == cual,
                        child: GestureDetector(
                          key: ValueKey('pagina$i'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            toque();
                            pon(() => cual = i);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            constraints: const BoxConstraints(minHeight: 46),
                            alignment: Alignment.center,
                            decoration: _hoja(i == cual ? Colors.white : papel2, sombra: i == cual ? 1 : 0, curva: 16),
                            child: Text(q.titulo, style: ax(Letra.boton, color: i == cual ? tintaA : Tono.letraSuave)),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            Flexible(child: SingleChildScrollView(key: ValueKey(cual), padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: p.pinta(x, () => pon(() {}))))),
          ]),
        );
      }),
    ),
  );
}

/// Un aviso corto, encima de todo.
Widget _dicho(String t) => _Entra(key: ValueKey(t), child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: _hoja(Tono.crema), child: Text(t, key: const ValueKey('dicho'), style: ax(Letra.boton))));

/// Lo que dice alguien: un bocadillo con su rabillo, y las letras que van saliendo. Se toca para verlo entero.
class _Bocadillo extends StatefulWidget {
  const _Bocadillo(this.t, {super.key, this.rabo = 66});
  final String t;
  final double rabo;
  @override
  State<_Bocadillo> createState() => _BocadilloState();
}

class _BocadilloState extends State<_Bocadillo> with SingleTickerProviderStateMixin {
  late final AnimationController _sale = AnimationController(vsync: this, duration: Duration(milliseconds: 240 + widget.t.length * 16));
  bool _puesto = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_puesto) return;
    _puesto = true;
    MediaQuery.disableAnimationsOf(context) ? _sale.value = 1 : _sale.forward();
  }

  @override
  void dispose() {
    _sale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return _Entra(
      child: GestureDetector(
        onTap: () => _sale.value = 1,
        excludeFromSemantics: true,
        child: Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: ShapeDecoration(color: Colors.white, shape: _Globo(w.rabo), shadows: const [BoxShadow(color: Color(0x2616264A), blurRadius: 12, offset: Offset(0, 3))]),
          child: AnimatedBuilder(
            animation: _sale,
            builder: (_, _) {
              final n = (w.t.length * _sale.value).round();
              return Text.rich(TextSpan(children: [TextSpan(text: w.t.substring(0, n)), if (n < w.t.length) TextSpan(text: w.t.substring(n), style: const TextStyle(color: Color(0x00000000)))]), style: ax(17));
            },
          ),
        ),
      ),
    );
  }
}

/// La forma del bocadillo. El rabillo sale por arriba, hacia quien habla.
class _Globo extends ShapeBorder {
  const _Globo(this.rabo);
  final double rabo;
  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final x = rect.left + rabo;
    return Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20)))
      ..moveTo(x - 12, rect.top + 1)
      ..quadraticBezierTo(x - 4, rect.top - 4, x - 3, rect.top - 13)
      ..quadraticBezierTo(x + 5, rect.top - 4, x + 12, rect.top + 1)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}
  @override
  ShapeBorder scale(double t) => this;
}
