/// Bancales: las pantallas. Las reglas, en `bancales_reglas.dart`; los pasos y los premios, en `bancales_subida.dart`; cómo se ve, en `bancales_dibujo.dart`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'bancales_dibujo.dart';
import 'bancales_escuela.dart';
import 'bancales_red.dart';
import 'bancales_reglas.dart';
import 'bancales_subida.dart';
import 'memoria.dart';
import 'red.dart';
import 'red_cerca.dart';
import 'red_lejos.dart';
import 'sonido.dart';

part 'bancales_duelo.dart';
part 'bancales_menu.dart';

enum Modo { subida, suelta, duo, red }

/// Lo que piensa el rival en la partida suelta, del nivel 1 al 8.
const niveles = [10, 20, 40, 90, 180, 350, 800, 1800];

/// Cuántas veces se puede pedir una idea en cada partida.
const ideasPorPartida = 3;

/// Una partida y lo que hace falta para seguirla otro día.
class Partida {
  Partida(this.modo, this.monte, {this.paso = 0, this.piensa = 40, this.semilla = 0, this.ideas = ideasPorPartida});
  final Modo modo;
  final Monte monte;
  final int paso, piensa, semilla;
  int ideas;
  String get nombre => switch (modo) { Modo.subida => subida[paso].nombre, Modo.suelta => 'Partida suelta', Modo.duo => 'Dos en este móvil', Modo.red => 'En dos móviles' };
  String aJson() => jsonEncode({'modo': modo.index, 'monte': monte.aJson(), 'paso': paso, 'piensa': piensa, 'semilla': semilla, 'ideas': ideas});
  static Partida? lee(String? t) {
    if (t == null) return null;
    try {
      final j = jsonDecode(t) as Map<String, dynamic>;
      return Partida(Modo.values[j['modo'] as int], Monte.deJson(j['monte'] as Map<String, dynamic>), paso: j['paso'] as int, piensa: j['piensa'] as int, semilla: j['semilla'] as int, ideas: j['ideas'] as int);
    } catch (_) {
      return null;
    }
  }
}

Idea _calcula((Monte, int, int) x) => Cabeza(x.$1, x.$2, Random(x.$3)).piensa();

// ---------------------------------------------------------------- Piezas de la pantalla

/// El botón principal va lleno; los demás, en raya.
class Boton extends StatelessWidget {
  const Boton(this.texto, this.alTocar, {super.key, this.lleno = true, this.alto = 52, this.tam = 18});
  final String texto;
  final VoidCallback? alTocar;
  final bool lleno;
  final double alto, tam;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: alTocar != null,
        child: Material(
          color: !lleno ? Colors.transparent : alTocar == null ? raya : musgo,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(alto * .3), side: lleno ? BorderSide.none : const BorderSide(color: tinta, width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: alTocar,
            child: Container(
              constraints: BoxConstraints(minHeight: alto),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(texto, style: titulo(tam, color: !lleno || alTocar == null ? tinta : Colors.white))),
            ),
          ),
        ),
      );
}

/// Una carta de la mano: dibujo, nombre y lo que cuesta.
class CartaMano extends StatelessWidget {
  const CartaMano(this.x, {super.key, this.puesta = false, this.viva = true, this.alTocar});
  final Naipe x;
  final bool puesta, viva;
  final VoidCallback? alTocar;
  @override
  Widget build(BuildContext context) => Semantics(
        button: alTocar != null,
        selected: puesta,
        label: '${x.nombre}, cuesta ${x.coste} de agua. ${x.texto}',
        excludeSemantics: true,
        onTap: alTocar,
        child: GestureDetector(
          onTap: alTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: corta(context) ? 0 : 4),
            decoration: BoxDecoration(
              color: puesta ? const Color(0xFFFFE9B8) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: puesta ? sol : raya, width: puesta ? 2.5 : 1.5),
            ),
            child: Opacity(
              opacity: viva ? 1 : .45,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [DibujoCarta(x.carta, corta(context) ? 20 : 26), const SizedBox(width: 6), const Gota(13), Text('${x.coste}', style: letra(15, color: rio, gorda: true).copyWith(height: 1.2))]),
                  Text(x.nombre, style: letra(13.5, gorda: true).copyWith(height: 1.2)),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// El tablero, con una casilla para el dedo encima de cada terraza.
class Tablero extends StatelessWidget {
  const Tablero(this.v, {super.key, this.alTocar});
  final Vista v;
  final void Function(int)? alTocar;

