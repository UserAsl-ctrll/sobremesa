part of 'aldea.dart';

/// La película del invierno y su cartel. Qué se cuenta y dónde está cada cual lo dice `aldea_rollo.dart`; aquí solo se enseña.

const _iconoToma = {
  Toma.casa: 'm_casa', Toma.horda: 'i_calavera', Toma.boda: 'amor', Toma.nace: 'v_brote', Toma.muere: 'i_tumba', Toma.marcha: 'v_bolsillo', Toma.caso: 'i_puerta', //
  Toma.jefe: 'v_calavera', Toma.mando: 'i_ley', Toma.anos: 'i_luna', Toma.villa: 'm_aldea', Toma.muro: 'v_estaca', Toma.juntos: 'i_gente', Toma.supera: 'fiesta', //
};
const _sonidoToma = {Toma.casa: 'obra', Toma.muro: 'obra', Toma.horda: 'cuerno', Toma.muere: 'pena', Toma.marcha: 'pena', Toma.jefe: 'hallazgo', Toma.boda: 'hallazgo', Toma.nace: 'hallazgo', Toma.villa: 'hallazgo', Toma.caso: 'campana'};

/// Abre la película. La larga cuenta el invierno, o la partida entera con `todo`; la corta, la última semana.
Future<void> _proyecta(BuildContext context, Aldea a, {bool corta = false, bool todo = false}) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AldeaCine(a: a, corta: corta, todo: todo)));

class AldeaCine extends StatefulWidget {
  const AldeaCine({super.key, required this.a, this.corta = false, this.todo = false});
  final Aldea a;
  final bool corta, todo;
  @override
  State<AldeaCine> createState() => _AldeaCineState();
}

