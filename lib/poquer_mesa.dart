part of 'poquer.dart';

// ---------------------------------------------------------------- Diseño

const _panel = Color(0xFF242328), _papel = Color(0xFFFBFBFB), _coral = Color(0xFFFA5548), _negro = Color(0xFF1D1D1F), _gris = Color(0xFF98989F), _limon = Color(0xFFF2F25E), _tenue = Color(0xC4FFFFFF);

/// Los tapetes: luz del centro, borde del fieltro, cuero y costura. El último es la mesa de siempre, sin nada.
enum Mantel {
  verde('Verde', Color(0xFF1F7A54), Color(0xFF0B3B29), Color(0xFF3A241A), Color(0xFFC9A45C)),
  noche('Noche', Color(0xFF2F4F9E), Color(0xFF111C44), Color(0xFF20222E), Color(0xFF8FA8E8)),
  vino('Vino', Color(0xFF95304A), Color(0xFF3F1021), Color(0xFF2B1A17), Color(0xFFD9A07A)),
  negra('Negra', Color(0xFF000000), Color(0xFF000000), Color(0xFF000000), Color(0xFF000000));

  const Mantel(this.nombre, this.luz, this.borde, this.cuero, this.hilo);
  final String nombre;
  final Color luz, borde, cuero, hilo;
}

TextStyle _l(double t, {Color c = Colors.white, FontWeight p = FontWeight.w400}) => TextStyle(fontFamily: 'Inter', fontSize: t, height: 1.2, color: c, fontWeight: p, letterSpacing: t < 20 ? .2 : 0, fontFeatures: const [FontFeature.tabularFigures()], decoration: TextDecoration.none);

Widget _cara(int n, double lado) => Image.asset('assets/caras/$n.webp', width: lado, height: lado, excludeFromSemantics: true, gaplessPlayback: true);
/// Las caras son `g`; lo que se lanza, `l`.
Widget _gesto(int n, double lado) => Image.asset(n < cuantasCarasGesto ? 'assets/caras/g$n.webp' : 'assets/caras/l${n - cuantasCarasGesto}.webp', width: lado, height: lado, excludeFromSemantics: true);
const _gestos = ['Risa', 'Aplomo', 'Duda', 'Susto', 'Llanto', 'Payaso', 'Aplauso', 'Fuego', 'Tomate', 'Rosa', 'Beso', 'Tarta', 'Agua', 'Corazón'];

const _formas = [
  'M21.0084 5.16227C18.1675 5.67067 15.9969 9.06675 15.9969 9.06675C15.9969 9.06675 13.8162 5.67067 10.9854 5.16227C3.97328 3.91162 1.08242 10.1547 2.25277 14.8015C3.98329 21.6648 12.3058 27.8164 15.0866 29.7178C15.6367 30.0941 16.357 30.0941 16.9171 29.7178C19.708 27.8164 28.0304 21.6648 29.7509 14.8015C30.9113 10.1547 28.0204 3.91162 21.0084 5.16227Z',
  'M28.6185 14.9654L18.9002 3.34952C17.3896 1.55016 14.6101 1.55016 13.0995 3.34952L3.38128 14.9654C0.168729 18.804 2.91803 24.6219 7.94331 24.6219C10.2696 24.6219 12.3845 23.2624 13.3513 21.1632L13.9958 19.7537V22.9225C13.9958 25.0218 12.3039 26.7212 10.1991 26.7612H10.1186C9.22229 26.7612 8.48711 27.4909 8.48711 28.3806C8.48711 29.2703 9.22229 30 10.1186 30H21.8912C22.7875 30 23.5227 29.2703 23.5227 28.3806C23.5227 27.4909 22.7875 26.7612 21.8912 26.7612H21.8107C19.7059 26.7212 18.014 25.0218 18.014 22.9225V19.7537L18.6585 21.1632C19.6152 23.2724 21.7301 24.6219 24.0665 24.6219C29.0817 24.6219 31.831 18.804 28.6185 14.9654Z',
  'M14.3784 2.77202L4.52279 14.5547C3.82574 15.3841 3.82574 16.6134 4.52279 17.4528L14.3784 29.2355C15.2303 30.2548 16.7697 30.2548 17.6216 29.2355L27.4772 17.4528C28.1743 16.6234 28.1743 15.3941 27.4772 14.5547L17.6216 2.77202C16.7697 1.74266 15.2303 1.74266 14.3784 2.77202Z',
  'M23.6195 23.4264C27.0671 23.2563 29.8619 20.4848 29.9945 17.1029C30.1475 13.3309 27.0773 10.2292 23.2727 10.2292H23.2625C22.8851 10.2292 22.6097 9.90902 22.6607 9.54883C22.7219 9.1386 22.7423 8.71835 22.7219 8.27811C22.5485 4.87625 19.723 2.13477 16.255 2.0047C12.4198 1.86462 9.26794 4.87626 9.26794 8.59829C9.26794 8.91847 9.28834 9.23866 9.33934 9.54883C9.39034 9.90902 9.09454 10.2092 8.73754 10.2092H8.72734C4.92271 10.2092 1.85248 13.3109 2.00548 17.0829C2.13808 20.4748 4.93291 23.2363 8.38053 23.4064C10.3798 23.5064 12.2056 22.746 13.501 21.4653C13.6744 21.2952 13.96 21.4153 13.96 21.6454V22.9061C13.96 25.0072 12.2464 26.7182 10.1043 26.7582H10.0737C9.16594 26.7582 8.38053 27.4586 8.36013 28.3491C8.33973 29.2596 9.09454 30 10.0125 30H21.9569C22.6709 30 23.3237 29.5598 23.5277 28.8994C23.8847 27.7788 23.0381 26.7582 21.9569 26.7582H21.8753C19.7434 26.7182 18.0196 25.0072 18.0196 22.9061V21.6454C18.0196 21.4053 18.3154 21.2952 18.4786 21.4653C19.8046 22.7661 21.6202 23.5265 23.6195 23.4264Z',
];
bool _esRojo(int c) => c % 4 == 0 || c % 4 == 2;
Widget _palo(int p, double lado) {
  final (a, b) = _esRojo(p) ? ('#FF6A5E', '#F54A40') : ('#4A494F', '#29282C');
  return SvgPicture.string('<svg viewBox="0 0 32 32" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="$a"/><stop offset="1" stop-color="$b"/></linearGradient></defs><path d="${_formas[p]}" fill="url(#g)"/></svg>', width: lado, height: lado, excludeFromSemantics: true);
}

