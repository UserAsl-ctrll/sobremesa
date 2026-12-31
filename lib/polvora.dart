/// Pantallas de Pólvora: elegir partida, tablero, tienda y final.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show InternetAddress;
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior, DeviceGestureSettings;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'memoria.dart';
import 'polvora_cadena_reglas.dart';
import 'polvora_centauro_reglas.dart';
import 'polvora_cuaderno.dart';
import 'polvora_escena.dart';
import 'polvora_traje.dart';
import 'polvora_hazanas.dart';
import 'polvora_mazmorra_reglas.dart';
import 'polvora_recortada_reglas.dart' hide Pieza;
import 'polvora_recortada_reglas.dart' as rec show Pieza;
import 'polvora_misiones_reglas.dart';
import 'polvora_red.dart';
import 'polvora_reglas.dart';
import 'polvora_salon.dart';
import 'polvora_viaje.dart';
import 'red.dart';
import 'red_cerca.dart';
import 'red_lejos.dart';
import 'sonido.dart';

part 'polvora_album.dart';
part 'polvora_aventura.dart';
part 'polvora_duelo.dart';
part 'polvora_cadena.dart';
part 'polvora_centauro.dart';
part 'polvora_mazmorra.dart';
part 'polvora_recortada.dart';
part 'polvora_menu.dart';
part 'polvora_misiones.dart';
part 'polvora_cartas.dart';
part 'polvora_lances.dart';

/// Lo que solo vale en el tablero de 8 × 8.
const _reglasGrande = <(Parte?, String)>[
  (Parte.rey, 'Ganas cuando cae el rey de enfrente. No hay jaque mate: hay que comérselo.'),
  (Parte.rey, 'Cada rey lleva chaleco: aguanta un golpe y se queda sin él. El segundo ya no.'),
  (Parte.forja, 'Si forjas otro rey, tienes una vida más: pierdes cuando cae el último.'),
  (Parte.rey, 'Cada peón puede salir con dos casillas.'),
  (null, 'Tras tres partidas contra el móvil eliges ejército. Cada uno tiene sus piezas y sus ventajas; toca el nombre del rival para ver las suyas.'),
  (null, 'Contra el móvil, cada victoria seguida te ofrece tres tratos: una carta para ti y otra para él. Valen hasta que pierdas o abandones, y entonces se van todas. Para leerlas, toca tu nombre o el suyo.'),
  (Parte.ordago, 'Órdago: una vez por partida, desde la jugada ${Envite.desde} y en tu turno, puedes doblar lo que se juega. El otro acepta, y ganar vale dos, o se retira y pierde solo una. Contra el móvil, si te retiras tú conservas la racha y tus cartas.'),
  (null, 'Los puntos de un golpe no dan ventaja: cuentan lo bruto que ha sido. Suma cada baja, barril, patada, rebote y carambola de la misma jugada.'),
  (Parte.muros, 'Tienes ${Arena.cuantosMuros} barreras: están en el arsenal. Elige dónde van: cortan el paso, se rompen de un golpe y ponerlas gasta el turno. Los poderes del alfil y de la torre las atraviesan. No hay enroque; para eso están.'),
  (Parte.arsenal, 'El arsenal son cartas de guerra: ataque aéreo, dron, tanque, nube tóxica, mina y muro. Al empezar eliges una gratis entre tres; las demás se compran al usarlas. Todas gastan el turno, menos el muro.'),
  (Parte.arsenal, 'Una baja da una moneda y perder una pieza, dos. Lo que mata una carta no paga. Ninguna carta puede con un rey.'),
  (Parte.arsenal, 'Cada ${Arsenal.cadaPuja} jugadas sale una carta a puja: cada cual pone sus monedas en secreto, se la lleva quien más ponga y solo paga quien gana.'),
];

/// Y lo que solo vale en los tableros pequeños.
const _reglasRapidas = <(Parte?, String)>[
  (null, 'Ganas si dejas al otro sin piezas. Aquí el rey es una pieza más.'),
  (Parte.gracia, 'Quien se queda con una sola pieza contra tres o más está vendido: se acaba ahí.'),
  (Parte.leyes, 'Antes de cada ronda, la máquina decide tres cosas: cómo amanece el tablero, qué refuerzo llega y la ley de esa ronda. Vale igual para los dos. Toca el dibujo de arriba para leerla.'),
  (Parte.leyes, 'En la estación pasa un tren por las vías y arrolla a quien pille. Se ve cuántos turnos faltan.'),
  (Parte.leyes, 'Los refuerzos que tengas en el banquillo entran en tus dos primeras filas. Gastan turno.'),
  (Parte.leyes, 'Entre rondas compras cartuchos, que cambian las reglas a tu favor, y tiras de la máquina para conseguir piezas.'),
];

const _reglas = <(Parte?, String)>[
  (null, 'Las piezas se mueven como en el ajedrez. Todas llevan un cuchillo: comer es llegar, apuñalar y ocupar la casilla.'),
  (null, 'Peón: avanza de frente y ataca en diagonal. Al llegar al fondo se convierte en dama.\nCaballo: salta en L.\nAlfil: en diagonal.\nTorre: en línea recta.\nDama: en todas direcciones.\nRey: una casilla, hacia donde quiera.'),
  (Parte.cosas, 'Van cayendo cosas al tablero. Son de quien se pare encima: la manzana te pone forzudo, lo demás se irá explicando cuando salga.'),
  (Parte.cosas, 'Quien está forzudo aguanta un golpe y, al moverse, empuja una casilla a los rivales de alrededor. Si los empuja a un agujero, caen.'),
  (Parte.armas, 'Nadie empieza con pistola: las armas se ganan. Salen en las cajas, en la máquina y por el suelo, y cada ${Arena.cadaPistola} bajas quien remata se lleva una pistola.'),
  (Parte.armas, 'Con un arma atacas sin moverte, y después se gasta. Hay ocho: toca la pieza que la lleva para leer lo que hace.'),
  (Parte.armas, 'La cesta se lanza: quien queda debajo pierde su próximo turno, y tú repites. Si puedes apuñalar, apuñalas y la cesta se guarda.'),
  (Parte.cosas, 'A veces salen del suelo dos barreras. Cortan el paso a los dos y se rompen de un golpe, pero romperlas gasta el turno.'),
  (Parte.maquina, 'La máquina: dos iguales dan un premio y tres iguales, uno muy gordo. La calavera es mala, y sale menos a quien va perdiendo. También puedes tirar pagando tres materiales: no gasta el turno.'),
  (Parte.poderes, 'Con la carga llena, toca la bala y elige a quién suelta su poder:\nPeón, dinamita. Caballo, estampida. Alfil, rayo. Torre, cañonazo. Dama, a quemarropa. Rey, llama a la banda.\nCada baja carga un punto; perder una pieza, dos.'),
  (Parte.almas, 'Las piezas evolucionan al matar. Primera baja: se queda con el alma de su víctima y suma sus movimientos. Segunda: además se pone forzudo. Tercera: leyenda, de oro, y su cuchillo alcanza también a quien haya detrás. El alma es siempre la de la última víctima.'),
  (Parte.poderes, 'Con un alma encima, el poder mejora y el alma se gasta. Seis poderes por seis almas: míralos tocando la bala.'),
  (Parte.forja, 'Las bajas dejan materiales: hueso si matas de un golpe, pólvora con poderes, explosiones o rachas, hierro cuando te matan una pieza que no sea un peón. Con tres se forja una pieza nueva: toca los cuatro huecos.'),
  (Parte.forja, 'Turnos seguidos matando son una racha: con dos, una pólvora; con tres, la carga llena.'),
  (Parte.suelo, 'Al cabo de un rato dan las doce: jugada ${Arena.medianoche} en los tableros pequeños, 50 en el grande. Desde entonces el suelo cae, haya bajas o no.'),
  (Parte.barriles, 'Un barril explota si le lanzas el cuchillo o le disparas y alcanza a las ocho casillas de alrededor, también a los tuyos. Donde estaba quedan llamas ${Arena.llamas} jugadas: quien entra se lleva un golpe.'),
  (Parte.barriles, 'Si lo tienes pegado, le das una patada: rueda en línea recta y explota contra lo primero que encuentre. Antes de una explosión verás a quién alcanza; el segundo toque la hace.'),
  (null, 'La carambola: quien aguanta una bala o una explosión sale despedido una casilla. Si tiene algo detrás, el golpe se lo lleva eso, sea de quien sea.'),
  (Parte.suelo, 'En los tableros pequeños, ${Arena.mechaLarga} turnos sin bajas también tiran el suelo. Las casillas agrietadas son las próximas: siempre lo verás venir. Una baja apaga la mecha.'),
];

const _dibujoRegla = {Parte.rey: 'ascenso', Parte.muros: 'barrera', Parte.arsenal: 'guerra_tanque', Parte.ordago: 'ordago', Parte.suelo: 'pozo', Parte.gracia: 'lapida', Parte.leyes: 'redondo', Parte.cosas: 'manzana', Parte.armas: 'pistola', Parte.barriles: 'barril', Parte.almas: 'relicario', Parte.poderes: 'bala', Parte.forja: 'yunque', Parte.maquina: 'trucada'};

/// Lo que quieren decir las marcas del tablero, pintadas como se ven en él.
class _Marcas extends StatelessWidget {
  const _Marcas();
  static const _son = ['Puedes ir ahí', 'Puedes ir, pero te pueden dar', 'Puedes atacar a esa pieza', 'Se recoge al pasar por encima', 'De aquí salió, o aquí llegó, la última jugada'];
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Las marcas del tablero', style: tx(20, color: oro)),
        for (final (n, t) in _son.indexed) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [CustomPaint(size: const Size.square(40), painter: MarcaPintor(n)), const SizedBox(width: 12), Expanded(child: Text(t, style: tx(17)))])),
        Padding(padding: const EdgeInsets.only(top: 12), child: Text('¿Dudas de qué es algo? Tócalo y lo pone debajo del tablero.', style: tx(17, color: cian))),
      ]);
}

/// Las reglas de lo que hay en juego, cada una con su dibujo.
List<Widget> _lasReglas(int partes) => [
      const Padding(padding: EdgeInsets.only(top: 8), child: _Marcas()),
      for (final (x, t) in [...hayParte(partes, Parte.rey) ? _reglasGrande : _reglasRapidas, ..._reglas])
        if (x == null || hayParte(partes, x))
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Dibujo(t.contains(' rey ') && x == Parte.rey ? 'rey' : _dibujoRegla[x] ?? 'peon', 34), const SizedBox(width: 14), Expanded(child: Text(t, style: tx(17)))]),
          ),
    ];

/// Lo que se explica la primera vez que pasa, y solo entonces.
final _pistas = <(bool Function(Arena, int), String)>[
  (_llevo(esForzudo), 'Quien está forzudo aguanta un golpe. Al moverse, empuja a los rivales de al lado.'),
  (_llevo(esLeyenda), '¡Leyenda! Su cuchillo alcanza también a quien haya detrás.'),
  (_llevo((c) => armaDe(c) == Arma.cesta), 'Tienes una cesta. Lánzala: el rival de debajo pierde un turno y tú repites.'),
  ((a, b) => a.tab.contains(barrera), 'Las barreras cortan el paso. Se rompen de un golpe.'),
  (_llevo((c) => armaDe(c) != null && armaDe(c) != Arma.cesta), 'Tienes un arma. Toca la pieza y mira a quién alcanza: ataca sin moverse.'),
  ((a, b) => a.lista(b), 'Carga llena. Toca la bala de abajo y elige quién suelta su poder.'),
  ((a, b) => a.hay(Parte.almas) && _llevo((c) => almaDe(c) != null)(a, b), 'Has robado un alma. Esa pieza se mueve ahora también como su víctima.'),
  ((a, b) => a.recetas(b).isNotEmpty, 'Con tres materiales puedes forjar una pieza o tirar de la máquina. Toca los cuatro huecos de abajo.'),
  ((a, b) => a.cosas.isNotEmpty, 'Lo que hay en el suelo es de quien se pare encima.'),
  ((a, b) => a.hayMecha && a.mecha <= 4, 'La mecha se acaba: las casillas agrietadas van a caer. Una baja la alarga.'),
  ((a, b) => a.hechas > 1, 'Toca una pieza rival para ver hasta dónde llega.'),
  ((a, b) => a.tab.contains(barril), 'Dale a un barril que tengas pegado: rueda hasta que choca y explota allí.'),
  ((a, b) => a.fuegos.isNotEmpty, 'Las llamas duran ${Arena.llamas} jugadas. Quien entra, andando o de un empujón, se quema.'),
  ((a, b) => a.bombas.any((x) => x % 2 != b), 'En lo rojo caen bombas al acabar tu turno. Salva a quien más valga.'),
  ((a, b) => a.minas.any((x) => x % 2 != b), 'Cuidado con esa mina: explota si la pisa alguien tuyo. Tu rey la desactiva.'),
  ((a, b) => a.nubes.isNotEmpty, 'Nube tóxica: quien empieza su turno dentro se marea y no se mueve.'),
];

/// Lo primero de todo, en los primeros combates de la aventura.
final _primeras = <(bool Function(Arena, int), String)>[
  ((a, b) => a.hechas < 2, 'Arrastra una de tus piezas, o tócala: verás adónde puede ir.'),
  ((a, b) => a.jugadas.any((m) => m.$2 >= 0 && m.$2 < a.tab.length && esPieza(a.tab[m.$2]) && bandoDe(a.tab[m.$2]) != b), 'Hay alguien a tu alcance. Lleva tu pieza hasta la suya: ganas cuando no le quede nadie.'),
  ((a, b) => a.amenazadas(b).isNotEmpty, 'Quien lleva una ! puede caer en el próximo turno. Quítalo de ahí, o ataca antes.'),
  ((a, b) => a.hechas > 5, 'Un cuadro es adonde puedes ir. Si lleva una !, ahí te pueden dar. Con marco rojo, atacas.'),
];

/// Y lo primero en el tablero de 8 × 8.
final _primerasGrande = <(bool Function(Arena, int), String)>[
  ((a, b) => a.hechas < 2, 'Toca una pieza y verás adónde llega. Ganas cuando caiga el rey de enfrente.'),
  ((a, b) => a.jaque(b), 'Pueden comerte el rey. Muévelo, tapa el hueco con una barrera o come a quien apunta.'),
  ((a, b) => a.reyDe(b) >= 0 && a.amenazadas(b).contains(a.reyDe(b)), 'Apuntan a tu rey. El chaleco aguanta un golpe; el segundo ya no.'),
  ((a, b) => a.hechas > 5 && a.muros[b] > 0, 'Tienes ${Arena.cuantosMuros} barreras. Están en el arsenal, abajo. Poner una gasta el turno.'),
  ((a, b) => a.colgadas(b).isNotEmpty, 'Quien lleva una ! puede caer gratis en el próximo turno.'),
  ((a, b) => a.hechas > 1 && a.salida[b].isNotEmpty, 'Abajo tienes el arsenal: elige gratis una carta de guerra.'),
  ((a, b) => a.hay(Parte.ordago) && a.hechas >= Envite.desde, 'Si te ves ganando, canta órdago: la partida vale doble, o quien tienes enfrente se retira.'),
];

/// Las partes del juego en los duelos: las sencillas o todas.
int _partesDe(Memoria m) => m.numero('polvora_reglas', 0) == 0 ? Parte.sencillas : Parte.todas;

/// Con otra persona se juega en 8 × 8, salvo que se pida el tablero pequeño.
bool _pequeno(Memoria m) => m.numero('polvora_tablero', 0) == 1;
int _partesDuelo(Memoria m) => _pequeno(m) ? _partesDe(m) : Parte.grande(m.numero('polvora_reglas', 0) == 0 ? 0 : Parte.estrenos.length) | Parte.junta(const [Parte.ordago]);

/// Elegir entre jugar sencillo o con todo y, entre dos, en qué tablero.
class _Reglamento extends StatefulWidget {
  const _Reglamento(this.m, {this.tablero = false, this.alCambiar});
  final Memoria m;
  final bool tablero;
  final VoidCallback? alCambiar;
  @override
  State<_Reglamento> createState() => _ReglamentoState();
}

class _ReglamentoState extends State<_Reglamento> {
  void _pon(String k, int i) {
    setState(() => widget.m.ponNumero(k, i));
    widget.alCambiar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m, n = m.numero('polvora_reglas', 0), grande = widget.tablero && !_pequeno(m);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.tablero) ...[
        _Fila('tablero', const ['8 × 8', 'Pequeño'], _pequeno(m) ? 1 : 0, (i) => _pon('polvora_tablero', i)),
        const SizedBox(height: 10),
      ],
      _Fila('reglas', const ['Sencillo', 'Con todo'], n, (i) => _pon('polvora_reglas', i)),
      const SizedBox(height: 10),
      Text(
        grande
            ? (n == 0 ? 'Ajedrez con barreras, cartas de guerra y órdago. Gana quien se come al rey.' : 'Además: barriles, almas, poderes, máquina, forja y leyes. Gana quien se come al rey.')
            : (n == 0 ? 'Piezas, cuchillos, barriles y armas. Gana quien se lleve dos rondas.' : 'Además: almas, poderes, forja, máquina, leyes, subasta y tienda. A tres rondas.'),
        style: tx(16, color: cian),
      ),
    ]);
  }
}

/// Rojo que se lee sobre la noche.
const _alerta = Color(0xFFFF1F4F);

bool Function(Arena, int) _llevo(bool Function(int) f) => (a, b) => a.tab.any((c) => esPieza(c) && bandoDe(c) == b && f(c));
const _nombresDuo = ['Marfil', 'Medianoche'];

