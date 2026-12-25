part of 'aldea.dart';

/// Cómo se ve lo que pasa por dentro: quién es cada cual ahora, qué quiere, qué se dice por ahí y qué pueblo sois.

// ---------------------------------------------------------------- Cada persona

/// Quién es ahora y cómo era al llegar. La muesca marca de dónde partía.
Widget _quienEs(Aldea a, Persona p) {
  final cambios = a.loQueCambio(p);
  return _Pliego('piensa', 'Cómo piensa', cambios.isEmpty && p.giros.isEmpty ? 'Sigue igual que ${p.deAqui ? 'siempre' : 'cuando llegó'}' : 'Ha cambiado', [
    if (p.deAqui) Text('Nació aquí. No conoce otra cosa.', style: ax(Letra.texto, color: pizarra)),
    for (final (k, t) in const ['Libertad', 'Igualdad', 'Orden'].indexed)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          SizedBox(width: 84, child: Text(t, style: ax(Letra.texto))),
          Expanded(child: SizedBox(height: 16, child: CustomPaint(painter: _ValorPintor(a.eje(p, k), p.origen[k])))),
        ]),
      ),
    const SizedBox(height: 6),
    if (cambios.isEmpty && p.giros.isEmpty)
      Text('Sigue igual que ${p.deAqui ? 'siempre' : 'cuando llegó'}.', key: const ValueKey('sigue_igual'), style: ax(Letra.texto, color: pizarra))
    else ...[
      Text('La raya marca cómo era al ${p.deAqui ? 'nacer' : 'llegar'}.', style: ax(Letra.nota, color: pizarra)),
      for (final t in cambios) Text(t, style: ax(Letra.texto)),
    ],
    for (final (d, antes, ahora, por) in p.giros.reversed)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icono('i_idea', 18),
          const SizedBox(width: 8),
          Expanded(child: Text('Día ${a.cuando(d)}. Pasó de «${antes.nombre.toLowerCase()}» a «${ahora.nombre.toLowerCase()}». Por qué: ${por[0].toLowerCase()}${por.substring(1)}.', key: ValueKey('giro$d'), style: ax(Letra.texto))),
        ]),
      ),
  ]);
}

/// Una barra corrida con una muesca donde estaba al llegar.
class _ValorPintor extends CustomPainter {
  _ValorPintor(this.x, this.antes);
  final double x, antes;
  @override
  bool shouldRepaint(_ValorPintor o) => o.x != x || o.antes != antes;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width - 4;
    c
      ..drawRect(Offset.zero & s, Paint()..color = tintaA)
      ..drawRect((Offset.zero & s).deflate(2), Paint()..color = papel2)
      ..drawRect(Rect.fromLTWH(2, 2, w * x, s.height - 4), Paint()..color = Tono.saber);
    // Lo ganado o perdido desde entonces, en otro tono.
    final d = Rect.fromLTRB(2 + w * (x < antes ? x : antes), 2, 2 + w * (x < antes ? antes : x), s.height - 2);
    c
      ..drawRect(d, Paint()..color = x > antes ? naranjaA : Tono.linea)
      ..drawRect(Rect.fromLTWH(2 + w * antes - 1.5, 0, 3, s.height), Paint()..color = tintaA);
  }
}

/// Lo que se ha propuesto. Si no hay confianza, solo se le nota algo.
Widget? _proposito(Aldea a, Persona p) {
  final x = p.afan;
  if (x == null) return null;
  final sabe = a.sabesAfan(p);
  return _Pliego('afan', 'Lo que quiere', sabe ? a.quiere(p) : 'Algo le ronda', [
    if (!sabe) Text('Algo le ronda. ${x.que.hace}, y no te cuenta por qué. Con más confianza, lo hará.', key: const ValueKey('afan_oculto'), style: ax(Letra.texto)) else ...[
      Text('${a.quiere(p)}.', key: const ValueKey('afan'), style: ax(Letra.titulo, color: x.que.turbio ? rojoA : tintaA)),
      Text('${x.que.hace}. Lo que lo empezó: ${x.porque[0].toLowerCase()}${x.porque.substring(1)}.', style: ax(Letra.texto)),
      const SizedBox(height: 6),
      _barra(x.va, color: x.que.turbio ? rojoA : verdeA),
      const SizedBox(height: 4),
      Text(x.hablado ? 'Ya lo habéis hablado.' : 'Habla con ${p.nombre} para echarle una mano o pedirle que lo deje.', style: ax(Letra.texto, color: pizarra)),
    ],
  ], viva: sabe, tono: sabe && x.que.turbio ? rojoA : pizarra);
}

