part of 'polvora_viaje.dart';

/// La historia de la aventura. Solo textos y números: para añadir un combate o un encuentro, se añade una entrada aquí.
///
/// En las líneas, el primer dato es quién habla. Si esa persona ha caído, su línea no sale. Vacío es quien cuenta la historia.

enum Tipo { pelea, jefe, encuentro, hoguera, tienda }

typedef Linea = (String quien, String dice);

/// Algo que se puede contestar: qué, lo que se sabe antes y lo que pasa.
class Opcion {
  const Opcion(this.t, this.sub, this.hace);
  final String t, sub;
  final String Function(Viaje) hace;
}

class Parada {
  const Parada(this.tipo, this.nombre, this.lineas, {this.nueva, this.rival = const [], this.frase = '', this.cartuchos = const [], this.barriles = 0, this.terreno = Terreno.llano, this.ley, this.tren = false, this.alto = 6, this.opciones = const [], this.despues = const [], this.dura = false, this.si});
  final Tipo tipo;
  final String nombre, frase;
  final List<Linea> lineas, despues;

  /// Lo único nuevo de este combate.
  final Parte? nueva;
  final List<Ficha> rival;
  final List<Cartucho> cartuchos;
  final int barriles, alto;
  final Terreno terreno;
  final Ley? ley;
  final bool tren, dura;
  final List<Opcion> opciones;

  /// Cuándo sale. Sin nada, siempre.
  final bool Function(Viaje)? si;
  bool get pelea => tipo == Tipo.pelea || tipo == Tipo.jefe;
}

class Capitulo {
  const Capitulo(this.nombre, this.lugar, this.fuerza, this.pasos);
  final String nombre;
  final int lugar;

  /// Cuánto vale el rival por cada punto de tu banda.
  final double fuerza;

  /// En cada paso, una parada o dos a elegir.
  final List<List<Parada>> pasos;
}

const _p = Ficha.peon, _c = Ficha.caballo, _a = Ficha.alfil, _t = Ficha.torre, _d = Ficha.dama, _r = Ficha.rey;

String _une(Viaje v, Ficha f, String nombre, [List<Rasgo> rasgos = const []]) {
  v.recluta(f, nombre: nombre, rasgos: rasgos);
  return '$nombre se une a la banda.';
}

const _hoguera = Parada(Tipo.hoguera, 'Una hoguera', [('', 'Un fuego pequeño, un cazo y un rato sin que nadie intente mataros. Da para una cosa.')], opciones: [
  Opcion('Curar', 'Se quitan todas las cicatrices', _cura),
  Opcion('Entrenar', 'Quien más bajas lleva aprende algo', _entrena),
  Opcion('Contar historias', 'Tres monedas y buen rollo', _charla),
]);
String _cura(Viaje v) {
  for (final p in v.banda) {
    p.cicatriz = 0;
  }
  return 'Vendas, sopa y a dormir. Mañana, como nuevos.';
}

String _entrena(Viaje v) {
  final l = [for (final p in v.banda) if (v.opcionesDe(p).isNotEmpty) p]..sort((x, y) => y.bajas - x.bajas);
  if (l.isEmpty) return 'Ya no hay nada que enseñar aquí. Os reís un rato.';
  v.regalo = l.first.id;
  return '${l.first.nombre} repite el mismo golpe cien veces. A la ciento uno, algo hace clic.';
}

String _charla(Viaje v) {
  v.monedas += 3;
  v.marcas.add('historias');
  return v.vive('Bala') ? 'Bala se ríe por primera vez. Luego mira al suelo un rato largo.' : '${v.quien('Pipo')} cuenta lo del obispo y la cabra. Se caen tres monedas de tanto reír.';
}

const _tienda = Parada(Tipo.tienda, 'La trastienda', [('Tuerca', 'Vendo de todo menos esperanza. Esa se me acabó el martes.')]);

/// Quiénes sois al empezar.
const banda0 = [(_t, 'Ramona'), (_p, 'Curro'), (_p, 'Pipo')];

const prologo = <Linea>[
  ('', 'Cuando te comen, vas a la Caja. Es de madera, huele a cera y de ahí no sale nadie.'),
  ('Ramona', 'Trescientas partidas de torre, y el rey me cambia por un peón. Sin mirarme.'),
  ('Pipo', 'A mí me dijo «adelante, valiente». Una casilla duré.'),
  ('Curro', 'Callad. ¿Lo oís? Alguien se ha dejado la tapa abierta.'),
];