/// Marco propio de Pólvora: fondo de noche y letra que no crece hasta romper el tablero.
class _Marco extends StatelessWidget {
  const _Marco({required this.titulo, required this.child, this.extra, this.lugar = 0, this.partes, this.ayuda, this.vuelve = true});

  /// Si hay flecha para volver.
  final bool vuelve;
  final String titulo;
  final int lugar;

  /// Las partes que hay en juego, para explicar solo esas. Sin nada, las del tablero grande.
  final int? partes;

  /// Lo que se explica en vez de las reglas del tablero.
  final List<Widget>? ayuda;
  final Widget child;
  final Widget? extra;
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Scaffold(
          backgroundColor: lugares[lugar].cielo,
          body: CustomPaint(
            painter: Noche(lugar),
            child: SafeArea(
              child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(children: [
                  Row(children: [
                    if (!vuelve) const SizedBox(width: 48) else IconButton(tooltip: 'Volver', onPressed: () => Navigator.maybePop(context), icon: const Dibujo('atras', 26)),
                    Expanded(child: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: tx(20))),
                    ?extra,
                    IconButton(tooltip: 'Cómo se juega', onPressed: () => _hoja(context, 'Cómo se juega', ayuda ?? _lasReglas(partes ?? Parte.grande(99))), icon: const Dibujo('ayuda', 24)),
                  ]),
                  Expanded(child: child),
                ]),
              ),
            ),
          ),
          ),
        ),
      );
}

Future<void> _hoja(BuildContext context, String titulo, List<Widget> l) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(titulo, style: tx(26, color: oro)),
            ...l,
            const SizedBox(height: 20),
            BotonNoche('Entendido', () => Navigator.pop(x), key: const ValueKey('entendido')),
          ]),
        ),
      ),
    );

/// Qué hacer con una partida a medias: seguirla, empezar otra o nada.
Future<bool?> _preguntaSeguir(BuildContext context, Partida antes) => showModalBottomSheet<bool>(
      context: context,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Tienes una partida a medias', style: tx(22, color: oro)),
              const SizedBox(height: 6),
              Text(antes.grande ? 'Lleváis ${antes.arena.hechas} jugadas.' : antes.duelo ? 'Vais ${antes.victorias[0]} a ${antes.victorias[1]}.' : 'Tablero ${antes.ronda + 1} de ${tableros.length}, dificultad ${dificultades[antes.nivel].toLowerCase()}.', style: tx(17)),
              if (cuentaDejarla(antes) && antes.arena.ganador == null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Si empiezas otra, esta cuenta como perdida${antes.cartasGanadas == 0 ? '' : ' y se van tus cartas'}.', style: tx(17, color: _alerta))),
              const SizedBox(height: 16),
              BotonNoche('Seguir', () => Navigator.pop(x, true), key: const ValueKey('seguir')),
              const SizedBox(height: 10),
              BotonNoche('Empezar de cero', () => Navigator.pop(x, false), key: const ValueKey('de_cero'), color: violeta),
            ]),
          ),
        ),
      ),
    );

class _Caja extends StatelessWidget {
  const _Caja({super.key, required this.child, this.borde = const Color(0xFF5A5480), this.margen = 10});
  final Widget child;
  final Color borde;
  final double margen;
  @override
  Widget build(BuildContext context) => Container(padding: EdgeInsets.all(margen + 4), decoration: tela(filo: borde), child: child);
}

// ---------------------------------------------------------------- Partida

Jugada _calcula((Arena, Cabeza) x) => piensa(x.$1, x.$2, Random());

class PolvoraJuego extends StatefulWidget {
  const PolvoraJuego({super.key, required this.partida, required this.memoria, required this.clave, this.red});
  final Partida partida;
  final Memoria memoria;
  final String clave;

  /// El duelo con otro móvil, si lo es. Entonces todo se pide a la red y se cumple cuando vuelve.
  final Duelo? red;

  /// En las pruebas se piensa en el mismo hilo.
  static bool enHilo = true;

  /// Y las animaciones que no acaban, paradas.
  static bool quieto = false;
  @override
  State<PolvoraJuego> createState() => _PolvoraJuegoState();
}

class _PolvoraJuegoState extends State<PolvoraJuego> with TickerProviderStateMixin {
  late Partida p = widget.partida;
  Duelo? get red => widget.red;

  /// El bando que se ve abajo.
  int get yo => red?.lado ?? 0;

  /// Dos personas con el móvil en medio: la de enfrente lo ve todo del revés.
  bool get cara => p.personas == 2 && red == null;
  bool _mio(int b) => red == null ? p.persona(b) : b == yo;

  /// Casilla de las reglas a casilla de la pantalla, y al revés: girar dos veces no hace nada.
  int _g(int i) => yo == 0 || i < 0 || i >= p.arena.tab.length ? i : p.arena.tab.length - 1 - i;

  /// Lo que se dibuja. Mientras se colocan, la banda del otro no se enseña.
  Arena _ve(Arena a) {
    if (red != null && p.fase == Fase.coloca) {
      a = a.copia();
      for (var i = 0; i < a.tab.length; i++) {
        if (esPieza(a.tab[i]) && bandoDe(a.tab[i]) != yo) a.tab[i] = 0;
      }
    }
    return yo == 0 ? a : a.vuelta();
  }

  late final int _vez;
  bool _atiende = false, _sellado = false, _suSobre = false, _quiere = false, _quiero = false;

  late final Escena escena = Escena(this)..velocidad = _rapido ? 2 : 1;
  late bool _rapido = widget.memoria.numero('polvora_rapido', 0) == 1;

  /// Lo que se ve. Durante una animación va una jugada por detrás de `p.arena`.
  late Arena vista = p.arena;

  /// Pieza elegida: casilla, o `-1 - n` para el refuerzo n.
  int? sel;
  Jugada? ultima;
  bool ocupada = false, _cartel = false, _conPoder = false;

  /// Lo que se va a forjar, mientras se elige dónde.
  Receta? _forja;

  /// Eligiendo quién tira de la máquina.
  bool _palanca = false;

  /// Eligiendo dónde va una barrera.
  bool _tapia = false;

  /// La carta de guerra que se va a usar, mientras se elige dónde.
  Ataque? _ataque;

  /// Adónde no conviene ir: después te comen el rey. La primera vez se avisa y la segunda se hace.
  Set<int> _mortales = {};
  int? _seguro;

  /// Lo que desataría cada destino: una explosión, un empujón o una carambola.
  Map<int, Traca> _cadenas = {};
  bool _jaque = false;

  /// Contra el móvil en el tablero grande: el nivel sube y baja contigo.
  bool get _solo => p.grande && p.personas == 1 && red == null && _socia == null;

  /// La máquina, si se juega a medias con ella.
  late final _Socia? _socia = esCentauro(p) ? _Socia(widget.memoria) : null;

  /// La moviola: cómo estaba todo antes de tu última jugada, y cuántas veces se puede volver.
  final _cinta = <_Toma>[];
  late int _moviola = p.grande ? 3 : 2;
  bool get _deshace => p.combate != null || _solo && p.ordago == Ordago.libre;
  bool _repasando = false;

  /// Lo que se acaba de descubrir. Se queda en pantalla hasta el siguiente toque.
  List<Hazana> _nuevos = [];

  late final _cuaderno = Cuaderno(widget.memoria);
  final _reloj = Stopwatch()..start();
  bool _apuntado = false;
  String get _donde => _socia != null ? '8 × 8 a medias con la máquina' : p.combate?.nombre ?? (p.grande ? (red != null ? '8 × 8 en dos móviles' : p.personas == 2 ? '8 × 8 en un móvil' : '8 × 8 contra el móvil') : null) ?? (red != null ? 'Duelo en dos móviles' : p.personas == 2 ? 'Duelo en un móvil' : p.duelo ? 'Duelo contra la app' : 'Asalto');

  /// La pieza rival que se está mirando y las casillas a las que llega.
  int? _mirada;
  Set<int> _alcance = {};
  String? _pista;
  List<Jugada> _posibles = [];
  Map<int, bool> _destinos = {};
  Set<int> _avisos = {};

  /// Los rivales que puedes cazar gratis: sudan.
  Set<int> _apurados = {};

  @override
  void initState() {
    super.initState();
    _vez = red?.vez ?? 0;
    escena.nombra = (c) => p.quienEs(c)?.nombre ?? '';
    if (p.fase == Fase.juega && p.arena.ganador != null) red == null && p.combate == null ? _cierra() : _cartel = true;
    _entra();
    if (p.fase == Fase.coloca || p.arena.hechas == 0) _cuaderno.empieza(_donde);
    red?.addListener(_mira);
    WidgetsBinding.instance.addPostFrameCallback((_) => _mira());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    escena.vive(!PolvoraJuego.quieto && !MediaQuery.disableAnimationsOf(context));
  }

  // ------------------------------------------------------------ Con otro móvil

  /// Cumple en orden lo que ha llegado, esperando a que acabe cada animación.
  Future<void> _mira() async {
    final d = red;
    if (d == null || _atiende || !mounted) return;
    _atiende = true;
    while (mounted && d.vez == _vez && d.cola.isNotEmpty) {
      final (b, o) = d.cola.removeFirst();
      await _cumple(b, o);
    }
    _atiende = false;
    if (mounted) setState(() {});
  }

  Future<void> _cumple(int b, Orden o) async {
    switch (o) {
      case ['sellado']:
        if (b != yo) toque('tope');
        setState(() => b == yo ? _sellado = true : _suSobre = true);
      case ['quiere']:
        setState(() => b == yo ? _quiero = true : _quiere = true);
      case ['mueve', final int d, final int h]:
        await _juega((d, h));
      case ['ordago' || 'acepta' || 'retira']:
        p.hace(b, o);
        p.quien = yo;
        _trasOrdago();
      default:
        final antes = p.fase;
        setState(() {
          p.hace(b, o);
          p.quien = yo;
          if (p.fase != antes) _cambiaFase();
          if (o.first == 'cambia') escena.pon(_ve(p.arena));
        });
    }
  }

  void _cambiaFase() {
    red!.acabado = p.fase == Fase.fin;
    _sellado = _suSobre = _cartel = ocupada = false;
    if (p.fase == Fase.juega) return p.grande ? _entra() : _fuego();
    ultima = null;
    escena.nuevaRonda();
    _entra();
  }

  /// Todo lo que se toca fuera del tablero pasa por aquí.
  void _haz(Orden o) {
    if (red case final d?) return d.pide(o);
    if (p.vale(p.quien, o)) p.hace(p.quien, o);
    _guarda();
  }

  bool get _espero => red != null && p.listos[yo];

  @override
  void dispose() {
    red?.removeListener(_mira);
    if (!_apuntado && p.fase != Fase.fin) _cuaderno.acaba(_donde, null, _reloj.elapsed);
    escena.dispose();
    super.dispose();
  }

  void _guarda() => red != null ? null : widget.memoria.guarda(widget.clave, p.fase == Fase.fin ? null : jsonEncode(p.aJson()));

  /// Empieza a mostrar la fase en la que está la partida.
  void _entra() {
    // En los primeros combates no hay nada que colocar: se empieza ya.
    if (p.fase == Fase.coloca && p.combate != null && !p.arena.hay(Parte.suelo)) p.listo();
    vista = p.arena;
    escena.pon(_ve(p.arena));
    _guarda();
    if (p.fase == Fase.coloca && p.esJefe) WidgetsBinding.instance.addPostFrameCallback((_) => _seBusca());
    _prepara();
  }

  void _musica() {
    final a = p.arena, tenso = p.fase == Fase.juega && (p.esJefe || min(a.cuantas(0), a.cuantas(1)) <= 3);
    Sonido.musica(tenso ? 'lucha' : 'musica');
  }

  void _prepara() {
    _musica();
    _conPoder = false;
    _elige(null);
    if (p.fase != Fase.juega || p.arena.ganador != null) return;
    if (p.ordago == Ordago.cantado) {
      // Nadie mueve hasta que se conteste.
      ocupada = true;
      if (!p.persona(1 - p.canta)) unawaited(_contestaApp());
      return;
    }
    _posibles = p.arena.jugadas;
    final b = p.arena.turno;
    _jaque = p.grande && _mio(b) && p.arena.jaque(b);
    _avisos = !_mio(b) ? {} : p.grande ? {...p.arena.colgadas(b)..remove(p.arena.reyDe(b)), if (_jaque) p.arena.reyDe(b)} : p.arena.amenazadas(b);
    _apurados = _mio(b) && p.grande ? (p.arena.colgadas(1 - b)..remove(p.arena.reyDe(1 - b))) : {};
    if (!p.persona(p.arena.turno)) {
      unawaited(_app());
    } else if (_mio(p.arena.turno) && _posibles.first == pasar) {
      unawaited(_pasa());
    } else if (_mio(p.arena.turno) && !cara) {
      _ensena();
      _socia?.turno(p.arena, p.tino);
    }
  }

  /// Una pista por turno, y cada una solo una vez en la vida.
  void _ensena() {
    if (p.arena.meta case final x?) {
      // En una misión, lo primero es saber a qué se viene.
      if (p.arena.hechas == 0) _pista = x.que.texto;
      return;
    }
    // Al empezar a medias, lo que importa es el botón de las ideas.
    if (_socia != null && p.arena.hechas == 0) return;
    if (p.tropas?[1] case final x? when p.arena.hechas == 0 && _solo) {
      // El móvil saca el ejército que casa con sus cartas, y lo dice.
      _pista = switch (Duo.de(p.cartuchos[1]).lastOrNull) { final d? => 'Enfrente, ${x.nombre} con ${d.nombre}: ${d.texto[0].toLowerCase()}${d.texto.substring(1)}', null => 'Enfrente, ${x.nombre}. Toca su nombre para ver sus ventajas.' };
      return;
    }
    if (p.combate != null || p.grande) {
      final k = p.grande ? 'polvora_primeras_g' : 'polvora_primeras', ya = widget.memoria.numero(k, 0);
      for (final (n, (toca, t)) in (p.grande ? _primerasGrande : _primeras).indexed) {
        if (ya & 1 << n != 0 || !toca(p.arena, yo)) continue;
        widget.memoria.ponNumero(k, ya | 1 << n);
        _pista = t;
        return;
      }
    }
    final vistas = widget.memoria.numero('polvora_pistas', 0);
    for (final (n, (toca, t)) in _pistas.indexed) {
      if (vistas & 1 << n != 0 || !toca(p.arena, yo)) continue;
      widget.memoria.ponNumero('polvora_pistas', vistas | 1 << n);
      _pista = t;
      return;
    }
  }

  Future<void> _pasa() async {
    ocupada = true;
    escena.letrero((p.arena.ancho - 1) / 2, (p.arena.alto - 1) / 2, 'Sin jugadas', hueso);
    await escena.espera(900);
    if (mounted) await _manda(pasar);
  }

  Future<void> _app() async {
    ocupada = true;
    await null;
    if (!mounted) return;
    if (p.cantaApp) return _envida(1, const ['ordago']);
    final r = Stopwatch()..start(), datos = (p.arena, p.cabeza);
    final m = PolvoraJuego.enHilo ? await compute(_calcula, datos) : _calcula(datos);
    if (!mounted) return;
    // Un respiro para que se vea qué has hecho tú antes de su respuesta.
    final falta = 380 - r.elapsedMilliseconds;
    if (falta > 0) await escena.espera(falta);
    if (mounted) await _juega(m);
  }

  /// Una jugada de quien tiene este móvil.
  Future<void> _manda(Jugada m) async {
    if (red == null) return _juega(m);
    red!.pide(['mueve', m.$1, m.$2]);
  }

  // ------------------------------------------------------------ El órdago

  bool get _puedoCantar => !ocupada && _mio(p.arena.turno) && p.puedeCantar(p.arena.turno);

  Future<void> _pideOrdago() async {
    toque('palanca');
    final b = p.arena.turno, si = await _confirmaOrdago(context, _nombre(1 - b).replaceFirst('El ', 'el '));
    if (si == true && mounted && _puedoCantar) _envida(b, const ['ordago']);
  }

  /// Es tu turno y no tienes nada a medio elegir.
  bool get _libre => !ocupada && p.fase == Fase.juega && _mio(p.arena.turno) && sel == null && _mirada == null && _seguro == null && !_conPoder && !_palanca && !_tapia && _forja == null && _ataque == null;

  // ------------------------------------------------------------ A medias con la máquina

  bool get _conIdeas => _libre && (_socia?.pide ?? false);

  Future<void> _pideIdeas() async {
    toque('papel');
    final f = _socia!.pregunta();
    setState(() {});
    await f;
    if (mounted) setState(() {});
  }

  void _miraIdea(int? n) {
    toque('paso');
    setState(() => _socia!.mira = n);
  }

  /// Las tres ideas con su número o, al mirar una, ella y la respuesta en rojo.
  List<(Jugada, Color, String)> get _flechas {
    final s = _socia, l = s?.dice?.ideas;
    if (!_conIdeas || l == null) return const [];
    return switch (s!.mira) {
      final n? => [(l[n].jugada, hueso, '${n + 1}'), if (l[n].contesta case final r?) _Ideas.duele(p.arena, l[n]) ? (r, sangre, '!') : (r, cian, '·')],
      _ => [for (final (n, x) in l.indexed) (x.jugada, hueso, '${n + 1}')],
    };
  }

  /// Cantar, aceptar o retirarse.
  void _envida(int b, Orden o) {
    if (red case final d?) return d.pide(o);
    if (!p.vale(b, o)) return;
    p.hace(b, o);
    _trasOrdago();
  }

