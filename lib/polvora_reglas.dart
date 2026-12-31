/// Pólvora: ajedrez a cuchillo para dos, o contra la app. Sin interfaz.
///
/// En el tablero grande, de 8 por 8, gana quien tumba al rey. En los pequeños, quien deja al otro sin piezas. Comer es disparar.
/// Los cartuchos cambian las reglas y valen igual para los dos bandos: un jefe es un rival con cartuchos.
library;

import 'dart:math';
import 'dart:typed_data';

part 'polvora_arsenal.dart';
part 'polvora_ordago.dart';

enum Ficha {
  peon('Peón', 1),
  caballo('Caballo', 3),
  alfil('Alfil', 3),
  torre('Torre', 5),
  dama('Dama', 9),
  rey('Rey', 4);

  const Ficha(this.nombre, this.valor);
  final String nombre;
  final int valor;
}

enum Cartucho {
  mira('Mira telescópica', 'Tus alfiles lanzan el cuchillo sin moverse, y pueden dar un paso recto', [Ficha.alfil]),
  canon('Buen brazo', 'Tus torres lanzan el cuchillo sin moverse', [Ficha.torre]),
  perforante('Hoja larga', 'El golpe de tus torres y damas atraviesa y da también a la casilla de detrás', [Ficha.torre, Ficha.dama]),
  perdigones('Perdigones', 'Al atacar, tu caballo da también al rival más flojo pegado a la víctima', [Ficha.caballo]),
  doble('Doble gatillo', 'Tu primera baja de cada ronda te da otro turno', []),
  granada('Granada de bolsillo', 'La primera pieza que te maten se lleva por delante a quien fue', []),
  chaleco('Chaleco', 'Tus peones empiezan con chaleco: aguantan un golpe', [Ficha.peon]),
  botas('Botas de montar', 'Tus peones andan y atacan también de lado', [Ficha.peon]),
  ascenso('Ascenso exprés', 'Tus peones avanzan hasta dos casillas y se vuelven dama una fila antes', [Ficha.peon]),
  herradura('Herradura', 'Tus caballos también pueden dar un paso normal, pero así no atacan', [Ficha.caballo]),
  paracaidas('Paracaídas', 'Tus refuerzos pueden caer en cualquier casilla libre', []),
  reclutas('Reclutas', 'Empiezas cada ronda con dos peones más de refuerzo', []),
  pistolero('Rey pistolero', 'Tu rey ataca a dos casillas de distancia', [Ficha.rey]),
  piromano('Pirómano', 'Las explosiones no dañan a los tuyos, y el rival empieza con un barril al lado', []),
  matrioska('Matrioska', 'Cuando matan a tu dama, en su sitio queda una torre tuya', [Ficha.dama]),
  botin('Botín', 'Ganas una moneda más por cada baja', []),
  bayoneta('Bayoneta', 'Tus peones atacan también de frente', [Ficha.peon]),
  ultimo('Último cartucho', 'Si te queda una sola pieza, también salta y ataca como un caballo', []),
  coleccionista('Coleccionista', 'Empiezas cada ronda con un hueso y un hierro', []),
  yunque('Yunque', 'Lo que forjas cae donde quieras, menos en las dos filas del rival', []),
  frio('Sangre fría', 'Tu racha aguanta un turno sin bajas', []),
  relicario('Relicario', 'La primera pieza tuya con alma que muera deja un peón en su sitio', []),
  rebote('Rebote', 'Tus balas rebotan: después dan al rival más cercano, a tres casillas o menos', []),
  kamikaze('Dinamita en el pecho', 'Tus peones explotan al morir y golpean a los rivales de sus cuatro lados', [Ficha.peon]),
  recarga('A navajazo limpio', 'Quien mata a cuchillo se lleva una pistola, si no tiene arma', []),
  reguero('Reguero', 'Tus barriles, al reventar, dejan llamas también en los cuatro lados', []),
  mula('Patada de mula', 'Tu cuchillo también manda por los aires a quien lo aguanta', []),
  corona('Rey a la desesperada', 'Cuando tu rey mata, juegas otra vez', [Ficha.rey]);

  /// Las de la racha contra el móvil. Fuera quedan las que hablan de tienda, refuerzos o rondas, y las que no ayudan en el tablero grande.
  static const locas = [rebote, kamikaze, recarga, reguero, mula, corona, perdigones, perforante, bayoneta, granada, doble, pistolero, matrioska, piromano, frio];

  /// Lo que tiene que estar abierto para que haga algo.
  Parte? get pide => switch (this) { rebote || recarga => Parte.armas, reguero || piromano => Parte.barriles, frio => Parte.poderes, _ => null };

  const Cartucho(this.nombre, this.texto, this.para);
  final String nombre, texto;

  /// Piezas que hacen falta para que sirva. Vacío: sirve siempre.
  final List<Ficha> para;
  int get bit => 1 << index;
}

/// Dos cartas que juntas hacen algo más. Vale para los dos bandos, y cuenta la que ya trae cada ejército.
enum Duo {
  goma('Balas de goma', 'Las balas rebotan dos veces.', Cartucho.rebote, Cartucho.recarga),
  carga('Carga suicida', 'Los peones explotan también en diagonal.', Cartucho.kamikaze, Cartucho.bayoneta),
  ariete('Ariete', 'Las cuchilladas de torres y damas atraviesan los chalecos.', Cartucho.mula, Cartucho.perforante),
  maton('Rey matón', 'Cada vez que mata, el rey se pone un chaleco.', Cartucho.corona, Cartucho.pistolero),
  viuda('Viuda armada', 'La torre que queda al caer la dama lleva chaleco.', Cartucho.matrioska, Cartucho.granada),
  gemelas('Postas gemelas', 'Los caballos hieren a dos de los de al lado, no a uno.', Cartucho.perdigones, Cartucho.doble),
  quemada('Tierra quemada', 'Las llamas de los barriles duran dos turnos más.', Cartucho.reguero, Cartucho.piromano),
  pulso('Pulso de hielo', 'Con tres bajas seguidas vuelve el turno de regalo.', Cartucho.doble, Cartucho.frio);

  const Duo(this.nombre, this.texto, this.a, this.b);
  final String nombre, texto;
  final Cartucho a, b;
  int get bits => a.bit | b.bit;

  /// Los que quedan completos con estas cartas.
  static List<Duo> de(Iterable<Cartucho> l) => [for (final x in values) if (l.contains(x.a) && l.contains(x.b)) x];

  /// El que se completa al añadir `c`, si alguno.
  static Duo? con(Iterable<Cartucho> l, Cartucho c) => l.contains(c) ? null : values.where((x) => x.a == c && l.contains(x.b) || x.b == c && l.contains(x.a)).firstOrNull;
}

/// El poder que cada pieza suelta cuando la carga está llena. Se elige cuándo y con quién.
enum Super {
  dinamita('Dinamita', 'Tira un cartucho hasta a dos casillas. Explota en cruz, también a los tuyos'),
  estampida('Estampida', 'Cae en cualquier casilla vacía y mata a los rivales de los cuatro lados'),
  rayo('Rayo', 'Mata a todos los rivales de una diagonal, sin moverse'),
  canonazo('Cañonazo', 'Mata a todos los rivales de una línea recta, sin moverse'),
  quemarropa('A quemarropa', 'Dispara sin moverse y se pone un chaleco'),
  banda('¡A mí la banda!', 'Llama a un peón con chaleco a su lado, y no gasta turno');

  const Super(this.nombre, this.texto);
  final String nombre, texto;
}

/// Lo que añade al poder el alma que lleva la pieza. El alma se gasta al soltarlo.
enum Mejora {
  mecha('con mecha', 'Además alcanza a los rivales que rodean el blanco'),
  galope('al galope', 'No gasta turno'),
  fantasma('fantasma', 'Los chalecos no paran el golpe'),
  blindado('blindado', 'La pieza acaba con chaleco'),
  eco('con eco', 'Te quedas con dos de carga'),
  escolta('con escolta', 'Un peón tuyo aparece a su lado');

  const Mejora(this.nombre, this.texto);
  final String nombre, texto;

  /// Dónde una mejora no haría nada, hace otra cosa.
  static String de(Ficha f, Ficha alma) => switch ((f, alma)) {
        (Ficha.rey, Ficha.caballo || Ficha.alfil) => 'En vez de un peón, llama a un ${alma.nombre.toLowerCase()}',
        (Ficha.dama, Ficha.torre) => 'También se ponen chaleco los tuyos de al lado',
        _ => values[alma.index].texto,
      };
}

/// Lo que dejan las bajas, según cómo hayan sido.
enum Resto {
  hueso('Hueso', 'Mata de un golpe'),
  polvora('Pólvora', 'Mata con un poder o una explosión, o encadena bajas'),
  hierro('Hierro', 'Te matan una pieza que no sea un peón');

  const Resto(this.nombre, this.texto);
  final String nombre, texto;
}

/// Con tres materiales se forja algo. De tres en tres solo hay diez combinaciones, y todas sirven.
enum Receta {
  pareja([3, 0, 0], 'Dos peones', Ficha.peon),
  jinete([2, 1, 0], 'Caballo', Ficha.caballo),
  fraile([2, 0, 1], 'Alfil', Ficha.alfil),
  saltador([1, 2, 0], 'Peón con alma de caballo', Ficha.peon, alma: Ficha.caballo),
  centauro([1, 1, 1], 'Alfil con alma de caballo', Ficha.alfil, alma: Ficha.caballo),
  almena([1, 0, 2], 'Peón con alma de torre', Ficha.peon, alma: Ficha.torre),
  bomba([0, 3, 0], 'Bombardeo: explota donde quieras', null),
  coraza([0, 2, 1], 'Rey con chaleco', Ficha.rey, chaleco: true),
  reina([0, 1, 2], 'Dama', Ficha.dama),
  bastion([0, 0, 3], 'Torre con chaleco y alma de caballo', Ficha.torre, alma: Ficha.caballo, chaleco: true);

  const Receta(this.pide, this.nombre, this.crea, {this.alma, this.chaleco = false});

  /// Cuántos huesos, pólvoras y hierros.
  final List<int> pide;
  final String nombre;

  /// Nada si es una explosión.
  final Ficha? crea, alma;
  final bool chaleco;
  bool con(List<int> m) => [0, 1, 2].every((k) => m.where((x) => x == k).length >= pide[k]);
  int codigoDe(int b) => codigo(b, crea!, chaleco: chaleco, alma: alma);
}

/// Lo que se recoge parándose encima. Sirve a los dos: es de quien llegue antes.
enum Cosa {
  manzana('Manzana', 'Quien se la come se pone como un toro'),
  caja('Caja', 'Dentro hay un arma al azar'),
  ficha('Ficha de casino', 'Quien la coge tira de la máquina'),
  pistola('Pistola', 'Para quien la coja', Arma.pistola),
  escopeta('Escopeta', 'Para quien la coja', Arma.escopeta),
  rifle('Rifle', 'Para quien la coja', Arma.rifle),
  bazuca('Bazuca', 'Para quien la coja', Arma.bazuca),
  bumeran('Bumerán', 'Para quien lo coja', Arma.bumeran),
  metralleta('Metralleta', 'Para quien la coja', Arma.metralleta),
  lanzallamas('Lanzallamas', 'Para quien lo coja', Arma.lanzallamas),
  cesta('Cesta', 'Para quien la coja', Arma.cesta);

  const Cosa(this.nombre, this.texto, [this.arma]);
  final String nombre, texto;
  final Arma? arma;
}

/// De base, todo el mundo va con su cuchillo. Con un arma se ataca sin moverse, y el arma se gasta.
enum Arma {
  pistola('Pistola', 'Da a quien tengas a tres casillas o menos', 24),
  escopeta('Escopeta', 'Da a quien tengas pegado y a los de sus lados', 13),
  rifle('Rifle', 'Da al primero que haya en cualquier dirección', 10),
  bazuca('Bazuca', 'Llega a tres casillas y explota. Ojo con los tuyos', 11),
  bumeran('Bumerán', 'Llega a salto de caballo. Si mata, no se gasta', 12),
  metralleta('Metralleta', 'Llega a dos casillas y te da otro turno', 9),
  lanzallamas('Lanzallamas', 'Quema a todos los rivales en tres casillas', 10),
  cesta('Cesta', 'Atrapa a un rival y pierde un turno. Tú repites', 14);

  const Arma(this.nombre, this.texto, this.peso);
  final String nombre, texto;

  /// Cuánto sale en las cajas y por el suelo.
  final int peso;
}

/// Lo que puede salir en la máquina, en pequeño y con tres iguales.
enum Suerte {
  manzana('Manzana', 'Quien tira se pone forzudo', 'Todos tus peones se ponen forzudos', 22),
  arma('Arma', 'Un arma para quien tira', 'Armas para tres de los tuyos', 22),
  carga('Bala', 'Carga llena', 'Carga llena y otro turno', 18),
  recluta('Peón', 'Un peón con chaleco cae en tus filas', 'Una dama cae en tus filas', 16),
  tormenta('Rayo', 'Un rayo cae sobre un rival al azar', 'Tres rayos sobre tus rivales', 12),
  calavera('Calavera', 'Quien tira encoge hasta quedarse en peón', 'Todas las piezas cambian de sitio', 10);

  const Suerte(this.nombre, this.texto, this.gordo, this.peso);
  final String nombre, texto, gordo;
  final int peso;
}

/// Una regla que vale para toda la ronda y para los dos bandos.
enum Ley {
  mercadillo('Mercadillo', 'Caen cosas al tablero el doble de a menudo'),
  armeria('Armería', 'Una pieza de cada bando empieza con la misma arma'),
  redondo('Mundo redondo', 'Lo que sale por la izquierda entra por la derecha, y al revés'),
  gimnasio('Peones de gimnasio', 'Todos los peones empiezan forzudos'),
  gatillo('Gatillo fácil', 'Los dos bandos empiezan con la carga llena'),
  nitro('Nitroglicerina', 'Quien muere explota y alcanza a los cuatro de sus lados'),
  trucada('Máquina trucada', 'En la máquina salen siempre tres iguales'),
  animas('Noche de ánimas', 'Cada pieza empieza con un alma al azar, las mismas para los dos'),
  cuchillo('A cuchillo', 'Ni armas ni poderes: solo cuchillos y manzanas'),
  pistolas('Duelo al sol', 'Todas las piezas empiezan con una pistola'),
  cestas('Guerra de cestas', 'Todos los peones empiezan con una cesta');

  const Ley(this.nombre, this.texto);
  final String nombre, texto;
}

/// Cómo amanece el tablero. Siempre en espejo.
enum Terreno {
  llano('Llano', 'Un tablero limpio'),
  pozo('Pozo', 'Hay dos agujeros en el centro'),
  polvorin('Polvorín', 'Hay dos barriles más'),
  feria('Feria', 'Empieza con dos cosas en el centro'),
  trinchera('Trinchera', 'Dos barreras cortan el paso en el centro');

  const Terreno(this.nombre, this.texto);
  final String nombre, texto;
}

/// Lo que puede haber en una partida. En la aventura se abre de una en una, para no liar a nadie.
/// Qué tiene de especial una partida contra el móvil. Una cosa cada vez: así se ve venir y se le saca partido.
/// Para añadir una: un valor más, con las partes que abre.
enum Batalla {
  polvorin('Polvorín', 'Barriles que ruedan y explotan', [Parte.barriles]),
  guerra('Bombardeo', 'Cartas de guerra. Lo que va a caer se marca un turno antes', [Parte.arsenal]),
  animas('Ánimas', 'Robas el alma de quien matas y sueltas poderes', [Parte.almas, Parte.poderes]),
  fragua('Fragua', 'Con los restos de los caídos forjas piezas', [Parte.forja]),
  ley('Ley del día', 'Una regla rara, la misma para los dos', [Parte.leyes]),
  feria('Feria', 'La tragaperras. Aquí sí manda la suerte: solo sale si la pides', [Parte.maquina]);

  const Batalla(this.nombre, this.texto, this.trae);
  final String nombre, texto;
  final List<Parte> trae;

  static final _especiales = Parte.junta([for (final x in values) ...x.trae]);

  /// Lo que hay en todas: rey, barreras, suelo, manzanas, armas y órdago, según se van abriendo.
  static int comunes(int partidas) => Parte.grande(partidas) & ~_especiales;

  /// Las que se pueden jugar tras esas partidas.
  static List<Batalla> abiertas(int partidas) => [for (final x in values) if (x.trae.any((p) => hayParte(Parte.grande(partidas), p))) x];

  /// La que toca: la de lo que se estrena y, si no se estrena nada especial, una distinta cada vez.
  static Batalla toca(int partidas) {
    final nueva = partidas == 0 ? Parte.arsenal : Parte.estrenos.elementAtOrNull(partidas + 1), l = [for (final x in abiertas(partidas)) if (x != feria) x];
    return values.where((x) => x.trae.contains(nueva)).firstOrNull ?? l[partidas % l.length];
  }

  int partes(int partidas) => comunes(partidas) | Parte.grande(partidas) & Parte.junta(trae);

  /// En el tablero pequeño no hay cartas de guerra: faltan casillas para apartarse.
  static final cortas = [for (final x in values) if (x != guerra) x];

  /// La que toca entre dos personas: una distinta cada vez.
  static Batalla entreDos(int partidas, {bool corta = false}) {
    final l = [for (final x in corta ? cortas : values) if (x != feria) x];
    return l[partidas % l.length];
  }

  int get partesCorta => Parte.sencillas & ~_especiales | Parte.junta(trae);

  /// La que se juega con esas partes, o nada si no hay ninguna o van varias juntas.
  static Batalla? de(int partes) => values.where((x) => partes & _especiales == Parte.junta(x.trae)).firstOrNull;
}

/// Cómo juega el móvil una partida. Se dice al empezar, y se nota: entre dos jugadas parecidas, elige la de su plan.
enum Estilo {
  cazador('Hoy va a por tu rey'),
  muralla('Hoy se encierra y espera tu fallo'),
  invasor('Hoy quiere el centro');

  const Estilo(this.texto);
  final String texto;
}

/// Contra quién se juega en el tablero grande. Cada cual tiene un plan y se queda hasta que le ganan; entonces entra quien va detrás.
/// Van en el orden de `Estilo`, y se repite: quien juega sale de la semilla.
enum Adversario {
  nieves('Nieves', Estilo.cazador, 'No hago ruido. Ya lo hará tu rey al caer.', 'Ni me has oído llegar.', 'Hoy he fallado yo. Mañana, no.'),
  anselmo('Don Anselmo', Estilo.muralla, 'Siéntate, criatura. Tengo toda la noche.', 'La paciencia no se enseña.', 'Buena partida. Me voy a por un café.'),
  candela('Candela', Estilo.invasor, '¡El centro es mío! Tú apártate.', '¡Fuera de mi tablero!', '¡Otra vez no! ¡Quiero la revancha!'),
  cuervo('El Cuervo', Estilo.cazador, 'Desde aquí arriba, tu rey brilla mucho.', 'Me lo llevo para el nido.', 'Vuelo bajo, pero vuelvo.'),
  urraca('Doña Urraca', Estilo.muralla, 'De mi casa no me saca nadie.', 'Y límpiate los pies al salir.', 'Me has dejado la casa hecha un asco.'),
  kiko('Kiko', Estilo.invasor, '¡Voy, voy, voy! ¿Has movido ya?', '¡Toma ya! ¿Echamos otra?', '¡Jo! Era de prueba.');

  const Adversario(this.nombre, this.estilo, this.saluda, this.gana, this.pierde);
  final String nombre, saluda, gana, pierde;
  final Estilo estilo;
  String get dibujo => 'rival_$name';
  Adversario get siguiente => values[(index + 1) % values.length];

  /// Una semilla con la que sale este rival.
  int semilla(Random z) => z.nextInt(1 << 27) * values.length + index;
}

enum Parte {
  barriles('Barriles', 'Dale a un barril y explota: alcanza a todo lo que tenga pegado, también a los tuyos'),
  suelo('El suelo se cae', 'Si nadie cae en varios turnos, se hunden las casillas agrietadas. Se ve venir'),
  cosas('Cosas por el suelo', 'Quien se para encima se las queda. Una manzana te pone forzudo'),
  armas('Armas', 'Con un arma se ataca sin moverse. Se gasta al usarla'),
  almas('Almas', 'Quien mata se queda con el alma de su víctima, y se mueve también como ella'),
  poderes('Poderes', 'Las bajas cargan la bala. Llena, una pieza suelta su poder'),
  forja('Forja', 'Las bajas dejan materiales. Con tres se fabrica una pieza'),
  maquina('La máquina', 'Quien coge una ficha tira de la palanca, a ver qué sale'),
  leyes('Leyes', 'Una regla distinta para cada ronda, igual para los dos'),
  gracia('Golpe de gracia', 'Una pieza sola contra tres o más está vendida: se acaba la ronda'),
  rey('El rey manda', 'Tablero de siempre, de ocho por ocho. Si cae tu rey, has perdido'),
  muros('Tus barreras', 'En vez de mover, levanta una barrera donde haga falta. Se rompe de un golpe'),
  arsenal('Arsenal', 'Cartas de guerra: elige una de salida, compra más con tus monedas y puja por las que salgan'),
  ordago('Órdago', 'Una vez por partida, dobla lo que se juega. El otro acepta o se retira'),
  aviso('Poderes con aviso', 'Un poder se marca al elegirlo y sale cuando el otro ya ha jugado');

  const Parte(this.nombre, this.texto);
  final String nombre, texto;
  static int junta(Iterable<Parte> l) => l.fold(0, (m, x) => m | 1 << x.index);
  static final todas = junta(values.where((x) => x != rey && x != muros && x != arsenal && x != ordago && x != aviso)), sencillas = junta(const [barriles, suelo, cosas, armas, gracia]);

  /// El tablero grande se abre de partida en partida: de salida, manzanas y armas, y luego cada una estrena una cosa.
  static const estrenos = [cosas, arsenal, armas, barriles, almas, ordago, poderes, maquina, forja, leyes];
  static int grande(int partidas) => junta([rey, muros, suelo, ...estrenos.take(partidas + 2)]);

