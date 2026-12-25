part of 'aldea.dart';

/// Las piezas de la interfaz de Empalizada, hechas con los materiales de `aldea_materiales.dart`: papel, tinta y un solo color, el naranja, para lo que toca hacer ahora.
///
/// Todos los paneles se montan con lo de aquí. Cambiar una pieza cambia el juego entero.

/// Papel, y las aguadas de siempre: el naranja de lo que hay que tocar y el verde de lo elegido.
const papel = Color(0xFFF8F4E8), papel2 = Color(0xFFE4DDCB), naranjaA = Color(0xFFFFAE2B), salvia = Color(0xFFCBDD83), _naranja = Color(0xFFA83A12);

/// Los demás tonos, con nombre de lo que significan. Ningún panel escribe un color a mano: se elige de aquí.
/// Cómo se usa cada uno está en `docs/empalizada-diseno.md`.
abstract final class Tono {
  // Fondos y líneas.
  static const clara = Color(0xFFFFFDF7), aviso = Color(0xFFFFE9B0), linea = Color(0xFFBDB6A6), apagado = Color(0xFFDDD8CC), letraApagada = Color(0xFF57524C), letraSuave = Color(0xFF45403C), sombra = Color(0xFFA9A2C6);
  // Lo que se pulsa, los aros y los fondos oscuros, con su letra.
  static const tabla = Color(0xFFFFFDF7), palo = Color(0xFF8C867C), tablero = Color(0xFF24212B), surco = Color(0xFFCFC8B8), crema = Color(0xFFFFF9EA), claraSuave = Color(0xFFD9D3C4), alerta = Color(0xFFFFB199);
  // La noche: mandos, telón y final triste.
  static const noche = Color(0xFF34406A), nocheClara = Color(0xFF232A4C), telon = Color(0x9916182A), punto = Color(0xFFF2473C);
  // El plano: tejados, copas, prado, calle, agua y rótulos.
  static const teja = Color(0xFFEB8560), pino = Color(0xFF6E9466), prado = Color(0xFFDDE5B4), calle = Color(0xFFD5D3D6), lago = Color(0xFF4F87A8), flor = Color(0xFFE6A8D7);
  // Lo que se cuenta.
  static const comida = Color(0xFFB04E10), madera = Color(0xFF2A6480), saber = Color(0xFF2F8C86), plan = rojoA, peligro = Color(0xFFE8876F);
  // El rotulador de cada panel.
  static const economia = Color(0xFFFFC94F), leyes = Color(0xFF9DC3E6), aldea = Color(0xFFF2A27F), inventos = Color(0xFF98D3C4), gente = Color(0xFFDDB2E0), diario = Color(0xFFE5CF9B);
}

/// Los cinco tamaños de letra. No hay más.
abstract final class Letra {
  static const nota = 13.5, texto = 15.0, boton = 16.0, titulo = 19.0, cabecera = 24.0;
}

/// La letra: la de delineante, a mano, para lo que se nombra, y Nunito para lo que se lee.
TextStyle ax(double t, {Color color = tintaA}) => t >= Letra.titulo
    ? TextStyle(fontFamily: 'Delineante', fontSize: t * 1.06, height: 1.18, color: color, fontWeight: FontWeight.w700)
    : TextStyle(fontFamily: 'Nunito', fontSize: t, height: 1.3, color: color, fontWeight: t >= Letra.boton ? FontWeight.w800 : FontWeight.w600, fontVariations: [FontVariation.weight(t >= Letra.boton ? 780 : 650)]);

const _curva = 18.0;

/// Un icono. Los de mandar (cerrar, volver, más…) son trazos; los de las cosas, dibujos de `assets/aldea`.
class Icono extends StatelessWidget {
  const Icono(this.n, [this.tam = 24, this.color = tintaA, Key? key]) : super(key: key);

  /// El nombre, sin más, es de `assets/aldea`. Con `valle/` delante, una pieza del mapa.
  final String n;
  final double tam;

