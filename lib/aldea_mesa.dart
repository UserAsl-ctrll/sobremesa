part of 'aldea.dart';

/// La mesa de obras: el plano de la aldea arriba y, debajo, la cola y todo lo que se puede levantar.
///
/// El plano se toca: un solar elige dónde, un edificio enseña en qué se convierte. Los números son el orden de la cola.
/// Las reglas están en `aldea_cola.dart`; aquí solo se pinta y se pide.
class AldeaMesa extends StatefulWidget {
  const AldeaMesa({super.key, required this.a});
  final Aldea a;

  /// En las pruebas, la cuadrilla no anda.
  static bool quieto = false;
  @override
  State<AldeaMesa> createState() => _AldeaMesaState();
}

/// En qué parte del catálogo va cada cosa.
const _estantes = [
  ('Dormir', [Edificio.tienda, Edificio.cabana]),
  ('Comer', [Edificio.almacen, Edificio.huerto]),
  ('Defender', [Edificio.torre, Edificio.calabozo]),
  ('Vivir mejor', [Edificio.taller, Edificio.enfermeria, Edificio.escuela]),
];

/// Un tiempo de obra, dicho como se habla.
String _plazo(double? d) => d == null
    ? 'No construye nadie'
    : d < .4
    ? 'Unas horas'
    : d < .8
    ? 'Medio día'
    : d < 1.4
    ? 'Un día'
    : d < 1.8
    ? 'Día y medio'
    : 'Unos ${d.round()} días';

/// Levantar una cabaña y convertir una tienda en cabaña no son lo mismo.
String _llama(Proyecto p) => p.casa?.que == Edificio.tienda ? 'De tienda a cabaña' : p.nombre;

class _AldeaMesaState extends State<AldeaMesa> {
  Aldea get a => widget.a;

  /// Lo que se está mirando: el proyecto, por qué no se puede y dónde iría.
  (Proyecto, String?)? _ve;
  int _solar = -1;

  /// Se mira la cola (0) o lo que se puede levantar (1).
  late int _pestana = a.cola.isEmpty ? 1 : 0;

  void _mira((Proyecto, String?)? x, {int en = -1}) {
    _toque();
    setState(() {
      _ve = x;
      _solar = x?.$1.que == null ? -1 : en >= 0 ? en : a.mejorSolar(x!.$1.que!);
    });
  }

  void _hecho(VoidCallback f) {
    _toque('martillo1');
    f();
    setState(() {
      _ve = null;
      _pestana = 0;
    });
  }

