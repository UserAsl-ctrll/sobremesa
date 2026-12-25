part of 'aldea.dart';

/// Lo que mandas sobre el mapa: qué persigues, qué cartas coges, las órdenes en mitad de una horda, quién se ha perdido, qué hace cada
/// edificio y los consejos.

// ---------------------------------------------------------------- Consejos

/// Salen una vez, cuando toca, y se pueden releer en «Cómo se juega». El orden no se cambia: se guarda cuáles se han visto por su puesto.
/// Para añadir uno, al final: icono, título, texto y cuándo.
final _consejos = <(String, String, String, bool Function(Aldea))>[
  ('i_puerta', 'Hay gente perdida', 'Los bocadillos del bosque son de los vuestros. Toca uno y manda a alguien, o ve tú.', (a) => a.perdidos.isNotEmpty),
  ('i_obra', 'Esto crece como tú digas', 'Toca un solar libre y elige qué levantar. Toca un edificio para ver qué hace y quién vive dentro.', (a) => a.casas.where((c) => c.hecha).length > 2),
  ('i_calavera', 'De noche viene algo', 'Tienes tres órdenes. La bandera junta a quien pelea donde tú digas. El fuego quema a quien lo pise. La campana levanta a todo el mundo, y mañana te lo recordarán.', (a) => a.ataque),
  ('i_oficio', 'Dos cosas van primero', 'Arriba están el fuego, la comida, el techo y la confianza. Toca uno y ponlo por delante. Caben dos: lo demás se resiente.', (a) => a.dia >= 2 && !a.ataque),
  ('i_mundo', 'El valle es grande', 'Aléjate con dos dedos. Hay sitios donde buscar, otras aldeas y alguna cosa rara. Toca y manda gente, o ve en persona.', (a) => !a.fundando),
  ('i_aviso', 'Se ve venir una horda', 'La flecha roja dice por dónde. Hay hasta la noche para reforzar ese lado y clavar la bandera.', (a) => a.hordaCerca != null),
  ('amor', 'Se acuerdan de todo', 'Lo que prometes, lo que perdonas y a quién ayudas queda apuntado, y se comenta. Quien te quiere te avisa. Quien no, un día actúa.', (a) => a.dia >= 4),
  ('i_idea', 'Aprenden de verdad', 'Cada minion prueba, compara y copia a quien le va bien. «Bien hecho» y «Así no» cambian lo que hará la próxima vez.', (a) => a.dia >= 5),
  ('i_gente', 'Ya hay bandos', 'Quienes piensan parecido se juntan y piden cosas. Contentar a unos molesta a otros. Están en el botón de las tres rayas, Gente.', (a) => a.conocidas.isNotEmpty),
  ('i_ley', 'Tú pones las normas', 'Raciones, castigos, jornada… En democracia te las pueden tumbar. En dictadura nadie te dirá la verdad.', (a) => a.dia >= 7),
  ('i_sol', 'Solo mirar', 'Toca la nieve y se van los mandos. Toca otra vez y vuelven. Para encontrarte, la corona.', (a) => a.paso > 60 && !a.ataque),
];

class _Consejo extends StatelessWidget {
  const _Consejo(this.k, this.alCerrar);
  final int k;
  final VoidCallback alCerrar;
  @override
  Widget build(BuildContext context) {
    final (i, t, s, _) = _consejos[k];
    return _Entra(
      key: ValueKey('consejo_$k'),
      child: Container(
        key: const ValueKey('consejo'),
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: _hoja(papel, sombra: 3, curva: 22),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 4), child: Icono(i, 34)),
          const SizedBox(width: 10),
          Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: ax(Letra.boton, color: _naranja)), Text(s, style: ax(Letra.texto))])),
          _redonda('i_cierra', 'Entendido', alCerrar, key: const ValueKey('consejo_cierra')),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Lo que se persigue

/// El objetivo de ahora: un disco con lo que se lleva hecho. Al tocarlo, todo lo demás.
class _Meta extends StatelessWidget {
  const _Meta(this.a, this.alTocar);
  final Aldea a;
  final VoidCallback? alTocar;
  @override
  Widget build(BuildContext context) {
    final o = a.objetivo, horda = a.hordaCerca != null && !a.fundando;
    if (o == null) return const SizedBox();
    return Semantics(
      button: true,
      label: '${o.titulo}. ${o.texto}',
      child: GestureDetector(
        key: const ValueKey('objetivo'),
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: SizedBox.square(dimension: 48, child: CustomPaint(painter: _AroPintor(o.avance?.clamp(0, 1) ?? 0, horda, false), child: Center(child: Icono(horda ? 'i_calavera' : a.pesquisa ? 'i_puerta' : a.fundando ? 'v_escudo' : 'i_libro', 24)))),
      ),
    );
  }
}

