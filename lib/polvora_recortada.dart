part of 'polvora.dart';

// La recortada: un rey solo con una escopeta. Las reglas están en `polvora_recortada_reglas.dart`.

final _reglasRecortada = <(String, String)>[
  ('rey', 'Un turno, una cosa: andas una casilla o disparas. Al andar metes un cartucho, así que moverte también es recargar.'),
  ('escopeta', 'Se dispara en línea recta o en diagonal. Pegado haces 3 de daño, y pierdes uno por cada casilla que te alejes. De lejos se abre y alcanza también a los de los lados. Lo que le sobra a una baja sigue adelante.'),
  ('reloj', 'El número de cada rival son los turnos que le faltan para moverse. Cuando llega a 1, tiembla: es el siguiente. En rojo, donde te daría.'),
  ('corazon', 'Los cuadraditos son la vida. Los que parpadean son los que le quitarías con un tiro.'),
  ('navaja', 'A quien le quede una vida lo rematas a cuchillo andando encima, sin gastar cartucho.'),
  ('relicario', 'Quien cae te deja su alma, salvo peones y reyes. Gástala para moverte una vez como esa pieza y recargar del todo.'),
  ('chaleco', 'Cada chaleco para un golpe. Sin chalecos, el siguiente es el último. Tras cada jefe ganas uno.'),
  ('corona', 'Se gana al tumbar a su rey. Los demás huyen.'),
  ('visto', 'Aquí no hay suerte escondida. Si con una jugada te van a dar, sale una ! y hay que tocar dos veces.'),
  ('ascenso', 'Hay cartas que hacen pareja: juntas desatan algo más. Las suyas también, y siempre contestan a lo que elijas tú.'),
  ('piromano', 'Tras ${Recortada.paciencia} turnos sin bajas, el suelo se agrieta por los bordes y se hunde un turno después.'),
];

class RecortadaPantalla extends StatefulWidget {
  const RecortadaPantalla({super.key, required this.memoria});
  final Memoria memoria;
  static const clave = 'polvora_recortada';

  /// Lo que quedó a medias, con las jugadas que todavía se pueden deshacer.
  static (Recortada, List<String>)? guardada(Memoria m) {
    if (m.aMedias(clave) case final s?) {
      try {
        final j = jsonDecode(s) as Map<String, dynamic>;
        return (Recortada.deJson(j['r'] as Map<String, dynamic>), (j['atras'] as List).cast<String>());
      } catch (_) {
        m.guarda(clave, null);
      }
    }
    return null;
  }

  static String resumen(Memoria m) {
    final r = guardada(m)?.$1, mejor = m.numero('${clave}_mejor', 0), gana = m.numero('${clave}_gana', 0);
    if (r != null && r.paso != Paso.muerto && (r.asalto > 0 || r.turnos > 0)) return 'Vas por el asalto ${r.asalto + 1} de ${Recortada.asaltos}';
    if (gana > 0) return gana == 1 ? 'La has ganado una vez' : 'La has ganado $gana veces';
    return mejor == 0 ? 'Tú solo con una escopeta contra todos' : 'Lo más lejos: asalto $mejor de ${Recortada.asaltos}';
  }

  @override
  State<RecortadaPantalla> createState() => _RecortadaPantallaState();
}

class _RecortadaPantallaState extends State<RecortadaPantalla> with SingleTickerProviderStateMixin {
  Memoria get mem => widget.memoria;
  late Recortada r;
  late List<String> _atras;
  late final escena = Escena(this);

  /// El alma que se va a gastar, a quién se está mirando y la casilla peligrosa tocada una vez.
  int? _alma, _mirado, _seguro;
  Map<int, bool> _van = {};
  Map<int, int> _blancos = {};
  Set<int> _peligro = {};

  /// Lo que haría cada tiro, con todo lo que desata.
  Map<int, Map<int, int>> _efectos = {};
  bool _dueleRecargar = false, _ocupada = false;
  int? _trato;

  /// Lo que se enseña mientras dura la animación: los chalecos bajan cuando se ve el golpe.
  int _chalecos = 0;
  int get _tope => min(mem.numero('${RecortadaPantalla.clave}_gana', 0), Recortada.topeNivel);

