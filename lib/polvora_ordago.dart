/// Lo que se cuenta y lo que se apuesta en Pólvora: los puntos de un golpe, los tratos de la racha y el órdago.
part of 'polvora_reglas.dart';

// ------------------------------------------------------------ La cuenta del golpe

/// Los puntos que da un suceso a quien juega. No sirven para ganar: miden lo bruto que ha sido el golpe.
int puntosDe(Evento e, int yo) => switch (e.$1) {
      Suceso.muere when bandoDe(e.$4) != yo => 10 * (fichaDe(e.$4).valor + 3),
      Suceso.rueda || Suceso.choca || Suceso.rebota || Suceso.explota => 20,
      _ => 0,
    };

/// Lo que suma acabar la partida.
const porRematar = 50;

/// Cada sumando de una jugada, en orden. Con uno solo no hay cuenta que enseñar.
List<int> cuentaGolpe(List<Evento> ev, int yo, int? ganador) => [for (final e in ev) if (puntosDe(e, yo) case final n when n > 0) n, if (ganador == yo) porRematar];

/// Cómo se llama un golpe según lo que suma.
String nombreGolpe(int n) => switch (n) { < 140 => '¡Toma!', < 200 => '¡Menuda tunda!', < 280 => '¡Carnicería!', _ => '¡El acabose!' };

// ------------------------------------------------------------ El trato

/// Tras ganar al móvil: una carta para ti y otra para él.
typedef Trato = ({Cartucho tuya, Cartucho suya});

/// Las que puede llevarse el móvil: las más suaves, medidas con `herramientas/polvora.dart locas`, y ninguna de las que ya trae un ejército.
const pegas = [Cartucho.bayoneta, Cartucho.granada, Cartucho.pistolero, Cartucho.perforante, Cartucho.doble, Cartucho.recarga, Cartucho.frio];

/// De la que menos cambia una partida a la que más, medido con `herramientas/polvora.dart locas`.
const fuerzas = [Cartucho.mula, Cartucho.recarga, Cartucho.perforante, Cartucho.perdigones, Cartucho.pistolero, Cartucho.bayoneta, Cartucho.matrioska, Cartucho.frio, Cartucho.kamikaze, Cartucho.corona, Cartucho.rebote, Cartucho.piromano, Cartucho.reguero, Cartucho.granada, Cartucho.doble];

/// Tres tratos distintos, sin repetir lo que ya lleva cada cual y solo con lo que ya se ha abierto.
///
/// Las cartas se relacionan de dos maneras. Si algo de lo que llevas tiene pareja, sale en uno de los tratos; el móvil, lo mismo.
/// Y cada carta tuya se paga con una suya de su talla: la más fuerte de las tres va con la más fuerte que puede llevarse él.
List<Trato> tratos(Random z, List<Cartucho> mias, List<Cartucho> suyas, int partes) {
  bool abierta(Cartucho c) => c.pide == null || hayParte(partes, c.pide!);
  List<Cartucho> quedan(List<Cartucho> l, Iterable<Cartucho> fuera) => [for (final c in l) if (!fuera.contains(c) && abierta(c)) c]..shuffle(z);
  // Primero la que hace pareja; si no hay, y para las demás, lo que toque.
  List<Cartucho> tres(List<Cartucho> l, List<Cartucho> lleva) => {...l.where((c) => Duo.con(lleva, c) != null).take(1), ...l}.take(3).toList()..sort((x, y) => fuerzas.indexOf(x) - fuerzas.indexOf(y));
  final a = tres(quedan(Cartucho.locas, mias), mias);
  // Si al móvil se le acaban las suaves, le toca cualquiera de las demás.
  final suaves = quedan(pegas, [...suyas, ...a]), resto = quedan(Cartucho.locas, [...suyas, ...a]);
  final b = tres([...resto.where((c) => Duo.con(suyas, c) != null).take(1), ...suaves, ...resto], suyas);
  return [for (var i = 0; i < min(a.length, b.length); i++) (tuya: a[i], suya: b[i])]..shuffle(z);
}

/// El ejército que saca el móvil: cualquiera, pero prefiere el que hace pareja con las cartas que le has dejado coger.
Tropa tropaRival(Random z, List<Cartucho> suyas) {
  final l = [for (final t in Tropa.values) for (var n = 0; n < 1 + 2 * Duo.de([...t.cartas, ...suyas]).length; n++) t];
  return l[z.nextInt(l.length)];
}

// ------------------------------------------------------------ El órdago

/// Una vez por partida, cualquiera puede doblar lo que se juega. El otro acepta o se retira y pierde solo lo sencillo.
enum Ordago { libre, cantado, doble, retirada }

extension Envite on Partida {
  /// Antes no ha habido partida que doblar.
  static const desde = 10;

  bool puedeCantar(int b) => grande && hayParte(partes, Parte.ordago) && ordago == Ordago.libre && fase == Fase.juega && arena.ganador == null && arena.turno == b && arena.hechas >= desde;

  /// Lo que vale ganar esta partida.
  int get enJuego => ordago == Ordago.doble ? 2 : 1;

  /// Quién se ha retirado, si alguien lo ha hecho.
  int? get retirado => ordago == Ordago.retirada ? 1 - canta : null;

  void cantaOrdago(int b) {
    ordago = Ordago.cantado;
    canta = b;
  }

  void responde(bool acepta) {
    ordago = acepta ? Ordago.doble : Ordago.retirada;
    if (!acepta) arena = arena.copia()..ganador = canta;
  }

  /// Un número entre 0 y 1 que sale del tablero: al reanudar, la app decide lo mismo.
  double _pulso(int sal) => Random(semilla ^ arena.azar ^ sal).nextDouble();

  /// La app canta cuando se ve ganando y, muy de vez en cuando, de farol.
  bool get cantaApp {
    if (personas != 1 || !puedeCantar(1)) return false;
    final v = ventaja(arena), k = _pulso(arena.hechas);
    return v >= 1.5 ? k < .4 : v > -8 && v < -1 && k < .06;
  }

  /// Y acepta si no va mal. No lo sabe seguro, así que un farol a tiempo cuela.
  bool get aceptaApp => -valora(arena, const Cabeza('', 2, 900, 0), Random(semilla)).first.$1 > -5 + 6 * (_pulso(1) - .5);
}
