part of 'polvora.dart';

// Los menús: qué se juega y con quién. Una pantalla, una decisión.

/// El nivel del móvil en el tablero grande. Se guarda en décimas.
double tinoDe(Memoria m) => m.numero('polvora_tino', 0) / 10;
void ponTino(Memoria m, double t) => m.ponNumero('polvora_tino', (t * 10).round());

/// El mismo nivel, del 1 al 12, para enseñarlo.
int nivelDe(double tino) => 1 + tino.round().clamp(0, 11);

/// La siguiente partida contra el móvil. Cada una abre una parte más del juego.
Partida partidaGrande(Memoria m) {
  final r = rivalDe(m), semilla = r.semilla(Random());
  return (sinSuerte(m)
      ? Partida.grande(personas: 1, tino: tinoDe(m), semilla: semilla, partes: Parte.sinSuerte)
      : Partida.grande(personas: 1, tino: tinoDe(m), semilla: semilla, partes: _partesGrande(m), cartas: [cartasDe(m), suyasDe(m)], tropas: hayTropas(m) ? [tropaDe(m), tropaRival(Random(), suyasDe(m))] : null))
    ..rencor = rencorDe(m, r);
}

/// Contra quién toca. Se queda hasta que se le gana.
Adversario rivalDe(Memoria m) => Adversario.values[m.numero('polvora_rival', 0) % Adversario.values.length];

/// Lo que recuerda de la última vez: cómo quedó (0 nunca, 1 ganaste, 2 perdiste), en cuántas jugadas y con qué pieza cayó su rey.
({int quedo, int jugadas, Ficha? pieza}) recuerdoDe(Memoria m, Adversario r) {
  final x = m.numero('polvora_rival_${r.name}', 0);
  return (quedo: x % 4, jugadas: x ~/ 64, pieza: x ~/ 4 % 16 == 0 ? null : Ficha.values[x ~/ 4 % 16 - 1]);
}

Ficha? rencorDe(Memoria m, Adversario r) => switch (recuerdoDe(m, r)) { (quedo: 1, jugadas: _, :final pieza?) when pieza != Ficha.rey => pieza, _ => null };

void _apuntaRival(Memoria m, Partida p) {
  final r = p.rival;
  if (r == null) return;
  final gana = p.arena.ganador == 0, pieza = gana ? p.marcas.remate + 1 : 0;
  m.ponNumero('polvora_rival_${r.name}', (gana ? 1 : 2) + pieza * 4 + p.arena.hechas * 64);
  m.ponNumero('polvora_rival', gana ? r.siguiente.index : r.index);
}

String _conLa(Ficha f) => '${const [Ficha.torre, Ficha.dama].contains(f) ? 'la' : 'el'} ${f.nombre.toLowerCase()}';

/// Lo que dice antes de empezar.
String saludoDe(Memoria m, Adversario r) {
  final x = recuerdoDe(m, r);
  return switch (x.quedo) {
    1 => switch (rencorDe(m, r)) { final f? => 'Me ganaste con ${_conLa(f)}. Hoy voy a por ${_conLa(f).startsWith('la') ? 'ella' : 'él'}.', _ => 'La última vez me ganaste. Vengo a por la revancha.' },
    2 when x.jugadas > 0 => 'Te gané en ${x.jugadas} jugadas. ¿Otra vez?',
    _ => r.saluda,
  };
}

/// Los ejércitos distintos se abren tras tres partidas: antes ya hay bastante que aprender. El del móvil lo elige `tropaRival`.
const tropasDesde = 3;
bool hayTropas(Memoria m) => m.numero('polvora_grandes', 0) >= tropasDesde;
Tropa tropaDe(Memoria m) => Tropa.values[m.numero('polvora_tropa', 0)];
const _dibujoTropa = {Tropa.corte: 'dama', Tropa.barreneros: 'barril', Tropa.jinetes: 'caballo', Tropa.pistoleros: 'pistolero'};