  /// Sin suerte: lo que depende solo de lo que se juega. Nada sale de un dado una vez puesto el tablero, que es igual para los dos.
  static final sinSuerte = junta(const [rey, muros, suelo, armas, barriles, almas, poderes]);
}

/// Lo que decide la máquina antes de cada ronda. Es igual para los dos bandos.
typedef Destino = ({Terreno terreno, Ficha? refuerzo, Ley? ley});

/// Lo que sale al tirar. La misma ley nunca sale dos veces seguidas.
Destino destinoAl(Random z, [Ley? anterior, bool grande = false, int? partes]) {
  // Una ley sobre algo que no hay en la partida no sería ley.
  bool sirve(Ley x) => partes == null || switch (x) { Ley.gatillo => hayParte(partes, Parte.poderes), Ley.trucada => hayParte(partes, Parte.maquina), Ley.mercadillo => hayParte(partes, Parte.cosas), Ley.armeria || Ley.pistolas || Ley.cestas => hayParte(partes, Parte.armas), _ => true };
  // Con el rey en juego, dos leyes acababan la partida en un suspiro.
  final l = [for (final x in Ley.values) if (x != anterior && sirve(x) && !(grande && (x == Ley.nitro || x == Ley.animas))) x];
  return (terreno: Terreno.values[z.nextInt(Terreno.values.length)], refuerzo: Ficha.values[z.nextInt(Ficha.values.length)], ley: l[z.nextInt(l.length)]);
}

/// Lo que aprende una pieza de tu banda al subir de nivel. Con ello empieza cada combate de la aventura.
enum Rasgo {
  duro('Piel dura', 'Empieza con chaleco: aguanta un golpe', null),
  fuerte('Forzudo', 'Aguanta un golpe y empuja a los rivales de al lado', Parte.cosas),
  tirador('Gatillo', 'Empieza con una pistola', Parte.armas),
  cestero('Cestero', 'Empieza con una cesta', Parte.armas),
  jinete('Saltarín', 'Se mueve también como un caballo', null, Ficha.caballo),
  cura('Escurridizo', 'Se mueve también como un alfil', null, Ficha.alfil),
  muro('Embestida', 'Se mueve también como una torre', null, Ficha.torre);

  const Rasgo(this.nombre, this.texto, this.pide, [this.alma]);
  final String nombre, texto;

  /// Qué tiene que haberse visto ya para que se pueda aprender.
  final Parte? pide;
  final Ficha? alma;
}

/// Una pieza con nombre propio. Las bajas la acompañan toda la partida.
class Pistolero {
  Pistolero(this.id, this.f, this.nombre, [this.bajas = 0, List<Rasgo>? rasgos, this.cicatriz = 0]) : rasgos = rasgos ?? [];
  Pistolero.deJson(List<dynamic> j)
      : this(j[0] as int, Ficha.values[j[1] as int], j[2] as String, j[3] as int, j.length < 5 ? null : [for (final x in j[4] as List) Rasgo.values[x as int]], j.length < 6 ? 0 : j[5] as int);
  List<Object> aJson() => [id, f.index, nombre, bajas, if (rasgos.isNotEmpty || cicatriz > 0) ...[[for (final x in rasgos) x.index], cicatriz]];

  /// Cómo sale al tablero.
  int codigoDe(int b) => codigo(b, f,
      chaleco: rasgos.contains(Rasgo.duro),
      forzudo: rasgos.contains(Rasgo.fuerte),
      arma: rasgos.contains(Rasgo.tirador) ? Arma.pistola : rasgos.contains(Rasgo.cestero) ? Arma.cesta : null,
      alma: rasgos.map((x) => x.alma).nonNulls.firstOrNull,
      id: id);
  final List<Rasgo> rasgos;

  /// Cada vez que cae, una cicatriz. A la segunda sin curar, no vuelve.
  int cicatriz;
  final int id;
  final Ficha f;
  final String nombre;
  int bajas;
}

/// Piezas sin nombre, para rivales y pruebas.
List<Pistolero> anonimos(List<Ficha> l) => [for (final f in l) Pistolero(0, f, '')];

const maxCartuchos = 5, maxReserva = 3, barril = 7, barrera = 15, _bitChaleco = 16, _bitsAlma = 7 << 5, _bitForzudo = 256, _bitsArma = 15 << 9, _bitLeyenda = 1 << 13, _bitAtrapada = 1 << 14;

/// Lo que hay en una casilla es una pieza, y no un barril, una barrera o nada.
bool esPieza(int c) => c & 7 != 0 && c & 7 != 7;

/// Una casilla ocupada en un número: pieza, bando, chaleco, alma y quién es.
int codigo(int bando, Ficha f, {bool chaleco = false, Ficha? alma, bool forzudo = false, Arma? arma, int id = 0}) =>
    f.index + 1 | bando << 3 | (chaleco ? _bitChaleco : 0) | (alma == null ? 0 : alma.index + 1 << 5) | (forzudo ? _bitForzudo : 0) | (arma == null ? 0 : arma.index + 1 << 9) | id << 15;
int idDe(int c) => c >> 15;

/// El código sin saber quién es: lo que se ve en el tablero.
int aspectoDe(int c) => c & 32767;
Ficha? almaDe(int c) => c & _bitsAlma == 0 ? null : Ficha.values[(c >> 5 & 7) - 1];
int conAlma(int c, Ficha? f) => c & ~_bitsAlma | (f == null ? 0 : f.index + 1 << 5);
int tipoDe(int c) => c & 7;
Ficha fichaDe(int c) => Ficha.values[(c & 7) - 1];
int bandoDe(int c) => c >> 3 & 1;
bool conChaleco(int c) => c & _bitChaleco != 0;
bool esForzudo(int c) => c & _bitForzudo != 0;

/// Lo más alto: quien mata llevando ya un alma y siendo forzudo.
bool esLeyenda(int c) => c & _bitLeyenda != 0;
int comoLeyenda(int c) => c | _bitForzudo | _bitLeyenda;

/// Debajo de una cesta: su próximo turno no cuenta con ella.
bool atrapada(int c) => c & _bitAtrapada != 0;
int enjaulada(int c, bool si) => si ? c | _bitAtrapada : c & ~_bitAtrapada;
Arma? armaDe(int c) => c & _bitsArma == 0 ? null : Arma.values[(c >> 9 & 15) - 1];
int conArma(int c, Arma? a) => c & ~_bitsArma | (a == null ? 0 : a.index + 1 << 9);

/// Una cosa del tablero en un número: dónde y qué.
int cosaEn(int i, Cosa c) => i * 16 + c.index;

/// Lo que pasa en una jugada, en orden, para dibujarlo.
enum Suceso { dispara, muere, mueve, chaleco, explota, cae, llega, asciende, otraVez, poder, lanza, rayo, tren, alma, forja, racha, medianoche, barrera, enjaula, crece, encoge, empuja, armado, anuncia, apunta, aparece, maquina, peonza, gracia, herida, rueda, choca, arde, quema, rebota, ataque, bombardea, mina, blinda }

typedef Evento = (Suceso, int a, int b, int pieza);

/// Lo que desata una jugada más allá del golpe: quién cae, quién sale despedido, por dónde rueda el barril y hasta dónde llega la onda.
typedef Traca = ({Set<int> caen, List<Jugada> van, Set<int> onda, bool explota, int suyas, int mias});

/// Una jugada: de una casilla a otra, o el refuerzo número `-1 - desde` a una casilla.
typedef Jugada = (int desde, int hasta);
const pasar = (99, 99);

/// Los poderes se escriben sumando `poder` a la casilla de salida; lo que se forja, `forja` más el número de receta.
const poder = 100, forja = 200, tirada = 300, muro = 400;

/// Tirar de la máquina con esa pieza, pagando materiales. Es `tirada` más su casilla.
bool esTirada(Jugada m) => m.$1 >= tirada && m.$1 < muro;

/// Levantar una barrera en una casilla.
bool esMuro(Jugada m) => m.$1 == muro;
bool esPoder(Jugada m) => m.$1 >= poder && m.$1 < forja;
bool esForja(Jugada m) => m.$1 >= forja && m.$1 < tirada;

const _recto = [(0, 1), (0, -1), (1, 0), (-1, 0)], _diagonal = [(1, 1), (1, -1), (-1, 1), (-1, -1)], _todas = [..._recto, ..._diagonal];
const _salto = [(1, 2), (2, 1), (-1, 2), (-2, 1), (1, -2), (2, -1), (-1, -2), (-2, -1)];

/// Lo que se pide en una misión, en vez de acabar con el otro bando. Acabar con él también vale.
enum Mision {
  bomba('Desactiva la bomba', 'La bomba', 'Pon una pieza en la bomba y que siga ahí tras el turno del rival. Si se acaba el tiempo, explota.'),
  fuga('Saca al rey', 'La fuga', 'Lleva a tu rey hasta la salida, en la fila de arriba. Si cae o se acaba el tiempo, pierdes.'),
  zona('Toma la plaza', 'La plaza', 'Ten a alguien en la plaza, sin rivales dentro, cuando acabe el turno del rival. Cada vez suma.');

  const Mision(this.nombre, this.corto, this.texto);
  final String nombre, corto, texto;
}

/// Las casillas de una misión y cuántos turnos hay que aguantar en ellas.
class Meta {
  const Meta(this.que, this.donde, this.hace);
  final Mision que;
  final List<int> donde;
  final int hace;
}

class Arena {
  Arena(this.ancho, this.alto, this.tab, this.orden, {this.caidas = 0, this.turno = 0, this.mecha = mechaLarga, List<int>? cartas, List<List<int>>? reservas, this.usados = 0, this.via = -1, this.faltan = cadaTren, List<int>? cargas, List<int>? bajas, List<List<int>>? materiales, List<int>? rachas, this.hechas = 0, this.azar = 0, List<int>? cosas, this.paraCosa = -1, this.ley, this.ciega = false, List<double>? suerte, this.ganador, int? partes, List<int>? muros, List<int>? fuegos})
      : cartas = cartas ?? [0, 0],
        reservas = reservas ?? [[], []],
        cargas = cargas ?? [0, 0],
        bajas = bajas ?? [0, 0],
        materiales = materiales ?? [[], []],
        rachas = rachas ?? [0, 0],
        cosas = cosas ?? [],
        suerte = suerte ?? [0, 0],
        partes = partes ?? Parte.todas,
        muros = muros ?? [0, 0],
        fuegos = fuegos ?? [];
  factory Arena.deJson(Map<String, dynamic> j) {
    final a = Arena(j['w'] as int, j['h'] as int, Uint32List.fromList((j['t'] as List).cast<int>()), (j['o'] as List).cast<int>(),
            caidas: j['k'] as int, turno: j['u'] as int, mecha: j['m'] as int, cartas: (j['c'] as List).cast<int>(), reservas: [for (final r in j['r'] as List) (r as List).cast<int>().toList()], usados: j['x'] as int, via: j['v'] as int, faltan: j['f'] as int, cargas: (j['e'] as List).cast<int>().toList(), bajas: (j['b'] as List).cast<int>().toList(), materiales: [for (final r in j['a'] as List) (r as List).cast<int>().toList()], rachas: (j['q'] as List).cast<int>().toList(), hechas: j['n'] as int, ganador: j['g'] as int?,
            azar: j['z'] as int, cosas: (j['i'] as List).cast<int>().toList(), paraCosa: j['p'] as int, ley: j['l'] == null ? null : Ley.values[j['l'] as int], partes: j['d'] as int?, muros: (j['y'] as List?)?.cast<int>().toList(), fuegos: (j['s'] as List?)?.cast<int>().toList());
    a
      ..viene = j['viene'] as int? ?? -1
      ..apunta = j['apunta'] as int? ?? -1;
    if (j['mision'] case [final int q, final List<dynamic> d, final int h, final int l, final int t]) {
      a
        ..meta = Meta(Mision.values[q], d.cast<int>(), h)
        ..lleva = l
        ..plazo = t;
    }
    if (j['guerra'] case [final List<dynamic> m, final List<dynamic> h, final List<dynamic> s, final List<dynamic> i, final List<dynamic> b, final List<dynamic> n]) {
      a
        ..monedas = m.cast<int>().toList()
        ..mano = [for (final l in h) (l as List).cast<int>().toList()]
        ..salida = [for (final l in s) (l as List).cast<int>().toList()]
        ..minas = i.cast<int>().toList()
        ..bombas = b.cast<int>().toList()
        ..nubes = n.cast<int>().toList();
    }
    return a;
  }
  Map<String, dynamic> aJson() => {if (viene >= 0) 'viene': viene, if (apunta != -1) 'apunta': apunta, if (hayArsenal) 'guerra': [monedas, mano, salida, minas, bombas, nubes], if (meta case final x?) 'mision': [x.que.index, x.donde, x.hace, lleva, plazo], 'w': ancho, 'h': alto, 't': tab, 'o': orden, 'k': caidas, 'u': turno, 'm': mecha, 'c': cartas, 'r': reservas, 'x': usados, 'v': via, 'f': faltan, 'e': cargas, 'b': bajas, 'a': materiales, 'q': rachas, 'n': hechas, 'g': ganador, 'z': azar, 'i': cosas, 'p': paraCosa, 'l': ley?.index, 'd': partes, if (hay(Parte.muros)) 'y': muros, if (fuegos.isNotEmpty) 's': fuegos};

  /// Turnos sin bajas hasta que cae el primer trozo de suelo, y entre un trozo y el siguiente.
  static const mechaLarga = 8, mechaCorta = 4, trozo = 3;

  /// Turnos entre un tren y el siguiente, y puntos para soltar un poder: una baja da uno y perder una pieza, dos.
  static const cadaTren = 9, cargaLlena = 5;

  /// Materiales que caben. El siguiente echa al más antiguo.
  static const bolsillo = 4;

  /// Desde esta jugada las bajas ya no encienden la mecha: el suelo cae sin parar y la ronda se acaba siempre.
  static const medianoche = 34;

  /// En el tablero grande hay sitio y tiempo: el suelo no se mueve hasta las doce, que tardan más.
  late final bool grande = hay(Parte.rey);
  int get doce => grande ? 50 : medianoche;

  /// Donde ha reventado un barril quedan llamas: casilla por 16 más las jugadas que les quedan. Quien entra, andando o de un empujón, se lleva un golpe.
  final List<int> fuegos;
  static const llamas = 3;
  bool arde(int i) => fuegos.any((x) => x ~/ 16 == i);

  /// Barreras que le quedan por levantar a cada bando.
  final List<int> muros;
  static const cuantosMuros = 3;

  /// Ninguna ronda puede durar más jugadas que esto.
  int get cota => doce + mechaLarga + mechaCorta * (tab.length / trozo).ceil();

  /// Un tablero a partir de un dibujo: mayúsculas abajo, minúsculas arriba, `*` barril. P C A T D R.
  static Arena dibujada(List<String> filas, {int turno = 0, List<Cartucho> c0 = const [], List<Cartucho> c1 = const [], List<Ficha> r0 = const [], int mecha = mechaLarga, int carga = 0, List<Resto> m0 = const [], int via = -1, int faltan = cadaTren, List<int> cosas = const [], int azar = 1, Ley? ley, int? partes}) {
    final t = Uint32List.fromList([for (final x in filas.join().split('')) x == '.' ? 0 : (x == '*' ? barril : codigo(x == x.toUpperCase() ? 0 : 1, Ficha.values['pcatdr'.indexOf(x.toLowerCase())]))]);
    return Arena(filas.first.length, filas.length, t, [for (var i = 0; i < t.length; i++) i], turno: turno, mecha: mecha, via: via, faltan: faltan, cargas: [carga, 0], materiales: [[for (final m in m0) m.index], []], cartas: [Partida.mascara(c0), Partida.mascara(c1)], reservas: [[for (final f in r0) codigo(0, f)], []], cosas: [...cosas], azar: azar, ley: ley, partes: partes ?? Parte.todas & ~(1 << Parte.gracia.index));
  }

  /// El arsenal de cada bando: monedas, cartas en la mano y las tres de salida mientras no se elija una.
  List<int> monedas = [0, 0];
  List<List<int>> mano = [[], []], salida = [[], []];

  /// Minas y bombas por caer, como casilla por 2 más el bando. Nubes, casilla por 16 más las jugadas que les quedan.
  List<int> minas = [], bombas = [], nubes = [];

  /// Mientras actúa una carta de guerra, los reyes no se enteran.
  bool _blindados = false;
  void _armaDe(Arena a, [int Function(int)? gira]) {
    if (!a.hayArsenal) return;
    final g = gira ?? (int i) => i;
    monedas = [...a.monedas];
    mano = [for (final l in a.mano) [...l]];
    salida = [for (final l in a.salida) [...l]];
    minas = [for (final x in a.minas) g(x ~/ 2) * 2 + x % 2];
    bombas = [for (final x in a.bombas) x ~/ 128 * 128 + g(x ~/ 2 % 64) * 2 + x % 2];
    nubes = [for (final x in a.nubes) g(x ~/ 16) * 16 + x % 16];
  }

  final int ancho, alto;
  final Uint32List tab;

  /// Orden en el que cae el suelo, fijado antes de empezar. Las próximas `trozo` casillas se ven agrietadas.
  final List<int> orden;
  int caidas, turno, mecha;
  final List<int> cartas;
  final List<List<int>> reservas;

  /// Cartuchos de un solo uso ya gastados: 2 bits por efecto.
  int usados;
  final List<int> bajas;

  /// Fila por la que pasará el tren, o -1. Siempre está a la vista, con los turnos que faltan.
  int via, faltan;
  final List<int> cargas;

  /// Materiales de cada bando, del más antiguo al más nuevo, y turnos seguidos con baja.
  final List<List<int>> materiales;
  final List<int> rachas;
  int hechas;

  /// La suerte de lo que queda de ronda: con las mismas jugadas, dos móviles sacan lo mismo.
  int azar;

  /// Lo que hay por recoger, y turnos hasta que cae lo siguiente. -1 si no cae nada.
  final List<int> cosas;
  int paraCosa;

  /// Lo que está a punto de caer y dónde, como en `cosas`, o -1. Se marca dos jugadas antes: los dos pueden ir a por ello.
  int viene = -1;

  /// El poder que está a punto de salir: quién por 64 y a dónde, o -1. El móvil lo anuncia antes de su turno, y solo puede ser ese.
  /// Entre dos personas (`Parte.aviso`) se elige gastando el turno y sale solo cuando el otro ya ha jugado.
  /// Con -2, ha dicho que ninguno.
  int apunta = -1;
  int get quienApunta => apunta < 0 ? -1 : apunta ~/ 64;
  int get blanco => apunta < 0 ? -1 : apunta % 64;
  bool _anunciado(Jugada m) => apunta >= 0 && m.$1 == poder + quienApunta && m.$2 == blanco;

  /// Hay un poder del otro a punto de salir.
  bool get amago => apunta >= 0 && _enemiga(quienApunta, turno) && (hay(Parte.aviso) || lista(1 - turno));

  /// Para mirar qué haría un poder sin esperar al aviso.
  bool yaMismo = false;
  bool get _avisan => hay(Parte.aviso) && !yaMismo;

  /// Sale el poder que `b` dejó marcado, si quien lo iba a soltar sigue en pie y aún puede.
  void _cumple(int que, int b, List<Evento>? ev) {
    final m = (poder + que ~/ 64, que % 64);
    if (!_mia(que ~/ 64, b)) return;
    final x = copia()
      ..turno = b
      ..cargas[b] = cargaLlena;
    if (!x._todasLas(true).contains(m)) return;
    final carga = cargas[b];
    _suelta(que ~/ 64, que % 64, ev);
    cargas[b] = min(cargaLlena, cargas[b] + carga);
  }

  /// Con la carga llena, el móvil elige ya a quien promete más. Se llama cuando acaba de jugar.
  void preparaPoder(int b) {
    apunta = -2;
    if (!lista(b) || ganador != null) return;
    final x = copia()..turno = b;
    var mejor = 0;
    for (final m in x._todasLas(true)) {
      if (!esPoder(m)) continue;
      final v = _Busca._promesa(x, m);
      if (v > mejor) {
        mejor = v;
        apunta = (m.$1 - poder) * 64 + m.$2;
      }
    }
  }

  static const maxCosas = 3, cadaPistola = 3;
  int get cadaCosa => ley == Ley.mercadillo ? 3 : 5;
  Cosa? cosa(int i) {
    for (final x in cosas) {
      if (x ~/ 16 == i) return Cosa.values[x % 16];
    }
    return null;
  }

  final Ley? ley;

  /// Qué hay en esta partida. Lo que falta no aparece, no carga y no se enseña.
  final int partes;
  bool hay(Parte x) => partes & 1 << x.index != 0;

  /// La mecha corre desde el principio o, si aún no se ha explicado, solo para que ninguna partida sea eterna.
  bool get hayMecha => !grande && hay(Parte.suelo) || hechas >= doce;

  /// Para pensar sin hacer trampa: el azar no se destapa, solo se apunta lo que suele valer.
  bool ciega;
  final List<double> suerte;
  int _dado(int n) => ((azar = azar * 1103515245 + 12345 & 0x7fffffff) >> 8) % n;
  int _alAzar(List<int> pesos) {
    var x = _dado(pesos.fold(0, (a, b) => a + b));
    return pesos.indexWhere((p) => (x -= p) < 0);
  }

  int? ganador;

  /// En una misión, lo que hay que hacer, lo que se lleva cumplido y los turnos que quedan. Siempre la cumple el bando 0.
  Meta? meta;
  int lleva = 0, plazo = 0;

  /// Si la casilla o la zona es suya: hay alguien del bando 0 y nadie del otro.
  bool get _suya => meta!.donde.any((i) => _mia(i, 0)) && !meta!.donde.any((i) => _mia(i, 1));

  /// Mira si la misión ha acabado. `pasa` es si el turno cambia de mano.
  void _mide(int yo, bool pasa, List<Evento>? ev) {
    final x = meta!;
    if (x.que == Mision.fuga) {
      final r = reyDe(0);
      if (r < 0 || x.donde.contains(r)) ganador = r < 0 ? 1 : 0;
    } else if (pasa && yo == 1 && _suya && ++lleva >= x.hace) {
      ganador = 0;
    }
    if (ganador != null || !pasa || yo == 0 || --plazo > 0) return;
    ganador = 1;
    if (x.que == Mision.bomba) ev?.add((Suceso.explota, x.donde.first, x.donde.first, 0));
  }

