part of 'polvora.dart';

// La mazmorra: el tablero, la mano de cartas y lo que se elige entre sótanos. Las reglas están en `polvora_mazmorra_reglas.dart`.

final _reglasMazmorra = <(String, String)>[
  ('rey', 'Eres un rey solo y no se mueve gratis: cada paso sale de una carta. Toca una carta y luego una casilla.'),
  ('polvora', 'Cada carta gasta pólvora. Tienes ${Mazmorra.carga} por turno, y cada baja te devuelve una: así se encadenan.'),
  ('navaja', 'Al acabar el turno te golpea quien te alcance, con los movimientos del ajedrez. En rojo tienes esas casillas. El peón anda recto y ataca en diagonal. Luego se acercan los demás.'),
  ('llave', 'Coge la llave y llega a la trampilla. En los sótanos 3, 6 y 9 la lleva alguien con chaleco: aguanta un golpe.'),
  ('piromano', 'Cuando se acaba la mecha cae el techo, y cada turno cuesta una vida.'),
  ('corazon', 'Si no dejas a nadie en pie, recuperas una vida.'),
  ('barril', 'El barril explota si le disparas, y alcanza a todo lo que tenga pegado. A ti también.'),
  ('libro', 'En cada sótano ganas una carta o quitas una de tu mazo. Un mazo corto repite antes lo bueno, pero nunca baja de ${Mazmorra.minimo}.'),
];

class MazmorraPantalla extends StatefulWidget {
  const MazmorraPantalla({super.key, required this.memoria});
  final Memoria memoria;
  static const clave = 'polvora_mazmorra';

  static Mazmorra? guardada(Memoria m) {
    if (m.aMedias(clave) case final s?) {
      try {
        return Mazmorra.deJson(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        m.guarda(clave, null);
      }
    }
    return null;
  }

  /// Una línea para el menú: por dónde vas o hasta dónde has llegado.
  static String resumen(Memoria m) {
    final v = guardada(m), mejor = m.numero('${clave}_mejor', 0), fuera = m.numero('${clave}_fuera', 0);
    if (v != null && (v.piso > 0 || v.turnos > 0)) return 'Vas por el sótano ${v.piso + 1} de ${Mazmorra.sotanos}';
    if (fuera > 0) return fuera == 1 ? 'Has salido una vez' : 'Has salido $fuera veces';
    return mejor == 0 ? 'Un rey solo, un mazo y nueve sótanos' : 'Lo más hondo: sótano $mejor de ${Mazmorra.sotanos}';
  }

  @override
  State<MazmorraPantalla> createState() => _MazmorraPantallaState();
}

class _MazmorraPantallaState extends State<MazmorraPantalla> with SingleTickerProviderStateMixin {
  Memoria get mem => widget.memoria;
  late Mazmorra m = MazmorraPantalla.guardada(mem) ?? _nueva();
  late final escena = Escena(this)..pon(_ve());

  /// La carta que se ha tocado, y dónde se puede jugar: casilla y cuántas vidas costaría acabar allí el turno.
  int? _carta;
  Map<int, bool> _van = {};

  /// Al acabar el turno ahora mismo, cuántas vidas se pierden.
  int _pierde = 0;

  /// Las vidas que se enseñan: bajan después de ver el golpe.
  int _vidas = 0;
  Set<int> _peligro = {};
  bool _ocupada = false;

  Mazmorra _nueva() => Mazmorra(DateTime.now().millisecondsSinceEpoch & 0xFFFFFF, min(mem.numero('${MazmorraPantalla.clave}_fuera', 0), Mazmorra.niveles.length - 1));

  @override
  void initState() {
    super.initState();
    escena.velocidad = mem.numero('polvora_rapido', 0) == 1 ? 2 : 1;
    _mira();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    escena.vive(!PolvoraJuego.quieto && !MediaQuery.disableAnimationsOf(context));
  }

  @override
  void dispose() {
    escena.dispose();
    super.dispose();
  }