  Recortada _nueva([int? nivel]) => Recortada(DateTime.now().millisecondsSinceEpoch & 0xFFFFFF, nivel ?? _tope);

  @override
  void initState() {
    super.initState();
    final g = RecortadaPantalla.guardada(mem);
    r = g?.$1 ?? _nueva();
    _atras = g?.$2 ?? [];
    escena
      ..conservaArma = true
      ..velocidad = mem.numero('polvora_rapido', 0) == 1 ? 2 : 1
      ..pon(_ve());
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
    Sonido.musica('musica');
    super.dispose();
  }

  /// La escuadra como un tablero de los de siempre, para dibujarla con lo mismo.
  Arena _ve() {
    final n = r.casillas, a = Arena(r.ancho, r.alto, Uint32List(n), [...r.huecos, for (var i = 0; i < n; i++) if (!r.huecos.contains(i)) i], caidas: r.huecos.length, partes: 0);
    a.tab[r.rey] = r.paso == Paso.muerto ? 0 : conArma(codigo(0, Ficha.rey), Arma.escopeta);
    for (final x in r.piezas) {
      a.tab[x.en] = x.aspecto;
    }
    return a;
  }

  void _mira() {
    _alma = _mirado = _seguro = _trato = null;
    _chalecos = r.chalecos;
    final juega = r.paso == Paso.juega;
    _peligro = juega ? r.peligro : {};
    _dueleRecargar = juega && r.duele(recarga);
    _apunta();
    final hondo = r.paso == Paso.gana ? Recortada.asaltos : r.asalto + 1;
    if (hondo > mem.numero('${RecortadaPantalla.clave}_mejor', 0) && (r.asalto > 0 || r.turnos > 0)) mem.ponNumero('${RecortadaPantalla.clave}_mejor', hondo);
    // Se guarda tras cada jugada, también al caer: cerrar la app no te quita la opción de volver atrás.
    mem.guarda(RecortadaPantalla.clave, r.paso == Paso.gana ? null : jsonEncode({'r': r.aJson(), 'atras': _atras}));
    Sonido.musica(juega && (r.capitan != null || r.chalecos == 0) ? 'lucha' : 'musica');
  }

  /// Todo lo que se puede hacer desde aquí, y si después te darían.
  void _apunta() {
    final n = _alma;
    _blancos = r.paso != Paso.juega || n != null ? {} : r.blancos;
    _efectos = {for (final z in _blancos.keys) z: r.efecto(z)};
    _van = r.paso != Paso.juega ? {} : {if (n != null) for (final z in r.vuelos(n)) z: r.duele(gastaAlma(n, z)) else ...{for (final z in r.pasos) z: r.duele(anda(z)), for (final z in _blancos.keys) z: r.duele(tira(z))}};
  }

  /// Lo que significa tocar o soltar ahí. Con el dedo se va a cuchillo; tocando, se dispara si queda con qué.
  Accion? _queHace(int z, {required bool arrastra}) {
    if (_alma case final n?) return _van.containsKey(z) ? gastaAlma(n, z) : null;
    final pisa = r.pasos.contains(z), tiro = _blancos.containsKey(z);
    if (pisa && (arrastra || !tiro)) return anda(z);
    return tiro ? tira(z) : null;
  }

  void _toca(int z, {bool arrastra = false}) {
    if (_ocupada) return;
    final x = _queHace(z, arrastra: arrastra);
    if (x == null) {
      final q = r.quien(z);
      toque(q == null ? 'tope' : 'paso');
      setState(() {
        _alma = null;
        _seguro = null;
        _mirado = q == null || _mirado == z ? null : z;
        _apunta();
      });
      return;
    }
    if (r.duele(x) && _seguro != z) {
      toque('peligro');
      setState(() {
        _seguro = z;
        _mirado = null;
      });
      return;
    }
    unawaited(_haz(x));
  }

  void _suelta(int z) {
    final va = z != r.rey && _queHace(z, arrastra: true) != null, tira = va && _queHace(z, arrastra: true)!.que == Hace.tira;
    final listo = va && (_seguro == z || !r.duele(_queHace(z, arrastra: true)!));
    escena.deja(va: listo && !tira);
    if (va) return _toca(z, arrastra: true);
    if (z != r.rey) toque('tope');
  }