/// Con qué ejército se juega contra el móvil. Al tocar uno, queda elegido y se vuelve.
class TropasPantalla extends StatelessWidget {
  const TropasPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  Widget build(BuildContext context) {
    final mia = tropaDe(memoria);
    return _Marco(
      titulo: 'Tu ejército',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        Text(memoria.aMedias('polvora_grande') == null ? 'El móvil saca el suyo a suertes.' : 'Vale para la próxima partida, no para la que tienes a medias.', textAlign: TextAlign.center, style: tx(17)),
        for (final x in Tropa.values)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              button: true,
              selected: x == mia,
              child: GestureDetector(
                key: ValueKey('tropa_${x.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  golpe('palanca');
                  memoria.ponNumero('polvora_tropa', x.index);
                  Navigator.pop(context);
                },
                child: _Caja(
                  borde: x == mia ? oro : borde,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Dibujo(_dibujoTropa[x]!, 44),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.nombre, style: tx(22, color: oro)), if (x == mia) Text('Es el tuyo', style: tx(16, color: cian))])),
                    ]),
                    const SizedBox(height: 4),
                    Text(x.texto, style: tx(17)),
                    const SizedBox(height: 6),
                    SizedBox(height: 34, child: FittedBox(child: Row(children: [for (final f in x.detras) Dibujo(f.name, 34)]))),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

// La batalla: qué tiene de especial la próxima partida. Sale una distinta cada vez, o la que se elija.

Batalla? batallaFija(Memoria m) => switch (m.numero('polvora_batalla', 0)) { 0 => null, final n => Batalla.values.elementAtOrNull(n - 1) };
Batalla batallaDe(Memoria m) => batallaFija(m) ?? Batalla.toca(m.numero('polvora_grandes', 0));
int _partesGrande(Memoria m) => batallaDe(m).partes(m.numero('polvora_grandes', 0));
const _dibujoBatalla = {Batalla.polvorin: 'barril', Batalla.guerra: 'guerra_aereo', Batalla.animas: 'relicario', Batalla.fragua: 'yunque', Batalla.ley: 'redondo', Batalla.feria: 'ficha'};

/// Elegir la batalla. Al tocar una se queda puesta y se vuelve.
class BatallasPantalla extends StatelessWidget {
  const BatallasPantalla({super.key, required this.memoria, this.duo = false, this.corta = false});
  final Memoria memoria;

  /// Entre dos personas están todas abiertas, y se pueden jugar juntas.
  final bool duo;

  /// Las del tablero pequeño contra el móvil.
  final bool corta;
  @override
  Widget build(BuildContext context) {
    final otra = duo || corta, clave0 = otra ? _claveBatalla(corta) : 'polvora_batalla', fija = otra ? _batallaFijaDuelo(memoria, corta) : memoria.numero(clave0, 0), chico = otra && _pequeno(memoria, corta);
    Widget una(String clave, int n, String dibujo, String t, String que) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            button: true,
            selected: n == fija,
            child: GestureDetector(
              key: ValueKey('batalla_$clave'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                golpe('palanca');
                memoria.ponNumero(clave0, n);
                Navigator.pop(context);
              },
              child: _Caja(
                borde: n == fija ? oro : borde,
                child: Row(children: [
                  Dibujo(dibujo, 44),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: tx(22, color: oro)), Text(que, style: tx(17))])),
                ]),
              ),
            ),
          ),
        );
    return _Marco(
      titulo: 'La batalla',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        Text('Cada partida trae una sola cosa especial.', textAlign: TextAlign.center, style: tx(17)),
        una('toca', 0, 'cartas', 'La que toque', 'Una distinta cada partida.'),
        for (final x in chico ? Batalla.cortas : Batalla.abiertas(duo ? 99 : memoria.numero('polvora_grandes', 0))) una(x.name, x.index + 1, _dibujoBatalla[x]!, x.nombre, '${x.texto}.'),
        if (otra) una('todo', _todoJunto, 'bala', 'Todo a la vez', chico ? 'Todas juntas, con subasta y tienda, a tres rondas.' : 'Todas juntas. Es un caos: para quien ya se las sepa.'),
      ]),
    );
  }
}

/// La batalla que toca; se toca para elegir otra.
class _FilaBatalla extends StatelessWidget {
  const _FilaBatalla(this.dibujo, this.texto, this.alTocar);
  final String dibujo, texto;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          key: const ValueKey('batalla'),
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Dibujo(dibujo, 26),
              const SizedBox(width: 8),
              Flexible(child: Text(texto, style: tx(18, color: cian))),
            ]),
          ),
        ),
      );
}

/// Para quien viene del ajedrez: ni dados, ni cartas de racha, ni ejércitos distintos.
const sinSuerteTexto = 'Nada sale al azar: el tablero es igual para los dos, y lo que pasa depende de lo que juguéis.';
bool sinSuerte(Memoria m) => m.numero('polvora_sin_suerte', 0) == 1;

// La racha: con cada victoria seguida contra el móvil se elige entre tres tratos: una carta para ti y otra para él. Al perder, se van todas.

