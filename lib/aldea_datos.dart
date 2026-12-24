/// Lo que se puede cambiar de Empalizada sin tocar el motor: oficios, leyes, edificios, inventos y armas.
library;

import 'dart:math';

/// `rinde` es lo que saca una persona normal en una jornada de diez horas.
enum Oficio {
  cazador('Caza', 'Trae carne. Sale al bosque, y el bosque se vacía', 5.6),
  pescador('Pesca', 'Trae pescado del lago. Menos, pero siempre', 4.4),
  carnicero('Carnicería', 'Aprovecha más la carne y evita que se pudra', 1),
  lenador('Leña', 'Madera para el fuego y para construir', 10),
  constructor('Construcción', 'Levanta edificios y repara la empalizada', 10),
  herrero('Herrería', 'Convierte el hierro en armas', .7),
  guardia('Guardia', 'Defiende el muro. Y a ti, si hace falta', 1),
  sanador('Sanidad', 'Cura heridas y enfermedades', 1),
  educador('Educación', 'Los niños aprenden y las familias respiran', 1),
  inventor('Investigación', 'Descubre cosas. No siempre lo que esperas', 2),
  explorador('Exploración', 'Trae hierro y medicinas de las ruinas. Arriesga la vida', 1),
  hogar('Hogar', 'Cocina, cuida y mantiene en pie a los demás', 1),
  cantero('Cantera', 'Pica piedra al pie del cerro. A veces sale hierro', 6);

  const Oficio(this.nombre, this.texto, this.rinde);
  final String nombre, texto;
  final double rinde;
}

/// En qué se va el esfuerzo de la aldea. Es lo que decide quien gobierna; quién hace qué, lo decide la gente.
/// `parte` es la porción que se lleva cada uno cuando todo está en «normal».
enum Sector {
  comida('Comida', 'Caza, pesca y carnicería', .37),
  calor('Leña', 'Para el fuego y para construir', .17),
  obras('Obras', 'Cantera, casas y muro', .13),
  defensa('Defensa', 'Guardia y armas', .18),
  cuidados('Cuidados', 'Sanidad, cocina y ánimo', .08),
  saber('Saber', 'Inventos, escuela y exploración', .1);

  const Sector(this.nombre, this.texto, this.parte);
  final String nombre, texto;
  final double parte;
}

/// Cuánto se aprieta en cada sector, y por cuánto multiplica su porción.
const esfuerzos = [('Nada', 0.0), ('Poco', .5), ('Normal', 1.0), ('Mucho', 1.7), ('Todo', 2.7)];

/// Días de leña que nadie puede gastar en construir.
const reservas = [0, 2, 4, 7];

/// Lo que llega a ser la aldea. `desde` son puntos de desarrollo: casas, sus pisos y el muro.
enum Etapa {
  campamento('Campamento', 'Tiendas, una hoguera y frío', 0),
  aldea('Aldea', 'Las primeras casas de verdad', 12),
  pueblo('Pueblo', 'Dos pisos, calles y oficios', 20),
  villa('Villa', 'Piedra, tejas y un muro que impone', 31);

  const Etapa(this.nombre, this.texto, this.desde);
  final String nombre, texto;
  final int desde;
}

/// Una forma de hacer las cosas. Los tres números dicen cuánto gusta a quien valora la libertad, la igualdad y el orden.
class Opcion {
  const Opcion(this.nombre, this.texto, this.libertad, this.igualdad, this.orden, [this.costumbre = '']);

  /// `costumbre` es cómo se cuenta cuando ya nadie recuerda haberlo hecho de otra manera.
  final String nombre, texto, costumbre;
  final double libertad, igualdad, orden;
}

enum Gobierno {
  democracia(Opcion('Democracia', 'La asamblea vota cada ley y cada doce días hay elecciones. Sabes lo que piensa la gente, porque te lo dice.', .6, .2, -.1)),
  dictadura(Opcion('Dictadura', 'Mandas y se hace. Nadie te vota, pero nadie te dice la verdad: el apoyo que ves incluye el miedo.', -.8, -.1, .4)),
  comunismo(Opcion('Comunismo', 'Todo es de todos. Cada oficio manda a una persona al consejo, y el consejo vota. Hay un plan que cumplir, y miedo a decirte que no se cumple.', -.35, .9, .1));

  const Gobierno(this.o);
  final Opcion o;
}

