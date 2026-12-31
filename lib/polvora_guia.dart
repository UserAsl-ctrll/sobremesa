/// Todo lo que explica el juego: la escuela, la hoja de «Cómo se juega» y el consejo en plena partida.
///
/// Está escrito para quien no ha visto un ajedrez en su vida. Una lección nueva es una línea en `_lecciones`; una regla, un `_Tema` en `_temas`.
part of 'polvora.dart';

// ---------------------------------------------------------------- Escuela

class _Leccion {
  const _Leccion(this.t, this.filas, {this.fin = '', this.mecha = 10, this.carga = 0, this.bajas = 1, this.pasos = 1, this.ojo = false, this.restos = const [], this.almas = const {}, this.chalecos = const {}, this.armas = const {}, this.cosas = const {}, this.meta});
  final String t, fin;
  final List<String> filas;

  /// Cuántas jugadas seguidas hacen falta.
  final int mecha, carga, bajas, pasos;

  /// Se marca a quien está en peligro.
  final bool ojo;
  final List<Resto> restos;
  final Map<int, Ficha> almas;
  final Set<int> chalecos;
  final Map<int, Arma> armas;
  final Map<int, Cosa> cosas;

  /// Cuándo está superada, si no basta con las bajas.
  final bool Function(Arena)? meta;
  Arena get arena {
    final a = Arena.dibujada(filas, mecha: mecha, carga: carga, m0: restos, azar: Random().nextInt(1 << 30), cosas: [for (final MapEntry(:key, :value) in cosas.entries) cosaEn(key, value)]);
    almas.forEach((i, f) => a.tab[i] = conAlma(a.tab[i], f));
    armas.forEach((i, x) => a.tab[i] = conArma(a.tab[i], x));
    for (final i in chalecos) {
      a.tab[i] = codigo(bandoDe(a.tab[i]), fichaDe(a.tab[i]), chaleco: true);
    }
    return a;
  }

  bool bien(Arena a) => meta?.call(a) ?? a.bajas[0] >= bajas;

  /// Una jugada que la resuelve, para señalarla. Se busca probando, así que ninguna lección tiene que decirla.
  Jugada? pista(Arena a, [int quedan = 0]) {
    final x = a.copia()..ciega = true;
    for (final m in x.jugadas) {
      final n = x.juega(m);
      if (bien(n) || quedan > 0 && n.ganador == null && pista(n..turno = 0, quedan - 1) != null) return m;
    }
    return null;
  }
}

/// Si al rival no le queda nadie a tiro.
bool _aSalvo(Arena a) => a.ganador == 0 || !a.jugadas.any((m) => m.$2 >= 0 && m.$2 < a.tab.length && esPieza(a.tab[m.$2]) && bandoDe(a.tab[m.$2]) == 0);