  Future<void> _contestaApp() async {
    await escena.espera(1100);
    if (mounted && p.ordago == Ordago.cantado) _envida(1 - p.canta, [p.aceptaApp ? 'acepta' : 'retira']);
  }

  void _trasOrdago() {
    escena.cuenta.value = null;
    golpe(p.ordago == Ordago.cantado ? 'campana' : 'gordo');
    if (p.retirado case final r?) {
      _apuntado = true;
      _cuaderno.acaba(_donde, _mio(1 - r), _reloj.elapsed);
      Sonido.toca(_mio(1 - r) ? 'gana8' : 'pierde8');
    }
    setState(() {
      vista = p.arena;
      _nuevos = [];
      ocupada = p.retirado != null;
      _cartel = p.retirado != null;
      _prepara();
    });
    _guarda();
  }

  Widget _cartelOrdago() {
    final el = 1 - p.canta, contesta = _mio(el);
    return _CartelOrdago(
      titulo: cara ? '¡Órdago de ${_nombre(p.canta)}!' : contesta ? '¡${_nombre(p.canta)} canta órdago!' : '¡Órdago!',
      pierde: '${cara ? '${_nombre(el)}, si' : 'Si'} aceptas, vale dos. Si no, pierdes una${_solo ? ' y sigue tu racha' : ''}.',
      espera: contesta ? null : '${_nombre(el)} se lo está pensando…',
      responde: (si) => _envida(el, [si ? 'acepta' : 'retira']),
    );
  }

  Future<void> _juega(Jugada m) async {
    if (esEscoge(m)) {
      // Elegir carta no es una jugada: no se mueve nadie ni se puede deshacer.
      p.aplica(m);
      toque('premio8');
      setState(() {
        vista = p.arena;
        ocupada = false;
        _entra();
      });
      return;
    }
    if (red == null && p.personas == 1 && m != pasar) {
      if (p.arena.turno == 0) {
        _cinta.add(_Toma(jsonEncode(p.aJson()), m));
      } else {
        _cinta.lastOrNull?.respuestas.add(m);
      }
    }
    final antes = p.arena, ev = <Evento>[], quien = antes.turno, fin = p.aplica(m, ev);
    final nuevos = _mio(quien) ? _halla(widget.memoria, hazanas(antes, m, ev, fin, quien)) : const <Hazana>[];
    if (_mio(quien)) {
      _cuaderno.mueve(DateTime.now());
      _socia?.hecha(m);
    }
    _guarda();
    setState(() {
      ocupada = true;
      sel = null;
      _conPoder = false;
      _destinos = {};
      _avisos = {};
      _apurados = {};
      _forja = null;
      _palanca = _tapia = _jaque = false;
      _ataque = null;
      _seguro = null;
      _cadenas = {};
      _mirada = null;
      _alcance = {};
      _pista = null;
      ultima = m.$1 >= forja ? (m.$2, m.$2) : esPoder(m) ? (m.$1 - poder, m.$2) : m.$1 >= 0 && m != pasar ? m : (m == pasar ? null : (m.$2, m.$2));
    });
    // En un móvil para dos no hay récord: no se sabe de quién sería.
    final suma = cuentaGolpe(ev, quien, fin.ganador), total = suma.fold(0, (x, y) => x + y), mejor = widget.memoria.numero('polvora_golpe', 0), cuentaMia = _mio(quien) && !cara && suma.length > 1;
    if (cuentaMia && total > mejor) widget.memoria.ponNumero('polvora_golpe', total);
    await escena.representa(yo == 0 ? ev : fin.sucesosVueltos(ev), _ve(fin), quien, record: cuentaMia && mejor > 0 ? mejor : null);
    if (!mounted) return;
    vista = fin;
    if (nuevos.isNotEmpty) {
      _nuevos = [..._nuevos, ...nuevos];
      golpe('gordo');
    }
    if (fin.ganador case final g?) {
      _apuntado = true;
      _cuaderno.acaba(_donde, _mio(g), _reloj.elapsed);
      Sonido.toca(_mio(g) ? 'gana8' : 'pierde8');
      setState(() => _cartel = true);
      return;
    }
    setState(() {
      ocupada = _sellado = _suSobre = false;
      _prepara();
    });
  }