  /// La mazmorra como un tablero de los de siempre, para dibujarla con lo mismo.
  Arena _ve() {
    final a = Arena.dibujada(List.filled(Mazmorra.alto, '.' * Mazmorra.ancho), partes: 0);
    a.tab[m.rey] = m.aspectoRey;
    for (final b in m.barriles) {
      a.tab[b] = barril;
    }
    for (final r in m.rivales) {
      a.tab[r.en] = r.aspecto;
    }
    return a;
  }

  static int _costaria(Mazmorra x) => x.vida - (x.copia()..acaba()).vida;

  void _mira() {
    _carta = null;
    _van = {};
    _vidas = m.vida;
    _pierde = m.momento == Momento.juega ? _costaria(m) : 0;
    _peligro = m.momento == Momento.juega ? m.peligro : {};
    if (m.momento == Momento.muerto || m.momento == Momento.libre) {
      final hondo = m.piso + 1;
      if (hondo > mem.numero('${MazmorraPantalla.clave}_mejor', 0)) mem.ponNumero('${MazmorraPantalla.clave}_mejor', hondo);
      mem.guarda(MazmorraPantalla.clave, null);
    } else {
      mem.guarda(MazmorraPantalla.clave, jsonEncode(m.aJson()));
    }
  }

  void _coge(int i) {
    if (_ocupada) return;
    toque('carta');
    setState(() {
      _van = {};
      if (_carta == i || !m.puede(i)) {
        _carta = null;
        return;
      }
      _carta = i;
      final n = m.mano[i];
      if (n.directa) return;
      for (final z in m.destinos(n)) {
        _van[z] = _costaria(m.copia()..juega(i, z)) > 0;
      }
    });
  }

  void _toca(int z) {
    final i = _carta;
    if (_ocupada || i == null) return;
    if (_van.containsKey(z)) {
      unawaited(_representa(() => m.juega(i, z)));
    } else if (z == m.rey && m.mano[i].directa) {
      _usa();
    } else {
      setState(_mira);
    }
  }

  void _usa() => unawaited(_representa(() => m.juega(_carta!, m.rey)));

  /// Hace algo, lo enseña y lo guarda.
  Future<void> _representa(List<Evento> Function() f) async {
    final tenia = m.llave, vivos = m.rivales.isNotEmpty, vida = m.vida, turno = m.turnos;
    final ev = f();
    setState(() {
      _ocupada = true;
      _carta = null;
      _van = {};
      _peligro = {};
      _pierde = 0;
    });
    // Los golpes, a su ritmo; los pasos de los demás, seguidos y deprisa.
    final n = m.turnos == turno ? ev.length : ev.indexWhere((e) => e.$1 == Suceso.mueve), golpes = n < 0 ? ev : ev.sublist(0, n), pasos = n < 0 ? const <Evento>[] : ev.sublist(n);
    final fin = _ve();
    if (golpes.isNotEmpty) await escena.representa(golpes, pasos.isEmpty ? fin : _antesDe(fin, pasos), 0);
    if (!mounted) return;
    if (pasos.isNotEmpty) {
      escena.prisa = 2.6;
      await escena.representa(pasos, fin, 1);
      if (!mounted) return;
    }
    if (ev.isEmpty) toque(m.chaleco ? 'clinc' : 'papel');
    escena.pon(fin);
    void dice(String t, String s) {
      Sonido.toca(s);
      escena.letrero((Mazmorra.ancho - 1) / 2, (Mazmorra.alto - 1) / 2, t, oro);
    }

    if (m.llave && !tenia) dice('¡LLAVE!', 'premio8');
    if (vivos && m.rivales.isEmpty) dice(m.vida > vida ? '¡LIMPIO! +1' : '¡LIMPIO!', 'publico');
    if (m.momento != Momento.juega) await escena.espera(700);
    if (!mounted) return;
    if (m.momento == Momento.premio) toque('palanca');
    if (m.momento == Momento.muerto) toque('mala');
    if (m.momento == Momento.libre) {
      toque('ganas');
      mem.ponNumero('${MazmorraPantalla.clave}_fuera', mem.numero('${MazmorraPantalla.clave}_fuera', 0) + 1);
    }
    setState(() {
      _ocupada = false;
      _mira();
    });
  }

