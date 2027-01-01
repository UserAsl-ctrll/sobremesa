part of 'bancales.dart';

// ---------------------------------------------------------------- Lo que se guarda

int pasoDe(Memoria m) => m.numero('bancales_paso', 0).clamp(0, subida.length - 1);
List<Naipe> manoDe(Memoria m) => [for (final x in (m.aMedias('bancales_mano') ?? '').split(',')) if (x.isNotEmpty) Naipe.de(int.parse(x))];
void _ponMano(Memoria m, List<Naipe> l) => m.guarda('bancales_mano', l.map((x) => x.codigo).join(','));
int nivelDe(Memoria m) => m.numero('bancales_nivel', 1).clamp(1, niveles.length);

/// Las veces que se ha llegado arriba: cada una, el rival piensa más en la siguiente subida.
int cumbresDe(Memoria m) => m.numero('bancales_cumbres', 0);

/// El paso en el que se estrenan las cartas: una subida nueva empieza ya ahí.
const pasoCartas = 2;

/// Hay premio por elegir antes de seguir. Lo que se ofrece sale de esa semilla: salir y entrar no lo cambia.
bool premioPendiente(Memoria m) => m.numero('bancales_premio', 0) > 0;
List<Naipe> premios(Memoria m) => ofertas(manoDe(m), Random(m.numero('bancales_premio', 0)));
void cogePremio(Memoria m, Naipe x) {
  _ponMano(m, conCarta(manoDe(m), x));
  m.ponNumero('bancales_premio', 0);
}

/// Lo que cambia al acabar una partida contra el móvil.
void apunta(Memoria m, Partida p, bool gana) {
  if (p.modo == Modo.suelta) {
    m.ponNumero('bancales_nivel', (nivelDe(m) + (gana ? 1 : -1)).clamp(1, niveles.length));
    return;
  }
  if (!gana) return m.ponNumero('bancales_derrotas', m.numero('bancales_derrotas', 0) + 1);
  m.ponNumero('bancales_derrotas', 0);
  if (p.paso == subida.length - 1) {
    m
      ..ponNumero('bancales_cumbres', cumbresDe(m) + 1)
      ..ponNumero('bancales_paso', pasoCartas);
    _ponMano(m, const []);
  } else {
    m.ponNumero('bancales_paso', p.paso + 1);
  }
  if (pasoDe(m) >= pasoCartas && ofertas(manoDe(m), Random(1)).isNotEmpty) m.ponNumero('bancales_premio', 1 + Random().nextInt(1 << 30));
}

Partida _sube(Memoria m) {
  final k = pasoDe(m), s = Random().nextInt(1 << 30);
  return Partida(Modo.subida, tablero(subida[k], manoDe(m), s), paso: k, semilla: s, piensa: piensaEn(subida[k], m.numero('bancales_derrotas', 0)) * (1 + cumbresDe(m)));
}

Partida _nueva(Memoria m, Modo modo, int n) {
  final s = Random().nextInt(1 << 30);
  return Partida(modo, suelta(n, s), semilla: s, piensa: niveles[nivelDe(m) - 1]);
}

/// La que va después. Si hay premio pendiente, antes se elige; si se echa atrás, nada.
Future<Partida?> siguiente(BuildContext context, Memoria m, [Partida? p]) async {
  if (p != null && p.modo != Modo.subida) return _nueva(m, p.modo, p.monte.n);
  if (premioPendiente(m) && await Navigator.push(context, MaterialPageRoute<bool>(builder: (_) => PremioPantalla(memoria: m))) != true) return null;
  return _sube(m);
}

// ---------------------------------------------------------------- Hojas

Future<void> _hoja(BuildContext context, String t, List<Widget> l) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: papel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t, style: titulo(24)),
            const SizedBox(height: 12),
            for (final x in l) Padding(padding: const EdgeInsets.only(bottom: 12), child: x),
            Boton('Entendido', () => Navigator.pop(c), key: const ValueKey('entendido')),
          ]),
        ),
      ),
    );

/// Una carta con lo que hace.
class LineaCarta extends StatelessWidget {
  const LineaCarta(this.x, {super.key});
  final Naipe x;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DibujoCarta(x.carta, 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [Text(x.nombre, style: titulo(19)), const SizedBox(width: 10), const Gota(16), const SizedBox(width: 2), Text('${x.coste}', style: letra(16, color: rio, gorda: true))]),
            Text(x.texto, style: letra(15, color: suave)),
          ]),
        ),
      ]);
}