enum Ley {
  raciones('Raciones', [
    Opcion('Por igual', 'Todo el mundo come lo mismo', 0, .7, 0, 'comer todo el mundo lo mismo'),
    Opcion('Según trabajo', 'Primero, quien trabaja. Luego, el resto', .1, -.4, .3, 'que coma antes quien trabaja'),
    Opcion('La guardia primero', 'Quien defiende el muro no pasa hambre', 0, -.6, .5, 'que la guardia coma primero'),
  ]),
  jornada('Jornada', [
    Opcion('Ocho horas', 'Se produce menos y se vive mejor', .5, .1, -.1, 'dejar las herramientas a media tarde'),
    Opcion('Diez horas', 'Lo normal', 0, 0, 0, 'trabajar mientras hay luz'),
    Opcion('Trece horas', 'Se produce más. Se enferma más', -.7, -.1, .2, 'trabajar hasta caer'),
  ], alEmpezar: 1),
  puertas('Forasteros', [
    Opcion('Bienvenidos', 'La norma es abrir a quien lo pida', .4, .4, -.6, 'abrir la puerta a quien llama'),
    Opcion('Cuarentena', 'La norma es esperar tres días aparte', 0, .1, .3, 'esperar tres días aparte antes de entrar'),
    Opcion('Cerradas', 'La norma es no abrir a nadie', -.2, -.3, .3, 'no abrir la puerta a nadie'),
  ], alEmpezar: 1),
  bienes('Propiedad', [
    Opcion('Todo es común', 'Nadie tiene más que nadie. Esforzarse no renta', -.3, .8, 0, 'que todo sea de todo el mundo'),
    Opcion('Cada cual lo suyo', 'Se trabaja con más ganas. Crecen la envidia y los robos', .5, -.5, 0, 'que cada cual tenga lo suyo'),
  ]),
  toque('Toque de queda', [
    Opcion('No hay', 'Las noches son de quien las quiera', .2, 0, -.1, 'alargar las noches junto al fuego'),
    Opcion('A las ocho', 'Menos robos y contagios. Menos vida', -.6, 0, .6, 'estar en casa a las ocho'),
  ]),
  reunion('Reuniones', [
    Opcion('Libres', 'Se habla, se discute y se protesta', .4, 0, -.1, 'hablar de todo sin bajar la voz'),
    Opcion('Prohibidas', 'Cuesta más organizarse contra ti', -.9, 0, .3, 'callarse cuando hay más de tres personas'),
  ]),
  castigo('Justicia', [
    Opcion('Mediar', 'La norma es perdonar y hablar', .3, .1, -.3, 'arreglar las cosas hablando'),
    Opcion('Encierro', 'La norma son tres días sin salir', -.1, 0, .4, 'encerrar a quien roba'),
    Opcion('Destierro', 'La norma es echar a quien roba', -.5, -.2, .5, 'echar a quien roba'),
  ], alEmpezar: 1),
  menores('Menores', [
    Opcion('A la escuela', 'Hoy no producen. Mañana, sí', .1, .4, .1, 'que los pequeños estudien'),
    Opcion('A trabajar', 'Manos pequeñas, pero manos', -.5, -.3, 0, 'que los pequeños trabajen'),
  ]),
  pregon('Noticias', [
    Opcion('De boca en boca', 'Cada cual se entera por su gente, y cada cual lo cuenta a su manera', 0, 0, 0, 'enterarse de las cosas en los corrillos'),
    Opcion('Contarlo todo', 'Al mediodía se cuenta en la plaza, bueno y malo. La gente se fía más de ti', .4, .2, -.1, 'contarlo todo en la plaza'),
    Opcion('Tu versión', 'Se cuenta lo que te conviene. Quien lo vio de otra manera deja de creerte', -.6, 0, .3, 'creer lo que se cuenta desde arriba'),
  ]),
  ensenanza('El saber', [
    Opcion('Cada cual', 'Se aprende mirando, y de quien te aprecia', 0, 0, 0, 'aprender mirando'),
    Opcion('Hay que enseñar', 'Todo el mundo cuenta sus trucos. Quien enseña rinde un poco menos', -.1, .4, .2, 'enseñar lo que se sabe'),
    Opcion('Secreto de oficio', 'Quien más sabe rinde más, pero no lo cuenta', .3, -.4, 0, 'guardarse los trucos del oficio'),
  ]),
  informantes('Informantes', [
    Opcion('No', 'Te enteras de lo que quieran contarte', 0, 0, 0),
    Opcion('Sí', 'Sabes lo que se piensa de verdad. Nadie se fía de nadie', -.8, 0, .2),
  ], soloDictadura: true);

