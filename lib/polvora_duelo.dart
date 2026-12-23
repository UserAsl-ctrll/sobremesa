part of 'polvora.dart';

// Encontrarse para un duelo en dos móviles, y lo que rodea a la partida.

Future<void> _frases(BuildContext context, Duelo d) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: const RoundedRectangleBorder(),
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, t) in frases.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BotonPixel(t, () {
                  Navigator.pop(x);
                  d.dice(i);
                }, key: ValueKey('frase$i'), color: const Color(0xFF5B4FA0)),
              ),
          ]),
        ),
      ),
    );

/// Abrir un duelo o entrar en uno.
class DueloEntrada extends StatefulWidget {
  const DueloEntrada({super.key, required this.memoria});
  final Memoria memoria;
  static const clave = 'polvora_red';
  @override
  State<DueloEntrada> createState() => _DueloEntradaState();
}

class _DueloEntradaState extends State<DueloEntrada> {
  Memoria get m => widget.memoria;
  late final _nombre = TextEditingController(text: Yo.nombreEn(m));
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _falla(String? t) => mounted ? setState(() => _error = t) : null;
  bool _conNombre() {
    if (_nombre.text.trim().isNotEmpty) return true;
    _falla('Escribe tu nombre para que sepan contra quién juegan.');
    return false;
  }

  Future<void> _entra(Duelo d, [String? codigo]) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DueloPantalla(duelo: d, memoria: m, codigo: codigo)));

  Future<void> _abre() async {
    if (!_conNombre()) return;
    toque('palanca');
    Partida? p;
    if (m.aMedias(DueloEntrada.clave) case final s?) {
      try {
        p = Partida.deJson(jsonDecode(s) as Map<String, dynamic>);
        final sigue = await _preguntaSeguir(context, p);
        if (sigue == null) return;
        if (!sigue) p = null;
      } on FormatException {
        m.guarda(DueloEntrada.clave, null);
      }
    }
    final r = await redes();
    if (r.isEmpty) return _falla('No estás en ninguna wifi. Conéctate a una o comparte la de tu móvil.');
    final d = DueloAbierto(Yo.de(m, _nombre.text), sigue: p, alGuardar: (x) => m.guarda(DueloEntrada.clave, x));
    try {
      await d.abre();
    } catch (_) {
      d.dispose();
      return _falla('No se ha podido abrir el duelo. Prueba otra vez en unos segundos.');
    }
    if (!mounted) return d.dispose();
    _falla(null);
    await _entra(d, codigoDe(r.first));
  }

  Future<void> _une() async {
    if (!_conNombre()) return;
    toque('palanca');
    _falla(null);
    final a = await Navigator.push<InternetAddress>(context, MaterialPageRoute(builder: (_) => const BuscaDuelo()));
    if (a != null && mounted) await _entra(DueloInvitado(Yo.de(m, _nombre.text), a));
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Duelo en dos móviles',
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Estampa('dama', 92), const SizedBox(width: 30), Transform.flip(flipX: true, child: const Estampa('dama', 92, bando: 1))]),
            const SizedBox(height: 14),
            Text('¿Cómo te llaman?', textAlign: TextAlign.center, style: px(18, color: const Color(0xFFC9C3E6))),
            const SizedBox(height: 6),
            _Letras(clave: 'nombre', control: _nombre, largo: 12, alCambiar: (_) => _error == null ? null : _falla(null)),
            if (_error case final e?) Padding(padding: const EdgeInsets.only(top: 10), child: Text(e, textAlign: TextAlign.center, style: px(17, color: sangre))),
            const SizedBox(height: 22),
            BotonPixel('Abrir duelo', _abre, key: const ValueKey('abrir'), alto: 58, letra: 23),
            const SizedBox(height: 10),
            BotonPixel('Unirme', _une, key: const ValueKey('unirme'), color: cian, alto: 58, letra: 23),
            const SizedBox(height: 22),
            Text('Los dos móviles en la misma wifi, o uno en la zona wifi del otro. No hace falta internet.\n\nCada cual ve su banda abajo. Os colocáis, pujáis y compráis a la vez, sin ver lo que hace la otra persona.', style: px(17)),
          ]),
        ),
      );
}

