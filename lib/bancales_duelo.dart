part of 'bancales.dart';

// Encontrarse para jugar a Bancales en dos móviles, y lo que rodea a la partida.

extension _TextoCamino on Camino {
  String get nombre => switch (this) { Camino.lejos => 'Internet', Camino.cerca => 'Bluetooth', Camino.wifi => 'Wifi' };
  String get como => switch (this) {
        Camino.lejos => 'Le mandas un código por donde quieras y entra desde su casa. Los dos necesitáis internet.',
        Camino.cerca => 'Los dos móviles cerca y con el Bluetooth encendido. No hace falta wifi ni internet.',
        Camino.wifi => 'Los dos en la misma wifi, o uno en la zona wifi del otro. No hace falta internet.',
      };
}

class _Campo extends StatelessWidget {
  const _Campo({required this.clave, required this.largo, required this.alCambiar, this.control, this.codigo = false});
  final String clave;
  final int largo;
  final TextEditingController? control;
  final bool codigo;
  final void Function(String) alCambiar;
  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, double w) => OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
    return TextField(
      key: ValueKey(clave),
      controller: control,
      maxLength: largo,
      textAlign: TextAlign.center,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: codigo ? TextCapitalization.characters : TextCapitalization.words,
      cursorColor: musgo,
      style: codigo ? titulo(30).copyWith(letterSpacing: 8) : titulo(24),
      decoration: InputDecoration(counterText: '', filled: true, fillColor: Colors.white, enabledBorder: b(raya, 1.5), focusedBorder: b(musgo, 2.5)),
      onChanged: alCambiar,
    );
  }
}

/// Abrir una partida en dos móviles o entrar en la de otra persona.
class RedBancales extends StatefulWidget {
  const RedBancales({super.key, required this.memoria, this.camino});
  final Memoria memoria;
  final Camino? camino;
  static const clave = 'bancales_red';
  @override
  State<RedBancales> createState() => _RedBancalesState();
}

class _RedBancalesState extends State<RedBancales> {
  Memoria get m => widget.memoria;
  late final _nombre = TextEditingController(text: Yo.nombreEn(m));
  late Camino por = widget.camino ?? Camino.hay.first;
  String? _error;
  bool _abriendo = false;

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

  Future<void> _entra(DueloBancales d, [String? codigo]) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DueloBancalesPantalla(duelo: d, memoria: m, camino: por, codigo: codigo)));

  Mesa? _aMedias() {
    try {
      final t = m.aMedias(RedBancales.clave);
      return t == null ? null : Mesa.deJson(jsonDecode(t) as Mensaje);
    } catch (_) {
      return null;
    }
  }

  Future<void> _abre() async {
    if (_abriendo || !_conNombre()) return;
    toque('b_toca');
    _falla(null);
    Mesa? p = _aMedias();
    if (p != null) {
      final sigue = await _pregunta(context, 'Tienes una partida a medias', 'Sigue donde la dejasteis, con quien entre ahora.', 'Seguirla', 'Empezar otra');
      if (sigue == null) return;
      if (!sigue) p = null;
    }
    if (!mounted) return;
    final n = p?.monte.n ?? await _tamano(context, 'Tu partida', 'Las mismas tres cartas para los dos. En la revancha se cambian los colores.');
    if (n == null || !mounted) return;
    final d = BancalesAbierto(Yo.de(m, _nombre.text), sigue: p, casillas: n, alGuardar: (x) => m.guarda(RedBancales.clave, x));
    setState(() => _abriendo = true);
    String? codigo, falla;
    try {
      codigo = await d.abreEn(por, puertoBancales);
    } on NoSePuede catch (e) {
      falla = e.por;
    } catch (_) {
      falla = 'No se ha podido abrir la partida. Prueba otra vez en unos segundos.';
    }
    if (mounted) setState(() => _abriendo = false);
    if (falla != null || !mounted) {
      d.dispose();
      return _falla(falla);
    }
    await _entra(d, codigo);
  }

  Future<void> _une() async {
    if (_abriendo || !_conNombre()) return;
    toque('b_toca');
    _falla(null);
    final yo = Yo.de(m, _nombre.text);
    if (por == Camino.cerca) return _entra(BancalesInvitado.por(yo, () => entraCerca('bancales')));
    final x = await Navigator.push<Object>(context, MaterialPageRoute(builder: (_) => UnirseBancales(por)));
    if (!mounted) return;
    if (x is String) await _entra(BancalesInvitado.por(yo, () => ViaLejos.entra(x)));
    if (x is InternetAddress) await _entra(BancalesInvitado(yo, x));
  }

  @override
  Widget build(BuildContext context) => _marco(
        context,
        'En dos móviles',
        ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          Text('¿Cómo te llaman?', textAlign: TextAlign.center, style: letra(16, color: suave)),
          const SizedBox(height: 6),
          _Campo(clave: 'nombre', control: _nombre, largo: 12, alCambiar: (_) => _error == null ? null : _falla(null)),
          if (_error case final e?) Padding(padding: const EdgeInsets.only(top: 10), child: Text(e, textAlign: TextAlign.center, style: letra(15, color: coral))),
          const SizedBox(height: 20),
          if (Camino.hay.length > 1)
            Row(children: [
              for (final (k, c) in Camino.hay.indexed) ...[
                if (k > 0) const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: c == por,
                    child: GestureDetector(
                      key: ValueKey('por_${c.name}'),
                      onTap: () {
                        toque('b_toca');
                        setState(() {
                          por = c;
                          _error = null;
                        });
                      },
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(color: c == por ? const Color(0xFFFFE9B8) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: c == por ? sol : raya, width: c == por ? 2.5 : 1.2)),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(c.nombre, style: letra(15, gorda: true))),
                      ),
                    ),
                  ),
                ),
              ],
            ]),
          const SizedBox(height: 10),
          Text(por.como, textAlign: TextAlign.center, style: letra(15, color: suave)),
          const SizedBox(height: 22),
          Boton(_abriendo ? 'Abriendo…' : por == Camino.lejos ? 'Invitar' : 'Abrir partida', _abriendo ? null : _abre, key: const ValueKey('abrir'), alto: 56, tam: 20),
          const SizedBox(height: 10),
          Boton('Unirme', _abriendo ? null : _une, key: const ValueKey('unirme'), lleno: false, alto: 56, tam: 20),
        ]),
      );
}