  /// Otra igual. Contra el móvil, si se viene de ganar, antes se elige carta.
  Future<void> _siguiente() async {
    final q = _solo
        ? await siguienteGrande(context, widget.memoria)
        : _socia != null ? partidaCentauro(widget.memoria) : p.grande ? (Partida.grande(personas: 2, partes: p.partes)..marcador = _cuentaDeHoy(p)) : p.duelo ? Partida.duelo(personas: p.personas, nivel: p.nivel, partes: p.partes) : Partida.asalto(nivel: p.nivel);
    if (q == null || !mounted) return;
    unawaited(Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => PolvoraJuego(partida: q, memoria: widget.memoria, clave: widget.clave))));
  }

  /// El nivel de antes y el de ahora, para contarlo al acabar.
  (int, int)? _cambio;

  void _cierra() {
    final g = p.arena.ganador!;
    if (_solo && p.fase == Fase.juega) {
      _cambio = apuntaGrande(widget.memoria, p);
    } else if (_socia != null && p.fase == Fase.juega) {
      _cambio = apuntaCentauro(widget.memoria, p);
    }
    p.cierra();
    if (!p.duelo && p.combate == null && g == 0) widget.memoria.gana('polvora', p.nivel, p.ronda + 1);
    if (p.duelo && p.personas == 1 && p.fase == Fase.fin) widget.memoria.ponNumero(g == 0 ? 'polvora_v' : 'polvora_d', widget.memoria.numero(g == 0 ? 'polvora_v' : 'polvora_d', 0) + 1);
  }

  /// Vuelve a justo antes de tu última jugada, o de la número `n`.
  void _rebobina([int? n]) {
    if (_cinta.isEmpty || _moviola == 0 || ocupada && !_cartel) return;
    toque('rodillo');
    _cuaderno.vuelveAtras(_donde);
    setState(() {
      _moviola--;
      final i = n ?? _cinta.length - 1;
      p = Partida.deJson(jsonDecode(_cinta[i].antes) as Map<String, dynamic>);
      _cinta.length = i;
      _nuevos = [];
      _cartel = ocupada = _apuntado = false;
      ultima = null;
      _entra();
    });
    escena.letrero((p.arena.ancho - 1) / 2, (p.arena.alto - 1) / 2, '¡MOVIOLA!', cian);
  }

  /// Busca la jugada que más costó y la enseña, con lo que había en su lugar.
  Future<void> _verTropiezo() async {
    if (_repasando) return;
    toque('rodillo');
    setState(() => _repasando = true);
    // Para que se vea el botón antes de ponerse a pensar.
    await Future<void>.delayed(Duration.zero);
    final desde = max(0, _cinta.length - 12);
    final l = [for (final x in _cinta.skip(desde)) (Partida.deJson(jsonDecode(x.antes) as Map<String, dynamic>).arena, x.jugada)];
    final r = PolvoraJuego.enHilo ? await compute(_repasa, (l, p.arena)) : _repasa((l, p.arena));
    if (!mounted) return;
    setState(() => _repasando = false);
    if (r == null) {
      return _hoja(context, 'Nada que reprocharte', [Text('No hay una jugada que lo cambiara todo: os han ido comiendo el terreno. Prueba a cambiar alguna pieza por otra al principio, o a ir a por quien más pega.', style: tx(19))]);
    }
    final n = desde + r.n;
    final vuelve = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (_) => _Repaso(p: Partida.deJson(jsonDecode(_cinta[n].antes) as Map<String, dynamic>), r: r, respuestas: [..._cinta[n].respuestas, if (n + 1 < _cinta.length) ...[_cinta[n + 1].jugada, ..._cinta[n + 1].respuestas]], vuelve: _deshace && _moviola > 0),
    );
    if (vuelve == true && mounted) _rebobina(n);
  }

  void _trasCartel() {
    toque('paso');
    if (red != null) return _haz(['listo']);
    if (p.combate != null) {
      _cierra();
      _guarda();
      return Navigator.pop(context, p);
    }
    setState(() {
      _cierra();
      _cartel = false;
      ocupada = false;
      ultima = null;
      _nuevos = [];
      _apuntado = false;
      _cinta.clear();
      escena.nuevaRonda();
      _entra();
    });
  }

  void _elige(int? i) {
    _forja = null;
    _palanca = _tapia = false;
    _ataque = null;
    _mirada = null;
    _alcance = {};
    _pista = null;
    sel = i;
    _destinos = {};
    _mortales = {};
    _cadenas = {};
    _seguro = null;
    if (i == null) return;
    // El riesgo se calcula sin mirar la suerte: aquí tampoco se hace trampa.
    final a = p.arena.copia()..ciega = true;
    for (final m in _posibles) {
      if (m.$1 != (_conPoder ? poder + i : i)) continue;
      _prueba(a, m);
    }
  }

  /// Con esa jugada, y sea del tipo que sea, después te pueden comer el rey.
  bool _expone(Arena n, int b) => p.grande && (n.ganador == 1 - b || n.ganador == null && n.turno != b && n.jaque(b));

  /// Apunta adónde se puede ir, y si allí corre peligro quien va o el rey.
  void _prueba(Arena a, Jugada m) {
    final n = a.juega(m), b = p.arena.turno;
    if (_expone(n, b)) _mortales.add(m.$2);
    if (!esMuro(m)) _ata(a, m);
    _destinos[m.$2] = _mortales.contains(m.$2) || (_cadenas[m.$2]?.mias ?? 0) > 0 || !esMuro(m) && n.ganador == null && n.amenazadas(b).contains(m.$2);
  }

  void _ata(Arena a, Jugada m) {
    if (a.cadena(m) case final x?) _cadenas[m.$2] = x;
  }

  /// Una explosión o una baja propia se enseñan antes: el primer toque la dibuja y el segundo la hace.
  bool _avisa(int i) => switch (_cadenas[i]) { final x? => x.explota || x.mias > 0, _ => false };

  void _pideMuro(int b) {
    if (ocupada || p.fase != Fase.juega || p.arena.turno != b || !_mio(b)) return;
    if (p.arena.muros[b] == 0) {
      return unawaited(_hoja(context, 'Barreras', [const SizedBox(height: 8), Text('Ya has levantado las ${Arena.cuantosMuros} de esta partida.', style: tx(18))]));
    }
    toque('palanca');
    setState(() {
      final abre = !_tapia;
      _conPoder = false;
      _elige(null);
      if (!abre) return;
      _tapia = true;
      final a = p.arena.copia()..ciega = true;
      for (final i in p.arena.solares(b)) {
        // Sin jaque, una barrera nunca pone en peligro al rey.
        _jaque ? _prueba(a, (muro, i)) : _destinos[i] = false;
      }
    });
  }

  /// El arsenal se puede mirar siempre; usarlo, solo en tu turno.
  Future<void> _pideArsenal(int b) async {
    if (ocupada) return;
    if (_ataque != null || _tapia) {
      toque('palanca');
      return setState(() => _elige(null));
    }
    toque('palanca');
    final mia = p.fase == Fase.juega && p.arena.turno == b && _mio(b), x = await _abreArsenal(context, p.arena, b, _nombre(b), mia);
    if (x == null || !mounted || ocupada || p.arena.turno != b) return;
    if (x.elige case final e?) return _manda((escoge + e.index, 0));
    if (x.usa == null) return _pideMuro(b);
    setState(() {
      _conPoder = false;
      _elige(null);
      _apunta(x.usa!);
    });
  }

  void _apunta(Ataque x) {
    _ataque = x;
    final a = p.arena.copia()..ciega = true, b = a.turno;
    for (final i in a.blancosDe(x, b)) {
      final m = (guerra + x.index, i);
      _ata(a, m);
      if (_expone(a.juega(m), b)) _mortales.add(i);
      _destinos[i] = _mortales.contains(i) || (_cadenas[i]?.mias ?? 0) > 0;
    }
  }

  /// `vista`: la cadena ya se ha enseñado bajo el dedo, al arrastrar.
  void _toca(int i, {bool vista = false}) {
    if (!ocupada) escena.cuenta.value = null;
    if (_nuevos.isNotEmpty && !_cartel) setState(() => _nuevos = []);
    if (ocupada) {
      escena.prisa = 4;
      return;
    }
    if (p.fase == Fase.coloca) {
      if (_espero) return;
      setState(() {
        if (sel case final s?) {
          if (red != null) {
            if (s != i) toque('paso');
            if (s != i) _haz(['cambia', s, i]);
          } else if (s != i && p.intercambia(s, i)) {
            toque('paso');
            escena.pon(_ve(p.arena));
            _guarda();
          }
          sel = null;
        } else if (esPieza(p.arena.tab[i]) && bandoDe(p.arena.tab[i]) == p.quien) {
          toque('paso');
          sel = i;
        }
      });
      return;
    }
    if (!_mio(p.arena.turno)) return;
    if ((_mortales.contains(i) || !vista && _avisa(i)) && _destinos.containsKey(i) && _seguro != i) {
      toque('tope');
      return setState(() {
        _pista = null;
        _seguro = i;
      });
    }
    if (_tapia && _destinos.containsKey(i)) {
      unawaited(_manda((muro, i)));
      return;
    }
    if (_ataque case final x? when _destinos.containsKey(i)) {
      unawaited(_manda((guerra + x.index, i)));
      return;
    }
    if (_forja case final x? when _destinos.containsKey(i)) {
      unawaited(_manda((forja + x.index, i)));
      return;
    }
    final c = p.arena.tab[i];
    if (_palanca && esPieza(c) && bandoDe(c) == p.arena.turno) {
      unawaited(_manda((tirada + i, i)));
      return;
    }
    if (sel != null && _destinos.containsKey(i)) {
      unawaited(_manda((_conPoder ? poder + sel! : sel!, i)));
    } else {
      final antes = _mirada, suya = esPieza(c) && bandoDe(c) != p.arena.turno, algo = suya || _queEs(i) != null;
      setState(() {
        _elige(esPieza(c) && !suya && sel != i ? i : null);
        if (algo && antes != i) {
          _pista = null;
          final l = <Jugada>[];
          if (suya) p.arena.deCasilla(i, l);
          _mirada = i;
          _alcance = {for (final m in l) m.$2};
        }
      });
      if (sel != null || _mirada != null) toque('paso');
    }
  }

  /// El dedo coge una pieza: es lo mismo que elegirla.
  bool _coge(int i) {
    final c = p.arena.tab[i], tuya = esPieza(c);
    if (ocupada || _cartel || !tuya || _forja != null || _palanca || _tapia || _ataque != null) return false;
    if (p.fase == Fase.coloca) {
      if (_espero || bandoDe(c) != p.quien) return false;
      setState(() => sel = i);
      return true;
    }
    if (p.fase != Fase.juega || bandoDe(c) != p.arena.turno || !_mio(p.arena.turno)) return false;
    setState(() {
      _nuevos = [];
      if (sel != i) _elige(i);
    });
    return true;
  }

  /// Y la suelta: si ahí se puede, es lo mismo que tocar la casilla. Si no, vuelve a su sitio y sigue elegida.
  void _suelta(int i, int j) {
    final coloca = p.fase == Fase.coloca, va = j >= 0 && j != i && (coloca || _destinos.containsKey(j));
    escena.deja(va: va && !coloca);
    if (va) return _toca(j, vista: true);
    if (coloca) setState(() => sel = null);
    if (j != i) toque('tope');
  }

  void _refuerzo(int b, int n) {
    if (ocupada || p.fase != Fase.juega || p.arena.turno != b || !_mio(b)) return;
    toque('paso');
    setState(() {
      _conPoder = false;
      _elige(sel == -1 - n ? null : -1 - n);
    });
  }

  void _pidePoder(int b) {
    if (ocupada || p.fase != Fase.juega || p.arena.turno != b || !_mio(b)) return;
    if (!p.arena.lista(b)) {
      unawaited(_hoja(context, 'Poderes', [
        Text('Se cargan con ${Arena.cargaLlena} puntos: una baja da uno y perder una pieza, dos.', style: tx(17)),
        for (final f in Ficha.values) _LineaPoder(f, b),
        const SizedBox(height: 18),
        Text('Y con un alma encima, el poder mejora:', style: tx(20, color: oro)),
        for (final f in Ficha.values) _LineaMejora(f),
      ]));
      return;
    }
    toque('palanca');
    setState(() {
      _conPoder = !_conPoder;
      _elige(null);
    });
  }

  /// El libro de la forja. Se puede mirar siempre; forjar, solo en tu turno.
  Future<void> _libro(int b) async {
    if (ocupada) return;
    final mia = p.fase == Fase.juega && p.arena.turno == b && _mio(b);
    toque('palanca');
    final x = await _abreForja(context, p.arena, b, _nombre(b), mia);
    if (x == null || !mounted || ocupada || p.arena.turno != b) return;
    setState(() {
      _conPoder = false;
      _elige(null);
      _forja = x.receta;
      _palanca = x.receta == null;
      if (x.receta case final f?) {
        final a = p.arena.copia()..ciega = true;
        for (final m in _posibles) {
          if (m.$1 != forja + f.index) continue;
          if (_expone(a.juega(m), b)) _mortales.add(m.$2);
          if (f.crea == null) _ata(p.arena, m);
          _destinos[m.$2] = _mortales.contains(m.$2);
        }
      }
    });
  }

  void _listo() {
    toque('palanca');
    if (red != null) {
      setState(() => sel = null);
      return _haz(['listo']);
    }
    setState(() {
      sel = null;
      p.listo();
      _guarda();
      _prepara();
    });
    if (p.fase == Fase.juega) _fuego();
  }

  void _fuego() {
    if (red != null) _entra();
    escena.letrero((p.arena.ancho - 1) / 2, (p.arena.alto - 1) / 2, '¡A POR ELLOS!', oro);
    golpe('tajo');
  }

  Future<void> _seBusca() async {
    if (!mounted) return;
    final j = p.jefe;
    golpe('bum');
    await showDialog<void>(
      context: context,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 0),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            builder: (_, k, w) => Transform.rotate(angle: -.03 - k * .3, child: Transform.scale(scale: 1 + k * .8, child: w)),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: marca(hueso, filo: violeta),
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('SE BUSCA', style: tx(38, color: azul)),
                  Dibujo(j.ejercito.last.name, 110, bando: 1),
                  Text(j.nombre, style: tx(28, color: noche)),
                  Text('«${j.frase}»', textAlign: TextAlign.center, style: tx(17, color: azul)),
                  const SizedBox(height: 10),
                  for (final c in p.cartuchos[1]) Padding(padding: const EdgeInsets.only(top: 8), child: _Linea(c, color: noche, ajeno: true)),
                  const SizedBox(height: 16),
                  BotonNoche('Que venga', () => Navigator.pop(x), key: const ValueKey('que_venga'), color: sangre),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _nombre(int b) => red != null ? (b == yo ? 'Tú' : red!.rival) : p.personas == 2 ? _nombresDuo[b] : (b == 0 ? 'Tú' : (p.esJefe ? p.jefe.nombre : p.combate != null ? 'Rival' : _socia != null ? 'El rival' : p.grande ? 'El móvil' : 'La app'));

  /// La cadena como se ve desde este lado del tablero.
  Traca _vuelta(Traca x) => (caen: {for (final i in x.caen) _g(i)}, van: [for (final (a, b) in x.van) (_g(a), _g(b))], onda: {for (final i in x.onda) _g(i)}, explota: x.explota, suyas: x.suyas, mias: x.mias);

  static String _cuenta(Traca x) => switch ((x.suyas, x.mias)) {
        (0, 0) => 'No cae nadie',
        (final s, 0) => s == 1 ? 'Cae un rival' : 'Caen $s rivales',
        (0, final m) => m == 1 ? 'Cae una pieza tuya' : 'Caen $m piezas tuyas',
        (final s, final m) => 'Caen $s ${s == 1 ? 'rival' : 'rivales'} y $m ${m == 1 ? 'tuya' : 'tuyas'}',
      };

  String get _estado {
    final a = p.arena;
    if (red != null && p.fase == Fase.coloca) return _espero ? 'Tu banda está lista' : (p.listos[1 - yo] ? '${red!.rival} ya está. Te espera' : 'Colócate: ${red!.rival} no lo ve');
    if (p.fase == Fase.coloca) return p.personas == 2 ? '${_nombre(p.quien)}: cambia de sitio lo que quieras' : 'Arrastra tus piezas para cambiarlas de sitio';
    if (a.ganador != null) return '';
    if (!_mio(vista.turno)) return '${_nombre(p.personas == 2 && red == null ? vista.turno : 1 - yo)} afila el cuchillo…';
    if (ocupada) return '';
    if (_seguro case final i?) return _mortales.contains(i) ? 'Así te comen el rey. Toca otra vez si vas en serio' : _ataque == Ataque.aereo || _ataque == Ataque.gas ? '${_cuentaAtaque(a, _ataque!, i)}. Toca otra vez' : '${_cuenta(_cadenas[i]!)}. Toca otra vez';
    if (_ataque case final x?) return _destinos.isEmpty ? '${x.nombre}: ahora no hay dónde usarla' : '${x.nombre}: elige dónde';
    if (_tapia) return _destinos.isEmpty ? 'No hay sitio para una barrera' : 'Elige dónde levantar la barrera';
    if (sel case final s?) {
      final q = s < 0 ? a.reservas[a.turno][-1 - s] : a.tab[s], f = fichaDe(q), x = p.quienEs(q);
      final alma = almaDe(q), quien = x == null ? nombreDe(q) : '${x.nombre}, ${nombreDe(q).toLowerCase()}${x.bajas > 0 && alma == null ? ' · ${_cuantas(x.bajas)}' : ''}';
      if (_conPoder) return _destinos.isEmpty ? '$quien: no tiene a nadie a su alcance' : (alma == null ? '${nombrePoder(q)}: elige dónde' : '${nombrePoder(q)}. ${Mejora.de(f, alma)}');
      if (_destinos.isEmpty) return '$quien: no puede moverse';
      return s < 0 ? '$quien: elige dónde entra' : quien;
    }
    if (_palanca) return 'Elige quién tira de la palanca';
    if (_mirada case final i? when !esPieza(a.tab[i])) return _queEs(i)?.$1 ?? '';
    if (_mirada case final i?) return '${p.quienEs(a.tab[i])?.nombre ?? nombreDe(a.tab[i])}: llega hasta lo rojo';
    if (_forja case final x?) return x.crea == null ? 'Elige dónde cae la bomba' : (_destinos.isEmpty ? 'No hay sitio en tus filas' : 'Forja: elige dónde ${x == Receta.pareja ? 'entran' : 'entra'}');
    if (_conPoder) return 'Elige quién suelta su poder';
    if (_jaque) return '¡Jaque! Pueden comerte el rey';
    if (_avisos.isNotEmpty) return '¡Ojo! Te ${_avisos.length == 1 ? 'amenazan una pieza' : 'amenazan ${_avisos.length} piezas'}';
    if (cara) return 'Turno: ${_nombre(a.turno)}';
    if (p.reto case final x? when p.marcas.vivo(x)) return x == Reto.rapido ? 'Te toca · turno ${p.marcas.turnos + 1} de 12' : p.combate != null ? 'Te toca · ${x.texto.toLowerCase()}' : 'Te toca';
    return 'Te toca';
  }

  /// Qué es lo que hay en una casilla sin pieza, y para qué sirve. Se toca y se lee.
  (String, String)? _queEs(int i) {
    final a = p.arena, c = a.tab[i], rival = 1 - a.turno;
    if (esPieza(c)) return null;
    if (c != 0) return (_bulto(c), _queHace(c));
    if (a.cosa(i) case final x?) return (x.nombre, '${x.texto}.');
    if (a.minas.contains(i * 2 + rival)) return ('Mina rival', 'Explota si la pisa alguien tuyo.');
    if (a.minas.contains(i * 2 + a.turno)) return ('Tu mina', 'Explota si la pisa un rival.');
    if (a.arde(i)) return ('Llamas', 'Quien entra se lleva un golpe.');
    if (a.gaseada(i)) return ('Nube tóxica', 'Quien empieza su turno dentro no se mueve.');
    return null;
  }

  /// Un segundo renglón con lo que hace lo que se ha tocado.
  String get _detalle {
    if (p.fase != Fase.juega || ocupada || _conPoder || _seguro != null) return '';
    final i = sel ?? _mirada, a = p.arena;
    if (i == null) return _socia != null && a.hechas == 0 ? 'Si dudas, pide ideas: tú decides' : '';
    if (i >= 0 && !esPieza(a.tab[i])) return _queEs(i)?.$2 ?? '';
    final c = i < 0 ? a.reservas[a.turno][-1 - i] : a.tab[i];
    return c == 0 ? '' : _queHace(c);
  }

  void _verDestino() => unawaited(_hoja(context, 'Lo que vale esta ronda', [
        for (final (t, x) in [if (p.destino.ley case final l?) ('Ley: ${l.nombre}', l.texto), ('Tablero: ${p.destino.terreno.nombre}', p.destino.terreno.texto), if (p.destino.refuerzo case final f?) ('Refuerzo: ${f.nombre}', p.duelo ? 'Una pieza de más para cada bando, solo esta ronda' : 'Una pieza de más para ti, solo este tablero')])
          Padding(padding: const EdgeInsets.only(top: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: tx(20, color: oro)), Text('$x.', style: tx(17))])),
        if (p.destino.ley != null && p.combate == null) ...[const SizedBox(height: 18), Text('Las demás leyes', style: tx(20, color: cian))],
        for (final x in Ley.values)
          if (p.destino.ley != null && p.combate == null && x != p.destino.ley) Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [Dibujo(x.name, 32), const SizedBox(width: 10), Expanded(child: Text('${x.nombre}. ${x.texto}.', style: tx(16)))])),
      ]));

  @override
  Widget build(BuildContext context) {
    final d = red, titulo = d != null
        ? (d.corta ? (yo == 0 ? 'Esperando a ${d.rival}…' : 'Se ha cortado. Volviendo…') : 'Tú ${p.victorias[yo]} · ${p.victorias[1 - yo]} ${d.rival}')
        : p.combate != null ? p.combate!.nombre : p.grande ? '${_socia != null ? 'Rival de nivel ${nivelDe(p.tino)}' : p.personas == 1 ? 'Nivel ${nivelDe(p.tino)}' : p.marcador.any((x) => x > 0) ? 'Cara a cara · ${p.marcador[0]} a ${p.marcador[1]}' : 'Cara a cara'}${p.enJuego > 1 ? ' · vale doble' : ''}' : (p.duelo ? 'Duelo · ${p.victorias[0]} a ${p.victorias[1]}' : '${p.zona} · ${p.ronda + 1} de ${tableros.length}');
    final charla = d == null ? null : IconButton(key: const ValueKey('charla'), tooltip: 'Decir algo', onPressed: () => _frases(context, d), icon: const Dibujo('charla', 24));
    if (p.fase == Fase.subasta) {
      return _Marco(titulo: titulo, lugar: p.lugar, extra: charla, child: _Subasta(key: ValueKey('subasta${p.ronda}_${p.arena.hechas}'), p: p, nombre: _nombre, haz: _haz, red: d, sellado: _sellado, suSobre: _suSobre, sigue: () => setState(_entra)));
    }
    if (p.fase == Fase.fin) {
      return _Marco(
        titulo: titulo,
        lugar: p.lugar,
        extra: charla,
        child: _Final(
          p: p,
          nombre: _nombre,
          mio: _mio,
          red: d,
          quiere: _quiere,
          quiero: _quiero,
          cambio: _cambio,
          juntos: _socia?.balance,
          racha: _solo ? (p.cartasGanadas, rachaDe(widget.memoria), tocaCarta(widget.memoria)) : null,
          estrena: _solo ? estrenoDe(widget.memoria) : null,
          record: cara ? 0 : widget.memoria.numero('polvora_golpe', 0),
          otra: () => d != null ? d.pide(['otra']) : unawaited(_siguiente()),
        ),
      );
    }
    if (p.fase == Fase.tienda) {
      return _Marco(
        titulo: titulo,
        lugar: p.lugar,
        extra: charla,
        child: _Tienda(
          key: ValueKey('tienda${p.ronda}${p.quien}'),
          p: p,
          nombre: cara ? _nombre(p.quien) : null,
          haz: _haz,
          espera: _espero ? 'Esperando a ${d!.rival}…' : null,
          sigue: () => d != null
              ? _haz(['listo'])
              : setState(() {
                  p.sigue();
                  _entra();
                }),
        ),
      );
    }
    final a = vista, v = _ve(vista), otro = 1 - yo;
    return _Marco(
      titulo: titulo,
      lugar: p.lugar,
      partes: p.partes,
      extra: Row(mainAxisSize: MainAxisSize.min, children: [?charla, if (_deshace && _cinta.isNotEmpty && _moviola > 0) _BotonMoviola(_moviola, () => _rebobina()), if (p.destino.ley case final l?) IconButton(key: const ValueKey('ley'), tooltip: 'Ley de la ronda: ${l.nombre}', onPressed: _verDestino, icon: Dibujo(l.name, 26)), IconButton(
        tooltip: _rapido ? 'Animaciones rápidas' : 'Animaciones normales',
        onPressed: () => setState(() {
          _rapido = !_rapido;
          escena.velocidad = _rapido ? 2 : 1;
          widget.memoria.ponNumero('polvora_rapido', _rapido ? 1 : 0);
        }),
        icon: Dibujo('rapido', 24, apagado: !_rapido),
      )]),
      child: Padding(
        padding: EdgeInsets.fromLTRB(p.grande ? 4 : 10, 0, p.grande ? 4 : 10, 8),
        child: Column(children: [
          RotatedBox(quarterTurns: cara ? 2 : 0, child: _Banda(p: p, a: a, b: otro, nombre: _nombre(otro), sel: a.turno == otro ? sel : null, alTocar: (n) => _refuerzo(otro, n), alPoder: () => _pidePoder(otro), alForjar: () => _libro(otro), forjando: (_forja != null || _palanca) && a.turno == otro, conPoder: _conPoder && a.turno == otro, alTapiar: () => a.hayArsenal ? _pideArsenal(otro) : _pideMuro(otro), tapiando: (_tapia || _ataque != null) && a.turno == otro, cartel: p.esJefe ? _seBusca : null)),
          const SizedBox(height: 6),
          Expanded(
            child: TableroTactil(
              escena: escena,
              arena: v,
              galeria: (_) => Opacity(opacity: .65, child: Galeria(lugar: p.lugar, escena: escena, roja: a.hechas >= a.doce, quieta: PolvoraJuego.quieto)),
              pintor: TableroPintor(
                escena,
                sel: sel != null && sel! >= 0 ? _g(sel!) : null,
                destinos: {for (final MapEntry(:key, :value) in _destinos.entries) _g(key): value},
                avisos: {for (final i in _avisos) _g(i)},
                sudan: {for (final i in _apurados) _g(i)},
                grietas: v.hayMecha && (v.mecha <= 6 || v.caidas >= Arena.trozo) ? v.agrietadas.toSet() : const {},
                urgente: a.mecha <= 2,
                ultima: ultima == null ? null : (_g(ultima!.$1), _g(ultima!.$2)),
                lugar: p.lugar,
                via: v.via,
                faltan: a.faltan,
                alcance: {for (final i in _alcance) _g(i)},
                cadenas: {for (final MapEntry(:key, :value) in _cadenas.entries) _g(key): _vuelta(value)},
                prevista: _seguro == null ? null : _g(_seguro!),
                meta: v.meta,
                flechas: _flechas,
                roba: a.hay(Parte.almas) && p.fase == Fase.juega && !_conPoder && _forja == null && (sel ?? -1) >= 0,
                zona: p.fase == Fase.coloca
                    ? {for (var i = 0; i < a.tab.length; i++) if (p.quien == 0 ? i ~/ a.ancho >= a.alto - 2 : i ~/ a.ancho < 2) _g(i)}
                    : (_conPoder && sel == null ? {for (final m in _posibles) if (esPoder(m)) _g(m.$1 - poder)} : _palanca ? {for (var i = 0; i < a.tab.length; i++) if (esPieza(a.tab[i]) && bandoDe(a.tab[i]) == a.turno) _g(i)} : const {}),
              ),
              // Mientras se contesta un órdago, el tablero solo se mira.
              alTocar: p.ordago == Ordago.cantado || p.retirado != null ? null : (i) => _toca(_g(i)),
              alCoger: (i) => _coge(_g(i)),
              alSoltar: (i, j) => _suelta(_g(i), j < 0 ? -1 : _g(j)),
              voz: _voz,
            ),
          ),
          const SizedBox(height: 4),
          if (a.meta != null && !_cartel) _Marcador(a) else if (a.meta == null && (a.hayMecha || a.grande && a.hechas >= a.doce - 10)) _Mecha(a),
          const SizedBox(height: 6),
          if (_cartel)
            _cartelRonda()
          else if (p.ordago == Ordago.cantado)
            _cartelOrdago()
          else if (p.fase == Fase.coloca) ...[
            _dice ?? FittedBox(fit: BoxFit.scaleDown, child: Text(_estado, style: tx(17))),
            if (p.reto case final x?) _Encargo('${p.combate == null ? 'Reto' : 'Apuesta'}: ${x.texto.toLowerCase()}'),
            const SizedBox(height: 4),
            if (p.combate == null || p.destino.ley != null) _Sorteo(key: ValueKey('sorteo${p.ronda}'), p: p, gira: !p.esJefe && p.combate == null, child: Semantics(
              button: true,
              child: GestureDetector(
                key: const ValueKey('ver_ley'),
                behavior: HitTestBehavior.opaque,
                onTap: _verDestino,
                child: Row(children: [
                  Dibujo(p.destino.ley?.name ?? _dibujoTerreno[p.destino.terreno.index], 30),
                  const SizedBox(width: 8),
                  Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: '${p.destino.ley?.nombre ?? p.destino.terreno.nombre}. ', style: tx(16, color: oro)), TextSpan(text: '${p.destino.ley?.texto ?? p.destino.terreno.texto}.', style: tx(16))]), maxLines: 2, overflow: TextOverflow.ellipsis)),
                ]),
              ),
            )),
            const SizedBox(height: 6),
            BotonNoche(_espero ? 'Esperando a ${red!.rival}…' : (cara ? 'Listo, ${_nombre(p.quien)}' : '¡A jugar!'), _espero ? null : _listo, key: const ValueKey('listo')),
          ] else
            Semantics(
              liveRegion: true,
              child: SizedBox(
                height: MediaQuery.sizeOf(context).height >= 640 ? 64 : 48,
                child: ValueListenableBuilder(
                  valueListenable: escena.cuenta,
                  builder: (_, g, w) => g == null ? w! : _CuentaGolpe(g),
                  child: _dice ??
                    (_conIdeas ? _Ideas(a, _socia!, mira: _miraIdea, hace: _manda) : Row(children: [
                      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(_estado, style: tx(20, color: _seguro != null || _avisos.isNotEmpty && sel == null && _mirada == null && !_conPoder && !_palanca && !_tapia && _forja == null ? _alerta : hueso)))),
                        if (_detalle.isNotEmpty) Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(_detalle, style: tx(16, color: cian)))),
                      ])),
                      if (_puedoCantar && _libre)
                        Semantics(
                          button: true,
                          label: 'Cantar órdago: la partida vale doble',
                          excludeSemantics: true,
                          child: GestureDetector(
                            key: const ValueKey('ordago'),
                            behavior: HitTestBehavior.opaque,
                            onTap: _pideOrdago,
                            child: Container(width: 96, height: 46, alignment: Alignment.center, decoration: marca(noche2, filo: borde), child: Text('Órdago', textScaler: TextScaler.noScaling, style: tx(18, color: oro))),
                          ),
                        ),
                      if (_libre && (_socia?.balance.quedan ?? 0) > 0)
                        Semantics(
                          button: true,
                          label: 'Pedir ideas a la máquina. Quedan ${_socia!.balance.quedan}',
                          excludeSemantics: true,
                          child: GestureDetector(
                            key: const ValueKey('ideas'),
                            behavior: HitTestBehavior.opaque,
                            onTap: _pideIdeas,
                            child: Container(width: 104, height: 46, alignment: Alignment.center, decoration: marca(noche2, filo: oro), child: Text('Ideas · ${_socia.balance.quedan}', textScaler: TextScaler.noScaling, style: tx(18, color: oro))),
                          ),
                        ),
                    ])),
                ),
              ),
            ),
          const SizedBox(height: 6),
          if (!_cartel && p.ordago != Ordago.cantado) _Banda(p: p, a: a, b: yo, nombre: _nombre(yo), sel: a.turno == yo ? sel : null, alTocar: (n) => _refuerzo(yo, n), alPoder: () => _pidePoder(yo), alForjar: () => _libro(yo), forjando: (_forja != null || _palanca) && a.turno == yo, conPoder: _conPoder && a.turno == yo, alTapiar: () => a.hayArsenal ? _pideArsenal(yo) : _pideMuro(yo), tapiando: (_tapia || _ataque != null) && a.turno == yo),
        ]),
      ),
    );
  }

  String _voz(int i) {
    final a = _ve(p.arena), c = a.tab[i], donde = 'fila ${a.alto - i ~/ a.ancho}, columna ${i % a.ancho + 1}';
    if (a.hueco(i)) return 'Hueco, $donde';
    final que = c == 0 ? (a.minada(i) ? 'Mina' : a.cosa(i)?.nombre ?? 'Vacía') : (!esPieza(c) ? _bulto(c) : '${nombreDe(c)}, de ${_nombre(bandoDe(c))}${conChaleco(c) ? ' con chaleco' : ''}');
    return '$que, $donde${a.arde(i) ? ', en llamas' : ''}${a.gaseada(i) ? ', en la nube tóxica' : ''}${_destinos.containsKey(_g(i)) ? ', puedes ir' : ''}';
  }

  /// Lo que hay que contar ahora: un hallazgo o una pista. Va debajo del tablero, para no tapar a nadie.
  Widget? get _dice => _nuevos.isNotEmpty ? _Pista('${_nuevos.last.nombre}. ${_nuevos.last.texto}', titulo: '¡Hallazgo!') : _pista == null ? null : _Pista(_pista!);

  /// Cómo ha acabado. Va debajo del tablero, para que se vea la jugada que lo decide.
  Widget _cartelRonda() {
    final g = p.arena.ganador!, bien = _mio(g), repasa = red == null && p.personas == 1 && !bien && p.retirado == null && _cinta.isNotEmpty, deshace = _deshace && !bien && _moviola > 0 && _cinta.isNotEmpty;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 24, end: 0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (_, k, w) => Transform.translate(offset: Offset(0, k), child: w),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        decoration: tela(filo: bien ? oro : sangre),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(cara ? 'Gana ${_nombre(g)}' : p.retirado != null ? (bien ? '¡${_nombre(1 - g)} se retira!' : '¡Te has escapado!') : p.arena.meta != null ? comoAcaba(p.arena) : (bien ? (p.grande ? '¡Cayó su rey!' : '¡Limpio!') : (red != null ? 'Gana ${red!.rival}' : p.grande ? 'Cayó tu rey' : 'Has caído')), style: tx(28, color: bien ? oro : _alerta))),
          if (p.retirado case final r?) Text(cara ? '${_nombre(r)} se retira: vale una' : bien ? 'Ganas una sin rematarla' : 'Pierdes una, no dos${_solo ? ', y conservas la racha' : ''}', textAlign: TextAlign.center, style: tx(17)) else if (p.enJuego > 1) Text('Valía doble', textAlign: TextAlign.center, style: tx(17, color: oro)),
          if (!p.grande && p.arena.meta == null) Text(_cuantas(p.arena.bajas[g]), textAlign: TextAlign.center, style: tx(17)),
          if (p.reto case final x? when bien) _Encargo(p.combate != null ? (p.marcas.cumple(x) ? '¡Apuesta ganada!' : 'Apuesta perdida') : p.marcas.cumple(x) ? '¡Reto cumplido! +${Reto.premio}' : 'Reto perdido: ${x.texto.toLowerCase()}', logrado: p.marcas.cumple(x)),
          for (final x in _nuevos) Text('Hallazgo: ${x.nombre}', textAlign: TextAlign.center, style: tx(17, color: cian)),
          const SizedBox(height: 8),
          if (repasa) ...[
            BotonNoche(_repasando ? 'Rebobinando…' : 'Ver dónde se torció', _repasando ? null : _verTropiezo, key: const ValueKey('repaso'), alto: 48),
            const SizedBox(height: 6),
          ],
          Row(children: [
            if (deshace) ...[Expanded(child: BotonNoche('Deshacer', () => _rebobina(), key: const ValueKey('deshacer'), color: borde, alto: 48)), const SizedBox(width: 8)],
            Expanded(child: BotonNoche(_espero ? 'Esperando…' : 'Seguir', _espero ? null : _trasCartel, key: const ValueKey('ronda'), color: repasa ? borde : oro, alto: 48)),
          ]),
        ]),
      ),
    );
  }
}