String _leeCarta(int c) => '${const {'J': 'Jota', 'Q': 'Reina', 'K': 'Rey', 'A': 'As'}[valores[c ~/ 4]] ?? valores[c ~/ 4]} de ${nombresPalo[c % 4]}';

/// Una carta. `carta` negativa es el reverso. Las medidas salen del ancho.
class Naipe extends StatelessWidget {
  const Naipe(this.carta, {super.key, required this.ancho, required this.alto, this.sombra = false, this.apagada = false, this.abanico = false, this.marcada = false});
  final int carta;
  final double ancho, alto;

  /// En abanico solo asoma el borde izquierdo: el valor y el palo se pegan a él.
  final bool sombra, apagada, abanico;

  /// La que aconsejan tirar.
  final bool marcada;

  @override
  Widget build(BuildContext context) {
    final mano = ancho > 90, estrecha = abanico && !mano, mini = ancho < 40, r = mano ? 23.0 : ancho * .22, izq = mano ? 20.0 : ancho * (estrecha ? .09 : .2), lado = mano ? 26.5 : ancho * .29;
    return Semantics(
      label: carta < 0 ? 'Carta tapada' : _leeCarta(carta),
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: ancho,
        height: alto,
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(r), color: apagada ? const Color(0xA6000000) : const Color(0x00000000), border: Border.all(color: marcada ? _coral : const Color(0x00000000), width: marcada ? 3 : 0)),
        decoration: BoxDecoration(color: _papel, borderRadius: BorderRadius.circular(r), boxShadow: [if (sombra) BoxShadow(color: const Color(0x38000000), blurRadius: mano ? 24 : (mini ? 6 : 14), offset: Offset(mano ? -4 : -2, 0))]),
        child: carta < 0
            ? Padding(padding: EdgeInsets.all(ancho * .11), child: const CustomPaint(painter: _Rayas()))
            : Stack(children: [
                Positioned(left: izq - 1, top: mano ? 16 : alto * .1, child: Text(valores[carta ~/ 4], textScaler: TextScaler.noScaling, style: _l(mano ? 40 : ancho * .45, c: _esRojo(carta) ? _coral : _negro).copyWith(letterSpacing: carta ~/ 4 == 8 ? -ancho * .035 : 0))),
                Positioned(left: izq - 2, bottom: mano ? 19 : alto * .145, child: _palo(carta % 4, lado)),
              ]),
      ),
    );
  }
}

class _Rayas extends CustomPainter {
  const _Rayas();
  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    final paso = s.width / 4.05, p = Paint()
      ..color = _negro
      ..strokeWidth = max(1, s.width * .033);
    for (var x = paso * .7; x < s.width + s.height; x += paso) {
      c.drawLine(Offset(x, 0), Offset(x - s.height, s.height), p);
    }
  }

  @override
  bool shouldRepaint(_Rayas _) => false;
}

class _Tecla extends StatelessWidget {
  const _Tecla(this.t, this.alTocar, {super.key, this.alto = 52, this.clara = false, this.resalta = false});
  final String t;
  final VoidCallback? alTocar;
  final double alto;
  final bool clara;

  /// La que señala quien enseña.
  final bool resalta;
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: alTocar == null ? .38 : 1,
        child: Semantics(
          button: true,
          enabled: alTocar != null,
          label: t,
          excludeSemantics: true,
          onTap: alTocar,
          child: Material(
            color: clara ? _papel : _panel,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: resalta ? const BorderSide(color: _limon, width: 2) : BorderSide.none),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: alTocar,
              child: Container(
                constraints: BoxConstraints(minHeight: alto),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, maxLines: 1, style: _l(17, p: FontWeight.w600, c: clara ? _negro : Colors.white))),
              ),
            ),
          ),
        ),
      );
}

class _Numero extends StatelessWidget {
  const _Numero(this.n, this.estilo);
  final int n;
  final TextStyle estilo;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(end: n.toDouble()), duration: const Duration(milliseconds: 420), curve: Curves.easeOut, builder: (_, v, _) => Text('${v.round()}', maxLines: 1, style: estilo));
}

// ---------------------------------------------------------------- La mesa

/// La mesa tal y como la ve un asiento. Solo pinta lo que hay en la vista y avisa de lo que se toca.
class Tapete extends StatefulWidget {
  const Tapete({super.key, required this.v, required this.juega, required this.otraMano, required this.alVolver, required this.alMas, required this.alGesto, required this.cambia, required this.alTipo, this.gestos = const {}, this.aviso, this.ayuda = false, this.mantel = Mantel.verde, this.consejo, this.leccion, this.resalta, this.seguir = 'Siguiente mano', this.alLanzar, this.lanzados = const []});
  final Vista v;
  final void Function(String que, int n) juega;
  final void Function(List<int> cartas) cambia;
  final VoidCallback otraMano, alVolver, alMas, alGesto, alTipo;

  /// Gesto que enseña ahora cada asiento.
  final Map<int, int> gestos;
  final String? aviso;
  final bool ayuda;
  final Mantel mantel;

  /// Lo que aconseja la app en este turno, o lo que dice la maestra en una clase.
  final Consejo? consejo;
  final String? leccion;

  /// La tecla que hay que tocar en una clase: sigue, sube o fuera.
  final String? resalta;
  final String seguir;

  /// Se toca a otra persona para lanzarle algo; y lo que vuela ahora: (número, de quién, a quién, qué).
  final void Function(int asiento)? alLanzar;
  final List<(int, int, int, int)> lanzados;
  @override
  State<Tapete> createState() => _TapeteState();
}

class _TapeteState extends State<Tapete> {
  int? _sube;
  bool _abierto = false;
  double _dy = 0;

  /// Las cartas elegidas para tirar.
  final _tira = <int>{};
  String? _nota;

  Vista get v => widget.v;
  Sitio get yo => v.sitios[v.yo];
  bool get mio => v.turno == v.yo;
  bool get _tapadas => yo.cartas.any((c) => c < 0);
  Ayuda get _nivel => v.sitios[v.yo].ayuda;
  bool get _conMaestro => widget.leccion != null || _nivel != Ayuda.nada;

  /// Todo a la vista y cartas por salir: se juega el bote sin que nadie pueda hacer nada.
  bool get _tension => !v.fin && v.sitios.where((x) => x.ensena).length > 1;
  List<int> _vivo = const [];

  /// Las fichas que se mueven ahora: de dónde a dónde.
  var _fichas = <(Offset, Offset)>[];

