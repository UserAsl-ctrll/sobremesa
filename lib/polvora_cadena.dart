part of 'polvora.dart';

// Cadena de almas: acertijos de una sola pieza. Las reglas están en `polvora_cadena_reglas.dart`.

enum ModoCadena { serie, dia, crono }

const _reglasCadena = <(String, String)>[
  ('caballo', 'Llevas una sola pieza, y solo se mueve comiendo.'),
  ('peon', 'Al comer te quedas con el alma: pasas a moverte como quien te has comido.'),
  ('rey', 'Acaba con todos. El rey tiene que ser el último.'),
  ('deshacer', 'Si te quedas sin nadie a quien comer, vuelve atrás. Siempre hay una solución, y solo una.'),
];

/// El número de este día, para los retos que son iguales para todo el mundo.
int diaDeHoy() {
  final d = DateTime.now();
  return DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;
}

class CadenaPantalla extends StatefulWidget {
  const CadenaPantalla({super.key, required this.memoria});
  final Memoria memoria;

  static int nivel(Memoria m) => m.numero('polvora_cadena', 1);
  static int record(Memoria m) => m.numero('polvora_cadena_crono', 0);
  static bool hecho(Memoria m) => m.numero('polvora_cadena_dia', 0) == diaDeHoy();

  /// Los días seguidos con el de hoy hecho. Vale hasta que acaba el día siguiente.
  static int seguidos(Memoria m) => m.numero('polvora_cadena_dia', 0) >= diaDeHoy() - 1 ? m.numero('polvora_cadena_seguidos', 0) : 0;
  static String resumen(Memoria m) => nivel(m) == 1 ? 'Una pieza, un camino y ningún paso en falso' : 'Vas por el nivel ${nivel(m)}';

  @override
  State<CadenaPantalla> createState() => _CadenaPantallaState();
}

class _CadenaPantallaState extends State<CadenaPantalla> {
  Memoria get m => widget.memoria;

  Future<void> _va(ModoCadena modo) async {
    toque('palanca');
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CadenaJuego(memoria: m, modo: modo)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final racha = CadenaPantalla.seguidos(m), hecho = CadenaPantalla.hecho(m), record = CadenaPantalla.record(m);
    return _Marco(
      titulo: 'Cadena de almas',
      ayuda: _ayudaCadena,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 10),
          FittedBox(fit: BoxFit.scaleDown, child: Row(children: [for (final (i, f) in const ['caballo', 'alfil', 'torre', 'rey'].indexed) ...[if (i > 0) const Dibujo('adelante', 20), Dibujo(f, 60, bando: i == 0 ? 0 : 1)]])),
          const SizedBox(height: 12),
          Text('Come a todos sin parar. Cada vez te mueves como el último que has comido.', textAlign: TextAlign.center, style: tx(18)),
          const SizedBox(height: 18),
          BotonNoche('Nivel ${CadenaPantalla.nivel(m)}', () => _va(ModoCadena.serie), key: const ValueKey('serie'), alto: 58, letra: 24),
          const SizedBox(height: 22),
          _Modo('crono', 'Contrarreloj', record == 0 ? '¿Cuántos en minuto y medio?' : 'Tu récord: $record en minuto y medio', const [('reloj', 0)], () => _va(ModoCadena.crono)),
          const SizedBox(height: 12),
          _Modo('dia', 'El de hoy', hecho ? 'Hecho.${racha > 1 ? ' Llevas $racha días seguidos' : ' Mañana hay otro'}' : racha > 0 ? 'Llevas $racha ${racha == 1 ? 'día' : 'días'}. No cortes la racha' : 'El mismo para todo el mundo', [(hecho ? 'corazon' : 'llave', 0)], () => _va(ModoCadena.dia)),
        ]),
      ),
    );
  }
}

List<Widget> get _ayudaCadena => [for (final (d, t) in _reglasCadena) Padding(padding: const EdgeInsets.only(top: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Dibujo(d, 34), const SizedBox(width: 14), Expanded(child: Text(t, style: tx(17)))]))];

class CadenaJuego extends StatefulWidget {
  const CadenaJuego({super.key, required this.memoria, required this.modo, this.segundos = 90});
  final Memoria memoria;
  final ModoCadena modo;
  final int segundos;
  @override
  State<CadenaJuego> createState() => _CadenaJuegoState();
}

class _CadenaJuegoState extends State<CadenaJuego> with SingleTickerProviderStateMixin {
  Memoria get mem => widget.memoria;
  bool get _crono => widget.modo == ModoCadena.crono;
  final _z = Random();
  late int nivel = _crono ? 2 : CadenaPantalla.nivel(mem);
  late Cadena x = _otro();
  final _antes = <Cadena>[];
  late final escena = Escena(this)
    ..velocidad = _crono || mem.numero('polvora_rapido', 0) == 1 ? 2 : 1
    ..pon(_ve());
  bool _ocupada = false, _ayudado = false;