  /// Un dedo en el plano: lo más cerca que haya.
  void _tocaPlano(Punto o) {
    double cerca(int k) => parcelas[k].a(o);
    final libres = [...a.solares]..sort((x, y) => cerca(x).compareTo(cerca(y))), casas = [...a.casas]..sort((x, y) => cerca(x.parcela).compareTo(cerca(y.parcela)));
    final l = libres.isEmpty ? 99.0 : cerca(libres.first), c = casas.isEmpty ? 99.0 : cerca(casas.first.parcela);
    if (min(l, c) > 2.6) return;
    if (l <= c) {
      if (_ve?.$1.que != null) {
        _toque();
        return setState(() => _solar = libres.first);
      }
      // Un solar sin nada elegido: lo más sensato que quepa ahí.
      if (a.catalogo.where((x) => x.$1.que != null && x.$2 == null).toList() case final m when m.isNotEmpty) _mira(m.reduce((x, y) => y.$1.peso > x.$1.peso ? y : x), en: libres.first);
      return;
    }
    if (a.catalogo.where((x) => x.$1.casa == casas.first).firstOrNull case final x?) _mira(x);
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: PopScope(
          canPop: _ve == null,
          onPopInvokedWithResult: (ya, _) => ya ? null : _mira(null),
          child: Scaffold(
            backgroundColor: papel,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: LayoutBuilder(
                    builder: (_, z) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _cabecera(),
                      SizedBox(
                        height: min(z.maxWidth * .84, z.maxHeight * (z.maxHeight < 620 ? .33 : .38)),
                        child: LayoutBuilder(builder: (_, p) {
                          final pintor = _PlanoPintor(a, _ve?.$1, _solar);
                          return GestureDetector(
                            key: const ValueKey('plano'),
                            onTapUp: (d) => _tocaPlano(pintor.alSuelo(d.localPosition, p.biggest)),
                            child: Semantics(label: 'Plano de la aldea. ${a.casas.length} edificios y ${a.solares.length} solares libres', child: CustomPaint(painter: pintor, size: p.biggest)),
                          );
                        }),
                      ),
                      Expanded(child: _ve == null ? _lista() : _detalle(_ve!.$1, _ve!.$2)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _cabecera() => Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
        child: Row(children: [
          _redonda('i_atras', 'Volver', () => _ve == null ? Navigator.pop(context) : _mira(null), key: const ValueKey('cierra')),
          const SizedBox(width: 12),
          Expanded(child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: CustomPaint(painter: const _Rotulador(Tono.aldea), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: Text('Obras', style: ax(Letra.cabecera))))))),
          for (final (i, n, que) in [('i_lena', a.maderaLibre, 'de madera para obras'), ('piedra', a.piedra, 'de piedra')])
            Semantics(
              label: '${n.floor()} $que',
              excludeSemantics: true,
              child: Padding(padding: const EdgeInsets.only(left: 10), child: Row(children: [Icono(i, 24), const SizedBox(width: 4), Text('${n.floor()}', style: ax(Letra.boton))])),
            ),
        ]),
      );

  // ---------------------------------------------------------------- La cola y el catálogo

  Widget _lista() => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            for (final (k, t) in [a.cola.isEmpty ? 'En orden' : 'En orden: ${a.cola.length}', 'Levantar algo'].indexed) ...[
              if (k > 0) const SizedBox(width: 10),
              Expanded(
                child: Tecla(
                  key: ValueKey('hoja$k'),
                  elegida: _pestana == k,
                  color: _pestana == k ? salvia : Tono.tabla,
                  alTocar: () {
                    _toque();
                    setState(() => _pestana = k);
                  },
                  child: Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: ax(Letra.boton)))),
                ),
              ),
            ],
          ]),
        ),
        Expanded(child: ListView(key: PageStorageKey('mesa$_pestana'), padding: const EdgeInsets.fromLTRB(16, 0, 16, 28), children: _pestana == 0 ? _enOrden() : _catalogo())),
      ]);

  List<Widget> _enOrden() => [
        _Marcha(a),
        const SizedBox(height: 12),
        if (a.cola.isEmpty)
          Text('No has pedido nada, así que eligen ellos.', key: const ValueKey('cola_vacia'), style: ax(Letra.texto))
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: a.cola.length,
            proxyDecorator: (h, _, _) => Material(type: MaterialType.transparency, child: Transform.rotate(angle: -.012, child: h)),
            onReorderItem: (de, al) {
              _toque('martillo1');
              setState(() => a.mueve(de, al));
            },
            itemBuilder: (_, k) => ReorderableDelayedDragStartListener(key: ObjectKey(a.cola[k]), index: k, child: _fila(k)),
          ),
        if (a.cola.length > 1) Text('Se hace primero lo de arriba. Arrastra para cambiar el orden.', style: ax(Letra.nota, color: pizarra)),
        const SizedBox(height: 14),
        _manos(),
      ];

  List<Widget> _catalogo() {
    final l = a.catalogo;
    return [
      for (final (t, clases) in _estantes) ..._estante(t, [for (final x in l) if (clases.contains(x.$1.que ?? (x.$1.casa?.que == Edificio.tienda ? Edificio.cabana : x.$1.casa?.que)) || t == 'Defender' && x.$1.que == null && x.$1.casa == null) x]),
    ];
  }

  Widget _fila(int k) {
    final e = a.cola[k], c = a.casas.where((c) => c.parcela == e.tajo && c.enObra).firstOrNull, p = c == null ? a.proyectoDe(e.clave) : null, muro = e.clave == 'muro', ahora = a.tajo == e.tajo && e.empezada;
    final nombre = c != null ? (c.futuro ?? c.que).nombreEn(c.futuro != null || !c.hecha ? 1 : c.nivel + 1) : e.clave == 'ensanche' ? 'Muro más ancho' : p?.nombre ?? 'Obra';
    final avance = c?.avance ?? (e.tajo == Turno.ancho ? 1 - a.ensanche / 60 : 0.0);
    final como = muro
        ? (a.tramosFlojos == 1 ? 'Queda un tramo' : 'Quedan ${a.tramosFlojos} tramos')
        : e.empezada
        ? '${ahora ? _plazo(a.diasDeObra(c?.falta ?? a.ensanche)) : 'En pausa'}, va al ${(avance * 100).round()} %'
        : p == null
        ? ''
        : a.alcanza(p)
        ? (k == 0 ? 'Empieza enseguida' : 'Hay material')
        : _falta(p);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        key: ValueKey('cola$k'),
        decoration: _tablero(ahora ? naranjaA : Tono.tabla, veta: k * 3),
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.fromLTRB(10, 6, 0, 6),
        child: Row(children: [
          SizedBox(width: 26, child: Text('${k + 1}', textAlign: TextAlign.center, style: ax(Letra.boton).copyWith(fontSize: 19))),
          const SizedBox(width: 6),
          _dibujoDe(p, c, 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nombre, style: ax(Letra.boton)),
              Text('$como${e.suyo && !e.empezada ? '. Idea de la aldea' : ''}', style: ax(Letra.nota, color: ahora ? tintaA : p != null && !muro && !a.alcanza(p) ? rojoA : pizarra)),
              if (e.empezada && !muro) Padding(padding: const EdgeInsets.only(top: 4, bottom: 4), child: _barra(avance, alto: 7)),
            ]),
          ),
          if (!e.empezada || muro)
            Semantics(
              button: true,
              label: 'Quitar $nombre',
              child: InkWell(
                key: ValueKey('quita$k'),
                onTap: () {
                  _toque();
                  setState(() => a.quita(k));
                },
                child: const SizedBox(width: 44, height: 52, child: Icono('i_cierra', 20, pizarra)),
              ),
            ),
          ReorderableDragStartListener(
            index: k,
            child: Semantics(label: 'Mover $nombre', child: SizedBox(key: ValueKey('mueve$k'), width: 44, height: 52, child: const CustomPaint(painter: _AsaPintor()))),
          ),
        ]),
      ),
    );
  }

  String _falta(Proyecto p) {
    final m = (p.madera - a.maderaLibre).ceil(), r = (p.piedra - a.piedra).ceil();
    return '${m + r == 1 ? 'Falta' : 'Faltan'} ${[if (m > 0) '$m de madera', if (r > 0) '$r de piedra'].join(' y ')}';
  }

  Widget _dibujoDe(Proyecto? p, Casa? c, double t) {
    final e = c != null ? c.futuro ?? c.que : p?.que ?? (p?.casa?.que == Edificio.tienda ? Edificio.cabana : p?.casa?.que);
    if (e == null) return Icono('v_escudo', t * .84);
    return Icono(_iconoDe(e, c != null ? (c.futuro != null || !c.hecha ? 1 : c.nivel + 1) : p!.casa == null || p.casa!.que == Edificio.tienda ? 1 : p.casa!.nivel + 1), t);
  }

  Widget _manos() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
        Expanded(child: Text('Manos', style: ax(Letra.boton))),
        for (final (k, (t, _, _)) in manosObra.indexed)
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Tecla(
              key: ValueKey('manos$k'),
              elegida: a.brio == k,
              color: a.brio == k ? salvia : Tono.tabla,
              relleno: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
              alTocar: () {
                _toque();
                setState(() => a.ponManos(k));
              },
              child: Center(widthFactor: 1, heightFactor: 1, child: Text(t, style: ax(Letra.nota))),
            ),
          ),
      ]),
        const SizedBox(height: 6),
        Text(manosObra[a.brio].$3, key: const ValueKey('manos_nota'), style: ax(Letra.nota, color: pizarra)),
      ]);

  List<Widget> _estante(String t, List<(Proyecto, String?)> l) {
    // Tres cabañas que pueden crecer igual son una sola lámina.
    final unicos = <String, (Proyecto, String?)>{for (final x in l.reversed) '${x.$1.que}${x.$1.nombre}': x}.values.toList().reversed.toList();
    if (unicos.isEmpty) return const [];
    return [
      Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(t, style: ax(Letra.titulo))),
      LayoutBuilder(
        builder: (_, z) {
          final n = z.maxWidth > 520 ? 5 : 3, w = (z.maxWidth - 8 * (n - 1)) / n;
          return Wrap(spacing: 8, runSpacing: 8, children: [for (final x in unicos) SizedBox(width: w, child: _lamina(x.$1, x.$2))]);
        },
      ),
    ];
  }

  Widget _lamina(Proyecto p, String? pega) {
    final van = a.cola.where((e) => e.clave == p.clave && !e.empezada).length;
    return Stack(clipBehavior: Clip.none, children: [
      Tecla(
        key: ValueKey('obra_${p.clave}'),
        color: van > 0 ? salvia : Tono.tabla,
        dice: '${_llama(p)}. ${pega ?? _cuesta(p)}',
        relleno: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        alTocar: () => _mira((p, pega)),
        child: ExcludeSemantics(
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              Opacity(opacity: pega == null ? 1 : .38, child: _dibujoDe(p, null, 50)),
              const SizedBox(height: 4),
              Text(_llama(p), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: ax(Letra.nota, color: pega == null ? tintaA : pizarra)),
              const SizedBox(height: 2),
              if (pega != null) const Icon(Icons.lock_outline_rounded, size: 18, color: pizarra) else if (p.muro) const SizedBox(height: 18) else _precio(p),
            ]),
          ),
        ),
      ),
      if (van > 0) Positioned(right: -4, top: -6, child: Container(width: 24, height: 24, alignment: Alignment.center, decoration: BoxDecoration(color: naranjaA, shape: BoxShape.circle, border: Border.all(color: tinta, width: 1.6)), child: Text(van > 1 ? '×$van' : '${a.cola.indexWhere((e) => e.clave == p.clave && !e.empezada) + 1}', textScaler: TextScaler.noScaling, style: ax(Letra.nota)))),
    ]);
  }

  Widget _precio(Proyecto p) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (i, n, hay) in [('i_lena', p.madera, a.maderaLibre), if (p.piedra > 0) ('piedra', p.piedra, a.piedra)]) ...[
            Icono(i, 17),
            const SizedBox(width: 2),
            Text('$n', style: ax(Letra.nota, color: hay < n ? rojoA : pizarra)),
            const SizedBox(width: 5),
          ],
        ]),
      );

  // ---------------------------------------------------------------- Una obra, de cerca

  Widget _detalle(Proyecto p, String? pega) {
    final e = p.que ?? (p.casa?.que == Edificio.tienda ? Edificio.cabana : p.casa?.que), va = p.casa == null || p.casa!.que == Edificio.tienda ? 1 : p.casa!.nivel + 1, k = a.cola.indexWhere((x) => x.clave == p.clave && !x.empezada), cabe = a.cabe(p), nuevo = p.que != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), children: [
          Text(_llama(p), key: const ValueKey('obra_nombre'), style: ax(Letra.cabecera)),
          const SizedBox(height: 2),
          Text('${p.efecto}.', style: ax(Letra.texto)),
          if (e != null && e.crece.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: _crece(e, va)),
          const SizedBox(height: 10),
          if (pega != null)
            Text('$pega.', key: const ValueKey('obra_pega'), style: ax(Letra.boton, color: rojoA))
          else ...[
            if (!p.muro)
              Row(children: [
                _precio(p),
                const SizedBox(width: 8),
                Expanded(child: Text(a.alcanza(p) ? _plazo(a.diasDeObra(p.obra)) : '${_falta(p)}. Empieza en cuanto lleguen', style: ax(Letra.nota, color: a.alcanza(p) ? pizarra : rojoA))),
              ])
            else
              Text('Se paga tronco a tronco. ${a.tramosFlojos == 1 ? 'Queda un tramo' : 'Quedan ${a.tramosFlojos} tramos'}.', style: ax(Letra.nota, color: pizarra)),
            if (nuevo && _solar >= 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${a.porSitio(p.que!, _solar)}. Toca otro solar para cambiarlo.', key: const ValueKey('obra_sitio'), style: ax(Letra.nota, color: pizarra))),
          ],
        ]),
      ),
      if (pega == null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: a.cola.where((x) => !x.suyo).isEmpty
              ? _granTecla('obra_primero', nuevo ? 'Levantar aquí' : 'Empezar', () => _hecho(() => a.pide(p, en: _solar)))
              : Row(children: [
                  Expanded(child: _granTecla('obra_primero', 'Lo primero', () => _hecho(() => a.pide(p, en: _solar)))),
                  const SizedBox(width: 10),
                  Expanded(child: k >= 0 && !cabe ? _granTecla('obra_quita', 'Quitar', () => _hecho(() => a.quita(k)), fuerte: false) : _granTecla('obra_cola', cabe ? 'A la cola' : 'Cola llena', cabe ? () => _hecho(() => a.encola(p, en: _solar)) : null, fuerte: false)),
                ]),
        ),
    ]);
  }

  /// De tienda a casona: cómo se va haciendo grande. El marco naranja es lo que vas a pedir.
  Widget _crece(Edificio e, int va) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var n = 1; n <= e.crece.length + 1; n++) ...[
          if (n > 1) const Padding(padding: EdgeInsets.fromLTRB(2, 0, 2, 40), child: CustomPaint(size: Size(16, 10), painter: _FlechaPintor())),
          Expanded(
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: n == va ? _hoja(Tono.clara, borde: naranjaA, sombra: 1) : null,
                child: Opacity(opacity: n > va ? .45 : 1, child: Icono(_iconoDe(e, n), 38.0 + n * 9)),
              ),
              const SizedBox(height: 4),
              SizedBox(height: MediaQuery.textScalerOf(context).scale(38), child: Text(e.nombreEn(n), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: ax(Letra.nota, color: n == va ? tintaA : pizarra))),
            ]),
          ),
        ],
      ]);
}

/// Dos rayas: por aquí se agarra.
class _AsaPintor extends CustomPainter {
  const _AsaPintor();
  @override
  bool shouldRepaint(_AsaPintor o) => false;
  @override
  void paint(Canvas c, Size s) {
    for (final y in [-5.0, 0.0, 5.0]) {
      c.drawLine(s.center(Offset(-9, y)), s.center(Offset(9, y + .8)), _linea(2, pizarra));
    }
  }
}

class _FlechaPintor extends CustomPainter {
  const _FlechaPintor();
  @override
  bool shouldRepaint(_FlechaPintor o) => false;
  @override
  void paint(Canvas c, Size s) {
    final m = s.centerRight(Offset.zero);
    c
      ..drawLine(s.centerLeft(Offset.zero), m, _linea(1.6))
      ..drawLine(m, m + const Offset(-5, -4), _linea(1.6))
      ..drawLine(m, m + const Offset(-5, 4), _linea(1.6));
  }
}