  Arena copia() => Arena(ancho, alto, Uint32List.fromList(tab), orden, caidas: caidas, turno: turno, mecha: mecha, cartas: cartas, reservas: [...reservas], usados: usados, via: via, faltan: faltan, cargas: [...cargas], bajas: [...bajas], materiales: [...materiales], rachas: [...rachas], hechas: hechas, ganador: ganador, azar: azar, cosas: [...cosas], paraCosa: paraCosa, ley: ley, ciega: ciega, suerte: [...suerte], partes: partes, muros: [...muros], fuegos: [...fuegos])
    ..meta = meta
    ..lleva = lleva
    ..plazo = plazo
    ..viene = viene
    ..apunta = apunta
    .._armaDe(this);

  /// El mismo tablero visto desde el otro lado. Solo sirve para dibujarlo: las reglas se calculan siempre del derecho.
  Arena vuelta() => Arena(ancho, alto, Uint32List.fromList(tab.reversed.toList()), [for (final i in orden) tab.length - 1 - i], caidas: caidas, turno: turno, mecha: mecha, cartas: cartas, reservas: reservas, usados: usados, via: via < 0 ? -1 : alto - 1 - via, faltan: faltan, cargas: cargas, bajas: bajas, materiales: materiales, rachas: rachas, hechas: hechas, ganador: ganador, azar: azar, cosas: [for (final x in cosas) (tab.length - 1 - x ~/ 16) * 16 + x % 16], paraCosa: paraCosa, ley: ley, partes: partes, muros: muros, fuegos: [for (final x in fuegos) (tab.length - 1 - x ~/ 16) * 16 + x % 16])
    ..meta = meta == null ? null : Meta(meta!.que, [for (final x in meta!.donde) tab.length - 1 - x], meta!.hace)
    ..lleva = lleva
    ..plazo = plazo
    ..viene = viene < 0 ? -1 : (tab.length - 1 - viene ~/ 16) * 16 + viene % 16
    ..apunta = apunta < 0 ? apunta : (tab.length - 1 - quienApunta) * 64 + tab.length - 1 - blanco
    .._armaDe(this, (i) => tab.length - 1 - i);

  /// Lo mismo con lo que ha pasado en una jugada.
  List<Evento> sucesosVueltos(List<Evento> ev) {
    final u = tab.length - 1;
    // El tren se anota en la primera casilla de su fila; del revés es la última.
    return [for (final (s, a, b, c) in ev) s == Suceso.tren ? (s, u - a - ancho + 1, u - b - ancho + 1, c) : (s, u - a, u - b, c)];
  }

  bool tiene(int b, Cartucho c) => cartas[b] & c.bit != 0;
  bool duo(int b, Duo x) => cartas[b] & x.bits == x.bits;
  bool _gastado(int b, int que) => usados & 1 << (que * 2 + b) != 0;
  void _gasta(int b, int que) => usados |= 1 << (que * 2 + b);
  /// La dama llega a todas partes, pero no de lejos: así no manda sola.
  static const alcanceDama = 3;
  int get _dama => grande ? 9 : alcanceDama;
  static const _doble = 0, _granada = 1, _relicario = 2, _frio = 3;

  late final List<bool> _hueco = _calculaHuecos();
  List<bool> _calculaHuecos() {
    final h = List.filled(ancho * alto, false);
    for (var i = 0; i < caidas; i++) {
      h[orden[i]] = true;
    }
    return h;
  }

  bool lista(int b) => cargas[b] >= cargaLlena && ley != Ley.cuchillo && hay(Parte.poderes);
  bool hueco(int i) => _hueco[i];

  /// Casillas que caerán cuando se acabe la mecha.
  Iterable<int> get agrietadas => orden.skip(caidas).take(trozo);
  int cuantas(int b) {
    var n = 0;
    for (final c in tab) {
      if (esPieza(c) && bandoDe(c) == b) n++;
    }
    return n;
  }

  /// Piezas del tablero que no son peones.
  int _figuras(int b) {
    var n = 0;
    for (final c in tab) {
      if (esPieza(c) && bandoDe(c) == b && tipoDe(c) != 1) n++;
    }
    return n;
  }

  bool _rival(int c, int b) => c != 0 && (!esPieza(c) || bandoDe(c) != b);

  /// Jugadas de la pieza que hay en `i`.
  void deCasilla(int i, List<Jugada> r, {bool solo = false}) {
    final c = tab[i];
    if (!esPieza(c) || atrapada(c)) return;
    final b = bandoDe(c), f = i ~/ ancho, k = i % ancho, dir = b == 0 ? -1 : 1;
    void mira(List<(int, int)> pasos, int max, {bool anda = true, bool dispara = true}) {
      for (final (df, dk) in pasos) {
        for (var n = 1; n <= max; n++) {
          final x = f + df * n;
          var y = k + dk * n;
          if (ley == Ley.redondo) y %= ancho;
          if (x < 0 || y < 0 || x >= alto || y >= ancho) break;
          final j = x * ancho + y;
          if (j == i) break;
          // Los huecos se sobrevuelan, pero no se puede parar en ellos.
          if (_hueco[j]) continue;
          final q = tab[j];
          if (q == 0) {
            if (anda) r.add((i, j));
          } else {
            if (dispara && _rival(q, b)) r.add((i, j));
            break;
          }
        }
      }
    }

    final desde = r.length, alma = almaDe(c);
    void como(Ficha ficha) {
    switch (ficha) {
      case Ficha.peon:
        mira([(dir, 0)], 1, dispara: tiene(b, Cartucho.bayoneta));
        // Solo un paso más, y sin saltar por encima de nadie.
        if (tiene(b, Cartucho.ascenso) && f + 2 * dir >= 0 && f + 2 * dir < alto && tab[i + dir * ancho] == 0 && tab[i + 2 * dir * ancho] == 0 && !_hueco[i + 2 * dir * ancho]) r.add((i, i + 2 * dir * ancho));
        // En el tablero grande, dos pasos de salida, como siempre.
        if (grande && (b == 0 ? f == alto - 2 : f == 1) && !tiene(b, Cartucho.ascenso) && tab[i + dir * ancho] == 0 && tab[i + 2 * dir * ancho] == 0 && !_hueco[i + 2 * dir * ancho]) r.add((i, i + 2 * dir * ancho));
        mira([(dir, 1), (dir, -1)], 1, anda: false);
        if (tiene(b, Cartucho.botas)) mira(const [(0, 1), (0, -1)], 1);
      case Ficha.caballo:
        mira(_salto, 1);
        if (tiene(b, Cartucho.herradura)) mira(_todas, 1, dispara: false);
      case Ficha.alfil:
        mira(_diagonal, 9);
        if (tiene(b, Cartucho.mira)) mira(_recto, 1, dispara: false);
      case Ficha.torre:
        mira(_recto, 9);
      case Ficha.dama:
        mira(_todas, _dama);
      case Ficha.rey:
        mira(_todas, 1);
        if (tiene(b, Cartucho.pistolero)) {
          final ya = {for (final x in r) if (x.$1 == i) x.$2}, n = r.length;
          mira(_todas, 2, anda: false);
          for (var q = r.length - 1; q >= n; q--) {
            if (ya.contains(r[q].$2)) r.removeAt(q);
          }
        }
    }
    }

    como(fichaDe(c));
    // El alma suma sus movimientos, sin repetir los que ya tenía.
    final suyas = ley == Ley.redondo ? desde : r.length;
    if (alma != null && alma != fichaDe(c)) como(alma);
    if (solo && fichaDe(c) != Ficha.caballo && alma != Ficha.caballo) mira(_salto, 1);
    if (armaDe(c) == Arma.cesta) {
      // La cesta solo sirve contra piezas, y si se puede apuñalar, se apuñala.
      for (final (df, dk) in _todas) {
        for (final j in _linea(i, df, dk).take(3)) {
          if (tab[j] == 0) continue;
          if (_enemiga(j, b) && !atrapada(tab[j])) r.add((i, j));
          break;
        }
      }
    } else if (armaDe(c) case final x?) {
      final (pasos, max) = switch (x) { Arma.escopeta => (_todas, 1), Arma.rifle => (_todas, 9), Arma.pistola || Arma.bazuca || Arma.lanzallamas || Arma.cesta => (_todas, 3), Arma.bumeran => (_salto, 1), Arma.metralleta => (_todas, 2) };
      mira(pasos, max, anda: false);
    }
    if (r.length == suyas) return;
    var fin = suyas;
    for (var q = suyas; q < r.length; q++) {
      var nueva = true;
      for (var k = desde; k < fin && nueva; k++) {
        nueva = r[k].$2 != r[q].$2;
      }
      if (nueva) r[fin++] = r[q];
    }
    r.length = fin;
  }

  /// Si con esa jugada se lanza la cesta en vez de atacar.
  bool lanzaCesta(int a, int z) {
    if (a < 0 || a >= tab.length || armaDe(tab[a]) != Arma.cesta || !esPieza(tab[z])) return false;
    final c = tab[a], l = <Jugada>[];
    tab[a] = conArma(c, null);
    deCasilla(a, l, solo: tiene(bandoDe(c), Cartucho.ultimo) && cuantas(bandoDe(c)) == 1);
    tab[a] = c;
    return !l.contains((a, z));
  }

  /// Todas las jugadas de quien tiene el turno. Nunca está vacía: si no hay ninguna, se pasa.
  List<Jugada> get jugadas => _todasLas(true);
  List<Jugada> _todasLas(bool conPoderes, {bool breve = false}) {
    final r = <Jugada>[], solo = tiene(turno, Cartucho.ultimo) && cuantas(turno) == 1;
    for (var i = 0; i < tab.length; i++) {
      final c = tab[i];
      if (esPieza(c) && bandoDe(c) == turno) deCasilla(i, r, solo: solo);
    }
    final vistos = <int>{};
    for (final (k, p) in reservas[turno].indexed) {
      if (vistos.add(aspectoDe(p))) r.addAll([for (final i in aterrizajes(turno)) (-1 - k, i)]);
    }
    if (conPoderes && lista(turno)) {
      for (var i = 0; i < tab.length; i++) {
        final c = tab[i];
        if (!atrapada(c) && esPieza(c) && bandoDe(c) == turno) r.addAll([for (final z in blancos(i)) (poder + i, z)]);
      }
    }
    if (conPoderes && materiales[turno].length >= 3) {
      final l = recetas(turno).toList();
      // Para pensar por delante bastan las dos recetas que más valen, cada una en su mejor sitio.
      if (breve && l.length > 2) l.sort((x, y) => (y.crea?.valor ?? 4) - (x.crea?.valor ?? 4));
      for (final x in breve ? l.take(2) : l) {
        final sitios = yunques(turno, x);
        if (breve && sitios.isNotEmpty) {
          r.add((forja + x.index, sitios.reduce((p, q) => _Busca._promesaForja(this, (forja + x.index, q)) > _Busca._promesaForja(this, (forja + x.index, p)) ? q : p)));
        } else {
          r.addAll([for (final z in sitios) (forja + x.index, z)]);
        }
      }
    }
    if (conPoderes && hay(Parte.maquina) && materiales[turno].length >= precioMaquina) {
      // Para pensar basta con quien menos pierde si sale la calavera.
      int? barata;
      for (var i = 0; i < tab.length; i++) {
        if (!_mia(i, turno)) continue;
        if (!breve) r.add((tirada + i, i));
        if (barata == null || tipoDe(tab[i]) < tipoDe(tab[barata])) barata = i;
      }
      if (breve && barata != null) r.add((tirada + barata, barata));
    }
    if (conPoderes && muros[turno] > 0) r.addAll([for (final z in breve ? _murosUtiles() : solares(turno)) (muro, z)]);
    if (conPoderes && hayArsenal) {
      if (breve) {
        r.addAll(_utiles(breve: true));
      } else {
        for (final x in Ataque.values) {
          if (puede(turno, x)) r.addAll([for (final z in blancosDe(x, turno)) (guerra + x.index, z)]);
        }
        // Elegir carta no es jugar: solo se ofrece a quien puede hacer algo más.
        if (r.isNotEmpty) r.addAll([for (final x in salida[turno]) (escoge + x, 0)]);
      }
    }
    return r.isEmpty ? [pasar] : r;
  }

  /// Dónde se puede levantar una barrera: donde no haya nada, menos en las dos filas del rival.
  List<int> solares(int b) => [
        for (var i = b == 0 ? 2 * ancho : 0; i < (b == 0 ? tab.length : tab.length - 2 * ancho); i++)
          if (tab[i] == 0 && !_hueco[i] && !arde(i) && cosa(i) == null && !minada(i)) i
      ];

  /// Las barreras que de verdad tapan un golpe: entre una pieza que importa y quien la apunta de lejos.
  Iterable<int> _murosUtiles() {
    final r = <int>{}, vale = solares(turno).toSet();
    for (var i = 0; i < tab.length; i++) {
      if (!_mia(i, turno) || tipoDe(tab[i]) < 4) continue;
      for (final (df, dk) in _todas) {
        final l = _linea(i, df, dk).toList(), n = l.indexWhere((x) => tab[x] != 0);
        if (n < 1 || !_enemiga(l[n], turno)) continue;
        final t = fichaDe(tab[l[n]]), arma = armaDe(tab[l[n]]);
        if (t == Ficha.dama || t == (df == 0 || dk == 0 ? Ficha.torre : Ficha.alfil) || arma != null && arma != Arma.escopeta && arma != Arma.bumeran) r.addAll(l.take(min(n, 2)).where(vale.contains));
      }
    }
    return r;
  }

  /// Dónde está el rey de un bando, o -1.
  int reyDe(int b) => tab.indexWhere((c) => tipoDe(c) == 6 && bandoDe(c) == b);

  /// Materiales que cuesta tirar de la máquina sin tener ficha.
  static const precioMaquina = 3;

  /// Lo que puede forjar un bando con lo que tiene.
  Iterable<Receta> recetas(int b) => Receta.values.where((x) => x.con(materiales[b]));

  /// Dónde puede caer lo que se forja: tus dos filas; con Yunque, todo menos las dos del rival. Una explosión, donde alcance a alguien.
  List<int> yunques(int b, Receta x) => x.crea == null ? [
        for (var i = 0; i < tab.length; i++)
          if (!_hueco[i] && (_enemiga(i, b) || _todas.any((d) => _enemiga(_paso(i, d.$1, d.$2), b)))) i
      ] : [
        for (var i = 0; i < tab.length; i++)
          if (tab[i] == 0 && !_hueco[i] && !arde(i))
            if (switch (b == 0 ? alto - 1 - i ~/ ancho : i ~/ ancho) { < 2 => true, final f => f < alto - 2 && tiene(b, Cartucho.yunque) }) i
      ];

  /// Gasta los materiales más antiguos y pone la pieza.
  void _forja(Receta x, int z, List<Evento>? ev) {
    final b = turno;
    final l0 = [...materiales[b]];
    for (var k = 0; k < 3; k++) {
      for (var n = 0; n < x.pide[k]; n++) {
        l0.remove(k);
      }
    }
    materiales[b] = l0;
    ev?.add((Suceso.forja, z, z, x.index));
    if (x.crea == null) {
      if (esPieza(tab[z])) _da(z, ev);
      return _explota(z, ev, vacia: true);
    }
    tab[z] = x.codigoDe(b);
    ev?.add((Suceso.llega, z, z, tab[z]));
    if (x != Receta.pareja) return;
    // El segundo peón, en el sitio libre más cercano.
    int lejos(int i) => (i ~/ ancho - z ~/ ancho).abs() + (i % ancho - z % ancho).abs();
    final l = yunques(b, x);
    if (l.isEmpty) return;
    final i = l.reduce((p, q) => lejos(q) < lejos(p) ? q : p);
    tab[i] = x.codigoDe(b);
    ev?.add((Suceso.llega, i, i, tab[i]));
  }

  void _guardaMaterial(int b, Resto m) {
    if (!hay(Parte.forja)) return;
    final l = materiales[b];
    materiales[b] = [...l.length < bolsillo ? l : l.skip(1), m.index];
  }

  int? _paso(int i, int df, int dk, [int n = 1]) {
    final x = i ~/ ancho + df * n;
    var y = i % ancho + dk * n;
    if (ley == Ley.redondo) y %= ancho;
    return x < 0 || y < 0 || x >= alto || y >= ancho ? null : x * ancho + y;
  }

  /// Las casillas en una dirección, hasta el borde o hasta dar la vuelta entera.
  Iterable<int> _linea(int i, int df, int dk) sync* {
    for (var n = 1;; n++) {
      final x = _paso(i, df, dk, n);
      if (x == null || x == i) return;
      yield x;
    }
  }

  /// Hacia dónde queda `z` desde `a`, por el camino más corto. Nada si no está en línea.
  (int, int)? _rumbo(int a, int z) {
    (int, int)? r;
    var cerca = 99;
    for (final (df, dk) in _todas) {
      final n = _linea(a, df, dk).toList().indexOf(z);
      if (n >= 0 && n < cerca) {
        cerca = n;
        r = (df, dk);
      }
    }
    return r;
  }

  bool _enemiga(int? i, int b) => i != null && esPieza(tab[i]) && bandoDe(tab[i]) != b;

  bool _mia(int i, int b) => esPieza(tab[i]) && bandoDe(tab[i]) == b;

  /// Primer rival en una dirección. Con `tapa`, lo que haya en medio lo protege.
  int? _primera(int i, int df, int dk, int b, {required bool tapa}) {
    for (final z in _linea(i, df, dk)) {
      if (_enemiga(z, b)) return z;
      if (tapa && tab[z] != 0) return null;
    }
    return null;
  }

  /// Dónde puede soltar su poder la pieza de `i`. Solo sitios en los que sirve de algo.
  List<int> blancos(int i) {
    final b = bandoDe(tab[i]);
    switch (fichaDe(tab[i])) {
      case Ficha.peon:
        return [
          for (var df = -2; df <= 2; df++)
            for (var dk = -2; dk <= 2; dk++)
              if (_paso(i, df, dk) case final z? when z != i && !_hueco[z] && (_enemiga(z, b) || _recto.any((d) => _enemiga(_paso(z, d.$1, d.$2), b)))) z
        ];
      case Ficha.caballo:
        return [for (var z = 0; z < tab.length; z++) if (tab[z] == 0 && !_hueco[z] && !arde(z) && _recto.any((d) => _enemiga(_paso(z, d.$1, d.$2), b))) z];
      case Ficha.alfil || Ficha.torre || Ficha.dama:
        final f = fichaDe(tab[i]);
        return [for (final (df, dk) in f == Ficha.alfil ? _diagonal : (f == Ficha.torre ? _recto : _todas)) ?_primera(i, df, dk, b, tapa: f == Ficha.dama)];
      case Ficha.rey:
        return [for (final (df, dk) in _todas) if (_paso(i, df, dk) case final z? when tab[z] == 0 && !_hueco[z] && !arde(z)) z];
    }
  }

  /// Suelta el poder. Devuelve si da otro turno.
  bool _suelta(int a, int z, List<Evento>? ev) {
    final b = bandoDe(tab[a]), f = fichaDe(tab[a]), alma = almaDe(tab[a]), c = conAlma(tab[a], null);
    ev?.add((Suceso.poder, a, z, tab[a]));
    tab[a] = c;
    cargas[b] = alma == Ficha.dama ? 2 : 0;
    void pega(int x) {
      if (alma == Ficha.alfil) tab[x] &= ~(esPieza(tab[x]) ? _bitChaleco : 0);
      _da(x, ev);
    }

    void cruz() {
      for (final (df, dk) in _recto) {
        if (_paso(z, df, dk) case final x?) {
          if (f == Ficha.caballo ? _enemiga(x, b) : (tab[x] != 0 && (!esPieza(tab[x]) || bandoDe(tab[x]) != b || !tiene(b, Cartucho.piromano)))) pega(x);
        }
      }
    }

    switch (f) {
      case Ficha.peon:
        ev?.add((Suceso.lanza, a, z, c));
        ev?.add((Suceso.explota, z, z, 0));
        pega(z);
        cruz();
      case Ficha.caballo:
        tab[a] = 0;
        tab[z] = c;
        ev?.add((Suceso.mueve, a, z, c));
        ev?.add((Suceso.explota, z, z, 0));
        cruz();
      case Ficha.alfil || Ficha.torre:
        final (df, dk) = _rumbo(a, z)!;
        final l = _linea(a, df, dk).toList();
        ev?.add((Suceso.rayo, a, l.last, c));
        for (final x in l) {
          if (_enemiga(x, b)) pega(x);
        }
      case Ficha.dama:
        ev?.add((Suceso.dispara, a, z, c));
        pega(z);
        if (tab[a] != 0) tab[a] |= _bitChaleco;
      case Ficha.rey:
        tab[z] = codigo(b, alma == Ficha.caballo || alma == Ficha.alfil ? alma! : Ficha.peon, chaleco: true);
        ev?.add((Suceso.llega, z, z, tab[z]));
        _asciende(z, ev);
    }
    final en = f == Ficha.caballo ? z : a;
    if (alma == Ficha.peon) {
      ev?.add((Suceso.explota, z, z, 0));
      for (final (df, dk) in _todas) {
        if (_paso(z, df, dk) case final x? when _enemiga(x, b)) pega(x);
      }
    }
    if (alma == Ficha.torre) {
      if (_mia(en, b)) tab[en] |= _bitChaleco;
      for (final (df, dk) in f == Ficha.dama ? _todas : const <(int, int)>[]) {
        if (_paso(a, df, dk) case final x? when _mia(x, b)) tab[x] |= _bitChaleco;
      }
    }
    if (alma == Ficha.rey) {
      for (final (df, dk) in _todas) {
        if (_paso(en, df, dk) case final x? when tab[x] == 0 && !_hueco[x]) {
          tab[x] = codigo(b, Ficha.peon);
          ev?.add((Suceso.llega, x, x, tab[x]));
          break;
        }
      }
    }
    return f == Ficha.rey || alma == Ficha.caballo;
  }