  const Ley(this.nombre, this.opciones, {this.alEmpezar = 0, this.soloDictadura = false});
  final String nombre;
  final List<Opcion> opciones;
  final int alEmpezar;
  final bool soloDictadura;
}

/// Las facciones que pueden nacer. Los números, como en `Opcion`: qué defienden. `ayuda` es lo que aportan sentadas a tu lado.
enum Bando {
  libres('Voz Libre', 'Quieren menos normas y decidir entre todos', 'Se investiga un 25 % más rápido', 0xFF2F8C86, 1, 0, -.3),
  iguales('Olla Común', 'Quieren que nadie tenga más que nadie', 'Se gasta un 8 % menos de comida', 0xFFC62F3B, 0, 1, 0),
  firmes('Mano Firme', 'Quieren normas claras, castigo y un muro fuerte', 'La guardia acierta un 20 % más', 0xFF26304F, -.4, 0, 1),
  callados('Los del Silencio', 'Creen que los muertos son un castigo', 'El miedo se pasa el doble de rápido', 0xFF7D62A8, -.3, .1, .4);

  const Bando(this.nombre, this.texto, this.ayuda, this.color, this.libertad, this.igualdad, this.orden);
  final String nombre, texto, ayuda;
  final int color;
  final double libertad, igualdad, orden;
  Bando get contrario => switch (this) { libres => firmes, firmes => libres, iguales => firmes, callados => libres };
}

/// Lo duro que viene el invierno. `fuerza` multiplica muertos, ventiscas, ratas y lo pronto que la gente se acostumbra a lo bueno.
enum Invierno {
  suave('Suave', 'Para aprender. Pocos muertos y gente paciente', .65),
  duro('Duro', 'Ventiscas, ratas y gente que se acostumbra a vivir bien y quiere más', 1.08),
  cruel('Cruel', 'Pocas aldeas llegan a la primavera', 1.45);

  const Invierno(this.nombre, this.texto, this.fuerza);
  final String nombre, texto;
  final double fuerza;
}

/// Clases de muertos: vida, paso y lo que muerden el muro.
enum Muerto {
  normal(3, .5, 1),
  corredor(2, 1, .8),
  bruto(10, .35, 4),

  /// De otra aldea. No muerde: roba y huye.
  saqueador(4, .6, 3),

  /// Su grito hace correr a quienes tiene cerca.
  chillon(3, .5, .6),

  /// Revienta contra el muro, o donde lo tumbes, y se lleva por delante lo que haya alrededor.
  hinchado(5, .38, 0),

  /// Pasa por debajo del muro y sale dentro.
  topo(4, .55, 0),

  /// Uno, en las hordas de los días 14, 28 y 35. Cada plaga tiene el suyo.
  jefe(46, .34, 9);

  const Muerto(this.vida, this.paso, this.muro);
  final double vida, paso, muro;
}

/// Lo que sale del bosque en esta partida. `uno` y `varios`, para contarlo; `mania`, lo que hace distinta a cada plaga.
/// `vida`, `paso` y `cuantos` multiplican lo de `Muerto`. `reparto` dice qué parte de la horda es de cada clase, y desde qué día.
enum Plaga {
  muertos('Los muertos', 'un muerto', 'muertos', 'Uno de cada cuatro se vuelve a levantar', 'El Enterrador', 'Pone en pie a quien cae cerca', 1, 1, 1, {
    Muerto.corredor: (.18, 10), Muerto.bruto: (.1, 17), Muerto.chillon: (.08, 13), Muerto.hinchado: (.05, 20), //
  }),
  setas('Los enmohecidos', 'un enmohecido', 'enmohecidos', 'Van despacio y cuestan más. Al caer sueltan esporas que dan fiebre. El fuego les hace el doble', 'La Seta Madre', 'Cura a quienes lleva alrededor', 1.35, .85, .9, {
    Muerto.hinchado: (.16, 13), Muerto.bruto: (.12, 17), Muerto.chillon: (.05, 20), //
  }),
  bichos('Los bichos', 'un bicho', 'bichos', 'Son más, corren más y aguantan menos. Si entran, van a por la despensa', 'La Reina', 'Pone crías sin parar', .72, 1.2, 1.35, {
    Muerto.corredor: (.25, 7), Muerto.topo: (.1, 13), Muerto.chillon: (.05, 20), Muerto.bruto: (.05, 24), //
  });

