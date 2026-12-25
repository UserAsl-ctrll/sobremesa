part of 'aldea.dart';

/// Lo que se oye en Empalizada. El fondo (música y ambiente) sale de cómo está la aldea; los golpes, de lo que se está viendo.
/// Los sonidos los calcula `herramientas/sonidos_empalizada.py`.

/// Un sonido de Empalizada, de `assets/sonidos/aldea/`.
void _son(String n, {double fuerza = 1, bool seco = false}) => Sonido.toca('aldea/$n.mp3', fuerza: fuerza, seco: seco);

/// Tocar un botón. Aquí son de madera, y suenan a madera.
void _toque([String n = 'toque']) {
  HapticFeedback.selectionClick();
  _son(n, seco: true);
}

/// Qué música toca. Manda lo que asusta; si no, la hora.
String musicaDe(Aldea a) => a.fuera
    ? a.visita != null ? 'tension' : a.noche ? 'noche' : 'calma'
    : a.ataque || a.guerra ? 'horda' : (a.hordaCerca ?? 0) > .3 ? 'tension' : a.noche ? 'noche' : 'calma';

/// El ambiente. De `cerca` (0, el valle entero; 1, encima de la gente) depende lo que solo se oye al lado: `fuego` y `agua`, de 0 a 1, son lo próximos que quedan a donde se mira.
Map<String, double> ambienteDe(Aldea a, {double cerca = 0, double fuego = 0, double agua = 0}) => {
      if (a.ventisca) 'ventisca': .5 - .15 * cerca else 'viento': (a.verde ? .22 : .6) - .15 * cerca,
      if (a.verde && !a.noche) 'pajaros': .5,
      if (fuego > 0 && a.madera > 0) 'fuego': fuego * (.15 + .6 * cerca),
      if (agua > 0) 'agua': agua * (a.verde ? .55 : .35) * cerca,
    };

/// Quien quiera fondo crea uno y lo cierra al irse. Si hay varios, suena el último: la película calla a la aldea, y al acabar vuelve.
class Oido {
  Oido(this.quiere) {
    _pila.add(this);
    _vida ??= AppLifecycleListener(onHide: _calla, onShow: _late);
    _late();
  }

  /// La música que toca y su ambiente. Se pregunta varias veces por segundo.
  final (String?, Map<String, double>) Function() quiere;

  /// Se puede quitar la música y dejar lo demás.
  static bool musica = true;

  static final _pila = <Oido>[];
  static AppLifecycleListener? _vida;
  static Timer? _reloj;
  static String? _tema;
  static double _lleva = 0;
  static const _cada = .12, _susto = {'horda', 'tension'};

  void cierra() {
    _pila.remove(this);
    if (_pila.isNotEmpty) return;
    _reloj?.cancel();
    _reloj = null;
    _vida?.dispose();
    _vida = null;
    _tema = null;
    Sonido.sinFondo();
  }

  static void _late() => _reloj ??= Timer.periodic(const Duration(milliseconds: 120), (_) => _paso());

  static void _calla() {
    _reloj?.cancel();
    _reloj = null;
    Sonido.fondo(const {}, 99);
  }

  static void _paso() {
    final (pide, ambiente) = _pila.last.quiere();
    // Con el tiempo deprisa, el día y la noche se persiguen: la música no. Un susto sí entra al momento.
    _lleva += _cada;
    if (pide != _tema && (_tema == null || _lleva > 20 || _susto.contains(pide) || _susto.contains(_tema))) {
      _tema = pide;
      _lleva = 0;
    }
    Sonido.fondo({
      for (final e in ambiente.entries) 'aldea/${e.key}.mp3': e.value,
      if (musica && _tema != null) 'aldea/$_tema.mp3': _tema == 'horda' ? .85 : .6,
    }, _cada, tarda: _susto.contains(_tema) ? 1.5 : 4);
  }
}

/// Lo que se oye suelto en el mapa: cada golpe cuando cae, tus pasos, y los bichos de la noche.
class _Golpes {
  _Golpes(this.m);
  final Mundo m;
  final _z = Random();
  int _pie = 0, _hora = -1;
  double _ultimo = 0, _gime = 0, _nocturno = 7;