final _lecciones = [
  const _Leccion('Las piezas claras son tuyas. Esta es la torre y va en línea recta. Tócala, y después toca a la pieza oscura.', ['..p..', '.....', '.....', '..T..', '.....'], fin: '¡Eso es comer! La apuñalas y te quedas en su sitio.'),
  const _Leccion('El alfil va en diagonal, todo lo lejos que quieras. Cómete al peón.', ['....p', '.....', '.....', '.A...', '.....'], fin: 'Siempre en diagonal. Nunca recto.'),
  const _Leccion('La dama va recto y en diagonal: es tu mejor pieza. Cómete a quien puedas.', ['.....', 'p....', '..p..', '.....', 'D....'], fin: 'Cuídala: es la que más vale. En los tableros pequeños solo llega a tres casillas.'),
  const _Leccion('El caballo va en L: dos casillas y una de lado. Es el único que salta por encima de los demás.', ['.p...', '.PP..', '..C..', '.....', '.....'], fin: 'Le da igual quién haya en medio.'),
  const _Leccion('El peón anda de frente, paso a paso, pero solo come en diagonal.', ['.....', '..tc.', '..P..', '.....', '.....'], fin: 'Por eso no podía con la torre. Si llega al fondo, se hace dama.'),
  const _Leccion('El rey va de casilla en casilla, hacia donde quiera.', ['.....', '...p.', '..R..', '.....', '.....'], fin: 'En el tablero grande, si cae tu rey has perdido.'),
  const _Leccion('Tu dama lleva una !: se la pueden comer. Llévala a un cuadro sin !, o cómete a quien la amenaza.', ['r..t.', '.....', '.....', '...D.', '.....'], ojo: true, meta: _aSalvo, fin: 'Antes de mover, busca siempre las !.'),
  const _Leccion('Así se gana: cómete a su rey. Lleva chaleco, así que tienes que darle dos veces.', ['..r..', '.....', '.....', '..T..', '.....'], chalecos: {2}, pasos: 2, fin: '¡Has ganado! El tuyo también lleva chaleco. Ya sabes jugar.'),
  // Lo básico acaba aquí.
  const _Leccion('Son muchos. Busca algo que explote.', ['.....', '.ppp.', '.p*..', '.....', '..T..'], bajas: 4, fin: 'El barril alcanza a las ocho casillas de alrededor.'),
  _Leccion('Si no hay bajas, el suelo agrietado se cae. ¡Saca al rey de ahí!', const ['R....', '.....', '.....', '....p', '.....'], mecha: 1, meta: (a) => a.cuantas(0) == 1, fin: 'Siempre lo verás venir.'),
  _Leccion('Lo que hay en el suelo es de quien se pare encima. Cómete la manzana con el peón.', const ['..t..', '.....', '.....', '..P..', '.....'], cosas: const {12: Cosa.manzana}, meta: (a) => a.tab.any(esForzudo), fin: 'Forzudo: aguanta un golpe y, al moverse, empuja a los rivales de al lado.'),
  _Leccion('La ficha tira de la máquina. Cógela con el caballo, a ver qué te toca.', const ['.p.p.', '.....', '.....', '.....', '.C...'], cosas: const {12: Cosa.ficha}, meta: (a) => a.cosas.isEmpty, fin: 'Dos iguales, premio. Tres iguales, a lo grande.'),
  const _Leccion('Tu torre se ha ganado una escopeta: ataca sin moverse y alcanza también a los lados.', ['.....', '.ppp.', '..T..', '.....', '.....'], armas: {12: Arma.escopeta}, bajas: 3, fin: 'Las armas se gastan al usarlas. Después, otra vez a cuchillo.'),
  _Leccion('Tu peón lleva una cesta. Lánzasela a la dama.', const ['..d..', '.....', '..P..', '.....', '.....'], armas: const {12: Arma.cesta}, meta: (a) => a.tab.any(atrapada), fin: 'Quien está debajo pierde un turno, y tú repites.'),
  _Leccion('Quien mata se queda con el alma de su víctima. Hazte con la del caballo.', const ['p....', '.....', '.....', '.....', 'T...c'], meta: (a) => a.tab.any((c) => c != 0 && almaDe(c) == Ficha.caballo), fin: 'Ahora se mueve como torre y como caballo.'),
  const _Leccion('Tienes el poder cargado. Toca la bala de abajo y suelta el cañonazo de la torre.', ['p....', 'p....', 'p....', '.....', 'T....'], carga: Arena.cargaLlena, bajas: 3, fin: 'Cada pieza tiene el suyo.'),
  const _Leccion('Llevan chaleco, pero tu torre tiene alma de alfil: su cañonazo los atraviesa.', ['p....', 'p....', 'p....', '.....', 'T....'], carga: Arena.cargaLlena, bajas: 3, almas: {20: Ficha.alfil}, chalecos: {0, 5, 10}, fin: 'Cada alma mejora el poder de una forma. Y se gasta.'),
  _Leccion('Las bajas dejan materiales. Con dos huesos y una pólvora sale un caballo: toca los cuatro huecos.', const ['....p', '.....', '.....', '.....', 'P....'], restos: const [Resto.hueso, Resto.polvora, Resto.hueso], meta: (a) => a.cuantas(0) == 2, fin: 'Hay diez recetas. Ya lo sabes todo.'),
];