/// Encontrar la partida de otra persona: en la lista de la wifi, con su código o pegando la invitación. Vuelve con una dirección o un código.
class UnirseBancales extends StatefulWidget {
  const UnirseBancales(this.por, {super.key, this.con = _abiertas, this.mias = redes});
  final Camino por;
  static Future<List<Hallada>> _abiertas() => busca(puertoBancales);
  final Future<List<Hallada>> Function() con;
  final Future<List<InternetAddress>> Function() mias;
  @override
  State<UnirseBancales> createState() => _UnirseBancalesState();
}

class _UnirseBancalesState extends State<UnirseBancales> {
  late final Rastreador? _r = widget.por == Camino.wifi ? (Rastreador(con: widget.con, mias: widget.mias)..addListener(() => setState(() {}))) : null;
  String? _error;

  @override
  void initState() {
    super.initState();
    _r;
  }

  @override
  void dispose() {
    _r?.dispose();
    super.dispose();
  }

  Future<void> _pega() async {
    toque('b_toca');
    final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text, c = t == null ? null : codigoEn(t);
    if (!mounted) return;
    c == null ? setState(() => _error = 'Lo que has copiado no es una invitación. Copia el mensaje entero y prueba otra vez.') : Navigator.pop<Object>(context, c);
  }

  Future<void> _escribe(String t) async {
    if (_error != null) setState(() => _error = null);
    if (_r case final r?) {
      final a = await r.codigo(t);
      if (a != null && mounted) Navigator.pop<Object>(context, a);
    } else if (t.length >= largoSala) {
      final c = codigoEn(t);
      c == null ? setState(() => _error = 'Ese código no puede ser. Son $largoSala letras, sin vocales.') : Navigator.pop<Object>(context, c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _r, e = _error ?? r?.error;
    return _marco(
      context,
      'Unirme',
      ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
        if (r == null) ...[
          Text('Copia el mensaje que te han mandado y pégalo aquí.', textAlign: TextAlign.center, style: letra(16)),
          const SizedBox(height: 14),
          Boton('Pegar invitación', _pega, key: const ValueKey('pegar'), alto: 56),
        ] else if (r.hay.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text(r.sinRed ? 'No estás en ninguna wifi. Conéctate a la de la otra persona, o a la que comparta su móvil.' : 'Buscando partidas en esta wifi…', textAlign: TextAlign.center, style: letra(16, color: suave)))
        else
          for (final h in r.hay) Padding(padding: const EdgeInsets.only(bottom: 10), child: Boton('Jugar con ${h.nombre}', () => Navigator.pop<Object>(context, h.donde), key: ValueKey('con_${h.nombre}'), alto: 56)),
        const SizedBox(height: 26),
        Text(r == null ? 'O escribe el código' : '¿No aparece? Escribe el código de su pantalla', textAlign: TextAlign.center, style: letra(15, color: suave)),
        const SizedBox(height: 8),
        _Campo(clave: 'escribe', largo: r == null ? largoSala : 4, codigo: true, alCambiar: _escribe),
        if (e != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(e, textAlign: TextAlign.center, style: letra(15, color: coral))),
      ]),
    );
  }
}

/// Espera a que llegue alguien y mantiene la partida mientras los dos sigan.
class DueloBancalesPantalla extends StatefulWidget {
  const DueloBancalesPantalla({super.key, required this.duelo, required this.memoria, this.camino = Camino.wifi, this.codigo});
  final DueloBancales duelo;
  final Memoria memoria;
  final Camino camino;
  final String? codigo;
  @override
  State<DueloBancalesPantalla> createState() => _DueloBancalesPantallaState();
}

