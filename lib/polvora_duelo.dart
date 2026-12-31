part of 'polvora.dart';

// Encontrarse para un duelo en dos móviles, y lo que rodea a la partida.

Future<void> _frases(BuildContext context, Duelo d) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, t) in frases.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BotonNoche(t, () {
                  Navigator.pop(x);
                  d.dice(i);
                }, key: ValueKey('frase$i'), color: violeta),
              ),
          ]),
        ),
      ),
    );

/// Por dónde se juega con el móvil de otra persona.
enum Camino {
  lejos('Por internet', 'Mándale una invitación, esté donde esté', 'Invitar', 'Tengo una invitación', 'Le mandas un código por donde quieras y entra desde su casa. Los dos necesitáis internet.'),
  cerca('Por Bluetooth', 'Uno al lado del otro, sin wifi ni cobertura', 'Abrir duelo', 'Unirme', 'Los dos móviles cerca y con el Bluetooth encendido. No hace falta wifi ni internet.'),
  wifi('Por la wifi', 'Los dos en la misma wifi, sin internet', 'Abrir duelo', 'Unirme', 'Los dos móviles en la misma wifi, o uno en la zona wifi del otro. No hace falta internet.');

  const Camino(this.nombre, this.sub, this.abre, this.entra, this.como);
  final String nombre, sub, abre, entra, como;
  static List<Camino> get hay => [if (hayInternet) lejos, if (hayBluetooth) cerca, wifi];
}

/// Abrir un duelo o entrar en uno.
class DueloEntrada extends StatefulWidget {
  const DueloEntrada({super.key, required this.memoria, this.camino = Camino.wifi});
  final Memoria memoria;
  final Camino camino;
  static const clave = 'polvora_red';
  @override
  State<DueloEntrada> createState() => _DueloEntradaState();
}

class _DueloEntradaState extends State<DueloEntrada> {
  Memoria get m => widget.memoria;
  late final _nombre = TextEditingController(text: Yo.nombreEn(m));
  String? _error;
  bool _abriendo = false;
  Camino get por => widget.camino;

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

  Future<void> _entra(Duelo d, [String? codigo]) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DueloPantalla(duelo: d, memoria: m, camino: por, codigo: codigo)));

  Future<void> _abre() async {
    if (_abriendo || !_conNombre()) return;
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
    final d = DueloAbierto(Yo.de(m, _nombre.text), sigue: p, reparte: (x) => _reparte(m, de: x), alGuardar: (x) => m.guarda(DueloEntrada.clave, x));
    if (!mounted) return d.dispose();
    setState(() {
      _abriendo = true;
      _error = null;
    });
    String? codigo, falla;
    try {
      codigo = await _pon(d);
    } on NoSePuede catch (e) {
      falla = e.por;
    } catch (_) {
      falla = 'No se ha podido abrir el duelo. Prueba otra vez en unos segundos.';
    }
    if (mounted) setState(() => _abriendo = false);
    if (falla != null || !mounted) {
      d.dispose();
      return _falla(falla);
    }
    await _entra(d, codigo);
  }

  /// Deja el duelo abierto y devuelve el código para entrar, si hace falta.
  Future<String?> _pon(DueloAbierto d) async {
    switch (por) {
      case Camino.lejos:
        return (await d.abrePor(Sala.new)).codigo;
      case Camino.cerca:
        await d.abrePor(Faro.new);
        return null;
      case Camino.wifi:
        final r = await redes();
        if (r.isEmpty) throw const NoSePuede('No estás en ninguna wifi. Conéctate a una o comparte la de tu móvil.');
        await d.abre();
        return codigoDe(r.first);
    }
  }

  Future<void> _une() async {
    if (!_conNombre()) return;
    toque('palanca');
    _falla(null);
    final yo = Yo.de(m, _nombre.text);
    switch (por) {
      case Camino.lejos:
        final c = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const EscribeInvitacion()));
        if (c != null && mounted) await _entra(DueloInvitado.por(yo, () => ViaLejos.entra(c)));
      case Camino.cerca:
        await _entra(DueloInvitado.por(yo, entraCerca));
      case Camino.wifi:
        final a = await Navigator.push<InternetAddress>(context, MaterialPageRoute(builder: (_) => const BuscaDuelo()));
        if (a != null && mounted) await _entra(DueloInvitado(yo, a));
    }
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: por.nombre,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Dibujo('dama', 92), const SizedBox(width: 30), Transform.flip(flipX: true, child: const Dibujo('dama', 92, bando: 1))]),
            const SizedBox(height: 14),
            Text('¿Cómo te llaman?', textAlign: TextAlign.center, style: tx(18, color: cian)),
            const SizedBox(height: 6),
            _Letras(clave: 'nombre', control: _nombre, largo: 12, alCambiar: (_) => _error == null ? null : _falla(null)),
            if (_error case final e?) Padding(padding: const EdgeInsets.only(top: 10), child: Text(e, textAlign: TextAlign.center, style: tx(17, color: sangre))),
            const SizedBox(height: 22),
            BotonNoche(_abriendo ? 'Abriendo…' : por.abre, _abriendo ? null : _abre, key: const ValueKey('abrir'), alto: 58, letra: 23),
            const SizedBox(height: 10),
            BotonNoche(por.entra, _abriendo ? null : _une, key: const ValueKey('unirme'), color: borde, alto: 58, letra: 23),
            const SizedBox(height: 22),
            Text(por.como, textAlign: TextAlign.center, style: tx(17)),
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
        style: grandes ? tx(38, color: oro).copyWith(letterSpacing: 10) : tx(28, color: oro),
        decoration: const InputDecoration(counterText: '', filled: true, fillColor: noche2, border: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: borde)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: borde, width: 3)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: oro, width: 3))),
        onChanged: alCambiar,
      );
}