class _Letras extends StatelessWidget {
  const _Letras({required this.clave, required this.largo, required this.alCambiar, this.control, this.grandes = false});
  final String clave;
  final int largo;
  final TextEditingController? control;
  final bool grandes;
  final void Function(String) alCambiar;
  @override
  Widget build(BuildContext context) => TextField(
        key: ValueKey(clave),
        controller: control,
        maxLength: largo,
        textAlign: TextAlign.center,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: grandes ? TextCapitalization.characters : TextCapitalization.words,
        cursorColor: oro,
        style: grandes ? px(38, color: oro).copyWith(letterSpacing: 10) : px(28, color: oro),
        decoration: const InputDecoration(counterText: '', filled: true, fillColor: noche2, border: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: Color(0xFF453F6E), width: 3)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: Color(0xFF453F6E), width: 3)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: oro, width: 3))),
        onChanged: alCambiar,
      );
}

class BuscaDuelo extends StatefulWidget {
  const BuscaDuelo({super.key, this.con = _duelos, this.mias = redes});
  static Future<List<Hallada>> _duelos() => busca(puertoDuelo);
  final Future<List<Hallada>> Function() con;
  final Future<List<InternetAddress>> Function() mias;
  @override
  State<BuscaDuelo> createState() => _BuscaDueloState();
}

class _BuscaDueloState extends State<BuscaDuelo> {
  late final _r = Rastreador(con: widget.con, mias: widget.mias)..addListener(() => setState(() {}));

  @override
  void dispose() {
    _r.dispose();
    super.dispose();
  }

  Future<void> _codigo(String c) async {
    final a = await _r.codigo(c);
    if (a != null && mounted) Navigator.pop(context, a);
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Unirme',
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final h in _r.hay)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    key: ValueKey('duelo_${h.nombre}'),
                    onTap: () => Navigator.pop(context, h.donde),
                    child: _Caja(borde: oro, child: Row(children: [const Estampa('torre', 52), const SizedBox(width: 12), Expanded(child: Text('${h.nombre} busca rival', style: px(22, color: oro))), const Icon(Icons.arrow_forward, color: hueso)])),
                  ),
                ),
              ),
            if (_r.hay.isEmpty) ...[
              const Center(child: _Late(child: Estampa('peon', 72))),
              const SizedBox(height: 10),
              Text(_r.sinRed ? 'No estás en ninguna wifi. Conéctate a la de la otra persona, o a la que comparta su móvil.' : 'Buscando duelos en esta wifi…', textAlign: TextAlign.center, style: px(18)),
            ],
            const SizedBox(height: 34),
            Text('¿No aparece? Escribe el código de su pantalla', textAlign: TextAlign.center, style: px(17, color: const Color(0xFFC9C3E6))),
            const SizedBox(height: 8),
            _Letras(clave: 'escribe', largo: 4, grandes: true, alCambiar: _codigo),
            if (_r.error case final e?) Padding(padding: const EdgeInsets.only(top: 10), child: Text(e, textAlign: TextAlign.center, style: px(17, color: sangre))),
          ]),
        ),
      );
}

/// Algo que espera dando saltitos.
class _Late extends StatefulWidget {
  const _Late({required this.child});
  final Widget child;
  @override
  State<_Late> createState() => _LateState();
}

class _LateState extends State<_Late> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    if (!PolvoraJuego.quieto) _a.repeat(reverse: true);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _a, builder: (_, w) => Transform.translate(offset: Offset(0, -10 * Curves.easeOut.transform(_a.value)), child: w), child: widget.child);
}

/// Espera a que llegue alguien y mantiene la partida mientras los dos sigan.
class DueloPantalla extends StatefulWidget {
  const DueloPantalla({super.key, required this.duelo, required this.memoria, this.codigo});
  final Duelo duelo;
  final Memoria memoria;
  final String? codigo;
  @override
  State<DueloPantalla> createState() => _DueloPantallaState();
}