  String _dice(int i) {
    final m = v.a, c = '${String.fromCharCode(65 + i % m.n)}${i ~/ m.n + 1}';
    return '$c, ${alturas[m.alto[i]]}, ${switch (m.tab[i]) { negra => 'negra', blanca => 'blanca', pena => 'peña', _ => m.fuentes.contains(i) ? 'manantial' : 'vacía' }}';
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, l) {
        final n = v.a.n, w = min(l.maxWidth, l.maxHeight / Traza.alto(n, 1)), s = Size(w, Traza.alto(n, w)), g = Traza(n, s);
        return Center(
          child: SizedBox(
            width: s.width,
            height: s.height,
            child: Stack(children: [
              Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: Terrazas(v)))),
              if (alTocar != null)
                for (var i = 0; i < n * n; i++)
                  Positioned.fromRect(
                    rect: g.casilla(i, v.a.alto[i].toDouble()),
                    child: Semantics(
                      button: true,
                      label: _dice(i),
                      excludeSemantics: true,
                      onTap: () => alTocar!(i),
                      child: GestureDetector(key: ValueKey('b$i'), behavior: HitTestBehavior.opaque, onTap: () => alTocar!(i)),
                    ),
                  ),
            ]),
          ),
        );
      });
}

class _Icono extends StatelessWidget {
  const _Icono(this.icono, this.dice, this.alTocar, {this.puesto = false});
  final IconData icono;
  final String dice;
  final VoidCallback? alTocar;
  final bool puesto;
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: dice,
        onPressed: alTocar,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        style: IconButton.styleFrom(backgroundColor: puesto ? const Color(0xFFFFE9B8) : null),
        icon: Icon(icono, color: alTocar == null ? raya : tinta, size: 25),
      );
}

/// En un móvil bajito todo se aprieta un poco, para que el tablero no pierda sitio.
bool corta(BuildContext context) => MediaQuery.sizeOf(context).height < 640;

Widget _marco(BuildContext context, String t, Widget hijo, {List<Widget> extra = const [], bool vuelve = true}) => AnnotatedRegion(
      value: SystemUiOverlayStyle.dark,
      child: Theme(
        data: ThemeData(brightness: Brightness.light, fontFamily: 'Inter', colorScheme: ColorScheme.fromSeed(seedColor: musgo)),
        child: Scaffold(
          backgroundColor: papel,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(children: [
                  SizedBox(
                    height: corta(context) ? 40 : 46,
                    child: Row(children: [
                      if (vuelve) _Icono(Icons.arrow_back, 'Volver', () => Navigator.maybePop(context)) else const SizedBox(width: 14),
                      Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(t, style: titulo(21)))),
                      ...extra,
                    ]),
                  ),
                  Expanded(child: hijo),
                ]),
              ),
            ),
          ),
        ),
      ),
    );

// ---------------------------------------------------------------- La partida

class BancalesJuego extends StatefulWidget {
  const BancalesJuego({super.key, required this.partida, required this.memoria, this.red});
  final Partida partida;

  /// El otro móvil, si lo hay. Entonces todo se le pide a la red y se cumple cuando vuelve.
  final DueloBancales? red;
  final Memoria memoria;

  /// En las pruebas se piensa en el mismo hilo y no hay esperas.
  static bool quieto = false;
  @override
  State<BancalesJuego> createState() => _BancalesJuegoState();
}

class _BancalesJuegoState extends State<BancalesJuego> with SingleTickerProviderStateMixin {
  Partida get p => widget.partida;
  Monte get m => p.monte;
  late final _paso = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Monte? _de;

  /// Lo que se ha elegido: la carta y dónde apunta.
  int? _carta, _a, _b;
  String _dicho = '';
  bool _ocupado = false, _ve = false;
  List<double>? _mapa;
  Set<int> _rival = {};

  /// Al acabar: de quién es cada casilla y las piedras perdidas.
  ({List<int> duenos, Set<int> muertas, List<double> puntos})? _fin;

  bool get _duo => p.modo == Modo.duo;
  DueloBancales? get red => widget.red;