int rachaDe(Memoria m) => m.numero('polvora_racha', 0);
List<Cartucho> cartasDe(Memoria m) => Partida.desmascara(m.numero('polvora_cartas', 0));
List<Cartucho> suyasDe(Memoria m) => Partida.desmascara(m.numero('polvora_suyas', 0));

/// Más cartas por bando y ya no se sabe por qué pasa lo que pasa.
const maxTratos = 3;

/// Los tratos que quedan por elegir: uno por victoria, y dos si valía doble.
bool tocaCarta(Memoria m) => m.numero('polvora_elige', 0) > 0;

/// Los que tocan. Salen de lo que se lleva jugado, así que salir y volver a entrar no los cambia.
List<Trato> tratosDe(Memoria m) => tratos(Random(m.numero('polvora_grandes', 0) * 7919 + m.numero('polvora_cartas', 0)), [...cartasDe(m), if (hayTropas(m)) ...tropaDe(m).cartas], suyasDe(m), Batalla.comunes(m.numero('polvora_grandes', 0)));

void _apuntaRacha(Memoria m, Partida p) {
  // Quien se retira de un órdago no suma, pero conserva lo que llevaba.
  if (p.retirado == 0) return;
  final gana = p.arena.ganador == 0, n = gana ? rachaDe(m) + p.enJuego : 0;
  m.ponNumero('polvora_racha', n);
  m.ponNumero('polvora_racha_mejor', max(n, m.numero('polvora_racha_mejor', 0)));
  if (!gana) {
    m.ponNumero('polvora_cartas', 0);
    m.ponNumero('polvora_suyas', 0);
  }
  m.ponNumero('polvora_elige', gana ? max(0, min(p.enJuego, maxTratos - cartasDe(m).length)) : 0);
}

/// La siguiente contra el móvil. Si hay trato que elegir, primero eso; si se echa atrás, nada.
Future<Partida?> siguienteGrande(BuildContext context, Memoria m) async {
  if (!sinSuerte(m) && tocaCarta(m) && await Navigator.push(context, MaterialPageRoute<bool>(builder: (_) => CartasPantalla(memoria: m))) != true) return null;
  return partidaGrande(m);
}

/// Elegir entre tres tratos. Se toca uno, se ve marcado, y el botón lo confirma.
class CartasPantalla extends StatefulWidget {
  const CartasPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<CartasPantalla> createState() => _CartasPantallaState();
}

class _CartasPantallaState extends State<CartasPantalla> {
  Memoria get m => widget.memoria;
  late List<Trato> hay = tratosDe(m);
  int? elegido;

  void _coge() {
    final x = hay[elegido!];
    golpe('gordo');
    m.ponNumero('polvora_cartas', m.numero('polvora_cartas', 0) | x.tuya.bit);
    m.ponNumero('polvora_suyas', m.numero('polvora_suyas', 0) | x.suya.bit);
    m.ponNumero('polvora_elige', m.numero('polvora_elige', 0) - 1);
    if (!tocaCarta(m)) return Navigator.pop(context, true);
    setState(() {
      hay = tratosDe(m);
      elegido = null;
    });
  }

  Widget _mitad(String t, Color c, Cartucho x, bool ajeno) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: tx(16, color: c)),
        const SizedBox(height: 4),
        _Linea(x, ajeno: ajeno),
        if (Duo.con(ajeno ? suyasDe(m) : [...cartasDe(m), if (hayTropas(m)) ...tropaDe(m).cartas], x) case final d?) _LineaDuo(d),
      ]);

  Widget _trato(Trato x, int n) => TweenAnimationBuilder<double>(
        key: ValueKey('${x.tuya.name}${x.suya.name}'),
        tween: Tween(begin: 1, end: 0),
        duration: Duration(milliseconds: 260 + 120 * n),
        curve: Curves.easeOutBack,
        builder: (_, k, w) => Transform.translate(offset: Offset(0, 60 * k), child: w),
        child: Semantics(
          button: true,
          selected: elegido == n,
          child: GestureDetector(
            key: ValueKey('trato$n'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              toque('papel');
              setState(() => elegido = n);
            },
            child: Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.all(14),
              decoration: tela(filo: elegido == n ? oro : borde),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _mitad('Para ti', oro, x.tuya, false),
                Container(height: 2, margin: const EdgeInsets.symmetric(vertical: 12), color: borde),
                _mitad('Para el móvil', cian, x.suya, true),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final llevo = cartasDe(m), suyas = suyasDe(m), quedan = m.numero('polvora_elige', 0);
    String lista(List<Cartucho> l) => [for (final c in l) c.nombre.toLowerCase()].join(', ');
    return _Marco(
      titulo: 'Racha de ${rachaDe(m)}',
      child: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Elige un trato', textAlign: TextAlign.center, style: tx(30, color: oro)),
              Text(quedan > 1 ? 'Valía doble: eliges $quedan veces.' : 'Vale hasta que pierdas.', textAlign: TextAlign.center, style: tx(17)),
              for (final (n, x) in hay.indexed) _trato(x, n),
              if (llevo.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Ya llevas: ${lista(llevo)}.', textAlign: TextAlign.center, style: tx(16, color: oro)),
                if (suyas.isNotEmpty) Text('El móvil: ${lista(suyas)}.', textAlign: TextAlign.center, style: tx(16, color: cian)),
              ],
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: SizedBox(width: double.infinity, child: BotonNoche(elegido == null ? 'Toca un trato' : 'Trato hecho', elegido == null ? null : _coge, key: const ValueKey('coge_carta'), alto: 56, letra: 22)),
        ),
      ]),
    );
  }
}