  /// Dónde puede entrar un refuerzo: tus dos filas, o cualquier sitio con Paracaídas.
  List<int> aterrizajes(int b) => [
        for (var i = 0; i < tab.length; i++)
          if (tab[i] == 0 && !_hueco[i] && !arde(i) && (tiene(b, Cartucho.paracaidas) || (b == 0 ? i ~/ ancho >= alto - 2 : i ~/ ancho < 2))) i
      ];

  bool _enCadena = false;

  /// Un tiro en `i`. Devuelve si hubo baja.
  bool _da(int i, List<Evento>? ev) {
    final c = tab[i];
    if (c == 0) return false;
    if (_blindados && tipoDe(c) == 6) {
      ev?.add((Suceso.blinda, i, i, c));
      return false;
    }
    if (c == barril) {
      _explota(i, ev);
      return false;
    }
    if (c == barrera) {
      tab[i] = 0;
      ev?.add((Suceso.barrera, i, i, 0));
      return false;
    }
    if (conChaleco(c)) {
      tab[i] = c & ~_bitChaleco;
      ev?.add((Suceso.chaleco, i, i, c));
      return false;
    }
    // Quien está forzudo aguanta un golpe y se desinfla.
    if (esForzudo(c)) {
      tab[i] = c & ~(_bitForzudo | _bitLeyenda);
      ev?.add((Suceso.encoge, i, i, tab[i]));
      return false;
    }
    tab[i] = 0;
    bajas[1 - bandoDe(c)]++;
    ev?.add((Suceso.muere, i, i, c));
    if (tipoDe(c) == 1 && tiene(bandoDe(c), Cartucho.kamikaze)) {
      ev?.add((Suceso.explota, i, i, 0));
      for (final (df, dk) in duo(bandoDe(c), Duo.carga) ? _todas : _recto) {
        if (_paso(i, df, dk) case final x? when _enemiga(x, bandoDe(c))) _da(x, ev);
      }
    }
    // Nitroglicerina: quien muere explota, pero quien muere por esa explosión ya no.
    if (ley == Ley.nitro && !_enCadena) {
      _enCadena = true;
      ev?.add((Suceso.explota, i, i, 0));
      for (final (df, dk) in _recto) {
        if (_paso(i, df, dk) case final x? when tab[x] != 0) _da(x, ev);
      }
      _enCadena = false;
    }
    if (tipoDe(c) == 5 && tiene(bandoDe(c), Cartucho.matrioska)) {
      tab[i] = conAlma(c, null) & ~7 | Ficha.torre.index + 1 | (duo(bandoDe(c), Duo.viuda) ? _bitChaleco : 0);
      ev?.add((Suceso.llega, i, i, tab[i]));
    } else if (almaDe(c) != null && tiene(bandoDe(c), Cartucho.relicario) && !_gastado(bandoDe(c), _relicario)) {
      _gasta(bandoDe(c), _relicario);
      tab[i] = codigo(bandoDe(c), Ficha.peon);
      ev?.add((Suceso.llega, i, i, tab[i]));
    }
    return true;
  }

  /// Un balazo o una explosión en `i`: quien lo aguanta sale despedido. Devuelve si hubo baja.
  bool _daFuerte(int i, int df, int dk, List<Evento>? ev) {
    final c = tab[i];
    if (_da(i, ev)) return true;
    if (esPieza(c) && tab[i] != 0 && !(_blindados && tipoDe(c) == 6)) _despide(i, df, dk, ev);
    return false;
  }

  /// La bala sale rebotada de `z` hacia el rival más cercano, menos hacia atrás.
  void _rebota(int z, (int, int) venia, List<Evento>? ev, [int veces = 1]) {
    (int, int)? hacia;
    int? blanco;
    var cerca = 4;
    for (final d in _todas) {
      if (d == (-venia.$1, -venia.$2)) continue;
      final x = _primera(z, d.$1, d.$2, turno, tapa: true);
      if (x == null) continue;
      final n = _linea(z, d.$1, d.$2).toList().indexOf(x) + 1;
      if (n >= cerca) continue;
      cerca = n;
      blanco = x;
      hacia = d;
    }
    if (blanco == null) return;
    ev?.add((Suceso.rebota, z, blanco, 0));
    _daFuerte(blanco, hacia!.$1, hacia.$2, ev);
    if (veces > 1) _rebota(blanco, hacia, ev, veces - 1);
  }

  /// La carambola: vuela una casilla, y si hay algo detrás, el golpe se lo lleva eso, y puede salir despedido a su vez.
  /// Se acaba siempre: cada golpe quita un chaleco, unas fuerzas, una barrera, un barril o una pieza.
  void _despide(int i, int df, int dk, List<Evento>? ev) {
    final y = _paso(i, df, dk), c = tab[i];
    if (y == null || y == i) return;
    if (tab[y] != 0) {
      ev?.add((Suceso.choca, i, y, c));
      _daFuerte(y, df, dk, ev);
      return;
    }
    tab[i] = 0;
    tab[y] = c;
    ev?.add((Suceso.empuja, i, y, c));
    _aterriza(y, ev);
  }

  /// Lo que le pasa a quien llega a una casilla empujado o andando: cae, se quema o asciende.
  void _aterriza(int y, List<Evento>? ev) {
    final c = tab[y];
    if (!esPieza(c)) return;
    if (_hueco[y]) {
      tab[y] = 0;
      bajas[1 - bandoDe(c)]++;
      ev?.add((Suceso.muere, y, y, c));
      return;
    }
    if (arde(y)) {
      ev?.add((Suceso.quema, y, y, c));
      _da(y, ev);
    }
    if (tab[y] != 0) _asciende(y, ev);
  }

  /// La patada: el barril rueda hasta que da con algo y revienta allí. En el borde se para, y por un agujero se pierde.
  void _patea(int z, int df, int dk, List<Evento>? ev) {
    var x = z;
    for (var n = 0; n < ancho + alto; n++) {
      final y = _paso(x, df, dk);
      if (y == null || tab[y] != 0) break;
      x = y;
      if (_hueco[x] || arde(x)) break;
    }
    final y = _paso(x, df, dk), para = y == null || tab[y] == 0;
    if (x == z) return _explota(z, ev);
    tab[z] = 0;
    ev?.add((Suceso.rueda, z, x, _hueco[x] ? 0 : barril));
    if (_hueco[x]) return;
    tab[x] = barril;
    if (!para || arde(x)) _explota(x, ev);
  }

  void _prende(int i, List<Evento>? ev) {
    fuegos
      ..removeWhere((x) => x ~/ 16 == i)
      ..add(i * 16 + llamas + (duo(turno, Duo.quemada) ? 3 : 1));
    cosas.removeWhere((x) => x ~/ 16 == i);
    ev?.add((Suceso.arde, i, i, 0));
  }

  void _explota(int i, List<Evento>? ev, {bool vacia = false}) {
    final deBarril = tab[i] == barril;
    if (!vacia || tab[i] == barril) tab[i] = 0;
    ev?.add((Suceso.explota, i, i, barril));
    for (final (df, dk) in _todas) {
      final x = _paso(i, df, dk);
      if (x == null) continue;
      final c = tab[x];
      if (c == 0 || esPieza(c) && tiene(bandoDe(c), Cartucho.piromano)) continue;
      _daFuerte(x, df, dk, ev);
    }
    if (!deBarril) return;
    _prende(i, ev);
    if (!tiene(turno, Cartucho.reguero)) return;
    for (final (df, dk) in _recto) {
      if (_paso(i, df, dk) case final x? when tab[x] == 0 && !_hueco[x]) _prende(x, ev);
    }
  }

  /// Quien está forzudo, al pararse, empuja a los rivales de alrededor. A un agujero, caen; a un barril, explota.
  void _pisa(int i, List<Evento>? ev) {
    final b = bandoDe(tab[i]);
    for (final (df, dk) in _todas) {
      final x = _paso(i, df, dk);
      if (x == null || !_enemiga(x, b)) continue;
      final y = _paso(x, df, dk), c = tab[x];
      if (y == null || y == i) continue;
      if (tab[i] == 0) return;
      if (tab[y] == barril) {
        _explota(y, ev);
      } else if (tab[y] == 0) {
        tab[x] = 0;
        tab[y] = c;
        ev?.add((Suceso.empuja, x, y, c));
        _aterriza(y, ev);
      }
    }
  }

  void _crece(int i, List<Evento>? ev) {
    // Quien ya es forzudo se pone un chaleco.
    tab[i] |= esForzudo(tab[i]) ? _bitChaleco : _bitForzudo;
    ev?.add((Suceso.crece, i, i, tab[i]));
  }

  void _arma(int i, List<Evento>? ev, [Arma? cual]) {
    if (ley == Ley.cuchillo) return _crece(i, ev);
    if (ciega && cual == null) {
      suerte[bandoDe(tab[i])] += armaDe(tab[i]) == null ? 1.4 : .3;
      return;
    }
    tab[i] = conArma(tab[i], cual ?? Arma.values[_alAzar([for (final x in Arma.values) x.peso])]);
    ev?.add((Suceso.armado, i, i, tab[i]));
  }

  /// Quien esté sobre una cosa se la queda. Devuelve si da otro turno a `yo`.
  bool _recoge(int yo, List<Evento>? ev) {
    var otra = false;
    for (final x in [...cosas]) {
      final i = x ~/ 16;
      if (!esPieza(tab[i]) || !cosas.remove(x)) continue;
      switch (Cosa.values[x % 16]) {
        case Cosa.manzana:
          _crece(i, ev);
        case Cosa.caja:
          _arma(i, ev);
        case Cosa.ficha:
          if (_maquina(i, ev) && bandoDe(tab[i]) == yo) otra = true;
        case final x:
          _arma(i, ev, x.arma);
      }
    }
    return otra;
  }

  /// La tragaperras. Devuelve si da otro turno.
  bool _maquina(int i, List<Evento>? ev) {
    final b = bandoDe(tab[i]);
    if (ciega) {
      suerte[b] += 2 - fichaDe(tab[i]).valor * .1;
      return false;
    }
    // Con quien va perdiendo es más amable: la calavera depende de quién tenga más piezas.
    final dif = cuantas(b) - cuantas(1 - b);
    final que = Suerte.values[_alAzar([for (final x in Suerte.values) x == Suerte.calavera ? (dif > 1 ? 2 * x.peso : (dif < -1 ? 3 : x.peso)) : (ley == Ley.cuchillo && (x == Suerte.arma || x == Suerte.carga) || x == Suerte.carga && !hay(Parte.poderes) ? 0 : x.peso)])];
    final gordo = ley == Ley.trucada || _dado(100) < porGordo;
    // Lo que se ve en las ruedas: tres iguales, o dos y otra cosa.
    ev?.add((Suceso.maquina, i, i, que.index | (gordo ? 8 : 0) | (que.index + 1 + _dado(5)) % 6 << 4 | _dado(3) << 7 | b << 9));
    List<int> mias(bool Function(int) f) => [for (var x = 0; x < tab.length; x++) if (_mia(x, b) && f(tab[x])) x];
    switch (que) {
      case Suerte.manzana:
        for (final x in {i, if (gordo) ...mias((c) => tipoDe(c) == 1)}) {
          _crece(x, ev);
        }
      case Suerte.arma:
        final l = mias((c) => armaDe(c) == null)..remove(i);
        _arma(i, ev);
        for (var n = 0; gordo && n < 2 && l.isNotEmpty; n++) {
          _arma(l.removeAt(_dado(l.length)), ev);
        }
      case Suerte.carga:
        cargas[b] = cargaLlena;
        return gordo;
      case Suerte.recluta:
        final l = [for (var x = 0; x < tab.length; x++) if (tab[x] == 0 && !_hueco[x] && (b == 0 ? x ~/ ancho >= alto - 2 : x ~/ ancho < 2)) x], c = gordo ? codigo(b, Ficha.dama) : codigo(b, Ficha.peon, chaleco: true);
        if (l.isEmpty) {
          reservas[b] = [...reservas[b], c];
        } else {
          final x = l[_dado(l.length)];
          tab[x] = c;
          ev?.add((Suceso.llega, x, x, c));
        }
      case Suerte.tormenta:
        for (var n = gordo ? 3 : 1; n > 0; n--) {
          final l = [for (var x = 0; x < tab.length; x++) if (_enemiga(x, b) && !(grande && tipoDe(tab[x]) == 6)) x];
          if (l.isEmpty) break;
          final x = l[_dado(l.length)];
          ev?.add((Suceso.rayo, x % ancho, x, tab[x]));
          _da(x, ev);
        }
      case Suerte.calavera:
        if (gordo) {
          final l = [for (var x = 0; x < tab.length; x++) if (esPieza(tab[x]) && !(grande && tipoDe(tab[x]) == 6)) x], c = [for (final x in l) tab[x]], quedan = [...l];
          for (final (n, x) in l.indexed) {
            final y = quedan.removeAt(_dado(quedan.length));
            tab[y] = c[n];
            ev?.add((Suceso.peonza, x, y, c[n]));
          }
          for (final x in l) {
            _asciende(x, ev);
          }
        } else if (!(grande && tipoDe(tab[i]) == 6)) {
          tab[i] = tab[i] & ~7 | 1;
          ev?.add((Suceso.encoge, i, i, tab[i]));
          _asciende(i, ev);
        }
    }
    return false;
  }

  /// De cada cien tiradas, las que dan tres iguales.
  static const porGordo = 15;

  /// Marca en el centro dónde caerá lo siguiente, a mano de los dos. Nada aparece sin avisar.
  void _anuncia(List<Evento>? ev) {
    if (ciega || cosas.length >= maxCosas) return;
    final l = [for (var x = 2 * ancho; x < (alto - 2) * ancho; x++) if (tab[x] == 0 && !_hueco[x] && !arde(x) && cosa(x) == null) x];
    if (l.isEmpty) return;
    final x = l[_dado(l.length)], armas = hay(Parte.armas);
    // Se ve qué es: las cajas con un arma a suertes ya no caen solas.
    viene = cosaEn(x, ley == Ley.cuchillo ? Cosa.manzana : Cosa.values[_alAzar([26, 0, hay(Parte.maquina) ? 24 : 0, for (final a in Arma.values) armas ? a.peso ~/ 2 : 0])]);
    ev?.add((Suceso.anuncia, x, x, viene % 16));
  }

  /// Cae lo anunciado. Si hay alguien en la marca, es suyo.
  bool _aparece(int yo, List<Evento>? ev) {
    final x = max(0, viene) ~/ 16, c = tab[x];
    paraCosa = cadaCosa;
    if (viene < 0 || _hueco[x] || c != 0 && !esPieza(c) || arde(x) || cosa(x) != null) {
      viene = -1;
      return false;
    }
    cosas.add(viene);
    ev?.add((Suceso.aparece, x, x, viene % 16));
    viene = -1;
    return c != 0 && _recoge(yo, ev);
  }

  void _asciende(int i, List<Evento>? ev) {
    final c = tab[i];
    if (tipoDe(c) != 1) return;
    final b = bandoDe(c), margen = tiene(b, Cartucho.ascenso) ? 1 : 0, f = i ~/ ancho;
    if (b == 0 ? f > margen : f < alto - 1 - margen) return;
    tab[i] = c & ~7 | Ficha.dama.index + 1;
    ev?.add((Suceso.asciende, i, i, tab[i]));
  }

  /// Las armas de bala: quien aguanta el tiro sale despedido.
  static const _empujan = {Arma.pistola, Arma.escopeta, Arma.rifle, Arma.metralleta};

  /// Lo que pasaría de más con esa jugada, sin destapar la suerte. Nada si solo se anda o se come a quien se toca.
  Traca? cadena(Jugada m) {
    final ev = <Evento>[], b = turno;
    (copia()
          ..ciega = true
          ..yaMismo = esPoder(m))
        .juega(m, ev);
    // Lo del suelo, el tren y lo que ya estaba marcado pasa se haga lo que se haga: aquí no cuenta.
    final l = ev.takeWhile((e) => e.$1 != Suceso.cae && e.$1 != Suceso.tren && e.$1 != Suceso.bombardea && (e.$1 != Suceso.poder || esPoder(m))).toList();
    final x = esGuerra(m) ? Ataque.values[m.$1 - guerra] : null;
    if (x == Ataque.muro || x == Ataque.mina) return null;
    if (x == null && !l.any((e) => const {Suceso.mina, Suceso.explota, Suceso.rueda, Suceso.choca, Suceso.quema, Suceso.empuja, Suceso.rebota}.contains(e.$1))) return null;
    final muertes = [for (final e in l) if (e.$1 == Suceso.muere) e];
    return (
      caen: {for (final e in muertes) e.$2},
      van: [for (final e in l) if (e.$1 == Suceso.empuja || e.$1 == Suceso.rueda || e.$1 == Suceso.choca || e.$1 == Suceso.rebota) (e.$2, e.$3)],
      onda: {
        if (x != null) ...zonaDe(x, m.$2, b),
        for (final e in l)
          if (e.$1 == Suceso.explota) ...[e.$2, for (final (df, dk) in e.$4 == barril ? _todas : _recto) ?_paso(e.$2, df, dk)],
      },
      explota: x != null || l.any((e) => e.$1 == Suceso.mina || e.$1 == Suceso.explota || e.$1 == Suceso.rueda || e.$1 == Suceso.quema),
      suyas: muertes.where((e) => bandoDe(e.$4) != b).length,
      mias: muertes.where((e) => bandoDe(e.$4) == b).length,
    );
  }

