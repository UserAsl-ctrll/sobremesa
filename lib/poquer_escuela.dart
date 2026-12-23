part of 'poquer.dart';

// ---------------------------------------------------------------- Piezas de los menús

Mantel mantelEn(Memoria m) => Mantel.values[m.numero('poquer_mantel', 0).clamp(0, Mantel.values.length - 1)];

class _Rotulo extends StatelessWidget {
  const _Rotulo(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Align(alignment: Alignment.centerLeft, child: Text(t, style: _l(15, p: FontWeight.w600))));
}

class _Nota extends StatelessWidget {
  const _Nota(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 7, bottom: 18), child: Text(t, style: _l(13, c: _gris)));
}

/// Unas pocas opciones, una elegida. Con más de tres, en dos filas.
class _Opciones<T extends Enum> extends StatelessWidget {
  const _Opciones(this.todas, this.elegida, this.nombre, this.clave, this.alElegir);
  final List<T> todas;
  final T elegida;
  final String Function(T) nombre;
  final String clave;
  final void Function(T) alElegir;
  @override
  Widget build(BuildContext context) {
    final cada = todas.length > 3 ? 2 : todas.length;
    return Column(children: [
      for (var i = 0; i < todas.length; i += cada)
        Padding(
          padding: EdgeInsets.only(top: i > 0 ? 6 : 0),
          child: Row(children: [
            for (var k = i; k < min(i + cada, todas.length); k++) ...[
              if (k > i) const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: todas[k] == elegida,
                  label: nombre(todas[k]),
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: ValueKey('${clave}_${todas[k].name}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      toque();
                      alElegir(todas[k]);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: todas[k] == elegida ? _limon : _panel, width: 1.5)),
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(nombre(todas[k]), style: _l(14, c: todas[k] == elegida ? Colors.white : _gris, p: todas[k] == elegida ? FontWeight.w600 : FontWeight.w400))),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
    ]);
  }
}

class _Manteles extends StatelessWidget {
  const _Manteles(this.elegido, this.alElegir);
  final Mantel elegido;
  final void Function(Mantel) alElegir;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final x in Mantel.values) ...[
          if (x.index > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: x == elegido,
              label: 'Mesa ${x.nombre}',
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('mantel_${x.name}'),
                onTap: () {
                  toque();
                  alElegir(x);
                },
                child: Column(children: [
                  Container(
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(colors: [x.luz, x.borde], radius: 1.4),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: x == elegido ? _limon : (x == Mantel.negra ? _panel : x.cuero), width: x == elegido ? 2 : 4),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(x.nombre, style: _l(12, c: x == elegido ? Colors.white : _gris)),
                ]),
              ),
            ),
          ),
        ],
      ]);
}

// ---------------------------------------------------------------- Un móvil para todo el mundo

/// Con quién se juega: pone la mesa a su gusto. Luego se cambia lo que se quiera.
enum Plan {
  pareja('En pareja', 13, 2, Prenda.pareja, Ritmo.rapida),
  familia('En familia', 11, 4, Prenda.familia, Ritmo.rapida),
  amigos('Con amigos', 7, 4, Prenda.amigos, Ritmo.normal);

  const Plan(this.nombre, this.dibujo, this.cuantos, this.prenda, this.ritmo);
  final String nombre;
  final int dibujo, cuantos;
  final Prenda prenda;
  final Ritmo ritmo;
}

class _Quien {
  _Quien(String nombre, this.cara, this.ayuda) : nombre = TextEditingController(text: nombre);
  final TextEditingController nombre;
  int cara;
  Ayuda ayuda;
}

/// Quiénes juegan en este móvil, con su nombre, su cara y la ayuda que quiera cada cual.
class Corro extends StatefulWidget {
  const Corro({super.key, required this.memoria, required this.plan, required this.tipo, required this.nombre, required this.cara, this.azar, this.alGuardar});
  final Memoria memoria;
  final Plan plan;
  final Tipo tipo;
  final String nombre;
  final int cara;
  final Random? azar;
  final void Function(String?)? alGuardar;
  @override
  State<Corro> createState() => _CorroState();
}

class _CorroState extends State<Corro> {
  final _gente = <_Quien>[];
  late Prenda _prenda = widget.plan.prenda;
  late Ritmo _ritmo = widget.plan.ritmo;
  int _app = 0;
  String get _k => 'poquer_corro_${widget.plan.name}';