  /// El de los trazos.
  final Color color;
  static const _trazos = {
    'i_cierra': Icons.close_rounded, 'i_atras': Icons.arrow_back_rounded, 'i_abre': Icons.expand_more_rounded, 'i_mas': Icons.add_rounded, 'i_menos': Icons.remove_rounded, //
    'i_centro': Icons.my_location_rounded, 'i_lista': Icons.menu_rounded, 'i_ayuda': Icons.question_mark_rounded, 'i_ritmo0': Icons.pause_rounded, 'i_ritmo1': Icons.play_arrow_rounded, 'i_ritmo2': Icons.fast_forward_rounded, 'i_hecho': Icons.check_rounded,
  };
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: caritas.containsKey(n)
            ? CustomPaint(size: Size.square(tam), painter: CaritaPintor(n))
            : _trazos[n] != null
            ? Icon(_trazos[n], size: tam, color: color, shadows: [for (final d in const [Offset(.5, 0), Offset(-.5, 0), Offset(0, .5), Offset(0, -.5)]) Shadow(color: color, offset: d)])
            : Image.asset('assets/${n.contains('/') ? n : 'aldea/$n'}.webp', width: tam, height: tam, fit: BoxFit.contain, filterQuality: FilterQuality.medium, cacheWidth: (tam * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1, 256)),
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
  const Tecla({super.key, required this.child, required this.alTocar, this.color = Tono.tabla, this.dice, this.elegida = false, this.relleno = const EdgeInsets.symmetric(horizontal: 12, vertical: 8), this.minimo = 48, this.redonda = false});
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
    final w = widget, vale = w.alTocar != null, curva = w.redonda ? w.minimo / 2 : 8.0;
    return Semantics(
      button: true,
      enabled: vale,
      selected: w.elegida ? true : null,
      label: w.dice,
      child: AnimatedScale(
        scale: _baja ? .965 : 1,
        duration: const Duration(milliseconds: 90),
        child: DecoratedBox(
          decoration: w.redonda ? _Materia(_De.disco, vale ? w.color : Tono.apagado, sombra: _baja ? 0 : 1) : _tablero(vale ? w.color : Tono.apagado, sombra: _baja ? 0 : 1, elegida: w.elegida, veta: '${w.key}'.codeUnits.fold(7, (n, x) => (n * 31 + x) % 9973)),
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
Widget _redonda(String icono, String dice, VoidCallback? f, {Key? key, double tam = 48, Color color = Tono.tabla}) =>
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
      color: peligro ? rojoA : fuerte ? naranjaA : Tono.tabla,
      relleno: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: dibujo == null ? texto : Row(children: [dibujo!, const SizedBox(width: 14), Expanded(child: texto)]),
    );
  }
}

/// Una hoja clara encima del papel. `viva` es la que hay que mirar primero.
Widget _caja(List<Widget> l, {bool viva = false}) => Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: _hoja(Tono.clara, borde: viva ? naranjaA : null, curva: 20),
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
      decoration: _hoja(Tono.clara, borde: w.viva ? naranjaA : null, curva: 20),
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
                  _toque();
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
    final h = s.height, r = Radius.circular(h / 2), caja = RRect.fromRectAndRadius(Offset.zero & s, r);
    c
      ..drawRRect(caja, Paint()..color = Tono.surco)
      ..save()
      ..clipRRect(caja);
    if (x > 0) {
      final w = max(h, s.width * x);
      c
        ..drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = k)
        ..drawRect(Rect.fromLTWH(0, 0, w, h * .36), Paint()..color = const Color(0x59FFF4DA))
        ..drawRect(Rect.fromLTWH(w - .8, 0, 1.6, h), Paint()..color = tinta);
    }
    c
      ..restore()
      ..drawRRect(caja.deflate(.7), _linea(1.5));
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
            color: ahora == r ? salvia : Tono.tabla,
            relleno: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            alTocar: () {
              _toque();
              f(r);
            },
            child: Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: ax(Letra.boton)))),
          ),
        ),
      ],
    ]);