  /// El tablero tal como estaba antes de esos pasos.
  static Arena _antesDe(Arena fin, List<Evento> pasos) {
    final a = fin.copia();
    for (final (_, de, hasta, c) in pasos.reversed) {
      a.tab[hasta] = 0;
      a.tab[de] = c;
    }
    return a;
  }

  void _baja(VoidCallback f) {
    toque('palanca');
    setState(() {
      f();
      _mira();
    });
    escena
      ..nuevaRonda()
      ..pon(_ve());
  }

  String get _consejo {
    if (_ocupada) return '';
    if (_carta case final i?) return m.mano[i].texto;
    if (_pierde > 0) return m.mecha == 0 && _peligro.contains(m.rey) == false ? 'El techo se cae: corre.' : 'Si acabas aquí, te dan. Muévete o quítalo de en medio.';
    if (m.nivel == 0 && m.piso == 0 && m.turnos < 3) return const ['Toca una carta y luego una casilla.', 'En rojo, donde te dan al acabar el turno.', 'Cada baja te devuelve pólvora: encadena.'][m.turnos];
    if (m.llave) return 'Tienes la llave: ve a la trampilla.';
    if (m.llaveEn >= 0) return 'Coge la llave y ve a la trampilla.';
    return 'La llave la lleva ${const ['', '', '', 'una torre', 'la dama', 'el otro rey'][m.rivales.firstWhere((r) => r.llave).f.index]}.';
  }