/// Las primeras bastan para jugar. El resto son trucos, para cuando apetezca. Quien ya sabe ajedrez empieza en `_distinto`.
const _basicas = 8, _distinto = 6;

/// Tableros de una jugada para aprender haciendo. Devuelve verdadero si se sale con ganas de jugar, y no con la flecha.
class Escuela extends StatefulWidget {
  const Escuela({super.key, this.desde = 0});

  /// Por qué lección se empieza.
  final int desde;
  @override
  State<Escuela> createState() => _EscuelaState();
}

class _EscuelaState extends State<Escuela> with TickerProviderStateMixin {
  late final Escena escena = Escena(this);
  late int n = widget.desde;
  int _fallos = 0, _van = 0;
  late Arena a;
  int? sel;
  Receta? _forja;
  bool _poder = false, _hecho = false, _ocupada = false;
  Set<int> _destinos = {};
  _Leccion get l => _lecciones[n];

  @override
  void initState() {
    super.initState();
    _pon();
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

  void _pon() {
    a = l.arena;
    _van = 0;
    _forja = null;
    sel = null;
    _destinos = {};
    _poder = _hecho = _ocupada = false;
    escena.pon(a);
  }

  Future<void> _elige(int i) async {
    final c = a.tab[i], mia = esPieza(c) && bandoDe(c) == 0;
    setState(() {
      _forja = null;
      sel = mia ? i : null;
      _destinos = mia ? {for (final m in a.jugadas) if (m.$1 == (_poder ? poder + i : i)) m.$2} : {};
    });
  }

  Future<void> _toca(int i) async {
    if (_ocupada || _hecho) return;
    if ((sel == null && _forja == null) || !_destinos.contains(i)) {
      toque('paso');
      return _elige(i);
    }
    final m = (_forja != null ? forja + _forja!.index : (_poder ? poder + sel! : sel!), i), ev = <Evento>[];
    setState(() {
      a = a.juega(m, ev);
      sel = null;
      _destinos = {};
      _poder = false;
      _forja = null;
      _ocupada = true;
    });
    await escena.representa(ev, a, 0);
    if (!mounted) return;
    if (l.bien(a)) {
      Sonido.toca('moneda8');
      setState(() => _hecho = true);
    } else if (++_van < l.pasos && l.pista(a..turno = 0, l.pasos - _van - 1) != null) {
      setState(() => _ocupada = false);
    } else {
      await escena.espera(500);
      if (!mounted) return;
      setState(() {
        _fallos++;
        _pon();
      });
    }
  }

  /// Por dónde se resuelve: se señala en la primera lección y en cuanto se falla una.
  List<(Jugada, Color, String)> get _flecha {
    if (_hecho || _ocupada || sel != null || n > 0 && _fallos == 0) return const [];
    final m = l.pista(a, l.pasos - _van - 1);
    return m == null || m.$1 < 0 || m.$1 >= forja ? const [] : [((m.$1 % poder, m.$2), oro, '')];
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: n < _basicas ? 'Lo básico · ${n + 1} de $_basicas' : 'Trucos · ${n + 1 - _basicas} de ${_lecciones.length - _basicas}',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Semantics(liveRegion: true, child: Text(_hecho ? l.fin : (_fallos > 0 ? 'Casi. ${l.t}' : l.t), textAlign: TextAlign.center, style: tx(20, color: _hecho ? oro : hueso))),
            const SizedBox(height: 10),
            Expanded(
              child: TableroTactil(
                escena: escena,
                arena: a,
                galeria: (_) => Galeria(lugar: 0, escena: escena, quieta: PolvoraJuego.quieto),
                pintor: TableroPintor(escena, roba: sel != null && !_poder, sel: sel, destinos: {for (final i in _destinos) i: l.ojo && !_aSalvo((a.copia()..ciega = true).juega((sel ?? 0, i)))}, avisos: l.ojo && !_hecho && !_ocupada ? a.amenazadas(0) : const {}, flechas: _flecha, grietas: l.mecha == 1 && a.caidas == 0 ? a.agrietadas.toSet() : const {}, urgente: true, zona: _poder && sel == null ? {for (final m in a.jugadas) if (esPoder(m)) m.$1 - poder} : const {}),
                alTocar: _toca,
                alCoger: (i) {
                  final c = a.tab[i];
                  if (_ocupada || _hecho || _forja != null || !esPieza(c) || bandoDe(c) != 0) return false;
                  if (sel != i) unawaited(_elige(i));
                  return true;
                },
                alSoltar: (i, j) {
                  final va = j >= 0 && _destinos.contains(j);
                  escena.deja(va: va);
                  if (va) unawaited(_toca(j));
                },
                voz: (i) => a.tab[i] == 0 ? 'Vacía' : (!esPieza(a.tab[i]) ? _bulto(a.tab[i]) : '${fichaDe(a.tab[i]).nombre}${bandoDe(a.tab[i]) == 0 ? ' tuya' : ' rival'}'),
              ),
            ),
            if (l.restos.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: _Yunque(
                  key: const ValueKey('forja0'),
                  l: a.materiales[0],
                  lista: a.recetas(0).isNotEmpty,
                  puesta: _forja != null,
                  viva: true,
                  alTocar: () async {
                    if (_hecho || _ocupada) return;
                    toque('palanca');
                    final x = await _abreForja(context, a, 0, 'Tú', true);
                    final f = x?.receta;
                    if (f == null || !mounted) return;
                    setState(() {
                      sel = null;
                      _forja = f;
                      _destinos = {for (final m in a.jugadas) if (m.$1 == forja + f.index) m.$2};
                    });
                  },
                ),
              ),
            if (l.carga > 0)
              Align(
                alignment: Alignment.centerRight,
                child: _Carga(
                  key: const ValueKey('poder0'),
                  n: a.cargas[0],
                  puesta: _poder,
                  viva: true,
                  alTocar: () {
                    if (_hecho || _ocupada || !a.lista(0)) return;
                    toque('palanca');
                    setState(() {
                      _poder = !_poder;
                      sel = null;
                      _destinos = {};
                    });
                  },
                ),
              ),
            const SizedBox(height: 10),
            if (_hecho && n == _basicas - 1) ...[BotonNoche('¡A jugar!', () {
              toque('palanca');
              Navigator.pop(context, true);
            }, key: const ValueKey('a_jugar')), const SizedBox(height: 8)],
            _hecho
                ? BotonNoche(n == _lecciones.length - 1 ? '¡A jugar!' : (n == _basicas - 1 ? 'Ver los trucos' : 'Siguiente'), color: n == _basicas - 1 ? violeta : oro, () {
                    toque('palanca');
                    if (n == _lecciones.length - 1) {
                      Navigator.pop(context, true);
                      return;
                    }
                    setState(() {
                      n++;
                      _fallos = 0;
                      _pon();
                    });
                  }, key: const ValueKey('leccion'))
                : BotonNoche('Dejar la escuela', () => Navigator.pop(context, true), key: const ValueKey('saltar'), color: borde),
          ]),
        ),
      );
}