/// Botones en dos columnas, iguales de altos por parejas. Con la letra muy grande, en una sola.
Widget _deDosEnDos(List<Widget> l) => Builder(builder: (x) {
      final n = MediaQuery.textScalerOf(x).scale(1) > 1.2 ? 1 : 2;
      return Column(children: [
        for (var i = 0; i < l.length; i += n)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var k = i; k < i + n; k++) ...[if (k > i) const SizedBox(width: 6), Expanded(child: k < l.length ? l[k] : const SizedBox())],
              ]),
            ),
          ),
      ]);
    });

/// Alguien en su marco redondo.
Widget _sello(Persona p, double tam, {Color fondo = salvia, Cara? cara, bool vivo = false}) => _anilla(tam + 6, fondo, Retrato(p, tam + 6, cara: cara, vivo: vivo));

/// Lo mismo, con su figura en píxel: se ve el oficio de un vistazo. Para los avisos y las listas; la cara queda para hablar.
Widget _figura(Persona p, double tam, {Color fondo = papel}) => _anilla(tam + 6, fondo, Muneco.de(p, tam + 6, busto: true));

/// Un aro de madera con algo dentro.
Widget _anilla(double lado, Color fondo, Widget w) => CustomPaint(
      foregroundPainter: _AnillaPintor(lado),
      child: Container(width: lado, height: lado, decoration: BoxDecoration(color: fondo, shape: BoxShape.circle), child: ClipOval(child: w)),
    );

class _AnillaPintor extends CustomPainter {
  const _AnillaPintor(this.lado);
  final double lado;
  @override
  bool shouldRepaint(_AnillaPintor o) => o.lado != lado;
  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), g = 1.5 + lado * .03, r = lado / 2 - g / 2 - .7, caja = Rect.fromCircle(center: o, radius: r);
    c
      ..drawCircle(o, r, _linea(g + 2.6))
      ..drawCircle(o, r, _linea(g, Tono.palo))
      ..drawArc(caja, -pi * .55, pi * .6, false, _linea(g, Tono.tabla)..strokeCap = StrokeCap.butt)
      ..drawArc(caja, pi * .45, pi * .6, false, _linea(g, Tono.tablero)..strokeCap = StrokeCap.butt);
  }
}

/// Un dibujo sobre un trozo de color.
Widget _lamina(Widget dibujo, {double lado = 72, Color fondo = salvia, double aire = .14}) => Container(width: lado, height: lado, padding: EdgeInsets.all(lado * aire), decoration: _hoja(fondo), child: FittedBox(child: dibujo));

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
                for (var i = 0; i < tope; i++) AnimatedContainer(duration: const Duration(milliseconds: 200), width: 20, height: 8, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: i < ahora ? naranjaA : papel2, borderRadius: BorderRadius.circular(3), border: Border.all(color: tinta, width: 1.3))),
              ]),
            ),
          ]),
        ),
        for (final (k, i, d, n) in [('menos', 'i_menos', 'Menos', ahora - 1), ('mas', 'i_mas', 'Más', ahora + 1)])
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: _redonda(i, '$d ${titulo.toLowerCase()}', n < 0 || n > tope ? null : () {
              _toque();
              f(n);
            }, key: ValueKey('${clave}_$k')),
          ),
      ]),
    );

/// El dibujo de cada edificio: el mismo que se ve en el mapa, desde arriba.
String _iconoDe(Edificio e, int nivel) => switch (e) {
      Edificio.hoguera => 'valle/hoguera1',
      Edificio.tienda => 'valle/tienda0',
      Edificio.cabana => 'valle/cabana${nivel.clamp(1, 3)}0',
      Edificio.calabozo => 'valle/calabozo1',
      _ => 'valle/${e.name}${nivel.clamp(1, 3)}',
    };

/// Un edificio en su lámina, con un punto por nivel.
Widget _planoDe(Edificio e, [int nivel = 1, double lado = 80]) => Stack(alignment: Alignment.bottomCenter, children: [
      _lamina(Icono(_iconoDe(e, nivel), 72), lado: lado, aire: .06),
      if (nivel > 1) Positioned(bottom: 5, child: Row(children: [for (var i = 0; i < nivel; i++) Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: const BoxDecoration(color: _naranja, shape: BoxShape.circle))])),
    ]);