  // Medidas de la mesa, sobre 330 puntos de ancho útil. Todo lo que vuela sale de aquí.
  double _h = 0;
  static const _arriba = 60.0, _filaAjena = 166.0, _filaMesa = 95.0 + 10 + 46;
  double get _abajo => _h - 214 - (_conMaestro ? 112 : 0);
  double get _centro => _arriba + _filaAjena + max(0, (_abajo - 10 - _arriba - _filaAjena - _filaMesa) / 2);
  Offset get _bote => Offset(165, _centro + 116);
  Offset _sitio(int i) {
    if (i == v.yo) return v.tipo.conMesa ? Offset(264, _h - 75) : Offset(45, _centro + 47);
    final n = v.sitios.length - 1, x = -8 + 346 * ((i - v.yo - 1) % v.sitios.length + .5) / n;
    return Offset(x, _arriba + 27 + _baja(x));
  }

  /// Quien está en la esquina se sienta un poco más abajo, siguiendo la curva.
  double _baja(double x) {
    final d = min(x + 22, 352 - x);
    return d >= 90 ? 0 : min(12, 90 - sqrt(8100 - (90 - d) * (90 - d)));
  }

  @override
  void initState() {
    super.initState();
    if (_tension) _vivo = enVivo(v, Random());
  }

  @override
  void didUpdateWidget(Tapete a) {
    super.didUpdateWidget(a);
    if (a.v.paso != v.paso) {
      _sube = null;
      _abierto = false;
      _dy = 0;
      _tira.clear();
      _nota = null;
      _vivo = _tension ? enVivo(v, Random()) : const [];
      _fichas = [
        if (a.v.mano == v.mano && a.v.sitios.length == v.sitios.length) ...[
          for (final (i, x) in v.sitios.indexed)
            if (x.apuesta == 0 && a.v.sitios[i].apuesta > 0 && !v.fin) (_sitio(i) + Offset(0, i == v.yo ? 40 : 88), _bote),
          if (v.fin && !a.v.fin)
            for (final (i, x) in v.sitios.indexed)
              if (x.gana > 0) (_bote, _sitio(i)),
        ],
      ];
    }
  }

  /// Lo que hay en juego: el bote y lo que cada cual tiene delante.
  int get _total => v.bote + v.sitios.fold(0, (n, x) => n + x.apuesta);

  int get _hasta => v.subida.isEmpty ? 0 : (_sube ?? v.subida[0]).clamp(v.subida[0], v.subida[1]);

  void _marca(int c) => setState(() {
        if (_tira.remove(c)) return;
        // Con una sola que tirar, tocar otra cambia de idea.
        if (v.tipo.tira.$2 == 1) _tira.clear();
        _tira.length < v.tipo.tira.$2 ? _tira.add(c) : _nota = 'Como mucho, ${v.tipo.tira.$2}';
      });

  void _noVa() {
    if (v.cambio) return setState(() => _dy = 0);
    if (!mio) return setState(() => _dy = 0);
    if (v.debe == 0) {
      return setState(() {
        _dy = 0;
        _nota = 'Puedes pasar sin pagar nada';
      });
    }
    widget.juega('fuera', 0);
  }

  String get _estado {
    if (widget.aviso != null) return widget.aviso!;
    if (_nota != null) return _nota!;
    if (mio && v.cambio) return v.tipo.conMesa ? 'Toca la carta que tiras' : 'Toca las que quieras cambiar, hasta ${v.tipo.tira.$2}';
    final s = v.sitios, ganan = [for (final (i, x) in s.indexed) if (x.gana > 0) i];
    if (v.fin && ganan.isNotEmpty) {
      final hay = v.comunes.length == 5 || !v.tipo.conMesa;
      String larga(int i) => s[i].ensena && hay ? ' con ${nombreLargo(v.tipo.fuerzaDe(s[i].cartas, v.comunes), corta: v.tipo == Tipo.corta).replaceFirstMapped(RegExp('^.'), (x) => x[0]!.toLowerCase())}' : '';
      if (ganan.length > 1) return 'Se reparten ${v.bote}: ${ganan.map((i) => i == v.yo && !v.corro ? 'tú' : s[i].nombre).join(' y ')}';
      final g = ganan.first;
      return g == v.yo && !v.corro ? 'Ganas ${s[g].gana}${larga(g)}' : '${s[g].nombre} gana ${s[g].gana}${larga(g)}';
    }
    if (_tension) return 'Todo dentro. A ver qué sale';
    if (mio && widget.ayuda) return v.debe > 0 ? 'Te toca. Seguir cuesta ${min(v.debe, yo.fichas)}' : 'Te toca. Pasar es gratis';
    if (v.ultimo case (final i, _, _)? when i != v.yo) return _jugada(v);
    if (v.mixta && v.ultimo == null && v.estrena) return 'Ahora, ${v.tipo.nombre}: ${v.tipo.lema.toLowerCase()}';
    if (v.estrena && v.ultimo == null && v.mano > 1) return 'Suben las ciegas: ${v.ciegas[0]} y ${v.ciegas[1]}';
    return mio ? 'Te toca' : '';
  }