/// La primera vez: de dónde parte cada cual. Devuelve por qué lección empezar, -1 para jugar ya, o nada si se arrepiente.
Future<int?> _primeraVez(BuildContext context) => showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('¿Sabes jugar al ajedrez?', style: tx(26, color: oro)),
            const SizedBox(height: 6),
            Text('Si no, te enseño ahora mismo. Son ocho jugadas, sin prisa y sin perder.', style: tx(18)),
            const SizedBox(height: 18),
            BotonNoche('No, enséñame', () => Navigator.pop(x, 0), key: const ValueKey('de_nuevas')),
            const SizedBox(height: 10),
            BotonNoche('Sí. ¿Qué cambia aquí?', () => Navigator.pop(x, _distinto), key: const ValueKey('ya_sabe'), color: violeta),
            const SizedBox(height: 10),
            BotonNoche('Jugar sin más', () => Navigator.pop(x, -1), key: const ValueKey('sin_mas'), color: borde),
          ]),
        ),
      ),
    );

// ---------------------------------------------------------------- Cómo se juega

/// Una regla: cuándo está en juego, su dibujo, su nombre, lo que dice y, si se puede ver, una jugada de muestra.
class _Tema {
  const _Tema(this.dibujo, this.nombre, this.textos, {this.de, this.grande, this.muestra});
  final String dibujo, nombre;
  final List<String> textos;
  final Parte? de;