// ---------------------------------------------------------------- Lo que se dice

Color _tonoLectura(Hecho h, int k) => k >= h.suceso.lecturas.length ? Tono.linea : h.lectura(k).apoyo > 0 ? (h.suceso.lecturas.take(k).any((l) => l.apoyo > 0) ? Tono.saber : verdeA) : h.lectura(k).apoyo < 0 ? (h.suceso.lecturas.take(k).any((l) => l.apoyo < 0) ? brasa : rojoA) : Tono.comida;

/// Los hechos de estos días, cuánta gente lo sabe y qué ha entendido cada cual.
_Pagina _diario(Aldea a) {
  String? dicho;
  var explica = -1;
  return _Pagina('Diario', (x, pinta) {
    final l = [for (final h in a.hechos.reversed) if (a.dia - h.dia <= 8 && a.reparto(h).any((n) => n > 0)) h].take(4).toList();
    return [
      if (dicho != null) _dicho(dicho!),
      if (l.isNotEmpty) ...[
        _rotulo('Lo que se dice'),
        Text('Pasa una cosa y cada cual entiende la suya.', style: ax(Letra.nota, color: pizarra)),
        for (final h in l)
          _hecho(a, h, h == l.first, explica == h.id, () {
            _toque();
            explica = explica == h.id ? -1 : h.id;
            pinta();
          }, (k) {
            _toque();
            a.explica(h, k);
            dicho = a.cronica.last.$2;
            explica = -1;
            pinta();
          }),
        _rotulo('Lo que ha pasado'),
      ],
      ..._cronica(a),
    ];
  }, color: Tono.diario);
}

Widget _hecho(Aldea a, Hecho h, bool primero, bool abierto, VoidCallback abre, void Function(int) da) {
  final n = a.reparto(h), total = n.fold(0, (x, y) => x + y), orden = [for (var k = 0; k < n.length; k++) if (n[k] > 0) k]..sort((x, y) => n[y] - n[x]);
  final saben = total * 100 ~/ (a.adultos.isEmpty ? 1 : a.adultos.length);
  return _Pliego('hecho${h.id}', h.titulo, 'Día ${a.cuando(h.dia)}. ${saben >= 98 ? 'Lo sabe toda la aldea' : saben > 50 ? 'Lo sabe más de media aldea' : total == 1 ? 'Lo sabe una persona' : 'Lo saben $total personas'}', abierto: primero, [
    Container(
      height: 14,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: papel2, borderRadius: BorderRadius.circular(7)),
      child: Row(children: [for (final k in orden) Expanded(flex: n[k], child: Container(margin: EdgeInsets.only(right: k == orden.last ? 0 : 2), color: _tonoLectura(h, k)))]),
    ),
    for (final k in orden)
      Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 14, height: 14, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: _tonoLectura(h, k), shape: BoxShape.circle)),
          const SizedBox(width: 8),
          SizedBox(width: 26, child: Text('${n[k]}', style: ax(Letra.boton))),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k < h.suceso.lecturas.length ? '«${h.dice(k)}${h.dice(k).endsWith('?') ? '' : '.'}»' : 'No le da más vueltas', style: ax(Letra.texto)),
              if (a.quienLoMueve(h, k) case final p? when k < h.suceso.lecturas.length) Text('Quien más lo repite: ${p.nombre}', style: ax(Letra.nota, color: pizarra)),
            ]),
          ),
        ]),
      ),
    if (h.explicado) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Ya has dado tu versión.', style: ax(Letra.nota, color: pizarra))) else if (abierto) ...[
      const SizedBox(height: 10),
      Text('¿Qué les dices?', style: ax(Letra.boton)),
      for (final k in a.versiones(h)) Padding(padding: const EdgeInsets.only(top: 8), child: Boton('«${h.dice(k)}»', () => da(k), key: ValueKey('version$k'), fuerte: false)),
    ] else if (a.puedeExplicar(h)) ...[
      const SizedBox(height: 10),
      Boton('Dar tu versión en la plaza', abre, key: ValueKey('explica${h.id}'), fuerte: false, sub: 'Una vez al día. Te cree quien se fía de tu palabra'),
    ],
  ]);
}