/// Entrar con la invitación de alguien: pegándola o escribiendo el código.
class EscribeInvitacion extends StatefulWidget {
  const EscribeInvitacion({super.key});
  @override
  State<EscribeInvitacion> createState() => _EscribeInvitacionState();
}

class _EscribeInvitacionState extends State<EscribeInvitacion> {
  String? _error;

  Future<void> _pega() async {
    toque('carta');
    final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text, c = t == null ? null : codigoEn(t);
    if (!mounted) return;
    c == null ? setState(() => _error = 'Lo que has copiado no es una invitación. Copia el mensaje entero y prueba otra vez.') : Navigator.pop(context, c);
  }

  void _escribe(String t) {
    if (_error != null) setState(() => _error = null);
    if (t.length < largoSala) return;
    final c = codigoEn(t);
    c == null ? setState(() => _error = 'Ese código no puede ser. Son $largoSala letras, sin vocales.') : Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Tengo una invitación',
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Center(child: Dibujo('torre', 84, bando: 1)),
            const SizedBox(height: 14),
            Text('Copia el mensaje que te han mandado y pégalo aquí.', textAlign: TextAlign.center, style: tx(19)),
            const SizedBox(height: 16),
            BotonNoche('Pegar invitación', _pega, key: const ValueKey('pegar'), alto: 58, letra: 22),
            const SizedBox(height: 34),
            Text('O escribe el código', textAlign: TextAlign.center, style: tx(17, color: cian)),
            const SizedBox(height: 8),
            _Letras(clave: 'escribe', largo: largoSala, grandes: true, alCambiar: _escribe),
            if (_error case final e?) Padding(padding: const EdgeInsets.only(top: 10), child: Text(e, textAlign: TextAlign.center, style: tx(17, color: _alerta))),
          ]),
        ),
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
                    child: _Caja(borde: oro, child: Row(children: [const Dibujo('torre', 52), const SizedBox(width: 12), Expanded(child: Text('${h.nombre} busca rival', style: tx(22, color: oro))), const Dibujo('adelante', 24)])),
                  ),
                ),
              ),
            if (_r.hay.isEmpty) ...[
              const Center(child: _Late(child: Dibujo('peon', 72))),
              const SizedBox(height: 10),
              Text(_r.sinRed ? 'No estás en ninguna wifi. Conéctate a la de la otra persona, o a la que comparta su móvil.' : 'Buscando duelos en esta wifi…', textAlign: TextAlign.center, style: tx(18)),
            ],
            const SizedBox(height: 34),
            Text('¿No aparece? Escribe el código de su pantalla', textAlign: TextAlign.center, style: tx(17, color: cian)),
            const SizedBox(height: 8),
            _Letras(clave: 'escribe', largo: 4, grandes: true, alCambiar: _codigo),
            if (_r.error case final e?) Padding(padding: const EdgeInsets.only(top: 10), child: Text(e, textAlign: TextAlign.center, style: tx(17, color: sangre))),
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
  const DueloPantalla({super.key, required this.duelo, required this.memoria, this.camino = Camino.wifi, this.codigo});
  final Camino camino;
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

  Future<void> _manda(BuildContext boton, String codigo) async {
    toque('palanca');
    final caja = boton.findRenderObject()! as RenderBox;
    try {
      await SharePlus.instance.share(ShareParams(text: invitacion(codigo), sharePositionOrigin: caja.localToGlobal(Offset.zero) & caja.size));
    } catch (_) {
      // Sin nada con que mandarla queda el código, que está a la vista.
    }
  }

  Future<void> _volver() async {
    if (d.estado != null && d.cerrada == null && !d.acabado) {
      final si = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: noche2,
        shape: hojaPx,
        builder: (x) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('¿Dejar el duelo?', style: tx(24, color: oro)),
                const SizedBox(height: 6),
                Text(d.lado == 0 ? 'La partida se guarda en tu móvil. Podréis seguirla si vuelves a abrir el duelo.' : 'Podrás volver mientras ${d.rival} no lo cierre.', style: tx(17)),
                const SizedBox(height: 16),
                BotonNoche('Seguir jugando', () => Navigator.pop(x, false)),
                const SizedBox(height: 10),
                BotonNoche('Salir', () => Navigator.pop(x, true), key: const ValueKey('irse'), color: violeta),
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
            _Marco(titulo: '', child: _Aviso(hijos: [const Dibujo('lapida', 110), const SizedBox(height: 14), Text(t, textAlign: TextAlign.center, style: tx(22)), const SizedBox(height: 24), BotonNoche('Volver', _volver, key: const ValueKey('fuera'))]))
          else if (d.estado case final p?)
            PolvoraJuego(key: ValueKey(d.vez), partida: p, memoria: widget.memoria, clave: DueloEntrada.clave, red: d)
          else
            _Marco(
              titulo: 'Duelo',
              child: _Aviso(hijos: [
                const _Late(child: Dibujo('peon', 96)),
                const SizedBox(height: 16),
                Text(d.lado == 0 ? 'Esperando rival…' : widget.camino == Camino.cerca ? 'Buscando el duelo…' : 'Entrando…', textAlign: TextAlign.center, style: tx(26, color: oro)),
                const SizedBox(height: 16),
                Text(d.lado == 1
                    ? (widget.camino == Camino.cerca ? 'Acerca los móviles. La otra persona tiene que haber abierto el duelo.' : 'La otra persona tiene que estar en el juego.')
                    : switch (widget.camino) {
                        Camino.lejos => 'Manda la invitación. El duelo empieza en cuanto entre.',
                        Camino.cerca => 'En el otro móvil: Pólvora, «Con tu amigo», «Por Bluetooth», «Unirme».',
                        Camino.wifi => 'En el otro móvil: Pólvora, «Con tu amigo», «Por la wifi», «Unirme». Si no aparece, este es el código:',
                      }, textAlign: TextAlign.center, style: tx(17)),
                if (widget.codigo case final c?) ...[
                  const SizedBox(height: 10),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(c.split('').join(' '), key: const ValueKey('codigo'), style: tx(58, color: cian))),
                  if (widget.camino == Camino.lejos) ...[
                    const SizedBox(height: 18),
                    Builder(builder: (b) => SizedBox(width: double.infinity, child: BotonNoche('Mandar invitación', () => _manda(b, c), key: const ValueKey('mandar'), alto: 58, letra: 22))),
                  ],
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
                      decoration: marca(Colors.white, filo: b == 0 ? hueso : cian),
                      child: Text(frases[n], textScaler: TextScaler.noScaling, style: tx(22, color: noche).copyWith(decoration: TextDecoration.none)),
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
