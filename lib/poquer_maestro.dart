/// Quien enseña a jugar al póker: lee la mesa como la ve una persona, aconseja y explica quién gana.
/// Solo usa lo que ese asiento puede ver. Sin interfaz.
library;

import 'dart:math';

import 'poquer_reglas.dart';
import 'poquer_vista.dart';

/// Lo que se puede decir de una mano en tu turno.
class Consejo {
  const Consejo(this.mano, this.de100, this.que, this.porque, {this.espera = '', this.tira = const []});

  /// Qué llevas, y cuántas veces de cada cien ganarías contra manos cualesquiera.
  final String mano;
  final int de100;

  /// Lo que haría yo: sigue, sube, fuera o cambia. Y por qué.
  final String que, porque;

  /// A qué te falta una carta, si te falta.
  final String espera;
  final List<int> tira;
}

/// «una de cada tres», para no hablar de porcentajes.
String deCada(double p) {
  if (p >= .95) return 'casi siempre';
  const n = ['cero', 'una', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez'];
  var mejor = (1, 10), error = 9.0;
  for (var b = 2; b <= 10; b++) {
    for (var a = 1; a < b; a++) {
      // «Dos de cada siete» no se entiende: con números raros, solo «una de cada».
      if (a > 1 && b > 5 && b < 10) continue;
      final e = (a / b - p).abs();
      if (e < error - .02) {
        error = e;
        mejor = (a, b);
      }
    }
  }
  return '${n[mejor.$1]} de cada ${n[mejor.$2]}';
}

/// A qué mano grande le falta una carta, y cuántas la dan. Con las cartas de todos aún por salir.
(String, int)? _falta(Vista v, List<int> mias) {
  final t = v.tipo, mesa = v.comunes;
  if (mesa.length < 3 || mesa.length > 4) return null;
  final ya = tipoDeMano(t.fuerzaDe(mias, mesa)), n = <int, int>{};
  if (ya >= 4) return null;
  for (var c = t == Tipo.corta ? 16 : 0; c < 52; c++) {
    if (mias.contains(c) || mesa.contains(c)) continue;
    final x = tipoDeMano(t.fuerzaDe(mias, [...mesa, c]));
    // Si la carta mejora igual a todo el mundo, no cuenta.
    if (x >= 4 && x > ya && tipoDeMano(fuerza([...mesa, c], corta: t == Tipo.corta)) < x) n.update(x, (k) => k + 1, ifAbsent: () => 1);
  }
  if (n.isEmpty) return null;
  final todas = n.values.reduce((a, b) => a + b), mas = n.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  return todas < 4 ? null : ((t == Tipo.corta ? manosCorta : manos)[mas].toLowerCase(), todas);
}

Consejo aconseja(Vista v, Random z) {
  final s = v.sitios, yo = s[v.yo], t = v.tipo, mias = yo.cartas;
  final rivales = max(1, s.indexed.where((x) => x.$1 != v.yo && x.$2.juega && !x.$2.fuera).length);
  final mano = nombreLargo(t.fuerzaDe(mias, v.comunes), corta: t == Tipo.corta);
  final p = opciones(mias, v.comunes, rivales, z, tipo: t, cambiado: v.cambiado, veces: t == Tipo.omaha ? 160 : 500), cien = (p * 100).round();
  if (v.cambio) {
    final l = queTira(t, mias, v.comunes, rivales, z);
    final por = t == Tipo.pina ? 'Tira la marcada: con las otras dos ganas más veces.' : l.isEmpty ? 'No cambies nada: ya tienes una mano hecha.' : 'Tira ${l.length == 1 ? 'la marcada' : 'las ${l.length} marcadas'} y guarda ${l.length == 3 && tipoDeMano(fuerza(mias)) == 0 ? 'las más altas' : 'lo que ya vale'}.';
    return Consejo(mano, cien, 'cambia', por, tira: l);
  }
  final pago = v.debe, bolsa = v.bote + s.fold(0, (n, x) => n + x.apuesta), hace = pago / (bolsa + pago), justo = 1 / (rivales + 1), ciega = v.ciegas[1];
  final falta = _falta(v, mias), espera = falta == null ? '' : 'Te falta una carta para ${falta.$1}: sirven ${falta.$2}.';
  // Quien apuesta fuerte suele llevar algo: se exige más.
  final real = p - (pago == 0 ? 0 : (pago / max(1, bolsa)).clamp(0.0, 1.0) * (pago > ciega ? .12 : .04)), fuerte = v.subida.isNotEmpty && (real > justo * 1.45 + .06 || real > .72);
  if (fuerte) return Consejo(mano, cien, 'sube', rivales == 1 ? 'Vas por delante. Sube para que el bote crezca.' : 'Con $rivales rivales, lo normal sería ganar ${deCada(justo)}. Tú ganas más: sube.', espera: espera);
  if (pago == 0) return Consejo(mano, cien, 'sigue', 'Pasar es gratis: mira la siguiente carta sin pagar.', espera: espera);
  if (real > hace + .02) return Consejo(mano, cien, 'sigue', 'Pones $pago para ganar $bolsa. Basta con ganar ${deCada(hace)}, y ganas ${deCada(p)}.', espera: espera);
  return Consejo(mano, cien, 'fuera', 'Pones $pago para ganar $bolsa y ganas pocas veces. No ir también es jugar bien.', espera: espera);
}

/// Con las cartas ya enseñadas y otras por salir: cuántas veces de cada cien gana cada cual. -1 si no va.
List<int> enVivo(Vista v, Random z, {int veces = 400}) {
  final s = v.sitios, t = v.tipo, van = [for (final (i, x) in s.indexed) if (x.ensena) i], vistas = {...v.comunes, for (final i in van) ...s[i].cartas};
  final resto = [for (var c = t == Tipo.corta ? 16 : 0; c < 52; c++) if (!vistas.contains(c)) c], gana = {for (final i in van) i: 0.0}, faltan = t.conMesa ? 5 - v.comunes.length : 0;
  for (var k = 0; k < veces; k++) {
    for (var i = 0; i < faltan; i++) {
      final j = i + z.nextInt(resto.length - i), x = resto[i];
      resto[i] = resto[j];
      resto[j] = x;
    }
    final mesa = [...v.comunes, ...resto.take(faltan)], f = {for (final i in van) i: t.fuerzaDe(s[i].cartas, mesa)}, mejor = f.values.reduce(max), l = [for (final i in van) if (f[i] == mejor) i];
    for (final i in l) {
      gana[i] = gana[i]! + 1 / l.length;
    }
  }
  return [for (var i = 0; i < s.length; i++) gana[i] == null ? -1 : (100 * gana[i]! / veces).round()];
}

/// Al acabar la mano, por qué se la lleva quien se la lleva. Vacío si nadie enseñó.
String explica(Vista v) {
  final s = v.sitios, t = v.tipo, l = [for (final (i, x) in s.indexed) if (x.ensena) i];
  if (!v.fin || l.length < 2 || t.conMesa && v.comunes.length < 5) return '';
  int f(int i) => t.fuerzaDe(s[i].cartas, v.comunes);
  l.sort((a, b) => f(b) - f(a));
  return compara(f(l[0]), f(l[1]), corta: t == Tipo.corta);
}

/// Por qué la fuerza `a` gana a la `b`, con palabras.
String compara(int a, int b, {bool corta = false}) {
  final n = corta ? manosCorta : manos, x = tipoDeMano(a), y = tipoDeMano(b), larga = nombreLargo(a, corta: corta);
  if (a == b) return 'Empate: las dos mejores manos valen lo mismo.';
  if (x != y) return '${n[x]} gana a ${n[y].toLowerCase()}.';
  if (larga != nombreLargo(b, corta: corta)) return '${n[x]} contra ${n[x].toLowerCase()}: gana la más alta, ${larga.replaceFirst('${n[x]} ', '').replaceFirst('${n[x]}, ', '')}.';
  // La misma mano: decide la primera carta suelta que sea distinta.
  for (var k = 16; k >= 0; k -= 4) {
    final c = a >> k & 15;
    if (c != (b >> k & 15)) return 'La misma mano: decide la carta suelta más alta, ${valores[c]}.';
  }
  return '';
}

// ---------------------------------------------------------------- ¿Quién gana?

/// Dos manos y, a veces, cinco cartas de todos. Hay que decir cuál gana.
class Duda {
  Duda(this.a, this.b, this.mesa);
  final List<int> a, b, mesa;
  int get _fa => fuerza([...a, ...mesa]);
  int get _fb => fuerza([...b, ...mesa]);
  bool get ganaA => _fa > _fb;
  String get porque => compara(max(_fa, _fb), min(_fa, _fb));
  String nombre(bool deA) => nombreLargo(deA ? _fa : _fb);
  List<int> get brillan => mejorCinco([...(ganaA ? a : b), ...mesa]);

  /// Las primeras son de manos distintas; con `fina`, también se decide por la carta más alta.
  factory Duda.al(Random z, {bool conMesa = false, bool fina = false}) {
    while (true) {
      // Se reparte al azar, pero que no salga siempre lo mismo: se busca un tipo de mano concreto.
      final quiero = 1 + z.nextInt(conMesa ? 6 : 8);
      for (var n = 0; n < 6000; n++) {
        final c = <int>{};
        while (c.length < (conMesa ? 9 : 10)) {
          c.add(z.nextInt(52));
        }
        final l = c.toList(), d = conMesa ? Duda(l.sublist(0, 2), l.sublist(2, 4), l.sublist(4)) : Duda(l.sublist(0, 5), l.sublist(5), const []);
        final x = tipoDeMano(d._fa), y = tipoDeMano(d._fb);
        if (d._fa == d._fb || max(x, y) != quiero && n < 5000 || !fina && x == y) continue;
        return d;
      }
    }
  }
}

// ---------------------------------------------------------------- Las clases

/// Lo que toca hacer en un turno de una clase: qué se dice, la jugada buena y qué se dice si se toca otra.
class Paso {
  const Paso(this.calle, this.texto, this.hace, this.no);
  final Calle calle;
  final String texto, hace, no;
}

enum Forma { cartas, mesa, mano, verdad }

class Clase {
  const Clase(this.nombre, this.lema, {required this.forma, this.intro = '', this.mias = const [], this.suyas = const [], this.mesa = const [], this.ella = const [], this.pasos = const [], this.fin = ''});
  final String nombre, lema, intro, fin;
  final Forma forma;
  final List<int> mias, suyas, mesa;

  /// Lo que hace la maestra en cada uno de sus turnos: sigue, fuera o el número hasta el que sube.
  final List<Object> ella;
  final List<Paso> pasos;
}

/// Quien enseña. Usa la cara de Rose.
const maestra = 'Rose', caraMaestra = 5;

const _c = 0, _p = 1, _d = 2, _t = 3; // corazones, picas, diamantes y tréboles
int _k(int valor, int palo) => (valor - 2) * 4 + palo; // 11 jota, 12 reina, 13 rey, 14 as

final clases = [
  const Clase('Qué gana a qué', 'Seis preguntas de dos manos', forma: Forma.cartas, intro: 'En el póker gana la mejor mano de cinco cartas. Cuanto más raro es algo, más vale. Toca la mano que gana.'),
  Clase('Tu primera mano', 'Dos cartas tuyas, cinco de todos',
      forma: Forma.mano,
      mias: [_k(13, _c), _k(13, _p)],
      suyas: [_k(12, _t), _k(11, _t)],
      mesa: [_k(9, _d), _k(12, _d), _k(4, _p), _k(4, _c), _k(2, _t)],
      ella: ['sigue', 'sigue', 'sigue', 20],
      pasos: const [
        Paso(Calle.preflop, 'Estas dos cartas son solo tuyas. ¡Dos reyes! Para seguir en la mano pones lo mismo que yo: toca Igualar.', 'sigue', 'Vamos paso a paso. De momento, toca Igualar.'),
        Paso(Calle.flop, 'Las tres del centro son de las dos. Yo no he apostado, así que seguir es gratis: toca Pasar.', 'sigue', 'Luego subiremos. Ahora toca Pasar, que es gratis.'),
        Paso(Calle.turn, 'Otra carta para todos: un cuatro. Ya hay dos. Con tus reyes tienes dobles parejas. Pasa otra vez.', 'sigue', 'Paciencia. Toca Pasar.'),
        Paso(Calle.river, 'La última. Ahora sí apuesto: 20 fichas. Ninguna carta del centro es más alta que tus reyes. Iguala.', 'sigue', '¡No te asustes! Tus reyes son muy buenos. Iguala.'),
      ],
      fin: 'Cuentan las cinco mejores entre tus dos y las cinco del centro. Tus reyes y los cuatros ganan a mis reinas y los cuatros. ¡El bote es tuyo!'),
  const Clase('La mesa es de todos', 'Busca tu mano entre siete cartas', forma: Forma.mesa, intro: 'Ahora como en la mesa: cada cual tiene dos cartas y comparte las cinco del centro. ¿Quién gana?'),
  Clase('Cuando llevas algo, sube', 'Que el bote crezca',
      forma: Forma.mano,
      mias: [_k(8, _c), _k(8, _t)],
      suyas: [_k(14, _p), _k(11, _d)],
      mesa: [_k(8, _p), _k(14, _d), _k(5, _t), _k(2, _c), _k(9, _t)],
      ella: ['sigue', 20, 'sigue', 'sigue', 'sigue', 'sigue', 'sigue'],
      pasos: const [
        Paso(Calle.preflop, 'Una pareja en la mano ya es buen principio. Iguala para ver las del centro.', 'sigue', 'De momento, iguala: aún no sabemos qué sale.'),
        Paso(Calle.flop, '¡Otro ocho! Tienes un trío y yo no lo sé. Apuesto 20 porque tengo un as. Toca Subir.', 'sube', 'Con un trío no te conformes. Toca Subir.'),
        Paso(Calle.turn, 'He pagado. Sigues por delante, así que vuelve a subir.', 'sube', 'Si pasas, te quedas sin las fichas que yo pagaría. Sube.'),
        Paso(Calle.river, 'Última carta y tu trío sigue siendo muy bueno. Sube otra vez: con la flecha eliges cuánto.', 'sube', 'Una más. Toca Subir.'),
      ],
      fin: 'Yo tenía pareja de ases y he pagado hasta el final. Si solo hubieras pasado, el bote sería mucho más pequeño.'),
  Clase('No ir también es ganar', 'Lo que no pierdes, lo tienes',
      forma: Forma.mano,
      mias: [_k(7, _t), _k(2, _d)],
      suyas: [_k(12, _c), _k(12, _t)],
      mesa: [_k(12, _p), _k(10, _c), _k(4, _d), _k(9, _p), _k(3, _t)],
      ella: [50],
      pasos: const [
        Paso(Calle.preflop, 'Un siete y un dos de distinto palo: la peor mano que hay. Por 5 fichas, iguala y mira qué hago.', 'sigue', 'Solo esta vez, iguala. Quiero enseñarte una cosa.'),
        Paso(Calle.preflop, 'Subo a 50. ¿Pagar 40 más con la peor mano? No. Toca tus cartas y luego No voy, o deslízalas hacia arriba.', 'fuera', 'Con esto casi siempre perderás. Toca tus cartas y luego No voy.'),
      ],
      fin: 'Yo tenía dos reinas. Has perdido 10 fichas en vez de 250. Quien juega bien no va muchas veces, y no pasa nada.'),
  Clase('¿Sale a cuenta?', 'Mira lo que pones y lo que ganas',
      forma: Forma.mano,
      mias: [_k(14, _c), _k(9, _c)],
      suyas: [_k(13, _p), _k(13, _d)],
      mesa: [_k(4, _c), _k(11, _c), _k(6, _t), _k(2, _p), _k(12, _c)],
      ella: ['sigue', 10, 10, 'sigue', 'sigue'],
      pasos: const [
        Paso(Calle.preflop, 'Un as y un nueve, los dos de corazones. Puede salir algo bonito. Iguala.', 'sigue', 'Iguala: barato y con futuro.'),
        Paso(Calle.flop, 'Tienes cuatro corazones: con uno más, color. Pones 10 para ganar 30: basta con ganar una de cada cuatro. Y el corazón llega una de cada tres. Iguala.', 'sigue', 'Aquí el precio es bueno. Iguala.'),
        Paso(Calle.turn, 'No ha llegado. Queda una carta: el corazón sale una de cada cinco veces. Pones 10 para ganar 50: aún sale a cuenta. Iguala.', 'sigue', 'Pones poco para lo mucho que hay. Iguala.'),
        Paso(Calle.river, '¡Corazón! Tienes color al as, y nadie puede tener uno mejor. ¡Sube!', 'sube', 'Con la mejor mano posible hay que subir. ¡Sube!'),
      ],
      fin: 'No siempre llega. Pero si el precio es bueno cada vez, al cabo de muchas manos ganas fichas. Eso es jugar bien.'),
  Clase('El farol', 'Ganar sin tener nada',
      forma: Forma.mano,
      mias: [_k(6, _t), _k(5, _t)],
      suyas: [_k(14, _t), _k(10, _p)],
      mesa: [_k(13, _c), _k(9, _p), _k(2, _d), _k(3, _c), _k(11, _p)],
      ella: ['sigue', 'sigue', 'fuera'],
      pasos: const [
        Paso(Calle.preflop, 'No es gran cosa, pero cuesta poco. Iguala.', 'sigue', 'Iguala y te enseño el truco.'),
        Paso(Calle.flop, 'No tienes nada. Pero ha salido un rey, y yo paso: seguramente no lo tengo. Haz como si lo tuvieras tú. ¡Sube!', 'sube', 'Hoy toca mentir un poco. Sube.'),
      ],
      fin: 'Yo iba por delante, con un as, y te he creído. Un farol va bien contra una sola persona que duda. Contra varias, casi nunca.'),
  const Clase('Ahora, de verdad', 'Dos rivales fáciles y mis consejos', forma: Forma.verdad),
];