  /// El tablero después de la jugada. No cambia este.
  Arena juega(Jugada m, [List<Evento>? ev]) {
    final (a, z) = m;
    final n = copia(), yo = turno, antes = bajas[0] + bajas[1];
    var otra = false, tiro = 0;
    if (esEscoge(m)) {
      n.salida[yo] = [];
      n.mano[yo].add(a - escoge);
      return n;
    }
    n.hechas++;
    if (esGuerra(m)) {
      final x = Ataque.values[a - guerra];
      n._ataca(x, z, ev);
      otra = x == Ataque.muro;
    } else if (esMuro(m)) {
      n.muros[yo]--;
      n.tab[z] = barrera;
      ev?.add((Suceso.barrera, z, z, barrera));
    } else if (esTirada(m)) {
      n.materiales[yo] = materiales[yo].sublist(precioMaquina);
      // Forjar es seguro y gasta el turno; tirar es suerte y no lo gasta.
      n._maquina(z, ev);
      otra = true;
    } else if (esForja(m)) {
      n._forja(Receta.values[a - forja], z, ev);
      otra = Receta.values[a - forja].pide[2] > 1;
    } else if (a >= poder && _avisan && fichaDe(tab[a - poder]) != Ficha.rey) {
      // El del rey solo trae a alguien: no hace falta avisar.
      n.apunta = (a - poder) * 64 + z;
      n.cargas[yo] = 0;
      otra = almaDe(tab[a - poder]) == Ficha.caballo;
      ev?.add((Suceso.apunta, a - poder, z, tab[a - poder]));
    } else if (a >= poder) {
      otra = n._suelta(a - poder, z, ev);
    } else if (a < 0) {
      final p = reservas[yo][-1 - a];
      n.reservas[yo] = [...reservas[yo]]..removeAt(-1 - a);
      n.tab[z] = p;
      ev?.add((Suceso.llega, z, z, p));
      n._asciende(z, ev);
    } else if (m != pasar) {
      final c = tab[a], q = tab[z], f = fichaDe(c);
      if (lanzaCesta(a, z)) {
        n.tab[a] = conArma(c, null);
        n.tab[z] = q | _bitAtrapada;
        ev?.add((Suceso.enjaula, a, z, n.tab[z]));
        otra = true;
      } else if (q == 0) {
        n.tab[a] = 0;
        n.tab[z] = c;
        ev?.add((Suceso.mueve, a, z, c));
        if (esForzudo(c)) n._pisa(z, ev);
        n._aterriza(z, ev);
      } else {
        final arma = armaDe(c) == Arma.cesta ? null : armaDe(c), rumbo = arma == null && q != barril && !esLeyenda(c) && !tiene(yo, Cartucho.perforante) && !tiene(yo, Cartucho.mula) ? null : _rumbo(a, z);
        ev?.add((Suceso.dispara, a, z, armaDe(c) == Arma.cesta ? conArma(c, null) : c));
        // Un arma se gasta al usarla. El bumerán espera a ver si mata.
        if (arma != null && arma != Arma.bumeran) n.tab[a] = conArma(c, null);
        var baja = false;
        if (arma == null && duo(yo, Duo.ariete) && (f == Ficha.torre || f == Ficha.dama) && esPieza(q)) n.tab[z] &= ~_bitChaleco;
        if (q == barril && arma == null && rumbo != null && _paso(a, rumbo.$1, rumbo.$2) == z) {
          n._patea(z, rumbo.$1, rumbo.$2, ev);
        } else if (rumbo != null && (_empujan.contains(arma) || arma == null && tiene(yo, Cartucho.mula))) {
          baja = n._daFuerte(z, rumbo.$1, rumbo.$2, ev);
          if (arma != null && tiene(yo, Cartucho.rebote)) n._rebota(z, rumbo, ev, duo(yo, Duo.goma) ? 2 : 1);
        } else {
          baja = n._da(z, ev);
        }
        void tambien(int? x) {
          if (x != null && _rival(n.tab[x], yo)) n._da(x, ev);
        }

        switch (arma) {
          case Arma.escopeta when rumbo != null:
            tambien(_paso(z, rumbo.$2, -rumbo.$1));
            tambien(_paso(z, -rumbo.$2, rumbo.$1));
          case Arma.lanzallamas when rumbo != null:
            for (final x in _linea(a, rumbo.$1, rumbo.$2).take(3)) {
              if (x != z) tambien(x);
            }
          case Arma.bazuca when q != barril:
            n._explota(z, ev, vacia: true);
          case Arma.metralleta:
            otra = true;
          case _:
        }
        if (arma == Arma.bumeran && !baja && n.tab[a] != 0) n.tab[a] = conArma(n.tab[a], null);
        if (baja) {
          tiro = 1;
          // Quien dispara se queda con el alma de su última víctima. Si ya llevaba una, además se pone forzudo.
          if (n.tab[a] != 0 && hay(Parte.almas)) {
            n.tab[a] = conAlma(n.tab[a], fichaDe(q));
            ev?.add((Suceso.alma, a, z, n.tab[a]));
            if (almaDe(c) != null && !esForzudo(n.tab[a])) {
              n._crece(a, ev);
            } else if (almaDe(c) != null && !esLeyenda(n.tab[a])) {
              n.tab[a] = comoLeyenda(n.tab[a]);
              ev?.add((Suceso.crece, a, a, n.tab[a]));
            }
          }
          // El cuchillo de una leyenda alcanza también a quien haya detrás.
          if (rumbo != null && arma == null && esLeyenda(c)) tambien(_paso(z, rumbo.$1, rumbo.$2));
          // Un salto de caballo no tiene casilla de detrás.
          if (rumbo != null && !(arma == null && esLeyenda(c)) && tiene(yo, Cartucho.perforante) && (f == Ficha.torre || f == Ficha.dama)) tambien(_paso(z, rumbo.$1, rumbo.$2));
          if (tiene(yo, Cartucho.perdigones) && f == Ficha.caballo) {
            // Los más flojos de los de al lado. Se eligen antes de disparar, por si uno se lleva a otro por delante.
            final l = [for (final (df, dk) in _todas) if (_paso(z, df, dk) case final j? when n._enemiga(j, yo)) j];
            for (var k = duo(yo, Duo.gemelas) ? 2 : 1; k > 0 && l.isNotEmpty; k--) {
              final j = l.reduce((x, y) => fichaDe(n.tab[y]).valor < fichaDe(n.tab[x]).valor ? y : x);
              l.remove(j);
              n._da(j, ev);
              l.removeWhere((x) => !n._enemiga(x, yo));
            }
          }
          final quieta = arma != null || f == Ficha.alfil && tiene(yo, Cartucho.mira) || f == Ficha.torre && tiene(yo, Cartucho.canon);
          var en = a;
          if (!quieta && n.tab[a] != 0 && n.tab[z] == 0) {
            n.tab[z] = n.tab[a];
            n.tab[a] = 0;
            en = z;
            ev?.add((Suceso.mueve, a, z, n.tab[z]));
            if (esForzudo(n.tab[z])) n._pisa(z, ev);
          }
          if (tiene(1 - yo, Cartucho.granada) && !_gastado(1 - yo, _granada) && n.tab[en] != 0) {
            n._gasta(1 - yo, _granada);
            ev?.add((Suceso.explota, en, en, 0));
            n._da(en, ev);
          }
          if (n.tab[en] != 0) {
            n._asciende(en, ev);
            if (arma == null && tiene(yo, Cartucho.recarga) && hay(Parte.armas) && ley != Ley.cuchillo && armaDe(n.tab[en]) == null) n._arma(en, ev, Arma.pistola);
          }
          if (f == Ficha.rey && tiene(yo, Cartucho.corona) && n._mia(en, yo)) {
            otra = true;
            if (duo(yo, Duo.maton)) n.tab[en] |= _bitChaleco;
          }
          if (tiene(yo, Cartucho.doble) && !_gastado(yo, _doble)) {
            n._gasta(yo, _doble);
            otra = true;
          }
        }
      }
    }
    if (n.cosas.isNotEmpty && n._recoge(yo, ev)) otra = true;
    if (n.minas.isNotEmpty) n._revisaMinas(ev);
    final antesDeCaer = n.bajas[1 - yo];
    if (n.bombas.isNotEmpty && !otra) n._bombardea(1 - yo, ev);
    final antesDelPoder = n.bajas[1 - yo];
    if (_avisan && apunta >= 0 && !otra && !_mia(quienApunta, yo)) {
      if (n.apunta == apunta) n.apunta = -1;
      n._cumple(apunta, 1 - yo, ev);
    }
    final marcadas = n.bajas[1 - yo] - antesDeCaer, porPoder = n.bajas[1 - yo] - antesDelPoder;
    // Cada tres bajas, quien ha rematado se gana una pistola.
    if (ley != Ley.cuchillo && hay(Parte.armas) && n.bajas[yo] ~/ cadaPistola > bajas[yo] ~/ cadaPistola) {
      final de = esPoder(m) ? a - poder : (a < poder ? a : -1), quien = [z, de, for (var i = 0; i < tab.length; i++) i].where((i) => i >= 0 && i < tab.length && n._mia(i, yo) && armaDe(n.tab[i]) == null).firstOrNull;
      if (quien != null) n._arma(quien, ev, Arma.pistola);
    }
    // Lo que se consigue con la jugada, antes de que caiga el suelo: hueso por el tiro y pólvora por lo demás.
    var llena = false;
    final hechas0 = n.bajas[yo] - bajas[yo];
    if (tiro > 0) n._guardaMaterial(yo, Resto.hueso);
    if (hechas0 > tiro) n._guardaMaterial(yo, Resto.polvora);
    if (hechas0 > 0) {
      n.usados &= ~(1 << (_frio * 2 + yo));
      final v = ++n.rachas[yo];
      if (v == 3) llena = true;
      if (v % 3 == 0 && duo(yo, Duo.pulso)) n.usados &= ~(1 << (_doble * 2 + yo));
      if (v == 2 || v > 3) n._guardaMaterial(yo, Resto.polvora);
      if (v > 1) ev?.add((Suceso.racha, z, z, v));
    } else if (n.rachas[yo] > 0 && !esForja(m) && !esTirada(m) && !esMuro(m) && !esGuerra(m) && !(esPoder(m) && _avisan)) {
      if (tiene(yo, Cartucho.frio) && !_gastado(yo, _frio)) {
        n._gasta(yo, _frio);
      } else {
        n.rachas[yo] = 0;
      }
    }
    final soloPeones = [for (final b in [0, 1]) n._figuras(b) >= _figuras(b)];
    for (final b in [0, 1]) {
      final mias = n.bajas[b] - bajas[b], suyas = n.bajas[1 - b] - bajas[1 - b];
      // Lo que mata un poder no recarga a quien lo ha soltado.
      n.cargas[b] = min(cargaLlena, n.cargas[b] + (b != yo ? mias - porPoder : esPoder(m) ? 0 : mias) + 2 * suyas);
      // Las monedas, igual: lo que mata una carta no paga otra.
      if (hayArsenal) n.monedas[b] = min(Arsenal.maxMonedas, n.monedas[b] + (b == yo ? (esGuerra(m) ? 0 : mias) : mias - marcadas) + 2 * suyas);
      if (suyas > 0 && !soloPeones[b]) n._guardaMaterial(b, Resto.hierro);
    }
    if (llena) n.cargas[yo] = cargaLlena;
    if (n.fuegos.isNotEmpty) {
      for (var i = 0; i < n.fuegos.length; i++) {
        n.fuegos[i]--;
      }
      n.fuegos.removeWhere((x) => x % 16 == 0);
    }
    if (n.nubes.isNotEmpty) n.nubes = [for (final x in n.nubes) if (x % 16 > 1) x - 1];
    if (n.hechas == doce) ev?.add((Suceso.medianoche, 0, 0, 0));
    // Una baja vuelve a encender la mecha desde el principio; sin bajas, se consume. Pasada la medianoche, se consume siempre.
    if (n.bajas[0] + n.bajas[1] > antes && n.hechas < doce) {
      n.mecha = max(n.mecha, caidas < trozo ? mechaLarga : mechaCorta);
    } else if (n.hayMecha && --n.mecha <= 0) {
      for (final i in agrietadas) {
        final c = n.tab[i];
        n.tab[i] = 0;
        // Quizá ya se han mirado los agujeros en esta jugada: los nuevos se apuntan a mano.
        n._hueco[i] = true;
        if (esPieza(c)) n.bajas[1 - bandoDe(c)]++;
        ev?.add((Suceso.cae, i, i, c));
      }
      n.caidas = min(orden.length, caidas + trozo);
      n.cosas.removeWhere((x) => agrietadas.contains(x ~/ 16));
      n.fuegos.removeWhere((x) => agrietadas.contains(x ~/ 16));
      n.mecha = mechaCorta;
    }
    if (via >= 0 && --n.faltan <= 0) {
      ev?.add((Suceso.tren, via * ancho, via * ancho, 0));
      for (var i = via * ancho; i < (via + 1) * ancho; i++) {
        final c = n.tab[i];
        n.tab[i] = 0;
        if (esPieza(c)) n.bajas[1 - bandoDe(c)]++;
      }
      n.faltan = cadaTren;
      n.via = (via + 5) % alto;
    }
    if (paraCosa > 0) {
      if (--n.paraCosa == 0) {
        if (n._aparece(yo, ev)) otra = true;
      } else if (n.paraCosa == 2) {
        n._anuncia(ev);
      }
    }
    // En el tablero grande cuenta el rey; en los demás, quien quede en pie.
    final v0 = grande ? n.reyDe(0) + 1 : n.cuantas(0), v1 = grande ? n.reyDe(1) + 1 : n.cuantas(1);
    if (v0 == 0 || v1 == 0) {
      n.ganador = v0 > 0 ? 0 : (v1 > 0 ? 1 : (n.bajas[0] != n.bajas[1] ? (n.bajas[0] > n.bajas[1] ? 0 : 1) : 1 - yo));
    } else if (_vendido(n) case final b?) {
      n.ganador = 1 - b;
      final i = n.tab.indexWhere((c) => esPieza(c) && bandoDe(c) == b);
      ev?.add((Suceso.gracia, i, i, n.tab[i]));
      n.tab[i] = 0;
      n.bajas[1 - b]++;
    } else if (otra) {
      ev?.add((Suceso.otraVez, 0, 0, yo));
    } else {
      n.turno = 1 - yo;
      // Ha pasado su turno: quien estaba debajo de una cesta sale.
      for (var i = 0; i < n.tab.length; i++) {
        if (n._mia(i, yo)) n.tab[i] &= ~_bitAtrapada;
      }
      if (n.nubes.isNotEmpty) n._marea();
    }
    if (meta != null && n.ganador == null) n._mide(yo, n.turno != yo, ev);
    return n;
  }

  /// Quien se queda con una sola pieza contra tres o más. Con «Último cartucho» o en leyenda, aún pelea.
  static int? _vendido(Arena n) {
    if (!n.hay(Parte.gracia)) return null;
    for (final b in [0, 1]) {
      if (n.cuantas(b) != 1 || n.cuantas(1 - b) < 3 || n.reservas[b].isNotEmpty || n.tiene(b, Cartucho.ultimo)) continue;
      if (!n.tab.any((c) => esPieza(c) && bandoDe(c) == b && esLeyenda(c))) return b;
    }
    return null;
  }

  /// Piezas de `b` que el otro podría matar si le tocara ahora.
  Set<int> amenazadas(int b) {
    final x = copia()..turno = 1 - b;
    return {for (final (a, z) in x._todasLas(false)) if (a >= 0 && a < 99 && esPieza(tab[z]) && !x.lanzaCesta(a, z)) z};
  }

  /// Piezas de `b` que podrían caer de rebote en la próxima jugada del otro: un barril, una bala que rebota, un empujón.
  /// Si ha anunciado un poder, también las que alcanza.
  Set<int> deRebote(int b) {
    final r = <int>{}, x = copia()
      ..turno = 1 - b
      ..ciega = true;
    void apuntaA(List<Evento> ev) {
      for (final (q, i, _, c) in ev) {
        if (q == Suceso.muere && bandoDe(c) == b) r.add(tab[i] == c ? i : ev.where((e) => e.$1 == Suceso.empuja && e.$3 == i).firstOrNull?.$2 ?? i);
      }
    }

    if (_avisan && amago && turno == b) {
      final ev = <Evento>[];
      (copia()..ciega = true)._cumple(apunta, 1 - b, ev);
      apuntaA(ev);
    }
    for (final m in x._todasLas(!hay(Parte.aviso) && apunta >= 0 && lista(1 - b))) {
      if (esPoder(m) ? !_anunciado(m) : (m.$1 < 0 || m.$1 >= tab.length || x._tranquila(m))) continue;
      final ev = <Evento>[];
      x.juega(m, ev);
      for (final (q, i, _, c) in ev) {
        if (q == Suceso.cae || q == Suceso.tren || q == Suceso.bombardea) break;
        if (q == Suceso.muere && (i != m.$2 || esPoder(m)) && bandoDe(c) == b) {
          // Quien sale despedido y cae en otra casilla se avisa en la suya.
          r.add(tab[i] == c ? i : ev.where((e) => e.$1 == Suceso.empuja && e.$3 == i).firstOrNull?.$2 ?? i);
        }
      }
    }
    return r.where((i) => _mia(i, b)).toSet();
  }

  /// Si en la próxima jugada el otro puede acabar con tu último rey, también con un poder, la forja o un empujón.
  /// Se prueban sus jugadas con las reglas de verdad, así que el chaleco, un rey de repuesto o un barril cuentan solos.
  bool jaque(int b) {
    if (reyDe(b) < 0) return false;
    if (_avisan && amago && turno == b && (copia()
          ..ciega = true
          .._cumple(apunta, 1 - b, null)).reyDe(b) < 0) return true;
    final x = copia()
      ..turno = 1 - b
      ..ciega = true;
    return x.jugadas.any((m) {
      if (m == pasar || esTirada(m) || esMuro(m) || m.$1 >= guerra || x._tranquila(m)) return false;
      // El móvil solo puede soltar el poder que ha anunciado.
      if (esPoder(m) && b == 0 && apunta != -1 && !_anunciado(m)) return false;
      final n = x.juega(m);
      return n.ganador == 1 - b && n.reyDe(b) < 0;
    });
  }

  /// Un paso normal a una casilla vacía: no puede tocar a nadie, y no hace falta probarlo.
  bool _tranquila(Jugada m) => !hayMecha && via < 0 && m.$1 >= 0 && m.$1 < tab.length && !esForzudo(tab[m.$1]) && armaDe(tab[m.$1]) == null && tab[m.$2] == 0 && cosa(m.$2) == null && !arde(m.$2);

  /// De las amenazadas, las que caerían gratis: nadie las cubre, o valen más que quien ataca.
  Set<int> colgadas(int b) {
    final r = <int>{}, x = copia()..turno = 1 - b, ataques = [for (final (a, z) in x._todasLas(false)) if (a >= 0 && a < 99 && esPieza(tab[z]) && !x.lanzaCesta(a, z)) (a, z)];
    for (final z in {for (final (_, z) in ataques) z}) {
      final y = copia()
        ..turno = b
        ..tab[z] = codigo(1 - b, Ficha.peon);
      final cubierta = y._todasLas(false).any((m) => m.$1 >= 0 && m.$1 < 99 && m.$2 == z);
      if (!cubierta || ataques.any((m) => m.$2 == z && fichaDe(tab[m.$1]).valor < fichaDe(tab[z]).valor)) r.add(z);
    }
    return r;
  }
}

// ---------------------------------------------------------------- Pensar

/// Cuánto piensa la app: jugadas por delante, tableros que mira y margen de error.
class Cabeza {
  const Cabeza(this.nombre, this.hondo, this.nodos, this.descuido, [this.despiste = 0, this.torpeza, this.estilo, this.rencor]);
  final String nombre;
  final int hondo, nodos;

  /// Se conforma con una jugada hasta este valor peor que la mejor. Nunca juega a perder.
  final double descuido;

  /// De cada cien turnos, los que juega sin mirar, como cualquiera que empieza.
  final double despiste;

  /// Lo más que cuesta uno de esos despistes, en puntos de pieza. Sin decirlo, vale cualquier jugada, por absurda que sea.
  final double? torpeza;

  /// El plan que sigue, si tiene uno.
  final Estilo? estilo;

  /// La pieza a la que le tiene ganas: comérsela le vale más.
  final Ficha? rencor;

  /// Lo mismo en el tablero grande, donde cada jugada tiene el doble de salidas y mirar cuesta más.
  static Cabeza grande(double tino, [Estilo? estilo, Ficha? rencor]) {
    final c = para(tino);
    // Se despista menos que en los tableros pequeños, y nunca a lo loco.
    return Cabeza('', min(c.hondo, 4), c.nodos * 3 ~/ 2, c.descuido, c.despiste * .85, 6, estilo, rencor);
  }

  /// La app que toca para alguien de este nivel, de 0 a 12. Sube si ganas con holgura y baja si pierdes.
  static Cabeza para(double tino) {
    const l = [(1, 150, 3.2, .75), (1, 300, 2.0, .38), (2, 900, 1.3, .2), (2, 2000, .8, .08), (3, 5000, .4, .02), (4, 12000, .1, 0.0), (5, 20000, 0.0, 0.0)];
    final x = tino.clamp(0, 12) / 2, i = min(l.length - 2, x.floor()), k = x - i;
    final (h, n, d, q) = l[i];
    final (h1, n1, d1, q1) = l[i + 1];
    return Cabeza('', k < .5 ? h : h1, (n + (n1 - n) * k).round(), d + (d1 - d) * k, q + (q1 - q) * k);
  }
}

const cabezas = [Cabeza('Tranquila', 1, 200, 2.6, .58), Cabeza('Despierta', 2, 700, 1.5, .22), Cabeza('Dura', 3, 6000, .3), Cabeza('Leyenda', 5, 20000, 0)];

/// Lo que suma el plan de `b`: poco, lo justo para decidir entre jugadas parecidas.
double _plan(Arena a, Estilo e, int b) {
  final rey = a.reyDe(e == Estilo.cazador ? 1 - b : b);
  if (rey < 0) return 0;
  var s = 0.0;
  for (var i = 0; i < a.tab.length; i++) {
    final c = a.tab[i];
    if (!esPieza(c) || tipoDe(c) == 6) continue;
    final f = i ~/ a.ancho, k = i % a.ancho, lejos = max((f - rey ~/ a.ancho).abs(), (k - rey % a.ancho).abs());
    switch (e) {
      case Estilo.cazador when bandoDe(c) == b && tipoDe(c) != 1:
        s += .09 * (7 - lejos);
      case Estilo.muralla:
        s += bandoDe(c) == b ? (lejos <= 2 ? .16 : 0) : (lejos <= 3 ? -.22 : 0);
      case Estilo.invasor when bandoDe(c) == b:
        s += .08 * (4 - max((2 * f - a.alto + 1).abs(), (2 * k - a.ancho + 1).abs()) / 2);
      case _:
    }
  }
  return s;
}

double _nota(Arena a, [Estilo? e, int de = 1, Ficha? rencor]) {
  if (a.ganador case final g?) return g == a.turno ? 1000 : -1000;
  var s = 0.0;
  final yo = a.turno, centro = (a.ancho - 1) / 2;
  for (var i = 0; i < a.tab.length; i++) {
    final c = a.tab[i];
    if (!esPieza(c)) continue;
    final f = fichaDe(c), b = bandoDe(c), fila = b == 0 ? a.alto - 1 - i ~/ a.ancho : i ~/ a.ancho;
    var v = f.valor + (conChaleco(c) ? 2.2 : 0) + .8;
    if (f == rencor && b != de) v += .4 + f.valor * .12;
    if (f == Ficha.peon) v += fila * fila * .07;
    // Con el rey en juego, el rey se esconde y los demás salen.
    if (a.grande && f == Ficha.rey) {
      v -= fila * .25 - (i % a.ancho - centro).abs() * .05;
    } else {
      v -= (i % a.ancho - centro).abs() * .06 - fila * .03;
    }
    if (almaDe(c) case final x? when x != f) v += .3 + x.valor * .25;
    if (esForzudo(c)) v += 1.8;
    if (esLeyenda(c)) v += 1.5;
    if (armaDe(c) != null) v += 1.4;
    if (atrapada(c)) v -= .8 + f.valor * .1;
    s += b == yo ? v : -v;
  }
  if (a.mecha <= 4) {
    for (final i in a.agrietadas) {
      final c = a.tab[i];
      if (esPieza(c)) s += (bandoDe(c) == yo ? -1 : 1) * fichaDe(c).valor * (5 - a.mecha) * .12;
    }
  }
  if (a.via >= 0 && a.faltan <= 3) {
    for (var i = a.via * a.ancho; i < (a.via + 1) * a.ancho; i++) {
      final c = a.tab[i];
      if (esPieza(c)) s += (bandoDe(c) == yo ? -1 : 1) * fichaDe(c).valor * (4 - a.faltan) * .22;
    }
  }
  for (final b in [0, 1]) {
    var v = a.cargas[b] * .4 + a.materiales[b].length * .45 + a.muros[b] * .5 + min(3, a.rachas[b]) * .25 + a.suerte[b];
    if (a.hayArsenal) {
      v += a.monedas[b] * .3 + a.mano[b].length * 1.2 + a.minas.where((x) => x % 2 == b).length * .4;
      for (final x in a.bombas) {
        if (x % 2 == b) v += a.zonaMarcada(x).fold(0, (t, i) => t + a._vale(i, b)) * .2;
      }
    }
    for (final p in a.reservas[b]) {
      v += fichaDe(p).valor * .75 + .4;
    }
    if (a.tiene(b, Cartucho.granada) && !a._gastado(b, Arena._granada)) v += 1.5;
    if (a.tiene(b, Cartucho.doble) && !a._gastado(b, Arena._doble)) v += 1;
    s += b == yo ? v : -v;
  }
  if (e != null) s += _plan(a, e, de) * (yo == de ? 1 : -1);
  if (a.meta case final x?) {
    // Lo cerca que está el encargo: tira de un bando y el otro lo estorba.
    int lejos(int i) => x.donde.fold(99, (m, j) => min(m, max((i % a.ancho - j % a.ancho).abs(), (i ~/ a.ancho - j ~/ a.ancho).abs())));
    final v = x.que == Mision.fuga
        ? -1.6 * lejos(a.reyDe(0))
        : a.lleva * 3 + (a._suya ? 3.0 : -.6 * [for (var i = 0; i < a.tab.length; i++) if (a._mia(i, 0)) lejos(i)].fold(99, min));
    s += yo == 0 ? v : -v;
  }
  return s;
}

class _Busca {
  _Busca(this.tope, [this.estilo, this.de = 1, this.rencor]);
  final Ficha? rencor;
  final int tope, de;
  final Estilo? estilo;
  int vistos = 0;