const _dibujoTerreno = ['llano', 'pozo', 'barril', 'caja', 'trinchera'];

/// Deshacer tu última jugada, con las veces que quedan.
class _BotonMoviola extends StatelessWidget {
  const _BotonMoviola(this.n, this.f);
  final int n;
  final VoidCallback f;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Moviola: deshacer tu última jugada. ${n == 1 ? 'Queda una' : 'Quedan $n'}',
        excludeSemantics: true,
        child: GestureDetector(
          key: const ValueKey('moviola'),
          behavior: HitTestBehavior.opaque,
          onTap: f,
          child: SizedBox(height: 48, child: Row(mainAxisSize: MainAxisSize.min, children: [const Dibujo('deshacer', 24), Text('$n', style: tx(18, color: cian))])),
        ),
      );
}

String _cuantas(int n) => n == 1 ? 'una baja' : '$n bajas';

/// El reto del tablero, con su moneda.
class _Encargo extends StatelessWidget {
  const _Encargo(this.t, {this.logrado = true});
  final String t;
  final bool logrado;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: FittedBox(fit: BoxFit.scaleDown, child: Row(children: [if (logrado) const Dibujo('moneda', 22), const SizedBox(width: 4), Text(t, style: tx(16, color: logrado ? oro : cian))])),
      );
}

/// Una explicación. Se va con el primer toque, que no se pierde.
class _Pista extends StatelessWidget {
  const _Pista(this.t, {this.titulo = 'Pista.'});
  final String t, titulo;
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            width: double.infinity,
            alignment: Alignment.center,
            constraints: const BoxConstraints(maxHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: tela(filo: oro, p: 2),
            child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: MediaQuery.sizeOf(context).height < 640 ? 390 : 320, child: Text.rich(TextSpan(children: [TextSpan(text: '$titulo ', style: tx(17, color: oro)), TextSpan(text: t, style: tx(17))]), textAlign: TextAlign.center))),
          ),
        ),
      );
}

/// La máquina decide la ronda delante de los dos, debajo del tablero. Al pararse, deja a la vista lo que ha salido.
class _Sorteo extends StatefulWidget {
  const _Sorteo({super.key, required this.p, required this.gira, required this.child});
  final Partida p;
  final bool gira;
  final Widget child;
  @override
  State<_Sorteo> createState() => _SorteoState();
}

class _SorteoState extends State<_Sorteo> with SingleTickerProviderStateMixin {
  static const _gira = .7;
  late final AnimationController _k = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600), value: widget.gira ? 0 : 1)..addListener(_oye);
  int _paradas = 0;

  late final _tiras = [
    [for (final x in Terreno.values) Estampas.de(_dibujoTerreno[x.index])],
    [for (final x in Ficha.values) Estampas.pieza(codigo(0, x))],
    [if (widget.p.destino.ley == null) Estampas.de('navaja') else for (final x in Ley.values) Estampas.de(x.name)],
  ];

  @override
  void initState() {
    super.initState();
    if (!widget.gira) return;
    toque('rodillo');
    _k.forward();
  }

  void _oye() {
    while (_paradas < 3 && Rodillos.parada(_paradas, min(1, _k.value / _gira))) {
      _paradas++;
      toque(_paradas == 3 ? 'premio8' : 'tope');
    }
  }

  @override
  void dispose() {
    _k.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.p.destino, sale = [x.terreno.index, x.refuerzo?.index ?? 0, x.ley?.index ?? 0];
    return SizedBox(
      height: 72,
      child: AnimatedBuilder(
        animation: _k,
        child: widget.child,
        builder: (_, w) {
          final g = min(1.0, _k.value / _gira);
          if (_k.value >= 1) return Center(child: w);
          return ExcludeSemantics(
            child: Column(children: [
              Expanded(child: SizedBox(width: 210, child: CustomPaint(painter: _Ruedas(_tiras, sale, g)))),
              const SizedBox(height: 4),
              Row(children: [
                for (final (n, t) in ['Tablero', 'Refuerzo', 'Ley'].indexed)
                  Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text(Rodillos.parada(n, g) ? [x.terreno.nombre, x.refuerzo?.nombre ?? '', x.ley?.nombre ?? 'A cuchillo'][n] : t, style: tx(16, color: Rodillos.parada(n, g) ? oro : gris)))),
              ]),
            ]),
          );
        },
      ),
    );
  }
}

class _Ruedas extends CustomPainter {
  _Ruedas(this.tiras, this.salen, this.k);
  final List<List<ui.Image>> tiras;
  final List<int> salen;
  final double k;
  @override
  void paint(Canvas c, Size z) => Rodillos.pinta(c, Offset.zero & z, tiras, salen, k);
  @override
  bool shouldRepaint(_Ruedas o) => o.k != k;
}

/// El tablero con sus casillas tocables. Lo usan la partida, la escuela y la repetición.
class TableroTactil extends StatelessWidget {
  const TableroTactil({super.key, required this.escena, required this.arena, required this.pintor, this.alTocar, this.voz, this.galeria, this.alCoger, this.alSoltar, this.losas});
  final Escena escena;

  /// Para saber desde fuera en qué casilla cae el dedo.
  final GlobalKey? losas;

  /// Para llevar una pieza con el dedo: si esa se puede coger, y qué pasa al soltarla. -1 es fuera del tablero.
  final bool Function(int)? alCoger;
  final void Function(int de, int a)? alSoltar;
  final Arena arena;
  final TableroPintor pintor;
  final void Function(int)? alTocar;
  final String Function(int)? voz;

  /// Lo que se ve encima del tablero cuando sobra sitio.
  final WidgetBuilder? galeria;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final a = arena, cabe = k.maxHeight / (a.alto + .4), u = min(k.maxWidth / a.ancho, cabe).floorToDouble(), sobra = k.maxHeight - u * (a.alto + .4);
        return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (galeria case final f? when sobra >= 50) SizedBox(width: double.infinity, height: min(sobra, 90), child: f(context)),
          // Las piezas asoman un poco por encima de la primera fila.
          SizedBox(height: u * .2),
          SizedBox(
            key: losas,
            width: u * a.ancho,
            height: u * (a.alto + .2),
            child: _dedo(context, u, Stack(clipBehavior: Clip.none, children: [
              Positioned(left: 0, top: 0, width: u * a.ancho, height: u * a.alto, child: RepaintBoundary(child: CustomPaint(painter: pintor))),
              if (alTocar case final f?)
                for (var i = 0; i < a.tab.length; i++)
                  Positioned(
                    left: i % a.ancho * u,
                    top: i ~/ a.ancho * u,
                    width: u,
                    height: u,
                    child: Semantics(button: true, label: voz?.call(i), child: GestureDetector(key: ValueKey('c$i'), behavior: HitTestBehavior.opaque, onTap: () => f(i))),
                  ),
            ])),
          ),
        ]);
      });

  Widget _dedo(BuildContext context, double u, Widget tablero) {
    final coge = alCoger, suelta = alSoltar;
    if (coge == null || suelta == null) return tablero;
    int en(Offset o) => o.dx < 0 || o.dy < 0 || o.dx >= u * arena.ancho || o.dy >= u * arena.alto ? -1 : o.dy ~/ u * arena.ancho + o.dx ~/ u;
    void fin() {
      if (escena.llevada case final i when i >= 0) suelta(i, escena.sobre);
    }

    // La pieza sale con mover un poco el dedo: lo normal sería casi una casilla entera.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(gestureSettings: const DeviceGestureSettings(touchSlop: 5)),
      child: Listener(
      onPointerDown: (x) => escena.pulsa(en(x.localPosition)),
      onPointerUp: (_) => escena.pulsa(-1),
      onPointerCancel: (_) => escena.pulsa(-1),
      child: GestureDetector(
        dragStartBehavior: DragStartBehavior.down,
        excludeFromSemantics: true,
        onPanStart: (x) {
          final i = en(x.localPosition);
          if (i < 0 || !coge(i)) return;
          escena.coge(i, x.localPosition.dx / u, x.localPosition.dy / u);
        },
        onPanUpdate: (x) => escena.lleva(x.localPosition.dx / u, x.localPosition.dy / u, {...pintor.destinos.keys, ...pintor.zona}, {for (final MapEntry(:key, :value) in pintor.destinos.entries) if (value) key}),
        onPanEnd: (_) => fin(),
        onPanCancel: fin,
        child: tablero,
      ),
      ),
    );
  }
}

/// La mecha: cuánto falta para que caiga el suelo.
class _Mecha extends StatelessWidget {
  const _Mecha(this.a);
  final Arena a;
  static Widget _cabe(double ancho, String t, Color c) => ConstrainedBox(constraints: BoxConstraints(maxWidth: ancho), child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: tx(15, color: c))));
  @override
  Widget build(BuildContext context) {
    final n = a.mecha, k = n <= 2 ? sangre : (n <= 6 ? oro : gris);
    return Semantics(
      label: 'El suelo cae en $n turnos${a.via >= 0 ? '. El tren pasa en ${a.faltan}' : ''}',
      excludeSemantics: true,
      child: LayoutBuilder(builder: (_, w) => Row(children: [
        _cabe(w.maxWidth * .5, a.hechas >= a.doce ? 'Medianoche: el suelo cae en $n' : a.hechas >= a.doce - 10 ? 'Medianoche en ${a.doce - a.hechas}' : n <= 6 || a.caidas >= Arena.trozo ? 'El suelo cae en $n' : 'Mecha', k),
        const SizedBox(width: 8),
        for (var i = 0; i < Arena.mechaLarga; i++) Expanded(child: Container(height: i == n - 1 ? 10 : 6, margin: const EdgeInsets.only(right: 3), decoration: BoxDecoration(color: i == n - 1 ? (n <= 2 ? sangre : const Color(0xFFFF1F4F)) : (i < n ? cian : noche2)))),
        if (a.via >= 0) _cabe(w.maxWidth * .28, '  Tren en ${a.faltan}', a.faltan <= 2 ? sangre : oro),
      ])),
    );
  }
}

/// Un bando: nombre, piezas que le quedan, cartuchos y refuerzos.
class _Banda extends StatelessWidget {
  const _Banda({required this.p, required this.a, required this.b, required this.nombre, required this.sel, required this.alTocar, required this.alPoder, required this.conPoder, required this.alForjar, required this.forjando, required this.alTapiar, required this.tapiando, this.cartel});
  final Partida p;
  final Arena a;
  final int b;
  final String nombre;
  final int? sel;
  final void Function(int) alTocar;
  final VoidCallback alPoder, alForjar, alTapiar;
  final bool conPoder, forjando, tapiando;
  final VoidCallback? cartel;