/// La fundación, la horda que viene, la historia y las cartas que lleváis.
Future<void> _panelMeta(BuildContext context, Aldea a) => _panel(context, 'Lo que os espera', (x, pinta) {
      final o = a.objetivo, p = a.plaga;
      return [
        if (a.fundando)
          for (final h in a.hitos)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                Container(width: 34, height: 34, alignment: Alignment.center, decoration: _hoja(h.hecho ? salvia : papel2, curva: 17), child: h.hecho ? const Icono('i_hecho', 22) : null),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(h.nombre, style: ax(Letra.boton)),
                    if (!h.hecho) ...[Text('${h.texto}.', style: ax(Letra.texto)), const SizedBox(height: 4), _barra(h.avance, color: brasa)],
                  ]),
                ),
              ]),
            )
        else if (o != null)
          _caja([Text(o.titulo, style: ax(Letra.titulo)), Text('${o.texto}.', style: ax(Letra.texto)), if (o.avance case final v?) ...[const SizedBox(height: 6), _barra(v.clamp(0, 1), color: brasa)]], viva: true),
        if (a.pesquisa) ...[const SizedBox(height: 12), Boton('Abrir el cuaderno', () => unawaited(_panelCaso(x, a).then((_) => pinta())), key: const ValueKey('cuaderno'), dibujo: const Icono('i_puerta', 28), sub: '¿Quién abrió la puerta?')],
        _rotulo('Lo que sale del bosque'),
        Text('${p.nombre}. ${p.mania}.', style: ax(Letra.texto)),
        const SizedBox(height: 4),
        Text('Con las hordas grandes viene ${p.jefe}. ${p.jefeHace}.', style: ax(Letra.texto, color: pizarra)),
        if (a.hordaCerca != null) Text('Esta noche, por el ${a.hordaLado}: ${[for (final (m, n) in a.prevista) '$n ${n == 1 ? _clase(m).$1 : _clase(m).$2}'].join(', ')}.', key: const ValueKey('prevista'), style: ax(Letra.boton, color: rojoA)),
        if (a.capitulo > 0 || a.diario.isNotEmpty) ...[
          _rotulo(a.trama.nombre),
          for (final t in a.diario) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t, style: ax(Letra.texto))),
        ],
        if (a.ventajas.isNotEmpty) ...[
          _rotulo('Lo que tenéis a favor'),
          for (final v in a.ventajas)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [Icono('v_${v.icono}', 36), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.nombre, style: ax(Letra.boton)), Text(v.texto, style: ax(Letra.texto, color: pizarra))]))]),
            ),
        ],
      ];
    }, icono: 'i_sol', color: Tono.economia);

/// Cada clase de lo que viene, por lo que hace: una y varias.
(String, String) _clase(Muerto m) => switch (m) {
      Muerto.normal => ('de los lentos', 'de los lentos'),
      Muerto.corredor => ('que corre', 'que corren'),
      Muerto.bruto => ('que rompe muros', 'que rompen muros'),
      Muerto.saqueador => ('que roba', 'que roban'),
      Muerto.chillon => ('que grita y los acelera', 'que gritan y los aceleran'),
      Muerto.hinchado => ('que revienta', 'que revientan'),
      Muerto.topo => ('que pasa por debajo', 'que pasan por debajo'),
      Muerto.jefe => ('que los guía', 'que los guían'),
    };

// ---------------------------------------------------------------- Una carta de tres

