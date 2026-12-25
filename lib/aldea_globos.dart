part of 'aldea.dart';

/// Lo que avisa. Un disco pequeño a un lado, con el plazo en el borde, y al tocarlo un globo ligero que nunca llega abajo.
///
/// Los asuntos, los apuros, los avisos, los consejos y la bienvenida usan el mismo `_Aviso`.

class _Aviso extends StatelessWidget {
  const _Aviso({super.key, this.dibujo, required this.titulo, this.texto = '', this.dentro = const [], this.alCerrar, this.cierra = 'cierra_globo', this.claveTitulo, this.banda});
  final Widget? dibujo;
  final String titulo, texto, cierra;
  final List<Widget> dentro;
  final VoidCallback? alCerrar;
  final Key? claveTitulo;

  /// El color del borde cuando corre prisa.
  final Color? banda;

  @override
  Widget build(BuildContext context) => _Entra(
        key: ValueKey(titulo),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 330),
          decoration: BoxDecoration(
            color: const Color(0xF7FAEFD2),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: banda ?? tintaA, width: 2),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Material(
              type: MaterialType.transparency,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  if (dibujo != null) Padding(padding: const EdgeInsets.only(left: 10, top: 8), child: dibujo),
                  Expanded(child: Padding(padding: EdgeInsets.fromLTRB(10, 10, alCerrar == null ? 12 : 0, 2), child: Text(titulo, key: claveTitulo, style: ax(Letra.boton)))),
                  if (alCerrar != null)
                    Semantics(
                      button: true,
                      label: 'Recoger',
                      child: InkWell(key: ValueKey(cierra), onTap: alCerrar, child: const SizedBox(width: 44, height: 44, child: Icono('i_cierra', 20, pizarra))),
                    ),
                ]),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (texto.isNotEmpty) Text(texto, style: ax(Letra.nota)),
                      ...dentro,
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}

/// Una respuesta: qué haces y qué pasará.
class _Opcion extends StatelessWidget {
  const _Opcion(this.t, this.alTocar, {super.key, this.sub = '', this.fuerte = false, this.dibujo});
  final String t, sub;
  final Widget? dibujo;
  final VoidCallback? alTocar;
  final bool fuerte;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Semantics(
          button: true,
          child: Material(
            color: fuerte ? naranjaA : const Color(0xFFEBD5A6),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: alTocar,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                alignment: sub.isEmpty ? Alignment.center : Alignment.centerLeft,
                child: Row(mainAxisSize: sub.isEmpty ? MainAxisSize.min : MainAxisSize.max, children: [
                  if (dibujo != null) Padding(padding: const EdgeInsets.only(right: 10), child: dibujo),
                  Flexible(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: t, style: ax(Letra.texto).copyWith(fontWeight: FontWeight.w800)),
                        if (sub.isNotEmpty) TextSpan(text: '\n$sub', style: ax(Letra.nota, color: Tono.letraSuave)),
                      ]),
                      textAlign: sub.isEmpty ? TextAlign.center : TextAlign.start,
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Una línea que sale y se recoge sola. Si se puede abrir, se toca.
class _Tira extends StatelessWidget {
  const _Tira(this.t, {this.icono, this.alTocar});
  final String t;
  final String? icono;
  final VoidCallback? alTocar;
  @override
  Widget build(BuildContext context) {
    final w = _Entra(
      key: ValueKey(t),
      child: Container(
        constraints: BoxConstraints(maxWidth: 330, minHeight: alTocar == null ? 0 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: const Color(0xE6FAEFD2), borderRadius: BorderRadius.circular(16), border: Border.all(color: tintaA, width: 1.5)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icono != null) ...[Icono(icono!, 20), const SizedBox(width: 6)],
          Flexible(child: Text(t, maxLines: 3, overflow: TextOverflow.ellipsis, style: ax(Letra.nota))),
        ]),
      ),
    );
    return alTocar == null ? IgnorePointer(child: w) : Semantics(button: true, child: GestureDetector(onTap: alTocar, child: w));
  }
}

/// El disco de algo que espera. El borde se vacía según se acaba el plazo.
class _Disco extends StatelessWidget {
  const _Disco({super.key, required this.dice, required this.dibujo, required this.queda, required this.mal, required this.abierto, required this.alTocar});
  final String dice;
  final Widget dibujo;
  final double queda;
  final bool mal, abierto;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: dice,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: SizedBox.square(dimension: 48, child: CustomPaint(painter: _AroPintor(queda, mal, abierto), child: Center(child: dibujo))),
        ),
      );
}

String _iconoAsunto(Asunto s) => switch (s.tipo) {
      'forasteros' => 'i_puerta',
      'plaga' => 'i_medicina',
      'visita' || 'socorro' => 'm_aldea',
      'trueque' => 'trineo',
      'tributo' => 'i_aviso',
      'plan' || 'plan_fallo' => 'i_oficio',
      'eleccion' || 'congreso' => 'i_apoyo',
      'primavera' => 'i_sol',
      'fogata' => 'i_luna',
      'recelo' || 'despedida' || 'sitio_puerta' || 'puerta' => 'i_puerta',
      'sitio_diario' => 'i_libro',
      'sitio_noche' => 'i_luna',
      'sitio_caes' => 'i_calavera',
      'sitio_otros' => 'i_gente',
      _ when s.tipo.startsWith('ajena_') => 'm_aldea',
      _ when s.tipo.startsWith('camino_') => 'i_mundo',
      _ => 'aviso',
    };