class _DueloBancalesPantallaState extends State<DueloBancalesPantalla> {
  DueloBancales get d => widget.duelo;
  int _vez = 0;

  @override
  void initState() {
    super.initState();
    d.addListener(_cambia);
    // La pantalla no se apaga mientras piensa la otra persona.
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
  }

  @override
  void dispose() {
    d.removeListener(_cambia);
    d.dispose();
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    super.dispose();
  }

  void _cambia() {
    if (!mounted) return;
    if (_vez == 0 && d.vez > 0) golpe('b_agua');
    _vez = d.vez;
    setState(() {});
  }

  Future<void> _manda(BuildContext boton, String codigo) async {
    toque('b_toca');
    final caja = boton.findRenderObject()! as RenderBox;
    try {
      await SharePlus.instance.share(ShareParams(text: invitacionBancales(codigo), sharePositionOrigin: caja.localToGlobal(Offset.zero) & caja.size));
    } catch (_) {
      // Sin nada con que mandarla queda el código, que está a la vista.
    }
  }

  Future<void> _volver() async {
    if (d.estado != null && d.cerrada == null && !d.acabado) {
      final si = await _pregunta(context, '¿Dejar la partida?', d.lado == 0 ? 'Se guarda en tu móvil. Podréis seguirla si vuelves a abrirla.' : 'Podrás volver mientras ${d.rival} no la cierre.', 'Seguir jugando', 'Salir');
      if (si != false) return;
    }
    if (mounted) Navigator.pop(context);
  }

  Widget _espera(BuildContext context) => _marco(
        context,
        'En dos móviles',
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Canto(negra, 64), SizedBox(width: 14), Canto(blanca, 64)]),
              const SizedBox(height: 18),
              Text(d.lado == 0 ? 'Esperando a la otra persona…' : widget.camino == Camino.cerca ? 'Buscando la partida…' : 'Entrando…', textAlign: TextAlign.center, style: titulo(25)),
              const SizedBox(height: 12),
              Text(
                d.lado == 1
                    ? (widget.camino == Camino.cerca ? 'Acerca los móviles. La otra persona tiene que haber abierto la partida.' : 'La otra persona tiene que estar en el juego.')
                    : switch (widget.camino) {
                        Camino.lejos => 'Manda la invitación. Empezáis en cuanto entre.',
                        Camino.cerca => 'En el otro móvil: Bancales, «En dos móviles», «Bluetooth», «Unirme».',
                        Camino.wifi => 'En el otro móvil: Bancales, «En dos móviles», «Wifi», «Unirme». Si no aparece, este es el código:',
                      },
                textAlign: TextAlign.center,
                style: letra(16, color: suave),
              ),
              if (widget.codigo case final c?) ...[
                const SizedBox(height: 12),
                FittedBox(fit: BoxFit.scaleDown, child: Text(c.split('').join(' '), key: const ValueKey('codigo'), style: titulo(46, color: musgo))),
                if (widget.camino == Camino.lejos) ...[
                  const SizedBox(height: 18),
                  Builder(builder: (b) => SizedBox(width: double.infinity, child: Boton('Mandar invitación', () => _manda(b, c), key: const ValueKey('mandar'), alto: 56))),
                ],
              ],
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (hecho, _) => hecho ? null : _volver(),
        child: switch ((d.cerrada, d.estado)) {
          (final String t, _) => _marco(
              context,
              'En dos móviles',
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(26),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [Text(t, textAlign: TextAlign.center, style: titulo(22)), const SizedBox(height: 24), Boton('Volver', _volver, key: const ValueKey('fuera'))]),
                ),
              ),
            ),
          (_, final Mesa p) => BancalesJuego(key: ValueKey(d.vez), partida: Partida(Modo.red, p.monte, semilla: p.semilla), memoria: widget.memoria, red: d),
          _ => _espera(context),
        },
      );
}

/// Dos salidas y una explicación. Verdadero, la principal; nada, si se cierra sin elegir.
Future<bool?> _pregunta(BuildContext context, String t, String x, String si, String no) => showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: papel,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t, style: titulo(24)),
            const SizedBox(height: 6),
            Text(x, style: letra(16, color: suave)),
            const SizedBox(height: 16),
            Boton(si, () => Navigator.pop(c, true), key: const ValueKey('si')),
            const SizedBox(height: 10),
            Boton(no, () => Navigator.pop(c, false), key: const ValueKey('no'), lleno: false),
          ]),
        ),
      ),
    );

/// Una frase corta para la otra persona.
Future<void> _habla(BuildContext context, DueloBancales d) async {
  final n = await showModalBottomSheet<int>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: papel,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, t) in frasesBancales.indexed) Padding(padding: const EdgeInsets.only(bottom: 8), child: Boton(t, () => Navigator.pop(c, i), key: ValueKey('frase$i'), lleno: false, alto: 48, tam: 17))]),
      ),
    ),
  );
  if (n != null) d.dice(n);
}