class _AldeaCineState extends State<AldeaCine> with SingleTickerProviderStateMixin {
  late final Plato plato = Plato(widget.a, widget.a.montaje(corta: widget.corta, de: widget.todo ? 1 : widget.corta ? widget.a.dia - 7 : null));
  late final Mundo mundo = Mundo(plato.a, plato.a.semilla, cine: true);
  late final Ticker _reloj = createTicker(_late);
  /// La película tiene su música, y la aldea calla mientras tanto.
  final _oido = Oido(() => ('calma', const {'viento': .3}));
  final _cartel = GlobalKey();
  Duration _ultimo = Duration.zero;
  double _t = 0;
  int _corte = -1;
  bool _fin = false, _manda = false;
  String? _aviso;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_corte >= 0) return;
    _corte = 0;
    // Quien pide menos movimiento va derecho al cartel, que cuenta lo mismo.
    if (MediaQuery.disableAnimationsOf(context)) return _acaba();
    // Los iconos de las frases, listos antes de que hagan falta.
    final ancho = (44 * MediaQuery.devicePixelRatioOf(context)).ceil();
    for (final c in plato.cortes) {
      if (c.escena case final e?) unawaited(precacheImage(ResizeImage(AssetImage('assets/aldea/${_iconoToma[e.que]}.webp'), width: ancho), context));
    }
    plato.pon(0);
    unawaited(_reloj.start());
  }

  @override
  void dispose() {
    _oido.cierra();
    _reloj.dispose();
    mundo.dispose();
    super.dispose();
  }

  void _late(Duration d) {
    final dt = min(.1, (d - _ultimo).inMicroseconds / 1e6);
    _ultimo = d;
    _t += dt;
    if (_t >= plato.dura) return setState(_acaba);
    final antes = (plato.pieEn(_t - dt), plato.diaEn(_t - dt).floor());
    _coloca(dt);
    final k = plato.cual(_t);
    if (k != _corte) {
      _corte = k;
      final q = plato.cortes[k].escena?.que;
      if (_sonidoToma[q] case final s?) _son(s, fuerza: .8);
      if (q == Toma.horda || q == Toma.jefe) mundo.temblor = .8;
    }
    if (antes != (plato.pieEn(_t), plato.diaEn(_t).floor()) || k > 0 && _tarde(_t) != _tarde(_t - dt)) setState(() {});
  }

  bool _tarde(double t) => t > plato.cortes.last.de + (plato.cortes.last.al - plato.cortes.last.de) * .45;

  void _coloca(double dt) {
    final eran = {for (final h in plato.a.casas) if (h.hecha) h.parcela: h.nivel}, primera = _t <= dt;
    plato.pon(_t);
    mundo
      ..reloj += dt
      ..antes = {...plato.antes};
    for (final h in primera ? const <Casa>[] : plato.a.casas) {
      if (h.nivel > (eran[h.parcela] ?? 0)) mundo.anade('obra', h.sitio, texto: '', color: const Color(0xFFFFE2A0));
    }
    mundo.avisa();
  }

  void _acaba() {
    _t = plato.dura;
    _reloj.stop();
    plato.pon(_t);
    mundo
      ..efectos.clear()
      ..temblor = 0
      ..antes = {};
    _fin = true;
  }

  void _para() {
    _toque();
    _reloj.isActive ? _reloj.stop() : unawaited(_reloj.start());
    _ultimo = Duration.zero;
    setState(() {});
  }

  void _otraVez() {
    _toque();
    setState(() {
      _t = 0;
      _corte = 0;
      _fin = false;
      _ultimo = Duration.zero;
    });
    unawaited(_reloj.start());
  }

  /// La vista de este segundo, dejando sitio debajo para la frase.
  void _encuadra(Size s, {bool cartel = false}) {
    final (p, ancho, _) = plato.camara(_t);
    final e = min(s.width, s.height * (cartel ? 1 : .62)) / ancho;
    mundo
      ..finura = MediaQuery.devicePixelRatioOf(context)
      ..escala = e
      ..vista = deP(p) + Offset(0, cartel ? 0 : s.height * .05 / e);
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.25, child: _fin ? _final() : _sala());

  Widget _sala() {
    final e = plato.pieEn(_t), a = plato.a, abre = plato.cual(_t) == 0, cierra = plato.cual(_t) == plato.cortes.length - 1;
    final quien = [for (final id in e?.quien ?? const <int>[]) ?plato.r.vecino(id)];
    // Al cerrar, primero cómo ha acabado y luego quién se acuerda de ti.
    final recuerda = cierra && _tarde(_t) ? widget.a.quienesRecuerdan(1).firstOrNull : null;
    final frase = e != null ? widget.a.pie(e) : abre ? (plato.r.desde < 48 && !widget.corta && plato.cortes.first.dia0 < 2 ? 'Todo empezó en este claro.' : 'Así estaba la aldea.') : recuerda != null ? '${recuerda.$1.nombre} no lo olvida: ${recuerda.$2}.' : cierra ? widget.a.desenlace : null;
    return Scaffold(
      backgroundColor: tintaA,
      body: Stack(children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            label: _reloj.isActive ? 'Parar la película' : 'Seguir con la película',
            child: GestureDetector(
              key: const ValueKey('cine'),
              behavior: HitTestBehavior.opaque,
              onTap: _para,
              child: RepaintBoundary(child: CustomPaint(painter: _CinePintor(mundo, _encuadra), size: Size.infinite)),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(children: [
              Row(children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: _tablero(Tono.tablero),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (a.ciclo > 1) Text('Invierno ${a.ciclo}', style: ax(Letra.nota, color: Tono.claraSuave)),
                    Text('Día ${a.diaInv}', key: const ValueKey('cine_dia'), style: _tallada(Letra.cabecera)),
                  ]),
                ),
                const Spacer(),
                Tecla(
                  key: const ValueKey('cine_salta'),
                  minimo: 52,
                  alTocar: () {
                    _toque();
                    setState(_acaba);
                  },
                  child: Center(widthFactor: 1, heightFactor: 1, child: Text('Saltar', style: ax(Letra.boton))),
                ),
              ]),
              Expanded(child: _reloj.isActive ? const SizedBox() : Center(child: IgnorePointer(child: _redonda('i_ritmo1', 'En pausa', null, tam: 84, color: naranjaA)))),
              if (frase != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _Entra(
                    key: ValueKey(frase),
                    child: Container(
                      key: const ValueKey('cine_pie'),
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: _hoja(papel, sombra: 3, curva: 24),
                      child: Row(children: [
                        if (recuerda != null && e == null) ...[_sello(recuerda.$1, 48), const SizedBox(width: 12)] else if (quien.isEmpty && e != null) ...[Icono(_iconoToma[e.que]!, 44), const SizedBox(width: 12)],
                        for (final v in quien.take(3)) Padding(padding: const EdgeInsets.only(right: 8), child: _sello(v.figura, quien.length > 2 ? 40 : 48, cara: _caraEn(e!.que))),
                        Expanded(child: Text(frase, style: ax(Letra.titulo))),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  static Cara _caraEn(Toma q) => switch (q) { Toma.boda || Toma.nace || Toma.juntos || Toma.supera => Cara.alegre, Toma.muere || Toma.marcha => Cara.triste, _ => Cara.normal };

  // ---------------------------------------------------------------- El cartel

  Widget _final() => Scaffold(
        backgroundColor: Tono.noche,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(children: [
                Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: RepaintBoundary(key: _cartel, child: _Cartel(widget.a, plato, mundo, _encuadra)))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (_aviso != null) _dicho(_aviso!),
                    Builder(builder: (x) => Boton(_manda ? 'Preparando la imagen…' : 'Compartir el cartel', _manda ? null : () => unawaited(_comparte(x)), key: const ValueKey('cine_comparte'))),
                    const SizedBox(height: 8),
                    Row(children: [
                      if (!MediaQuery.disableAnimationsOf(context)) ...[Expanded(child: Boton('Repetir', _otraVez, key: const ValueKey('cine_otra'), fuerte: false)), const SizedBox(width: 8)],
                      Expanded(child: Boton('Seguir', () => Navigator.pop(context), key: const ValueKey('cine_sigue'), fuerte: false)),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );

  Future<void> _comparte(BuildContext boton) async {
    _toque();
    final caja = boton.findRenderObject()! as RenderBox, sitio = caja.localToGlobal(Offset.zero) & caja.size;
    setState(() {
      _manda = true;
      _aviso = null;
    });
    try {
      final png = await _imagenDe(_cartel);
      final c = widget.a.codigo;
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png')],
        fileNameOverrides: const ['empalizada.png'],
        text: 'Mi aldea en Empalizada, día ${widget.a.diaInv}.${c == null ? '' : ' Juega este mismo valle con el código $c.'}',
        sharePositionOrigin: sitio,
      ));
    } catch (_) {
      if (mounted) setState(() => _aviso = 'No se ha podido compartir. Haz una captura: el código se lee en el cartel.');
    }
    if (mounted) setState(() => _manda = false);
  }
}

/// Lo que se ve de un trozo de pantalla, en PNG y a 1080 de ancho.
Future<Uint8List> _imagenDe(GlobalKey k) async {
  final r = k.currentContext!.findRenderObject()! as RenderRepaintBoundary, i = await r.toImage(pixelRatio: 1080 / r.size.width);
  final b = await i.toByteData(format: ImageByteFormat.png);
  i.dispose();
  return b!.buffer.asUint8List();
}

/// El mapa, con la cámara puesta justo antes de pintar.
class _CinePintor extends CustomPainter {
  _CinePintor(this.m, this.encuadra, {this.quieto = false}) : super(repaint: m);
  final Mundo m;
  final void Function(Size) encuadra;
  final bool quieto;
  late final _mapa = MapaPintor(m, quieto: quieto);
  @override
  bool shouldRepaint(_CinePintor o) => true;
  @override
  void paint(Canvas c, Size s) {
    encuadra(s);
    _mapa.paint(c, s);
  }
}

/// La historia en una hoja: la aldea, lo que pasó, quién se acuerda de ti y el código para jugar el mismo valle.
class _Cartel extends StatelessWidget {
  const _Cartel(this.a, this.plato, this.mundo, this.encuadra);
  final Aldea a;
  final Plato plato;
  final Mundo mundo;
  final void Function(Size, {bool cartel}) encuadra;
  @override
  Widget build(BuildContext context) {
    final cierra = a.verde || a.final_ != null, cr = cierra ? a.cronicaFinal : null, tomas = [for (final c in plato.cortes) ?c.escena], gente = cierra ? const <(Persona, String)>[] : a.quienesRecuerdan(), codigo = a.codigo;
    return Container(
      key: const ValueKey('cartel'),
      padding: const EdgeInsets.all(18),
      decoration: _hoja(papel, sombra: 3, curva: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 54, child: RotuloAldea()),
        const SizedBox(height: 10),
        Container(
          foregroundDecoration: BoxDecoration(border: Border.all(color: tintaA, width: 3), borderRadius: BorderRadius.circular(10)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(aspectRatio: 1.12, child: CustomPaint(painter: _CinePintor(mundo, (s) => encuadra(s, cartel: true), quieto: true))),
          ),
        ),
        const SizedBox(height: 14),
        Text(cr?.titulo ?? a.desenlace, textAlign: TextAlign.center, style: ax(Letra.cabecera)),
        const SizedBox(height: 6),
        Text([
          if (cr != null || !a.desenlace.startsWith('Día')) 'Día ${a.diaInv}${a.ciclo > 1 ? ' del invierno ${a.ciclo}' : ''}',
          'invierno ${a.invierno.nombre.toLowerCase()}',
          if (a.bajas > 0) '${a.bajas} abatidos',
        ].join(' · '), textAlign: TextAlign.center, style: ax(Letra.texto, color: pizarra)),
        const SizedBox(height: 12),
        if (cr != null)
          for (final f in [cr.frases.first, cr.frases.last, cr.epitafio]) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(f, style: ax(Letra.texto))),
        for (final t in cr != null ? tomas.take(3) : tomas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              switch (t.quien.firstOrNull) { final id? when plato.r.vecino(id) != null => _sello(plato.r.vecino(id)!.figura, 32, cara: _AldeaCineState._caraEn(t.que)), _ => SizedBox(width: 38, child: Center(child: Icono(_iconoToma[t.que]!, 34))) },
              const SizedBox(width: 10),
              Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: 'Día ${a.cuando(t.dia.floor())}. ', style: ax(Letra.texto, color: _naranja)), TextSpan(text: a.pie(t))]), style: ax(Letra.texto))),
            ]),
          ),
        if (gente.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Lo que recuerdan de ti', style: ax(Letra.titulo, color: _naranja)),
          for (final (p, r) in gente)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [_sello(p, 32), const SizedBox(width: 10), Expanded(child: Text('${p.nombre}: $r.', style: ax(Letra.texto)))]),
            ),
        ],
        if (codigo != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: _tablero(Tono.tablero),
            child: Column(children: [
              Text('Juega este mismo valle', textAlign: TextAlign.center, style: ax(Letra.boton, color: Tono.crema)),
              FittedBox(child: Text(codigo, key: const ValueKey('codigo'), style: _tallada(34))),
              Text('En Empalizada, toca «Tengo un código»', textAlign: TextAlign.center, style: ax(Letra.nota, color: Tono.claraSuave)),
            ]),
          ),
        ],
      ]),
    );
  }
}