// ---------------------------------------------------------------- Qué pueblo sois

/// La época de ahora, lo que da y lo que falta para la siguiente.
Widget _epoca(Aldea a) {
  final e = a.epoca, sigue = a.siguienteEpoca;
  return _Pliego('epoca', 'Sois: ${e.nombre.toLowerCase()}', sigue == null ? e.texto : '${a.faltaPara(sigue).where((x) => x.$2).length} de ${a.faltaPara(sigue).length} pasos para ser ${sigue.nombre.toLowerCase()}', [
    Text('${e.texto}.${e.da.isEmpty ? '' : ' ${e.da}.'}', style: ax(Letra.texto)),
    if (sigue != null) ...[
      const SizedBox(height: 10),
      Text('Para ser ${sigue.nombre.toLowerCase()}, todo esto a la vez:', style: ax(Letra.boton)),
      for (final (t, hecho, cuanto) in a.faltaPara(sigue))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 22, height: 22, alignment: Alignment.center, decoration: BoxDecoration(color: hecho ? salvia : papel2, shape: BoxShape.circle), child: hecho ? const Icono('i_hecho', 16) : null),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style: ax(Letra.texto))),
            const SizedBox(width: 8),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 92), child: Text(cuanto, textAlign: TextAlign.end, style: ax(Letra.nota, color: hecho ? verdeA : pizarra))),
          ]),
        ),
      if (sigue.da.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${sigue.da}.', style: ax(Letra.texto, color: pizarra))),
    ],
  ], dibujo: const Icono('i_gente', 28), viva: true);
}

/// Lo que ya se hace sin que lo mande nadie.
Widget? _costumbres(Aldea a) {
  final l = [for (final l in Ley.values) if (a.rige(l) && !l.soloDictadura && a.costumbre(l)) a.opcion(l).costumbre];
  if (l.isEmpty) return null;
  return _Pliego('costumbres', 'Lo que ya es costumbre', '${l.length} ${l.length == 1 ? 'cosa' : 'cosas'}', dibujo: const Icono('i_ley', 28), [
    for (final t in l) Text('${t[0].toUpperCase()}${t.substring(1)}.', style: ax(Letra.texto)),
  ]);
}

/// El libro de la aldea: un capítulo por invierno.
Widget? _libro(Aldea a) => a.anales.isEmpty
    ? null
    : _Pliego('libro', 'El libro de la aldea', 'Un capítulo por invierno', dibujo: const Icono('i_libro', 28), [
        for (final c in {for (final (c, _) in a.anales) c}) ...[
          Padding(padding: const EdgeInsets.only(top: 8), child: Text('Invierno $c', style: ax(Letra.boton))),
          for (final (k, t) in a.anales) if (k == c) Text(t, style: ax(Letra.texto)),
        ],
      ]);