  const Plaga(this.nombre, this.uno, this.varios, this.mania, this.jefe, this.jefeHace, this.vida, this.paso, this.cuantos, this.reparto);
  final String nombre, uno, varios, mania, jefe, jefeHace;
  final double vida, paso, cuantos;
  final Map<Muerto, (double, int)> reparto;
}

/// Lo que se puede mandar en mitad de un ataque. `tarda` son los pasos hasta poder repetirlo.
enum Orden {
  bandera('Bandera', 'La guardia y quien pelea acuden aquí. Gratis, y se mueve cuando quieras', 0),
  fuego('Fuego', 'Brea ardiendo donde señales. Quema a quien la pise, también a los tuyos', 14),
  campana('Campana', 'Todo minion adulto pelea durante tres horas. Mañana estarán de peor humor y con más miedo', 132);

  const Orden(this.nombre, this.texto, this.tarda);
  final String nombre, texto;
  final int tarda;
}

enum Edificio {
  hoguera('Hoguera', 'El centro de todo', 4, 3),
  almacen('Almacén', 'Aquí se guarda todo. Sin él, la comida se estropea', 14, 14, crece: ['Granero', 'Silo de piedra']),
  tienda('Tienda', 'Techo para cuatro', 14, 10, camas: [4]),
  cabana('Cabaña', 'Techo caliente para seis', 34, 26, camas: [6, 8, 12], crece: ['Casa de dos pisos', 'Casona de piedra']),
  taller('Taller', 'La herrería y la investigación rinden el doble', 30, 24, crece: ['Taller con fragua', 'Fábrica']),
  enfermeria('Enfermería', 'Se cura antes y se contagia menos', 26, 20, crece: ['Casa de salud', 'Hospital']),
  escuela('Escuela', 'Los menores aprenden casi el doble', 26, 20, crece: ['Escuela grande', 'Academia']),
  torre('Torre', 'La guardia alcanza más lejos', 30, 24, crece: ['Torre reforzada', 'Torreón']),
  huerto('Huerto', 'Comida cada día, sin salir. Hace falta el invernadero', 24, 22, crece: ['Huerto grande', 'Jardín de cristal']),
  calabozo('Calabozo', 'Impone respeto. Y miedo', 20, 16);

  const Edificio(this.nombre, this.texto, this.madera, this.obra, {this.camas = const [], this.crece = const []});
  final String nombre, texto;
  final int madera, obra;

  /// Cuánta gente duerme dentro, por nivel, y cómo se llama cuando crece.
  final List<int> camas;
  final List<String> crece;
  String nombreEn(int nivel) => nivel < 2 ? nombre : crece[nivel - 2];

  /// Lo que cuesta llegar a un nivel: madera, piedra y trabajo.
  (int, int, double) cuesta(int nivel) => switch (nivel) { 1 => (madera, 0, obra.toDouble()), 2 => (max(14, madera ~/ 2), 12, max(16, obra) * .9), _ => (max(16, madera ~/ 1.8), 26, max(20, obra) * 1.1) };
}

/// Con qué se pelea, de peor a mejor: daño y alcance en casillas.
enum Arma {
  palo('Palos y piedras', .8, 1.4, 0),
  cuchillo('Cuchillos', 1.2, 1.3, 1),
  lanza('Lanzas', 1.4, 2.2, 1),
  hacha('Hachas', 1.9, 1.5, 2),
  arco('Arcos', 1.5, 6, 1),
  ballesta('Ballestas', 2.3, 7, 2),
  mosquete('Mosquetes', 4, 8, 3);

  const Arma(this.nombre, this.dano, this.alcance, this.hierro);
  final String nombre;
  final double dano, alcance;
  final int hierro;
}

enum Rama { defensa, comida, salud, vida }