// ---------------------------------------------------------------- El código de otra persona

/// Se escribe el código que te han mandado. Devuelve el valle, si existe.
Future<(int, Invierno)?> _panelCodigo(BuildContext context, {required bool pierde}) {
  var t = '';
  return _panel<(int, Invierno)>(context, 'Tengo un código', (x, pinta) {
    final v = valleDe(t), lleno = t.replaceAll(RegExp('[^A-Za-z0-9]'), '').length >= 7;
    return [
      Text('Está al pie del cartel que te han mandado. Empezarás en el mismo valle, con la misma gente y la misma dificultad. Lo demás depende de ti.', style: ax(Letra.boton)),
      const SizedBox(height: 14),
      TextField(
        key: const ValueKey('escribe_codigo'),
        autofocus: true,
        maxLength: 9,
        textAlign: TextAlign.center,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: TextCapitalization.characters,
        cursorColor: _naranja,
        style: ax(30).copyWith(letterSpacing: 4),
        decoration: InputDecoration(
          counterText: '',
          hintText: 'K7M-4QXB',
          hintStyle: ax(30, color: Tono.linea).copyWith(letterSpacing: 4),
          filled: true,
          fillColor: Tono.clara,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: tintaA, width: 2)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _naranja, width: 3)),
        ),
        onChanged: (s) {
          t = s;
          pinta();
        },
      ),
      const SizedBox(height: 8),
      Text(v != null ? 'Encontrado. Invierno ${v.$2.nombre.toLowerCase()}.' : lleno ? 'Ese código no existe. Mira que no falte ni sobre una letra.' : 'Son siete letras y números.', key: const ValueKey('dice_codigo'), style: ax(Letra.texto, color: v == null && lleno ? rojoA : pizarra)),
      const SizedBox(height: 12),
      Boton('Jugar este valle', v == null ? null : () => Navigator.pop(x, v), key: const ValueKey('juega_codigo'), sub: pierde ? 'La aldea de ahora se pierde' : null),
      // El teclado no puede tapar el botón.
      SizedBox(height: MediaQuery.viewInsetsOf(x).bottom),
    ];
  }, icono: 'v_mapa', color: Tono.saber);
}
