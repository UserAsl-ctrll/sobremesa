part of 'polvora.dart';

// La mazmorra: el tablero, la mano de cartas y lo que se elige entre sótanos. Las reglas están en `polvora_mazmorra_reglas.dart`.

final _reglasMazmorra = <(String, String)>[
  ('rey', 'Eres un rey solo y no se mueve gratis: cada paso sale de una carta. Lleva el rey con el dedo y se gasta la más barata que llegue, o lleva tú la carta al tablero.'),
  ('polvora', 'Cada carta gasta pólvora. Tienes ${Mazmorra.carga} por turno, y cada baja te devuelve una: así se encadenan.'),
  ('navaja', 'Al acabar el turno te golpea quien te alcance, con los movimientos del ajedrez. En rojo tienes esas casillas. El peón anda recto y ataca en diagonal. Luego se acercan los demás.'),
  ('llave', 'Coge la llave y llega a la trampilla. En los sótanos 3, 6 y 9 la lleva alguien con chaleco: aguanta un golpe.'),
  ('piromano', 'Cuando se acaba la mecha cae el techo, y cada turno cuesta una vida.'),
  ('corazon', 'Si no dejas a nadie en pie, recuperas una vida.'),
  ('barril', 'El barril explota si le disparas, y alcanza a todo lo que tenga pegado. A ti también.'),
  ('visto', 'Cada sótano trae un encargo. Si lo cumples, eliges dos veces en vez de una.'),
  ('engranaje', 'Si la trampilla está tras una reja, pisa el engranaje para abrirla. O salta por encima. Los escudos del suelo paran un golpe.'),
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

  /// La carta que se ha tocado, dónde se puede jugar y si acabar allí el turno costaría una vida.
  int? _carta;
  Map<int, bool> _van = {};

  /// Con qué carta se llega a cada casilla. Si se ha tocado al rey, la más barata de la mano.
  Map<int, int> _con = {};

  /// La casilla a la que apunta una carta que se lleva con el dedo.
  int _apuntada = -1;
  final _losas = GlobalKey();

  /// Antes de bajar se elige quién, si ya hay más de una persona.
  late bool _eligiendo = MazmorraPantalla.guardada(mem) == null && _hay.length > 1;
  /// Quien se abre con esta bajada.
  List<Maestro> _nuevos = [];
  int get _hondo => mem.numero('${MazmorraPantalla.clave}_mejor', 0);
  List<Maestro> get _hay => [for (final x in Maestro.values) if (x.desde <= _hondo) x];

  /// Al acabar el turno ahora mismo, cuántas vidas se pierden.
  int _pierde = 0;

  /// Las vidas que se enseñan: bajan después de ver el golpe.
  int _vidas = 0;
  Set<int> _peligro = {};
  bool _ocupada = false;

  Mazmorra _nueva([Maestro quien = Maestro.destronado]) => Mazmorra(DateTime.now().millisecondsSinceEpoch & 0xFFFFFF, min(mem.numero('${MazmorraPantalla.clave}_fuera', 0), Mazmorra.niveles.length - 1), quien);

  /// Otra bajada: si hay a quién elegir, se pregunta.
  void _otra() => _hay.length > 1 ? setState(() => _eligiendo = true) : _baja(() => m = _nueva());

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
    _con = {};
    _apuntada = -1;
    _vidas = m.vida;
    _pierde = m.momento == Momento.juega ? _costaria(m) : 0;
    _peligro = m.momento == Momento.juega ? m.peligro : {};
    if (m.momento == Momento.muerto || m.momento == Momento.libre) {
      final hondo = m.piso + 1;
      _nuevos = [for (final x in Maestro.values) if (x.desde > _hondo && x.desde <= hondo) x];
      if (hondo > mem.numero('${MazmorraPantalla.clave}_mejor', 0)) mem.ponNumero('${MazmorraPantalla.clave}_mejor', hondo);
      mem.guarda(MazmorraPantalla.clave, null);
    } else if (!_eligiendo) {
      mem.guarda(MazmorraPantalla.clave, jsonEncode(m.aJson()));
    }
  }

  void _coge(int i) {
    if (_ocupada) return;
    toque('carta');
    setState(() {
      _van = {};
      _con = {};
      if (_carta == i || !m.puede(i)) {
        _carta = null;
        return;
      }
      _carta = i;
      _apunta(i);
    });
  }

  void _apunta(int i) {
    if (m.mano[i].directa) return;
    for (final z in m.destinos(m.mano[i])) {
      if (_con[z] case final k? when m.mano[k].coste <= m.mano[i].coste) continue;
      _con[z] = i;
      _van[z] = _costaria(m.copia()..juega(i, z)) > 0;
    }
  }

  /// Al tocar o coger al rey se ve todo adonde llega con la mano que tiene.
  bool _cogeRey() {
    if (_ocupada) return false;
    setState(() {
      _carta = null;
      _van = {};
      _con = {};
      for (var i = 0; i < m.mano.length; i++) {
        if (m.mano[i].mueve && m.puede(i)) _apunta(i);
      }
    });
    return _van.isNotEmpty;
  }

  void _sueltaRey(int j) {
    final va = _con.containsKey(j);
    escena.deja(va: va);
    if (va) return _toca(j);
    if (j != m.rey) toque('tope');
  }

  /// Una carta va con el dedo. Las de moverse levantan al rey; las demás apuntan.
  void _llevaCarta(int i, Offset en) {
    final caja = _losas.currentContext?.findRenderObject() as RenderBox?;
    if (_ocupada || _carta != i || caja == null) return;
    final q = caja.globalToLocal(en), o = Offset(q.dx / caja.size.width * Mazmorra.ancho, q.dy / caja.size.height * (Mazmorra.alto + .2)), dentro = o.dy < Mazmorra.alto + .2;
    if (m.mano[i].mueve) {
      if (escena.llevada < 0 && dentro) escena.coge(m.rey, o.dx, o.dy);
      return escena.lleva(o.dx, o.dy, _van.keys.toSet(), {for (final x in _van.entries) if (x.value) x.key});
    }
    final z = !dentro ? -1 : m.mano[i].directa ? m.rey : Escena.apunta(o.dx, o.dy, Mazmorra.ancho, Mazmorra.alto, m.rey, _van.keys.toSet()), vale = m.mano[i].directa || _van.containsKey(z) ? z : -1;
    if (vale == _apuntada) return;
    if (vale >= 0) toque('paso');
    setState(() => _apuntada = vale);
  }

  void _sueltaCarta(int i) {
    if (_ocupada || _carta != i) return;
    if (escena.llevada >= 0) return _sueltaRey(escena.sobre);
    if (_apuntada >= 0) _toca(_apuntada);
  }

  void _toca(int z) {
    final i = _carta;
    if (_ocupada) return;
    if (_con[z] case final k?) {
      unawaited(_representa(() => m.juega(k, z)));
    } else if (z == m.rey && i != null && m.mano[i].directa) {
      _usa();
    } else if (z == m.rey && _van.isEmpty) {
      toque('paso');
      _cogeRey();
    } else {
      setState(_mira);
    }
  }

  void _usa() => unawaited(_representa(() => m.juega(_carta!, m.rey)));

  /// Hace algo, lo enseña y lo guarda.
  Future<void> _representa(List<Evento> Function() f) async {
    final tenia = m.llave, reja = m.rejas.isNotEmpty, piso = m.piso, escudo = m.escudo, vivos = m.rivales.isNotEmpty, vida = m.vida, turno = m.turnos;
    final ev = f();
    setState(() {
      _ocupada = true;
      _carta = null;
      _van = {};
      _con = {};
      _apuntada = -1;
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
    if (reja && m.rejas.isEmpty && m.piso == piso) dice('¡ABIERTO!', 'derrumbe');
    if (m.escudo && !escudo) dice('¡ESCUDO!', 'clinc');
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
    if (_van.isNotEmpty) return 'Suelta al rey donde quieras: se gasta la carta más barata.';
    if (_pierde > 0) return m.mecha == 0 && _peligro.contains(m.rey) == false ? 'El techo se cae: corre.' : 'Si acabas aquí, te dan. Muévete o quítalo de en medio.';
    if (m.nivel == 0 && m.piso == 0 && m.turnos < 3) return const ['Lleva al rey con el dedo adonde quieras.', 'En rojo, donde te dan al acabar el turno.', 'Cada baja te devuelve pólvora: encadena.'][m.turnos];
    if (m.rejas.isNotEmpty) return 'La trampilla está tras una reja: pisa el engranaje.';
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
    if (deja == true && mounted) _otra();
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
        titulo: _eligiendo ? 'La mazmorra' : m.momento == Momento.libre ? 'Fuera' : 'Sótano ${m.piso + 1} de ${Mazmorra.sotanos}',
        lugar: const [1, 2, 3][m.piso ~/ 3],
        ayuda: [
          for (final (d, t) in _reglasMazmorra) Padding(padding: const EdgeInsets.only(top: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Dibujo(d == 'libro' ? 'cuaderno' : d, 34), const SizedBox(width: 14), Expanded(child: Text(t, style: tx(17)))])),
        ],
        extra: _eligiendo ? null : Semantics(label: '$_vidas de ${Mazmorra.vidas} vidas', excludeSemantics: true, child: Row(children: [for (var i = 0; i < Mazmorra.vidas; i++) Padding(padding: const EdgeInsets.only(right: 4), child: Dibujo('corazon', 22, apagado: i >= _vidas))])),
        child: _eligiendo ? _quien() : switch (_ocupada ? Momento.juega : m.momento) {
          Momento.juega => _tablero(),
          Momento.premio => _premio(),
          Momento.muerto || Momento.libre => _final(),
        },
      );

  /// Quién baja: una lista, y se toca a quien se quiera. Quien falta dice qué hay que hacer.
  Widget _quien() => _Hoja(hijos: [
        _titular('¿Quién baja?'),
        const SizedBox(height: 6),
        for (final x in Maestro.values)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Semantics(
              button: x.desde <= _hondo,
              child: GestureDetector(
                key: ValueKey('quien_${x.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: x.desde > _hondo
                    ? null
                    : () {
                        _eligiendo = false;
                        _baja(() => m = _nueva(x));
                      },
                child: _Caja(
                  borde: x.desde <= _hondo ? oro : borde,
                  child: Row(children: [
                    if (x.desde <= _hondo) Dibujo.pieza(codigo(0, Ficha.rey, alma: x.gorro), 58) else const SizedBox(width: 58, child: Center(child: Dibujo('llave', 38, apagado: true))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.nombre, style: tx(20, color: x.desde <= _hondo ? oro : cian)), Text(x.desde <= _hondo ? x.mana : 'Llega al sótano ${x.desde} para que baje.', style: tx(16))])),
                  ]),
                ),
              ),
            ),
          ),
      ], botones: const []);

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
            for (var i = 0; i < m.mechaLarga; i++) Expanded(child: Container(height: i == m.mecha - 1 ? 12 : 6, margin: const EdgeInsets.only(right: 3), color: i == m.mecha - 1 ? (m.mecha <= 2 ? sangre : const Color(0xFFFF1F4F)) : i < m.mecha ? cian : azul)),
          ]),
        ),
        SizedBox(
          height: 24,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(children: [
              Container(width: 13, height: 13, decoration: BoxDecoration(color: m.cumple ? oro : null, border: Border.all(color: m.fallado ? gris : oro, width: 2))),
              const SizedBox(width: 6),
              Text('Encargo: ${m.encargo.texto}${m.encargo == Encargo.deprisa && !m.fallado ? ' (vas por el ${m.turnosAqui + 1})' : ''}', textScaler: TextScaler.noScaling, style: tx(15, color: m.fallado ? gris : oro).copyWith(decoration: m.fallado ? TextDecoration.lineThrough : null)),
            ]),
          ),
        ),
        Expanded(
          child: TableroTactil(
            losas: _losas,
            escena: escena,
            arena: _ve(),
            pintor: _MazmorraPintor(escena, m, llaveVista: !_ocupada, apuntada: directa ? -1 : _apuntada, destinos: _van, alcance: _peligro, sel: directa || sel == null && _van.isNotEmpty ? m.rey : null, lugar: const [1, 2, 3][m.piso ~/ 3], avisos: {if (_pierde > 0) m.rey}),
            alTocar: _toca,
            alCoger: (i) => i == m.rey && (sel != null && _van.isNotEmpty && m.mano[sel].mueve || _cogeRey()),
            alSoltar: (_, j) => _sueltaRey(j),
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
          height: MediaQuery.sizeOf(context).height < 620 ? 86 : 100,
          child: ListenableBuilder(listenable: escena, builder: (_, _) => LayoutBuilder(builder: (_, k) {
            // Al llevar al rey se levanta la carta que se va a gastar.
            final gasta = escena.llevada >= 0 ? _con[escena.sobre] : null, n = m.mano.length, ancho = min(76.0, (k.maxWidth - 6 * max(0, n - 1)) / max(1, n));
            return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final (i, x) in m.mano.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                _Carta(x, key: ValueKey('carta$i'), ancho: ancho, puesta: gasta == null ? sel == i : gasta == i, vale: !_ocupada && m.puede(i), alTocar: () => _coge(i), alCoger: () => _carta == i || !m.puede(i) ? null : _coge(i), alLlevar: (o) => _llevaCarta(i, o), alSoltar: () => _sueltaCarta(i)),
              ],
            ]);
          })),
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
    final que = i == m.rey ? 'Tú' : r != null ? '${r.f.nombre}${r.llave ? ' con la llave' : ''}' : m.muros.contains(i) ? 'Muro' : m.barriles.contains(i) ? 'Barril' : i == m.llaveEn ? 'Llave' : m.rejas.contains(i) ? 'Reja' : i == m.engranaje ? 'Engranaje' : m.escudos.contains(i) ? 'Escudo' : i == m.salida ? 'Trampilla' : 'Vacía';
    return '$que, $donde${_peligro.contains(i) ? ', peligro' : ''}${_van.containsKey(i) ? ', puedes ir' : ''}';
  }

  Widget _premio() => _Hoja(hijos: [
        _titular('¿Qué te llevas?'),
        Text(m.premios > 1 ? 'Encargo cumplido: eliges dos veces.' : 'Una carta más para el mazo.', textAlign: TextAlign.center, style: tx(17, color: cian)),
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
      for (final x in _nuevos) Padding(padding: const EdgeInsets.only(top: 14), child: _Caja(borde: oro, child: Row(children: [Dibujo.pieza(codigo(0, Ficha.rey, alma: x.gorro), 48), const SizedBox(width: 12), Expanded(child: Text('Ya puede bajar otro rey: ${x.nombre}.', style: tx(17)))]))),
      if (sube) Padding(padding: const EdgeInsets.only(top: 16), child: _Caja(borde: oro, child: Row(children: [const Dibujo('ascenso', 34), const SizedBox(width: 12), Expanded(child: Text('La próxima bajada es más dura: más rivales y menos mecha.', style: tx(17)))]))),
    ], botones: [
      BotonNoche('Otra bajada', _otra, key: const ValueKey('otra')),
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
        for (var i = 0; i < n + hueco; i++) Container(width: lado, height: lado, decoration: BoxDecoration(color: i >= n ? noche2 : vale ? const Color(0xFFFF1F4F) : gris, border: Border.all(color: i >= n ? borde : noche, width: 2))),
      ]);
}

