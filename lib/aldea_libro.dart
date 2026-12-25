part of 'aldea.dart';

/// El libro: las crónicas de todas tus aldeas y las leyendas que te faltan.
///
/// Lo que dice cada una lo escribe `aldea_cronica.dart`. Aquí se guarda en el móvil y se enseña.
const _maxCronicas = 30;

List<Cronica> cronicasDe(Memoria m) {
  final j = m.aMedias('aldea_cronicas');
  return j == null ? [] : [for (final c in jsonDecode(j) as List) Cronica.de(c as List)];
}

/// Las leyendas van aparte: aunque se borre la crónica más vieja, lo conseguido no se pierde.
Set<Leyenda> leyendasDe(Memoria m) => {for (final n in (m.aMedias('aldea_leyendas') ?? '').split(' ')) ?Leyenda.values.asNameMap()[n]};

/// Guarda la crónica y dice qué leyendas son nuevas.
Set<Leyenda> guardaCronica(Memoria m, Cronica c) {
  final antes = leyendasDe(m), l = [c, for (final x in cronicasDe(m)) if (x.id != c.id) x];
  m
    ..guarda('aldea_cronicas', jsonEncode([for (final x in l.take(_maxCronicas)) x.aJson()]))
    ..guarda('aldea_leyendas', {...antes, ...c.leyendas}.map((x) => x.name).join(' '));
  return c.leyendas.toSet().difference(antes);
}

/// Una crónica entera, como una página arrancada.
Widget _pagina(Cronica c, {Aldea? a}) => Container(
      key: const ValueKey('cronica'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: _hoja(Tono.clara, sombra: 3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${c.pueblo[0].toUpperCase()}${c.pueblo.substring(1)}', style: ax(Letra.nota, color: _naranja)),
        Text(c.titulo, key: const ValueKey('cronica_titulo'), style: ax(Letra.cabecera)),
        for (final f in c.frases) Padding(padding: const EdgeInsets.only(top: 10), child: Text(f, style: ax(Letra.texto))),
        if (a != null && c.quienes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(children: [for (final id in c.quienes) if (a.rollo.vecino(id) case final v?) Padding(padding: const EdgeInsets.only(right: 10), child: _sello(a.persona(id) ?? v.figura, 48))]),
          ),
        const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: SizedBox(height: 2, child: CustomPaint(painter: _RayaPintor()))),
        Text(c.epitafio, style: ax(Letra.titulo)),
        for (final l in c.leyendas) Padding(padding: const EdgeInsets.only(top: 10), child: _leyenda(l, true)),
      ]),
    );

class _RayaPintor extends CustomPainter {
  const _RayaPintor();
  @override
  bool shouldRepaint(_RayaPintor o) => false;
  @override
  void paint(Canvas c, Size s) => c.drawLine(Offset(0, s.height / 2), Offset(s.width * .3, s.height / 2 + 1), _linea(2));
}

Widget _leyenda(Leyenda l, bool ya) => Semantics(
      label: ya ? 'Leyenda conseguida: ${l.nombre}. ${l.pista}' : 'Leyenda por conseguir: ${l.pista}',
      excludeSemantics: true,
      child: Container(
        key: ValueKey('leyenda_${l.name}'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: _tablero(ya ? naranjaA : Tono.tabla, veta: l.index),
        child: Row(children: [
          Opacity(opacity: ya ? 1 : .32, child: Icono(l.icono, 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ya ? l.nombre : 'Sin escribir', style: ax(Letra.boton, color: ya ? tintaA : pizarra)),
              Text('${l.pista}.', style: ax(Letra.nota, color: ya ? tintaA : pizarra)),
            ]),
          ),
        ]),
      ),
    );

/// La crónica al llegar la primavera: se lee y se sigue.
Future<void> _leeCronica(BuildContext context, Aldea a, Cronica c) => _panel<void>(context, 'Vuestra crónica', (x, _) => [
      _pagina(c, a: a),
      const SizedBox(height: 16),
      Boton('Seguir', () => Navigator.pop(x), key: const ValueKey('cronica_sigue')),
    ], icono: 'i_libro');

enum _HojaLibro { cronicas, leyendas }

/// Las leyendas y las crónicas de antes.
Future<void> _abreLibro(BuildContext context, Memoria m) {
  final l = cronicasDe(m), ya = leyendasDe(m);
  var hoja = _HojaLibro.cronicas;
  return _panel<void>(context, 'Tu libro', (x, pinta) => [
        _elige([(_HojaLibro.cronicas, 'Crónicas: ${l.length}'), (_HojaLibro.leyendas, 'Leyendas: ${ya.length} de ${Leyenda.values.length}')], hoja, (k) {
          hoja = k;
          pinta();
        }),
        const SizedBox(height: 14),
        if (hoja == _HojaLibro.cronicas)
          for (final c in l) Padding(padding: const EdgeInsets.only(bottom: 16), child: _pagina(c))
        else ...[
          Text('Finales que hay que buscarse. Cada uno se juega de otra manera.', style: ax(Letra.texto)),
          for (final y in [...Leyenda.values.where(ya.contains), ...Leyenda.values.where((y) => !ya.contains(y))]) Padding(padding: const EdgeInsets.only(top: 10), child: _leyenda(y, ya.contains(y))),
        ],
      ], icono: 'i_libro');
}

// ---------------------------------------------------------------- Las cicatrices, en la ficha

/// Lo que le ha marcado, qué evita por eso y cómo se supera.
Widget? _loMarcado(Aldea a, Persona p) {
  final h = p.herida;
  if (p.marcas.isEmpty && h == null) return null;
  return _Pliego('marcas', 'Lo que le ha marcado', h != null ? 'Le ha pasado algo y está a solas' : p.marcas.map((c) => c.nombre).join('. '), dibujo: Icono(h != null ? 'roto' : 'corazon', 26), viva: h != null, [
    if (h != null) Text('${h.que.texto} Si nadie va a su lado, le quedará para siempre.', key: const ValueKey('herida'), style: ax(Letra.texto)),
    for (final c in p.marcas)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icono(c.que.icono, 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.nombre, key: ValueKey('marca_${c.que.name}'), style: ax(Letra.boton)),
              Text('Día ${a.cuando(c.dia)}. ${c.por}.', style: ax(Letra.nota, color: pizarra)),
              Text(c.duele ? 'Evita: ${c.que.cosa.toLowerCase()}. Si vuelve y le sale bien, la supera.' : 'La superó el día ${a.cuando(c.vencida)}. Ahora se le da mejor que antes.', style: ax(Letra.texto)),
            ]),
          ),
        ]),
      ),
  ]);
}