  @override
  Widget build(BuildContext context) {
    final s = v.sitios, n = s.length, otros = [for (var k = 1; k < n; k++) (v.yo + k) % n];
    return MediaQuery.withNoTextScaling(
      child: ColoredBox(
        color: Colors.black,
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(builder: (context, k) {
            // Se dibuja sobre 390 puntos de ancho y se escala entero: así es igual en todos los móviles.
            final alto = (390 * k.maxHeight / k.maxWidth).clamp(735.0, 797.0), pie = alto > 770 ? 44.0 : 24.0;
            _h = alto - pie;
            final gano = v.fin && (yo.gana > 0 || v.corro);
            return Center(
              child: FittedBox(
                child: SizedBox(
                  width: 390,
                  height: alto,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(30, 0, 30, pie),
                    child: Stack(clipBehavior: Clip.none, children: [
                      if (widget.mantel != Mantel.negra)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 260),
                          left: -22,
                          right: -22,
                          top: _arriba + 27,
                          height: _abajo - _arriba - 27,
                          child: RepaintBoundary(child: TweenAnimationBuilder<double>(tween: Tween(end: _tension ? 1 : 0), duration: const Duration(milliseconds: 700), builder: (_, x, _) => CustomPaint(painter: _Fieltro(widget.mantel, x)))),
                        ),
                      SizedBox(
                        height: 60,
                        child: Row(children: [
                          Transform.translate(offset: const Offset(-13, 0), child: IconButton(key: const ValueKey('volver'), tooltip: 'Volver', onPressed: widget.alVolver, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 23))),
                          Expanded(
                            child: Center(
                              child: TextButton(key: const ValueKey('tipo'), onPressed: widget.alTipo, child: Text(v.mixta ? 'Mixta · ${v.tipo.nombre}' : v.tipo.nombre, maxLines: 1, style: _l(15, c: _tenue))),
                            ),
                          ),
                          Transform.translate(offset: const Offset(13, 0), child: IconButton(key: const ValueKey('mas'), tooltip: 'Más', onPressed: widget.alMas, icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 23))),
                        ]),
                      ),
                      for (final i in otros) Positioned(left: _sitio(i).dx - 173 / (n - 1), width: 346 / (n - 1), top: _sitio(i).dy - 27, height: _filaAjena, child: _otro(i, s[i])),
                      Positioned(left: 0, right: 0, top: _centro, child: v.tipo.conMesa ? _comunes() : SizedBox(height: 95, child: _yo(ancho: true))),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: _centro + 105,
                        height: 46,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: 320,
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Semantics(
                                label: 'Bote $_total',
                                excludeSemantics: true,
                                child: Row(mainAxisSize: MainAxisSize.min, children: [_Ficha(_total, 20), const SizedBox(width: 6), Text('Bote ', style: _l(15, c: _tenue)), _Numero(_total, _l(20, p: FontWeight.w600))]),
                              ),
                              const SizedBox(height: 3),
                              AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: Text(_estado, key: ValueKey(_estado), maxLines: 2, textAlign: TextAlign.center, style: _l(15, c: gano ? _limon : Colors.white))),
                            ]),
                          ),
                        ),
                      ),
                      if (_conMaestro) Positioned(left: -14, right: -14, bottom: 213, height: 102, child: _maestro()),
                      Positioned(left: 0, right: 0, bottom: 149, child: _teclas()),
                      Positioned(left: 0, right: 0, bottom: 0, height: 137, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_mano(), if (v.tipo.conMesa) _yo()])),
                      Positioned(left: -14, right: -14, bottom: 141, child: _cuanto()),
                      Positioned.fill(child: IgnorePointer(child: _efectos())),
                    ]),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  /// Fichas que van y vienen, cosas lanzadas y la fiesta de quien gana. Nada de esto se puede tocar.
  Widget _efectos() {
    final ganan = [for (final (i, x) in v.sitios.indexed) if (x.gana > 0) i], hay = v.comunes.length == 5 || !v.tipo.conMesa;
    final t = v.fin && ganan.isNotEmpty && hay && v.sitios[ganan.first].ensena ? tipoDeMano(v.tipo.fuerzaDe(v.sitios[ganan.first].cartas, v.comunes)) : 0;
    return Stack(clipBehavior: Clip.none, children: [
      if (_fichas.isNotEmpty) Positioned.fill(child: _Vuelo(_fichas, key: ValueKey('fichas${v.paso}'))),
      if (v.fin && (ganan.contains(v.yo) || v.corro)) Positioned.fill(child: _Fiesta(_sitio(ganan.first), key: ValueKey('fiesta${v.mano}'), fuerza: t)),
      if (v.fin && t >= 4) Positioned(left: -20, right: -20, top: _centro - 6, child: _Cartel('¡${(v.tipo == Tipo.corta ? manosCorta : manos)[t]}!', key: ValueKey('cartel${v.mano}'))),
      for (final (id, de, a, q) in widget.lanzados)
        if (de < v.sitios.length && a < v.sitios.length) Positioned.fill(child: _Lanzado(_sitio(de), _sitio(a), q, key: ValueKey('lanzado$id'))),
    ]);
  }

  /// La tira de quien enseña: qué llevas, cuánto ganarías y qué haría.
  Widget _maestro() {
    final c = widget.consejo, l = widget.leccion;
    final porque = v.fin ? explica(v) : '';
    final (String arriba, String abajo) = l != null
        ? ('', l)
        : v.fin
            ? ('', porque.isEmpty ? 'Nadie ha enseñado: el resto no ha querido pagar.' : porque)
            : yo.fuera
                ? ('No vas en esta mano', 'Mira quién sube y qué enseña al final. Así se aprende a leer a la gente.')
                : yo.cartas.isEmpty || _tapadas || c == null
                    ? ('', _tension ? 'El número de cada cual es cuántas veces de cada cien ganaría desde aquí.' : 'Mira qué hacen los demás. Quien sube suele llevar algo.')
                    : (
                        c.mano,
                        !mio
                            ? c.espera
                            : _nivel == Ayuda.pistas
                                ? (c.espera.isNotEmpty ? c.espera : v.debe > 0 ? 'Pones ${v.debe} para ganar ${v.bote + v.sitios.fold(0, (n, x) => n + x.apuesta)}.' : 'Pasar es gratis.')
                                : '${switch (c.que) { 'sube' => 'Yo subiría', 'fuera' => 'Yo no iría', 'cambia' => 'Consejo', _ => v.debe > 0 ? 'Yo igualaría' : 'Yo pasaría' }}. ${c.porque}${c.que != 'cambia' && c.espera.isNotEmpty && c.porque.length < 75 ? ' ${c.espera}' : ''}',
                      );
    return Semantics(
      liveRegion: true,
      container: true,
      label: '$arriba${c != null && arriba == c.mano ? ', gana ${c.de100} de cada 100' : ''}. $abajo',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
        decoration: BoxDecoration(color: const Color(0xFF17171B), borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          l != null ? _cara(caraMaestra, 46) : Image.asset('assets/caras/luz.webp', width: 34, height: 34, excludeFromSemantics: true),
          const SizedBox(width: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              layoutBuilder: (a, l) => Stack(alignment: Alignment.centerLeft, children: [...l, ?a]),
              child: FittedBox(
                key: ValueKey('$arriba$abajo'),
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: l != null ? 278 : 290,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    if (arriba.isNotEmpty)
                      Row(children: [
                        Expanded(child: Text(arriba, key: const ValueKey('llevas'), style: _l(15, p: FontWeight.w600))),
                        if (c != null && !yo.fuera) Text('Ganas ${c.de100} de 100', style: _l(14.5, c: _tenue)),
                      ]),
                    if (arriba.isNotEmpty && c != null && !yo.fuera)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: ClipRRect(borderRadius: BorderRadius.circular(3), child: SizedBox(height: 5, width: 290, child: TweenAnimationBuilder<double>(tween: Tween(end: c.de100 / 100), duration: const Duration(milliseconds: 500), curve: Curves.easeOut, builder: (_, x, _) => LinearProgressIndicator(value: x, backgroundColor: _panel, color: x < .34 ? _coral : (x < .6 ? _limon : const Color(0xFF6FD08C)))))),
                      ),
                    if (abajo.isNotEmpty) Text(abajo, key: const ValueKey('dice'), style: _l(14.5, c: l != null ? Colors.white : _tenue)),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _otro(int i, Sitio x) {
    final turno = v.turno == i, gana = x.gana > 0, sin = x.fichas == 0 && !x.juega;
    return GestureDetector(
      key: ValueKey('otro$i'),
      behavior: HitTestBehavior.opaque,
      onTap: widget.alLanzar == null ? null : () => widget.alLanzar!(i),
      child: Semantics(
      container: true,
      label: [x.nombre, if (sin) 'sin fichas' else '${x.fichas} fichas', if (x.apuesta > 0) 'apuesta ${x.apuesta}', if (x.fuera) 'no va', if (v.boton == i) 'reparte', if (turno) 'le toca'].join(', '),
      child: ExcludeSemantics(
        excluding: !x.ensena,
        child: Column(children: [
          SizedBox(
            width: 58,
            height: 54,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              if (turno) Positioned.fill(child: _Plazo(v.plazo, key: ValueKey('plazo${v.paso}'))),
              AnimatedOpacity(duration: const Duration(milliseconds: 250), opacity: x.fuera || sin || x.ausente ? .32 : 1, child: _cara(x.cara, 45)),
              if (v.boton == i) const Positioned(right: 2, bottom: -1, child: _Reparte()),
              if (widget.gestos[i] case final g?) Positioned(top: -14, child: _Salta(key: ValueKey('g$i$g'), child: _gesto(g, 44))),
            ]),
          ),
          const SizedBox(height: 5),
          Text(x.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: _l(14.5, c: turno ? Colors.white : _tenue, p: turno ? FontWeight.w600 : FontWeight.w400)),
          const SizedBox(height: 1),
          sin ? Text('Fuera', style: _l(14.5, c: _tenue)) : _Numero(x.fichas, _l(16, c: gana ? _limon : Colors.white, p: FontWeight.w600)),
          const SizedBox(height: 6),
          SizedBox(
            height: 60,
            child: OverflowBox(
              maxHeight: 64,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .9), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)), child: w)),
                child: x.ensena
                    ? Column(key: const ValueKey('cartas'), children: [
                        SizedBox(width: x.cartas.length > 2 ? 68 : 57, height: 42, child: Stack(children: [for (final (k, c) in x.cartas.indexed) Positioned(left: k * (x.cartas.length > 2 ? 37 / (x.cartas.length - 1) : 26.0), child: Naipe(c, ancho: 31, alto: 42, abanico: x.cartas.length > 2, sombra: k > 0, apagada: v.fin && v.brillan.isNotEmpty && !v.brillan.contains(c)))])),
                        const SizedBox(height: 3),
                        SizedBox(width: 68, height: 18, child: FittedBox(fit: BoxFit.scaleDown, child: Text(i < _vivo.length && _vivo[i] >= 0 ? '${_vivo[i]} %' : x.mano, style: _l(14.5, c: gana || _tension ? _limon : _tenue, p: _tension ? FontWeight.w600 : FontWeight.w400)))),
                      ])
                    : x.apuesta > 0
                        ? _Apuesta(x.apuesta, key: ValueKey(x.apuesta))
                        : const SizedBox(key: ValueKey('nada')),
              ),
            ),
          ),
        ]),
      ),
      ),
    );
  }

  Widget _comunes() => SizedBox(
        height: 95,
        child: Stack(children: [
          for (var i = 0; i < 5; i++)
            Positioned(
              left: i * 67.0,
              child: _Vuelta(
                clave: i < v.comunes.length ? v.comunes[i] : -1,
                espera: i < 3 ? i * 110 : 0,
                child: (c) => Naipe(c, ancho: 62, alto: 95, apagada: v.fin && v.brillan.isNotEmpty && !v.brillan.contains(c)),
              ),
            ),
        ]),
      );

  Widget _teclas() {
    if (v.fin) {
      return Row(children: [Expanded(child: _Tecla(v.listo ? 'Esperando a la mesa…' : widget.seguir, v.listo ? null : widget.otraMano, key: const ValueKey('siguiente')))]);
    }
    if (mio && v.cambio) {
      final n = _tira.length;
      return Row(children: [Expanded(child: _Tecla(v.tipo.conMesa ? 'Tirar' : (n == 0 ? 'No cambiar' : 'Cambiar $n'), n < v.tipo.tira.$1 ? null : () => widget.cambia([..._tira]), key: const ValueKey('cambia')))]);
    }
    final marca = !mio ? null : widget.resalta ?? (_nivel == Ayuda.consejos ? widget.consejo?.que : null);
    final l = v.subida, hay = mio && l.isNotEmpty, unica = hay && l[0] == l[1];
    // Siempre en el mismo sitio, aunque una no se pueda usar: el dedo aprende dónde está cada cosa.
    return Row(children: [
      SizedBox(width: 84, child: _Tecla('No ir', mio && v.debe > 0 ? _noVa : null, key: const ValueKey('novoy'), resalta: marca == 'fuera')),
      const SizedBox(width: 10),
      Expanded(child: _Tecla(!mio ? 'Igualar' : v.debe == 0 ? 'Pasar' : v.debe >= yo.fichas ? 'Todo ${v.debe}' : 'Igualar ${v.debe}', mio ? () => widget.juega('sigue', 0) : null, key: const ValueKey('sigue'), clara: true, resalta: marca == 'sigue')),
      const SizedBox(width: 10),
      SizedBox(width: 108, child: _Tecla(unica ? 'Todo ${l[0]}' : 'Subir', !hay ? null : () => unica ? widget.juega('sube', l[0]) : setState(() => _abierto = true), key: const ValueKey('sube'), resalta: marca == 'sube')),
    ]);
  }

  /// Cuánto subir. Ocupa el sitio de las teclas: mientras se decide, no hay nada más que tocar.
  Widget _cuanto() {
    final l = v.subida;
    if (!mio || !_abierto || v.cambio || l.isEmpty) return const SizedBox.shrink();
    final bolsa = _total + v.debe, tope = yo.apuesta + yo.fichas;
    int redondea(num x) => (x / 5).round() * 5;
    Widget pastilla(String t, String k, int n) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: _Tecla(t, () => setState(() => _sube = n), key: ValueKey(k), alto: 48, resalta: _hasta == n)));
    int cerca(num x) => redondea(x).clamp(l[0], l[1]);
    return _Salta(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 28, 14, 8),
        decoration: BoxDecoration(color: const Color(0xFF17171B), borderRadius: BorderRadius.circular(24)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_hasta', style: _l(30, p: FontWeight.w600)),
          SliderTheme(
            data: const SliderThemeData(trackHeight: 6, activeTrackColor: _limon, inactiveTrackColor: Color(0xFF3A393F), thumbColor: Colors.white, overlayColor: Color(0x22FFFFFF)),
            child: Slider(key: const ValueKey('barra'), value: _hasta.toDouble(), min: l[0].toDouble(), max: l[1].toDouble(), semanticFormatterCallback: (x) => '${x.round()} fichas', onChanged: (x) => setState(() => _sube = x >= l[1] - 2 ? l[1] : cerca(x))),
          ),
          Row(children: [pastilla('½ bote', 'medio', cerca(v.maxima + bolsa / 2)), pastilla('Bote', 'bote', cerca(v.maxima + bolsa)), pastilla(l[1] == tope ? 'Todo' : 'Máximo', 'todo', l[1])]),
          const SizedBox(height: 12),
          Row(children: [
            const SizedBox(width: 4),
            SizedBox(width: 104, child: _Tecla('Volver', () => setState(() => _abierto = false), key: const ValueKey('cierra_subir'))),
            const SizedBox(width: 10),
            Expanded(child: _Tecla(_hasta == tope ? 'Todo $_hasta' : 'Subir a $_hasta', () => widget.juega('sube', _hasta), key: const ValueKey('subir'), clara: true, resalta: widget.resalta == 'sube')),
            const SizedBox(width: 4),
          ]),
        ]),
      ),
    );
  }

  /// Tus cartas. Cinco ocupan todo el ancho; tres o cuatro van en abanico, para que quepas tú al lado.
  Widget _mano() {
    final c = yo.cartas, n = c.length;
    if (c.isEmpty) return SizedBox(width: 176, child: Align(alignment: Alignment.centerLeft, child: Text(v.corro ? '${yo.nombre} se ha quedado sin fichas.' : 'Te has quedado sin fichas. Puedes mirar.', style: _l(15, c: _gris))));
    final (ancho, paso, alto) = switch (n) { <= 2 => (92.0, 98.0, 137.0), 3 => (88.0, 50.0, 126.0), 4 => (80.0, 36.0, 116.0), _ => (86.0, 61.0, 122.0) };
    final elige = mio && v.cambio;
    return GestureDetector(
      key: const ValueKey('mano'),
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: mio && !elige ? (d) => setState(() => _dy = min(0, _dy + d.delta.dy)) : null,
      onVerticalDragEnd: mio && !elige ? (d) => _dy < -55 || (d.primaryVelocity ?? 0) < -700 ? _noVa() : setState(() => _dy = 0) : null,
      child: AnimatedContainer(
        duration: Duration(milliseconds: _dy == 0 ? 220 : 0),
        transform: Matrix4.translationValues(0, _dy, 0),
        width: ancho + paso * (n - 1),
        child: Stack(clipBehavior: Clip.none, children: [
          for (final (k, x) in c.indexed)
            AnimatedPositioned(
              key: ValueKey('hueco$k'),
              duration: const Duration(milliseconds: 160),
              left: k * paso,
              top: 137 - alto - (_tira.contains(x) ? 14 : 0),
              child: _Reparto(
                key: ValueKey('$x-${v.mano}'),
                espera: k * (n > 2 ? 70 : 130),
                child: Semantics(
                  button: elige,
                  selected: elige && _tira.contains(x),
                  child: GestureDetector(
                    key: ValueKey('carta$k'),
                    onTap: elige ? () => _marca(x) : null,
                    child: Naipe(x, ancho: ancho, alto: alto, abanico: n > 2, sombra: n > 2 && k > 0, marcada: elige && _nivel == Ayuda.consejos && (widget.consejo?.tira.contains(x) ?? false), apagada: yo.fuera || _tira.contains(x) || v.fin && v.brillan.isNotEmpty && yo.ensena && !v.brillan.contains(x)),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  /// Tu sitio. Tumbado, ocupa el hueco de las cartas de la mesa cuando no las hay.
  Widget _yo({bool ancho = false}) {
    final mano = v.yo < _vivo.length && _vivo[v.yo] >= 0 ? 'Ganas el ${_vivo[v.yo]} %' : _tapadas ? yo.nombre : v.tipo.nombreDe(yo.cartas, v.comunes), cara = _cara(yo.cara, 46), plazo = mio && v.plazo > 0;
    final fichas = _Numero(yo.fichas, _l(ancho ? 24 : 20, c: yo.gana > 0 ? _limon : Colors.white));
    return Semantics(
      button: true,
      label: 'Tú, ${yo.fichas} fichas. $mano. Enviar un gesto',
      excludeSemantics: true,
      onTap: widget.alGesto,
      child: Material(
        color: _panel,
        borderRadius: BorderRadius.circular(23),
        child: InkWell(
          key: const ValueKey('yo'),
          borderRadius: BorderRadius.circular(23),
          onTap: widget.alGesto,
          child: SizedBox(
            width: ancho ? 330 : 128,
            height: ancho ? 95 : 137,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: ancho
                ? [
                    Positioned(left: 22, top: 24, child: cara),
                    if (plazo) Positioned(left: 17, top: 19, child: SizedBox(width: 56, height: 56, child: _Plazo(v.plazo, key: ValueKey('plazo${v.paso}')))),
                    if (v.boton == v.yo) const Positioned(left: 55, top: 54, child: _Reparte()),
                    Positioned(left: 90, right: 70, top: 22, child: Text(yo.fuera ? 'No vas' : mano, maxLines: 1, style: _l(15, c: _tenue))),
                    Positioned(left: 90, top: 43, child: fichas),
                    if (yo.apuesta > 0) Positioned(right: 20, top: 37, child: _Apuesta(yo.apuesta, fondo: Colors.black)),
                    if (widget.gestos[v.yo] case final g?) Positioned(left: 15, top: -24, child: _Salta(key: ValueKey('yo$g'), child: _gesto(g, 60))),
                  ]
                : [
                    Positioned(top: 13, left: 8, right: 8, child: SizedBox(height: 19, child: FittedBox(fit: BoxFit.scaleDown, child: Text(yo.fuera ? 'No vas' : mano, style: _l(14.5, c: _tenue))))),
                    Positioned(top: 39, child: cara),
                    if (plazo) Positioned(top: 34, child: SizedBox(width: 56, height: 56, child: _Plazo(v.plazo, key: ValueKey('plazo${v.paso}')))),
                    if (v.boton == v.yo) const Positioned(top: 69, left: 77, child: _Reparte()),
                    Positioned(bottom: 12, child: Row(mainAxisSize: MainAxisSize.min, children: [fichas, if (yo.apuesta > 0) ...[const SizedBox(width: 8), _Apuesta(yo.apuesta, fondo: Colors.black)]])),
                    if (widget.gestos[v.yo] case final g?) Positioned(top: -22, child: _Salta(key: ValueKey('yo$g'), child: _gesto(g, 60))),
                  ]),
          ),
        ),
      ),
    );
  }
}

class _Reparte extends StatelessWidget {
  const _Reparte();
  @override
  Widget build(BuildContext context) => Container(width: 24, height: 24, alignment: Alignment.center, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 1.5)), child: Text('D', style: _l(14.5, c: Colors.black, p: FontWeight.w600).copyWith(letterSpacing: 0)));
}

class _Apuesta extends StatelessWidget {
  const _Apuesta(this.n, {super.key, this.fondo = _panel});
  final int n;
  final Color fondo;
  @override
  Widget build(BuildContext context) => Container(height: 26, padding: const EdgeInsets.fromLTRB(4, 0, 9, 0), decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(13)), child: Row(mainAxisSize: MainAxisSize.min, children: [_Ficha(n, 18), const SizedBox(width: 4), Text('$n', style: _l(14.5, c: _limon, p: FontWeight.w600).copyWith(letterSpacing: 0))]));
}

/// El aro de quien piensa. Con prisa, se va vaciando.
class _Plazo extends StatelessWidget {
  const _Plazo(this.segundos, {super.key});
  final int segundos;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 1, end: segundos > 0 ? 0 : 1), duration: Duration(seconds: segundos), builder: (_, x, _) => CustomPaint(painter: _Aro(x)));
}

class _Aro extends CustomPainter {
  const _Aro(this.x);
  final double x;
  @override
  void paint(Canvas c, Size s) => c.drawArc(Rect.fromCenter(center: s.center(Offset.zero), width: 57, height: 57), -pi / 2, 2 * pi * x, false, Paint()
    ..color = x < .25 ? _coral : _limon
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2);
  @override
  bool shouldRepaint(_Aro a) => a.x != x;
}

class _Salta extends StatelessWidget {
  const _Salta({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 260), curve: Curves.easeOutBack, builder: (_, x, w) => Opacity(opacity: x.clamp(0, 1), child: Transform.scale(scale: .7 + .3 * x, child: w)), child: child);
}

/// Una carta que llega deslizándose desde el centro de la mesa.
class _Reparto extends StatelessWidget {
  const _Reparto({super.key, required this.espera, required this.child});
  final int espera;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final total = 340 + espera;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: total), curve: Interval(espera / total, 1, curve: Curves.easeOutCubic), builder: (_, x, w) => Opacity(opacity: min(1, x * 3), child: Transform.translate(offset: Offset(50 * (1 - x), -260 * (1 - x)), child: Transform.rotate(angle: .5 * (1 - x), child: w))), child: child);
  }
}