  /// Uno de los que van numerados.
  void _uno(String n, int cuantos, double fuerza) => _son('$n${1 + _z.nextInt(cuantos)}', fuerza: fuerza, seco: true);

  void oye(double dt, Size marco) {
    final a = m.a, r = m.reloj;
    _animales(a, dt);
    if (m.enValle || marco.isEmpty) return;
    // Lo que queda a un lado de la pantalla suena más flojo, y lo que no se ve no suena.
    final media = marco.shortestSide / m.escala / 2, cerca = m.cerca;
    double llega(Offset o) => (1.25 - (o - m.vista).distance / media).clamp(0, 1) * (.25 + .75 * cerca);

    final pie = m.pisadas(Mundo.tu);
    if (pie != _pie) {
      _pie = pie;
      if (a.enPie) _uno(m.nevada ? 'nieve' : 'tierra', 4, .55 * llega(deP(a.yo.sitio)));
    }
    // Con veinte personas trabajando se oiría un granizo: uno cada vez, y sin atropellarse.
    if (r - _ultimo < .07) return;
    for (final (o, donde) in golpesDesde(m, r - dt)) {
      final f = llega(donde);
      if (f <= .05) continue;
      _ultimo = r;
      // Las paladas suenan a nieve, o a tierra.
      if (o == Oficio.constructor && a.casas.any((h) => !h.hecha && h.avance < Casa.limpiar && (deP(h.sitio) - donde).distance < 3)) {
        _uno(m.nevada ? 'nieve' : 'tierra', 4, f * .8);
        break;
      }
      final (n, x) = switch (o) { Oficio.lenador => ('hacha', .8), Oficio.cantero => ('pico', .7), Oficio.herrero => ('yunque', .6), Oficio.carnicero => ('hacha', .4), _ => ('martillo', .6) };
      _uno(n, 3, f * x);
      break;
    }
  }

  void _animales(Aldea a, double dt) {
    if (a.zombis.isNotEmpty && (_gime -= dt) < 0) {
      _gime = 1.2 + _z.nextDouble() * 4 / (1 + a.zombis.length * .15);
      _uno('gemido', 3, a.ataque ? .8 : .35);
    }
    if (a.noche && !a.ataque && (_nocturno -= dt) < 0) {
      _nocturno = 25 + _z.nextDouble() * 45;
      _son(!a.verde && _z.nextBool() ? 'lobo' : 'buho', fuerza: .4);
    }
    final h = a.hora.floor();
    if (h == 6 && _hora == 5 && a.enCasa(Especie.gallina) > 0) _son('gallo', fuerza: .5);
    _hora = h;
  }

  /// El perro avisa.
  static void ladra(Aldea a) {
    if (a.enCasa(Especie.perro) > 0) _son('ladrido', fuerza: .8);
  }
}

/// Quitar y poner el sonido y la música. En verde, lo que está puesto.
class _Volumen extends StatefulWidget {
  const _Volumen(this.memoria);
  final Memoria memoria;
  @override
  State<_Volumen> createState() => _VolumenState();
}

class _VolumenState extends State<_Volumen> {
  void _musica() {
    Oido.musica = !Oido.musica;
    widget.memoria.ponNumero('aldea_musica', Oido.musica ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (k, t, si, icono, f) in [
          ('sonido', 'Sonido', Sonido.activo, Sonido.activo ? 'i_sonido' : 'i_mudo', widget.memoria.cambiaSonido),
          ('musica', 'Música', Sonido.activo && Oido.musica, 'i_musica', _musica),
        ]) ...[
          if (k == 'musica') const SizedBox(width: 10),
          Expanded(
            child: Tecla(
              key: ValueKey('vol_$k'),
              minimo: 52,
              dice: si ? 'Quitar ${k == 'musica' ? 'la música' : 'el sonido'}' : 'Poner ${k == 'musica' ? 'la música' : 'el sonido'}',
              color: si ? salvia : Tono.tabla,
              // Sin sonido no hay música que poner.
              alTocar: k == 'musica' && !Sonido.activo ? null : () {
                f();
                _toque();
                setState(() {});
              },
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icono(icono, 26),
                const SizedBox(width: 8),
                Flexible(child: Text(si ? t : '$t: no', textScaler: TextScaler.noScaling, style: ax(Letra.boton))),
              ]),
            ),
          ),
        ],
      ]);
}