  /// Solo en el tablero de 8 × 8, o solo en los pequeños.
  final bool? grande;

  /// La jugada y las que vienen detrás.
  final (Proeza?, List<Jugada>) Function()? muestra;
  bool vale(int partes) => (de == null || hayParte(partes, de!)) && (grande == null || grande == hayParte(partes, Parte.rey));
}

(Proeza?, List<Jugada>) _dosGolpes() {
  final a = Arena.dibujada(const ['.r..', '....', '....', '.T.P'], partes: 0);
  a.tab[1] = codigo(1, Ficha.rey, chaleco: true);
  return (Proeza(a, const (13, 1), 0, ''), const [pasar, (13, 1)]);
}

(Proeza?, List<Jugada>) _corta() {
  final a = Arena.dibujada(const ['.t..', '....', '....', '.D.P'], partes: Parte.junta(const [Parte.muros]));
  a.muros[0] = 1;
  return (Proeza(a, const (muro, 5), 0, ''), const [(1, 5)]);
}

final _temas = <_Tema>[
  const _Tema('rey', 'Los reyes', ['Cada rey lleva chaleco. El primer golpe se lo quita y el segundo lo tumba: ahí acaba la partida.', 'No hay jaque mate ni enroque. Si tu rey corre peligro, lo verás escrito debajo del tablero.', 'Si consigues otro rey, tienes una vida más.'], grande: true, muestra: _dosGolpes),
  const _Tema('lapida', 'Cómo se gana', ['Gana quien deja al otro sin piezas. Aquí el rey es una pieza más.', 'Quien se queda con una sola pieza contra tres o más pierde en ese momento.'], grande: false),
  const _Tema('barrera', 'Barreras', ['Tienes ${Arena.cuantosMuros}. Están en el botón «Arsenal».', 'Nadie pasa por donde pones una. Se rompe de un golpe. Ponerla gasta tu turno.'], de: Parte.muros, muestra: _corta),
  _Tema('manzana', 'Cosas en el suelo', const ['Son de quien se pare encima. Una marca te dice antes dónde va a caer y qué.', 'La manzana te pone forzudo: aguantas un golpe y, al moverte, empujas a los rivales de al lado.'], de: Parte.cosas, muestra: () => (_muestra(Parte.cosas), const [])),
  _Tema('pistola', 'Armas', ['Con un arma atacas sin moverte. Después se gasta y vuelves al cuchillo.', 'Cada ${Arena.cadaPistola} bajas, quien remata gana una pistola. Las demás caen al suelo, y se ve antes cuáles.', 'Toca a quien lleva un arma y leerás lo que hace.'], de: Parte.armas, muestra: () => (_muestra(Parte.armas), const [])),
  _Tema('barril', 'Barriles', ['Explotan si les das, y alcanzan a todo lo de alrededor. También a los tuyos.', 'Si lo tienes pegado, le das una patada: rueda hasta que choca y explota allí.', 'Dejan llamas ${Arena.llamas} jugadas. Antes de hacerlo ves a quién alcanza, y el segundo toque lo confirma.'], de: Parte.barriles, muestra: () => (_muestra(Parte.barriles), const [])),
  _Tema('relicario', 'Almas', const ['Si matas, te quedas con el alma de tu víctima y te mueves también como ella.', 'A la segunda baja te pones forzudo. A la tercera eres leyenda: tu cuchillo alcanza también a quien esté detrás.'], de: Parte.almas, muestra: () => (_muestra(Parte.almas), const [])),
  _Tema('bala', 'Poderes', const ['Cada baja carga la bala un punto; perder una pieza, dos. Llena, tócala y elige quién suelta su poder.', 'Peón, dinamita. Caballo, estampida. Alfil, rayo. Torre, cañonazo. Dama, a quemarropa. Rey, llama a la banda.', 'Si esa pieza lleva un alma, el poder sale mejor y el alma se gasta.', 'El móvil marca un turno antes quién lo va a soltar y contra quién: cómetela o apártate.', 'Entre dos personas, el poder se marca, gasta el turno y sale cuando el otro ya ha jugado.'], de: Parte.poderes, muestra: () => (_muestra(Parte.poderes), const [])),
  _Tema('yunque', 'Forja', const ['Las bajas dejan materiales. Con tres fabricas una pieza: toca los cuatro huecos de abajo.', 'Matar en turnos seguidos da más: con dos, una pólvora; con tres, la bala llena.'], de: Parte.forja, muestra: () => (_muestra(Parte.forja), const [])),
  _Tema('trucada', 'La máquina', const ['Quien coge una ficha tira de la palanca. Dos iguales dan premio y tres, uno enorme.', 'La calavera es mala, y le sale menos a quien va perdiendo.', 'Contra el móvil solo sale si eliges la batalla «Feria».'], de: Parte.maquina, muestra: () => (_muestra(Parte.maquina), const [])),
  _Tema('pozo', 'El suelo se cae', ['Al rato dan las doce y el suelo empieza a caer. Las casillas agrietadas son las próximas: saca de ahí a los tuyos.', 'En los tableros pequeños también cae si pasan ${Arena.mechaLarga} turnos sin bajas.'], de: Parte.suelo, muestra: () => (_muestra(Parte.suelo), const [])),
  const _Tema('guerra_tanque', 'Cartas de guerra', ['Son seis y están en el «Arsenal». Al empezar eliges una gratis.', 'Bombas, dron y tanque se marcan en rojo y caen tras el turno del otro: hay tiempo de apartarse.', 'Las demás se pagan con monedas: una por cada baja y dos por cada pieza que pierdes.', 'Cada ${Arsenal.cadaPuja} jugadas sale una carta a puja: se la lleva quien más ponga, y solo paga quien gana.', 'Usarlas gasta el turno, menos el muro. Ninguna puede con un rey.'], de: Parte.arsenal),
  const _Tema('ordago', 'Órdago', ['Si te ves ganando, cántalo: la partida vale el doble. Se puede una vez, desde la jugada ${Envite.desde}.', 'El otro acepta, o se retira y pierde solo una. Si te retiras tú contra el móvil, conservas la racha y tus cartas.'], de: Parte.ordago),
  const _Tema('cartas', 'Ganar varias seguidas', ['Cada victoria seguida contra el móvil te ofrece tres tratos: una carta para ti y otra para él.', 'Dos cartas que hacen pareja tienen un efecto extra. Si pierdes, se van todas.', 'Tras tres partidas eliges también tu ejército. Toca el nombre del rival para ver el suyo.'], de: Parte.arsenal, grande: true),
  const _Tema('redondo', 'La ley de la ronda', ['Antes de cada ronda, la máquina cambia una regla. Vale igual para los dos: toca su dibujo, arriba, para leerla.', 'Entre rondas compras cartuchos y consigues piezas. Las del banquillo entran en tus dos primeras filas y gastan turno.'], de: Parte.leyes, grande: false),
  const _Tema('barril', 'Las batallas', ['Contra el móvil, cada partida trae una sola cosa especial: barriles, cartas de guerra, almas, forja o una ley.', 'Sale una distinta cada vez. Para elegirla, toca su nombre encima de «Jugar».', 'Debajo del tablero lees qué ha hecho el móvil y para qué.'], grande: true),
  const _Tema('caballo', '¿Vienes del ajedrez?', ['Puedes jugar sin suerte: el mismo tablero para los dos, y nada sale al azar.', 'Contra el móvil se elige tocando el nivel, debajo de «Jugar». Con tu amigo, donde pone «Sin suerte».'], grande: true),
];

