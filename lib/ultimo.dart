import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'memoria.dart';
import 'ultimo_reglas.dart';

const _reglas = [
  'Entraron de uno en uno. Quien entró en último lugar es culpable y siempre miente.',
  'Los demás dicen la verdad.',
  'Lleva cada cara a su carta, en el orden en que entraron, y pulsa Resolver.',
  'Fallar o destapar una carta cuesta una estrella.',
];
const _negro = Color(0xFF000000), _rosado = Color(0xFFFF8B82), _rojoTinta = Color(0xFFD0302A);

/// Carta blanca con su puesto. Vacía enseña el dorso rayado; la última es la del culpable.
class CartaPuesto extends StatelessWidget {
  const CartaPuesto({super.key, required this.puesto, required this.ultima, required this.ancho, this.personaje, this.fija = false, this.encima = false, this.descubierta = false});
  final int puesto;
  final bool ultima, fija, encima, descubierta;
  final double ancho;
  final int? personaje;

  @override
  Widget build(BuildContext context) {
    final roja = descubierta && ultima, color = roja ? Colors.white : (ultima ? _rojoTinta : tinta);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: ancho,
      height: ancho * 1.5,
      transform: Matrix4.translationValues(0, encima ? -8 : 0, 0),
      decoration: BoxDecoration(
        color: roja ? _rojoTinta : const Color(0xFFFBFAF7),
        borderRadius: BorderRadius.circular(ancho * .22),
        border: encima ? Border.all(color: amarillo, width: 4) : null,
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 12, offset: Offset(-3, 0))],
      ),
      padding: EdgeInsets.all(ancho * .11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${puesto + 1}', textScaler: TextScaler.noScaling, style: titular(ancho * .34, color: color).copyWith(height: 1)),
          if (fija) Icon(Icons.lock, size: ancho * .22, color: color),
        ]),
        const Spacer(),
        Center(
          child: SizedBox.square(
            dimension: ancho * .72,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (w, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: w),
              child: KeyedSubtree(key: ValueKey(personaje), child: personaje == null ? CustomPaint(painter: Rayado(ultima ? _rojoTinta : tinta), child: const SizedBox.expand()) : dibujo(caras[personaje!], ancho * .72)),
            ),
          ),
        ),
      ]),
    );
  }
}

class Ultimo extends StatefulWidget {
  const Ultimo(this.casos, this.i, this.memoria, {super.key});
  final List<Caso> casos;
  final int i;
  final Memoria memoria;
  @override
  State<Ultimo> createState() => _UltimoState();
}

class _UltimoState extends State<Ultimo> {
  late final Caso caso = widget.casos[widget.i];

  /// Quién está en cada carta.
  late final List<int?> sitios = List.filled(caso.n, null);
  final fijas = <int>{}, malas = <int>{};
  int? elegida;
  int estrellas = 3;
  bool _seguro = false;

  /// Cartas ya descubiertas al resolver: -1 mientras se juega.
  int descubiertas = -1;

  bool get _jugando => descubiertas < 0;
  bool get _fin => descubiertas == caso.n;
  String nombre(int p) => nombres[caso.quienes[p]];

  void _limpia() {
    malas.clear();
    _seguro = false;
  }

  void _coloca(int p, int s) {
    final antes = sitios.indexOf(p), otro = sitios[s];
    if (antes >= 0) sitios[antes] = otro;
    sitios[s] = p;
    elegida = null;
    _limpia();
  }

  void _pon(int p, int s) {
    if (!_jugando || fijas.contains(s) || fijas.contains(sitios.indexOf(p))) return;
    toque('nota$s');
    setState(() => _coloca(p, s));
  }

  void _tocaCarta(int s) {
    if (!_jugando || fijas.contains(s)) return;
    if (elegida case final p?) return _pon(p, s);
    if (sitios[s] == null) return;
    toque('carta');
    setState(() {
      sitios[s] = null;
      _limpia();
    });
  }

  /// Enseña una carta a cambio de una estrella. Pide un segundo toque.
  void _destapa() {
    if (!_seguro) return setState(() => _seguro = true);
    toque('encaja');
    setState(() {
      // La del culpable no se destapa nunca: sería regalar el caso.
      final s = [for (var x = 0; x < caso.n; x++) if (!fijas.contains(x)) x].first;
      _coloca(caso.orden.indexOf(s), s);
      fijas.add(s);
      estrellas = (estrellas - 1).clamp(1, 3);
    });
  }

  Future<void> _resuelve() async {
    final f = caso.fallos([for (var p = 0; p < caso.n; p++) sitios.indexOf(p)]);
    if (f.isNotEmpty) {
      golpe('peligro');
      return setState(() {
        _limpia();
        malas.addAll(f);
        estrellas = (estrellas - 1).clamp(1, 3);
      });
    }
    widget.memoria.gana('ultimo', widget.i, estrellas);
    setState(() {
      _limpia();
      elegida = null;
      descubiertas = 0;
    });
    // La noche se repasa carta a carta hasta llegar al culpable.
    for (var x = 0; x < caso.n; x++) {
      final ultima = x == caso.n - 1;
      await Future<void>.delayed(Duration(milliseconds: ultima ? 800 : 380));
      if (!mounted) return;
      setState(() => descubiertas = x + 1);
      ultima ? golpe('campana') : toque('nota$x');
    }
  }

