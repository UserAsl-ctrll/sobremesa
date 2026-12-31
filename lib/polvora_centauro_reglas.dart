/// Las reglas del centauro: una persona y una máquina juntas contra un rival más fuerte que ella.
///
/// La máquina calcula: enseña tres jugadas y qué contestaría el rival a cada una. Una es la mejor, y no dice cuál.
/// Decidir es cosa de la persona, y al acabar se le cuenta cuánto acertó sola y cuánto con ideas.
library;

import 'dart:math';

import 'polvora_reglas.dart';

/// Lo que hay en el tablero: el rey, las piezas y las barreras. Aquí se viene a pensar, no a aprender cosas nuevas.
final partesCentauro = Parte.junta(const [Parte.rey, Parte.muros, Parte.suelo]);
bool esCentauro(Partida p) => p.partes == partesCentauro;

/// Cuántos niveles por encima del tuyo empieza el rival.
const ventajaRival = 3;

/// Cuántas veces se le pueden pedir ideas en una partida. No llegan para todos los turnos: saber cuándo preguntar es parte del juego.
const consultas = 25;

/// Lo que mira la máquina antes de hablar: más, cuanto mejor es el rival. Sin margen de error, para que cada jugada tenga su nota.
Cabeza _mira(double tino) => tino < 9 ? const Cabeza('', 3, 5000, 9999) : const Cabeza('', 4, 14000, 9999);

/// Una jugada que cuesta menos que esto está bien.
const bien = .8;

/// Una propuesta: qué hacer, qué se gana con ello y qué contestaría el rival, si le toca.
typedef Idea = ({Jugada jugada, String gana, Jugada? contesta});

/// Lo que la máquina ve en un turno.
class Consulta {
  Consulta._(this.notas, this.ideas);
  factory Consulta(Arena a, [double tino = 0]) {
    final z = Random(a.hechas * 7919 + a.turno), notas = valora(a, _mira(tino), z);
    return Consulta._(notas, [
      for (final m in _propone(a, notas, z)) (jugada: m, gana: queGana(a, m), contesta: contestaA(a, m, tino)),
    ]);
  }

  /// Todas las jugadas, de mejor a peor.
  final List<(double, Jugada)> notas;
  final List<Idea> ideas;

  static double _tope(double x) => x.clamp(-12, 12);

  /// Lo que se pierde con una jugada frente a la mejor, en puntos de pieza. Nada si la máquina no la ha mirado.
  double? coste(Jugada m) {
    for (final (v, x) in notas) {
      if (x == m) return _tope(notas.first.$1) - _tope(v);
    }
    return null;
  }

  /// Si este turno decide algo: solo hay unas pocas jugadas buenas y todavía hay partido.
  bool get importa => notas.length > 3 && _tope(notas.first.$1) > -9 && _tope(notas.first.$1) - _tope(notas[3].$1) >= bien;

  /// La buena, la que más entra por los ojos y una intermedia. Van barajadas.
  static List<Jugada> _propone(Arena a, List<(double, Jugada)> notas, Random z) {
    final mejor = _tope(notas.first.$1), van = <Jugada>[notas.first.$2];
    // Nunca propone algo con lo que se pierde al momento, si hay otra cosa.
    final l = [for (final (v, m) in notas.skip(1)) if (v > -900 && m != pasar) (c: mejor - _tope(v), m: m)];
    void coge(double Function(double c, Jugada m) gusta, bool Function(double c) vale) {
      ({double c, Jugada m})? r;
      var alto = double.negativeInfinity;
      for (final x in l) {
        if (van.contains(x.m) || !vale(x.c)) continue;
        // Mejor de otra pieza: si no, no hay nada que elegir.
        final g = gusta(x.c, x.m) - (van.any((v) => v.$1 == x.m.$1) ? 3 : 0);
        if (g > alto) (alto, r) = (g, x);
      }
      if (r != null) van.add(r.m);
    }

    coge((c, m) => _brilla(a, m) - (c - 3).abs() * .2, (c) => c >= 1.2 && c <= 6);
    coge((c, m) => -(c - .9).abs() + _brilla(a, m) * .1, (c) => c <= 3);
    while (van.length < 3) {
      final antes = van.length;
      coge((c, m) => -c, (_) => true);
      if (van.length == antes) break;
    }
    return van..shuffle(z);
  }