final capitulos = <Capitulo>[
  const Capitulo('La Caja', 3, .8, [
    [
      Parada(Tipo.pelea, 'Los que guardan la tapa', [
        ('', 'Dos peones vigilan la salida. Llevan tanto aquí que ya no recuerdan de qué color eran.'),
        ('Ramona', 'Aquí comer es apuñalar. Dejadlos sin nadie en pie y salimos.'),
      ], rival: [_p, _p], alto: 5, frase: 'De la Caja no sale nadie.', despues: [('Pipo', '¡Somos libres! Bueno. Más o menos.')]),
    ],
    [
      Parada(Tipo.pelea, 'El almacén', [
        ('', 'Barriles rojos con una calavera pintada. Alguien los ha puesto justo donde hay que pasar.'),
        ('Pipo', '¿Y si le doy a uno a ver qué pasa?'),
        ('Curro', 'Que no se te ocurra. Bueno, espera. Con ellos al lado, sí.'),
      ], nueva: Parte.barriles, barriles: 2, rival: [_p, _p, _c], alto: 5, frase: 'Ojito con las chispas.', despues: [('Ramona', 'Un barril no tiene amigos. Acordaos.')]),
    ],
    [
      Parada(Tipo.encuentro, 'Un caballo cojo', [
        ('', 'Un caballo se lame una pata detrás de una caja de dominó.'),
        ('Lola', 'Me dejaron en una esquina veinte turnos. ¡Veinte! Yo con esos no vuelvo.'),
      ], opciones: [Opcion('Vente', 'Un caballo se une a la banda', _lola)]),
      Parada(Tipo.encuentro, 'Un alfil que reza', [
        ('', 'Un alfil habla solo, de rodillas, en diagonal.'),
        ('Fermín', 'Rezaba por que viniera alguien. No he dicho que tuviera que ser gente con buena pinta.'),
      ], opciones: [Opcion('Vente', 'Un alfil se une a la banda', _fermin)]),
    ],
    [
      Parada(Tipo.pelea, 'La tapa cede', [
        ('', 'La madera cruje. Si os quedáis quietos mucho rato, se hunde.'),
        ('Curro', 'Las tablas agrietadas son las siguientes. No os quedéis encima.'),
      ], nueva: Parte.suelo, barriles: 1, rival: [_p, _p, _c, _a], frase: 'Abajo hay más sitio.', despues: [('', 'Una rendija. Aire frío. Y, muy lejos, música de palacio.')]),
    ],
    [
      _hoguera,
      Parada(Tipo.pelea, 'El atajo', [
        ('', 'Un hueco entre dos tablas. Huele a oro y a problemas.'),
        ('Pipo', 'Voto por el oro.'),
      ], barriles: 2, rival: [_p, _p, _c], dura: true, frase: 'Por aquí se paga.', despues: [('Pipo', '¿Veis? Siempre hay que votar por el oro.')]),
    ],
    [
      Parada(Tipo.jefe, 'Los Mellizos', [
        ('', 'Dos caballos cierran el paso, espalda con espalda.'),
        ('Los Mellizos', 'Donde cae uno, cae otro. ¿Y sabéis quién abrió la tapa? El mismo que os metió dentro.'),
      ], rival: [_p, _p, _c, _c], cartuchos: [Cartucho.perdigones], frase: 'Donde cae uno, cae otro.', despues: [
        ('Los Mellizos', 'Vuestro rey os vendió. Una torre y dos peones, a cambio de otra noche en el trono.'),
        ('Ramona', 'Repite eso.'),
        ('Los Mellizos', 'Preguntad en la cripta. Allí está el recibo.'),
      ]),
    ],
  ]),
  const Capitulo('La cripta', 1, .86, [
    [
      Parada(Tipo.pelea, 'La merienda de los muertos', [
        ('', 'Alguien deja fruta en las tumbas. Fruta dorada.'),
        ('Pipo', 'Una manzana. ¿A que me la como?'),
        ('Ramona', 'A ti ni agua. Trae.'),
      ], nueva: Parte.cosas, terreno: Terreno.feria, rival: [_p, _p, _p, _a], frase: 'Esa fruta tiene dueño.', despues: [('Curro', 'La de las lápidas es la fecha de hoy.'), ('Pipo', '¿En cuál?'), ('Curro', 'En todas.')]),
    ],
    [
      Parada(Tipo.encuentro, 'Bala', [
        ('', 'Una figura salta del techo y cae sin ruido. Lleva hábito, pero se mueve como un caballo.'),
        ('Bala', 'Conozco la cripta, la estación y la corte. Os llevo hasta el trono. No me preguntéis por qué.'),
        ('Ramona', 'Eso es justo lo que diría alguien a quien hay que preguntarle por qué.'),
      ], opciones: [
        Opcion('Fiarse de Bala', 'Un alfil que salta como un caballo', _bala),
        Opcion('Seguir sin Bala', 'Os da cuatro monedas, por las molestias', _sinBala),
      ]),
    ],
    [
      Parada(Tipo.pelea, 'El arsenal', [
        ('', 'Cajones forzados. Pistolas, una bazuca y una cesta de merienda.'),
        ('Curro', '¿Quién trae una cesta a una guerra?'),
      ], nueva: Parte.armas, rival: [_p, _p, _c, _t], barriles: 1, frase: 'Coged número.', despues: [('Pipo', 'La cesta era para la gente. Para taparla. ¡Qué maravilla!')]),
    ],
    [_tienda, _hoguera],
    [
      Parada(Tipo.pelea, 'Los que no descansan', [
        ('', 'Aquí nadie se muere del todo. Al caer, sueltan un hilo de luz.'),
        ('Bala', 'Respiradlo. Quien mata se queda con lo que la otra sabía hacer.'),
        ('Ramona', 'Quien mata se queda con el alma del otro. Lo he visto.'),
      ], nueva: Parte.almas, rival: [_p, _p, _c, _a, _t], frase: 'Ponte a la cola.', despues: [('', 'Detrás del último ataúd hay una mesa. Dos sillas. Una baraja a medias.')]),
    ],
    [
      Parada(Tipo.jefe, 'La Tuerta', [
        ('La Tuerta', 'Guardo un papel que os interesa. Venid a por él. No me hace falta moverme.'),
      ], rival: [_p, _p, _p, _a, _a, _t], cartuchos: [Cartucho.mira], barriles: 1, frase: 'No me hace falta moverme.', despues: [
        ('', 'El papel lleva dos firmas: la del rey de marfil y la del rey de medianoche.'),
        ('Curro', '«Guerra eterna. Se renueva cada noche. Se juega con lo que haya en el tablero».'),
        ('Ramona', 'No son enemigos. Son socios.'),
        ('Pipo', '¿Y nosotros qué somos?'),
        ('Ramona', 'Las fichas.'),
      ]),
    ],
  ]),
  const Capitulo('La estación', 2, .92, [
    [
      Parada(Tipo.pelea, 'Andén uno', [
        ('', 'El último tren a la corte sale a medianoche. Los de medianoche también lo saben.'),
        ('Ramona', 'Noto algo. Como si me hirviera la piedra. Cuando esto se llene, apartaos.'),
      ], nueva: Parte.poderes, rival: [_p, _p, _p, _c, _a, _t], frase: 'Billetes, por favor.', despues: [('Pipo', '¿Has visto eso? ¡Ha tirado abajo a toda la fila!'), ('Ramona', 'Trescientas partidas callándomelo.')]),
    ],
    [
      _tienda,
      Parada(Tipo.encuentro, 'La maquinista', [
        ('Rosario', 'Yo llevo carbón, no revoluciones. Pero odio llegar tarde, y los reyes siempre me hacen esperar.'),
      ], opciones: [
        Opcion('Que venga', 'Una torre se une a la banda', _rosario),
        Opcion('Que os cure', 'Se quitan todas las cicatrices', _cura),
      ]),
    ],
    [
      Parada(Tipo.pelea, 'La sala de espera', [
        ('', 'Una tragaperras al fondo. Encendida. Con cola.'),
        ('Pipo', 'Yo controlo. Una tirada y nos vamos.'),
        ('Curro', 'Eso dijo mi tío.'),
      ], nueva: Parte.maquina, terreno: Terreno.feria, rival: [_p, _p, _c, _a, _t], barriles: 1, frase: 'La casa siempre gana.', despues: [('Curro', 'Mi tío, por cierto, sigue ahí dentro.')]),
    ],
    [
      Parada(Tipo.encuentro, 'Falta alguien', [
        ('', 'Os despertáis y hay un saco vacío. Bala se ha ido, y se ha llevado el mapa.'),
        ('Ramona', 'Lo dije. No me gusta haberlo dicho, pero lo dije.'),
      ], opciones: [Opcion('Seguir', 'Os la encontraréis', _traicion)], si: _traiciona),
      Parada(Tipo.encuentro, 'Bala confiesa', [
        ('Bala', 'Me paga el rey. Cada noche le cuento dónde estáis. Hoy le he dicho que habíais vuelto a la Caja.'),
        ('Pipo', '¿Y eso por qué?'),
        ('Bala', 'Por lo del obispo y la cabra. Nadie me había contado nunca un chiste.'),
      ], opciones: [Opcion('Un sitio junto al fuego', 'Bala se queda, y aprende algo', _perdon)], si: _confiesa),
      Parada(Tipo.encuentro, 'Una sombra en el techo', [
        ('', 'Alguien os sigue desde la cripta. Salta de viga en viga y no hace ruido.'),
        ('Curro', 'Esa era la que se ofrecía a guiarnos. Menos mal.'),
      ], opciones: [Opcion('Seguir, con un ojo arriba', 'Tres monedas que se le caen del bolsillo', _sombra)], si: _sinElla),
    ],
    [
      Parada(Tipo.pelea, 'El taller', [
        ('', 'Un yunque, huesos, pólvora y hierro. De aquí salían las piezas nuevas para la guerra de cada noche.'),
        ('Ramona', 'Así que de aquí vengo. Pues ahora los hacemos nosotros.'),
      ], nueva: Parte.forja, tren: true, rival: [_p, _p, _p, _c, _a, _t], frase: 'De aquí salís y aquí volvéis.', despues: [('Curro', 'Cuidado con las vías. Lo del pito iba en serio.')]),
    ],
    [
      Parada(Tipo.jefe, 'El Tren', [
        ('El Tren', 'Próxima parada: el suelo.'),
        ('Pipo', '¿Es una torre o un tren?'),
        ('Curro', 'Es una torre que se ha venido arriba.'),
      ], rival: [_p, _p, _p, _c, _t, _t], cartuchos: [Cartucho.perforante], tren: true, frase: 'Próxima parada: el suelo.', despues: [
        ('', 'El vagón de primera va vacío. En la mesa, dos coronas de repuesto y una nota: «Mañana, lo de siempre».'),
      ]),
    ],
  ]),
  const Capitulo('La corte', 0, .96, [
    [_tienda, _hoguera],
    [
      Parada(Tipo.jefe, 'La Viuda', [
        ('La Viuda', 'Me vestí de negro para vuestro entierro. Sería una pena no estrenarlo.'),
        ('Ramona', 'Señora, ¿usted sabe con quién juega a las cartas su marido?'),
        ('La Viuda', 'Querida. Yo reparto.'),
      ], rival: [_p, _p, _p, _a, _t, _d], cartuchos: [Cartucho.matrioska], barriles: 1, frase: 'Me vestí de negro para tu entierro.', despues: [
        ('', 'Detrás de la cortina no hay sala de guerra. Hay una timba.'),
        ('', 'Dos reyes, uno de marfil y otro de medianoche, levantan la vista de las cartas. A la vez.'),
      ]),
    ],
    [
      Parada(Tipo.jefe, 'Los Dos Reyes', [
        ('Los Dos Reyes', '¿Ahora? Íbamos por la mano buena.'),
        ('Ramona', 'Majestad. Trescientas partidas. ¿Se acuerda de mí?'),
        ('Los Dos Reyes', 'Una torre. Hay dos por juego. Y las reglas, querida, las ponemos nosotros.'),
      ], nueva: Parte.leyes, ley: Ley.redondo, dura: true, rival: [_p, _p, _p, _r, _r, _t, _d], frase: 'Las reglas las ponemos nosotros.', despues: [
        ('', 'Las coronas ruedan por el suelo, chocan y se paran. Son de latón.'),
        ('Curro', 'Está ahí. El trono. Vacío.'),
        ('Pipo', '¿Y ahora qué hacemos?'),
      ]),
    ],
  ]),
];
String _lola(Viaje v) => _une(v, _c, 'Lola');
String _fermin(Viaje v) => _une(v, _a, 'Fermín');
String _rosario(Viaje v) => _une(v, _t, 'Rosario');
String _bala(Viaje v) => _une(v, _a, 'Bala', [Rasgo.jinete]);
String _sinBala(Viaje v) {
  v.monedas += 4;
  return '«Vosotros veréis.» Cuatro monedas en el suelo, y ya no está.';
}