  Future<void> _mazo() async {
    toque('papel');
    final deja = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text('Tu mazo: ${m.cartas} cartas', style: tx(26, color: oro)),
            Text('${m.mazo.length} por robar y ${m.descarte.length} jugadas. Cuando se acaban, se baraja.', style: tx(16, color: cian)),
            const SizedBox(height: 8),
            for (final n in {...m.todas}) Padding(padding: const EdgeInsets.only(top: 8), child: _Truco(n, cuantas: m.todas.where((y) => y == n).length)),
            const SizedBox(height: 18),
            BotonNoche('Seguir', () => Navigator.pop(x), key: const ValueKey('entendido')),
            const SizedBox(height: 8),
            BotonNoche('Rendirse y empezar otra', () => Navigator.pop(x, true), key: const ValueKey('rendirse'), color: borde, alto: 48, letra: 17),
          ]),
        ),
      ),
    );
    if (deja == true && mounted) _baja(() => m = _nueva());
  }

  Future<void> _quita() async {
    toque('papel');
    final n = await showModalBottomSheet<Truco>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text('¿Qué carta quitas?', style: tx(26, color: oro)),
            Text('Con menos cartas, las buenas vuelven antes.', style: tx(16, color: cian)),
            const SizedBox(height: 8),
            for (final n in {...m.todas}) Padding(padding: const EdgeInsets.only(top: 8), child: _Truco(n, clave: 'quita_${n.name}', cuantas: m.todas.where((y) => y == n).length, alTocar: () => Navigator.pop(x, n))),
          ]),
        ),
      ),
    );
    if (n != null && mounted) _baja(() => m.quita(n));
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: m.momento == Momento.libre ? 'Fuera' : 'Sótano ${m.piso + 1} de ${Mazmorra.sotanos}',
        lugar: const [1, 2, 3][m.piso ~/ 3],
        ayuda: [
          for (final (d, t) in _reglasMazmorra) Padding(padding: const EdgeInsets.only(top: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Dibujo(d == 'libro' ? 'cuaderno' : d, 34), const SizedBox(width: 14), Expanded(child: Text(t, style: tx(17)))])),
        ],
        extra: Semantics(label: '$_vidas de ${Mazmorra.vidas} vidas', excludeSemantics: true, child: Row(children: [for (var i = 0; i < Mazmorra.vidas; i++) Padding(padding: const EdgeInsets.only(right: 4), child: Dibujo('corazon', 22, apagado: i >= _vidas))])),
        child: switch (_ocupada ? Momento.juega : m.momento) {
          Momento.juega => _tablero(),
          Momento.premio => _premio(),
          Momento.muerto || Momento.libre => _final(),
        },
      );

  Widget _tablero() {
    final sel = _carta, directa = sel != null && m.mano[sel].directa;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          label: m.mecha == 0 ? 'Mecha acabada' : 'Mecha: ${m.mecha} turnos',
          excludeSemantics: true,
          child: Row(children: [
            Text(m.mecha == 0 ? '¡Cae el techo!' : 'Mecha', style: tx(15, color: m.mecha == 0 ? _alerta : cian)),
            const SizedBox(width: 10),
            for (var i = 0; i < m.mechaLarga; i++) Expanded(child: Container(height: i == m.mecha - 1 ? 12 : 6, margin: const EdgeInsets.only(right: 3), color: i == m.mecha - 1 ? (m.mecha <= 2 ? sangre : const Color(0xFFFF9A3C)) : i < m.mecha ? cian : azul)),
          ]),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: TableroTactil(
            escena: escena,
            arena: _ve(),
            pintor: _MazmorraPintor(escena, m, llaveVista: !_ocupada, destinos: _van, alcance: _peligro, sel: directa ? m.rey : null, lugar: const [1, 2, 3][m.piso ~/ 3], avisos: {if (_pierde > 0) m.rey}),
            alTocar: _toca,
            voz: _voz,
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Semantics(
            label: '${m.polvora} de pólvora',
            excludeSemantics: true,
            child: SizedBox(
              width: 84,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Pólvora', textScaler: TextScaler.noScaling, style: tx(15, color: cian)), const SizedBox(height: 2), _Pizcas(m.polvora, 13, hueco: max(0, Mazmorra.carga - m.polvora))]),
            ),
          ),
          Expanded(child: Semantics(liveRegion: true, child: SizedBox(height: 44, child: Center(child: Text(_consejo, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: tx(15, color: _pierde > 0 && sel == null ? _alerta : hueso)))))),
        ]),
        const SizedBox(height: 4),
        SizedBox(
          height: 100,
          child: LayoutBuilder(builder: (_, k) {
            final n = m.mano.length, ancho = min(76.0, (k.maxWidth - 6 * max(0, n - 1)) / max(1, n));
            return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final (i, x) in m.mano.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                _Carta(x, key: ValueKey('carta$i'), ancho: ancho, puesta: sel == i, vale: !_ocupada && m.puede(i), alTocar: () => _coge(i)),
              ],
            ]);
          }),
        ),
        const SizedBox(height: 6),
        Row(children: [
          SizedBox(width: 100, child: BotonNoche('Mazo ${m.mazo.length}', _ocupada ? null : _mazo, key: const ValueKey('mazo'), color: borde, alto: 52, letra: 17)),
          const SizedBox(width: 8),
          Expanded(
            child: directa
                ? BotonNoche('Usar ${m.mano[sel].nombre.toLowerCase()}', _usa, key: const ValueKey('usa'), alto: 52)
                : BotonNoche(_pierde > 0 ? 'Acabar turno: −$_pierde' : 'Acabar turno', _ocupada ? null : () => unawaited(_representa(m.acaba)), key: const ValueKey('acaba'), color: _pierde > 0 ? sangre : oro, alto: 52),
          ),
        ]),
      ]),
    );
  }

  String _voz(int i) {
    final r = m.quien(i), donde = 'fila ${Mazmorra.alto - i ~/ Mazmorra.ancho}, columna ${i % Mazmorra.ancho + 1}';
    final que = i == m.rey ? 'Tú' : r != null ? '${r.f.nombre}${r.llave ? ' con la llave' : ''}' : m.muros.contains(i) ? 'Muro' : m.barriles.contains(i) ? 'Barril' : i == m.llaveEn ? 'Llave' : i == m.salida ? 'Trampilla' : 'Vacía';
    return '$que, $donde${_peligro.contains(i) ? ', peligro' : ''}${_van.containsKey(i) ? ', puedes ir' : ''}';
  }

  Widget _premio() => _Hoja(hijos: [
        _titular('¿Qué te llevas?'),
        Text('Una carta más para el mazo.', textAlign: TextAlign.center, style: tx(17, color: cian)),
        const SizedBox(height: 10),
        for (final (i, n) in m.oferta.indexed) Padding(padding: const EdgeInsets.only(top: 10), child: _Truco(n, clave: 'oferta$i', filo: oro, alTocar: () => _baja(() => m.elige(n)))),
      ], botones: [
        BotonNoche(m.puedeQuitar ? 'Mejor quito una del mazo' : 'El mazo ya no puede ser más corto', m.puedeQuitar ? _quita : null, key: const ValueKey('quita'), color: borde, alto: 48, letra: 17),
        BotonNoche('Nada, bajo así', () => _baja(() => m.elige(null)), key: const ValueKey('nada'), color: borde, alto: 48, letra: 17),
      ]);

  Widget _final() {
    final libre = m.momento == Momento.libre, sube = libre && m.nivel < Mazmorra.niveles.length - 1;
    return _Hoja(hijos: [
      Center(child: Dibujo(libre ? 'rey' : 'lapida', 120)),
      const SizedBox(height: 12),
      _titular(libre ? '¡Estás fuera!' : 'Aquí te quedas', libre ? oro : _alerta),
      Text(libre ? 'Nueve sótanos en ${m.turnos} turnos.' : 'Sótano ${m.piso + 1} de ${Mazmorra.sotanos}. Lo más hondo: ${mem.numero('${MazmorraPantalla.clave}_mejor', 0)}.', textAlign: TextAlign.center, style: tx(19)),
      const SizedBox(height: 4),
      Text('${m.cartas} cartas en el mazo y ${_cuantas(m.bajas)}.', textAlign: TextAlign.center, style: tx(17, color: cian)),
      if (sube) Padding(padding: const EdgeInsets.only(top: 16), child: _Caja(borde: oro, child: Row(children: [const Dibujo('ascenso', 34), const SizedBox(width: 12), Expanded(child: Text('La próxima bajada es más dura: más rivales y menos mecha.', style: tx(17)))]))),
    ], botones: [
      BotonNoche('Otra bajada', () => _baja(() => m = _nueva()), key: const ValueKey('otra')),
      BotonNoche('Salir', () => Navigator.maybePop(context), key: const ValueKey('salir'), color: borde),
    ]);
  }
}