  @override
  Widget build(BuildContext context) {
    final r = a.reservas[b], toca = p.fase == Fase.juega && a.turno == b && a.ganador == null, c = b == 0 ? hueso : cian;
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: tela(filo: toca ? c : borde, viva: toca, p: 2),
      child: Row(children: [
        Expanded(
          child: Semantics(
            button: true,
            child: GestureDetector(
              key: ValueKey('cartuchos$b'),
              behavior: HitTestBehavior.opaque,
              onTap: p.grande && p.cartuchos[b].isEmpty ? null : cartel ?? () => _hoja(context, p.grande ? (b == 1 ? p.nombreTropa(1) ?? 'Sus cartas' : 'Tus cartas') : 'Cartuchos de $nombre', p.cartuchos[b].isEmpty ? [Text('Ninguno todavía. Se consiguen entre rondas.', style: tx(17))] : [for (final x in p.cartuchos[b]) Padding(padding: const EdgeInsets.only(top: 14), child: _Linea(x, ajeno: b == 1 && p.personas == 1)), for (final x in Duo.de(p.cartuchos[b])) _LineaDuo(x)]),
              child: Align(
                alignment: Alignment.centerLeft,
                child: p.grande ? _botin(c, MediaQuery.sizeOf(context).width >= 360) : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(children: [
                    Text(nombre, style: tx(17, color: c)),
                    if (a.rachas[b] > 1) Container(margin: const EdgeInsets.only(left: 6), padding: const EdgeInsets.symmetric(horizontal: 6), decoration: const BoxDecoration(color: oro), child: Text('RACHA ${a.rachas[b]}', style: tx(14, color: noche))),
                    const SizedBox(width: 8),
                    for (final x in p.cartuchos[b]) Padding(padding: const EdgeInsets.only(right: 4), child: Dibujo(x.name, 22)),
                    // Con sitio de sobra, quienes siguen en pie.
                    if (!a.hay(Parte.forja))
                      for (final q in a.tab)
                        if (esPieza(q) && bandoDe(q) == b) _Personaje(q, p.quienEs(q)?.nombre ?? '', 32),
                  ]),
                ),
              ),
            ),
          ),
        ),
        for (final (n, q) in r.indexed)
          Semantics(
            button: true,
            label: 'Refuerzo: ${fichaDe(q).nombre}',
            child: GestureDetector(
              key: ValueKey('refuerzo$b$n'),
              behavior: HitTestBehavior.opaque,
              onTap: () => alTocar(n),
              // Con muchos refuerzos se estrechan, para que quepan siempre.
              child: Container(width: min(44, 102 / r.length), height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: toca && sel == -1 - n ? cian.withValues(alpha: .4) : null), child: Dibujo.pieza(aspectoDe(q), min(38, 96 / r.length))),
            ),
          ),
        if (a.hayArsenal)
          _BotonArsenal(key: ValueKey('arsenal$b'), a: a, b: b, puesto: tapiando, viva: toca, elige: a.salida[b].isNotEmpty, alTocar: alTapiar)
        else if (p.grande)
          _Boton(
            key: ValueKey('muro$b'),
            nombre: 'Barrera',
            voz: 'Barreras: quedan ${a.muros[b]}',
            puesto: tapiando,
            vivo: toca && a.muros[b] > 0,
            alTocar: alTapiar,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Dibujo('barrera', 24, apagado: a.muros[b] == 0), const SizedBox(width: 4), Text('${a.muros[b]}', textScaler: TextScaler.noScaling, style: tx(19))]),
          ),
        if (a.hay(Parte.forja)) _Yunque(key: ValueKey('forja$b'), l: a.materiales[b], lista: a.recetas(b).isNotEmpty, puesta: forjando, viva: toca, alTocar: alForjar),
        if (a.hay(Parte.poderes)) _Carga(key: ValueKey('poder$b'), n: a.cargas[b], puesta: conPoder, viva: toca, alTocar: alPoder),
      ]),
    );
  }
}

extension on _Banda {
  /// Quién es, cuánto lleva de ventaja y a quién ha comido.
  Widget _botin(Color c, bool ancha) {
    final yo = _hay(b), el = _hay(1 - b);
    var ventaja = 0;
    for (final f in Ficha.values) {
      if (f != Ficha.rey) ventaja += (yo[f.index] - el[f.index] - _empieza(b, f) + _empieza(1 - b, f)) * f.valor;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
      // Cada renglón se ajusta por su cuenta: con muchas piezas comidas, el nombre se sigue leyendo.
      FittedBox(fit: BoxFit.scaleDown, child: Row(children: [if (ancha) ...[Dibujo('peon', 20, bando: b), const SizedBox(width: 4)], Text(b == 1 ? p.nombreTropa(1) ?? nombre : nombre, style: tx(17, color: c)), if (ventaja > 0) Text('  +$ventaja', style: tx(16, color: oro)), if (p.cartuchos[b].isNotEmpty) ...[const SizedBox(width: 8), const Dibujo('cartas', 18), Text(' ${p.cartuchos[b].length}', style: tx(16, color: oro))]])),
      SizedBox(
        height: 20,
        child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(children: [
          for (final f in const [Ficha.dama, Ficha.torre, Ficha.alfil, Ficha.caballo, Ficha.peon])
            for (var i = 0; i < _empieza(1 - b, f) - el[f.index]; i++) Container(width: 15, height: 20, color: b == 0 ? borde : null, child: OverflowBox(maxWidth: 20, child: Dibujo(f.name, 20, bando: 1 - b))),
        ])),
      ),
    ]);
  }

  /// Con cuántas de esas salió un bando.
  int _empieza(int b, Ficha f) => p.ejercitos[b].where((x) => x.f == f).length;

  List<int> _hay(int b) {
    final l = List.filled(6, 0);
    for (final q in a.tab) {
      if (esPieza(q) && bandoDe(q) == b) l[fichaDe(q).index]++;
    }
    return l;
  }
}

/// Un hueco de la banda que se toca: barreras, forja y poder.
class _Boton extends StatelessWidget {
  const _Boton({super.key, required this.nombre, required this.voz, required this.puesto, required this.vivo, required this.alTocar, required this.child, this.fondo});

  /// Lo que pone debajo del dibujo.
  final String nombre, voz;
  final bool puesto, vivo;
  final VoidCallback alTocar;
  final Color? fondo;
  final Widget child;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: voz,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: Container(
            width: 58,
            height: 44,
            margin: const EdgeInsets.only(left: 5),
            decoration: marca(fondo ?? (puesto ? violeta : noche2), filo: puesto ? hueso : vivo ? oro : borde),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(height: 21, child: Center(child: child)),
              Text(nombre, maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling, style: tx(13, color: fondo == null ? hueso : noche)),
            ]),
          ),
        ),
      );
}

/// Tambor con la carga del poder. Lleno, late y se puede soltar.
class _Carga extends StatelessWidget {
  const _Carga({super.key, required this.n, required this.puesta, required this.viva, required this.alTocar});
  final int n;
  final bool puesta, viva;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) {
    final llena = n >= Arena.cargaLlena;
    return _Boton(
      nombre: puesta ? 'Apunta' : 'Poder',
      voz: llena ? 'Poder listo' : 'Poder: $n de ${Arena.cargaLlena}',
      puesto: puesta,
      vivo: viva && llena,
      alTocar: alTocar,
      fondo: llena ? (puesta ? cian : (viva ? oro : gris)) : null,
      child: llena
          ? const Dibujo('bala', 22)
          : Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 0; i < Arena.cargaLlena; i++) Container(width: 6, height: 14, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(color: i < n ? oro : borde))]),
    );
  }
}

/// Los cuatro huecos de material. Se enciende cuando hay algo que forjar.
class _Yunque extends StatelessWidget {
  const _Yunque({super.key, required this.l, required this.lista, required this.puesta, required this.viva, required this.alTocar});
  final List<int> l;
  final bool lista, puesta, viva;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => _Boton(
        nombre: 'Forja',
        voz: 'Forja: ${l.isEmpty ? 'sin materiales' : [for (final i in l) Resto.values[i].nombre.toLowerCase()].join(', ')}${lista ? '. Puedes usarlos' : ''}',
        puesto: puesta,
        vivo: lista && viva,
        alTocar: alTocar,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < Arena.bolsillo; i++) SizedBox(width: 12, height: 18, child: Center(child: i < l.length ? OverflowBox(maxWidth: 16, maxHeight: 16, child: Dibujo(Resto.values[l[i]].name, 14)) : Container(width: 6, height: 6, color: borde))),
        ]),
      );
}

/// La palanca y las diez recetas, con lo que piden y lo que sale. Devuelve lo elegido; sin receta, es la palanca.
Future<({Receta? receta})?> _abreForja(BuildContext context, Arena a, int b, String nombre, bool mia) {
  final hay = a.recetas(b).toSet(), l = a.materiales[b];
  final tira = l.length >= Arena.precioMaquina;
  return showModalBottomSheet<({Receta? receta})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: noche2,
    shape: hojaPx,
    builder: (x) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(mia ? 'La forja' : 'La forja de $nombre', style: tx(26, color: oro)),
          Text(l.isEmpty ? 'Con tres materiales se forja una pieza o se tira de la máquina. Aún no hay ninguno.' : 'Caben cuatro materiales; el quinto echa al más antiguo.', style: tx(16)),
          const SizedBox(height: 10),
          for (final m in Resto.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [Dibujo(m.name, 24), const SizedBox(width: 6), Text('${l.where((i) => i == m.index).length}  ', style: tx(18, color: oro)), Expanded(child: Text('${m.nombre}: ${m.texto.toLowerCase()}', style: tx(15)))]),
            ),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            enabled: mia && tira,
            child: GestureDetector(
              key: const ValueKey('receta_palanca'),
              behavior: HitTestBehavior.opaque,
              onTap: mia && tira ? () => Navigator.pop(x, (receta: null)) : null,
              child: _Caja(
                margen: 6,
                borde: tira ? oro : borde,
                child: Row(children: [
                  const Dibujo('trucada', 40),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Tirar de la máquina con tres materiales cualesquiera. No gasta turno', style: tx(17, color: tira ? hueso : gris))),
                ]),
              ),
            ),
          ),
          for (final r in [...Receta.values]..sort((r, t) => (hay.contains(t) ? 1 : 0) - (hay.contains(r) ? 1 : 0)))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Semantics(
                button: true,
                enabled: mia && hay.contains(r),
                child: GestureDetector(
                  key: ValueKey('receta_${r.name}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: mia && hay.contains(r) ? () => Navigator.pop(x, (receta: r)) : null,
                  child: _Caja(
                    margen: 6,
                    borde: hay.contains(r) ? oro : borde,
                    child: Row(children: [
                      for (final m in Resto.values)
                        for (var n = 0; n < r.pide[m.index]; n++) Dibujo(m.name, 22),
                      const SizedBox(width: 8),
                      r.crea == null ? const Dibujo('barril', 44) : Dibujo.pieza(aspectoDe(r.codigoDe(b)), 44),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${r.nombre}${r.pide[2] > 1 ? '. No gasta turno' : ''}', style: tx(17, color: hay.contains(r) ? hueso : gris))),
                    ]),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          BotonNoche('Cerrar', () => Navigator.pop(x), key: const ValueKey('cierra_forja'), color: violeta),
        ]),
      ),
    ),
  );
}

String _bulto(int c) => c == barrera ? 'Barrera' : 'Barril';

/// «Torre con alma de caballo».
String nombreDe(int c) {
  final f = fichaDe(c), lleva = [if (almaDe(c) case final x?) 'alma de ${x.nombre.toLowerCase()}', if (armaDe(c) case final x?) x.nombre.toLowerCase()];
  return '${f.nombre}${esLeyenda(c) ? ' de leyenda' : esForzudo(c) ? (f == Ficha.torre || f == Ficha.dama ? ' forzuda' : ' forzudo') : ''}${lleva.isEmpty ? '' : ' con ${lleva.join(' y ')}'}';
}

/// Lo más importante de una pieza, en un renglón.
String _queHace(int c) {
  if (c == barrera) return 'Corta el paso. Se rompe de un golpe.';
  if (c == barril) return 'Explota si le das y alcanza a todos los de alrededor.';
  if (atrapada(c)) return 'Fuera de juego: pierde su próximo turno.';
  if (armaDe(c) case final x?) return '${x.texto}.';
  if (esLeyenda(c)) return 'Su cuchillo alcanza también a quien haya detrás.';
  if (esForzudo(c)) return 'Aguanta un golpe y, al moverse, empuja a los de al lado.';
  if (conChaleco(c)) return 'Su chaleco para el primer golpe.';
  return const ['Anda de frente y ataca en diagonal.', 'Salta en L, por encima de todos.', 'Se mueve en diagonal.', 'Se mueve en línea recta.', 'Se mueve en todas direcciones.', 'Se mueve una casilla.'][fichaDe(c).index];
}

class _LineaMejora extends StatelessWidget {
  const _LineaMejora(this.alma);
  final Ficha alma;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          Dibujo.pieza(codigo(0, Ficha.peon, alma: alma), 42),
          const SizedBox(width: 10),
          Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: 'Alma de ${alma.nombre.toLowerCase()}, ${Mejora.values[alma.index].nombre}. ', style: tx(17, color: oro)), TextSpan(text: Mejora.values[alma.index].texto, style: tx(16))]))),
        ]),
      );
}

class _LineaPoder extends StatelessWidget {
  const _LineaPoder(this.f, this.bando);
  final Ficha f;
  final int bando;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          Dibujo(f.name, 42, bando: bando),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(Super.values[f.index].nombre, style: tx(18, color: oro)), Text(Super.values[f.index].texto, style: tx(16))])),
        ]),
      );
}

String _deOtro(String t) => t.replaceAllMapped(RegExp(r'\b(Tus|tus|Tu|tu|tuyos|tuya|te|Empiezas|Ganas)\b'), (m) => const {'Tus': 'Sus', 'tus': 'sus', 'Tu': 'Su', 'tu': 'su', 'tuyos': 'suyos', 'tuya': 'suya', 'te': 'le', 'Empiezas': 'Empieza', 'Ganas': 'Gana'}[m[0]]!);

/// Lo que ganan dos cartas por ir juntas.
class _LineaDuo extends StatelessWidget {
  const _LineaDuo(this.x);
  final Duo x;
  @override
  Widget build(BuildContext context) => _Pareja(x.nombre, '${x.a.nombre} y ${x.b.nombre}', x.texto, x.a.name, x.b.name, cian);
}

/// Dos dibujos juntos y lo que hacen a la vez. Vale para el tablero grande y para La recortada.
class _Pareja extends StatelessWidget {
  const _Pareja(this.nombre, this.quienes, this.texto, this.uno, this.otro, this.color);
  final String nombre, quienes, texto, uno, otro;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 44, child: Row(children: [Dibujo(uno, 21), const SizedBox(width: 2), Dibujo(otro, 21)])),
          const SizedBox(width: 10),
          Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: 'Pareja: $nombre. ', style: tx(17, color: color)), if (quienes.isNotEmpty) TextSpan(text: '$quienes. ', style: tx(16, color: color)), TextSpan(text: texto, style: tx(16))]))),
        ]),
      );
}

class _Linea extends StatelessWidget {
  const _Linea(this.c, {this.color = hueso, this.ajeno = false});
  final Cartucho c;

  /// Si es del rival, el texto habla de «sus» piezas.
  final bool ajeno;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(6), decoration: marca(noche), child: Dibujo(c.name, 32)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(c.nombre, style: tx(18, color: color == hueso ? oro : color)), Text(ajeno ? _deOtro(c.texto) : c.texto, style: tx(16, color: color))])),
      ]);
}

// ---------------------------------------------------------------- Tienda

class _Tienda extends StatefulWidget {
  const _Tienda({super.key, required this.p, required this.nombre, required this.haz, required this.sigue, this.espera});
  final Partida p;
  final String? nombre;

  /// Con dos móviles, ya has acabado y falta la otra persona.
  final String? espera;
  final void Function(Orden) haz;
  final VoidCallback sigue;
  @override
  State<_Tienda> createState() => _TiendaState();
}

class _TiendaState extends State<_Tienda> with SingleTickerProviderStateMixin {
  Partida get p => widget.p;
  late final AnimationController _giro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  /// Rodillos ya parados. Con la máquina quieta, tres.
  int parados = 3;

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  void _haz(Orden o, [String sonido = 'moneda8']) {
    if (widget.espera != null) return;
    toque(sonido);
    widget.haz(o);
    setState(() {});
  }

  Future<void> _tira() async {
    if (widget.espera != null) return;
    _haz(['tira'], 'palanca');
    setState(() => parados = 0);
    // Cada rodillo se para solo al rato; tocar la máquina lo para antes.
    while (mounted && parados < 3) {
      final n = parados;
      await _giro.forward(from: 0).orCancel.catchError((_) {});
      if (mounted && parados == n) _para();
    }
  }

  void _para() {
    // Lo que ha salido puede tardar un poco en llegar del otro móvil.
    if (parados >= 3 || p.salida.isEmpty) return;
    setState(() => parados++);
    if (parados == 3 && p.gordo) {
      golpe('premio8');
    } else {
      golpe('tope');
    }
    _giro.stop();
  }