/// Las seis piezas, cada una con adónde llega.
class _Piezas extends StatelessWidget {
  const _Piezas(this.grande);
  final bool grande;
  static const _son = [('T', 'Torre', 'Recto'), ('A', 'Alfil', 'En diagonal'), ('D', 'Dama', 'Recto y en diagonal'), ('C', 'Caballo', 'En L, y salta'), ('R', 'Rey', 'Una casilla'), ('P', 'Peón', 'Anda recto y come en diagonal')];
  @override
  Widget build(BuildContext context) => Wrap(alignment: WrapAlignment.spaceEvenly, spacing: 10, runSpacing: 14, children: [
        for (final (x, n, t) in _son)
          SizedBox(
            width: 130,
            child: Column(children: [
              ExcludeSemantics(child: _Alcance(x)),
              const SizedBox(height: 4),
              Text(n, style: tx(19, color: oro)),
              Text(x == 'D' && !grande ? '$t, hasta ${Arena.alcanceDama}' : t, textAlign: TextAlign.center, style: tx(16)),
            ]),
          ),
      ]);
}

class _Alcance extends StatefulWidget {
  const _Alcance(this.x);
  final String x;
  @override
  State<_Alcance> createState() => _AlcanceState();
}

class _AlcanceState extends State<_Alcance> with TickerProviderStateMixin {
  late final Arena a = Arena.dibujada(widget.x == 'P' ? const ['.....', '.c.c.', '..P..', '.....', '.....'] : ['.....', '.....', '..${widget.x}..', '.....', '.....'], partes: 0);
  late final Escena escena = Escena(this)..pon(a);
  @override
  void dispose() {
    escena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(width: 125, height: 130, child: TableroTactil(escena: escena, arena: a, pintor: TableroPintor(escena, sel: 12, destinos: {for (final m in a.jugadas) if (m.$1 == 12) m.$2: false})));
}

/// Lo que quieren decir las marcas del tablero, pintadas como se ven en él.
class _Marcas extends StatelessWidget {
  const _Marcas();
  static const _son = ['Puedes ir ahí', 'Puedes ir, pero te pueden dar', 'Puedes atacar a esa pieza', 'Se recoge al pasar por encima', 'De aquí salió, o aquí llegó, la última jugada'];
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (n, t) in _son.indexed) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [CustomPaint(size: const Size.square(40), painter: MarcaPintor(n)), const SizedBox(width: 12), Expanded(child: Text(t, style: tx(17)))])),
      ]);
}