const _asuntosMalos = {'mordida', 'protesta', 'plaga', 'huelga', 'choque', 'tributo', 'robo', 'trama', 'abuso', 'plan_fallo', 'sitio_cae', 'sitio_caes', 'sitio_noche', 'recelo', 'puerta', 'puerta_culpa', 'puerta_no', 'puerta_verdad', 'pelea', 'planton', 'pillado'};

/// Un asunto: qué pasa y qué se puede hacer.
class _Tarjeta extends StatelessWidget {
  const _Tarjeta(this.a, this.s, this.alResponder, {this.alCerrar});
  final Aldea a;
  final Asunto s;
  final void Function(int) alResponder;
  final VoidCallback? alCerrar;

  @override
  Widget build(BuildContext context) {
    // En el invierno suave se señala la respuesta más prudente, por si no se sabe cuál elegir.
    final bueno = a.invierno == Invierno.suave && s.opciones.length > 1 && s.tipo != 'primavera' ? a.prudente(s) : -1, p = a.quienSea(s.quien);
    return _Aviso(
      dibujo: p != null ? _sello(p, 40, fondo: papel) : Icono(_iconoAsunto(s), 40),
      titulo: s.titulo,
      texto: s.texto,
      banda: p?.bando != null && const {'exige', 'huelga', 'choque'}.contains(s.tipo) ? Color(p!.bando!.color) : _asuntosMalos.contains(s.tipo) ? Tono.peligro : null,
      alCerrar: alCerrar,
      dentro: [
        const SizedBox(height: 4),
        for (final (i, (t, sub)) in s.opciones.indexed) _Opcion(t, () => alResponder(i), key: ValueKey('opcion$i'), sub: i == bueno ? '$sub${sub.isEmpty ? '' : '. '}Lo más prudente' : sub),
      ],
    );
  }
}

/// Un apuro: qué pasa, y cuatro caras para mandar una.
class _TarjetaApuro extends StatelessWidget {
  const _TarjetaApuro(this.a, this.x, {required this.alMandar, required this.alCoger, required this.alCerrar});
  final Aldea a;
  final Pendiente x;
  final void Function(Persona) alMandar;

  /// Se ha cogido o soltado una cara.
  final void Function(bool) alCoger;
  final VoidCallback alCerrar;

  @override
  Widget build(BuildContext context) {
    final o = apuros[x.clave]!, q = a.persona(x.otro), l = a.candidatos(x);
    return _Aviso(
      dibujo: q != null ? _sello(q, 40, fondo: papel) : Icono(o.icono, 40),
      titulo: q == null ? o.titulo : '${q.nombre}: ${o.titulo[0].toLowerCase()}${o.titulo.substring(1)}',
      texto: o.dice?.call(a, q) ?? o.texto,
      alCerrar: alCerrar,
      dentro: [
        const SizedBox(height: 8),
        if (l.isEmpty)
          Text('Ahora no hay nadie que pueda ir.', style: ax(Letra.nota, color: rojoA))
        else ...[
          Row(children: [for (final p in l) Expanded(child: _cara(p, a.cuadra(x, p), o))]),
          const SizedBox(height: 4),
          Text('Arrastra a alguien hasta allí, o tócale.', textAlign: TextAlign.center, style: ax(Letra.nota, color: pizarra)),
        ],
      ],
    );
  }

  Widget _cara(Persona p, double c, Apuro o) {
    final gesto = a.pesaEn(p, x.clave) != null ? 'miedo' : c > .74 ? 'bien' : c < .5 ? (p.es(o.frena) && o.frena == Rasgo.miedoso ? 'miedo' : 'mal') : null;
    return Draggable<int>(
      data: p.id,
      onDragStarted: () => alCoger(true),
      onDragEnd: (_) => alCoger(false),
      feedback: Material(type: MaterialType.transparency, child: _sello(p, 60, fondo: papel)),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedbackOffset: const Offset(-30, -30),
      childWhenDragging: Opacity(opacity: .25, child: _busto(p, null)),
      child: Semantics(
        button: true,
        label: 'Mandar a ${p.nombre}. ${gesto == 'bien' ? 'Se le da bien' : gesto == null ? 'Puede hacerlo' : 'Le cuesta'}',
        child: GestureDetector(key: ValueKey('cara_${p.id}'), behavior: HitTestBehavior.opaque, onTap: () => alMandar(p), child: ExcludeSemantics(child: _busto(p, gesto))),
      ),
    );
  }

  Widget _busto(Persona p, String? gesto) => Column(mainAxisSize: MainAxisSize.min, children: [
        Stack(clipBehavior: Clip.none, children: [
          _sello(p, 42, fondo: papel),
          if (gesto != null) Positioned(right: -4, bottom: -3, child: Icono(gesto, 20)),
        ]),
        const SizedBox(height: 3),
        FittedBox(fit: BoxFit.scaleDown, child: Text(p.nombre, maxLines: 1, style: ax(Letra.nota))),
      ]);
}