  @override
  Widget build(BuildContext context) {
    final yo = p.quien, mis = p.cartuchos[yo], elegir = p.salida.isNotEmpty && parados == 3;
    Widget titulo(String t, [String? sub]) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(t, style: tx(20, color: oro)), const SizedBox(width: 10), if (sub != null) Expanded(child: Text(sub, textAlign: TextAlign.end, style: tx(15, color: cian)))]),
        );
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(widget.nombre == null ? 'La trastienda' : 'Compra ${widget.nombre}', style: tx(26))),
              const Dibujo('moneda', 34),
              Text('${p.dinero}', key: const ValueKey('dinero'), style: tx(26, color: oro)),
            ]),
            if (p.duelo) Text(p.premios[1] > 0 ? 'Quien pierde la ronda elige primero y se lleva un cartucho de más.' : 'Una tirada para quien ganó la ronda.', style: tx(16, color: cian)),
            const SizedBox(height: 10),
            _maquina(elegir),
            if (p.oferta.isNotEmpty) ...[
              titulo('Cartuchos', mis.length >= maxCartuchos ? 'Llevas cinco: tira uno para coger otro' : '${mis.length} de $maxCartuchos'),
              for (final c in p.oferta) _oferta(c),
              Align(
                alignment: Alignment.centerRight,
                  child: SizedBox(width: 190, child: BotonNoche('Otros tres · ${Partida.precioBaraja}', moneda: true, p.dinero >= Partida.precioBaraja ? () => _haz(['baraja'], 'palanca') : null, key: const ValueKey('rebaraja'), color: violeta, alto: 48, letra: 17)),
                ),
            ],
            if (!p.duelo && p.caidos[0].isNotEmpty) ...[
              titulo('Enfermería', 'Recupera a quien cayó'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (i, f) in p.caidos[0].indexed)
                  _figura(f, 0, 'cura$i', '${Partida.cura(f.f)}', p.dinero >= Partida.cura(f.f) && !p.lleno ? () => _haz(['cura', i]) : null),
              ]),
            ],
            titulo('Tu banda', 'Toca para mover al banquillo'),
            _Caja(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Tablero ${p.ejercitos[yo].length} de ${Partida.maxTablero}', style: tx(15)),
                Wrap(children: [for (final (i, f) in p.ejercitos[yo].indexed) _mia(f, yo, 'e$i', true)]),
                Text('Banquillo ${p.reservas[yo].length} de $maxReserva', style: tx(15)),
                if (p.reservas[yo].isEmpty) const SizedBox(height: 46),
                Wrap(children: [for (final (i, f) in p.reservas[yo].indexed) _mia(f, yo, 'b$i', false)]),
              ]),
            ),
            if (mis.isNotEmpty) ...[
              titulo('Tus cartuchos'),
              for (final c in mis)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Expanded(child: _Linea(c)),
                    const SizedBox(width: 8),
                    SizedBox(width: 92, child: BotonNoche('Vender · 2', moneda: true, () => _haz(['vende', c.index]), key: ValueKey('vende_${c.name}'), color: borde, alto: 48, letra: 15)),
                  ]),
                ),
            ],
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: BotonNoche(
          widget.espera ?? (p.salida.isNotEmpty ? 'Elige una pieza' : 'Siguiente ronda'),
          p.salida.isNotEmpty || widget.espera != null || parados < 3
              ? null
              : () {
                  toque('paso');
                  widget.sigue();
                },
          key: const ValueKey('siguiente'),
        ),
      ),
    ]);
  }

  Widget _maquina(bool elegir) {
    final girando = parados < 3, gratis = p.premios[0] > 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: girando ? _para : null,
      child: Container(
        key: const ValueKey('maquina'),
        padding: const EdgeInsets.all(12),
        decoration: const Losa(filo: cian, cara: violeta, luz: Color(0xFF9888B8), canto: Color(0xFF5A5480), grosor: 9),
        child: Column(children: [
          Text(
            girando ? 'Toca para parar' : (elegir ? (p.gordo ? '¡PREMIO! Te llevas dos' : 'Quédate con una') : (gratis ? 'Una tirada gratis' : 'Tira de la palanca')),
            style: tx(20, color: oro),
          ),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    button: elegir,
                    label: elegir ? p.salida[i].nombre : 'Rodillo ${i + 1}',
                    child: GestureDetector(
                      key: ValueKey('rodillo$i'),
                      onTap: elegir
                          ? () => _haz(['elige', i])
                          : (girando ? _para : null),
                      child: AspectRatio(
                        aspectRatio: .86,
                        child: Container(
                          decoration: marca(hueso, filo: elegir ? oro : noche),
                          clipBehavior: Clip.hardEdge,
                          child: AnimatedBuilder(
                            animation: _giro,
                            builder: (_, _) => LayoutBuilder(builder: (_, k) {
                              final l = min(k.maxWidth, k.maxHeight);
                              if (i < parados) {
                                return Center(child: p.salida.isEmpty ? Text('?', style: tx(l * .6, color: violeta)) : Dibujo(p.salida[i].name, l * .9, bando: p.quien));
                              }
                              final v = _giro.value * 14 + i * 1.7 + parados * 3, n = v.floor(), r = v - n;
                              return Stack(children: [
                                for (final d in const [-1, 0, 1]) Positioned(left: 0, right: 0, top: (d + r) * k.maxHeight, height: k.maxHeight, child: Center(child: Dibujo(Ficha.values[(n - d + i * 2) % 6].name, l * .9, bando: p.quien))),
                              ]);
                            }),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            _Palanca(activa: !girando && p.hayTirada, alTirar: _tira),
          ]),
          const SizedBox(height: 8),
          Text(
            elegir ? (p.lleno ? 'Estás al completo: sustituye a tu pieza más floja' : 'Toca la que quieras') : (gratis ? 'Siempre te llevas algo' : 'Cada tirada, ${Partida.precioTirada} monedas. Siempre toca algo'),
            textAlign: TextAlign.center,
            style: tx(15),
          ),
        ]),
      ),
    );
  }

  Widget _oferta(Cartucho c) {
    final gratis = p.premios[1] > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _Caja(
        child: Row(children: [
          Expanded(child: _Linea(c)),
          const SizedBox(width: 8),
          SizedBox(width: 84, child: BotonNoche(gratis ? 'Gratis' : '${Partida.precio(c)}', moneda: !gratis, p.hayCartucho(c) ? () => _haz(['compra', c.index]) : null, key: ValueKey('compra_${c.name}'), color: gratis ? cian : oro, alto: 48)),
        ]),
      ),
    );
  }

  Widget _figura(Pistolero x, int b, String k, String pie, VoidCallback? alTocar) => Semantics(
        button: true,
        label: 'Recuperar a ${x.nombre}, ${x.f.nombre}, por $pie',
        excludeSemantics: true,
        child: GestureDetector(
          key: ValueKey(k),
          onTap: alTocar,
          child: Opacity(opacity: alTocar == null ? .45 : 1, child: _Caja(margen: 4, borde: alTocar == null ? borde : oro, child: Column(mainAxisSize: MainAxisSize.min, children: [Dibujo(x.f.name, 42, bando: b), Text(x.nombre, style: tx(13)), Row(mainAxisSize: MainAxisSize.min, children: [const Dibujo('moneda', 18), Text(pie, style: tx(16, color: oro))])]))),
        ),
      );

  Widget _mia(Pistolero f, int b, String k, bool alBanquillo) => Semantics(
        button: true,
        label: '${f.nombre}, ${f.f.nombre}, pasar al ${alBanquillo ? 'banquillo' : 'tablero'}',
        child: GestureDetector(
          key: ValueKey(k),
          behavior: HitTestBehavior.opaque,
          onTap: () => _haz(['banda', f.id], 'paso'),
          child: _Retrato(f, bando: b),
        ),
      );
}

/// Una pieza con su nombre y sus bajas.
class _Retrato extends StatelessWidget {
  const _Retrato(this.x, {this.bando = 0});
  final Pistolero x;
  final int bando;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 62,
        child: Column(children: [
          Dibujo(x.f.name, 46, bando: bando),
          FittedBox(fit: BoxFit.scaleDown, child: Text(x.nombre, style: tx(14))),
          Text(x.bajas == 0 ? '' : _cuantas(x.bajas), style: tx(13, color: oro)),
        ]),
      );
}

/// Se arrastra hacia abajo o se toca.
class _Palanca extends StatefulWidget {
  const _Palanca({required this.activa, required this.alTirar});
  final bool activa;
  final VoidCallback alTirar;
  @override
  State<_Palanca> createState() => _PalancaState();
}

class _PalancaState extends State<_Palanca> with SingleTickerProviderStateMixin {
  late final AnimationController _k = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  @override
  void dispose() {
    _k.dispose();
    super.dispose();
  }

  Future<void> _tira() async {
    if (!widget.activa) return;
    widget.alTirar();
    await _k.animateTo(1, duration: const Duration(milliseconds: 120)).orCancel.catchError((_) {});
    if (mounted) await _k.reverse().orCancel.catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: widget.activa,
        label: 'Palanca',
        child: GestureDetector(
          key: const ValueKey('palanca'),
          behavior: HitTestBehavior.opaque,
          onTap: _tira,
          onVerticalDragUpdate: widget.activa ? (d) => _k.value += d.delta.dy / 70 : null,
          onVerticalDragEnd: widget.activa ? (_) => _k.value > .5 ? _tira() : _k.reverse() : null,
          child: SizedBox(width: 48, height: 104, child: AnimatedBuilder(animation: _k, builder: (_, _) => CustomPaint(painter: _PalancaPintor(_k.value, widget.activa)))),
        ),
      );
}

class _PalancaPintor extends CustomPainter {
  const _PalancaPintor(this.k, this.activa);
  final double k;
  final bool activa;
  @override
  void paint(Canvas c, Size z) {
    const p = 3.0;
    final q = Paint()..isAntiAlias = false, eje = (z.height * .56 / p).round(), y = ((14 + k * 62) / p).round();
    void caja(int x, int y, int w, int h, Color c1) => c.drawRect(Rect.fromLTWH(x * p, y * p, w * p, h * p), q..color = c1);
    caja(3, eje - 5, 7, 11, noche);
    caja(4, eje - 4, 5, 9, azul);
    for (var f = min(y, eje); f <= max(y, eje); f++) {
      caja(6, f, 2, 1, cian);
      caja(8, f, 1, 1, violeta);
    }
    final [luz, cara, canto] = activa ? const [hueso, Color(0xFFFFEBCF), Color(0xFF9888B8)] : const [cian, gris, violeta];
    caja(4, y - 4, 7, 9, noche);
    caja(3, y - 3, 9, 7, noche);
    caja(5, y - 3, 5, 7, cara);
    caja(4, y - 2, 7, 5, cara);
    caja(5, y - 2, 2, 2, luz);
    caja(5, y + 3, 5, 1, canto);
    caja(9, y + 1, 2, 2, canto);
  }

  @override
  bool shouldRepaint(_PalancaPintor o) => o.k != k || o.activa != activa;
}

// ---------------------------------------------------------------- Subasta

/// Subasta a sobre cerrado: se ve cuánto tiene cada bando, pero no cuánto pone.
class _Subasta extends StatefulWidget {
  const _Subasta({super.key, required this.p, required this.nombre, required this.haz, required this.sigue, this.red, this.sellado = false, this.suSobre = false});
  final Partida p;
  final String Function(int) nombre;
  final void Function(Orden) haz;
  final VoidCallback sigue;

  /// Con dos móviles: ya he pujado, y ya ha pujado la otra persona.
  final Duelo? red;
  final bool sellado, suSobre;
  @override
  State<_Subasta> createState() => _SubastaState();
}

class _SubastaState extends State<_Subasta> with SingleTickerProviderStateMixin {
  Partida get p => widget.p;
  late final AnimationController _abre = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  Duelo? get red => widget.red;
  bool get _cara => p.personas == 2 && red == null;
  late bool _tapado = _cara;
  bool _visto = false;
  int _pone = 0;

  @override
  void initState() {
    super.initState();
    if (p.selladas) WidgetsBinding.instance.addPostFrameCallback((_) => _destapa());
  }

  @override
  void didUpdateWidget(_Subasta a) {
    super.didUpdateWidget(a);
    if (red != null && p.selladas && !_visto && !_abre.isAnimating) unawaited(_destapa());
  }

  @override
  void dispose() {
    _abre.dispose();
    super.dispose();
  }

  Future<void> _destapa() async {
    if (!mounted) return;
    toque('palanca');
    await _abre.forward(from: 0).orCancel.catchError((_) {});
    if (!mounted) return;
    golpe('martillo');
    setState(() => _visto = true);
  }

  void _sella() {
    toque('tope');
    if (red != null) return widget.haz(['puja', _pone]);
    setState(() {
      p.puja(_pone);
      _pone = 0;
      _tapado = _cara;
    });
    widget.haz(const []); // Nada que hacer: solo se guarda.
    if (p.selladas) unawaited(_destapa());
  }

  bool _cerrado(int b) => p.pujas[b] >= 0 || red != null && (b == red!.lado ? widget.sellado : widget.suSobre);