/// Nadie elige qué se descubre: solo hacia dónde se mira. Sale uno al azar de los que ya son posibles.
enum Invento {
  cuchillos('Cuchillos', 'Hojas de hierro atadas a un mango', Rama.defensa, 5, arma: Arma.cuchillo),
  lanzas('Lanzas', 'Se pelea sin que te toquen', Rama.defensa, 5, arma: Arma.lanza),
  arcos('Arcos', 'La guardia dispara desde el muro. La caza rinde más', Rama.defensa, 9, tras: [lanzas], arma: Arma.arco),
  hachas('Hachas', 'Para la leña y para lo otro', Rama.defensa, 8, tras: [cuchillos], arma: Arma.hacha),
  murallas('Troncos dobles', 'Un segundo muro de troncos, con pasarela. Aguanta el doble', Rama.defensa, 10),
  ballestas('Ballestas', 'Más lejos y más fuerte que un arco', Rama.defensa, 16, tras: [arcos, hachas], arma: Arma.ballesta),
  polvora('Pólvora', 'Nada volverá a ser igual', Rama.defensa, 24, tras: [ballestas], arma: Arma.mosquete),
  trampas('Trampas', 'El bosque caza por ti', Rama.comida, 6),
  redes('Redes', 'Se pesca más con las mismas manos', Rama.comida, 6),
  barca('Barca', 'El lago entero, no solo la orilla', Rama.comida, 11, tras: [redes]),
  ahumado('Ahumado', 'La carne dura semanas', Rama.comida, 7),
  invernadero('Invernadero', 'Se puede cultivar en plena nieve. Permite el huerto', Rama.comida, 13),
  infusiones('Infusiones', 'Las hierbas hacen de medicina', Rama.salud, 6),
  jabon('Jabón', 'La mitad de contagios', Rama.salud, 8),
  cirugia('Cirugía', 'Una mordedura ya no siempre es una condena', Rama.salud, 15, tras: [jabon]),
  estufas('Estufas', 'La mitad de leña para el mismo calor', Rama.vida, 8),
  imprenta('Imprenta', 'La escuela y la investigación avanzan más', Rama.vida, 12),
  musica('Instrumentos', 'Por la noche hay canciones', Rama.vida, 7),
  sierra('Serrería', 'Tablas y vigas de verdad. Las casas pueden tener dos pisos', Rama.vida, 5),
  mortero('Mortero', 'Piedra sobre piedra. Casas de tres pisos y, con troncos dobles, muralla', Rama.vida, 9, tras: [sierra]);

  const Invento(this.nombre, this.texto, this.rama, this.saber, {this.tras = const [], this.arma});
  final String nombre, texto;
  final Rama rama;
  final double saber;

  /// Hacen falta todos estos antes.
  final List<Invento> tras;
  final Arma? arma;
}

/// Cómo es alguien. Cambia lo que siente, lo que recuerda y lo que hace.
enum Rasgo {
  valiente('Valiente'),
  miedoso('Asustadizo'),
  generoso('Generoso'),
  envidioso('Envidioso'),
  trabajador('Incansable'),
  vago('Tranquilo'),
  leal('Leal'),
  rebelde('Rebelde'),
  rencoroso('No olvida'),
  alegre('Alegre'),
  grunon('Gruñón'),
  curioso('Curioso');

  const Rasgo(this.nombre);
  final String nombre;
}

const nombresAldea = [
  'Abril', 'Adrián', 'Alma', 'Amaia', 'Aitor', 'Bruno', 'Candela', 'Carmen', 'Darío', 'Diego', 'Elena', 'Elías', 'Emma', 'Gael', 'Gala', 'Greta', 'Hugo', 'Inés', 'Iker', 'Irene', 'Iván', 'Jana', 'Jorge', 'Julia', 'Lara', 'León', 'Lola', 'Lucas', //
  'Manuela', 'Marcos', 'Marta', 'Mateo', 'Mina', 'Nadia', 'Nico', 'Nora', 'Olivia', 'Omar', 'Óscar', 'Paula', 'Pilar', 'Ramón', 'Rita', 'Rocío', 'Samuel', 'Sara', 'Simón', 'Sofía', 'Teo', 'Tomás', 'Uxía', 'Valeria', 'Vera', 'Víctor', 'Yago', 'Zoe',
];