/// Con el buen tiempo se puede mirar más lejos: dejar pasar los años o dejar el mando.
Widget _primavera(BuildContext x, Aldea a, VoidCallback pinta) {
  final no = a.frenaAnos, viene = a.pruebaDe(a.ciclo + 1);
  return _caja([
    Text('Ha llegado el buen tiempo', style: ax(Letra.titulo, color: _naranja)),
    const SizedBox(height: 8),
    Boton('Dejar pasar los años', no != null ? null : () {
      a.pasanAnos();
      Navigator.pop(x);
    }, key: const ValueKey('pasan_anos'), sub: no ?? 'Seis de golpe. Luego llega otro invierno. ${viene!.nombre}: ${viene.texto[0].toLowerCase()}${viene.texto.substring(1)}'),
    const SizedBox(height: 8),
    Boton('Dejar el mando', () {
      a.retirate();
      Navigator.pop(x);
    }, key: const ValueKey('retirate'), fuerte: false, sub: 'Se acaba la partida y se ve lo que queda de ti'),
  ], viva: true);
}

/// Seis años después: lo que ha cambiado y lo que viene.
Future<void> _panelAnos(BuildContext context, Aldea a) => _panel(context, 'Seis años después', (x, _) => [
      Text('Empieza el invierno ${a.ciclo}', style: ax(Letra.cabecera, color: _naranja)),
      for (final (c, t) in a.anales)
        if (c == a.ciclo) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t, style: ax(Letra.boton))),
      if (a.prueba case final p?)
        _caja([
          Text(p.nombre, style: ax(Letra.titulo, color: rojoA)),
          Text('${p.texto}. ${p.consejo}.', style: ax(Letra.texto)),
        ], viva: true),
      const SizedBox(height: 14),
      Boton('Empezar el invierno', () => Navigator.pop(x), key: const ValueKey('empieza_invierno')),
    ], icono: 'i_luna', color: Tono.aldea);

/// ¿Lo hace porque quiere? Lo que siente, por qué, y lo que ha concluido de lo que vive. Quien te teme no lo dice.
Widget? _voluntadDe(Aldea a, Persona p, void Function(String) di) {
  if (!a.conciencia || p.menor || p.oficio == null || a.esAjena(p)) return null;
  final calla = a.esconde(p), v = a.postura(p), l = a.ataduras(p).take(4).toList(), cree = a.conclusiones(p);
  return _caja([
    Text('¿Lo hace porque quiere?', style: ax(Letra.titulo, color: _naranja)),
    const SizedBox(height: 4),
    Text(calla ? 'Dice que sí a todo. Pero baja la voz cuando te acercas.' : '${v.nombre}.', key: const ValueKey('voluntad'), style: ax(Letra.boton, color: calla || v.index > Postura.cumple.index ? rojoA : tintaA)),
    if (!calla) ...[
      const SizedBox(height: 8),
      _barra(p.yugo / 100, color: p.yugo >= 45 ? rojoA : p.yugo >= 20 ? brasa : verdeA),
      const SizedBox(height: 3),
      Text(p.yugo < 1 ? 'No siente que le obligues a nada' : 'Cuánto siente que le obligas', style: ax(Letra.nota, color: pizarra)),
      for (final (t, n) in l)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icono(n > 0 ? 'cadena' : 'amor', 20), const SizedBox(width: 10), Expanded(child: Text(t, style: ax(Letra.texto)))]),
        ),
    ],
    if (cree.isNotEmpty) ...[
      const SizedBox(height: 12),
      Text('Lo que ha sacado en claro', style: ax(Letra.nota, color: pizarra)),
      for (final (c, r) in cree)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icono('i_idea', 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('«${c.dice}»', style: ax(Letra.texto)),
                if (r != null) Text(r.texto, style: ax(Letra.nota, color: pizarra)),
              ]),
            ),
          ]),
        ),
    ],
    if (p.fijo && p.oficio != p.prefiere && p.acepta < a.dia) ...[
      const SizedBox(height: 12),
      Boton('Explicarle por qué', a.puedeProponerle(p) ? () => di(a.daMotivos(p)) : null, key: const ValueKey('motivos'), fuerte: false, sub: a.puedeProponerle(p) ? 'Solo convence si hace falta de verdad' : 'Ya habéis hablado de esto hace poco'),
    ],
  ], viva: !calla && p.yugo >= 45);
}