const _reglas = [
  ('Tu turno', 'Pones una piedra. Antes, si quieres, juegas una carta.'),
  ('El aire', 'Un grupo vive mientras toque alguna casilla vacía. Sin aire, se captura y da 1 de agua por piedra.'),
  ('Los puntos', 'Cuentan las casillas que pisas y las que rodeas del todo. Valle 1, ladera 2, cumbre 3.'),
  ('El cortado', 'La raya oscura con dientes separa valle y cumbre. Por ahí no pasa el aire ni se unen las piedras.'),
  ('El agua', 'Paga las cartas. La dan las capturas y los manantiales. Cada carta se usa una vez por partida.'),
  ('El final', 'Cuando los dos pasáis seguido, se cuenta. Lo que está perdido se retira solo.'),
];

Future<void> _ayuda(BuildContext context) => _hoja(context, 'Cómo se juega', [
      for (final (t, x) in _reglas) Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: titulo(18)), Text(x, style: letra(15, color: suave))]),
    ]);

/// De qué tamaño es el tablero. Nada, si se cierra sin elegir.
Future<int?> _tamano(BuildContext context, String t, String x, [String? ojo]) => showModalBottomSheet<int>(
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
            if (ojo != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(ojo, style: letra(15, color: coral))),
            const SizedBox(height: 16),
            for (final (n, t) in const [(6, 'Corta · 6 × 6'), (7, 'Normal · 7 × 7'), (8, 'Larga · 8 × 8')]) Padding(padding: const EdgeInsets.only(bottom: 10), child: Boton(t, () => Navigator.pop(c, n), key: ValueKey('lado$n'), lleno: n == 7)),
          ]),
        ),
      ),
    );

// ---------------------------------------------------------------- El menú

class BancalesPantalla extends StatefulWidget {
  const BancalesPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<BancalesPantalla> createState() => _BancalesPantallaState();
}

class _BancalesPantallaState extends State<BancalesPantalla> {
  Memoria get m => widget.memoria;

  Future<void> _va(Widget w) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
    if (mounted) setState(() {});
  }

  Future<void> _juega(Partida p) {
    m.guarda('bancales', p.aJson());
    return _va(BancalesJuego(partida: p, memoria: m));
  }

  Future<void> _sigueSubida() async {
    toque('b_toca');
    if (m.numero('bancales_escuela', 0) == 0) {
      await _va(EscuelaPantalla(memoria: m));
      if (!mounted || m.numero('bancales_escuela', 0) == 0) return;
    }
    final p = await siguiente(context, m);
    if (p != null && mounted) await _juega(p);
  }

  /// Empezar otra deja la que había a medias.
  Future<void> _elige(Modo modo) async {
    toque('b_toca');
    final n = await _tamano(context, modo == Modo.duo ? 'Dos en este móvil' : 'Partida suelta',
        modo == Modo.duo ? 'Las mismas tres cartas para los dos. Salen las negras.' : 'Las mismas tres cartas para los dos. Nivel ${nivelDe(m)} de ${niveles.length}: sube si ganas y baja si pierdes.',
        Partida.lee(m.aMedias('bancales')) == null ? null : 'La partida que tienes a medias se pierde.');
    if (n != null && mounted) await _juega(_nueva(m, modo, n));
  }

  Widget _fila(String k, String t, String x, IconData i, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: raya, width: 1.2)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey(k),
            onTap: f,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Icon(i, color: musgo, size: 28),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: titulo(18)), Text(x, style: letra(14, color: suave))])),
              ]),
            ),
          ),
        ),
      );

  /// La ladera con sus ocho pasos: los andados, el que toca y los que faltan.
  Widget _camino(int k) => SizedBox(
        height: 92,
        child: CustomPaint(painter: _Ladera(k), size: Size.infinite),
      );

  @override
  Widget build(BuildContext context) {
    final medias = Partida.lee(m.aMedias('bancales')), k = pasoDe(m), mano = manoDe(m), c = cumbresDe(m);
    return _marco(
      context,
      'Bancales',
      ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Text('El go, en una montaña que se mueve.', style: letra(16, color: suave)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: tinta, width: 1.5)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _camino(medias?.modo == Modo.subida ? medias!.paso : k),
            const SizedBox(height: 10),
            Text(medias != null ? medias.nombre : subida[k].nombre, textAlign: TextAlign.center, style: titulo(26)),
            Text(medias != null ? 'Tienes una partida a medias.' : 'Paso ${k + 1} de ${subida.length}${c > 0 ? ' · ${c == 1 ? 'una cumbre' : '$c cumbres'}' : ''}', textAlign: TextAlign.center, style: letra(15, color: suave)),
            if (medias == null && mano.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final x in mano) Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: DibujoCarta(x.carta, 30))]),
            ],
            const SizedBox(height: 14),
            if (medias != null)
              Boton('Seguir la partida', () {
                toque('b_toca');
                unawaited(_va(BancalesJuego(partida: medias, memoria: m)));
              }, key: const ValueKey('sigue'), alto: 56, tam: 21)
            else
              Boton(premioPendiente(m) ? 'Elegir premio y subir' : 'Subir', _sigueSubida, key: const ValueKey('sube'), alto: 56, tam: 21),
            if (medias != null && medias.modo == Modo.subida)
              TextButton(
                key: const ValueKey('abandona'),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: () {
                  if (medias.monte.hechas > 6) apunta(m, medias, false);
                  m.guarda('bancales', null);
                  setState(() {});
                },
                child: Text('Empezar este paso de nuevo', style: letra(15, color: suave)),
              ),
          ]),
        ),
        _fila('escuela', 'Aprende en seis jugadas', 'Desde cero, aunque no sepas qué es el go', Icons.school_outlined, () {
          toque('b_toca');
          unawaited(_va(EscuelaPantalla(memoria: m)));
        }),
        _fila('suelta', 'Partida suelta', 'Contra el móvil · nivel ${nivelDe(m)} de ${niveles.length}', Icons.landscape_outlined, () => _elige(Modo.suelta)),
        _fila('duo', 'Dos en este móvil', 'Por turnos, con las mismas cartas', Icons.people_outline, () => _elige(Modo.duo)),
        _fila('red', 'En dos móviles', 'Cada cual en el suyo, con revancha', Icons.phonelink_ring_outlined, () {
          toque('b_toca');
          unawaited(_va(RedBancales(memoria: m)));
        }),
        _fila('cartas', 'Las ocho cartas', 'Qué hace cada una', Icons.style_outlined, () => _hoja(context, 'Las ocho cartas', [for (final x in Carta.values) LineaCarta(Naipe(x))])),
      ]),
      extra: [
        _Icono(Sonido.activo ? Icons.volume_up_outlined : Icons.volume_off_outlined, Sonido.activo ? 'Apagar sonido' : 'Encender sonido', () => setState(m.cambiaSonido)),
        _Icono(Icons.help_outline, 'Cómo se juega', () => _ayuda(context)),
      ],
    );
  }
}