class _DueloPantallaState extends State<DueloPantalla> {
  Duelo get d => widget.duelo;
  late final StreamSubscription<(int, int)> _oye;
  (int, int)? _dicho;
  Timer? _t;
  int _vez = 0;

  @override
  void initState() {
    super.initState();
    d.addListener(_cambia);
    _oye = d.dichas.listen((x) {
      if (!mounted) return;
      Sonido.toca('nota3');
      setState(() => _dicho = x);
      _t?.cancel();
      _t = Timer(const Duration(milliseconds: 2600), () => mounted ? setState(() => _dicho = null) : null);
    });
    // La pantalla no se apaga mientras piensa la otra persona.
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    _oye.cancel();
    d.removeListener(_cambia);
    d.dispose();
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    super.dispose();
  }

  void _cambia() {
    if (!mounted) return;
    if (_vez == 0 && d.vez > 0) golpe('campana');
    _vez = d.vez;
    setState(() {});
  }

  Future<void> _volver() async {
    if (d.estado != null && d.cerrada == null && !d.acabado) {
      final si = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: noche2,
        shape: const RoundedRectangleBorder(),
        builder: (x) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('¿Dejar el duelo?', style: px(24, color: oro)),
                const SizedBox(height: 6),
                Text(d.lado == 0 ? 'La partida se guarda en tu móvil. Podréis seguirla si vuelves a abrir el duelo.' : 'Podrás volver mientras ${d.rival} no lo cierre.', style: px(17)),
                const SizedBox(height: 16),
                BotonPixel('Seguir jugando', () => Navigator.pop(x, false)),
                const SizedBox(height: 10),
                BotonPixel('Salir', () => Navigator.pop(x, true), key: const ValueKey('irse'), color: const Color(0xFF5B4FA0)),
              ]),
            ),
          ),
        ),
      );
      if (si != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (hecho, _) => hecho ? null : _volver(),
        child: Stack(children: [
          if (d.cerrada case final t?)
            _Marco(titulo: '', child: _Aviso(hijos: [const Estampa('lapida', 110), const SizedBox(height: 14), Text(t, textAlign: TextAlign.center, style: px(22)), const SizedBox(height: 24), BotonPixel('Volver', _volver, key: const ValueKey('fuera'))]))
          else if (d.estado case final p?)
            PolvoraJuego(key: ValueKey(d.vez), partida: p, memoria: widget.memoria, clave: DueloEntrada.clave, red: d)
          else
            _Marco(
              titulo: 'Duelo',
              child: _Aviso(hijos: [
                const _Late(child: Estampa('peon', 96)),
                const SizedBox(height: 16),
                Text(d.lado == 0 ? 'Esperando rival…' : 'Entrando…', textAlign: TextAlign.center, style: px(26, color: oro)),
                if (widget.codigo case final c?) ...[
                  const SizedBox(height: 22),
                  Text('En el otro móvil: Pólvora, «Duelo en dos móviles», «Unirme». Si no aparece, este es el código:', textAlign: TextAlign.center, style: px(17)),
                  const SizedBox(height: 10),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(c.split('').join(' '), key: const ValueKey('codigo'), style: px(58, color: cian))),
                ],
              ]),
            ),
          if (_dicho case (final b, final n)?)
            Positioned(
              top: b == d.lado ? null : MediaQuery.paddingOf(context).top + 104,
              bottom: b == d.lado ? MediaQuery.paddingOf(context).bottom + 74 : null,
              left: 24,
              right: 24,
              child: IgnorePointer(
                child: Align(
                  alignment: b == d.lado ? Alignment.centerRight : Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('$b$n'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    builder: (_, k, w) => Transform.scale(scale: k, child: w),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: b == 0 ? sangre : cian, width: 4)),
                      child: Text(frases[n], textScaler: TextScaler.noScaling, style: px(22, color: noche).copyWith(decoration: TextDecoration.none)),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.hijos});
  final List<Widget> hijos;
  @override
  Widget build(BuildContext context) => Center(child: SingleChildScrollView(padding: const EdgeInsets.all(26), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: hijos)));
}