  Future<void> _haz(Accion x) async {
    final antes = jsonEncode(r.aJson()), chalecos = r.chalecos, tiene = r.almas.length, rafaga = r.rafagado;
    final ev = r.juega(x);
    _atras = [..._atras, antes];
    if (_atras.length > Recortada.moviolas) _atras.removeAt(0);
    // Se guarda ya: si se cierra la app a media animación, la jugada cuenta.
    mem.guarda(RecortadaPantalla.clave, r.paso == Paso.gana ? null : jsonEncode({'r': r.aJson(), 'atras': _atras}));
    setState(() {
      _ocupada = true;
      _alma = _mirado = _seguro = null;
      _van = {};
      _blancos = {};
      _efectos = {};
      _peligro = {};
    });
    if (x.que == Hace.recarga) toque('palanca');
    // Los pasos de los demás van seguidos y deprisa; lo que importa, a su ritmo.
    final tuyo = ev.indexWhere((e) => e.$1 == Suceso.mueve && bandoDe(e.$4) == 1), n = tuyo < 0 ? ev.length : tuyo, fin = _ve();
    if (n > 0) await escena.representa(ev.sublist(0, n), fin, 0, deja: n < ev.length);
    if (!mounted) return;
    if (n < ev.length) {
      escena.prisa = 2.4;
      await escena.representa(ev.sublist(n), fin, 1);
      if (!mounted) return;
    }
    escena.pon(fin);
    void dice(String t, String s) {
      Sonido.toca(s);
      escena.letrero((r.ancho - 1) / 2, (r.alto - 1) / 2, t, oro);
    }

    if (r.rafagado && !rafaga && r.paso == Paso.juega) {
      dice('¡RÁFAGA! OTRA VEZ', 'racha');
    } else if (r.almas.length > tiene && x.que != Hace.alma && r.paso == Paso.juega) dice('¡ALMA!', 'alma');
    if (r.chalecos < chalecos && r.paso == Paso.juega) toque('clinc');
    if (r.paso == Paso.trato || r.paso == Paso.gana) {
      dice(r.paso == Paso.gana ? '¡SE ACABÓ!' : '¡ASALTO GANADO!', r.paso == Paso.gana ? 'ganas' : 'gana8');
      await escena.espera(900);
    }
    if (r.paso == Paso.muerto) {
      toque('mala');
      await escena.espera(500);
    }
    if (!mounted) return;
    if (r.paso == Paso.gana) mem.ponNumero('${RecortadaPantalla.clave}_gana', mem.numero('${RecortadaPantalla.clave}_gana', 0) + 1);
    setState(() {
      _ocupada = false;
      _mira();
    });
  }

  void _deshaz() {
    toque('papel');
    final van = r.deshechas + 1;
    setState(() {
      r = Recortada.deJson(jsonDecode(_atras.removeLast()) as Map<String, dynamic>)..deshechas = van;
      _mira();
    });
    escena.pon(_ve());
  }

  bool get _puedeDeshacer => r.quedan > 0 && _atras.isNotEmpty;

  void _cambia(VoidCallback f, {bool limpia = false}) {
    toque('palanca');
    setState(() {
      f();
      if (limpia) _atras = [];
      // Los asaltos sin jefe empiezan sin más pantallas.
      if (r.paso == Paso.presenta && r.asalto > 0 && r.capitan == null) r.empieza();
      _mira();
    });
    escena
      ..nuevaRonda()
      ..pon(_ve());
  }