  @override
  void initState() {
    super.initState();
    // Quienes jugaron la última vez con este plan.
    try {
      for (final x in jsonDecode(widget.memoria.aMedias(_k) ?? '[]') as List) {
        _gente.add(_Quien('${x[0]}', (x[1] as int).clamp(0, cuantasCaras - 1), Ayuda.values[(x[2] as int).clamp(0, 2)]));
      }
    } catch (_) {
      _gente.clear();
    }
    if (_gente.length < 2) {
      _gente.clear();
      for (var i = 0; i < widget.plan.cuantos; i++) {
        _gente.add(_Quien(i == 0 ? widget.nombre : '', i == 0 ? widget.cara : _libre(), widget.plan == Plan.familia ? Ayuda.consejos : Ayuda.pistas));
      }
    }
  }

  int _libre() => [for (var c = 0; c < cuantasCaras; c++) if (!_gente.any((x) => x.cara == c)) c].firstOrNull ?? 0;

  @override
  void dispose() {
    for (final x in _gente) {
      x.nombre.dispose();
    }
    super.dispose();
  }

  void _empieza() {
    final l = [for (final (i, x) in _gente.indexed) (x.nombre.text.trim().isEmpty ? 'Jugador ${i + 1}' : x.nombre.text.trim(), x.cara, x.ayuda)];
    widget.memoria.guarda(_k, jsonEncode([for (final (i, x) in l.indexed) [_gente[i].nombre.text.trim(), x.$2, x.$3.index]]));
    Navigator.pop(context, Anfitrion.corro(l, rivales: min(_app, asientos - l.length), tipo: widget.tipo, dura: _ritmo, prenda: _prenda, azar: widget.azar, alGuardar: widget.alGuardar));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: _Hueco(titulo: widget.plan.nombre, alVolver: () => Navigator.pop(context), hijos: [
          const SizedBox(height: 6),
          Text('Al llegar tu turno, coges el móvil, ves tus cartas y juegas. Luego se lo pasas a quien le toque.', textAlign: TextAlign.center, style: _l(14, c: _gris)),
          const SizedBox(height: 18),
          for (final (i, x) in _gente.indexed)
            Container(
              key: ObjectKey(x),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(8, 5, 4, 5),
              decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Semantics(
                  button: true,
                  label: 'Cambiar la cara ${i + 1}',
                  child: InkResponse(
                    key: ValueKey('corro_cara$i'),
                    onTap: () => setState(() {
                      do {
                        x.cara = (x.cara + 1) % cuantasCaras;
                      } while (_gente.any((y) => y != x && y.cara == x.cara));
                    }),
                    child: _cara(x.cara, 42),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: ValueKey('corro_nombre$i'),
                    controller: x.nombre,
                    maxLength: 12,
                    textCapitalization: TextCapitalization.words,
                    cursorColor: Colors.white,
                    style: _l(16, p: FontWeight.w500),
                    decoration: InputDecoration(hintText: 'Jugador ${i + 1}', hintStyle: _l(16, c: _gris), counterText: '', border: InputBorder.none, isDense: true),
                  ),
                ),
                TextButton(
                  key: ValueKey('corro_ayuda$i'),
                  onPressed: () => setState(() => x.ayuda = Ayuda.values[(x.ayuda.index + 1) % 3]),
                  child: Text(x.ayuda.nombre, style: _l(13, c: x.ayuda == Ayuda.nada ? _gris : _limon)),
                ),
                if (_gente.length > 2)
                  IconButton(
                    key: ValueKey('corro_quita$i'),
                    tooltip: 'Quitar',
                    onPressed: () => setState(() => _gente.removeAt(i)),
                    icon: const Icon(Icons.close_rounded, size: 18, color: _gris),
                  ),
              ]),
            ),
          if (_gente.length < asientos) TextButton.icon(key: const ValueKey('corro_mas'), onPressed: () => setState(() => _gente.add(_Quien('', _libre(), Ayuda.pistas))), icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20), label: Text('Alguien más', style: _l(15))),
          const SizedBox(height: 10),
          if (_gente.length < asientos) ...[
            Row(children: [
              Expanded(child: Text('Rivales de la app', style: _l(15, p: FontWeight.w600))),
              for (var n = 0; n <= min(3, asientos - _gente.length); n++) SizedBox(width: 38, height: 42, child: TextButton(key: ValueKey('corro_app$n'), style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero), onPressed: () => setState(() => _app = n), child: Text('$n', textScaler: TextScaler.noScaling, style: _l(16, c: n == min(_app, asientos - _gente.length) ? _limon : _gris)))),
            ]),
            const SizedBox(height: 14),
          ],
          const _Rotulo('Qué se juega quien quede en último lugar'),
          _Opciones(Prenda.values, _prenda, (x) => x.nombre, 'prenda', (x) => setState(() => _prenda = x)),
          const SizedBox(height: 18),
          const _Rotulo('Cuánto dura'),
          _Opciones(Ritmo.values, _ritmo, (x) => x.nombre, 'ritmo', (x) => setState(() => _ritmo = x)),
          _Nota(_ritmo.texto),
          const Spacer(),
          _Tecla('Repartir', _empieza, key: const ValueKey('repartir'), alto: 58, clara: true),
        ]),
      );
}