class _Ladera extends CustomPainter {
  const _Ladera(this.k);
  final int k;
  @override
  bool shouldRepaint(_Ladera o) => o.k != k;
  @override
  void paint(Canvas c, Size s) {
    final n = subida.length, w = s.width / n, h0 = s.height * .2, sube = (s.height * .5) / (n - 1), p = Paint();
    for (var i = 0; i < n; i++) {
      final y = s.height - h0 - sube * i, color = suelos[i < 3 ? 0 : i < 6 ? 1 : 2], t = taludes[i < 3 ? 0 : i < 6 ? 1 : 2], r = Rect.fromLTRB(w * i, y, w * (i + 1) + .5, s.height);
      c.drawRect(r, p..color = t);
      c.drawRect(Rect.fromLTRB(r.left, y, r.right, y + 11), p..color = color);
      final o = Offset(r.center.dx, y - 1);
      if (i < k) {
        Terrazas.piedra(c, o, w * .5, negra);
      } else if (i == k) {
        Terrazas.piedra(c, o, w * .82, negra);
        c.drawOval(Rect.fromCenter(center: o, width: w * .8, height: w * .72), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = sol);
      } else {
        c.drawCircle(o.translate(0, 5), 3, p..color = tinta.withValues(alpha: .35));
      }
    }
  }
}

// ---------------------------------------------------------------- El premio

class PremioPantalla extends StatefulWidget {
  const PremioPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<PremioPantalla> createState() => _PremioPantallaState();
}

