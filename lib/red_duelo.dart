/// Un duelo entre dos móviles, para cualquier juego. Quien abre guarda la partida buena, revisa cada orden y la reparte;
/// los dos la cumplen igual. Aquí está lo que no depende del juego: presentarse, cortarse y volver, las frases y la revancha.
/// Cada juego dice cómo es su partida (`P`) y qué órdenes valen: `polvora_red.dart`, `bancales_red.dart`.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'red.dart';
import 'red_cerca.dart';
import 'red_lejos.dart';

typedef Orden = List<Object?>;

/// Por dónde se juega con el móvil de otra persona.
enum Camino {
  lejos,
  cerca,
  wifi;

  static List<Camino> get hay => [if (hayInternet) lejos, if (hayBluetooth) cerca, wifi];
}

/// Un extremo del duelo. Las pantallas no saben si es el que abre o el que entra.
abstract class Extremo<P> extends ChangeNotifier {
  Extremo(this.lado, this.yo);

  /// 0 quien abre, 1 quien entra. Cada cual se ve abajo.
  final int lado;
  final Yo yo;
  String rival = '';

  /// La partida desde la que empezar a cumplir órdenes. Cambia de número cada vez que se manda entera.
  P? estado;
  int vez = 0;

  /// Lo que ha pasado y la pantalla aún no ha representado.
  final cola = Queue<(int, Orden)>();

  /// Duelos ganados por cada lado desde que se abrió.
  List<int> marcador = [0, 0];

  /// La pantalla lo apunta al llegar al final, para no preguntar al salir.
  bool acabado = false;
  bool get corta;
  String? get cerrada => null;
  final _frases = StreamController<(int, int)>.broadcast();
  Stream<(int lado, int frase)> get dichas => _frases.stream;
  bool _muerto = false;

  /// Pide hacer algo. Si vale, vuelve por la cola.
  void pide(Orden o);
  void dice(int n);

  void _empieza(P p) {
    vez++;
    cola.clear();
    acabado = false;
    estado = p;
  }

  void _avisa() {
    if (!_muerto) notifyListeners();
  }

  @override
  void dispose() {
    _muerto = true;
    _frases.close();
    super.dispose();
  }
}

/// Quien abre. `buena` es la partida de verdad: la pantalla juega con una copia.
abstract class Abierto<P> extends Extremo<P> {
  Abierto(Yo yo, {required this.juego, required this.cuantasFrases, this.buena}) : super(0, yo);

  /// El nombre del juego en la red: quien viene de otro no entra.
  final String juego;
  final int cuantasFrases;
  P? buena;
  Cable? _c;
  String _id = '';
  final _quieren = <int>{};
  final _ultimaFrase = [DateTime(2000), DateTime(2000)];
  late final _puerta = Puerta(alLlegar: _oye, alCortar: _seCorta, conocido: (c) => c == _c);

  /// La partida que toca; `antes` es la que se acaba de jugar, si la hay.
  P nueva(P? antes);
  Mensaje escribe(P p);
  P lee(Mensaje m);

  /// Cumple la orden en `buena` y la reparte, si vale.
  void orden(int b, Orden o);

  Future<void> abre({required int enPuerto}) => _puerta.abre(enPuerto);

  /// Abrir por internet o por Bluetooth.
  Future<T> abrePor<T extends Boca>(T Function(Puerta) f) async {
    final b = f(_puerta);
    _boca = b;
    await b.abre();
    return b;
  }

  /// Deja el duelo abierto por ese camino y devuelve el código para entrar, si hace falta. Si no puede, dice por qué.
  Future<String?> abreEn(Camino c, int puerto) async {
    switch (c) {
      case Camino.lejos:
        return (await abrePor(Sala.new)).codigo;
      case Camino.cerca:
        await abrePor((p) => Faro(p, juego));
        return null;
      case Camino.wifi:
        final r = await redes();
        if (r.isEmpty) throw const NoSePuede('No estás en ninguna wifi. Conéctate a una o comparte la de tu móvil.');
        await abre(enPuerto: puerto);
        return codigoDe(r.first);
    }
  }

  Boca? _boca;
  int? get enPuerto => _puerta.numero;

  @override
  bool get corta => estado != null && _c == null;

  void _seCorta(Cable c) {
    if (c != _c) return;
    _c = null;
    _avisa();
  }