  double baja(Arena a, int hondo, double alfa, double beta) {
    vistos++;
    if (a.ganador != null) return _nota(a) * (1 + hondo * .01);
    final quieto = hondo <= 0;
    var mejor = -9999.0;
    if (quieto) {
      mejor = _nota(a, estilo, de, rencor);
      if (mejor >= beta || hondo < -3 || vistos > tope) return mejor;
      if (mejor > alfa) alfa = mejor;
    }
    final l = ordena(a, a._todasLas(!quieto, breve: true));
    for (final m in l) {
      if (quieto && !_tiro(a, m)) continue;
      final n = a.juega(m), v = n.turno == a.turno && n.ganador == null ? baja(n, hondo - 1, alfa, beta) : (n.ganador != null ? (n.ganador == a.turno ? 1000.0 + hondo : -1000.0 - hondo) : -baja(n, hondo - 1, -beta, -alfa));
      if (v > mejor) mejor = v;
      if (v > alfa) alfa = v;
      if (alfa >= beta || vistos > tope && !quieto) break;
    }
    return mejor;
  }

  /// Lo que promete un poder, a ojo, para no estudiar los que no valen la pena.
  static int _promesa(Arena a, Jugada m) {
    final i = m.$1 - poder, z = m.$2, b = bandoDe(a.tab[i]), f = fichaDe(a.tab[i]);
    int v(int? x) => x == null || !esPieza(a.tab[x]) ? 0 : (bandoDe(a.tab[x]) == b ? (f == Ficha.peon ? -1 : 0) : 1) * (fichaDe(a.tab[x]).valor + 1);
    if (f == Ficha.rey) return 2;
    if (f == Ficha.dama) return v(z);
    if (f == Ficha.peon || f == Ficha.caballo) return v(z) + [for (final (df, dk) in _recto) v(a._paso(z, df, dk))].fold(0, (x, y) => x + y);
    var t = 0;
    final (df, dk) = a._rumbo(i, z)!;
    for (final x in a._linea(i, df, dk)) {
      t += v(x);
    }
    return t;
  }

  /// Lo que promete un sitio para lo que se forja: cerca del centro, y un barril, entre rivales.
  static double _promesaForja(Arena a, Jugada m) {
    final z = m.$2, x = Receta.values[m.$1 - forja];
    if (x.crea != null) return x.crea!.valor - (z % a.ancho - (a.ancho - 1) / 2).abs() * .3;
    var v = 0.0;
    for (final (df, dk) in _todas) {
      if (a._paso(z, df, dk) case final i? when esPieza(a.tab[i])) v += bandoDe(a.tab[i]) == a.turno ? -1 : 1;
    }
    return v;
  }

  static bool _tiro(Arena a, Jugada m) => m.$1 >= 0 && m.$1 < 99 && a.tab[m.$2] != 0;

  /// Primero los tiros, del más valioso al menos.
  static List<Jugada> ordena(Arena a, List<Jugada> l) {
    if (a.lista(a.turno) || a.materiales[a.turno].length >= 3) {
      final p = [for (final m in l) if (esPoder(m)) (_promesa(a, m), m)]..sort((x, y) => y.$1 - x.$1), f = [for (final m in l) if (esForja(m)) (_promesaForja(a, m), m)]..sort((x, y) => y.$1.compareTo(x.$1));
      final vistas = <int, int>{};
      l = [
        for (final m in l) if (m.$1 < poder) m,
        for (final x in p.take(3)) x.$2,
        for (final m in l) if (esTirada(m) || esMuro(m) || esGuerra(m)) m,
        // De cada receta, sus dos mejores sitios.
        for (final x in f) if (vistas.update(x.$2.$1, (n) => n + 1, ifAbsent: () => 1) <= 2) x.$2,
      ];
    }
    int peso(Jugada m) => esGuerra(m) ? 25 : esMuro(m) ? 1 : esTirada(m) ? 5 : esForja(m) ? 30 : m.$1 >= poder ? 45 : !_tiro(a, m) ? -1 : (!esPieza(a.tab[m.$2]) ? 0 : fichaDe(a.tab[m.$2]).valor * 10 - fichaDe(a.tab[m.$1]).valor);
    final con = [for (final m in l) (peso(m), m)]..sort((x, y) => y.$1 - x.$1);
    return [for (final x in con) x.$2];
  }
}

/// Cómo va el tablero para quien tiene el turno, en puntos de pieza.
double ventaja(Arena a) => _nota(a);

/// Cartas, poderes, forja y máquina. Una barrera es de las de siempre.
bool _especial(Jugada m) => m.$1 >= poder && !esMuro(m);

/// Lo que tiene que mejorar lo especial a una jugada normal para que el móvil lo use, en puntos de pieza. A una carta se le pide el doble.
const _claro = .8;

/// La jugada que elige la app. Con `torpeza`, cuando se despista juega con sentido: anda en vez de comer, y ni ve que podía ganar.
Jugada piensa(Arena a, Cabeza c, Random z) {
  final pierde = c.despiste > 0 && z.nextDouble() < c.despiste, tope = c.torpeza;
  if (pierde && tope != null) {
    // Hace falta la nota exacta de todas, así que se mira de cerca y sin podar.
    final l = [for (final x in valora(a, Cabeza('', 1, c.nodos, 9999), z)) if (x.$1.abs() < 900 && x.$2.$1 < poder) x], anda = [for (final x in l) if (!_Busca._tiro(a, x.$2)) x], de = anda.isEmpty ? l : anda;
    final buenas = [for (final x in de) if (x.$1 >= de.first.$1 - tope) x.$2];
    if (buenas.isNotEmpty) return buenas[z.nextInt(buenas.length)];
  }
  var notas = valora(a, c, z);
  if (notas.first.$1 >= 900) return notas.first.$2;
  // Lo especial, cuando de verdad cambia algo. Si no, ajedrez.
  if (a.grande && _especial(notas.first.$2)) {
    final l = [for (final x in notas) if (!_especial(x.$2)) x];
    if (l.isNotEmpty && l.first.$1 > notas.first.$1 - (esGuerra(notas.first.$2) ? 2 * _claro : _claro)) notas = l;
  }
  if (pierde && tope == null) {
    final l = [for (final x in notas) if (x.$1 > -900 && x.$2.$1 < poder) x.$2];
    if (l.isNotEmpty) return l[z.nextInt(l.length)];
  }
  final buenas = [for (final x in notas) if (x.$1 >= notas.first.$1 - c.descuido) x.$2];
  // Entre las que le valen, la que caza o amenaza a la pieza que tiene entre ceja y ceja.
  if (c.rencor case final f?) {
    final ganas = [for (final m in buenas) acosa(a, m, f)], tope = ganas.reduce(max);
    if (tope > 0) {
      final van = [for (final (i, m) in buenas.indexed) if (ganas[i] == tope) m];
      return van[z.nextInt(van.length)];
    }
  }
  return buenas[z.nextInt(buenas.length)];
}

/// Lo que esa jugada le hace a las piezas rivales de esa clase: 2 si cae una, 1 si queda amenazada.
int acosa(Arena a, Jugada m, Ficha f) {
  bool es(int c) => esPieza(c) && bandoDe(c) != a.turno && fichaDe(c) == f;
  final n = (a.copia()..ciega = true).juega(m);
  if (n.tab.where(es).length < a.tab.where(es).length) return 2;
  return n.ganador == null && n.amenazadas(1 - a.turno).any((i) => es(n.tab[i])) ? 1 : 0;
}

/// Las jugadas con su nota, de mejor a peor.
List<(double, Jugada)> valora(Arena a, Cabeza c, Random z) {
  a = a.copia()..ciega = true;
  // Barreras, solo las que tapan algo: las demás son perder el turno.
  final tapan = a.muros[a.turno] > 0 ? a._murosUtiles().toSet() : const <int>{};
  final l = _Busca.ordena(a, [for (final m in a.jugadas) if (m.$1 < guerra && !((c.estilo != null || a.turno == 1 && a.apunta != -1 && !a.hay(Parte.aviso)) && esPoder(m) && !a._anunciado(m)) && (!esMuro(m) || tapan.contains(m.$2))) m, ...a._utiles(breve: false)]..shuffle(z));
  if (l.isEmpty) return [(0, pasar)];
  if (l.length == 1) return [(0, l.first)];
  final b = _Busca(c.nodos, c.estilo, a.turno, c.rencor);
  // Para poder comparar lo especial con lo normal, a las dos cosas se les pone nota.
  final holgura = max(c.descuido, l.any(_especial) ? 2 * _claro : 0.0);
  var notas = <(double, Jugada)>[for (final m in l) (0, m)];
  for (var h = 1; h <= c.hondo; h++) {
    final r = <(double, Jugada)>[];
    var alfa = -9999.0;
    for (final (_, m) in notas) {
      // Con margen de error hace falta la nota exacta de cada jugada, no solo la de la mejor.
      final n = a.juega(m), corte = alfa - holgura - .01;
      final v = n.ganador != null ? (n.ganador == a.turno ? 2000.0 : -2000.0) : (n.turno == a.turno ? b.baja(n, h - 1, corte, 9999) : -b.baja(n, h - 1, -9999, -corte));
      if (b.vistos > c.nodos && h > 1) break;
      r.add((v, m));
      if (v > alfa) alfa = v;
    }
    if (r.length < notas.length && h > 1) break;
    r.sort((x, y) => y.$1.compareTo(x.$1));
    notas = r;
    if (notas.first.$1 >= 900) break;
  }
  return notas;
}

/// Dónde se torció una partida perdida: qué jugada fue, cuál había, cuánto costó en puntos de pieza y cómo habría seguido la buena.
typedef Tropiezo = ({int n, Jugada hecha, Jugada mejor, double coste, List<Jugada> sigue});

/// Repasa las últimas jugadas de quien ha perdido, con el tablero de cada una y el del final.
/// Busca la más cara de cuando aún había partido, y prefiere las que de verdad se pagaron en los dos turnos siguientes.
/// Sin nada claro que reprochar, no devuelve nada.
Tropiezo? tropiezo(List<(Arena, Jugada)> mias, Arena fin) {
  (int, Jugada, double, double)? r;
  const c = Cabeza('', 3, 5000, 9999), rapida = Cabeza('', 2, 1500, 0);
  int fuerza(Arena a) => [for (final x in a.tab) if (esPieza(x)) (bandoDe(x) == 0 ? 1 : -1) * fichaDe(x).valor].fold(0, (x, y) => x + y);
  for (var n = max(0, mias.length - 12); n < mias.length; n++) {
    final (a, m) = mias[n];
    final notas = valora(a, c, Random(n));
    double tope(double x) => x.clamp(-12, 12);
    final mejor = tope(notas.first.$1), hecha = notas.where((x) => x.$2 == m).firstOrNull;
    // Con todo perdido ya, no hay jugada buena que enseñar.
    if (hecha == null || mejor < -7) continue;
    final coste = mejor - tope(hecha.$1), luego = n + 2 < mias.length ? mias[n + 2].$1 : fin, peso = coste * (fuerza(luego) < fuerza(a) ? 1 : .4);
    if (coste >= 2 && peso > (r?.$4 ?? 0) + .5) r = (n, notas.first.$2, coste, peso);
  }
  if (r == null) return null;
  final (n, mejor, coste, _) = r;
  final (antes, hecha) = mias[n];
  // La buena, con lo mejor que podían hacer los dos después.
  final sigue = <Jugada>[];
  for (var a = antes.juega(mejor); a.ganador == null && sigue.length < 2; a = a.juega(sigue.last)) {
    sigue.add(piensa(a, rapida, Random(1)));
  }
  return (n: n, hecha: hecha, mejor: mejor, coste: coste, sigue: sigue);
}

// ---------------------------------------------------------------- Montar un tablero

bool hayParte(int partes, Parte x) => partes & 1 << x.index != 0;

/// Coloca los dos ejércitos: peones delante, el resto detrás. El bando 1, arriba.
Arena monta(int ancho, int alto, List<List<Pistolero>> ejercitos, List<List<Pistolero>> reservas, List<int> cartas, int barriles, Random z, {int empieza = 0, bool tren = false, Destino? destino, bool paraLosDos = true, int? partes}) {
  final grande = hayParte(partes ?? Parte.todas, Parte.rey);
  bool hay(Parte x) => hayParte(partes ?? Parte.todas, x);
  if (destino?.terreno == Terreno.polvorin) barriles += 2;
  if (!hay(Parte.barriles)) barriles = 0;
  final tab = Uint32List(ancho * alto), res = <List<int>>[[], []];
  // Cada ronda amanece con otra formación, la misma para los dos: no hay aperturas que estudiar.
  final filas = [for (final _ in [0, 1]) [for (var k = 0; k < ancho; k++) k]..shuffle(z)];
  // En el tablero grande, cada cual en su sitio de siempre.
  if (grande) {
    for (final b in [0, 1]) {
      for (final (n, x) in ejercitos[b].indexed) {
        tab[(b == 0 ? alto - 1 - n ~/ ancho : n ~/ ancho) * ancho + n % ancho] = x.codigoDe(b) | (x.f == Ficha.rey ? _bitChaleco : 0);
      }
    }
  }
  for (final b in grande ? const <int>[] : const [0, 1]) {
    int en(int fila, int k) => (b == 0 ? alto - 1 - fila : fila) * ancho + k;
    // Del centro hacia fuera.
    final cols = [for (var k = 0; k < ancho; k++) k]..sort((x, y) => (2 * x - ancho + 1).abs().compareTo((2 * y - ancho + 1).abs()));
    final delante = [for (final k in destino == null ? cols : filas[0]) en(1, k)], detras = [for (final k in destino == null ? cols : filas[1]) en(0, k)];
    final e = [...ejercitos[b], if (destino?.refuerzo case final f? when paraLosDos || b == 0) Pistolero(0, f, '')]..sort((x, y) => y.f.valor - x.f.valor);
    for (final f in e) {
      final l = f.f == Ficha.peon ? (delante.isNotEmpty ? delante : detras) : (detras.isNotEmpty ? detras : delante);
      if (l.isEmpty) {
        res[b].add(f.codigoDe(b));
      } else {
        tab[l.removeAt(0)] = f.codigoDe(b);
      }
    }
    res[b].addAll([for (final f in reservas[b]) f.codigoDe(b), if (cartas[b] & Cartucho.reclutas.bit != 0) ...[codigo(b, Ficha.peon), codigo(b, Ficha.peon)]]);
    if (cartas[b] & Cartucho.chaleco.bit != 0) {
      final l = [for (var i = 0; i < tab.length; i++) if (tab[i] & 15 == codigo(b, Ficha.peon)) i];
      for (final i in l) {
        tab[i] |= _bitChaleco;
      }
    }
  }
  // Barriles repartidos en espejo, para que no favorezcan a nadie.
  final medio = [for (var i = 2 * ancho; i < (alto / 2).ceil() * ancho; i++) if (tab[i] == 0) i]..shuffle(z);
  for (final i in medio.take((barriles + 1) ~/ 2)) {
    tab[i] = barril;
    if (barriles > 1) tab[ancho * alto - 1 - i] = barril;
  }
  for (final b in [0, 1]) {
    if (cartas[b] & Cartucho.piromano.bit == 0) continue;
    final f = b == 0 ? 2 : alto - 3, l = [for (var k = 0; k < ancho; k++) if (tab[f * ancho + k] == 0) f * ancho + k]..shuffle(z);
    for (final i in l.take(1)) {
      tab[i] = barril;
    }
  }
  double lejos(int i) => max((i % ancho - (ancho - 1) / 2).abs() / ancho, (i ~/ ancho - (alto - 1) / 2).abs() / alto);
  final azar = [for (var i = 0; i < tab.length; i++) z.nextDouble() * .12];
  final orden = [for (var i = 0; i < tab.length; i++) i]..sort((x, y) => (lejos(y) + azar[y]).compareTo(lejos(x) + azar[x]));
  final materiales = [for (final c in cartas) c & Cartucho.coleccionista.bit == 0 ? <int>[] : [Resto.hueso.index, Resto.hierro.index]];
  Arena hecha({List<int>? suelo, int caidas = 0, List<int>? cargas, List<int>? cosas}) => Arena(ancho, alto, tab, suelo ?? orden,
      caidas: caidas, cargas: cargas, cosas: cosas, cartas: [...cartas], reservas: res, materiales: materiales, turno: empieza, via: tren ? 2 + z.nextInt(alto - 4) : -1, azar: z.nextInt(1 << 30), paraCosa: destino == null || !hay(Parte.cosas) ? -1 : 3, ley: destino?.ley, partes: partes, muros: hay(Parte.muros) ? [Arena.cuantosMuros, Arena.cuantosMuros] : null);
  if (destino == null) return hecha();
  // Dos casillas libres del centro, una enfrente de la otra.
  final n = tab.length, par = [for (var i = 2 * ancho; i < n ~/ 2; i++) if (tab[i] == 0 && tab[n - 1 - i] == 0) i]..shuffle(z), centro = par.isEmpty ? <int>[] : [par.first, n - 1 - par.first];
  final que = destino.ley == Ley.cuchillo || !hay(Parte.armas) ? Cosa.manzana : Cosa.values[z.nextInt(Cosa.values.length)];
  if (destino.terreno == Terreno.trinchera) {
    // En el tablero grande, cuatro en vez de dos.
    for (final i in [...centro, if (grande && par.length > 1) ...[par[1], n - 1 - par[1]]]) {
      tab[i] = barrera;
    }
  }
  switch (destino.ley) {
    case Ley.armeria:
      final tipos = [for (final f in Ficha.values) if ([0, 1].every((b) => tab.any((c) => c & 15 == codigo(b, f)))) f], arma = Arma.values[z.nextInt(Arma.values.length)];
      if (tipos.isEmpty) break;
      final f = tipos[z.nextInt(tipos.length)];
      for (final b in [0, 1]) {
        final i = tab.indexWhere((c) => c & 15 == codigo(b, f));
        tab[i] = conArma(tab[i], arma);
      }
    case Ley.gimnasio:
      for (var i = 0; i < n; i++) {
        if (tipoDe(tab[i]) == 1) tab[i] |= _bitForzudo;
      }
    case Ley.pistolas || Ley.cestas:
      for (var i = 0; i < n; i++) {
        if (esPieza(tab[i]) && (destino.ley == Ley.pistolas || tipoDe(tab[i]) == 1)) tab[i] = conArma(tab[i], destino.ley == Ley.pistolas ? Arma.pistola : Arma.cesta);
      }
    case Ley.animas:
      final alma = [for (final _ in Ficha.values) Ficha.values[z.nextInt(6)]];
      for (var i = 0; i < n; i++) {
        if (esPieza(tab[i])) tab[i] = conAlma(tab[i], alma[tipoDe(tab[i]) - 1]);
      }
    case _:
  }
  final pozo = destino.terreno == Terreno.pozo && centro.isNotEmpty;
  return hecha(
    suelo: pozo ? [...centro, for (final i in orden) if (!centro.contains(i)) i] : null,
    caidas: pozo ? 2 : 0,
    // En un duelo, quien no empieza sale con dos de carga, para compensar.
    cargas: destino.ley == Ley.gatillo ? [Arena.cargaLlena, Arena.cargaLlena] : !paraLosDos ? null : [for (final b in [0, 1]) b == empieza ? 0 : 2],
    cosas: destino.terreno == Terreno.feria && hay(Parte.cosas) ? [for (final i in centro) cosaEn(i, que)] : null,
  );
}

// ---------------------------------------------------------------- Partida

enum Fase { coloca, juega, subasta, tienda, fin }

/// Un encargo por tablero del asalto. Premia jugar bien, no solo ganar.
enum Reto {
  rapido('Gana en doce turnos'),
  limpio('Pierde como mucho tres piezas'),
  doblete('Mata a dos de una sola jugada'),
  barril('Mata a alguien con un barril'),
  peon('Remata con un peón'),
  intacta('Que no caiga nadie de tu banda');

  const Reto(this.texto);
  final String texto;
  static const premio = 4;

  /// Los del asalto. En la aventura son apuestas, y hay una más.
  static const asalto = [rapido, limpio, doblete, barril, peon];
}

/// Lo que ha pasado en una ronda, visto desde el bando 0.
class Marcas {
  Marcas([this.turnos = 0, this.perdidas = 0, this.doble = 0, this.barril = 0, this.remate = -1]);
  Marcas.deJson(List<dynamic> j) : this(j[0] as int, j[1] as int, j[2] as int, j[3] as int, j[4] as int);
  List<int> aJson() => [turnos, perdidas, doble, barril, remate];
  int turnos, perdidas, doble, barril, remate;
  bool cumple(Reto r) => switch (r) {
        Reto.rapido => turnos <= 12,
        Reto.limpio => perdidas <= 3,
        Reto.doblete => doble >= 2,
        Reto.barril => barril > 0,
        Reto.peon => remate == Ficha.peon.index,
        Reto.intacta => perdidas == 0,
      };

  /// Todavía se puede lograr.
  bool vivo(Reto r) => r == Reto.rapido ? turnos < 12 : (r == Reto.limpio ? perdidas <= 3 : r != Reto.intacta || perdidas == 0);
}

/// La jugada más bestia de la partida, para volver a verla al final.
class Proeza {
  Proeza(this.antes, this.jugada, this.puntos, this.autor);
  Proeza.deJson(Map<String, dynamic> j) : this(Arena.deJson(j['a'] as Map<String, dynamic>), (j['d'] as int, j['h'] as int), j['p'] as int, j['n'] as String);
  Map<String, dynamic> aJson() => {'a': antes.aJson(), 'd': jugada.$1, 'h': jugada.$2, 'p': puntos, 'n': autor};
  final Arena antes;
  final Jugada jugada;
  final int puntos;
  final String autor;

  /// Lo que se vio, en pocas palabras: «3 bajas, 1 patada y 2 carambolas».
  late final String relato = _cuenta();
  String _cuenta() {
    final ev = <Evento>[], yo = antes.turno, fin = antes.juega(jugada, ev);
    int n(Suceso s) => ev.where((e) => e.$1 == s).length;
    final caen = [for (final (s, _, _, q) in ev) if (s == Suceso.muere && bandoDe(q) != yo) q].length;
    final l = [
      for (final (k, uno, mas) in [(caen, 'baja', 'bajas'), (n(Suceso.rueda), 'patada', 'patadas'), (n(Suceso.choca), 'carambola', 'carambolas'), (n(Suceso.rebota), 'rebote', 'rebotes'), (n(Suceso.explota), 'explosión', 'explosiones')])
        if (k > 0) '$k ${k == 1 ? uno : mas}',
      if (fin.ganador == yo) 'fin de la partida',
    ];
    return l.length < 2 ? l.join() : '${l.take(l.length - 1).join(', ')} y ${l.last}';
  }
}