  String get _consejo {
    if (_ocupada) return '';
    if (_seguro != null) return 'Así te dan. Toca otra vez si vas en serio.';
    if (_mirado case final z?) {
      final x = r.quien(z)!;
      return '${x.f.nombre}: ${x.vida == 1 ? 'le queda una vida' : 'le quedan ${x.vida} vidas'} y ${x.reloj == 1 ? 'se mueve ya' : 'se mueve en ${x.reloj} turnos'}.';
    }
    if (_alma case final n?) return 'Muévete una vez como ${const ['peón', 'caballo', 'alfil', 'torre', 'dama', 'rey'][r.almas[n].index]}. Recargas del todo.';
    if (_van.values.every((x) => x) && _dueleRecargar) return r.chalecos > 0 ? 'Te van a dar. El chaleco lo para: elige bien dónde acabas.' : 'Estás sin salida. Puedes volver atrás.';
    if (_dueleRecargar) return '¡Ojo! Si te quedas ahí, te dan.';
    if (r.grietas.isNotEmpty) return 'Lo agrietado se hunde este turno. Una baja lo calma.';
    if (r.cartuchos == 0) return 'Sin cartuchos: anda, que así metes uno.';
    if (r.asalto == 0 && r.nivel == 0 && r.turnos < 5) return const ['Toca una casilla para andar, o lleva al rey con el dedo.', 'Su número son los turnos que faltan para que se mueva.', 'Toca a un rival con marco rojo para dispararle.', 'De cerca haces más daño. Acércate.', 'Tumba a su rey y ganas el asalto.'][r.turnos];
    return switch (r.capitan) { final x? => x.regla, null => 'Tumba a su rey.' };
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: r.paso == Paso.gana ? '¡Ganada!' : 'Asalto ${r.asalto + 1} de ${Recortada.asaltos}',
        lugar: r.asalto ~/ 3,
        ayuda: [
          if (r.mias.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.only(top: 12), child: Text('Lo que llevas', style: tx(20, color: cian))),
            for (final x in r.mias.toSet()) _linea(x.dibujo, '${x.nombre}${r.cuantas(x) > 1 ? ' ×${r.cuantas(x)}' : ''}: ${_minuscula(x.texto)}', oro),
            for (final x in Pareja.values.where(r.par)) _pareja(x),
          ],
          if (r.suyas.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.only(top: 18), child: Text('Lo que llevan ellos', style: tx(20, color: cian))),
            for (final x in r.suyas.toSet()) _linea(x.dibujo, '${x.nombre}${r.sus(x) > 1 ? ' ×${r.sus(x)}' : ''}: ${_minuscula(x.texto)}', _alerta),
            for (final x in Liga.values.where(r.liga)) _liga(x),
          ],
          if (r.mias.isNotEmpty || r.suyas.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 18), child: Text('Las reglas', style: tx(20, color: cian))),
          for (final (d, t) in _reglasRecortada) _linea(d, t, hueso),
        ],
        extra: Semantics(
          label: _chalecos == 1 ? 'Un chaleco' : '$_chalecos chalecos',
          excludeSemantics: true,
          child: Row(children: [const Dibujo('chaleco', 26), const SizedBox(width: 4), Text('$_chalecos', style: tx(20, color: _chalecos == 0 ? _alerta : hueso))]),
        ),
        child: switch (_ocupada ? Paso.juega : r.paso) {
          Paso.presenta => _presenta(),
          Paso.juega => _tablero(),
          Paso.trato => _tratos(),
          Paso.muerto || Paso.gana => _final(),
        },
      );

  Widget _pareja(Pareja x, {bool corta = false}) => _Pareja(x.nombre, corta ? '' : '${x.a.nombre} y ${x.b.nombre}', x.texto, x.a.dibujo, x.b.dibujo, cian);
  Widget _liga(Liga x) => _Pareja(x.nombre, '', x.texto, x.a.dibujo, x.b.dibujo, _alerta);

  static String _minuscula(String t) => t[0].toLowerCase() + t.substring(1);
  Widget _linea(String d, String t, Color c) => Padding(padding: const EdgeInsets.only(top: 14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Dibujo(d, 34), const SizedBox(width: 14), Expanded(child: Text(t, style: tx(17, color: c)))]));

  /// Antes de empezar, y antes de cada jefe: quién es y qué regla tuerce.
  Widget _presenta() {
    final x = r.capitan, primero = r.asalto == 0;
    return _Hoja(hijos: [
      Center(
        child: SizedBox(
          height: 150,
          child: Stack(alignment: Alignment.bottomCenter, children: [
            const Positioned.fill(child: CustomPaint(painter: Telon(0))),
            if (x == Capitan.mellizos) const Row(mainAxisSize: MainAxisSize.min, children: [Dibujo('rey', 100, bando: 1), Dibujo('rey', 100, bando: 1)]) else Dibujo('rey', 124, bando: x == null ? 0 : 1),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      _titular(x?.nombre ?? 'La recortada', x == null ? oro : _alerta),
      const SizedBox(height: 4),
      if (x != null) ...[
        Text('«${x.frase}»', textAlign: TextAlign.center, style: tx(19)),
        const SizedBox(height: 16),
        _Caja(borde: _alerta, child: Row(children: [const Dibujo('calavera', 34), const SizedBox(width: 12), Expanded(child: Text(x.regla, style: tx(18)))])),
      ] else ...[
        Text('Un rey solo, una escopeta y nueve asaltos.', textAlign: TextAlign.center, style: tx(19)),
        const SizedBox(height: 16),
        for (final (d, t) in const [('escopeta', 'De cerca destroza, de lejos roza.'), ('reloj', 'Ves cuándo se mueve cada uno.'), ('corona', 'Tumba a su rey y ganas.')])
          Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [Dibujo(d, 34), const SizedBox(width: 14), Expanded(child: Text(t, style: tx(18)))])),
      ],
    ], botones: [
      BotonNoche('Al asalto', () => _cambia(r.empieza), key: const ValueKey('al_asalto'), alto: 58, letra: 24),
      if (primero && _tope > 0)
        BotonNoche(r.nivel == 0 ? 'Dureza: normal' : 'Dureza: ellos salen con ${r.nivel} ${r.nivel == 1 ? 'carta' : 'cartas'}', () => _cambia(() => r = _nueva((r.nivel + 1) % (_tope + 1)), limpia: true), key: const ValueKey('dureza'), color: borde, alto: 48, letra: 17),
    ]);
  }

  Widget _tablero() {
    final bajo = MediaQuery.sizeOf(context).height < 620;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: TableroTactil(
            escena: escena,
            arena: _ve(),
            pintor: _RecortadaPintor(escena, r, quietos: !_ocupada, tiro: _mirado != null ? const {} : _blancos, efectos: _efectos, destinos: _mirado != null ? const {} : _van, alcance: _mirado != null ? r.golpea(r.quien(_mirado!)!) : _peligro, sel: _mirado ?? r.rey, grietas: _ocupada ? const {} : r.grietas.toSet(), urgente: true, lugar: r.asalto ~/ 3, avisos: {if (!_ocupada && _dueleRecargar) r.rey}, sudan: {if (!_ocupada) for (final x in r.piezas) if (x.reloj == 1) x.en}),
            alTocar: _toca,
            alCoger: (i) => !_ocupada && i == r.rey && _van.isNotEmpty,
            alSoltar: (_, z) => _suelta(z),
            voz: _voz,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(liveRegion: true, child: SizedBox(height: 44, child: Center(child: Text(_consejo, key: const ValueKey('consejo'), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: tx(16, color: _seguro != null || _dueleRecargar && _mirado == null && _alma == null ? _alerta : hueso))))),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            flex: 3,
            child: Semantics(
              label: '${r.cartuchos} de ${r.cargador} cartuchos',
              excludeSemantics: true,
              child: SizedBox(height: bajo ? 40 : 46, child: FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown, child: Row(children: [for (var i = 0; i < r.cargador; i++) Padding(padding: const EdgeInsets.only(right: 6), child: CustomPaint(size: Size(16, bajo ? 34 : 40), painter: _Cartucho(i < r.cartuchos)))]))),
            ),
          ),
          for (final (i, f) in r.almas.indexed) ...[
            Semantics(
              button: true,
              selected: _alma == i,
              label: 'Gastar alma: moverte como ${f.nombre.toLowerCase()}',
              child: GestureDetector(
                key: ValueKey('alma$i'),
                onTap: _ocupada
                    ? null
                    : () {
                        toque('alma');
                        setState(() {
                          _alma = _alma == i ? null : i;
                          _mirado = _seguro = null;
                          _apunta();
                        });
                      },
                child: Container(width: 48, height: 48, margin: const EdgeInsets.only(left: 6), decoration: tela(filo: _alma == i ? oro : cian), padding: const EdgeInsets.all(5), child: Dibujo(f.name, 34)),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(flex: 2, child: BotonNoche('Atrás ${r.quedan}', _ocupada || !_puedeDeshacer ? null : _deshaz, key: const ValueKey('deshacer'), color: borde, alto: 52, letra: 17)),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: BotonNoche(r.cartuchos < r.cargador ? 'Recargar quieto' : 'Esperar', _ocupada
                ? null
                : () {
                    if (_dueleRecargar && _seguro != -1) {
                      toque('peligro');
                      setState(() => _seguro = -1);
                    } else {
                      unawaited(_haz(recarga));
                    }
                  }, key: const ValueKey('recarga'), color: _dueleRecargar ? sangre : oro, alto: 52, letra: 18),
          ),
        ]),
      ]),
    );
  }

  String _voz(int i) {
    final x = r.quien(i), donde = 'fila ${r.alto - i ~/ r.ancho}, columna ${i % r.ancho + 1}';
    final que = i == r.rey ? 'Tú' : x != null ? '${x.f.nombre}, vida ${x.vida}, se mueve en ${x.reloj}' : r.huecos.contains(i) ? 'Hundida' : 'Vacía';
    return '$que, $donde${_peligro.contains(i) ? ', peligro' : ''}${_blancos.containsKey(i) ? ', puedes disparar' : _van.containsKey(i) ? ', puedes ir' : ''}';
  }

  Widget _tratos() {
    final luego = r.capitanDe(r.asalto + 1);
    return _Hoja(hijos: [
      _titular('Elige un trato'),
      Text('Tú coges una y ellos contestan.', textAlign: TextAlign.center, style: tx(17, color: cian)),
      if (luego != null) Padding(padding: const EdgeInsets.only(top: 10), child: _Caja(borde: _alerta, child: Row(children: [const Dibujo('rey', 40, bando: 1), const SizedBox(width: 12), Expanded(child: Text('Ahora viene ${luego.nombre}. ${luego.regla}', style: tx(16)))]))),
      for (final (i, (mia, suya)) in r.oferta.indexed)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Semantics(
            button: true,
            selected: _trato == i,
            child: GestureDetector(
              key: ValueKey('trato$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                toque('carta');
                setState(() => _trato = i);
              },
              child: _Caja(
                borde: _trato == i ? oro : borde,
                child: Column(children: [
                  Row(children: [Dibujo(mia.dibujo, 40), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(mia.nombre, style: tx(20, color: oro)), Text(mia.texto, style: tx(16))]))]),
                  if (r.parejaCon(mia) case final x?) _pareja(x, corta: true),
                  const SizedBox(height: 8),
                  Row(children: [SizedBox(width: 40, child: Center(child: Dibujo(suya.dibujo, 28, bando: 1))), const SizedBox(width: 12), Expanded(child: Text('Ellos: ${_minuscula(suya.texto)}', style: tx(16, color: _alerta)))]),
                  if (r.ligaCon(suya) case final x?) _liga(x),
                ]),
              ),
            ),
          ),
        ),
    ], botones: [
      BotonNoche('Trato hecho', _trato == null ? null : () => _cambia(() => r.elige(_trato!), limpia: true), key: const ValueKey('coge')),
      if (!r.barajado) BotonNoche('Quiero otros tres (una vez)', () => _cambia(r.baraja), key: const ValueKey('baraja'), color: borde, alto: 48, letra: 17),
    ]);
  }

  Widget _final() {
    final gana = r.paso == Paso.gana, van = mem.numero('${RecortadaPantalla.clave}_gana', 0);
    return _Hoja(hijos: [
      Center(child: Dibujo(gana ? 'rey' : 'lapida', 120)),
      const SizedBox(height: 12),
      _titular(gana ? '¡El trono es tuyo!' : 'Hasta aquí', gana ? oro : _alerta),
      Text(gana ? 'Nueve asaltos en ${r.turnos} turnos.' : 'Asalto ${r.asalto + 1} de ${Recortada.asaltos}. Lo más lejos: ${mem.numero('${RecortadaPantalla.clave}_mejor', 0)}.', textAlign: TextAlign.center, style: tx(19)),
      const SizedBox(height: 4),
      Text(r.bajas == 1 ? 'Una baja.' : '${r.bajas} bajas.', textAlign: TextAlign.center, style: tx(17, color: cian)),
      if (gana && van <= Recortada.topeNivel) Padding(padding: const EdgeInsets.only(top: 16), child: _Caja(borde: oro, child: Row(children: [const Dibujo('ascenso', 34), const SizedBox(width: 12), Expanded(child: Text('Nueva dureza: ellos salen con ${van == 1 ? 'una carta' : '$van cartas'} puestas. A ti no se te quita nada.', style: tx(17)))]))),
    ], botones: [
      if (!gana && _puedeDeshacer) BotonNoche('Volver atrás (${r.quedan == 1 ? 'queda 1' : 'quedan ${r.quedan}'})', _deshaz, key: const ValueKey('deshacer'), color: violeta),
      BotonNoche('Otra partida', () => _cambia(() => r = _nueva(gana ? null : r.nivel), limpia: true), key: const ValueKey('otra')),
    ]);
  }
}