bool _confiesa(Viaje v) => v.vive('Bala') && v.marcas.contains('historias');
bool _traiciona(Viaje v) => v.vive('Bala') && !v.marcas.contains('historias');
bool _sinElla(Viaje v) => !v.vive('Bala');
String _traicion(Viaje v) {
  final b = v.banda.firstWhere((p) => p.nombre == 'Bala');
  v.banda.remove(b);
  v.traidora = b;
  return 'En la pared, con tiza: «No era nada personal». Debajo, tachado: «Bueno, un poco».';
}

String _perdon(Viaje v) {
  v.regalo = v.banda.firstWhere((p) => p.nombre == 'Bala').id;
  return 'Le hacéis sitio. ${v.quien('Pipo')} empieza otra vez con lo de la cabra.';
}

String _sombra(Viaje v) {
  v.monedas += 3;
  return 'Una sombra pierde tres monedas. ${v.quien('Pipo')} dice que las ha «encontrado».';
}

/// Los dos finales.
const finales = [
  ('Sentarse en el trono', 'Alguien tendrá que mandar', [
    ('', 'Ramona se sienta. Cruje un poco. Queda bien.'),
    ('Ramona', 'Primera ley: aquí no se cambia a nadie por nadie.'),
    ('', 'A la mañana siguiente, un peón nuevo pregunta qué tiene que hacer. Ramona tarda un rato en contestar.'),
  ]),
  ('Volcar el tablero', 'Que no mande nadie', [
    ('', 'Empujáis entre todos. El tablero se levanta, se queda de canto un segundo eterno y cae.'),
    ('Pipo', '¿Y ahora a qué jugamos?'),
    ('', 'Nadie lo sabe. Es la mejor pregunta que habéis oído en trescientas partidas.'),
  ]),
  ('Volver a por los demás', 'Hay más Cajas. Lo pone en los papeles', [
    ('', 'Sacáis los cuatro papeles y los ponéis en el trono. Encajan. Es un mapa.'),
    ('Ramona', 'Cada tablero del mundo tiene su Caja. Y todas se abren igual: desde dentro.'),
    ('Curro', '¿Y quién va a ir a decírselo?'),
    ('', 'Nadie contesta. Os estáis atando ya los cordones.'),
  ]),
];