  /// Lo que promete una jugada a primera vista: comer o dar jaque.
  static double _brilla(Arena a, Jugada m) {
    if (m.$1 < 0 || m.$1 >= poder) return 0;
    final v = a.tab[m.$2], n = (a.copia()..ciega = true).juega(m);
    return (esPieza(v) && bandoDe(v) != a.turno ? fichaDe(v).valor.toDouble() + 1 : 0) + (n.ganador == null && n.jaque(1 - a.turno) ? 2 : 0);
  }
}

/// La mejor respuesta del rival a una jugada, o nada si se acaba o sigue tocándote. No cuenta con la suerte.
Jugada? contestaA(Arena a, Jugada m, [double tino = 0]) {
  final n = (a.copia()..ciega = true).juega(m);
  return n.ganador != null || n.turno == a.turno ? null : valora(n, _mira(tino), Random(1)).first.$2;
}

const _piezas = ['peón', 'caballo', 'alfil', 'torre', 'dama', 'rey'];

/// Qué se gana con una jugada en este mismo turno. Todo lo que dice es verdad; lo que puede venir después, se lo calla.
/// Con `rival`, contado por quien la sufre.
String queGana(Arena a, Jugada m, {bool rival = false}) {
  final yo = a.turno, n = (a.copia()..ciega = true).juega(m), mia = rival ? 'su' : 'tu', suya = rival ? 'tu' : 'su';
  if (n.ganador == yo) return rival ? (a.reyDe(1 - yo) < 0 || !a.grande ? 'Acaba con los tuyos' : 'Come tu rey') : 'Se acaba la partida';
  if (m == pasar) return 'Pasa';
  final apuro = a.jaque(yo);
  if (esMuro(m)) return apuro && !n.jaque(yo) ? 'Tapa a $mia rey' : 'Levanta una barrera';
  if (m.$1 < 0 || m.$1 >= poder) return 'Otra cosa';
  final v = a.tab[m.$2], f = fichaDe(a.tab[m.$1]);
  if (esPieza(v) && bandoDe(v) != yo) {
    final x = _piezas[fichaDe(v).index];
    return n.bajas[yo] > a.bajas[yo] ? 'Come $suya $x' : 'Golpea a $suya $x';
  }
  if (apuro && !n.jaque(yo)) return 'Salva a $mia rey';
  if (n.jaque(1 - yo)) return 'Da jaque';
  if (f != Ficha.peon && a.colgadas(yo).contains(m.$1) && !n.colgadas(yo).contains(m.$2)) return 'Salva $mia ${_piezas[f.index]}';
  final antes = a.colgadas(1 - yo), ahora = [for (final i in n.colgadas(1 - yo)) if (!antes.contains(i)) fichaDe(n.tab[i])]..sort((p, q) => q.valor - p.valor);
  if (ahora.isNotEmpty && ahora.first != Ficha.peon) return 'Amenaza $suya ${_piezas[ahora.first.index]}';
  return 'Mueve $mia ${_piezas[f.index]}';
}