class _PremioPantallaState extends State<PremioPantalla> {
  late final l = premios(widget.memoria);
  int? n;
  @override
  Widget build(BuildContext context) {
    final mano = manoDe(widget.memoria);
    return _marco(
      context,
      'Elige tu premio',
      Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), children: [
            Text(mano.isEmpty ? 'Tu primera carta. Te acompaña hasta la cumbre.' : 'Una carta nueva, o mejora una de las tuyas. Caben $maxCartas.', style: letra(16, color: suave)),
            for (final (k, x) in l.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(
                  button: true,
                  selected: n == k,
                  child: GestureDetector(
                    key: ValueKey('premio$k'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      toque('b_toca');
                      setState(() => n = k);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: n == k ? const Color(0xFFFFE9B8) : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: n == k ? sol : raya, width: n == k ? 2.5 : 1.2)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.mejor ? 'Mejora' : 'Carta nueva', style: letra(14, color: musgo, gorda: true)), const SizedBox(height: 4), LineaCarta(x)]),
                    ),
                  ),
                ),
              ),
            if (mano.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [Text('Llevas', style: letra(15, color: suave)), for (final x in mano) DibujoCarta(x.carta, 30)]),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: Boton(n == null ? 'Toca un premio' : 'Me lo llevo', n == null
              ? null
              : () {
                  golpe('b_agua');
                  cogePremio(widget.memoria, l[n!]);
                  Navigator.pop(context, true);
                }, key: const ValueKey('me_lo_llevo')),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- La escuela

class EscuelaPantalla extends StatefulWidget {
  const EscuelaPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<EscuelaPantalla> createState() => _EscuelaPantallaState();
}

class _EscuelaPantallaState extends State<EscuelaPantalla> with SingleTickerProviderStateMixin {
  int n = 0;
  late Monte a = lecciones[0].monte();
  Monte? _de;
  bool hecho = false, _carta = false;
  String? _no;
  late final _paso = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  Leccion get l => lecciones[n];

  @override
  void dispose() {
    _paso.dispose();
    super.dispose();
  }

  Future<void> _toca(int i) async {
    if (hecho) return;
    if (l.carta != null && !_carta) return setState(() => _no = 'Primero, toca tu carta.');
    if (!l.buenas.contains(i)) {
      toque('b_toca');
      return setState(() => _no = l.carta == null ? 'Ahí no. Busca la casilla vacía que lo resuelve.' : 'Ahí no. Toca el aire de arriba a la derecha: la carta sube esa casilla y las de al lado.');
    }
    final antes = a.copia();
    a.juega(_carta ? (0, i, -1) : poner(i));
    golpe(_carta ? 'b_tierra' : 'b_piedra');
    if (a.caidas.isNotEmpty) Sonido.toca('b_caen');
    setState(() {
      _no = null;
      hecho = true;
      _de = antes;
    });
    if (BancalesJuego.quieto) {
      _paso.value = 1;
    } else {
      await _paso.forward(from: 0);
    }
    if (mounted) setState(() => _de = null);
  }

  void _sigue() {
    toque('b_toca');
    if (n == lecciones.length - 1) {
      widget.memoria.ponNumero('bancales_escuela', 1);
      return Navigator.pop(context);
    }
    setState(() {
      n++;
      a = l.monte();
      hecho = _carta = false;
      _no = null;
    });
  }

  @override
  Widget build(BuildContext context) => _marco(
        context,
        'Lección ${n + 1} de ${lecciones.length}',
        Column(children: [
          Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: AnimatedBuilder(animation: _paso, builder: (_, _) => Tablero(Vista(a, de: _de, t: _paso.value, duenos: hecho && _de == null ? (a.dueno()..setAll(0, [for (final (i, d) in a.dueno().indexed) n == 3 && i != 9 && i != 4 ? d : 0])) : null, avisa: !hecho), alTocar: _toca)))),
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .36),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Column(children: [
                  Text(l.titulo, textAlign: TextAlign.center, style: titulo(24)),
                  const SizedBox(height: 6),
                  Text(hecho ? l.hecho : _no ?? l.texto, key: const ValueKey('leccion'), textAlign: TextAlign.center, style: letra(16, color: hecho ? musgo : _no != null ? coral : suave)),
                ]),
              ),
            ),
          ),
          if (l.carta case final c? when !hecho)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SizedBox(
                width: 120,
                height: 62,
                child: CartaMano(Naipe(c), key: const ValueKey('carta0'), puesta: _carta, alTocar: () {
                  toque('b_toca');
                  setState(() {
                    _carta = !_carta;
                    _no = null;
                  });
                }),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Row(children: [
              if (!hecho) ...[
                SizedBox(
                    width: 108,
                    child: Boton('Ya sé', () {
                      widget.memoria.ponNumero('bancales_escuela', 1);
                      Navigator.pop(context);
                    }, key: const ValueKey('ya_se'), lleno: false, tam: 16)),
                const SizedBox(width: 10),
              ],
              Expanded(child: Boton(!hecho ? (l.carta != null && !_carta ? 'Toca tu carta' : 'Toca la casilla') : n == lecciones.length - 1 ? 'A la montaña' : 'Siguiente', hecho ? _sigue : null, key: const ValueKey('siguiente'))),
            ]),
          ),
        ]),
      );
}