class _Cartas extends StatelessWidget {
  const _Cartas(this.a, this.alCoger);
  final Aldea a;
  final void Function(Ventaja?) alCoger;
  @override
  Widget build(BuildContext context) => _Entra(
        key: const ValueKey('entran_cartas'),
        child: Container(
          key: const ValueKey('cartas'),
          decoration: _hoja(papel, sombra: 4, curva: 26),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(a.oferta.first.deInicio ? '¿Qué salvasteis al huir?' : 'Habéis aguantado. ¿Qué os quedáis?', style: ax(Letra.cabecera)),
              Text('Una de tres, para toda la partida.', style: ax(Letra.texto, color: pizarra)),
              for (final v in a.oferta) ...[const SizedBox(height: 10), Boton(v.nombre, () => alCoger(v), key: ValueKey('carta_${v.name}'), sub: v.texto, fuerte: false, dibujo: Icono('v_${v.icono}', 48))],
              const SizedBox(height: 8),
              Center(child: Tecla(key: const ValueKey('sin_carta'), alTocar: () => alCoger(null), child: Center(widthFactor: 1, heightFactor: 1, child: Text('Ninguna', style: ax(Letra.texto))))),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- Órdenes

/// Las tres órdenes. La que está puesta espera a que toques el mapa.
Widget _tresOrdenes(Aldea a, Orden? puesta, void Function(Orden) alMandar) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        for (final (k, o) in Orden.values.indexed)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: k == 0 ? 0 : 8),
              child: Tecla(
                key: ValueKey('orden_${o.name}'),
                dice: '${o.nombre}. ${a.pegaOrden(o) ?? o.texto}',
                minimo: 60,
                elegida: puesta == o,
                color: puesta == o ? salvia : Tono.tabla,
                relleno: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                alTocar: a.pegaOrden(o) == null ? () => alMandar(o) : null,
                child: ExcludeSemantics(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                    Opacity(opacity: a.pegaOrden(o) == null ? 1 : .45, child: Icono('v_${o.name}', 28)),
                    if (a.espera(o) > 0) Padding(padding: const EdgeInsets.fromLTRB(10, 6, 10, 5), child: _barra(1 - a.espera(o), color: Tono.saber, alto: 8)) else FittedBox(fit: BoxFit.scaleDown, child: Text(o.nombre, style: ax(Letra.nota))),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );

// ---------------------------------------------------------------- Lo que se toca en el mapa

/// La barra de abajo cuando se toca algo: un dibujo, un nombre, lo que hay que saber y qué se puede hacer.
class _BarraDe extends StatelessWidget {
  const _BarraDe(this.clave, this.titulo, this.dibujo, this.dentro, this.alCerrar, {this.pie});
  final String clave, titulo;
  final Widget dibujo;
  final List<Widget> dentro;
  final VoidCallback alCerrar;

  /// El botón grande. Fuera de lo que se desliza, para que se vea siempre entero.
  final Widget? pie;
  @override
  Widget build(BuildContext context) => Container(
        key: ValueKey('barra_$clave'),
        padding: const EdgeInsets.all(12),
        decoration: _hoja(papel, sombra: 3, curva: 26),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            dibujo,
            const SizedBox(width: 10),
            Expanded(child: Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: ax(Letra.titulo))),
            _redonda('i_cierra', 'Cerrar', alCerrar, key: ValueKey('cierra_$clave')),
          ]),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .42 - (pie == null ? 0 : 66)),
            child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: dentro)),
          ),
          if (pie != null) ...[const SizedBox(height: 10), pie!],
        ]),
      );
}

Widget _granTecla(String clave, String t, VoidCallback? f, {bool fuerte = true}) => Tecla(
      key: ValueKey(clave),
      minimo: 56,
      color: fuerte ? naranjaA : Tono.tabla,
      alTocar: f,
      child: Center(heightFactor: 1, child: Text(t, textAlign: TextAlign.center, style: ax(Letra.boton, color: f == null ? Tono.letraApagada : tintaA))),
    );

Widget _barraPerdidos(Aldea a, Perdidos g, {required VoidCallback alMandar, required VoidCallback alIr, required VoidCallback alCerrar}) {
  final va = a.persona(g.quien);
  return _BarraDe('perdidos', '«${g.grito}»', const Icono('chisme', 40), [
    Text(va != null ? '${va.nombre} va a buscar a quien grita.' : a.puedeBuscar(g) ? 'Se oye en el bosque, a ${(g.sitio.a(centro)).round()} pasos del fuego.' : 'Ahora no puede ir nadie: se sale de seis a ocho de la tarde, y sin nada rondando.', style: ax(Letra.texto)),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: _granTecla('manda_buscar', 'Mandar a buscar', a.puedeBuscar(g) ? alMandar : null)),
      const SizedBox(width: 8),
      _granTecla('voy_buscar', 'Voy yo', a.enPie ? alIr : null, fuerte: false),
    ]),
  ], alCerrar);
}