/// Un cartucho de pie: entero o solo el hueco.
class _Cartucho extends CustomPainter {
  const _Cartucho(this.lleno);
  final bool lleno;
  @override
  void paint(Canvas c, Size z) {
    final p = z.width / 8, q = Paint()..isAntiAlias = false;
    void caja(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x * p, y * p, w * p, h * p), q..color = k);
    final h = z.height / p;
    caja(0, 0, 8, h, noche);
    caja(1, 1, 6, h - 2, lleno ? sangre : noche2);
    if (!lleno) return;
    caja(1, 1, 2, h - 6, const Color(0xFFFF6F8F));
    caja(1, h - 6, 6, 5, oro);
    caja(1, h - 6, 6, 1, const Color(0xFFFFEBCF));
  }

  @override
  bool shouldRepaint(_Cartucho o) => o.lleno != lleno;
}

/// El tablero de siempre con el reloj y la vida de cada uno.
class _RecortadaPintor extends TableroPintor {
  _RecortadaPintor(super.e, this.r, {required this.quietos, required this.tiro, required this.efectos, super.destinos, super.alcance, super.sel, super.lugar, super.avisos, super.grietas, super.urgente, super.sudan}) : piezas = [for (final x in r.piezas) x.copia()];
  final Recortada r;
  final List<rec.Pieza> piezas;