const _nombres = ['Curro', 'Paca', 'Chato', 'Lola', 'Tuerca', 'Nube', 'Ramona', 'Pipo', 'Greta', 'Moro', 'Candela', 'Zurdo', 'Pepa', 'Trueno', 'Berta', 'Canijo', 'Rosario', 'Lince', 'Manuela', 'Bala', 'Fermín', 'Chispa', 'Tomasa', 'Cuervo', 'Inés', 'Bigotes', 'Carmela', 'Mudo', 'Jacinta', 'Grillo', 'Olvido', 'Sable', 'Dolores', 'Topo', 'Blanca', 'Tizón', 'Remedios', 'Pulga', 'Amparo', 'Lobo', 'Perla', 'Rufo', 'Socorro', 'Gato', 'Violeta', 'Hueso', 'Salud', 'Coyote', 'Milagros', 'Yunque'];

/// Cartuchos que salen a subasta en los duelos: los que más mandan.
const _joyas = [Cartucho.doble, Cartucho.paracaidas, Cartucho.granada, Cartucho.piromano, Cartucho.ultimo, Cartucho.botas, Cartucho.chaleco];

class Jefe {
  const Jefe(this.nombre, this.frase, this.ejercito, this.cartuchos, this.barriles);
  final String nombre, frase;
  final List<Ficha> ejercito;
  final List<Cartucho> cartuchos;
  final int barriles;
}

const _p = Ficha.peon, _c = Ficha.caballo, _a = Ficha.alfil, _t = Ficha.torre, _d = Ficha.dama, _r = Ficha.rey;

/// Dos por zona; en cada asalto toca uno. Así no se repite siempre la misma partida.
const jefes = [
  [Jefe('Los Mellizos', 'Donde cae uno, cae otro.', [_p, _p, _p, _c, _c], [Cartucho.perdigones], 0), Jefe('El Abuelo', 'He enterrado a mejores reyes que tú.', [_p, _p, _p, _r, _t], [Cartucho.pistolero], 0)],
  [Jefe('Mecha Corta', 'Me encanta el olor a pólvora.', [_p, _p, _p, _c, _a, _t], [Cartucho.piromano, Cartucho.granada], 2), Jefe('La Tuerta', 'No me hace falta moverme.', [_p, _p, _p, _a, _a, _t], [Cartucho.mira, Cartucho.chaleco], 1)],
  [Jefe('La Viuda', 'Me vestí de negro para tu entierro.', [_p, _p, _p, _p, _a, _t, _d], [Cartucho.matrioska, Cartucho.granada], 1), Jefe('El Tren', 'Próxima parada: el suelo.', [_p, _p, _p, _p, _c, _t, _t], [Cartucho.perforante, Cartucho.doble, Cartucho.chaleco], 0)],
];
const zonas = ['La corte', 'La cripta', 'La estación'];
const dificultades = ['Suave', 'Normal', 'Dura', 'Leyenda'];

/// Ancho, alto, puntos del rival y barriles de cada tablero. Los jefes traen lo suyo.
const tableros = [(5, 5, 6, 0), (5, 6, 9, 1), (5, 6, 0, 0), (5, 6, 12, 2), (6, 6, 14, 2), (6, 6, 0, 0), (6, 6, 15, 2), (6, 7, 17, 2), (6, 7, 0, 0)];
const inicial = [_p, _p, _p, _c, _a, _t];
const salidaDuelo = [_p, _p, _p, _c, _a, _t];
/// Los ejércitos del tablero grande. Cada uno tiene su fila de atrás y sus cartas de siempre, además de las que dé la racha.
/// Sus fuerzas se igualan con `herramientas/polvora.dart tropas`: al tocar una, hay que volver a medir.
enum Tropa {
  corte('La Corte', 'El ejército de siempre, con su dama. Si cae, en su sitio queda una torre.', 'TCADRACT', [Cartucho.matrioska]),
  barreneros('Los Barreneros', 'Sin dama, pero con tres alfiles. Sus peones explotan al morir y sus barriles lo dejan todo en llamas.', 'TCAARACT', [Cartucho.kamikaze, Cartucho.reguero]),
  jinetes('La Caballada', 'Cuatro caballos y ningún alfil. Al atacar hieren también a otro que esté al lado, y tu cuchillo manda por los aires a quien aguanta.', 'TCCDRCCT', [Cartucho.perdigones, Cartucho.mula]),
  pistoleros('Los Pistoleros', 'Sin dama, pero con tres caballos. Uno empieza con pistola, y sus balas rebotan.', 'TCACRACT', [Cartucho.rebote], [3]);

  const Tropa(this.nombre, this.texto, this._fila, this.cartas, [this._armados = const []]);
  final String nombre, texto, _fila;

  /// Las cartas con las que juega siempre.
  final List<Cartucho> cartas;

  /// Quién empieza con pistola, por su sitio en la fila de atrás.
  final List<int> _armados;
  List<Ficha> get detras => [for (final x in _fila.split('')) Ficha.values['PCATDR'.indexOf(x)]];
  List<Ficha> get formacion => [...detras, for (var i = 0; i < 8; i++) Ficha.peon];
}

const formacion = [_t, _c, _a, _d, _r, _a, _c, _t, _p, _p, _p, _p, _p, _p, _p, _p];

/// Peso de cada figura en la máquina.
const _bombo = [_p, _p, _p, _c, _c, _c, _c, _a, _a, _a, _a, _t, _t, _t, _d, _r, _r];

/// Un combate suelto de la aventura: contra quién, dónde y con qué partes del juego.
class Combate {
  const Combate(this.nombre, this.ejercito, {this.frase = '', this.cartuchos = const [], this.barriles = 0, this.ancho = 5, this.alto = 6, this.lugar = 0, this.partes = 0, this.terreno = Terreno.llano, this.ley, this.tino = 0, this.jefe = false, this.tren = false});
  Combate.deJson(Map<String, dynamic> j)
      : this(j['n'] as String, [for (final x in j['e'] as List) Pistolero.deJson(x as List)],
            frase: j['f'] as String, cartuchos: [for (final x in j['c'] as List) Cartucho.values[x as int]], barriles: j['b'] as int, ancho: j['w'] as int, alto: j['h'] as int, lugar: j['s'] as int,
            partes: j['p'] as int, terreno: Terreno.values[j['t'] as int], ley: j['l'] == null ? null : Ley.values[j['l'] as int], tino: (j['i'] as num).toDouble(), jefe: j['j'] as bool, tren: j['v'] as bool);
  Map<String, dynamic> aJson() => {'n': nombre, 'e': [for (final x in ejercito) x.aJson()], 'f': frase, 'c': [for (final x in cartuchos) x.index], 'b': barriles, 'w': ancho, 'h': alto, 's': lugar, 'p': partes, 't': terreno.index, 'l': ley?.index, 'i': tino, 'j': jefe, 'v': tren};
  final String nombre, frase;
  final List<Pistolero> ejercito;
  final List<Cartucho> cartuchos;
  final int barriles, ancho, alto, lugar, partes;
  final Terreno terreno;
  final Ley? ley;

  /// Lo bien que juega la app, de 0 a 10.
  final double tino;
  final bool jefe, tren;
}

class Partida {
  Partida._(this.duelo, this.personas, this.nivel, this.semilla, this.partes, this.combate);

  /// Dos personas, o una contra la app. Gana quien llega a tres rondas.
  Partida.duelo({required int personas, int nivel = 1, int? semilla, int? partes}) : this._base(true, personas, nivel, semilla, partes);

  /// La partida grande: tablero de ocho por ocho, las dieciséis piezas y a por el rey. `tino` es lo bien que juega la app.
  factory Partida.grande({required int personas, double tino = 0, int? semilla, int? partes, List<List<Cartucho>>? cartas, List<Tropa>? tropas}) => Partida._base(true, personas, 0, semilla, partes ?? Parte.grande(99), cartas, tropas)..tino = tino;

  /// Nueve tableros seguidos contra la app.
  Partida.asalto({int nivel = 1, int? semilla}) : this._base(false, 1, nivel, semilla, null);

  /// Un combate de la aventura, con tu banda tal como esté.
  Partida.suelta(Combate this.combate, List<Pistolero> banda, List<Cartucho> tuyos, {int? semilla})
      : duelo = false, personas = 1, nivel = 0, partes = combate.partes, semilla = semilla ?? Random().nextInt(1 << 30) {
    ejercitos = [[...banda], combate!.ejercito];
    cartuchos = [[...tuyos], [...combate!.cartuchos]];
    prepara();
  }
  Partida._base(this.duelo, this.personas, this.nivel, int? s, int? partes, [List<List<Cartucho>>? cartas, List<Tropa>? quienes])
      : combate = null, partes = partes ?? Parte.todas, semilla = s ?? Random().nextInt(1 << 30) {
    if (!duelo) fondos[0] = 6;
    tropas = quienes;
    cartuchos = [for (final b in [0, 1]) {if (grande) ...?tropas?[b].cartas, ...?cartas?[b]}.toList()];
    final yo = [
      if (grande) ..._tropa(0) else for (final f in duelo ? salidaDuelo : inicial) ficha(f),
    ];
    ejercitos = [
      yo,
      [if (grande) ..._tropa(1) else if (duelo) for (final f in salidaDuelo) ficha(f)]
    ];
    prepara();
  }

  /// Dos personas, cada una con su móvil: se colocan, pujan y compran a la vez.
  static Partida red({int? semilla, int? partes}) => Partida.duelo(personas: 2, semilla: semilla, partes: partes)..aLaVez = true;

  factory Partida.deJson(Map<String, dynamic> j) {
    if (j['version'] != 7) throw const FormatException('partida de una versión anterior');
    List<List<Pistolero>> f(String k) => [for (final l in j[k] as List) [for (final x in l as List) Pistolero.deJson(x as List)]];
    return Partida._(j['duelo'] as bool, j['personas'] as int, j['nivel'] as int, j['semilla'] as int, j['partes'] as int, j['combate'] == null ? null : Combate.deJson(j['combate'] as Map<String, dynamic>))
      ..ejercitos = f('ejercitos')
      ..reservas = f('reservas')
      ..cartuchos = [for (final l in j['cartuchos'] as List) [for (final x in l as List) Cartucho.values[x as int]]]
      ..caidos = f('caidos')
      ..forjados = [for (final x in j['forjados'] as List) Pistolero.deJson(x as List)]
      ..victorias = (j['victorias'] as List).cast<int>().toList()
      ..ronda = j['ronda'] as int
      ..tiradas = j['tiradas'] as int
      ..fondos = (j['fondos'] as List).cast<int>().toList()
      .._ids = j['ids'] as int
      ..lugar = j['lugar'] as int
      ..destino = switch (j['destino']) { [final int t, final int? r, final int? l] => (terreno: Terreno.values[t], refuerzo: r == null ? null : Ficha.values[r], ley: l == null ? null : Ley.values[l]), _ => throw const FormatException('destino') }
      ..tropas = j['tropas'] == null ? null : [for (final x in j['tropas'] as List) Tropa.values[x as int]]
      ..tino = (j['tino'] as num? ?? 0).toDouble()
      ..rencor = j['rencor'] == null ? null : Ficha.values[j['rencor'] as int]
      ..huella = j['huella'] as int
      ..ordago = switch (j['ordago']) { [final int x, _] => Ordago.values[x], _ => Ordago.libre }
      ..canta = switch (j['ordago']) { [_, final int b] => b, _ => 0 }
      ..marcador = (j['marcador'] as List? ?? const [0, 0]).cast<int>().toList()
      ..caminos = (j['caminos'] as num).toDouble()
      ..reto = j['reto'] == null ? null : Reto.values[j['reto'] as int]
      ..marcas = Marcas.deJson(j['marcas'] as List)
      ..retos = j['retos'] as int
      ..proezas = [for (final x in j['proezas'] as List? ?? const []) Proeza.deJson(x as Map<String, dynamic>)]
      ..lote = j['lote'] == null ? null : Cartucho.values[j['lote'] as int]
      ..premio = j['premio'] == null ? null : Ataque.values[j['premio'] as int]
      ..pujas = (j['pujas'] as List).cast<int>().toList()
      ..fase = Fase.values[j['fase'] as int]
      ..quien = j['quien'] as int
      .._ultimo = j['ultimo'] as int
      .._colocados = j['colocados'] as int
      ..premios = [for (final x in j['premios'] as List) x as int]
      ..salida = [for (final x in j['salida'] as List) Ficha.values[x as int]]
      ..oferta = [for (final x in j['oferta'] as List) Cartucho.values[x as int]]
      ..arena = Arena.deJson(j['arena'] as Map<String, dynamic>)
      .._deLaVez(j);
  }
  void _deLaVez(Map<String, dynamic> j) {
    if (j['aLaVez'] != true) return;
    aLaVez = true;
    listos = (j['listos'] as List).cast<bool>().toList();
    final [q, s, o] = j['otro'] as List;
    final b = 1 - quien;
    _premios[b] = (q as List).cast<int>().toList();
    _salida[b] = [for (final x in s as List) Ficha.values[x as int]];
    _oferta[b] = [for (final x in o as List) Cartucho.values[x as int]];
  }

  Map<String, dynamic> aJson() {
    final b = 1 - quien;
    List<List<Object>> f(List<List<Pistolero>> l) => [for (final x in l) [for (final y in x) y.aJson()]];
    return {'version': 7, if (grande) 'tino': tino, if (rencor case final x?) 'rencor': x.index, if (tropas case final l?) 'tropas': [for (final x in l) x.index], 'partes': partes, if (ordago != Ordago.libre) 'ordago': [ordago.index, canta], if (marcador.any((x) => x > 0)) 'marcador': marcador, 'combate': combate?.aJson(), 'destino': [destino.terreno.index, destino.refuerzo?.index, destino.ley?.index], 'huella': huella, 'caminos': caminos, 'forjados': [for (final x in forjados) x.aJson()], 'fondos': fondos, 'ids': _ids, 'lugar': lugar, 'reto': reto?.index, 'marcas': marcas.aJson(), 'retos': retos, 'proezas': [for (final x in proezas) x.aJson()], 'lote': lote?.index, if (premio case final x?) 'premio': x.index, 'pujas': pujas, 'duelo': duelo, 'personas': personas, 'nivel': nivel, 'semilla': semilla, 'ejercitos': f(ejercitos), 'reservas': f(reservas), 'cartuchos': [for (final l in cartuchos) [for (final c in l) c.index]], 'caidos': f(caidos), 'victorias': victorias, 'ronda': ronda, 'tiradas': tiradas, 'fase': fase.index, 'quien': quien, 'ultimo': _ultimo, 'colocados': _colocados, 'premios': premios, 'salida': [for (final f in salida) f.index], 'oferta': [for (final c in oferta) c.index], 'arena': arena.aJson(), if (aLaVez) ...{'aLaVez': true, 'listos': listos, 'otro': [_premios[b], [for (final f in _salida[b]) f.index], [for (final c in _oferta[b]) c.index]]}};
  }

  final bool duelo;
  final int personas, nivel, semilla;

  /// Qué partes del juego hay. En un duelo sencillo tampoco hay subasta ni tienda: tres rondas y listo.
  final int partes;
  /// Una ronda tras otra, sin subasta ni tienda.
  bool get sencilla => duelo && partes & ~(1 << Parte.aviso.index) != Parte.todas;

  /// Tablero de ocho por ocho, a una sola partida y con el rey en juego.
  bool get grande => hayParte(partes, Parte.rey);

  /// Lo bien que juega la app en la partida grande, de 0 a 12.
  double tino = 0;

  /// El plan del móvil en esta partida. Sale de la semilla, así que no hay que guardarlo.
  Estilo? get estilo => rival?.estilo;
  Adversario? get rival => grande && personas == 1 ? Adversario.values[semilla % Adversario.values.length] : null;

  /// Con qué pieza lo tumbaron la última vez. Hoy va a por ella.
  Ficha? rencor;

  /// Si se ha doblado lo que se juega, y quién lo pidió.
  Ordago ordago = Ordago.libre;
  int canta = 0;

  /// Partidas ganadas hoy por cada cual en un mismo móvil, antes de esta.
  List<int> marcador = [0, 0];

  /// En el tablero grande, el ejército de cada bando. Sin elegir, los dos llevan el de siempre y nadie tiene cartas de salida.
  List<Tropa>? tropas;
  String? nombreTropa(int b) => tropas == null ? null : tropas![b].nombre;

  /// Las cartas que se han ganado en la racha, sin contar las que trae el ejército.
  int get cartasGanadas => cartuchos[0].length - (tropas?[0].cartas.length ?? 0);
  List<Pistolero> _tropa(int b) => [for (final (i, f) in (tropas?[b].formacion ?? formacion).indexed) ficha(f)..rasgos.addAll([if (tropas?[b]._armados.contains(i) ?? false) Rasgo.tirador])];

  /// El combate de la aventura, si lo es.
  final Combate? combate;
  late List<List<Pistolero>> ejercitos;
  List<List<Pistolero>> reservas = [[], []], caidos = [[], []];
  List<List<Cartucho>> cartuchos = [[], []];

  /// Piezas forjadas en esta ronda, de los dos bandos. En el asalto, las tuyas que sobreviven se quedan contigo.
  List<Pistolero> forjados = [];
  List<int> victorias = [0, 0];
  int ronda = 0, tiradas = 0, _ids = 0, retos = 0;

  /// Dónde se juega: 0 la corte, 1 la cripta y 2 la estación, por la que pasa el tren.
  int lugar = 0;

  /// Lo que ha decidido la máquina para esta ronda.
  Destino destino = (terreno: Terreno.llano, refuerzo: Ficha.peon, ley: Ley.mercadillo);

  /// Un número que resume todo lo que ha pasado. Dos partidas distintas no lo comparten.
  int huella = 17;

  /// Cuántas partidas distintas podían haber salido hasta aquí: el exponente de un 10.
  double caminos = 0;
  String get matricula {
    const l = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    var x = huella;
    final t = [for (var i = 0; i < 8; i++, x ~/= 32) l[x % 32]].join();
    return '${t.substring(0, 4)}-${t.substring(4)}';
  }

  void _apunta(int x) => huella = (huella * 1000003 ^ x) & 0xffffffffff;
  Reto? reto;
  Marcas marcas = Marcas();

  /// Los golpes más brutos de las personas, del mejor al peor.
  List<Proeza> proezas = [];
  static const maxProezas = 3;


  /// Monedas de cada bando. `dinero` son las de quien está comprando.
  List<int> _fondos = [0, 0];

  /// En el tablero grande las monedas se ganan y se gastan jugando: están en el tablero.
  List<int> get fondos => grande ? arena.monedas : _fondos;
  set fondos(List<int> x) => _fondos = x;
  int get dinero => fondos[quien];
  set dinero(int v) => fondos[quien] = v;

  /// Subasta a sobre cerrado: el cartucho y lo que ha puesto cada bando, o -1.
  Cartucho? lote;

  /// O la carta de guerra, en el tablero grande.
  Ataque? premio;
  List<int> pujas = [-1, -1];

  /// Da nombre a una pieza nueva, sin repetir el de otra de la partida mientras haya.
  Pistolero ficha(Ficha f) => Pistolero(++_ids, f, _nombres[(semilla + _ids * 7) % _nombres.length]);
  Pistolero? quienEs(int c) {
    if (idDe(c) == 0) return null;
    for (final l in [...ejercitos, ...reservas, forjados]) {
      for (final p in l) {
        if (p.id == idDe(c)) return p;
      }
    }
    return null;
  }

  /// Hace la jugada y apunta lo que ha pasado.
  Arena aplica(Jugada m, [List<Evento>? eventos]) {
    if (esEscoge(m)) return arena = arena.juega(m);
    final ev = eventos ?? <Evento>[], antes = arena, yo = antes.turno;
    arena = antes.juega(m, ev);
    var ramas = antes.jugadas.length.toDouble();
    for (final (s, _, _, _) in ev) {
      ramas *= switch (s) { Suceso.maquina => 12, Suceso.aparece => Cosa.values.length * antes.ancho, Suceso.armado => Arma.values.length, _ => 1 };
    }
    caminos += log(ramas) / ln10;
    _apunta(m.$1 * 1000 + m.$2 + 1);
    _apunta(arena.azar);
    final c = m.$1 >= forja ? 0 : m.$1 >= poder ? antes.tab[m.$1 - poder] : (m == pasar || m.$1 < 0 ? 0 : antes.tab[m.$1]), autor = c == 0 ? null : quienEs(c);
    // Lo que se ve de lejos también cuenta: una carambola luce más que una puñalada.
    final puntos = cuentaGolpe(ev, yo, arena.ganador).fold(0, (x, y) => x + y);
    var n = 0, boom = false;
    for (final (s, _, _, q) in ev) {
      if (s == Suceso.explota && q == barril) boom = true;
      if (s != Suceso.muere || bandoDe(q) == yo) continue;
      n++;
      if (boom && yo == 0) marcas.barril++;
    }
    if (esForja(m)) {
      // Lo que se forja también tiene nombre. Las piezas son nuevas: este tablero aún no lo ha visto nadie.
      for (final (s, z, _, q) in ev) {
        if (s != Suceso.llega || arena.tab[z] != q) continue;
        final f = ficha(fichaDe(q));
        forjados.add(f);
        arena.tab[z] = q | f.id << 15;
      }
    }
    if (yo == 1 && arena.turno == 0) _avisaPoder();
    autor?.bajas += n;
    if (yo == 0) {
      marcas.turnos++;
      marcas.doble = max(marcas.doble, n);
      if (arena.ganador == 0 && c != 0) marcas.remate = fichaDe(c).index;
    }
    marcas.perdidas = arena.bajas[1];
    if (n > 0 && persona(yo)) {
      final i = proezas.indexWhere((x) => x.puntos < puntos);
      proezas.insert(i < 0 ? proezas.length : i, Proeza(antes, m, puntos, autor?.nombre ?? ''));
      if (proezas.length > maxProezas) proezas.removeLast();
    }
    if (arena.hayArsenal && arena.ganador == null && arena.hechas > antes.hechas && arena.hechas % Arsenal.cadaPuja == 0 && arena.monedas.any((x) => x > 0)) {
      premio = Ataque.values[_z.nextInt(Ataque.values.length)];
      _saca();
    }
    return arena;
  }
  Fase fase = Fase.coloca;

