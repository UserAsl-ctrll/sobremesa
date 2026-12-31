/// El duelo de Pólvora entre dos móviles. Quien abre guarda la partida buena, revisa cada orden y la reparte;
/// los dos la cumplen igual. Las pujas no salen del móvil de quien abre hasta que están las dos.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'polvora_reglas.dart';
import 'red.dart';

const puertoDuelo = 47114;
const frases = ['¡Desenfunda!', 'Te tiembla el pulso.', 'Buen tiro.', 'Eso ha dolido.', 'Así no se apunta.', 'Te espero al amanecer.'];

/// Lo que se manda a la otra persona. Quien la recibe puede pegarla entera.
String invitacion(String codigo) => '¿Un duelo a Pólvora? Abre Pólvora, en la app Sobremesa, y toca «Con tu amigo», «Por internet», «Tengo una invitación». Allí pega este mensaje.\n\n$codigo';

typedef Orden = List<Object?>;

/// Un extremo del duelo. Las pantallas no saben si es el que abre o el que entra.
abstract class Duelo extends ChangeNotifier {
  Duelo(this.lado, this.yo);

  /// 0 quien abre, 1 quien entra. Cada cual se ve abajo.
  final int lado;
  final Yo yo;
  String rival = '';

  /// La partida desde la que empezar a cumplir órdenes. Cambia de número cada vez que se manda entera.
  Partida? estado;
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

  void _empieza(Mensaje p) {
    vez++;
    cola.clear();
    acabado = false;
    estado = Partida.deJson(p)..quien = lado;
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

class DueloAbierto extends Duelo {
  DueloAbierto(Yo yo, {Partida? sigue, this.semilla, this.partes, this.reparte, this.alGuardar}) : _p = sigue, super(0, yo);
  final int? semilla, partes;

  /// Qué trae la siguiente partida, según la que se acaba de jugar.
  final int Function(Partida?)? reparte;
  final void Function(String?)? alGuardar;
  Partida? _p;
  Cable? _c;
  String _id = '';
  final _sobres = <int?>[null, null];
  final _otra = <int>{};
  final _ultimaFrase = [DateTime(2000), DateTime(2000)];
  late final _puerta = Puerta(alLlegar: _oye, alCortar: _seCorta, conocido: (c) => c == _c);

  Future<void> abre({int enPuerto = puertoDuelo}) => _puerta.abre(enPuerto);

  /// Abrir por internet o por Bluetooth.
  Future<T> abrePor<T extends Boca>(T Function(Puerta) f) async {
    final b = f(_puerta);
    _boca = b;
    await b.abre();
    return b;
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
        if (!l.vale || l.id == yo.id) return c.corta();
        if (_c != null && l.id != _id) return unawaited(c.despide({'t': 'no', 'por': 'Ya hay dos personas en ese duelo.'}));
        final viejo = _c;
        _c = c;
        if (viejo != c) viejo?.corta();
        _id = l.id;
        rival = l.nombre;
        _p ??= Partida.red(semilla: semilla, partes: reparte?.call(null) ?? partes);
        // Quien abre solo empieza de nuevo la primera vez; quien vuelve se pone al día.
        if (estado == null) _empieza(_copia());
        _manda();
        _avisa();
      case 'pide' when c == _c && m['o'] is List:
        _orden(1, (m['o'] as List).cast<Object?>());
      case 'dice' when c == _c && m['n'] is int:
        _dicho(1, m['n'] as int);
      case 'adios' when c == _c:
        c.corta();
    }
  }

  Mensaje _copia() => jsonDecode(jsonEncode(_p!.aJson())) as Mensaje;
  void _manda() => _c?.manda({'t': 'estado', 'p': _copia(), 'rival': yo.nombre, 'marcador': marcador});

  void _reparte(int b, Orden o) {
    cola.add((b, o));
    _c?.manda({'t': 'orden', 'b': b, 'o': o});
    _avisa();
  }

  void _orden(int b, Orden o) {
    final p = _p;
    if (p == null) return;
    switch (o) {
      case ['puja', final int n] when p.fase == Fase.subasta && !p.selladas && n >= 0 && n <= p.fondos[b]:
        _sobres[b] = n;
        if (_sobres case [final int x, final int y]) {
          _sobres.fillRange(0, 2, null);
          p.hace(b, ['pujas', x, y]);
          _reparte(b, ['pujas', x, y]);
        } else {
          _reparte(b, ['sellado']);
        }
      case ['otra'] when p.fase == Fase.fin:
        _otra.add(b);
        if (_otra.length < 2) return _reparte(b, ['quiere']);
        _otra.clear();
        marcador = [for (final k in [0, 1]) marcador[k] + (p.campeon == k ? p.enJuego : 0)];
        _p = Partida.red(semilla: semilla == null ? null : semilla! + marcador[0] + marcador[1], partes: reparte?.call(p) ?? p.partes);
        _empieza(_copia());
        _manda();
        _avisa();
      default:
        if (!p.vale(b, o)) return;
        p.hace(b, o);
        _reparte(b, o);
    }
    alGuardar?.call(_p!.fase == Fase.fin ? null : jsonEncode(_p!.aJson()));
  }

  void _dicho(int b, int n) {
    final ya = DateTime.now();
    if (n < 0 || n >= frases.length || ya.difference(_ultimaFrase[b]).inMilliseconds < 800) return;
    _ultimaFrase[b] = ya;
    if (!_muerto) _frases.add((b, n));
    _c?.manda({'t': 'dice', 'b': b, 'n': n});
  }

  @override
  void pide(Orden o) => _orden(0, o);
  @override
  void dice(int n) => _dicho(0, n);

  @override
  void dispose() {
    super.dispose();
    _puerta.cierra();
    _boca?.cierra();
  }
}

class DueloInvitado extends Duelo {
  DueloInvitado(Yo yo, InternetAddress donde, {int enPuerto = puertoDuelo, Duration paciencia = const Duration(minutes: 3)}) : super(1, yo) {
    _enlace = Enlace(donde, enPuerto, saluda: yo.saludo, alLlegar: _oye, alCambiar: _avisa, paciencia: paciencia);
  }

  /// Entrar por internet o por Bluetooth.
  DueloInvitado.por(Yo yo, Future<Via> Function() llama, {Duration paciencia = const Duration(minutes: 3)}) : super(1, yo) {
    _enlace = Enlace.por(llama, saluda: yo.saludo, alLlegar: _oye, alCambiar: _avisa, paciencia: paciencia);
  }
  late final Enlace _enlace;
  @override
  bool get corta => _enlace.reconecta;
  @override
  String? get cerrada => _enlace.cerrada;

  void _oye(Mensaje m) {
    switch (m['t']) {
      case 'estado':
        rival = '${m['rival']}';
        marcador = (m['marcador'] as List).cast<int>().toList();
        _empieza(m['p'] as Mensaje);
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