  /// Mientras se mueven no se enseñan los números: no les seguirían.
  final bool quietos;

  /// Lo que le haría un tiro a cada blanco. Con el dedo puesto en uno, se ve el tiro entero, con los de los lados.
  final Map<int, int> tiro;
  final Map<int, Map<int, int>> efectos;

  @override
  void paint(Canvas c, Size z) {
    super.paint(c, z);
    if (!quietos) return;
    final u = z.width / r.ancho, p = u / 16, q = Paint()..isAntiAlias = false;
    void caja(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), q..color = k);
    final escena = this.e, apunta = escena.llevada >= 0 ? escena.sobre : escena.pulsada, dano = tiro.containsKey(apunta) ? efectos[apunta] ?? tiro : tiro;
    for (final x in piezas) {
      final a = x.en % r.ancho * u, b = x.en ~/ r.ancho * u, ya = x.reloj == 1, quita = min(x.vida, dano[x.en] ?? 0);
      // El reloj, arriba a la izquierda.
      caja(a, b, 6.5 * p, 7 * p, ya ? sangre : noche);
      numero(c, '${x.reloj}', Offset(a + 3.25 * p, b + 3.5 * p), 6.6 * p, ya ? Colors.white : hueso);
      // La vida, en fila a los pies. Lo que le quitarías parpadea.
      final w = min(2.6, 13 / x.vida) * p, x0 = a + u / 2 - w * x.vida / 2;
      caja(x0 - .6 * p, b + 13 * p, w * x.vida + 1.2 * p, 3 * p, noche);
      for (var n = 0; n < x.vida; n++) {
        final cae = n >= x.vida - quita;
        caja(x0 + n * w + .3 * p, b + 13.6 * p, w - .6 * p, 1.8 * p, !cae ? sangre : escena.pulso % 4 < 2 ? oro : Colors.white);
      }
    }
  }
}