  /// La casilla que se enseña al pedir una pista.
  int? _pista;

  /// Contrarreloj: lo que queda y cuántos van. El reloj se para si la app se va a segundo plano.
  late int _quedan = widget.segundos * 10;
  int _hechos = 0;
  Timer? _reloj;
  AppLifecycleListener? _vida;
  bool get _fin => _crono && _quedan <= 0;

  Cadena _otro() => switch (widget.modo) { ModoCadena.serie => Cadena.nivel(nivel), ModoCadena.dia => Cadena.dia(diaDeHoy()), ModoCadena.crono => Cadena.de(_z.nextInt(1 << 28), nivel) };

  @override
  void initState() {
    super.initState();
    if (!_crono) return;
    _corre();
    _vida = AppLifecycleListener(onHide: () => _reloj?.cancel(), onShow: _corre);
  }

  void _corre() {
    _reloj?.cancel();
    _reloj = Timer.periodic(const Duration(milliseconds: 100), (_) {
      setState(() => _quedan--);
      if (_quedan > 0 && _quedan <= 50 && _quedan % 10 == 0) toque('latido');
      if (_quedan <= 0) _acaba();
    });
  }

  void _acaba() {
    _reloj?.cancel();
    golpe('campana');
    if (_hechos > CadenaPantalla.record(mem)) mem.ponNumero('polvora_cadena_crono', _hechos);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    escena.vive(!PolvoraJuego.quieto && !MediaQuery.disableAnimationsOf(context));
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _vida?.dispose();
    escena.dispose();
    super.dispose();
  }

  Arena _ve() {
    final a = Arena.dibujada(List.filled(x.lado, '.' * x.lado), partes: 0);
    for (final c in x.muros) {
      a.tab[c] = barrera;
    }
    for (final MapEntry(:key, :value) in x.quedan.entries) {
      a.tab[key] = codigo(1, value);
    }
    a.tab[x.yo] = codigo(0, x.f);
    return a;
  }

  Future<void> _come(int c) async {
    if (_ocupada || _fin || !x.destinos.contains(c)) return;
    final de = x.yo, yo = codigo(0, x.f), suya = codigo(1, x.quedan[c]!);
    _antes.add(x.copia());
    setState(() {
      x.come(c);
      _ocupada = true;
      _pista = null;
    });
    await escena.representa([(Suceso.dispara, de, c, yo), (Suceso.muere, c, c, suya), (Suceso.mueve, de, c, yo), if (!x.hecha) (Suceso.alma, c, c, codigo(0, x.f))], _ve(), 0);
    if (!mounted) return;
    if (x.hecha) return _completa();
    if (x.atascada) toque('mala');
    setState(() => _ocupada = false);
    if (_crono && x.atascada && !_fin) {
      await escena.espera(420);
      if (mounted) _repite();
    }
  }

  void _completa() {
    Sonido.toca(_crono ? 'premio8' : 'gana8');
    escena.letrero((x.lado - 1) / 2, (x.lado - 1) / 2, '¡CADENA!', oro);
    switch (widget.modo) {
      case ModoCadena.serie:
        mem.ponNumero('polvora_cadena', nivel + 1);
      case ModoCadena.dia:
        final hoy = diaDeHoy(), ayer = mem.numero('polvora_cadena_dia', 0);
        if (ayer != hoy) {
          mem
            ..ponNumero('polvora_cadena_seguidos', ayer == hoy - 1 ? mem.numero('polvora_cadena_seguidos', 0) + 1 : 1)
            ..ponNumero('polvora_cadena_dia', hoy);
        }
      case ModoCadena.crono when !_fin:
        _hechos++;
        nivel++;
        return _pon();
      case ModoCadena.crono:
    }
    setState(() => _ocupada = false);
  }

  void _pon() {
    setState(() {
      x = _otro();
      _antes.clear();
      _ocupada = _ayudado = false;
      _pista = null;
    });
    escena
      ..nuevaRonda()
      ..pon(_ve());
  }

  void _repite() => _vuelve(0);
  void _vuelve(int n) {
    if (_antes.isEmpty || _ocupada) return;
    toque('rodillo');
    setState(() {
      x = _antes[n];
      _antes.length = n;
      _pista = null;
    });
    escena.pon(_ve());
  }

  /// Enseña el siguiente paso. Si ya no se puede acabar desde aquí, vuelve hasta donde sí.
  void _ayuda() {
    if (_ocupada || x.hecha) return;
    var n = _antes.length;
    while (x.solucion == null && n > 0) {
      _vuelve(--n);
    }
    toque('carta');
    setState(() {
      _ayudado = true;
      _pista = x.solucion!.first;
    });
  }