/// Da la vuelta a la carta cuando cambia.
class _Vuelta extends StatefulWidget {
  const _Vuelta({required this.clave, required this.espera, required this.child});
  final int clave, espera;
  final Widget Function(int) child;
  @override
  State<_Vuelta> createState() => _VueltaState();
}

class _VueltaState extends State<_Vuelta> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, value: 1);
  late int _antes = widget.clave;

  @override
  void didUpdateWidget(_Vuelta a) {
    super.didUpdateWidget(a);
    if (a.clave == widget.clave) return;
    _antes = a.clave;
    _a.duration = Duration(milliseconds: 380 + widget.espera);
    _a.forward(from: 0);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        builder: (_, _) {
          final total = 380 + widget.espera, x = Interval(widget.espera / total, 1, curve: Curves.easeInOut).transform(_a.value);
          return Transform(alignment: Alignment.center, transform: Matrix4.identity()
            ..setEntry(3, 2, .0012)
            ..rotateY(x < .5 ? x * pi : (x - 1) * pi), child: widget.child(x < .5 ? _antes : widget.clave));
        },
      );
}


/// Lo último que ha hecho alguien, en una frase.
String _jugada(Vista v) {
  final (i, q, n) = v.ultimo!;
  final x = v.sitios[i].nombre;
  return switch (q) { 'fuera' => '$x no va', 'pasa' => '$x pasa', 'tira' => '$x tira una carta', 'cambia' => n == 0 ? '$x no cambia ninguna' : '$x cambia $n', 'sube' => '$x sube a $n', 'todo' => '$x va con todo', _ => '$x iguala $n' };
}