/// La pólvora, contada en granos: la que queda y la que cuesta cada carta.
class _Pizcas extends StatelessWidget {
  const _Pizcas(this.n, this.lado, {this.hueco = 0, this.vale = true});
  final int n, hueco;
  final double lado;
  final bool vale;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 3, runSpacing: 3, children: [
        for (var i = 0; i < n + hueco; i++) Container(width: lado, height: lado, decoration: BoxDecoration(color: i >= n ? noche2 : vale ? const Color(0xFFFF9A3C) : gris, border: Border.all(color: i >= n ? borde : noche, width: 2))),
      ]);
}

/// Una carta de la mano: lo que cuesta arriba, el dibujo y el nombre.
class _Carta extends StatelessWidget {
  const _Carta(this.n, {super.key, required this.ancho, required this.puesta, required this.vale, required this.alTocar});
  final Truco n;
  final double ancho;
  final bool puesta, vale;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: vale,
        selected: puesta,
        label: '${n.nombre}, cuesta ${n.coste}. ${n.texto}',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: ancho,
            height: 92,
            margin: EdgeInsets.only(top: puesta ? 0 : 8, bottom: puesta ? 8 : 0),
            padding: const EdgeInsets.all(8),
            decoration: vale ? Losa(filo: puesta ? violeta : const Color(0xFFC09A8C), cara: hueso, luz: Colors.white, canto: const Color(0xFFEBCFA8), grosor: 5) : tela(),
            child: MediaQuery.withNoTextScaling(
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (n.coste == 0) Text('gratis', style: tx(13, color: vale ? violeta : gris)) else _Pizcas(n.coste, 10, vale: vale),
                ]),
                Expanded(child: Center(child: Dibujo(n.dibujo, 38, apagado: !vale))),
                FittedBox(fit: BoxFit.scaleDown, child: Text(n.nombre, style: tx(14, color: vale ? noche : gris))),
              ]),
            ),
          ),
        ),
      );
}