  void _oye(Cable c, Mensaje m) {
    switch (m['t']) {
      case 'quien':
        c.manda({'t': 'soy', 'nombre': yo.nombre, 'cara': yo.cara, 'cuantos': _c == null ? 1 : 2, 'empezada': _c != null});
      case 'hola':
        final l = Llegada(m);
        if (!l.version) return unawaited(c.despide({'t': 'no', 'por': 'Las dos apps tienen que tener la misma versión.'}));
        if (l.juego != juego) return unawaited(c.despide({'t': 'no', 'por': 'Esa partida es de otro juego de Sobremesa.'}));
        if (!l.vale || l.id == yo.id) return c.corta();
        if (_c != null && l.id != _id) return unawaited(c.despide({'t': 'no', 'por': 'Ya hay dos personas en ese duelo.'}));
        final viejo = _c;
        _c = c;
        if (viejo != c) viejo?.corta();
        _id = l.id;
        rival = l.nombre;
        buena ??= nueva(null);
        // Quien abre solo empieza de nuevo la primera vez; quien vuelve se pone al día.
        if (estado == null) _empieza(lee(_copia()));
        _manda();
        _avisa();
      case 'pide' when c == _c && m['o'] is List:
        if (buena != null) orden(1, (m['o'] as List).cast<Object?>());
      case 'dice' when c == _c && m['n'] is int:
        _dicho(1, m['n'] as int);
      case 'adios' when c == _c:
        c.corta();
    }
  }

  Mensaje _copia() => jsonDecode(jsonEncode(escribe(buena as P))) as Mensaje;
  void _manda() => _c?.manda({'t': 'estado', 'juego': juego, 'p': _copia(), 'rival': yo.nombre, 'marcador': marcador});

  @protected
  void reparte(int b, Orden o) {
    cola.add((b, o));
    _c?.manda({'t': 'orden', 'b': b, 'o': o});
    _avisa();
  }

  /// Uno quiere la revancha. Cuando la quieren los dos, se apunta quién ganó (`gana`: un lado o nulo) y empieza.
  @protected
  void otra(int b, int? gana, [int vale = 1]) {
    _quieren.add(b);
    if (_quieren.length < 2) return reparte(b, ['quiere']);
    _quieren.clear();
    marcador = [for (final k in [0, 1]) marcador[k] + (gana == k ? vale : 0)];
    buena = nueva(buena);
    _empieza(lee(_copia()));
    _manda();
    _avisa();
  }

  void _dicho(int b, int n) {
    final ya = DateTime.now();
    if (n < 0 || n >= cuantasFrases || ya.difference(_ultimaFrase[b]).inMilliseconds < 800) return;
    _ultimaFrase[b] = ya;
    if (!_muerto) _frases.add((b, n));
    _c?.manda({'t': 'dice', 'b': b, 'n': n});
  }

  @override
  void pide(Orden o) => buena == null ? null : orden(0, o);
  @override
  void dice(int n) => _dicho(0, n);

  @override
  void dispose() {
    super.dispose();
    _puerta.cierra();
    _boca?.cierra();
  }
}

/// Quien entra. Por la wifi, con una dirección; por los demás caminos, con `llama`.
abstract class Invitado<P> extends Extremo<P> {
  Invitado(Yo yo, {required this.juego, InternetAddress? donde, int? enPuerto, Future<Via> Function()? llama, Duration paciencia = const Duration(minutes: 3)}) : super(1, yo) {
    final saluda = yo.saludo(juego);
    _enlace = llama != null
        ? Enlace.por(llama, saluda: saluda, alLlegar: _oye, alCambiar: _avisa, paciencia: paciencia)
        : Enlace(donde!, enPuerto!, saluda: saluda, alLlegar: _oye, alCambiar: _avisa, paciencia: paciencia);
  }
  final String juego;
  late final Enlace _enlace;
  P lee(Mensaje m);
  @override
  bool get corta => _enlace.reconecta;
  @override
  String? get cerrada => _enlace.cerrada;

  void _oye(Mensaje m) {
    switch (m['t']) {
      case 'estado':
        if ((m['juego'] ?? 'polvora') != juego) return _enlace.cierra('Esa partida es de otro juego de Sobremesa.');
        rival = '${m['rival']}';
        marcador = (m['marcador'] as List).cast<int>().toList();
        _empieza(lee(m['p'] as Mensaje));
      case 'orden':
        cola.add((m['b'] as int, (m['o'] as List).cast<Object?>()));
      case 'dice':
        if (!_muerto) _frases.add((m['b'] as int, m['n'] as int));
        return;
    }
    _avisa();
  }

  @override
  void pide(Orden o) => _enlace.manda({'t': 'pide', 'o': o});
  @override
  void dice(int n) => _enlace.manda({'t': 'dice', 'n': n});

  @override
  void dispose() {
    super.dispose();
    _enlace.deja();
  }
}