// ---------------------------------------------------------------- Fieltro y efectos

/// La mesa: cuero alrededor, costura y fieltro con la luz encima. En los momentos tensos, la luz se cierra.
class _Fieltro extends CustomPainter {
  const _Fieltro(this.m, this.tension);
  final Mantel m;
  final double tension;
  @override
  void paint(Canvas c, Size s) {
    if (s.height < 60) return;
    final todo = Offset.zero & s, fuera = RRect.fromRectAndRadius(todo, const Radius.circular(90)), dentro = fuera.deflate(9);
    c.drawRRect(fuera.shift(const Offset(0, 5)), Paint()
      ..color = m.luz.withValues(alpha: .28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    c.drawRRect(fuera, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(m.cuero, Colors.white, .22)!, m.cuero, Color.lerp(m.cuero, Colors.black, .4)!], stops: const [0, .3, 1]).createShader(todo));
    c.drawRRect(dentro, Paint()..shader = RadialGradient(center: const Alignment(0, .15), radius: 1.05 - .4 * tension, colors: [Color.lerp(m.luz, Colors.white, .07 * tension)!, Color.lerp(m.luz, m.borde, .45)!, Color.lerp(m.borde, Colors.black, .55 * tension)!], stops: const [0, .5, 1]).createShader(todo));
    // La trama del fieltro, siempre la misma.
    final z = Random(5), puntos = [for (var i = 0; i < 900; i++) Offset(z.nextDouble() * s.width, z.nextDouble() * s.height)];
    c
      ..save()
      ..clipRRect(dentro)
      ..drawPoints(PointMode.points, puntos.sublist(0, 450), Paint()
        ..color = const Color(0x12FFFFFF)
        ..strokeWidth = 1.2)
      ..drawPoints(PointMode.points, puntos.sublist(450), Paint()
        ..color = const Color(0x1C000000)
        ..strokeWidth = 1.4)
      ..restore();
    c.drawRRect(dentro, Paint()
      ..color = const Color(0x66000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5);
    c.drawRRect(fuera.deflate(17), Paint()
      ..color = m.hilo.withValues(alpha: .5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_Fieltro a) => a.m != m || a.tension != tension;
}

const _colorFicha = [Color(0xFFE9E6DD), Color(0xFFE0483E), Color(0xFF3E7BE0), Color(0xFF2E9E62), Color(0xFF8A4FD0)];

/// Una ficha. El color sube con la cantidad.
class _Ficha extends StatelessWidget {
  const _Ficha(this.n, this.lado);
  final int n;
  final double lado;
  @override
  Widget build(BuildContext context) => SizedBox(width: lado, height: lado, child: CustomPaint(painter: _Disco(_colorFicha[n < 20 ? 0 : n < 60 ? 1 : n < 150 ? 2 : n < 400 ? 3 : 4])));
}

void _pintaFicha(Canvas c, Offset o, double r, Color color) {
  c.drawCircle(o + Offset(0, r * .16), r, Paint()..color = const Color(0x66000000));
  c.drawCircle(o, r, Paint()..color = color);
  final claro = color.computeLuminance() > .6 ? _negro : _papel, p = Paint()
    ..color = claro
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * .3;
  for (var k = 0; k < 6; k++) {
    c.drawArc(Rect.fromCircle(center: o, radius: r * .84), k * pi / 3, .42, false, p);
  }
  c.drawCircle(o, r * .52, Paint()
    ..color = claro.withValues(alpha: .7)
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * .1);
}

class _Disco extends CustomPainter {
  const _Disco(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) => _pintaFicha(c, s.center(Offset.zero), s.width / 2, color);
  @override
  bool shouldRepaint(_Disco a) => a.color != color;
}

/// Algo que pasa una vez y se va.
class _UnaVez extends StatelessWidget {
  const _UnaVez(this.ms, this.pinta);
  final int ms;
  final CustomPainter Function(double) pinta;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: ms), builder: (_, x, _) => x >= 1 ? const SizedBox.shrink() : CustomPaint(painter: pinta(x)));
}

class _Vuelo extends StatelessWidget {
  const _Vuelo(this.viajes, {super.key});
  final List<(Offset, Offset)> viajes;
  @override
  Widget build(BuildContext context) => _UnaVez(620, (x) => _Puntos(x, (c, x) {
        for (final (a, b) in viajes) {
          for (var k = 0; k < 6; k++) {
            final y = Curves.easeInOut.transform(((x * 1.45) - k * .085).clamp(0.0, 1.0));
            if (y <= 0 || y >= 1) continue;
            _pintaFicha(c, Offset.lerp(a, b, y)! - Offset(0, sin(y * pi) * (26 + k * 5)), 8, _colorFicha[k % 5]);
          }
        }
      }));
}

class _Puntos extends CustomPainter {
  const _Puntos(this.x, this.f);
  final double x;
  final void Function(Canvas, double) f;
  @override
  void paint(Canvas c, Size s) => f(c, x);
  @override
  bool shouldRepaint(_Puntos a) => a.x != x;
}

/// Papelillos con los cuatro palos. Cuanto mejor la mano, más caen.
class _Fiesta extends StatelessWidget {
  const _Fiesta(this.desde, {super.key, this.fuerza = 0});
  final Offset desde;
  final int fuerza;
  @override
  Widget build(BuildContext context) {
    final z = Random(9), l = [for (var k = 0; k < 22 + fuerza * 9; k++) (-pi / 2 + (z.nextDouble() - .5) * 2.4, 190 + z.nextDouble() * 330, 3 + z.nextDouble() * 5, z.nextDouble() * 7, k % 5)];
    return _UnaVez(1500, (x) => _Puntos(x, (c, x) {
          for (final (ang, vel, r, giro, k) in l) {
            final o = desde + Offset(cos(ang) * vel * x, sin(ang) * vel * x + 420 * x * x);
            c
              ..save()
              ..translate(o.dx, o.dy)
              ..rotate(giro + x * giro * 2)
              ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.2 * cos(x * giro * 3).abs() + 1), const Radius.circular(1.5)), Paint()..color = const [_limon, _coral, _papel, Color(0xFF6FD08C), Color(0xFF7FA6FF)][k].withValues(alpha: (1.6 - 1.6 * x).clamp(0, 1)))
              ..restore();
          }
        }));
  }
}