  /// A quién le toca colocar o comprar. Con dos móviles, de quién es lo que se está mirando.
  int quien = 0;

  /// Con dos móviles nadie espera su turno para colocar, pujar ni comprar. Se avanza cuando están los dos listos.
  bool aLaVez = false;
  List<bool> listos = [false, false];

  /// Lo que puede llevarse gratis quien está en la tienda: [tiradas de máquina, cartuchos].
  List<int> get premios => _premios[quien];
  set premios(List<int> x) => _premios[quien] = x;
  final _premios = [[0, 0], [0, 0]];
  List<Cartucho> get oferta => _oferta[quien];
  set oferta(List<Cartucho> x) => _oferta[quien] = x;
  final _oferta = <List<Cartucho>>[[], []];

  /// Figuras que ha sacado la máquina y aún no se han recogido.
  List<Ficha> get salida => _salida[quien];
  set salida(List<Ficha> x) => _salida[quien] = x;
  final _salida = <List<Ficha>>[[], []];
  late Arena arena;

  /// El azar depende de la semilla y de cuántas veces se ha usado: al reanudar, sale lo mismo.
  Random get _z => Random(semilla + 7919 * ronda + 104729 * tiradas++);
  bool persona(int b) => b == 0 || personas == 2;
  int get rondasDuelo => grande ? 1 : sencilla ? 2 : 3;
  bool get esJefe => combate?.jefe ?? (!duelo && ronda % 3 == 2);
  Jefe get jefe => combate != null ? Jefe(combate!.nombre, combate!.frase, [for (final x in combate!.ejercito) x.f], const [], 0) : jefes[ronda ~/ 3][Random(semilla + ronda).nextInt(2)];
  String get zona => zonas[min(2, ronda ~/ 3)];

  /// Quién ha ganado todo, si se ha acabado.
  int? get campeon => fase != Fase.fin ? null : (duelo ? (victorias[0] >= rondasDuelo ? 0 : 1) : arena.ganador);

  /// La app piensa más según la dificultad y, en el asalto, un poco más cada zona.
  Cabeza get cabeza {
    if (combate case final x?) return Cabeza.para(x.tino);
    if (grande) return Cabeza.grande(tino, estilo, rencor);
    if (duelo) return cabezas[nivel];
    final c = cabezas[nivel], zona = ronda ~/ 3, s = nivel < 3 ? cabezas[nivel + 1] : c;
    return zona == 0 ? c : Cabeza(c.nombre, zona == 2 && nivel > 0 ? s.hondo : c.hondo, zona == 2 ? s.nodos : c.nodos, c.descuido - (c.descuido - s.descuido) * zona / 2);
  }

  /// Contra el móvil, su poder se anuncia un turno antes, en todos los modos.
  void _avisaPoder() {
    if (personas != 1) return;
    // Si empieza él, no ha podido avisar: en ese turno no lo suelta.
    arena.turno == 0 ? arena.preparaPoder(1) : arena.apunta = -2;
  }

  /// La batalla de este tablero. En el asalto, cada uno trae la suya; el del jefe, además, lo que él necesite.
  Batalla? get batalla => duelo ? Batalla.de(partes) : combate == null ? Batalla.entreDos(semilla + ronda, corta: true) : null;
  int get partesTablero => duelo || combate != null
      ? partes
      : batalla!.partesCorta | (esJefe ? Parte.junta([if (jefe.barriles > 0) Parte.barriles, for (final c in jefe.cartuchos) ?c.pide]) : 0);

  void prepara() {
    final z = _z;
    marcas = Marcas();
    forjados = [];
    if (combate case final x?) {
      lugar = x.lugar;
      destino = (terreno: x.terreno, refuerzo: null, ley: x.ley);
      arena = monta(x.ancho, x.alto, ejercitos, reservas, [for (final l in cartuchos) mascara(l)], x.barriles, z, tren: x.tren, destino: destino, paraLosDos: false, partes: partes);
      fase = Fase.coloca;
      quien = _colocados = 0;
      return;
    }
    lugar = duelo ? (ronda + semilla) % 3 : ronda ~/ 3;
    destino = destinoAl(z, ronda == 0 ? null : destino.ley, grande, grande || !duelo || sencilla && hayParte(partes, Parte.leyes) ? partesTablero : null);
    if (grande) {
      // Quien empieza eres tú; entre dos personas, a suertes.
      final falta = switch (destino.terreno) { Terreno.polvorin => !hayParte(partes, Parte.barriles), Terreno.feria => !hayParte(partes, Parte.cosas), _ => false };
      destino = (terreno: falta ? Terreno.trinchera : destino.terreno, refuerzo: null, ley: hayParte(partes, Parte.leyes) ? destino.ley : null);
      arena = monta(8, 8, ejercitos, reservas, [for (final l in cartuchos) mascara(l)], 2 + 2 * z.nextInt(2), z, empieza: personas == 1 ? 0 : z.nextInt(2), destino: destino, partes: partes);
      if (arena.hayArsenal) {
        // Los dos eligen entre las mismas tres; la app, al azar.
        final l = ([for (final x in Ataque.values) x.index]..shuffle(z)).take(3).toList();
        arena
          ..monedas = [Arsenal.deSalida, Arsenal.deSalida]
          ..salida = [for (final b in [0, 1]) persona(b) ? [...l] : []]
          ..mano = [for (final b in [0, 1]) persona(b) ? [] : [l.first]];
      }
      fase = Fase.juega;
      _avisaPoder();
      return;
    }
    if (sencilla || !duelo) destino = (terreno: destino.terreno == Terreno.polvorin && !hayParte(partesTablero, Parte.barriles) ? Terreno.trinchera : destino.terreno, refuerzo: destino.refuerzo, ley: hayParte(partesTablero, Parte.leyes) ? destino.ley : null);
    caminos += log(Terreno.values.length * Ficha.values.length * (Ley.values.length - 1)) / ln10;
    _apunta(semilla + ronda);
    if (duelo) {
      arena = monta(5, 6, ejercitos, reservas, [for (final l in cartuchos) mascara(l)], lugar == 1 ? 3 : 1, z, empieza: ronda == 0 ? z.nextInt(2) : 1 - _ultimo, tren: lugar == 2 && !sencilla, destino: destino, partes: partes);
    } else {
      final (w, h, puntos, barriles) = tableros[ronda];
      final e = esJefe ? [...jefe.ejercito] : _rival(z, puntos + extraRival[nivel]);
      if (esJefe && nivel == 3) e.add(_c);
      cartuchos[1] = esJefe ? [...jefe.cartuchos] : (nivel >= 2 && ronda > 2 ? [Cartucho.values.where((c) => sirve(c, e) && c != Cartucho.ultimo).elementAt(z.nextInt(7))] : []);
      arena = monta(w, h, [ejercitos[0], anonimos(e)], [reservas[0], const []], [for (final l in cartuchos) mascara(l)], max(batalla == Batalla.polvorin ? 2 : 0, esJefe ? jefe.barriles : barriles), z, tren: lugar == 2, destino: destino, paraLosDos: false, partes: partesTablero);
      final hay = arena.tab.contains(barril);
      reto = ([for (final r in Reto.asalto) if (hay || r != Reto.barril) r]..shuffle(z)).first;
    }
    fase = Fase.coloca;
    quien = duelo && personas == 2 ? 1 - arena.turno : 0;
    _colocados = 0;
  }

  /// El nivel de la app para la próxima. Baja más de lo que sube, así que se queda donde ganas unas seis de cada diez. Tras un paseo se mueve más.
  static double ajusta(double tino, bool ganas, int jugadas) => (tino + (ganas ? .8 : -1.2) * (jugadas < 40 ? 1.5 : 1)).clamp(0, 12);

  static const extraRival = [-2, -2, -1, -2];
  int _ultimo = 0, _colocados = 0;

  /// Ejército al azar que suma unos puntos, siempre con al menos dos peones.
  static List<Ficha> _rival(Random z, int puntos) {
    final e = <Ficha>[_p, _p];
    var q = puntos - 2;
    while (q > 0 && e.length < 9) {
      final op = [for (final f in Ficha.values) if (f.valor <= q && (f != _d || puntos > 15 && !e.contains(_d)) && (f != _r || !e.contains(_r)) && (f != _p || e.where((x) => x == _p).length < 4)) f];
      if (op.isEmpty) break;
      final f = op[z.nextInt(op.length)];
      e.add(f);
      q -= f.valor;
    }
    return e;
  }

  static List<Cartucho> desmascara(int m) => [for (final c in Cartucho.values) if (m & c.bit != 0) c];
  static int mascara(List<Cartucho> l) => l.fold(0, (m, c) => m | c.bit);
  static bool sirve(Cartucho c, List<Ficha> e) => c.para.isEmpty || c.para.any(e.contains);

  /// Cambia de sitio dos casillas de tus dos filas antes de empezar.
  bool _mia(int i) => i >= 0 && i < arena.tab.length && (quien == 0 ? i ~/ arena.ancho >= arena.alto - 2 : i ~/ arena.ancho < 2) && arena.tab[i] != barril;
  bool intercambia(int a, int b) {
    if (fase != Fase.coloca || !_mia(a) || !_mia(b)) return false;
    final t = arena.tab[a];
    arena.tab[a] = arena.tab[b];
    arena.tab[b] = t;
    return true;
  }

  void listo() {
    if (duelo && personas == 2 && ++_colocados < 2) {
      quien = 1 - quien;
    } else {
      fase = Fase.juega;
      _avisaPoder();
    }
  }

  /// Cierra la ronda cuando alguien ha ganado: reparte premios y abre la tienda.
  void cierra() {
    final g = arena.ganador!;
    _ultimo = g;
    victorias[g]++;
    if (combate != null) {
      fase = Fase.fin;
      return;
    }
    if (duelo) {
      if (victorias[g] >= rondasDuelo) {
        fase = Fase.fin;
        return;
      }
      if (sencilla) {
        ronda++;
        return prepara();
      }
      // Quien pierde cobra más y elige primero: así la partida sigue viva.
      for (final b in [0, 1]) {
        fondos[b] += (b == g ? 3 : 5) + (cartuchos[b].contains(Cartucho.botin) ? arena.bajas[b] : 0);
      }
      final l = [for (final c in _joyas) if (cartuchos.every((x) => !x.contains(c) && x.length < maxCartuchos) && [0, 1].every((b) => sirve(c, _fichas(b)))) c]..shuffle(_z);
      if (l.isEmpty) {
        quien = 1 - g;
        return _trasSubasta();
      }
      lote = l.first;
      _saca(1 - g);
    } else {
      if (g == 1 || ronda == tableros.length - 1) {
        fase = Fase.fin;
        return;
      }
      _bajas();
      if (marcas.cumple(reto!)) {
        dinero += Reto.premio;
        retos++;
      }
      dinero += 6 + ronda ~/ 3 + (cartuchos[0].contains(Cartucho.botin) ? arena.bajas[0] : 0);
      final era = esJefe;
      _abre(0);
      // Cada jefe deja un cartucho gratis.
      premios = [0, era ? 1 : 0];
    }
  }

  List<Ficha> _fichas(int b) => [for (final p in [...ejercitos[b], ...reservas[b]]) p.f];

  /// Abre la puja. Quien se diga pone su sobre primero.
  void _saca([int primero = 0]) {
    quien = primero;
    pujas = [-1, -1];
    fase = Fase.subasta;
    _pujaApp();
  }

  void _pujaApp() {
    if (premio case final x? when !persona(quien)) return puja((x.precio - 2 + _z.nextInt(4)).clamp(0, dinero));
    // La app pone entre dos y cinco: nunca lo mismo, para que haya farol.
    if (!persona(quien)) puja(min(dinero, 2 + _z.nextInt(4)));
  }

  /// Sella la puja de quien tiene el móvil. Cuando están las dos, se puede cobrar.
  void puja(int n) {
    pujas[quien] = n;
    if (pujas.contains(-1)) {
      quien = 1 - quien;
      _pujaApp();
    }
  }

  bool get selladas => !pujas.contains(-1);

  /// Se lo lleva quien más puso. En un empate, quien perdió la ronda; en el tablero grande, quien tenga menos piezas, y si no, una moneda.
  int get _desempata => !grande ? 1 - _ultimo : switch (arena.cuantas(0) - arena.cuantas(1)) { 0 => arena.azar >> 8 & 1, final d => d < 0 ? 0 : 1 };
  int get ganaPuja => pujas[0] == pujas[1] ? _desempata : (pujas[0] > pujas[1] ? 0 : 1);
  void adjudica() {
    if (premio case final x?) {
      final g = ganaPuja;
      arena = arena.copia()
        ..monedas[g] -= pujas[g]
        ..mano[g].add(x.index);
      premio = null;
      fase = Fase.juega;
      return;
    }
    fondos[ganaPuja] -= pujas[ganaPuja];
    cartuchos[ganaPuja].add(lote!);
    lote = null;
    _trasSubasta();
  }

  void _trasSubasta() {
    if (aLaVez) {
      _abre(0);
      return _abre(1);
    }
    _abre(1 - _ultimo);
    _abreParaApp();
  }

  /// Las piezas muertas pasan a la enfermería. Un peón ascendido vuelve como peón.
  void _bajas() {
    final vivas = {for (final c in [...arena.tab, ...arena.reservas[0]]) idDe(c)}, antes = [...ejercitos[0], ...reservas[0]];
    ejercitos[0] = [for (final p in antes) if (vivas.contains(p.id)) p];
    final nuevas = [for (final c in arena.tab) if (esPieza(c) && bandoDe(c) == 0) ?forjados.where((p) => p.id == idDe(c)).firstOrNull];
    caidos[0].addAll([for (final p in antes) if (!vivas.contains(p.id)) p]);
    reservas[0] = [];
    _reparte(0);
    quien = 0;
    recibe(nuevas);
  }

  static const maxTablero = 9;
  void _reparte(int b) {
    while (ejercitos[b].length > maxTablero && reservas[b].length < maxReserva) {
      ejercitos[b].sort((x, y) => x.f.valor - y.f.valor);
      reservas[b].add(ejercitos[b].removeAt(0));
    }
  }

  void _abre(int b) {
    fase = Fase.tienda;
    quien = b;
    premios = b == _ultimo ? [1, 0] : [1, 1];
    baraja();
  }

  /// Tres cartuchos que sirvan a tu ejército y que no tengas.
  void baraja() {
    final todas = _fichas(quien);
    oferta = ([for (final c in Cartucho.values) if (!cartuchos[quien].contains(c) && sirve(c, todas)) c]..shuffle(_z)).take(3).toList();
  }

  static const precioTirada = 3, precioBaraja = 1;
  static int precio(Cartucho c) => const {Cartucho.doble: 6, Cartucho.chaleco: 6, Cartucho.perforante: 6, Cartucho.granada: 6, Cartucho.mira: 4, Cartucho.canon: 5, Cartucho.ascenso: 4, Cartucho.ultimo: 4, Cartucho.botin: 4, Cartucho.pistolero: 4, Cartucho.frio: 4, Cartucho.relicario: 4}[c] ?? 5;
  static int cura(Ficha f) => f == _p ? 1 : (f == _d ? 3 : 2);

  bool get hayTirada => salida.isEmpty && (premios[0] > 0 || dinero >= precioTirada);
  bool hayCartucho(Cartucho c) => cartuchos[quien].length < maxCartuchos && (premios[1] > 0 || dinero >= precio(c));

  /// Tira de la palanca: tres figuras. Con tres iguales te llevas dos; si no, eliges una.
  void tira() {
    if (premios[0] > 0) {
      premios[0]--;
    } else {
      dinero -= precioTirada;
    }
    final z = _z;
    // Uno de cada nueve intentos es un premio gordo; los demás salen del bombo.
    salida = z.nextInt(9) == 0 ? List.filled(3, _bombo[z.nextInt(14)]) : [for (var i = 0; i < 3; i++) _bombo[z.nextInt(_bombo.length)]];
  }

  bool get gordo => salida.isNotEmpty && salida.toSet().length == 1;
  void elige(int i) {
    recibe([for (final f in gordo ? salida.take(2) : [salida[i]]) ficha(f)]);
    salida = [];
  }

  bool get lleno => ejercitos[quien].length + reservas[quien].length >= maxTablero + maxReserva;
  void recibe(Iterable<Pistolero> l) {
    for (final f in l) {
      if (lleno) {
        // Sin sitio, la nueva sustituye a la de menos valor, si mejora.
        final e = ejercitos[quien]..sort((x, y) => x.f.valor - y.f.valor);
        if (e.first.f.valor >= f.f.valor) continue;
        e[0] = f;
      } else {
        ejercitos[quien].add(f);
        _reparte(quien);
      }
    }
  }

  void compra(Cartucho c) {
    if (premios[1] > 0) {
      premios[1]--;
    } else {
      dinero -= precio(c);
    }
    cartuchos[quien].add(c);
    oferta.remove(c);
  }

  void tiraCartucho(Cartucho c) {
    cartuchos[quien].remove(c);
    dinero += 2;
  }

  void rebaraja() {
    dinero -= precioBaraja;
    baraja();
  }

  void curar(int i) {
    dinero -= cura(caidos[0][i].f);
    recibe([caidos[0].removeAt(i)]);
  }

  /// Pasa una pieza del tablero al banquillo o al revés.
  bool cambia(Pistolero f, {required bool alBanquillo}) {
    final (de, a, tope) = alBanquillo ? (ejercitos[quien], reservas[quien], maxReserva) : (reservas[quien], ejercitos[quien], maxTablero);
    if (a.length >= tope || alBanquillo && de.length < 2 || !de.remove(f)) return false;
    a.add(f);
    return true;
  }

  /// Sale de la tienda. En un duelo pasa a la otra persona; si es la app, compra sola.
  void sigue() {
    if (duelo && !aLaVez && quien != _ultimo) {
      _abre(_ultimo);
      if (!persona(quien)) {
        compraSola(_z);
        sigue();
      }
      return;
    }
    ronda++;
    prepara();
  }

  // -------------------------------------------------------------- Órdenes

  /// Si el bando `b` puede dar esa orden ahora. Una orden es una lista: qué, y sus números.
  /// Sirve igual para un toque en la pantalla que para lo que llega de otro móvil.
  bool vale(int b, List<Object?> o) {
    quien = b;
    final compra = fase == Fase.tienda && !listos[b];
    return switch (o) {
      ['mueve', final int d, final int h] => fase == Fase.juega && ordago != Ordago.cantado && arena.ganador == null && arena.turno == b && arena.jugadas.contains((d, h)),
      ['ordago'] => puedeCantar(b),
      ['acepta'] || ['retira'] => ordago == Ordago.cantado && canta != b,
      ['cambia', final int x, final int y] => fase == Fase.coloca && !listos[b] && _mia(x) && _mia(y),
      ['listo'] => aLaVez && !listos[b] && switch (fase) { Fase.coloca => true, Fase.juega => arena.ganador != null, Fase.subasta => selladas, Fase.tienda => salida.isEmpty, Fase.fin => false },
      ['tira'] => compra && hayTirada,
      ['elige', final int i] => compra && salida.isNotEmpty && i >= 0 && i < 3,
      ['compra', final int c] => compra && oferta.any((x) => x.index == c && hayCartucho(x)),
      ['vende', final int c] => compra && cartuchos[b].any((x) => x.index == c),
      ['baraja'] => compra && dinero >= precioBaraja,
      ['cura', final int i] => compra && !duelo && i >= 0 && i < caidos[0].length && dinero >= cura(caidos[0][i].f) && !lleno,
      ['banda', final int id] => compra && [...ejercitos[b], ...reservas[b]].any((x) => x.id == id),
      _ => false,
    };
  }

  /// Cumple una orden que ya vale. Con las mismas órdenes, dos móviles llegan a la misma partida.
  void hace(int b, List<Object?> o) {
    quien = b;
    switch (o) {
      case ['ordago']:
        cantaOrdago(b);
      case ['acepta'] || ['retira']:
        responde(o.first == 'acepta');
      case ['mueve', final int d, final int h]:
        aplica((d, h));
      case ['cambia', final int x, final int y]:
        intercambia(x, y);
      case ['pujas', final int x, final int y]:
        pujas = [x, y];
      case ['tira']:
        tira();
      case ['elige', final int i]:
        elige(i);
      case ['compra', final int c]:
        compra(Cartucho.values[c]);
      case ['vende', final int c]:
        tiraCartucho(Cartucho.values[c]);
      case ['baraja']:
        rebaraja();
      case ['cura', final int i]:
        curar(i);
      case ['banda', final int id]:
        final f = [...ejercitos[b], ...reservas[b]].firstWhere((x) => x.id == id);
        cambia(f, alBanquillo: ejercitos[b].contains(f));
      case ['listo']:
        listos[b] = true;
        if (listos.contains(false)) return;
        listos = [false, false];
        switch (fase) {
          case Fase.coloca:
            fase = Fase.juega;
          case Fase.juega:
            cierra();
          case Fase.subasta:
            adjudica();
          case Fase.tienda:
            sigue();
          case Fase.fin:
        }
    }
  }

  /// La compra de la app: lo gratis, lo mejor que salga y, en el asalto, mientras haya dinero.
  void compraSola(Random z) {
    for (var i = 0; i < 12; i++) {
      final op = <void Function()>[
        if (hayTirada)
          () {
            tira();
            elige(salida.indexOf(salida.reduce((x, y) => y.valor > x.valor ? y : x)));
          },
        for (final c in oferta) if (hayCartucho(c)) () => compra(c),
      ];
      final herido = quien == 0 && !duelo ? caidos[0].indexWhere((p) => cura(p.f) <= dinero) : -1;
      if (herido >= 0) {
        curar(herido);
      } else if (op.isEmpty) {
        return;
      } else {
        op[z.nextInt(op.length)]();
      }
    }
  }

  /// En un duelo contra la app, si pierde ella le toca comprar primero.
  void _abreParaApp() {
    if (fase == Fase.tienda && !persona(quien)) {
      compraSola(_z);
      sigue();
    }
  }
}