/// Los papeles perdidos: uno por cada tantos hallazgos. Con los cuatro se abre el tercer final.
const papeles = [
  (3, 'Una lista de la compra', 'Cera, dos barriles, un kilo de clavos para la tapa. Abajo, otra letra: «Los clavos, por dentro no».'),
  (6, 'Una carta sin enviar', '«Querido hermano: aquí también nos guardan en una caja. La nuestra es de lata. ¿La tuya tiene ventana?»'),
  (9, 'Un recibo', '«Recibí: treinta y dos piezas. Devueltas: treinta y una». La que falta es una torre.'),
  (12, 'Medio mapa', 'Cientos de cuadrados pequeños, cada uno con su candado dibujado. En uno pone «vosotros». Los demás están llenos.'),
];

/// Qué fue de cada cual.
const destinos = ['Puso una mercería. Va fatal, y le encanta.', 'Da clases de saltar. En cualquier dirección.', 'Se compró una casa con todas las casillas del mismo color.', 'Sigue buscando a quien se quedó dentro de la tragaperras.', 'Escribe un libro. Va por la portada.', 'Cuida el almacén. Ya casi no explota.', 'Duerme hasta tarde. Se lo ha ganado.', 'Toca la trompeta. Los vecinos han pedido que vuelva la guerra.', 'Pasea en diagonal, por costumbre.', 'Aprendió a jugar a las damas. Dice que es más tranquilo.'];