  String get _texto {
    if (x.hecha) return _ayudado ? '¡Cadena completa!' : '¡Cadena completa, y sin pistas!';
    if (_ocupada) return '';
    if (x.atascada) return 'No llegas a nadie. Vuelve atrás.';
    if (_pista != null) return 'Prueba por ahí.';
    if (_antes.isEmpty && nivel < 4 && !_crono) return const ['Come a quien tengas a tiro.', 'Te mueves como el último que has comido.', 'El rey, siempre el último.'][nivel - 1];
    return 'Ahora te mueves como ${const ['un peón: come en diagonal', 'un caballo', 'un alfil', 'una torre', 'una dama', 'un rey'][x.f.index]}.';
  }

  @override
  Widget build(BuildContext context) {
    final titulo = switch (widget.modo) { ModoCadena.serie => 'Nivel $nivel', ModoCadena.dia => 'El de hoy', ModoCadena.crono => 'Contrarreloj' };
    if (_fin && !_ocupada) {
      final record = CadenaPantalla.record(mem);
      return _Marco(
        titulo: titulo,
        ayuda: _ayudaCadena,
        child: _Hoja(hijos: [
          const Center(child: Dibujo('reloj', 96)),
          const SizedBox(height: 14),
          _titular('$_hechos ${_hechos == 1 ? 'cadena' : 'cadenas'}'),
          Text(_hechos > 0 && _hechos == record ? '¡Es tu récord!' : 'Tu récord: $record.', textAlign: TextAlign.center, style: tx(19)),
        ], botones: [
          BotonNoche('Otra vez', () {
            _quedan = widget.segundos * 10;
            _hechos = 0;
            nivel = 2;
            _pon();
            _corre();
          }, key: const ValueKey('otra')),
          BotonNoche('Salir', () => Navigator.maybePop(context), key: const ValueKey('salir'), color: borde),
        ]),
      );
    }
    final va = _ocupada || x.hecha ? const <int>[] : x.destinos;
    return _Marco(
      titulo: titulo,
      ayuda: _ayudaCadena,
      extra: _crono
          ? Semantics(label: '$_hechos hechas, quedan ${(_quedan / 10).ceil()} segundos', excludeSemantics: true, child: Row(children: [Text('$_hechos', style: tx(22, color: oro)), const SizedBox(width: 14), const Dibujo('reloj', 22), const SizedBox(width: 6), SizedBox(width: 34, child: Text('${max(0, (_quedan / 10).ceil())}', style: tx(22, color: _quedan <= 100 ? _alerta : hueso)))]))
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: TableroTactil(
              escena: escena,
              arena: _ve(),
              galeria: (_) => Galeria(lugar: 0, escena: escena, quieta: PolvoraJuego.quieto),
              pintor: TableroPintor(escena, sel: x.hecha ? null : x.yo, destinos: {for (final c in va) c: false}, ultima: _pista == null ? null : (x.yo, _pista!)),
              alTocar: (c) => unawaited(_come(c)),
              alCoger: (c) => c == x.yo && va.isNotEmpty,
              alSoltar: (_, c) {
                final si = va.contains(c);
                escena.deja(va: si);
                if (si) unawaited(_come(c));
              },
              voz: (c) => '${c == x.yo ? 'Tú, ${x.f.nombre.toLowerCase()}' : x.quedan[c]?.nombre ?? (x.muros.contains(c) ? 'Barrera' : 'Vacía')}, fila ${x.lado - c ~/ x.lado}, columna ${c % x.lado + 1}${va.contains(c) ? ', a tiro' : ''}',
            ),
          ),
          const SizedBox(height: 8),
          // Lo que queda en la cadena.
          SizedBox(height: 30, child: FittedBox(fit: BoxFit.scaleDown, child: Row(children: [for (final f in x.quedan.values.toList()..sort((a, b) => a.index - b.index)) Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Dibujo(f.name, 28, bando: 1))]))),
          Semantics(liveRegion: true, child: SizedBox(height: 48, child: Center(child: Text(_texto, textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: tx(17, color: x.hecha ? oro : x.atascada ? _alerta : hueso))))),
          if (x.hecha && !_crono)
            BotonNoche(widget.modo == ModoCadena.serie ? 'Nivel ${nivel + 1}' : 'Listo', () {
              if (widget.modo == ModoCadena.dia) return Navigator.pop(context);
              nivel++;
              toque('palanca');
              _pon();
            }, key: const ValueKey('siguiente'), alto: 54)
          else
            Row(children: [
              Expanded(child: BotonNoche('Atrás', _antes.isEmpty || _ocupada ? null : () => _vuelve(_antes.length - 1), key: const ValueKey('atras'), color: x.atascada ? oro : borde, alto: 54, letra: 18)),
              const SizedBox(width: 8),
              Expanded(child: BotonNoche('De cero', _antes.isEmpty || _ocupada ? null : _repite, key: const ValueKey('de_cero'), color: borde, alto: 54, letra: 18)),
              if (!_crono) ...[const SizedBox(width: 8), Expanded(child: BotonNoche('Pista', _ocupada ? null : _ayuda, key: const ValueKey('pista'), color: borde, alto: 54, letra: 18))],
            ]),
        ]),
      ),
    );
  }
}