/// Un renglón que se abre al tocarlo.
class _Pliegue extends StatefulWidget {
  const _Pliegue(this.clave, this.dibujo, this.nombre, this.dentro);
  final String clave, dibujo, nombre;
  final WidgetBuilder dentro;
  @override
  State<_Pliegue> createState() => _PliegueState();
}

class _PliegueState extends State<_Pliegue> {
  bool _abierto = false;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Container(
          decoration: tela(filo: _abierto ? oro : borde),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Semantics(
              button: true,
              expanded: _abierto,
              child: GestureDetector(
                key: ValueKey(widget.clave),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  toque('papel');
                  setState(() => _abierto = !_abierto);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(children: [
                    Dibujo(widget.dibujo, 34),
                    const SizedBox(width: 14),
                    Expanded(child: Text(widget.nombre, style: tx(20, color: _abierto ? oro : hueso))),
                    RotatedBox(quarterTurns: _abierto ? 3 : 1, child: const Dibujo('adelante', 18)),
                  ]),
                ),
              ),
            ),
            if (_abierto) Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 14), child: widget.dentro(context)),
          ]),
        ),
      );
}

/// La hoja de ayuda: lo mínimo a la vista, un minuto de práctica y cada regla en su pliegue, con una jugada que se ve sola.
List<Widget> _lasReglas(int partes) {
  final grande = hayParte(partes, Parte.rey);
  Widget paso(int n, String dibujo, String t) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [Dibujo(dibujo, 46, bando: n == 3 ? 1 : 0), const SizedBox(width: 14), Expanded(child: Text(t, style: tx(19)))]),
      );
  return [
    paso(1, 'caballo', 'Mueves una pieza en cada turno. Tócala y verás adónde llega.'),
    paso(2, 'navaja', 'Si llega hasta una pieza rival, se la come y ocupa su sitio.'),
    paso(3, grande ? 'rey' : 'peon', grande ? 'Ganas al comerte a su rey. Hay que darle dos veces.' : 'Ganas cuando al rival no le quedan piezas.'),
    const SizedBox(height: 16),
    Builder(
      builder: (x) => BotonNoche('Practicar sin perder', () {
        toque('palanca');
        Navigator.push(x, MaterialPageRoute<void>(builder: (_) => const Escuela()));
      }, key: const ValueKey('practica'), color: violeta, alto: 48),
    ),
    const SizedBox(height: 10),
    _Pliegue('tema_piezas', 'torre', 'Las seis piezas', (_) => _Piezas(grande)),
    _Pliegue('tema_marcas', 'mira', 'Las marcas del tablero', (_) => const _Marcas()),
    for (final (n, x) in _temas.indexed)
      if (x.vale(partes))
        _Pliegue('tema$n', x.dibujo, x.nombre, (_) {
          final (m, sigue) = x.muestra?.call() ?? (null, const <Jugada>[]);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (m != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: _Repeticion(m, (_) => '', sigue: sigue, repite: true, alto: 170)),
            for (final (k, t) in x.textos.indexed) Padding(padding: EdgeInsets.only(top: k == 0 ? 0 : 8), child: Text(t, style: tx(17))),
          ]);
        }),
    Padding(padding: const EdgeInsets.only(top: 14), child: Text('¿Dudas de qué es algo del tablero? Tócalo y lo pone debajo.', style: tx(17, color: cian))),
  ];
}