/// Por qué ha hecho el móvil lo que ha hecho, contado a quien lo sufre. Con su plan, cuando la jugada solo prepara algo.
String porQue(Arena a, Jugada m, [Estilo? e]) {
  final yo = a.turno, z = m.$2;
  String en(int i) => esPieza(a.tab[i]) && bandoDe(a.tab[i]) != yo ? 'tu ${_piezas[fichaDe(a.tab[i]).index]}' : 'esa casilla';
  if (esGuerra(m)) {
    return switch (Ataque.values[m.$1 - guerra]) {
      Ataque.aereo => 'Llama a los aviones: sal de lo rojo',
      Ataque.dron => 'Un dron apunta a ${en(z)}',
      Ataque.tanque => 'Un tanque va a subir por lo rojo',
      Ataque.gas => 'Echa una nube: dentro nadie se mueve',
      Ataque.mina => 'Deja una mina en tu camino',
      Ataque.muro => 'Se tapa con un muro',
    };
  }
  if (esForja(m)) return 'Gasta sus restos en la fragua';
  if (esTirada(m)) return 'Tira de la máquina';
  if (esPoder(m)) return 'Suelta el poder de su ${_piezas[fichaDe(a.tab[m.$1 - poder]).index]} contra ${en(z)}';
  if (m.$1 < 0 || m == pasar) return m == pasar ? 'Pasa' : 'Entra un refuerzo';
  if (a.tab[z] == barril) return 'Le da al barril';
  if (z == a.viene ~/ 16 && a.viene >= 0) return 'Va a por lo que está a punto de caer';
  if (a.cosa(z) case final x?) return 'Coge ${x.nombre.toLowerCase()}';
  final t = queGana(a, m, rival: true);
  if (!t.startsWith('Mueve') || e == null || fichaDe(a.tab[m.$1]) == Ficha.rey) return t;
  int lejos(int i, int r) => max((i ~/ a.ancho - r ~/ a.ancho).abs(), (i % a.ancho - r % a.ancho).abs());
  int borde(int i) => max((2 * (i ~/ a.ancho) - a.alto + 1).abs(), (2 * (i % a.ancho) - a.ancho + 1).abs());
  final quien = 'su ${_piezas[fichaDe(a.tab[m.$1]).index]}', tuyo = a.reyDe(1 - yo), suyo = a.reyDe(yo);
  return switch (e) {
    Estilo.cazador when tuyo >= 0 && lejos(z, tuyo) < lejos(m.$1, tuyo) => 'Acerca $quien a tu rey',
    Estilo.muralla when suyo >= 0 && lejos(z, suyo) <= 2 => 'Cubre a su rey con $quien',
    Estilo.invasor when borde(z) < borde(m.$1) => 'Lleva $quien al centro',
    _ => t,
  };
}

/// Cómo has decidido en los turnos que importaban, a solas y con ideas, y cuántas veces puedes preguntar todavía.
class Balance {
  Balance([List<int>? n]) : _n = n ?? [0, 0, 0, 0, 0, consultas];
  factory Balance.lee(String? s) {
    final l = [for (final x in (s ?? '').split(',')) int.tryParse(x)];
    return Balance(l.length == 6 && !l.contains(null) ? l.cast<int>().toList() : null);
  }
  final List<int> _n;
  int get solo => _n[0];
  int get soloBien => _n[1];
  int get conIdeas => _n[2];
  int get conIdeasBien => _n[3];

  /// Turnos en los que se vieron las ideas, se hizo otra cosa y estaba bien.
  int get tuyas => _n[4];
  int get quedan => _n[5];
  void pregunta() => _n[5]--;

  void apunta(Consulta c, Jugada m, {required bool pidio}) {
    final k = c.coste(m);
    if (k == null || !c.importa) return;
    _n[pidio ? 2 : 0]++;
    if (k >= bien) return;
    _n[pidio ? 3 : 1]++;
    if (pidio && !c.ideas.any((x) => x.jugada == m)) _n[4]++;
  }

  /// Lo mismo, contado. Vacío si no hubo nada que decidir.
  List<String> get cuento {
    final n = solo + conIdeas;
    if (n == 0) return const [];
    return [
      n == 1 ? 'Hubo un turno clave.' : 'Hubo $n turnos clave.',
      if (solo > 0) 'A solas acertaste $soloBien de $solo.',
      if (conIdeas > 0) 'Con ideas acertaste $conIdeasBien de $conIdeas.',
      if (tuyas > 0)
        tuyas == 1 ? 'Una vez hiciste algo que ella no propuso, y estaba bien.' : '$tuyas veces hiciste algo que ella no propuso, y estaba bien.'
      else if (solo >= 3 && soloBien * 2 < solo)
        quedan > 0 ? 'Te quedaban $quedan consultas: pregunta antes.' : 'Guarda alguna consulta para el final.'
      else if (solo >= 3 && soloBien * 5 >= solo * 4)
        'Puedes fiarte más de ti.',
    ];
  }

  @override
  String toString() => _n.join(',');
}