/// Una carta explicada, en una fila.
class _Truco extends StatelessWidget {
  const _Truco(this.n, {this.clave, this.cuantas = 1, this.filo = borde, this.alTocar});
  final Truco n;
  final String? clave;
  final int cuantas;
  final Color filo;
  final VoidCallback? alTocar;
  @override
  Widget build(BuildContext context) => Semantics(
        button: alTocar != null,
        child: GestureDetector(
          key: clave == null ? null : ValueKey(clave!),
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: _Caja(
            borde: filo,
            child: Row(children: [
              Dibujo(n.dibujo, 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${n.nombre}${cuantas > 1 ? ' ×$cuantas' : ''}', style: tx(20, color: oro)),
                  Text(n.texto, style: tx(16)),
                ]),
              ),
              const SizedBox(width: 8),
              if (n.coste == 0) Text('gratis', style: tx(15, color: cian)) else _Pizcas(n.coste, 13),
            ]),
          ),
        ),
      );
}

/// El tablero de siempre con lo suyo debajo: muros de sillería, la trampilla y la llave.
class _MazmorraPintor extends TableroPintor {
  _MazmorraPintor(super.e, this.m, {required this.llaveVista, super.destinos, super.alcance, super.sel, super.lugar, super.avisos}) : muros = {...m.muros}, salida = m.salida, llaveEn = m.llaveEn, abierta = m.llave;
  final Mazmorra m;
  final Set<int> muros;
  final int salida, llaveEn;
  final bool abierta;

  /// Mientras se mueven no se señala a quien lleva la llave: el dibujo no le seguiría.
  final bool llaveVista;

  @override
  void bajo(Canvas c, double u) {
    final l = lugares[lugar], d = u / 24, q = Paint()..isAntiAlias = false;
    void en(int i, List<(int, int, int, int, Color)> cajas) {
      final x = i % Mazmorra.ancho * u, y = i ~/ Mazmorra.ancho * u;
      for (final (a, b, w, h, k) in cajas) {
        c.drawRect(Rect.fromLTWH(x + a * d, y + b * d, w * d, h * d), q..color = k);
      }
    }

    final piedra = Color.lerp(l.canto, l.losa2, .3)!, luz = Color.lerp(l.canto, l.losa2, .75)!, junta = Color.lerp(l.canto, Colors.black, .55)!;
    for (final i in muros) {
      en(i, [
        (0, 0, 24, 24, junta),
        for (var f = 0; f < 3; f++)
          for (var k = f.isEven ? 0 : -6; k < 24; k += 12) ...[
            (max(0, k), f * 7, min(k + 11, 24) - max(0, k), 6, piedra),
            (max(0, k), f * 7, min(k + 11, 24) - max(0, k), 1, luz),
          ],
        (0, 21, 24, 3, junta),
      ]);
    }
    const madera = Color(0xFFB07A55), oscura = Color(0xFF532C22);
    en(salida, abierta
        ? [(2, 2, 20, 20, oro), (4, 4, 16, 16, noche), (5, 6, 14, 3, madera), (6, 11, 12, 3, const Color(0xFF7A5038)), (7, 16, 10, 2, oscura)]
        : [(2, 2, 20, 20, oscura), for (var k = 0; k < 4; k++) (3 + k * 5, 3, 4, 18, madera), (3, 6, 18, 2, gris), (3, 16, 18, 2, gris), (10, 10, 5, 5, noche), (12, 11, 1, 3, oro)]);
  }

  @override
  void paint(Canvas c, Size z) {
    super.paint(c, z);
    final u = z.width / Mazmorra.ancho;
    // En el suelo, por encima de la marca de destino.
    if (llaveEn >= 0) Estampas.pon(c, Estampas.de('llave'), Rect.fromLTWH((llaveEn % Mazmorra.ancho + .2) * u, (llaveEn ~/ Mazmorra.ancho + (this.destinos.containsKey(llaveEn) ? .02 : .2)) * u, u * .6, u * .6));
    final r = m.rivales.where((r) => r.llave).firstOrNull;
    if (r != null && llaveVista) Estampas.pon(c, Estampas.de('llave'), Rect.fromLTWH((r.en % Mazmorra.ancho + .58) * u, (r.en ~/ Mazmorra.ancho - .12) * u, u * .46, u * .46));
  }
}