/// Apunta una partida contra el móvil: quién gana, el nivel y lo que se abre. Devuelve el nivel de antes y el de ahora.
/// Dejarla a medias cuenta como perderla, pero no abre nada nuevo.
(int, int) apuntaGrande(Memoria m, Partida p) {
  final antes = tinoDe(m), gana = p.arena.ganador == 0, k = gana ? 'polvora_gv' : 'polvora_gd';
  ponTino(m, Partida.ajusta(antes, gana, p.arena.hechas));
  m.ponNumero(k, m.numero(k, 0) + p.enJuego);
  _apuntaRival(m, p);
  // Sin suerte no hay racha ni estrenos: lo de las otras partidas se queda como estaba.
  if (p.partes == Parte.sinSuerte) return (nivelDe(antes), nivelDe(tinoDe(m)));
  _apuntaRacha(m, p);
  if (p.arena.ganador != null) m.ponNumero('polvora_grandes', m.numero('polvora_grandes', 0) + 1);
  return (nivelDe(antes), nivelDe(tinoDe(m)));
}

/// Con menos jugadas no ha habido partida: se puede dejar sin que pase nada.
const abandonoDesde = 8;
bool cuentaDejarla(Partida p) => p.grande && !esCentauro(p) && p.personas == 1 && p.fase == Fase.juega && (p.arena.hechas >= abandonoDesde || p.arena.ganador != null);

/// Lo que se estrena en la siguiente partida, si se estrena algo.
Parte? estrenoDe(Memoria m) {
  final n = m.numero('polvora_grandes', 0);
  return n == 0 || sinSuerte(m) ? null : Parte.estrenos.elementAtOrNull(n + 1);
}

class PolvoraPantalla extends StatefulWidget {
  const PolvoraPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<PolvoraPantalla> createState() => _PolvoraPantallaState();
}

class _PolvoraPantallaState extends State<PolvoraPantalla> {
  Memoria get m => widget.memoria;
  late final AppLifecycleListener _vida;

  @override
  void initState() {
    super.initState();
    Cuaderno(m).abre(DateTime.now());
    _vida = AppLifecycleListener(onHide: () => Sonido.pausa(true), onShow: () => Sonido.pausa(false));
    Sonido.musica('musica');
  }

  @override
  void dispose() {
    _vida.dispose();
    Sonido.musica(null);
    super.dispose();
  }

  void _refresca() => mounted ? setState(() {}) : null;

  Future<void> _va(Widget w) async {
    toque('papel');
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
    _refresca();
  }

  /// Cuántas partidas hacen falta para tenerlo todo abierto.
  static final _todoAbierto = Parte.estrenos.length;