  @override
  Widget build(BuildContext context) {
    final listo = _jugando && !sitios.contains(null) && malas.isEmpty, ultimo = widget.i + 1 == widget.casos.length;
    return Pantalla(
      titulo: 'Caso ${widget.i + 1}',
      fondo: _negro,
      reglas: _reglas,
      extra: Estrellas(estrellas),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Column(children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, k) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: k.maxHeight),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(caso.pregunta, textAlign: TextAlign.center, style: titular(25))),
                    _cartas(k.maxWidth),
                    Padding(padding: const EdgeInsets.only(top: 10, bottom: 10), child: _fin ? _confesion() : _frases()),
                  ]),
                ),
              ),
            ),
          ),
          if (_fin)
            Boton(ultimo ? 'Volver a los casos' : 'Siguiente caso', key: const ValueKey('siguiente'), color: amarillo, () => ultimo ? Navigator.pop(context) : Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => Ultimo(widget.casos, widget.i + 1, widget.memoria))))
          else
            Row(children: [
              Expanded(child: Boton(_seguro ? '¿Seguro? Cuesta 1' : 'Destapar', _jugando && fijas.length < caso.n - 1 ? _destapa : null, key: const ValueKey('destapar'))),
              const SizedBox(width: 12),
              Expanded(child: Boton('Resolver', listo ? _resuelve : null, key: const ValueKey('resolver'), color: amarillo)),
            ]),
        ]),
      ),
    );
  }

  Widget _cartas(double w) {
    final n = caso.n, ancho = (w / (n - (n - 1) * .12)).clamp(0.0, 104.0), paso = ancho * .88, total = ancho + paso * (n - 1);
    return Column(children: [
      SizedBox(
        width: total,
        height: ancho * 1.5 + 8,
        child: Stack(clipBehavior: Clip.none, children: [
          for (var s = 0; s < n; s++)
            Positioned(
              left: s * paso,
              top: 8,
              child: DragTarget<int>(
                key: ValueKey('carta$s'),
                onWillAcceptWithDetails: (_) => _jugando && !fijas.contains(s),
                onAcceptWithDetails: (d) => _pon(d.data, s),
                builder: (_, encima, _) {
                  final p = sitios[s];
                  final carta = AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: _jugando || s < descubiertas ? 1 : .35,
                    child: CartaPuesto(puesto: s, ultima: s == n - 1, ancho: ancho, personaje: p == null ? null : caso.quienes[p], fija: fijas.contains(s), encima: encima.isNotEmpty, descubierta: _fin),
                  );
                  return Semantics(
                    button: true,
                    label: 'Puesto ${s + 1}${s == n - 1 ? ', culpable' : ''}: ${p == null ? 'vacío' : nombre(p)}',
                    child: GestureDetector(onTap: () => _tocaCarta(s), child: p == null || fijas.contains(s) || !_jugando ? carta : _mueve(p, carta)),
                  );
                },
              ),
            ),
        ]),
      ),
      SizedBox(
        width: total,
        child: Padding(padding: const EdgeInsets.only(top: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Primero', style: letra(14, color: tenue)), Text('Culpable', style: letra(14, color: _rosado))])),
      ),
    ]);
  }

  Widget _mueve(int p, Widget w) => Draggable<int>(
        data: p,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Transform.translate(offset: const Offset(-36, -66), child: dibujo(caras[caso.quienes[p]], 72)),
        childWhenDragging: Opacity(opacity: .3, child: w),
        onDragStarted: () => setState(() => elegida = null),
        child: w,
      );

  Widget _frases() {
    final aviso = malas.isNotEmpty ? (malas.length == 1 ? 'Con ese orden hay una frase que no cuadra' : 'Con ese orden hay ${malas.length} frases que no cuadran') : switch (widget.i) { 0 => 'Lleva cada cara a su carta. Quien va en la última es culpable y miente', 1 => 'Los demás siempre dicen la verdad', _ => null };
    return Column(children: [
      if (aviso != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(aviso, textAlign: TextAlign.center, style: letra(15, color: malas.isNotEmpty ? _rosado : amarillo, peso: FontWeight.w600))),
      for (var p = 0; p < caso.n; p++) _frase(p),
    ]);
  }

  Widget _frase(int p) {
    final s = sitios.indexOf(p), miente = s == caso.n - 1, si = elegida == p, fija = fijas.contains(s), c = dibujo(caras[caso.quienes[p]], 46);
    return Semantics(
      selected: si,
      child: Material(
        color: si ? pizarra : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('persona$p'),
          borderRadius: BorderRadius.circular(16),
          onTap: _jugando && !fija ? () => setState(() => elegida = si ? null : p) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(children: [
              Opacity(opacity: s >= 0 && !si ? .45 : 1, child: fija || !_jugando ? c : _mueve(p, c)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text.rich(TextSpan(children: [TextSpan(text: nombre(p), style: letra(14, color: tenue)), if (miente) TextSpan(text: '  miente', style: letra(14, color: _rosado, peso: FontWeight.w700))])),
                  Text(caso.frases[p].texto(nombre), style: letra(17, color: miente ? _rosado : crema)),
                ]),
              ),
              if (malas.contains(p)) const Icon(Icons.close_rounded, color: _rosado, semanticLabel: 'No cuadra'),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _confesion() {
    final k = caso.culpable;
    return Column(children: [
      Rebote(child: dibujo(caras[caso.quienes[k]], 112)),
      const SizedBox(height: 10),
      Text('Culpable: ${nombre(k)}', textAlign: TextAlign.center, style: titular(26)),
      const SizedBox(height: 8),
      Text('«${caso.confesion}»', textAlign: TextAlign.center, style: letra(18)),
      const SizedBox(height: 12),
      Estrellas(estrellas, lado: 36),
    ]);
  }
}