/// Entre turno y turno, para que nadie vea lo que no debe.
class _Pasa extends StatelessWidget {
  const _Pasa({required this.v, required this.cronica, required this.alVer, required this.alVolver});
  final Vista v;
  final List<String> cronica;
  final VoidCallback alVer, alVolver;
  @override
  Widget build(BuildContext context) {
    final x = v.sitios[v.yo];
    return _Hueco(titulo: '', alVolver: alVolver, hijos: [
      const Spacer(),
      _Salta(key: ValueKey('pasa${v.yo}'), child: _cara(x.cara, 118)),
      const SizedBox(height: 18),
      Text('Le toca a ${x.nombre}', textAlign: TextAlign.center, style: _l(27, p: FontWeight.w600)),
      const SizedBox(height: 6),
      Text('Pásale el móvil. Los demás, a mirar para otro lado.', textAlign: TextAlign.center, style: _l(15, c: _gris)),
      const SizedBox(height: 26),
      if (cronica.isNotEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF131316), borderRadius: BorderRadius.circular(20)),
          child: Column(children: [for (final t in cronica) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(t, textAlign: TextAlign.center, style: _l(14.5, c: _tenue)))]),
        ),
      const Spacer(),
      const SizedBox(height: 20),
      _Tecla('Soy ${x.nombre}. Ver mis cartas', alVer, key: const ValueKey('ver'), alto: 60, clara: true),
    ]);
  }
}

// ---------------------------------------------------------------- La escuela

int _hechas(Memoria m) => [for (var i = 0; i < clases.length; i++) if (m.numero('poquer_clases', 0) >> i & 1 == 1) i].length;

class _Aprende extends StatelessWidget {
  const _Aprende({required this.memoria, required this.alVolver});
  final Memoria memoria;
  final VoidCallback alVolver;
  @override
  Widget build(BuildContext context) {
    final n = _hechas(memoria);
    return Semantics(
      button: true,
      label: 'Aprende jugando. $n de ${clases.length} clases',
      excludeSemantics: true,
      child: Material(
        color: n == 0 ? _limon : _panel,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('aprende'),
          onTap: () async {
            toque();
            await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Escuela(memoria: memoria)));
            alVolver();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 16, 11),
            child: Row(children: [
              _cara(caraMaestra, 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Aprende jugando', style: _l(17, c: n == 0 ? _negro : Colors.white, p: FontWeight.w600)),
                  const SizedBox(height: 1),
                  Text(n == 0 ? '¿No has jugado nunca? Empieza aquí' : n == clases.length ? 'Todas las clases hechas' : '$n de ${clases.length} clases', style: _l(13, c: n == 0 ? const Color(0xFF45452A) : _gris)),
                ]),
              ),
              Icon(Icons.arrow_forward_rounded, size: 20, color: n == 0 ? _negro : _gris),
            ]),
          ),
        ),
      ),
    );
  }
}

class Escuela extends StatefulWidget {
  const Escuela({super.key, required this.memoria, this.prisa = 1});
  final Memoria memoria;
  final double prisa;
  @override
  State<Escuela> createState() => _EscuelaState();
}

class _EscuelaState extends State<Escuela> {
  Memoria get m => widget.memoria;
  bool _hecha(int i) => m.numero('poquer_clases', 0) >> i & 1 == 1;
  int get _toca => [for (var i = 0; i < clases.length; i++) if (!_hecha(i)) i].firstOrNull ?? -1;