  Future<void> _contraMovil() async {
    toque('palanca');
    if (m.numero('polvora_escuela', 0) + m.numero('polvora_grandes', 0) == 0 && m.aMedias('polvora_grande') == null) {
      final n = await _primeraVez(context);
      if (n == null || !mounted) return;
      if (n < 0) {
        m.ponNumero('polvora_escuela', 1);
      } else if (!await _escuela(context, m, n) || !mounted) {
        return _refresca();
      }
    }
    final q = await _partidaDe(context, m, 'polvora_grande', () => siguienteGrande(context, m));
    if (q == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PolvoraJuego(partida: q, memoria: m, clave: 'polvora_grande')));
    Sonido.musica('musica');
    _refresca();
  }

  /// Tú y la máquina contra alguien mejor que tú.
  Future<void> _centauro() async {
    toque('palanca');
    final q = await _partidaDe(context, m, _claveCentauro, () => partidaCentauro(m));
    if (q == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PolvoraJuego(partida: q, memoria: m, clave: _claveCentauro)));
    Sonido.musica('musica');
    _refresca();
  }

  Future<void> _nivel() async {
    toque('papel');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: StatefulBuilder(builder: (x, cambia) {
          final n = nivelDe(tinoDe(m)), todo = m.numero('polvora_grandes', 0) >= _todoAbierto;
          void pon(int k) {
            toque('paso');
            ponTino(m, k - 1);
            cambia(() {});
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text('El nivel del móvil', style: tx(26, color: oro)),
              const SizedBox(height: 4),
              Text('Sube cuando ganas y baja cuando pierdes. También puedes cambiarlo tú.', style: tx(17)),
              const SizedBox(height: 10),
              Row(children: [
                SizedBox(width: 64, child: BotonNoche('−', n > 1 ? () => pon(n - 1) : null, key: const ValueKey('menos'), color: borde, letra: 24)),
                Expanded(child: Column(children: [Text('$n', key: const ValueKey('nivel'), style: tx(44, color: oro)), Text(const ['Se despista a menudo', 'Ve lo que tiene delante', 'Piensa antes de mover', 'Perdona poco'][(n - 1) ~/ 3], textAlign: TextAlign.center, style: tx(16, color: cian))])),
                SizedBox(width: 64, child: BotonNoche('+', n < 12 ? () => pon(n + 1) : null, key: const ValueKey('mas_nivel'), color: borde, letra: 24)),
              ]),
              const SizedBox(height: 16),
              Text('Lo que hay en el tablero', style: tx(20, color: oro)),
              const SizedBox(height: 8),
              _Fila('suerte', const ['Con sorpresas', 'Sin suerte'], sinSuerte(m) ? 1 : 0, (i) {
                m.ponNumero('polvora_sin_suerte', i);
                cambia(() {});
              }),
              const SizedBox(height: 10),
              if (sinSuerte(m))
                Text('$sinSuerteTexto Vale desde la próxima partida.', style: tx(17))
              else if (todo)
                Text('Tienes todas las batallas abiertas.', style: tx(17))
              else ...[
                Text('Cada partida estrena una cosa.', style: tx(17)),
                const SizedBox(height: 12),
                BotonNoche('Abrirlo todo', () {
                  toque('premio8');
                  m.ponNumero('polvora_grandes', _todoAbierto);
                  cambia(() {});
                }, key: const ValueKey('abre_todo'), color: borde, alto: 48, letra: 18),
              ],
              const SizedBox(height: 16),
              BotonNoche('Listo', () => Navigator.pop(x), key: const ValueKey('entendido')),
            ]),
          );
        }),
      ),
    );
    _refresca();
  }

  /// Algo de la partida que se puede cambiar, sin quitarle sitio a «Jugar».
  Widget _ajuste(String clave, String t, String dibujo, VoidCallback alTocar) => Semantics(
        button: true,
        child: GestureDetector(
          key: ValueKey(clave),
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: SizedBox(height: 44, child: FittedBox(fit: BoxFit.scaleDown, child: Row(children: [Dibujo(dibujo, 22), const SizedBox(width: 8), Text(t, style: tx(17, color: hueso))]))),
        ),
      );

  /// Lo primero: tú contra el móvil.
  Widget _tarjetaMovil() {
    final sigue = m.aMedias('polvora_grande') != null, n = nivelDe(tinoDe(m)), nuevo = sigue ? null : estrenoDe(m), v = m.numero('polvora_gv', 0), d = m.numero('polvora_gd', 0);
    final quien = rivalDe(m);
    return Container(
      decoration: tela(filo: oro),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height >= 700 ? 172 : 124,
          child: Stack(fit: StackFit.expand, children: [
            const CustomPaint(painter: Telon(0)),
            LayoutBuilder(builder: (_, k) {
              final h = k.maxHeight;
              Widget pon(String f, int b, double x, double l) => Positioned(left: k.maxWidth * x - l / 2, bottom: h * .06, child: Dibujo(f, l, bando: b));
              return Stack(children: [pon('torre', 0, .13, h * .5), pon('torre', 1, .87, h * .5), pon('dama', 0, .3, h * .66), if (v + d == 0 && !sigue) pon('rey', 1, .7, h * .72) else pon(quien.dibujo, 0, .68, h * .7)]);
            }),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(v + d == 0 && !sigue ? 'Tú contra el móvil' : 'Tú contra ${quien.nombre}', style: tx(28, color: oro))),
            const SizedBox(height: 2),
            if (v + d > 0 && !sigue) Text('«${saludoDe(m, quien)}»', key: const ValueKey('saludo'), textAlign: TextAlign.center, style: tx(18)),
            Text(v + d == 0 ? 'Ajedrez con barreras, armas y sorpresas.' : 'Llevas $v ${v == 1 ? 'ganada' : 'ganadas'} y $d ${d == 1 ? 'perdida' : 'perdidas'}.', textAlign: TextAlign.center, style: tx(17, color: v + d == 0 ? hueso : cian)),
            if (rachaDe(m) case final n when n > 0 && !sinSuerte(m)) Text('Racha de $n. Tu mejor: ${m.numero('polvora_racha_mejor', 0)}.', textAlign: TextAlign.center, style: tx(17, color: oro)),
            if (!sigue && !sinSuerte(m))
              _FilaBatalla(_dibujoBatalla[batallaDe(m)]!, nuevo != null && batallaDe(m).trae.contains(nuevo) ? 'Hoy estrenas: ${batallaDe(m).nombre}' : 'Batalla: ${batallaDe(m).nombre}', () => _va(BatallasPantalla(memoria: m))),
            const SizedBox(height: 14),
            BotonNoche(sigue ? 'Seguir la partida' : 'Jugar', _contraMovil, key: const ValueKey('grande'), alto: 58, letra: 24),
            const SizedBox(height: 4),
            Row(children: [
              if (hayTropas(m) && !sinSuerte(m)) Expanded(flex: 3, child: _ajuste('tropa', tropaDe(m).nombre, _dibujoTropa[tropaDe(m)]!, () => _va(TropasPantalla(memoria: m)))),
              Expanded(flex: 2, child: _ajuste('nivel_movil', sinSuerte(m) ? 'Nivel $n · Sin suerte' : hayTropas(m) ? 'Nivel $n' : 'Nivel $n de 12', 'ajustes', _nivel)),
            ]),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: '',
        // Si la app se abre aquí, no hay a dónde volver.
        vuelve: !(ModalRoute.of(context)?.isFirst ?? false),
        extra: IconButton(
          tooltip: Sonido.activo ? 'Apagar sonido y música' : 'Encender sonido y música',
          onPressed: () => setState(() {
            m.cambiaSonido();
            Sonido.musica('musica');
          }),
          icon: Dibujo(Sonido.activo ? 'sonido' : 'mudo', 26),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Row(children: [ExcludeSemantics(child: Image.asset('assets/logo/logo.webp', height: 96, filterQuality: FilterQuality.medium)), const SizedBox(width: 14), Text('Pólvora', textScaler: TextScaler.noScaling, style: tx(50, color: oro))])),
            const SizedBox(height: 14),
            _tarjetaMovil(),
            const SizedBox(height: 14),
            if (m.numero('polvora_grandes', 0) < 3) ...[
              _Modo('aprende', 'Aprende a jugar', 'Desde cero, y sin perder', const [('peon', 0)], () async {
                toque('papel');
                if (await _escuela(context, m) && mounted) await _contraMovil();
              }),
              const SizedBox(height: 12),
            ],
            _Modo('centauro', 'A medias con la máquina', switch (m.numero('polvora_c_mejor', 0)) { 0 => 'Un rival mejor que tú: ella calcula, tú decides', final n => 'Ya habéis ganado a un nivel $n' }, const [('caballo', 0), ('dama', 0)], _centauro),
            const SizedBox(height: 12),
            _Modo('alguien', 'Con tu amigo', hayInternet ? 'Por internet, por Bluetooth o en este móvil' : 'Por Bluetooth, por la wifi o en este móvil', const [('caballo', 0), ('caballo', 1)], () => _va(ConAlguienPantalla(memoria: m))),
            const SizedBox(height: 12),
            _Modo('recortada', 'La recortada', RecortadaPantalla.resumen(m), const [('escopeta', 0), ('rey', 0)], () => _va(RecortadaPantalla(memoria: m))),
            const SizedBox(height: 12),
            _Modo('retos', 'Retos', 'Misiones, acertijos, mazmorra y aventura', const [('reloj', 0)], () => _va(RetosPantalla(memoria: m))),
            const SizedBox(height: 12),
            _Modo('mas', 'Más', _hallados(m).isEmpty ? 'Escuela' : 'Escuela y hallazgos', const [('peon', 0)], () => _va(MasPantalla(memoria: m))),
          ]),
        ),
      );
}