  @override
  Widget build(BuildContext context) {
    final (dibujo, nombre, texto) = switch (p.premio) { final x? => (x.dibujo, x.nombre, x.texto), _ => (p.lote!.name, p.lote!.nombre, p.lote!.texto) };
    final yo = red?.lado ?? 0, espera = red != null && p.listos[yo], falta = !p.selladas && widget.sellado;
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(p.grande ? '¡Puja!' : '¡Subasta!', textAlign: TextAlign.center, style: tx(38, color: oro)),
            Text('${p.grande ? 'Solo hay una' : 'Solo hay uno'}. Cada cual pone lo que quiera, en secreto. Paga quien más puso.', textAlign: TextAlign.center, style: tx(16, color: cian)),
            const SizedBox(height: 14),
            _Caja(borde: oro, margen: 14, child: Column(children: [Dibujo(dibujo, 80), const SizedBox(height: 8), Text(nombre, style: tx(24, color: oro)), Text(texto, textAlign: TextAlign.center, style: tx(17))])),
            const SizedBox(height: 14),
            Row(children: [
              for (final b in [yo, 1 - yo])
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: b == yo ? 10 : 0),
                    child: AnimatedBuilder(
                      animation: _abre,
                      builder: (_, w) => Transform.rotate(angle: _abre.isAnimating ? sin(_abre.value * 50) * .05 * _abre.value : 0, child: w),
                      child: _Caja(
                        borde: _visto && p.ganaPuja == b ? oro : (b == 0 ? hueso : cian),
                        child: Column(children: [
                          Text(widget.nombre(b), style: tx(18, color: b == 0 ? hueso : cian)),
                          Row(mainAxisSize: MainAxisSize.min, children: [const Dibujo('moneda', 22), Text(' ${!_cara && b == yo ? 'tienes' : 'tiene'} ${p.fondos[b]}', style: tx(16))]),
                          SizedBox(height: 58, child: Center(child: Text(_visto ? '${p.pujas[b]}' : (_cerrado(b) ? 'Sellado' : '…'), key: ValueKey('puja$b'), style: tx(_visto ? 42 : 20, color: _visto && p.ganaPuja == b ? oro : hueso)))),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
            if (_visto)
              Text('${p.pujas[0] == p.pujas[1] ? (p.grande ? (p.arena.cuantas(0) == p.arena.cuantas(1) ? 'Empate: lo decide una moneda.\n' : 'Empate: se la lleva quien tiene menos piezas.\n') : 'Empate: se lo lleva quien perdió la ronda.\n') : ''}${widget.nombre(p.ganaPuja)}${!_cara && p.ganaPuja == yo ? ' pagas' : ' paga'} ${p.pujas[p.ganaPuja]}', textAlign: TextAlign.center, style: tx(20))
            else if (falta)
              Text('Esperando el sobre de ${red!.rival}…', textAlign: TextAlign.center, style: tx(20))
            else if (!p.selladas && !_tapado) ...[
              Text('${_cara ? '${widget.nombre(p.quien)}: ¿cuánto' : '¿Cuánto'} pones?', textAlign: TextAlign.center, style: tx(20)),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(width: 64, child: BotonNoche('−', _pone > 0 ? () => setState(() => _pone--) : null, key: const ValueKey('menos'), color: violeta, letra: 28)),
                SizedBox(width: 96, child: Text('$_pone', textAlign: TextAlign.center, style: tx(44, color: oro))),
                SizedBox(width: 64, child: BotonNoche('+', _pone < p.dinero ? () => setState(() => _pone++) : null, key: const ValueKey('mas'), color: violeta, letra: 28)),
              ]),
            ],
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: _visto
            ? BotonNoche(espera ? 'Esperando a ${red!.rival}…' : p.grande ? 'Seguir la batalla' : 'A la tienda', espera ? null : () {
                toque('moneda8');
                if (red != null) return widget.haz(['listo']);
                p.adjudica();
                widget.sigue();
              }, key: const ValueKey('cobrar'))
            : p.selladas || falta
                ? const SizedBox(height: 52)
                : _tapado
                    ? BotonNoche('Pasa el móvil a ${widget.nombre(p.quien)}', () {
                        toque('paso');
                        setState(() => _tapado = false);
                      }, key: const ValueKey('soy_yo'), color: p.quien == 0 ? hueso : cian)
                    : BotonNoche('Sellar el sobre', _sella, key: const ValueKey('sellar')),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- Escuela

class _Leccion {
  const _Leccion(this.t, this.filas, {this.fin = '', this.mecha = 10, this.carga = 0, this.bajas = 1, this.restos = const [], this.almas = const {}, this.chalecos = const {}, this.armas = const {}, this.cosas = const {}, this.meta});
  final String t, fin;
  final List<String> filas;
  final int mecha, carga, bajas;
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
}

final _lecciones = [
  const _Leccion('Comer es apuñalar. Toca la torre y después a quien tiene delante.', ['..p..', '.....', '.....', '..T..', '.....'], fin: 'Apuñala y ocupa su sitio. Nadie empieza con pistola.'),
  const _Leccion('El peón anda de frente, pero ataca en diagonal.', ['.....', '..tc.', '..P..', '.....', '.....'], fin: 'Por eso no podía con la torre.'),
  const _Leccion('Son muchos. Busca algo que explote.', ['.....', '.ppp.', '.p*..', '.....', '..T..'], bajas: 4, fin: 'El barril alcanza a las ocho casillas de alrededor.'),
  _Leccion('Si no hay bajas, el suelo agrietado se cae. ¡Saca al rey de ahí!', const ['R....', '.....', '.....', '....p', '.....'], mecha: 1, meta: (a) => a.cuantas(0) == 1, fin: 'Siempre lo verás venir.'),
  _Leccion('Eso del suelo es de quien se pare encima. Cómete la manzana con el peón.', const ['..t..', '.....', '.....', '..P..', '.....'], cosas: const {12: Cosa.manzana}, meta: (a) => a.tab.any(esForzudo), fin: 'Forzudo: aguanta un golpe y, al moverse, empuja a los rivales de al lado.'),
  _Leccion('La ficha tira de la máquina. Cógela con el caballo, a ver qué te toca.', const ['.p.p.', '.....', '.....', '.....', '.C...'], cosas: const {12: Cosa.ficha}, meta: (a) => a.cosas.isEmpty, fin: 'Dos iguales, premio. Tres iguales, a lo grande.'),
  const _Leccion('Tu torre se ha ganado una escopeta: ataca sin moverse y alcanza también a los lados.', ['.....', '.ppp.', '..T..', '.....', '.....'], armas: {12: Arma.escopeta}, bajas: 3, fin: 'Las armas se gastan al usarlas. Después, otra vez a cuchillo.'),
  _Leccion('Tu peón lleva una cesta. Lánzasela a la dama.', const ['..d..', '.....', '..P..', '.....', '.....'], armas: const {12: Arma.cesta}, meta: (a) => a.tab.any(atrapada), fin: 'Quien está debajo pierde un turno, y tú repites.'),
  _Leccion('Quien mata se queda con el alma de su víctima. Hazte con la del caballo.', const ['p....', '.....', '.....', '.....', 'T...c'], meta: (a) => a.tab.any((c) => c != 0 && almaDe(c) == Ficha.caballo), fin: 'Ahora se mueve como torre y como caballo.'),
  const _Leccion('Tienes el poder cargado. Toca la bala de abajo y suelta el cañonazo de la torre.', ['p....', 'p....', 'p....', '.....', 'T....'], carga: Arena.cargaLlena, bajas: 3, fin: 'Cada pieza tiene el suyo.'),
  const _Leccion('Llevan chaleco, pero tu torre tiene alma de alfil: su cañonazo los atraviesa.', ['p....', 'p....', 'p....', '.....', 'T....'], carga: Arena.cargaLlena, bajas: 3, almas: {20: Ficha.alfil}, chalecos: {0, 5, 10}, fin: 'Cada alma mejora el poder de una forma. Y se gasta.'),
  _Leccion('Las bajas dejan materiales. Con dos huesos y una pólvora sale un caballo: toca los cuatro huecos.', const ['....p', '.....', '.....', '.....', 'P....'], restos: const [Resto.hueso, Resto.polvora, Resto.hueso], meta: (a) => a.cuantas(0) == 2, fin: 'Hay diez recetas. Ya sabes jugar.'),
];

/// Las primeras bastan para jugar. El resto son trucos, para cuando apetezca.
const _basicas = 6;

/// Tableros de una jugada para aprender haciendo.
class Escuela extends StatefulWidget {
  const Escuela({super.key});
  @override
  State<Escuela> createState() => _EscuelaState();
}

class _EscuelaState extends State<Escuela> with TickerProviderStateMixin {
  late final Escena escena = Escena(this);
  int n = 0, _fallos = 0;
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
    final bien = l.meta?.call(a) ?? a.bajas[0] >= l.bajas;
    if (bien) {
      Sonido.toca('moneda8');
      setState(() => _hecho = true);
    } else {
      await escena.espera(500);
      if (!mounted) return;
      setState(() {
        _fallos++;
        _pon();
      });
    }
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
                pintor: TableroPintor(escena, roba: sel != null && !_poder, sel: sel, destinos: {for (final i in _destinos) i: false}, grietas: l.mecha == 1 && a.caidas == 0 ? a.agrietadas.toSet() : const {}, urgente: true, zona: _poder && sel == null ? {for (final m in a.jugadas) if (esPoder(m)) m.$1 - poder} : const {}),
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
              Navigator.pop(context);
            }, key: const ValueKey('a_jugar')), const SizedBox(height: 8)],
            _hecho
                ? BotonNoche(n == _lecciones.length - 1 ? '¡A jugar!' : (n == _basicas - 1 ? 'Ver los trucos' : 'Siguiente'), color: n == _basicas - 1 ? violeta : oro, () {
                    toque('palanca');
                    if (n == _lecciones.length - 1) {
                      Navigator.pop(context);
                      return;
                    }
                    setState(() {
                      n++;
                      _fallos = 0;
                      _pon();
                    });
                  }, key: const ValueKey('leccion'))
                : BotonNoche('Saltar', () => Navigator.pop(context), key: const ValueKey('saltar'), color: borde),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- Final

/// La mejor jugada, otra vez. Se repite al tocarla.
class _Repeticion extends StatefulWidget {
  const _Repeticion(this.x, this.nombra, {super.key, this.vuelta = false, this.repite = false, this.sigue = const [], this.alto = 250, this.acaba});
  final double alto;
  final Proeza x;

  /// Lo que vino después de la jugada.
  final List<Jugada> sigue;

  /// Al terminar de verse sola, no al repetirla con el dedo.
  final VoidCallback? acaba;

  /// Una y otra vez, para explicar algo.
  final bool repite;

  /// Vista desde el otro lado del tablero.
  final bool vuelta;
  final String Function(int) nombra;
  @override
  State<_Repeticion> createState() => _RepeticionState();
}

class _RepeticionState extends State<_Repeticion> with TickerProviderStateMixin {
  late final Escena escena = Escena(this)
    ..velocidad = .8
    ..nombra = widget.nombra;
  bool _va = false;
  Arena _ve(Arena a) => widget.vuelta ? a.vuelta() : a;
  late final Arena _antes = _ve(widget.x.antes);

  @override
  void initState() {
    super.initState();
    escena.pon(_antes);
    unawaited(_sola());
  }

  @override
  void dispose() {
    escena.dispose();
    super.dispose();
  }

  Future<void> _sola() async {
    await _otra(700);
    if (widget.acaba == null) return;
    await escena.espera(1100);
    if (mounted && !_va) widget.acaba?.call();
  }

  Future<void> _otra(int antes) async {
    if (_va) return;
    _va = true;
    escena
      ..pon(_antes)
      ..nuevaRonda();
    await escena.espera(antes);
    if (!mounted) return;
    var a = widget.x.antes;
    for (final m in [widget.x.jugada, ...widget.sigue]) {
      if (a != widget.x.antes) await escena.espera(350);
      if (!mounted) return;
      final ev = <Evento>[], fin = a.juega(m, ev);
      await escena.representa(widget.vuelta ? fin.sucesosVueltos(ev) : ev, _ve(fin), a.turno);
      a = fin;
    }
    _va = false;
    if (!widget.repite || PolvoraJuego.quieto) return;
    await escena.espera(1400);
    if (mounted) unawaited(_otra(500));
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Repetir la mejor jugada',
        excludeSemantics: true,
        child: GestureDetector(
          key: const ValueKey('repite'),
          onTap: () => _otra(200),
          child: SizedBox(height: widget.alto, child: TableroTactil(escena: escena, arena: _antes, pintor: TableroPintor(escena, lugar: _antes.via >= 0 ? 2 : 0, via: _antes.via))),
        ),
      );
}

/// Los golpes más brutos, uno detrás de otro. Con los números se vuelve a cualquiera.
class _Golpes extends StatefulWidget {
  const _Golpes(this.l, this.nombra, {this.vuelta = false});
  final List<Proeza> l;
  final bool vuelta;
  final String Function(int) nombra;
  @override
  State<_Golpes> createState() => _GolpesState();
}

class _GolpesState extends State<_Golpes> {
  int n = 0;

  /// Si se elige uno con el dedo, ya no pasan solos.
  bool _solos = true;

  void _pasa() {
    if (_solos && n < widget.l.length - 1 && !PolvoraJuego.quieto) setState(() => n++);
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.l[n], relato = '${x.relato[0].toUpperCase()}${x.relato.substring(1)}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Repeticion(x, widget.nombra, key: ValueKey('golpe$n'), vuelta: widget.vuelta, acaba: _pasa),
      const SizedBox(height: 6),
      Text(x.autor.isEmpty ? relato : '${x.autor}: ${x.relato}', key: const ValueKey('relato'), textAlign: TextAlign.center, style: tx(18)),
      Text('${x.puntos} puntos', textAlign: TextAlign.center, style: tx(20, color: oro)),
      if (widget.l.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < widget.l.length; i++)
              Semantics(
                button: true,
                selected: i == n,
                label: 'Golpe ${i + 1}',
                excludeSemantics: true,
                child: GestureDetector(
                  key: ValueKey('ver_golpe$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    toque('papel');
                    setState(() {
                      n = i;
                      _solos = false;
                    });
                  },
                  child: Container(width: 56, height: 46, margin: const EdgeInsets.symmetric(horizontal: 5), alignment: Alignment.center, decoration: marca(noche, filo: i == n ? oro : borde), child: Text('${i + 1}', style: tx(20, color: i == n ? oro : hueso))),
                ),
              ),
          ]),
        ),
    ]);
  }
}

/// Las partidas de hoy en este móvil, contando la que acaba de terminar.
List<int> _cuentaDeHoy(Partida p) => [for (final b in [0, 1]) p.marcador[b] + (p.campeon == b ? p.enJuego : 0)];

class _Final extends StatelessWidget {
  const _Final({required this.p, required this.nombre, required this.otra, required this.mio, this.red, this.quiere = false, this.quiero = false, this.cambio, this.estrena, this.racha, this.record = 0, this.juntos});
  final Partida p;

  /// A medias con la máquina: cómo se ha decidido.
  final Balance? juntos;

  /// Contra el móvil: su nivel antes y ahora, y la pieza del juego que se abre en la próxima.
  final (int, int)? cambio;
  final Parte? estrena;

  /// Las cartas con las que se ha jugado, las victorias seguidas que quedan y si toca elegir otra.
  final (int, int, bool)? racha;

  /// El golpe con más puntos de quien tiene este móvil.
  final int record;
  final bool Function(int) mio;
  final Duelo? red;

  /// Quién ha pedido ya la revancha: la otra persona y yo.
  final bool quiere, quiero;
  final String Function(int) nombre;
  final VoidCallback otra;

  @override
  Widget build(BuildContext context) {
    final g = p.campeon!, bien = mio(g), lado = p.duelo ? g : 0;
    final yo = red?.lado ?? 0, t = red != null ? (bien ? '¡Duelo ganado!' : 'Gana ${red!.rival}') : p.duelo ? (p.personas == 2 ? '¡Gana ${nombre(g)}!' : (g == 0 ? (juntos != null ? '¡Habéis ganado!' : p.grande ? '¡Has ganado!' : '¡Duelo ganado!') : juntos != null ? 'Gana el rival' : p.grande ? 'Gana el móvil' : 'Gana la app')) : (g == 0 ? '¡Asalto completo!' : 'Fin del asalto');
    final el = juntos != null ? 'El siguiente rival' : 'El móvil';
    int duelos(int b) => red!.marcador[b] + (b == g ? p.enJuego : 0);
    final sub = red != null
        ? '${p.victorias[yo]} a ${p.victorias[1 - yo]}. Duelos de hoy: tú ${duelos(yo)}, ${red!.rival} ${duelos(1 - yo)}'
        : p.grande ? '${p.arena.hechas == 1 ? 'En una jugada' : 'En ${p.arena.hechas} jugadas'}${p.retirado != null ? ', por retirada' : p.enJuego > 1 ? '. Valía doble' : ''}${p.personas == 2 ? '. Vais ${_cuentaDeHoy(p).join(' a ')}' : ''}' : p.duelo ? '${p.victorias[0]} a ${p.victorias[1]}' : (g == 0 ? 'Has limpiado los nueve tableros en ${dificultades[p.nivel].toLowerCase()}.' : 'Has caído en el tablero ${p.ronda + 1} de ${tableros.length}${p.esJefe ? ', ante ${p.jefe.nombre}' : ''}.');
    // En el asalto, quien no está vivo al acabar va al cementerio.
    final vivas = {for (final c in [...p.arena.tab, ...p.arena.reservas[0]]) idDe(c)}, todas = [...p.ejercitos[lado], ...p.reservas[lado]];
    final banda = p.duelo ? todas : [for (final x in todas) if (vivas.contains(x.id)) x], caidos = p.duelo ? const <Pistolero>[] : [...p.caidos[0], for (final x in todas) if (!vivas.contains(x.id)) x];
    int orden(Pistolero a, Pistolero b) => b.bajas - a.bajas;
    final mejor = ([...todas, ...caidos]..sort(orden)).first;
    banda.sort(orden);
    caidos.isEmpty ? null : caidos.sort(orden);
    Widget titulo(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, textAlign: TextAlign.center, style: tx(20, color: oro)));
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: tx(36, color: bien ? oro : sangre))),
            Text(sub, textAlign: TextAlign.center, style: tx(18)),
            const SizedBox(height: 10),
            if (cambio case (final a, final b)?)
              _Caja(
                child: Row(children: [
                  Dibujo('ascenso', 40, apagado: b <= a),
                  const SizedBox(width: 12),
                  Expanded(child: Text(b > a ? '$el sube al nivel $b. Lo vas a notar.' : b < a ? '$el baja al nivel $b, para que esté reñido.' : '$el sigue en el nivel $b.', style: tx(18))),
                ]),
              ),
            if (juntos case final b? when b.cuento.isNotEmpty) _CuentaCentauro(b),
            if (racha case (final cartas, final n, final toca)? when n > 0 || cartas > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _Caja(
                  borde: n > 0 ? oro : sangre,
                  child: Row(children: [
                    Dibujo('cartas', 40, apagado: n == 0),
                    const SizedBox(width: 12),
                    Expanded(child: Text(n > 0 || p.retirado == 0 ? '${n > 0 ? 'Racha de $n. ' : ''}${toca ? 'Te toca elegir un trato.' : !bien ? 'Te has escapado: sigue en pie, con tus cartas.' : 'Vas con todas las cartas que caben.'}' : 'Se acabó la racha: ${cartas == 1 ? 'pierdes tu carta' : 'pierdes tus $cartas cartas'}.', style: tx(18))),
                  ]),
                ),
              ),
            if (estrena case final x?)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _Caja(
                  borde: oro,
                  child: Row(children: [
                    Dibujo(_dibujoParte[x]!, 44),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('En la próxima estrenas', style: tx(16, color: cian)), Text(x.nombre, style: tx(21, color: oro)), Text('${x.texto}.', style: tx(16))])),
                  ]),
                ),
              ),
            if (!p.grande) _Caja(
              margen: 8,
              child: Column(children: [
                Text('Partida ${p.matricula}', key: const ValueKey('matricula'), style: tx(20, color: oro)),
                Text('Contando cada opción y cada golpe de suerte, podían haber salido tantas partidas distintas como un 1 seguido de ${p.caminos.round()} ceros.', textAlign: TextAlign.center, style: tx(15)),
              ]),
            ),
            if (p.retos > 0) Text('Retos cumplidos: ${p.retos}', textAlign: TextAlign.center, style: tx(17, color: oro)),
            if (p.proezas.isNotEmpty) ...[titulo(p.proezas.length == 1 ? 'El golpe de la partida' : 'Los ${const ['dos', 'tres'][p.proezas.length - 2]} golpes más brutos'), _Golpes(p.proezas, (c) => _busca(c)?.nombre ?? '', vuelta: yo == 1), if (record > 0) Text('Tu récord: $record', textAlign: TextAlign.center, style: tx(17, color: cian))],
            if (mejor.bajas > 0) ...[
              titulo('Quien más ha apuñalado'),
              _Caja(borde: oro, child: Row(children: [Dibujo(mejor.f.name, 64, bando: lado), const SizedBox(width: 12), Expanded(child: Text('${mejor.nombre}, ${mejor.f.nombre.toLowerCase()}\n${_cuantas(mejor.bajas)}', style: tx(21)))])),
            ],
            if (banda.isNotEmpty && !p.grande) ...[titulo(p.duelo ? 'La banda' : 'Quienes vuelven a casa'), Wrap(alignment: WrapAlignment.center, runSpacing: 6, children: [for (final x in banda) _Retrato(x, bando: lado)])],
            if (caidos.isNotEmpty) ...[
              titulo('Quienes se quedaron por el camino'),
              Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 10, children: [
                for (final x in caidos)
                  SizedBox(
                    width: 74,
                    child: Column(children: [
                      const Dibujo('lapida', 58),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(x.nombre, style: tx(16))),
                      Text('${x.f.nombre.toLowerCase()}\n${x.bajas == 0 ? 'sin bajas' : _cuantas(x.bajas)}', textAlign: TextAlign.center, style: tx(13, color: cian)),
                    ]),
                  ),
              ]),
            ],
            for (final c in p.cartuchos[lado]) Padding(padding: const EdgeInsets.only(top: 12), child: _Linea(c)),
            for (final x in Duo.de(p.cartuchos[lado])) _LineaDuo(x),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: Row(children: [
          SizedBox(width: 100, child: BotonNoche('Salir', () => Navigator.maybePop(context), key: const ValueKey('salir'), color: violeta)),
          const SizedBox(width: 10),
          Expanded(
            child: BotonNoche(quiero ? 'Esperando a ${red!.rival}…' : quiere ? '¡${red!.rival} quiere revancha!' : (racha?.$3 ?? false ? 'Elegir trato' : p.grande && p.personas == 1 && red == null ? 'Otra partida' : p.duelo ? 'Revancha' : 'Otro asalto'), quiero ? null : () {
              toque('palanca');
              otra();
            }, key: const ValueKey('otra')),
          ),
        ]),
      ),
    ]);
  }

  Pistolero? _busca(int c) {
    for (final x in [...p.ejercitos[0], ...p.reservas[0], ...p.caidos[0], ...p.ejercitos[1], ...p.reservas[1]]) {
      if (idDe(c) != 0 && x.id == idDe(c)) return x;
    }
    return null;
  }
}