/// A quién le puede salir barba en el retrato. Un nombre nuevo que no esté aquí, simplemente, va sin ella.
const nombresConBarba = {
  'Adrián', 'Aitor', 'Bruno', 'Darío', 'Diego', 'Elías', 'Gael', 'Hugo', 'Iker', 'Iván', 'Jorge', 'León', 'Lucas', 'Marcos', 'Mateo', 'Nico', 'Omar', 'Óscar', 'Ramón', 'Samuel', 'Simón', 'Teo', 'Tomás', 'Víctor', 'Yago', //
  'Ulises', 'Evaristo', 'Lisandro', 'Anselmo', 'Casimiro', //
  'Cosme', 'Fermín', 'Gonzalo', 'Isidro', 'Lorenzo', 'Néstor', 'Paco', 'Quino', 'Saturnino', 'Urbano', 'Wenceslao', 'Zacarías', 'Anacleto', 'Crispín', 'Efrén',
};

/// Lo que se planta en las puertas y dispara. Vale con saber uno de los inventos de `tras`. `radio` es a cuánto alcanza el golpe y `cada`, los pasos entre disparos.
enum Maquina {
  catapulta('Catapulta', 'Lanza piedras a varios a la vez. No gasta nada', [Invento.hachas, Invento.murallas], 20, 0, 13, 1.6, 2.4, 6),
  escorpion('Ballesta gigante', 'Un virote que tumba a los más grandes. Gasta madera', [Invento.ballestas], 24, 2, 15, 8, .6, 4),
  canon('Cañón', 'Barre media horda. Gasta hierro, y alguna vez revienta', [Invento.polvora], 20, 5, 17, 6, 3.2, 6);

  const Maquina(this.nombre, this.texto, this.tras, this.madera, this.hierro, this.alcance, this.dano, this.radio, this.cada);
  final String nombre, texto;
  final List<Invento> tras;
  final int madera, hierro, cada;
  final double alcance, dano, radio;
}

/// Sitios a los que ir a buscar cosas. `dias` es solo la ida; `peligro`, de 0 a 1.
enum Sitio {
  barrio('Barrio en ruinas', 'Casas vacías, o casi', 1, .2, {'madera': 34, 'hierro': 6}),
  granja('Granja helada', 'Queda grano bajo la nieve', 1, .22, {'comida': 64}),
  hospital('Hospital', 'Medicinas, y quienes no llegaron a salir', 2, .38, {'medicina': 14}),
  biblioteca('Biblioteca', 'Alguien escribió cómo se hacían las cosas', 2, .28, {'saber': 22}),
  cuartel('Cuartel', 'Hierro de sobra y mala gente cerca', 2, .45, {'hierro': 18}),
  isla('Isla de las focas', 'Solo se llega en barco. Hay comida para semanas', 2, .16, {'comida': 95}, agua: true),
  faro('Faro', 'De noche todavía se enciende. Solo se llega en barco', 2, .3, {'hierro': 9, 'medicina': 8}, agua: true);

  const Sitio(this.nombre, this.texto, this.dias, this.peligro, this.botin, {this.agua = false});
  final String nombre, texto;
  final int dias;
  String get conArticulo => '${const {granja, biblioteca, isla}.contains(this) ? 'la' : 'el'} ${nombre.toLowerCase()}';
  final double peligro;
  final Map<String, double> botin;
  final bool agua;
}

/// En qué se viaja y cuánto carga cada persona. Solo hay uno de cada.
enum Viaje {
  pie('A pie', 10),
  trineo('En trineo', 18),
  barco('En barco', 26);

  const Viaje(this.nombre, this.carga);
  final String nombre;
  final double carga;
}

/// A qué se va.
enum Mision {
  buscar('Buscar cosas', ''),
  comerciar('Comerciar', 'Lleváis lo que les falta y traéis lo que les sobra'),
  alianza('Proponer una alianza', 'Si aceptan, os ayudarán con las hordas. Y esperarán lo mismo'),
  saquear('Saquear', 'Por la fuerza. Las demás aldeas se enterarán');

  const Mision(this.nombre, this.texto);
  final String nombre, texto;
}

const nombresVecinas = ['Puerto Ceniza', 'Valdehielo', 'La Cantera', 'Los Molinos', 'Santa Brasa', 'Tres Chimeneas', 'Aguanegra', 'Cerro Alto', 'Villa Escarcha', 'El Vado'];
const nombresLideres = ['Brunilda', 'Ulises', 'Samira', 'Evaristo', 'Odile', 'Lisandro', 'Ingrid', 'Anselmo', 'Yara', 'Casimiro'];

/// Cómo se nombra cada cosa al contarla.
const cosas = {'comida': 'raciones', 'madera': 'de madera', 'hierro': 'de hierro', 'medicina': 'medicinas', 'saber': 'de saber'};