/// La partida guardada en `k`, o una nueva. Pregunta si hay una a medias; sin respuesta, nada.
Future<Partida?> _partidaDe(BuildContext context, Memoria m, String k, FutureOr<Partida?> Function() nueva) async {
  final s = m.aMedias(k);
  if (s == null) return nueva();
  final Partida p;
  try {
    p = Partida.deJson(jsonDecode(s) as Map<String, dynamic>);
  } catch (_) {
    m.guarda(k, null);
    return nueva();
  }
  final sigue = await _preguntaSeguir(context, p);
  if (sigue == null) return null;
  if (sigue) return p;
  if (cuentaDejarla(p)) apuntaGrande(m, p);
  m.guarda(k, null);
  return nueva();
}

/// Unas jugadas de escuela, sin rival.
Future<bool> _escuela(BuildContext context, Memoria m, [int desde = 0]) async {
  final juega = await Navigator.push(context, MaterialPageRoute<bool>(builder: (_) => Escuela(desde: desde)));
  m.ponNumero('polvora_escuela', 1);
  return juega ?? false;
}

/// Una manera de jugar: qué es, una línea y su dibujo.
class _Modo extends StatelessWidget {
  const _Modo(this.clave, this.t, this.sub, this.dibujos, this.alTocar);
  final String clave, t, sub;
  final List<(String, int)> dibujos;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          key: ValueKey(clave),
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: _Caja(
            margen: 12,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: tx(22, color: hueso)), const SizedBox(height: 2), Text(sub, style: tx(16, color: cian))])),
              const SizedBox(width: 10),
              for (final (s, b) in dibujos) Dibujo(s, 46, bando: b),
            ]),
          ),
        ),
      );
}