/// Un edificio: qué hace, quién hay y, si se puede, cómo mejora.
Widget _barraCasa(Aldea a, Casa h, {required void Function(Proyecto) alPedir, required void Function(Persona) alVer, required VoidCallback alCerrar}) {
  final viven = [for (final p in a.gente) if (h.camas > 0 && p.hogar == h.parcela) p], dentro = [for (final p in a.gente) if (!viven.contains(p) && (p.sitio.x - h.sitio.x).abs() < 1.6 && (p.sitio.y - h.sitio.y).abs() < 1.6) p];
  final p = a.proyectos.where((p) => p.casa == h).firstOrNull, manos = a.cuantos(Oficio.constructor), que = h.futuro ?? h.que;
  return _BarraDe('casa', h.nombre, _planoDe(h.que, max(1, h.nivel), 56), [
    Text('${h.que.texto}.', style: ax(Letra.texto)),
    if (h.enObra) ...[
      const SizedBox(height: 6),
      _barra(h.avance, color: brasa),
      const SizedBox(height: 4),
      Text('${h.hecha ? 'Se está convirtiendo en ${que.nombreEn(h.futuro == null ? h.nivel + 1 : 1).toLowerCase()}' : 'En obras'}. ${a.fundando ? 'Arrima el hombro todo el mundo' : manos == 0 ? 'No construye nadie: pon Obras por delante en Economía' : manos == 1 ? 'Construye una persona' : 'Construyen $manos'}.', style: ax(Letra.texto, color: pizarra)),
    ],
    for (final (t, l) in [(viven.length == 1 ? 'Vive aquí' : 'Viven aquí ${viven.length} de ${h.camas}', viven), ('Ahora dentro', dentro)])
      if (l.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(t, style: ax(Letra.nota, color: pizarra)),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final p in l.take(6)) Semantics(button: true, label: p.nombre, child: GestureDetector(key: ValueKey('vive${p.id}'), onTap: () => alVer(p), child: _sello(p, 42, fondo: papel2))),
        ]),
      ],
    if (p != null && !h.enObra) ...[
      const SizedBox(height: 10),
      Text('${p.efecto}. ${_cuesta(p)}', style: ax(Letra.texto, color: pizarra)),
      const SizedBox(height: 6),
      _granTecla('mejora', a.pedido == p.clave ? 'Pedido' : 'Que sea ${p.nombre.toLowerCase()}', a.pedido == p.clave ? null : () => alPedir(p)),
    ],
  ], alCerrar);
}

Widget _barraMuro(Aldea a, {required void Function(Proyecto) alPedir, required VoidCallback alCerrar}) {
  final v = a.muro.fold(0.0, (n, t) => n + t.vida.clamp(0, 1)) / a.muro.length, rotos = a.muro.where((t) => t.roto).length, p = a.opcionesObra.where((p) => p.muro).firstOrNull;
  return _BarraDe('muro', a.fundando ? 'La empalizada, a medias' : 'El muro', const Icono('v_escudo', 44), [
    _barra(v, color: v < .5 ? rojoA : verdeA),
    const SizedBox(height: 4),
    Text('Está al ${(v * 100).round()} %. ${rotos == 0 ? 'Sin huecos' : rotos == 1 ? 'Hay un hueco' : 'Hay $rotos huecos'}.', style: ax(Letra.texto)),
    if (p != null) ...[const SizedBox(height: 8), _granTecla('mejora', a.pedido == p.clave ? 'En ello están' : p.nombre, a.pedido == p.clave ? null : () => alPedir(p))],
  ], alCerrar);
}

String _cuesta(Proyecto p) => p.muro ? 'Se paga tronco a tronco.' : 'Cuesta ${p.madera} de madera${p.piedra > 0 ? ' y ${p.piedra} de piedra' : ''}.';