/// Un aviso redondo encima de algo.
Widget _punto([double tam = 12]) => Container(width: tam, height: tam, decoration: BoxDecoration(color: Tono.punto, shape: BoxShape.circle, border: Border.all(color: tinta, width: 2)));

typedef _Pinta = List<Widget> Function(BuildContext, VoidCallback);

/// Un panel: su nombre, su color y lo que lleva dentro.
class _Pagina {
  const _Pagina(this.titulo, this.pinta, {this.icono = 'i_libro', this.color = naranjaA});
  final String titulo, icono;
  final Color color;
  final _Pinta pinta;
}

/// Un panel desde abajo: la fila de casitas, su nombre con rotulador y el papel. `pinta` recibe cómo volver a dibujarla cuando algo cambia dentro.
Future<T?> _panel<T>(BuildContext context, String titulo, _Pinta pinta, {String icono = 'i_libro', Color color = Tono.diario}) => _paneles(context, [_Pagina(titulo, pinta, icono: icono, color: color)]);

/// Lo mismo con varias páginas, y sus pestañas arriba.
Future<T?> _paneles<T>(BuildContext context, List<_Pagina> l) {
  var cual = 0;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Tono.telon,
    constraints: const BoxConstraints(maxWidth: 700),
    builder: (_) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: StatefulBuilder(builder: (x, pon) {
        final p = l[cual];
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(x).height * .88),
          child: Stack(children: [
            Positioned.fill(top: _Filo.alto, child: DecoratedBox(decoration: _hoja(papel, curva: 0))),
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: _Filo.alto - 7),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 14, 4),
              child: Row(children: [
                Icono(p.icono, 42),
                const SizedBox(width: 12),
                Expanded(child: Align(alignment: Alignment.centerLeft, child: CustomPaint(painter: _Rotulador(p.color), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: Text(p.titulo, style: ax(Letra.cabecera)))))),
                const SizedBox(width: 8),
                _redonda('i_cierra', 'Cerrar', () => Navigator.pop(x), key: const ValueKey('cierra')),
              ]),
            ),
            if (l.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(children: [
                  for (final (i, q) in l.indexed)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                        child: Tecla(
                          key: ValueKey('pagina$i'),
                          elegida: i == cual,
                          color: i == cual ? salvia : Tono.tabla,
                          alTocar: () {
                            _toque();
                            pon(() => cual = i);
                          },
                          child: Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: Text(q.titulo, style: ax(Letra.boton)))),
                        ),
                      ),
                    ),
                ]),
              ),
            Flexible(child: SingleChildScrollView(key: ValueKey(cual), padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: p.pinta(x, () => pon(() {}))))),
            ]),
            const Positioned(left: 0, right: 0, top: 0, child: IgnorePointer(child: _Filo())),
          ]),
        );
      }),
    ),
  );
}

/// Un aviso corto, encima de todo.
Widget _dicho(String t) => _Entra(key: ValueKey(t), child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: _hoja(Tono.aviso), child: Text(t, key: const ValueKey('dicho'), style: ax(Letra.boton))));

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
          decoration: ShapeDecoration(color: Tono.clara, shape: _Globo(w.rabo), shadows: const [BoxShadow(color: Tono.sombra, offset: Offset(-2.5, 3.5))]),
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
    return Path.combine(
        PathOperation.union,
        Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(16))),
        Path()
          ..moveTo(x - 12, rect.top + 2)
          ..quadraticBezierTo(x - 4, rect.top - 4, x - 3, rect.top - 13)
          ..quadraticBezierTo(x + 5, rect.top - 4, x + 12, rect.top + 2)
          ..close());
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) => canvas.drawPath(getOuterPath(rect), _linea(2.2));
  @override
  ShapeBorder scale(double t) => this;
}