  /// El color de quien mira: contra el móvil, siempre las negras.
  late final int _yo = red?.estado?.color(red!.lado) ?? 0;
  bool get _mio => !_ocupado && !_pedido && _fin == null && !(red?.corta ?? false) && (_duo || m.turno == _yo);

  /// Lo que solo pasa con otro móvil: una jugada pedida que aún no ha vuelto, quién quiere la revancha y lo último que se ha dicho.
  bool _pedido = false, _quiero = false, _quiere = false;
  String? _frase;
  Timer? _calla;
  StreamSubscription<(int, int)>? _oye;
  String get _el => red?.rival ?? 'Tu rival';

  /// Quién se ve abajo, con sus cartas: tú, o quien tenga el turno si sois dos.
  int get _abajo => _duo ? m.turno : _yo;
  String _quien(int b) => _duo ? (b == 0 ? 'Negras' : 'Blancas') : (b == _yo ? 'Tú' : red?.rival ?? 'Rival');

  @override
  void initState() {
    super.initState();
    if (red case final d?) {
      d.addListener(_llega);
      _oye = d.dichas.listen((x) {
        if (!mounted) return;
        Sonido.toca('b_toca');
        setState(() => _frase = '${x.$1 == d.lado ? 'Tú' : d.rival}: «${frasesBancales[x.$2]}»');
        _calla?.cancel();
        _calla = Timer(const Duration(seconds: 3), () => mounted ? setState(() => _frase = null) : null);
      });
    }
    _dicho = red != null ? '${_yo == 0 ? 'Llevas las negras' : 'Llevas las blancas'}. ${m.turno == _yo ? 'Te toca.' : 'Juega $_el.'}' : m.hechas > 0 ? 'Te toca.' : p.modo == Modo.subida ? subida[p.paso].texto : 'Toca una casilla para ver qué pasaría.';
    if (m.acabada) {
      _cuenta();
    } else if (red == null && !_duo && m.turno == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _responde());
    }
  }

  @override
  void dispose() {
    red?.removeListener(_llega);
    _oye?.cancel();
    _calla?.cancel();
    _paso.dispose();
    super.dispose();
  }

  /// Juega: aquí mismo o, con otro móvil, pidiéndolo.
  void _juega(Jugada j) {
    if (red case final d?) {
      setState(() => _pedido = true);
      return d.pide(['juega', j.$1, j.$2, j.$3]);
    }
    unawaited(_haz(j));
  }

  /// Cumple lo que llega del otro móvil, de una en una.
  void _llega() {
    if (!mounted) return;
    setState(() {});
    final d = red!;
    while (!_ocupado && d.cola.isNotEmpty) {
      switch (d.cola.removeFirst()) {
        case (final b, ['juega', final int c, final int x, final int y]):
          _pedido = false;
          unawaited(_haz((c, x, y), suya: b != d.lado));
        case (final b, ['quiere']):
          b == d.lado ? _quiero = true : _quiere = true;
      }
    }
  }

  Future<void> _espera(int ms) => BancalesJuego.quieto ? Future.value() : Future.delayed(Duration(milliseconds: ms));

  Jugada? get _jugada {
    final c = _carta;
    if (c == null) return _a == null ? null : poner(_a!);
    final x = m.manos[m.turno][c].carta;
    if (x == Carta.doble) return (c, -1, -1);
    if (_a == null || x.dosToques && _b == null) return null;
    return (c, _a!, _b ?? -1);
  }

  void _suelta() => _carta = _a = _b = null;

  void _eligeCarta(int k) {
    if (!_mio) return;
    toque('b_toca');
    setState(() {
      final x = m.manos[m.turno][k], era = _carta == k;
      _suelta();
      _ve = false;
      if (era) {
        _dicho = 'Te toca.';
        return;
      }
      _dicho = m.jugada ? 'Ya has jugado una carta en este turno.' : m.agua[m.turno] < x.coste ? '${x.nombre}. ${x.texto} Cuesta ${x.coste} y tienes ${m.agua[m.turno]} de agua.' : '${x.nombre}. ${x.texto}';
      if (!m.jugada && m.agua[m.turno] >= x.coste) _carta = k;
    });
  }

  void _toca(int i) {
    if (!_mio) return;
    final c = _carta == null ? null : m.manos[m.turno][_carta!].carta;
    if (c == null && _a == i && m.puede(poner(i))) {
      _juega(poner(i));
      return;
    }
    toque('b_toca');
    setState(() {
      _ve = false;
      if (c != null && c.dosToques && _a != null && m.suelta(_a!) && i != _a && !m.suelta(i)) {
        _b = i;
      } else {
        _a = i;
        _b = null;
      }
      _dicho = _preve();
    });
  }

  /// Qué pasaría con lo que se está mirando.
  String _preve() {
    final j = _jugada;
    if (j == null) return _carta != null && _a != null ? (m.suelta(_a!) ? 'Ahora, hacia dónde: toca una casilla marcada.' : 'Tiene que ser una piedra rival suelta.') : _dicho;
    final no = m.pega(j);
    if (no != null) return no;
    final x = m.copia()..juega(j), n = x.caidas.length, captura = n == 0 ? '' : 'Capturas ${n == 1 ? 'una' : n} y ganas $n de agua. ';
    if (j.$1 >= 0) return '$captura${m.manos[m.turno][j.$1].texto}';
    final aire = x.grupo(j.$2).$2.length, fuente = m.fuentes.contains(j.$2) ? 'El manantial te da $aguaManantial de agua. ' : '';
    return '$captura$fuente${aire == 1 ? 'Cuidado: se queda con un solo aire.' : 'Vale ${vale(m.alto[j.$2])} y tiene $aire aires.'}';
  }

  Future<void> _haz(Jugada j, {bool suya = false}) async {
    final antes = m.copia(), quien = m.turno, x = j.$1 >= 0 ? m.manos[quien][j.$1] : null, fuente = m.fuentes.contains(j.$2);
    final caen = m.juega(j);
    if (x != null) {
      golpe(switch (x.carta) { Carta.alzar || Carta.hundir || Carta.roca => 'b_tierra', Carta.niebla || Carta.viento => 'b_viento', _ => 'b_agua' });
    } else if (j.$2 >= 0) {
      golpe(quien == 0 ? 'b_piedra' : 'b_piedra2');
    }
    if (caen.isNotEmpty) Sonido.toca('b_caen');
    if (fuente && x == null) Sonido.toca('b_agua');
    setState(() {
      _suelta();
      _ve = false;
      _mapa = null;
      _de = antes;
      _ocupado = true;
      _rival = suya && x != null && j.$2 >= 0 ? {...antes.zona(x, j.$2), if (j.$3 >= 0) j.$3} : {};
      final quita = caen.isEmpty ? '' : ' ${suya ? 'Te captura' : 'Capturas'} ${caen.length == 1 ? 'una piedra' : '${caen.length} piedras'}.';
      _dicho = x != null
          ? '${suya ? '$_el juega ${x.nombre}. ${x.texto}' : '${x.nombre}, hecho. Ahora, tu piedra.'}$quita'
          : j.$2 < 0
              ? (suya ? '$_el pasa. Si tú también pasas, se cuenta.' : _duo ? '${_quien(quien)} pasan. Si también pasan ${_quien(1 - quien).toLowerCase()}, se cuenta.' : 'Has pasado.')
              : quita.isEmpty
                  ? (m.turno == quien ? (suya ? '$_el pone otra piedra.' : 'Te queda una piedra por poner.') : _duo ? 'Turno de ${_quien(m.turno).toLowerCase()}.' : suya ? 'Te toca.' : red != null ? 'Juega $_el.' : '')
                  : quita.trim();
    });
    if (red == null) widget.memoria.guarda('bancales', p.aJson());
    if (BancalesJuego.quieto) {
      _paso.value = 1;
    } else {
      _paso.duration = Duration(milliseconds: x == null ? (caen.isEmpty ? 260 : 460) : 620);
      await _paso.forward(from: 0);
      if (suya && x != null) await _espera(1300);
    }
    if (!mounted) return;
    setState(() {
      _de = null;
      _ocupado = false;
    });
    if (m.acabada) {
      _cuenta();
    } else if (red == null && !_duo && m.turno == 1) {
      return _responde();
    } else if (_mio) {
      _mira();
    }
    if (red != null) _llega();
  }

  /// Si ya no queda nada por decidir, se dice.
  void _mira() {
    if (m.pases > 0 || m.hechas < m.total * .45 || m.jugada) return;
    final mapa = Cabeza.mapa(m, Random(m.hechas), 120);
    if (!repartido(m, mapa)) return;
    setState(() => _dicho = '$_dicho Ya está casi todo repartido: si no ves nada más, pasa.'.trim());
  }

  Future<void> _responde() async {
    setState(() => _ocupado = true);
    final r = Stopwatch()..start(), datos = (m.copia(), p.piensa, p.semilla + m.hechas);
    final idea = BancalesJuego.quieto ? _calcula(datos) : await compute(_calcula, datos);
    await _espera(max(0, 520 - r.elapsedMilliseconds));
    if (mounted) await _haz(idea.jugada, suya: true);
  }

  Future<void> _idea() async {
    if (!_mio || p.ideas == 0) return;
    setState(() {
      _ocupado = true;
      _suelta();
      _dicho = 'Lo estoy mirando…';
    });
    final datos = (m.copia(), 900, p.semilla + m.hechas), r = BancalesJuego.quieto ? _calcula(datos) : await compute(_calcula, datos);
    if (!mounted) return;
    toque('b_agua');
    setState(() {
      _ocupado = false;
      p.ideas--;
      final (c, a, b) = r.jugada;
      if (a < 0 && c < 0) {
        _dicho = 'Yo pasaría: ya no queda nada que ganar.';
        return;
      }
      _carta = c < 0 ? null : c;
      _a = a < 0 ? null : a;
      _b = b < 0 ? null : b;
      _dicho = '${c < 0 ? 'Yo pondría ahí.' : 'Yo jugaría ${m.manos[m.turno][c].nombre}.'} ${_preve()}';
    });
  }

  void _verMapa() {
    toque('b_toca');
    setState(() {
      _suelta();
      _ve = !_ve;
      _mapa ??= Cabeza.mapa(m, Random(7), 240);
      _dicho = _ve ? 'De quién apunta a ser cada casilla.' : 'Te toca.';
    });
  }

  void _cuenta() {
    final r = recuento(m, p.semilla), gana = r.puntos[_yo] > r.puntos[1 - _yo];
    if (red case final d?) {
      d.acabado = true;
    } else {
      widget.memoria.guarda('bancales', null);
      if (!_duo) apunta(widget.memoria, p, gana);
    }
    Sonido.toca(_duo || gana ? 'b_gana' : 'b_pierde');
    setState(() {
      _suelta();
      _ocupado = false;
      _fin = r;
    });
  }

  String _corto(String x) => x.length <= 8 ? x : '${x.substring(0, 7).trimRight()}…';

  String _num(double x) => x == x.roundToDouble() ? '${x.round()}' : x.toStringAsFixed(1).replaceAll('.', ',');

  /// Lo que va ganando cada cual. Un hueco enorme aún no es de nadie.
  (List<int>, List<double>) _ahora() {
    final d = m.dueno();
    final vacias = [for (var i = 0; i < m.total; i++) if (m.tab[i] == vacia && d[i] > 0) i].length;
    if (vacias > m.total / 3) {
      for (var i = 0; i < m.total; i++) {
        if (m.tab[i] == vacia) d[i] = 0;
      }
    }
    return (d, m.puntos(d));
  }

  Widget _ficha(int b, double puntos, {bool cartas = false}) {
    final toca = _fin == null && m.turno == b;
    return Container(
      height: corta(context) ? 40 : 48,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: toca ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(12), border: Border.all(color: toca ? tinta : raya, width: toca ? 2 : 1.2)),
      child: Row(children: [
        Canto(b + 1, 24),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 74),
          // El nombre entero está en el título: aquí, lo que quepa bien.
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(_corto(_quien(b)), style: letra(15, gorda: true))),
        ),
        const SizedBox(width: 10),
        Semantics(label: '${_num(puntos)} puntos', excludeSemantics: true, child: FittedBox(fit: BoxFit.scaleDown, child: Text(_num(puntos), style: titulo(22)))),
        const SizedBox(width: 12),
        const Gota(17),
        const SizedBox(width: 3),
        Semantics(label: '${m.agua[b]} de agua', excludeSemantics: true, child: Text('${m.agua[b]}', textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), style: letra(16, color: rio, gorda: true))),
        if (cartas && m.manos[b].isNotEmpty) ...[
          const Spacer(),
          Semantics(
            button: true,
            label: 'Cartas de ${_quien(b)}',
            child: InkWell(
              key: const ValueKey('sus_cartas'),
              onTap: () => _ensena(b),
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: 44, minHeight: corta(context) ? 36 : 44),
                child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [for (final x in m.manos[b]) Padding(padding: const EdgeInsets.only(left: 5), child: DibujoCarta(x.carta, 22))]),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  void _ensena(int b) => _hoja(context, _duo ? 'Cartas de ${_quien(b).toLowerCase()}' : 'Las cartas de tu rival', [
        for (final x in m.manos[b]) LineaCarta(x),
        Text('Cada una la puede usar una vez, si tiene agua.', style: letra(15, color: suave)),
      ]);

  /// Las casillas a las que puede ir la carta elegida.
  Set<int> get _marcas {
    final c = _carta;
    if (c == null) return {};
    final x = m.manos[m.turno][c].carta;
    if (x == Carta.doble) return {};
    if (x.dosToques && _a != null && m.suelta(_a!)) return {for (final j in m.vecinas(_a!)) if (m.puede((c, _a!, j))) j};
    if (x.dosToques || x == Carta.cambio) return {for (var i = 0; i < m.total; i++) if (m.suelta(i)) i};
    if (x == Carta.raiz) return {for (var i = 0; i < m.total; i++) if (m.tab[i] == m.turno + 1) i};
    return {};
  }

  Vista get _vista {
    if (_fin case final f?) return Vista(m, duenos: f.duenos, muertas: f.muertas, avisa: false);
    if (_de != null) return Vista(m, de: _de, t: _paso.value, zona: _rival, avisa: false);
    if (_ve) return Vista(m, mapa: _mapa, avisa: false);
    final j = _jugada, duenos = _ahora().$1;
    if (j == null) return Vista(m, marca: _marcas, zona: {...?(_a == null ? null : [_a!])}, duenos: duenos);
    final bien = m.puede(j);
    if (!bien) return j.$1 >= 0 ? Vista(m, zona: {...m.zona(m.manos[m.turno][j.$1], max(0, j.$2))}, mala: true, duenos: duenos) : Vista(m, sombra: j.$2, mala: true, duenos: duenos);
    final x = m.copia()..juega(j);
    if (j.$1 < 0) return Vista(m, sombra: j.$2, caen: x.caidas, duenos: duenos);
    // De una carta se ve ya cómo quedaría.
    return Vista(x, zona: j.$2 < 0 ? {} : {...m.zona(m.manos[m.turno][j.$1], j.$2), if (j.$3 >= 0) j.$3}, caen: x.caidas, avisa: false);
  }

  Widget _mano() {
    final l = m.manos[_abajo];
    if (l.isEmpty) return const SizedBox(height: 4);
    return Container(
      height: corta(context) ? 50 : 62,
      padding: EdgeInsets.fromLTRB(12, corta(context) ? 4 : 6, 12, 0),
      child: Row(children: [
        for (final (k, x) in l.indexed) ...[
          if (k > 0) const SizedBox(width: 6),
          Expanded(child: CartaMano(x, key: ValueKey('carta$k'), puesta: _carta == k, viva: !m.jugada && m.agua[_abajo] >= x.coste, alTocar: () => _eligeCarta(k))),
        ],
      ]),
    );
  }

  Widget _abajoJugando() {
    final j = _jugada, bien = j != null && _mio && m.puede(j), c = _carta == null || !_mio ? null : m.manos[m.turno][_carta!];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _mano(),
      Padding(
        padding: corta(context) ? const EdgeInsets.fromLTRB(12, 5, 12, 5) : const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Row(children: [
          SizedBox(width: 92, child: Boton('Pasar', _mio && !(m.quedan > 1) ? () => _juega(pasar) : null, key: const ValueKey('pasar'), lleno: false, alto: corta(context) ? 42 : 48, tam: 16)),
          const SizedBox(width: 10),
          Expanded(child: Boton(!_mio ? (red == null ? 'Juega tu rival' : red!.corta ? 'Esperando a $_el…' : 'Juega $_el') : c != null ? 'Usar ${c.nombre}' : j != null ? 'Poner aquí' : 'Toca una casilla', bien ? () => _juega(j) : null, key: const ValueKey('haz'), alto: corta(context) ? 42 : 48)),
        ]),
      ),
    ]);
  }

  Widget _abajoFin() {
    final f = _fin!, gana = f.puntos[_yo] > f.puntos[1 - _yo], d = red;
    final t = d != null ? (gana ? '¡Ganas!' : 'Gana ${d.rival}') : _duo ? 'Ganan ${gana ? 'negras' : 'blancas'}' : gana ? (p.modo == Modo.subida && p.paso == subida.length - 1 ? '¡Has llegado a la cumbre!' : '¡Ganas!') : 'Esta vez, no';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(t, key: const ValueKey('fin'), textAlign: TextAlign.center, style: titulo(26)),
        const SizedBox(height: 2),
        Text(
          [
            '${_num(f.puntos[_yo])} a ${_num(f.puntos[1 - _yo])}.',
            if (m.extra > 0) '${_duo ? 'Las blancas llevan' : _yo == 1 ? 'Llevas' : d != null ? '${d.rival} lleva' : 'Tu rival lleva'} ${_num(m.extra)} por salir después.',
            if (d != null) 'Vais ${d.marcador[d.lado] + (gana ? 1 : 0)} a ${d.marcador[1 - d.lado] + (gana ? 0 : 1)}.',
            if (d != null && _quiere) '${d.rival} quiere la revancha.',
            if (!gana && p.modo == Modo.subida) 'La próxima vez aflojará un poco.',
          ].join(' '),
          textAlign: TextAlign.center,
          style: letra(15, color: suave),
        ),
        const SizedBox(height: 10),
        Row(children: [
          SizedBox(width: 92, child: Boton('Salir', () => Navigator.pop(context), key: const ValueKey('salir'), lleno: false, alto: 48, tam: 16)),
          const SizedBox(width: 10),
          if (d != null)
            Expanded(child: Boton(_quiero || d.corta ? 'Esperando a ${d.rival}…' : 'Revancha', _quiero || d.corta ? null : () => d.pide(['otra']), key: const ValueKey('otra'), alto: 48))
          else
            Expanded(child: Boton(p.modo == Modo.subida && gana ? (premioPendiente(widget.memoria) ? 'Elegir premio' : 'Seguir subiendo') : 'Otra vez', _otra, key: const ValueKey('otra'), alto: 48)),
        ]),
      ]),
    );
  }

  Future<void> _otra() async {
    final n = await siguiente(context, widget.memoria, p);
    if (n != null && mounted) unawaited(Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => BancalesJuego(partida: n, memoria: widget.memoria))));
  }

  @override
  Widget build(BuildContext context) {
    final pt = _fin?.puntos ?? _ahora().$2, arriba = 1 - _abajo;
    return _marco(
      context,
      red == null ? p.nombre : 'Contra $_el',
      Column(children: [
        _ficha(arriba, pt[arriba], cartas: true),
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: AnimatedBuilder(animation: _paso, builder: (_, _) => Tablero(_vista, alTocar: _fin == null ? _toca : null)))),
        if (_fin == null)
          Container(
            height: (corta(context) ? 36 : 44) * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.45),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: FittedBox(fit: BoxFit.scaleDown, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: min(592, MediaQuery.sizeOf(context).width - 28)), child: Text(_frase ?? (red?.corta ?? false ? (red!.lado == 0 ? 'Se ha cortado. $_el puede volver a entrar.' : 'Se ha cortado. Volviendo a entrar…') : _dicho), key: const ValueKey('dicho'), textAlign: TextAlign.center, style: letra(15)))),
          ),
        _ficha(_abajo, pt[_abajo]),
        _fin == null ? _abajoJugando() : _abajoFin(),
      ]),
      extra: [
        if (_fin == null) ...[
          _Icono(Icons.map_outlined, 'De quién es cada casilla', _mio ? _verMapa : null, puesto: _ve),
          if (red == null) _Icono(Icons.lightbulb_outline, 'Pedir una idea: quedan ${p.ideas}', _mio && p.ideas > 0 ? _idea : null),
        ],
        if (red case final d?) _Icono(Icons.chat_bubble_outline, 'Decir algo', () => _habla(context, d)),
        _Icono(Icons.help_outline, 'Cómo se juega', () => _ayuda(context)),
      ],
    );
  }
}