/// Una carta de la mano: lo que cuesta arriba, el dibujo y el nombre.
class _Carta extends StatelessWidget {
  const _Carta(this.n, {super.key, required this.ancho, required this.puesta, required this.vale, required this.alTocar, required this.alCoger, required this.alLlevar, required this.alSoltar});
  final Truco n;
  final double ancho;
  final bool puesta, vale;
  final VoidCallback alTocar, alCoger, alSoltar;
  final void Function(Offset) alLlevar;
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
          onPanStart: (_) => alCoger(),
          onPanUpdate: (x) => alLlevar(x.globalPosition),
          onPanEnd: (_) => alSoltar(),
          onPanCancel: alSoltar,
          excludeFromSemantics: true,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: ancho,
            height: MediaQuery.sizeOf(context).height < 620 ? 78 : 92,
            margin: EdgeInsets.only(top: puesta ? 0 : 8, bottom: puesta ? 8 : 0),
            padding: EdgeInsets.all(MediaQuery.sizeOf(context).height < 620 ? 6 : 8),
            decoration: vale ? Losa(filo: puesta ? violeta : const Color(0xFF9888B8), cara: hueso, luz: Colors.white, canto: const Color(0xFFFFEBCF), grosor: 5) : tela(),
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
  _MazmorraPintor(super.e, this.m, {required this.llaveVista, this.apuntada = -1, super.destinos, super.alcance, super.sel, super.lugar, super.avisos}) : muros = {...m.muros}, salida = m.salida, llaveEn = m.llaveEn, abierta = m.llave, rejas = {...m.rejas}, escudos = {...m.escudos}, engranaje = m.engranaje;