// ---------------------------------------------------------------- ¿Qué hago ahora?

/// Cuántas veces se le puede preguntar al móvil en una partida contra él.
const consejos = 3;

/// Una buena jugada normal, sin poderes ni cartas: es para quien no sabe por dónde seguir.
Jugada _consejo(Arena a) {
  final l = Consulta(a).notas;
  return l.firstWhere((x) => x.$2.$1 >= 0 && x.$2.$1 < poder && x.$1 > -900, orElse: () => l.first).$2;
}

/// Qué se hace y para qué, con palabras de quien empieza.
String _cuentaConsejo(Arena a, Jugada m) {
  final que = queGana(a, m);
  if (m.$1 < 0 || m.$1 >= poder) return '$que.';
  final quien = 'tu ${fichaDe(a.tab[m.$1]).nombre.toLowerCase()}';
  if (que == 'Se acaba la partida') return '¡Cómete a su rey con $quien y ganas!';
  if (que.startsWith('Mueve')) return 'No hay prisa: lleva $quien a la casilla marcada.';
  if (que.startsWith('Salva')) return que == 'Salva $quien' ? '$que: a la casilla marcada.' : '$que con $quien: a la casilla marcada.';
  return '$que con $quien: a la casilla marcada.';
}

/// El botón, en lo alto de la ayuda.
class _QueHago extends StatelessWidget {
  const _QueHago(this.quedan, this.f);
  final int quedan;
  final VoidCallback f;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: BotonNoche(quedan > 0 ? '¿Qué hago ahora? · $quedan' : 'Ya no quedan consejos', quedan > 0 ? () {
          Navigator.pop(context);
          f();
        } : null, key: const ValueKey('que_hago'), alto: 50),
      );
}

/// Para las pruebas: las lecciones que no tienen salida, o que avisan de un peligro que no hay.
@visibleForTesting
List<String> leccionesSinSalida() => [for (final l in _lecciones) if (l.pista(l.arena, l.pasos - 1) == null || l.ojo && l.arena.amenazadas(0).isEmpty) l.t];