  Future<void> _abre(int i) async {
    toque();
    final c = clases[i], yo = Yo.de(m, Yo.nombreEn(m)), jugadas = m.numero('poquer_jugadas', 0);
    final si = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => switch (c.forma) {
          Forma.cartas || Forma.mesa => QuienGana(clase: c),
          Forma.mano => Partida(silla: Guiada(c, yo, prisa: widget.prisa), memoria: m),
          Forma.verdad => Partida(silla: Anfitrion(yo, rivales: 2, nivel: Nivel.facil, dura: Ritmo.rapida, ayuda: Ayuda.consejos, prisa: widget.prisa)..empieza(), memoria: m),
        },
      ),
    );
    if (si ?? false || m.numero('poquer_jugadas', 0) > jugadas) {
      m.ponNumero('poquer_clases', m.numero('poquer_clases', 0) | 1 << i);
      golpe('ganas');
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: _Hueco(titulo: 'Aprende jugando', alVolver: () => Navigator.pop(context), hijos: [
          const SizedBox(height: 6),
          Text('Ocho clases de un par de minutos. No hace falta saber nada.', textAlign: TextAlign.center, style: _l(14, c: _gris)),
          const SizedBox(height: 18),
          for (final (i, c) in clases.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                button: true,
                label: '${c.nombre}. ${c.lema}${_hecha(i) ? '. Hecha' : ''}',
                excludeSemantics: true,
                child: Material(
                  color: i == _toca ? _limon : _panel,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('clase$i'),
                    onTap: () => _abre(i),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
                      child: Row(children: [
                        SizedBox(width: 30, child: _hecha(i) ? const Icon(Icons.check_rounded, color: Color(0xFF6FD08C), size: 22) : Text('${i + 1}', style: _l(19, c: i == _toca ? _negro : _gris, p: FontWeight.w600))),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.nombre, style: _l(16, c: i == _toca ? _negro : Colors.white, p: FontWeight.w600)),
                            Text(c.lema, style: _l(13, c: i == _toca ? const Color(0xFF45452A) : _gris)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// Dos manos y una pregunta. Seis aciertos y a otra cosa; fallar solo cuesta una más.
class QuienGana extends StatefulWidget {
  const QuienGana({super.key, required this.clase, this.azar});
  final Clase clase;
  final Random? azar;
  @override
  State<QuienGana> createState() => _QuienGanaState();
}

class _QuienGanaState extends State<QuienGana> {
  static const _meta = 6;
  late final _z = widget.azar ?? Random();
  bool get _conMesa => widget.clase.forma == Forma.mesa;
  int _bien = 0, _van = 0;
  bool? _dijo;
  late Duda _d = _nueva();
  Duda _nueva() => Duda.al(_z, conMesa: _conMesa, fina: _bien > 2);

  void _di(bool a) {
    if (_dijo != null) return;
    setState(() {
      _dijo = a;
      _van++;
      if (a == _d.ganaA) _bien++;
    });
    a == _d.ganaA ? golpe('moneda8') : toque('baja');
  }

  void _sigue() {
    if (_bien >= _meta) return Navigator.pop(context, true);
    toque('carta');
    setState(() {
      _dijo = null;
      _d = _nueva();
    });
  }

  Widget _fila(List<int> l, double ancho) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final (k, c) in l.indexed) Padding(padding: EdgeInsets.only(left: k > 0 ? 6 : 0), child: Naipe(c, ancho: ancho, alto: ancho * 1.38, apagada: _dijo != null && !_d.brillan.contains(c)))]);

  Widget _lado(bool a) {
    final gana = _dijo != null && a == _d.ganaA;
    return Semantics(
      button: _dijo == null,
      label: 'Mano de ${a ? 'arriba' : 'abajo'}',
      child: GestureDetector(
        key: ValueKey(a ? 'mano_a' : 'mano_b'),
        onTap: () => _di(a),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(24), border: Border.all(color: gana ? _limon : _panel, width: 2)),
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: _fila(a ? _d.a : _d.b, 54)),
            const SizedBox(height: 9),
            Text(_dijo == null ? ' ' : _d.nombre(a), textAlign: TextAlign.center, style: _l(14, c: gana ? _limon : _gris)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: _Hueco(titulo: widget.clase.nombre, alVolver: () => Navigator.pop(context), hijos: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var k = 0; k < _meta; k++) AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 3), width: 26, height: 6, decoration: BoxDecoration(color: k < _bien ? _limon : _panel, borderRadius: BorderRadius.circular(3)))]),
          const SizedBox(height: 16),
          Row(children: [
            _cara(caraMaestra, 46),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _dijo == null ? (_van == 0 ? widget.clase.intro : '¿Cuál gana?') : '${_dijo == _d.ganaA ? '¡Bien!' : 'No, gana la otra.'} ${_d.porque}',
                key: const ValueKey('dice'),
                style: _l(15),
              ),
            ),
          ]),
          const Spacer(),
          const SizedBox(height: 16),
          _lado(true),
          if (_conMesa) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Column(children: [Text('De todos', style: _l(12.5, c: _gris)), const SizedBox(height: 6), FittedBox(fit: BoxFit.scaleDown, child: _fila(_d.mesa, 54))])) else const SizedBox(height: 14),
          _lado(false),
          const Spacer(),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _Tecla('Qué gana a qué', () => ensenaManos(context), key: const ValueKey('chuleta'), alto: 54)),
            const SizedBox(width: 10),
            Expanded(child: _Tecla(_bien >= _meta ? 'Clase aprendida' : 'Otra', _dijo == null ? null : _sigue, key: const ValueKey('otra'), alto: 54, clara: true)),
          ]),
        ]),
      );
}