  /// Adónde va el golpe de la carta que se lleva.
  final int apuntada, engranaje;
  final Set<int> rejas, escudos;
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
    const madera = Color(0xFF9888B8), oscura = Color(0xFF232B4A);
    en(salida, abierta
        ? [(2, 2, 20, 20, oro), (4, 4, 16, 16, noche), (5, 6, 14, 3, madera), (6, 11, 12, 3, const Color(0xFF5A5480)), (7, 16, 10, 2, oscura)]
        : [(2, 2, 20, 20, oscura), for (var k = 0; k < 4; k++) (3 + k * 5, 3, 4, 18, madera), (3, 6, 18, 2, gris), (3, 16, 18, 2, gris), (10, 10, 5, 5, noche), (12, 11, 1, 3, oro)]);
    for (final i in rejas) {
      en(i, [
        (0, 0, 24, 24, junta.withValues(alpha: .35)),
        for (var k = 0; k < 4; k++) ...[(2 + k * 6, 0, 4, 24, noche), (3 + k * 6, 0, 2, 23, gris), (3 + k * 6, 0, 1, 23, Colors.white54)],
        for (final f in const [5, 15]) ...[(0, f, 24, 4, noche), (0, f + 1, 24, 2, gris)],
      ]);
    }
    void cosa(String que, int i) => Estampas.pon(c, Estampas.de(que), Rect.fromLTWH((i % Mazmorra.ancho + .21) * u, (i ~/ Mazmorra.ancho + .21) * u, u * .58, u * .58));
    if (engranaje >= 0) cosa('engranaje', engranaje);
    for (final i in escudos) {
      cosa('escudo', i);
    }
    if (apuntada >= 0) camino(c, u, m.rey, apuntada, sangre);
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