/// Qué se levanta ahora. Lo que se pide va antes que nada; si no se pide, eligen ellos.
Future<Proyecto?> _panelObras(BuildContext context, Aldea a) => _panel<Proyecto>(context, '¿Qué levantamos?', (x, pinta) => [
      Text(a.fundando ? 'Se hará en el orden que digas.' : 'Hay ${a.maderaLibre.floor()} de madera y ${a.piedra.floor()} de piedra para obras. Lo que pidas va lo primero.', style: ax(Letra.texto)),
      for (final p in a.opcionesObra) ...[
        const SizedBox(height: 10),
        Boton(p.nombre, () {
          // Lo nuevo hay que ponerlo en algún sitio: eso se hace en el mapa.
          if (p.que != null && a.pedido != p.clave) return Navigator.pop(x, p);
          _toque('martillo1');
          a.pedido == p.clave ? a.sinPedido() : a.pide(p);
          pinta();
        }, key: ValueKey('obra_${p.clave}'), fuerte: a.pedido == p.clave, sub: '${p.por}. ${p.efecto}. ${_cuesta(p)}${a.alcanza(p) ? '' : ' Aún no llega'}', dibujo: p.muro || (p.que ?? p.casa?.que) == null ? const Icono('v_escudo', 48) : Icono(_iconoDe(p.casa?.que == Edificio.tienda ? Edificio.cabana : p.que ?? p.casa!.que, p.casa == null || p.casa!.que == Edificio.tienda ? 1 : p.casa!.nivel + 1), 48)),
      ],
      if (a.opcionesObra.isEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Ahora mismo no hay nada que levantar.', style: ax(Letra.boton))),
      if (a.pedido != null) ...[
        const SizedBox(height: 12),
        Center(child: Tecla(key: const ValueKey('sin_pedido'), alTocar: () {
          _toque();
          a.sinPedido();
          pinta();
        }, child: Text('Que elijan ellos', style: ax(Letra.texto)))),
      ],
    ], icono: 'i_obra', color: Tono.aldea);

/// Las dos cosas en las que se vuelca la aldea.
List<Widget> _loPrimero(Aldea a, VoidCallback pinta) => [
      Text('Elige hasta dos. La gente se reparte sola.', style: ax(Letra.texto)),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (_, z) => Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in Sector.values)
            SizedBox(
              width: (z.maxWidth - 8) / 2,
              child: Tecla(
                key: ValueKey('primero_${s.name}'),
                elegida: a.prioridades.contains(s),
                color: a.prioridades.contains(s) ? salvia : Tono.tabla,
                alTocar: () {
                  _toque();
                  a.prioriza(s);
                  pinta();
                },
                child: Row(children: [
                  Icono(_iconoSector[s]!, 30),
                  const SizedBox(width: 8),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(fit: BoxFit.scaleDown, child: Text(s.nombre, style: ax(Letra.boton))), Text('${a.enSector(s).length} en ello', style: ax(Letra.nota, color: pizarra))])),
                ]),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
    ];

/// El valle en pequeño, para elegir adónde ir. Es el mismo mapa del juego, visto de lejos.
class _ValleChico extends StatefulWidget {
  const _ValleChico(this.a, this.lugar, this.aldea, {this.alTocar, this.lleno = false});

  /// Llena la pantalla en vez de ir en un marco, y deja el sitio elegido arriba, que abajo va una hoja.
  final bool lleno;
  final Aldea a;
  final int lugar, aldea;
  final void Function(int lugar, int aldea)? alTocar;
  @override
  State<_ValleChico> createState() => _ValleChicoState();
}

class _ValleChicoState extends State<_ValleChico> {
  late final Mundo m = Mundo(widget.a, widget.a.semilla);
  @override
  void dispose() {
    m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.lleno
      ? _mapa()
      : Container(
          foregroundDecoration: BoxDecoration(border: Border.all(color: tintaA, width: 3), borderRadius: BorderRadius.circular(10)),
          child: ClipRRect(borderRadius: BorderRadius.circular(10), child: AspectRatio(aspectRatio: .92, child: _mapa())),
        );

  Widget _mapa() => LayoutBuilder(builder: (context, z) {
        final s = z.biggest, w = widget, donde = w.lugar >= 0 ? m.lugarEn(w.lugar) : w.aldea >= 0 ? m.valle.vecina(w.aldea) : null;
        m
          ..finura = MediaQuery.devicePixelRatioOf(context)
          ..escala = m.delValle(s) * (w.lleno ? 1.25 : 1)
          ..vista = donde == null ? deP(centro) : Offset.lerp(deP(centro), donde, w.lleno ? .55 : .8)! + Offset(0, w.lleno ? s.height * .2 / m.escala : 0)
          ..encuadra(s);
        return GestureDetector(
          key: const ValueKey('mundo'),
          onTapUp: w.alTocar == null
              ? null
              : (d) {
                  final t = m.enElValle(m.alDibujo(d.localPosition, s));
                  if (t?.$1 == 'lugar') w.alTocar!(t!.$2, -1);
                  if (t?.$1 == 'vecina' && w.a.vecinas[t!.$2].conocida && !w.a.vecinas[t.$2].caida) w.alTocar!(-1, t.$2);
                },
          child: CustomPaint(painter: MapaPintor(m, quieto: true), foregroundPainter: donde == null ? null : _Aro(m.enPantalla(donde, s), 6.4 * m.escala), size: Size.infinite),
        );
      });
}

/// Un aro alrededor del sitio elegido.
class _Aro extends CustomPainter {
  const _Aro(this.o, this.r);
  final Offset o;
  final double r;
  @override
  bool shouldRepaint(_Aro x) => x.o != o || x.r != r;
  @override
  void paint(Canvas c, Size s) {
    for (final (k, w) in const [(tintaA, 7.0), (naranjaA, 3.5)]) {
      c.drawCircle(o, r, Paint()
        ..color = k
        ..style = PaintingStyle.stroke
        ..strokeWidth = w);
    }
  }
}