/// Botones en fila de los que vale uno.
class _Fila extends StatelessWidget {
  const _Fila(this.clave, this.nombres, this.n, this.alElegir);
  final String clave;
  final List<String> nombres;
  final int n;
  final void Function(int) alElegir;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (i, t) in nombres.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              selected: i == n,
              child: BotonNoche(t, () {
                toque('paso');
                alElegir(i);
              }, key: ValueKey('$clave$i'), color: i == n ? oro : borde, alto: 48, letra: 17),
            ),
          ),
        ],
      ]);
}

/// Con otra persona: por dónde se juega y, debajo, con qué reglas.
class ConAlguienPantalla extends StatefulWidget {
  const ConAlguienPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<ConAlguienPantalla> createState() => _ConAlguienPantallaState();
}

class _ConAlguienPantallaState extends State<ConAlguienPantalla> with _Duelista {
  @override
  Memoria get m => widget.memoria;

  Future<void> _red(Camino c) async {
    if (!await _sabe() || !mounted) return;
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DueloEntrada(memoria: m, camino: c)));
    Sonido.musica('musica');
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Con tu amigo',
        partes: _partesDuelo(m),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final c in Camino.hay) ...[
              _Modo('red_${c.name}', c.nombre, c.sub, [(switch (c) { Camino.lejos => 'dama', Camino.cerca => 'alfil', Camino.wifi => 'torre' }, 0), (switch (c) { Camino.lejos => 'dama', Camino.cerca => 'alfil', Camino.wifi => 'torre' }, 1)], () => _red(c)),
              const SizedBox(height: 12),
            ],
            _Modo('duo', 'En este móvil', 'Cara a cara, con el móvil en medio', const [('caballo', 0), ('caballo', 1)], () => _abre('polvora_duo', () => _pequeno(m) ? Partida.duelo(personas: 2, partes: _reparte(m)) : Partida.grande(personas: 2, partes: _reparte(m)))),
            const SizedBox(height: 12),
            const SizedBox(height: 16),
            _Reglamento(m, tablero: true, alCambiar: () => setState(() {})),
          ]),
        ),
      );
}

/// Lo que hacen igual todas las pantallas desde las que se empieza un duelo.
mixin _Duelista<T extends StatefulWidget> on State<T> {
  Memoria get m;

  /// La primera vez, antes de jugar, un minuto de escuela.
  Future<bool> _sabe() async {
    toque('palanca');
    if (m.numero('polvora_escuela', 0) == 0 && m.aMedias(AventuraPantalla.clave) == null) await _escuela(context, m);
    return mounted;
  }

  Future<void> _abre(String k, Partida Function() nueva) async {
    if (!await _sabe() || !mounted) return;
    final q = await _partidaDe(context, m, k, nueva);
    if (q == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PolvoraJuego(partida: q, memoria: m, clave: k)));
    Sonido.musica('musica');
    if (mounted) setState(() {});
  }
}