/// El nombre de una gran mano, en grande y un momento.
class _Cartel extends StatelessWidget {
  const _Cartel(this.t, {super.key});
  final String t;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 2100),
        builder: (_, x, w) => x >= 1 ? const SizedBox.shrink() : Opacity(opacity: (x < .8 ? x * 8 : (1 - x) * 5).clamp(0, 1), child: Transform.rotate(angle: -.05, child: Transform.scale(scale: 1 + .5 * (1 - Curves.elasticOut.transform((x * 2.2).clamp(0, 1))), child: w))),
        child: Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10), decoration: BoxDecoration(color: _limon, borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 24)]), child: Text(t, style: _l(33, c: _negro, p: FontWeight.w700)))),
      );
}

/// Un tomate, una rosa… vuela, da y se queda un momento.
class _Lanzado extends StatelessWidget {
  const _Lanzado(this.de, this.a, this.que, {super.key});
  final Offset de, a;
  final int que;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1900),
        builder: (_, x, w) {
          if (x >= 1) return const SizedBox.shrink();
          final y = Curves.easeIn.transform(min(1, x / .32)), da = ((x - .32) / .68).clamp(0.0, 1.0), o = Offset.lerp(de, a, y)! - Offset(0, sin(y * pi) * 90);
          return Stack(clipBehavior: Clip.none, children: [
            Positioned(left: o.dx - 26, top: o.dy - 26 + da * 14, child: Opacity(opacity: (3 - 3 * da).clamp(0, 1), child: Transform.rotate(angle: y * 2 * pi, child: Transform.scale(scale: da == 0 ? .75 : 1.25 + .35 * (1 - Curves.elasticOut.transform(da)), child: w)))),
          ]);
        },
        child: _gesto(que, 52),
      );
}