/// Otras maneras de jugar tú solo, de la más corta a la más larga.
class RetosPantalla extends StatefulWidget {
  const RetosPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<RetosPantalla> createState() => _RetosPantallaState();
}

class _RetosPantallaState extends State<RetosPantalla> {
  Memoria get m => widget.memoria;
  void _refresca() => mounted ? setState(() {}) : null;
  Future<void> _va(Widget w) async {
    toque('papel');
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
    _refresca();
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Retos',
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
          for (final w in [
            _Modo('cadena', 'Cadena de almas', CadenaPantalla.resumen(m), const [('caballo', 0)], () => _va(CadenaPantalla(memoria: m))),
            _Modo('misiones', 'Misiones', MisionesPantalla.resumen(m), const [('mision_bomba', 0)], () => _va(MisionesPantalla(memoria: m))),
            ?_tarjetaHoy(),
            _Modo('mazmorra', 'La mazmorra', MazmorraPantalla.resumen(m), const [('rey', 0)], () => _va(MazmorraPantalla(memoria: m))),
            _Modo('duelos', 'Partidas cortas', 'Tableros pequeños: duelo a rondas y asalto', const [('torre', 1)], () => _va(DuelosPantalla(memoria: m))),
            _tarjetaAventura(),
          ])
            Padding(padding: const EdgeInsets.only(bottom: 12), child: w),
        ]),
      );
}

/// Lo que no es jugar: aprender y lo que se colecciona.
class MasPantalla extends StatefulWidget {
  const MasPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<MasPantalla> createState() => _MasPantallaState();
}

class _MasPantallaState extends State<MasPantalla> {
  Memoria get m => widget.memoria;
  void _refresca() => mounted ? setState(() {}) : null;
  Future<void> _va(Widget w) async {
    toque('papel');
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
    _refresca();
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Más',
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
          for (final w in [
            _Modo('escuela', 'Escuela', 'Desde cero, y sin perder', const [('peon', 0)], () => _escuela(context, m)),
            if (_hallados(m).isNotEmpty) _Modo('album', 'Hallazgos', '${_hallados(m).length} de ${Hazana.values.length} descubiertos', [(_hallados(m).last.dibujo, 0)], () => _va(AlbumPantalla(memoria: m))),
            _Modo('cuaderno', 'Cuaderno de pruebas', 'Para ver cómo le va a quien lo prueba', const [('cuaderno', 0)], () => _va(CuadernoPantalla(memoria: m))),
          ])
            Padding(padding: const EdgeInsets.only(bottom: 12), child: w),
        ]),
      );
}

/// Las partidas cortas contra la app, en tableros pequeños.
class DuelosPantalla extends StatefulWidget {
  const DuelosPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<DuelosPantalla> createState() => _DuelosPantallaState();
}

class _DuelosPantallaState extends State<DuelosPantalla> with _Duelista {
  late int nivel = widget.memoria.numero('polvora_nivel', 0);
  @override
  Memoria get m => widget.memoria;

  @override
  Widget build(BuildContext context) {
    final mejor = m.estrellas('polvora', nivel);
    return _Marco(
      titulo: 'Partidas cortas',
      partes: Parte.todas,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Modo('contra', 'Duelo', 'Las mismas armas para los dos', const [('dama', 1)], () => _abre('polvora_contra', () => Partida.duelo(personas: 1, nivel: nivel, partes: _reparte(m, solo: true)))),
          const SizedBox(height: 12),
          _Modo('asalto', 'Asalto', mejor == 0 ? 'Nueve tableros, cada uno con su batalla' : (mejor >= tableros.length ? '¡Completado en ${dificultades[nivel].toLowerCase()}!' : 'Tu récord: $mejor de ${tableros.length}'), const [('barril', 0)], () => _abre('polvora_asalto', () => Partida.asalto(nivel: nivel))),
          Padding(padding: const EdgeInsets.only(top: 28, bottom: 10), child: Text('Cómo juega la app', style: tx(20, color: oro))),
          _Fila('nivel', dificultades, nivel, (i) {
            m.ponNumero('polvora_nivel', i);
            setState(() => nivel = i);
          }),
          const SizedBox(height: 8),
          Text(const ['Se despista a menudo.', 'Ve dos jugadas y a veces se despista.', 'Ve tres y perdona poco.', 'Ve hasta cinco. No regala nada.'][nivel], style: tx(16, color: cian)),
          Padding(padding: const EdgeInsets.only(top: 24, bottom: 10), child: Text('Reglas del duelo', style: tx(20, color: oro))),
          _Reglamento(m),
        ]),
      ),
    );
  }
}
