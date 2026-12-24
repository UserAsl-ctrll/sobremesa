part of 'aldea_reglas.dart';

/// Encuentros sueltos: doce, y como mucho cuatro por partida. Cada uno plantea una decisión y no vuelve a salir.
///
/// Son `Capitulo` sin encargo, con las mismas herramientas que la historia. `{q}` es quien lo protagoniza.
const _maxSueltos = 4;

extension Sueltos on Aldea {
  /// Alguna mañana tranquila, uno que venga a cuento.
  Asunto? _suelto() {
    if (_pista('sueltos') >= _maxSueltos || diaInv < 5 || verde || !_pasa(.2)) return null;
    final l = [for (final e in _sueltos.entries) if (!pistas.containsKey('s_${e.key}') && (e.value.si?.call(this) ?? true)) e];
    final gentes = [for (final p in adultos) if (p.preso == 0 && p.mordida < 0) p];
    if (l.isEmpty || gentes.isEmpty) return null;
    final MapEntry(key: id, value: c) = _uno(l);
    final q = _uno(gentes);
    pistas['q'] = q.id;
    _apunta('sueltos');
    _apunta('s_$id');
    return Asunto('suelto_$id', c.titulo, _cuento(c.texto(this)), [for (final d in c.decisiones) (_cuento(d.texto), _cuento(d.sub))], quien: q.id);
  }

  String _respondeSuelto(Asunto a, int i) => _cuento(_sueltos[a.tipo.substring(7)]!.decisiones[i].haz(this));

  void _aQ(String t, {double apoyo = 0, double animo = 0, double salud = 0}) {
    final q = todos.where((p) => p.id == pistas['q']).firstOrNull;
    if (q == null) return;
    recuerda(q, t, apoyo: apoyo, animo: animo);
    q.salud = (q.salud + salud).clamp(5, 100);
    _globo(q, apoyo + animo + salud >= 0 ? 'bien' : 'mal', 5);
  }
}

final _sueltos = <String, Capitulo>{
  'puertas': Capitulo('Vende puertas', (_) => 'Hay alguien en el camino con un trineo lleno de puertas. Solo puertas. Dice que con quince se hace un muro, y con una, un recuerdo.', [
    Decision('Comprarle quince', 'Cuesta 12 raciones. Quince tramos quedan dobles', (a) {
      if (!a._paga('comida', 12)) return 'No tenéis doce raciones. Te regala un pomo.';
      var n = 15;
      for (final t in a.muro) {
        if (t.nivel == 1 && n-- > 0) {
          t
            ..nivel = 2
            ..vida = 1;
        }
      }
      return 'Queda un muro con quince mirillas. La guardia, encantada.';
    }),
    Decision('Comprar una, bonita', 'Cuesta 3 raciones. Sube el ánimo', (a) {
      if (!a._paga('comida', 3)) return 'Ni para una puerta tenéis. Se va con pena.';
      a._todos('La puerta verde de la plaza', animo: 6);
      return 'La ponéis en mitad de la plaza, sin pared. La gente la cruza y se siente mejor.';
    }),
    Decision('Preguntar de dónde las saca', 'Se aprende algo', (a) {
      a.saber += 8;
      return '«De casas sin nadie.» Se hace un silencio. Te apunta en un papel dónde quedan los clavos.';
    }),
  ], prudente: 2),
  'oso': Capitulo('Un oso en el almacén', (_) => '{q} ha ido a por harina y ha vuelto sin harina. Hay un oso dormido encima de los sacos. Ronca. Ha debido de entrar a última hora, como todo el mundo.', [
    Decision('Dejarle dormir', 'Se comerá 12 raciones y se irá', (a) {
      a.comida = max(0, a.comida - 12);
      a._todos('El oso del almacén', animo: 6);
      return 'Se marcha a los dos días. Deja la puerta cerrada, que es más de lo que hacen algunos.';
    }),
    Decision('Cazarlo', '35 raciones. {q} puede salir mal', (a) {
      a.comida += 35;
      final mal = a._pasa(.5);
      a._aQ('Se las vio con un oso', animo: mal ? -4 : 8, salud: mal ? -45 : 0);
      return mal ? 'El oso se despierta a medias. {q}, del todo. Hay carne y hay que coser.' : '{q} lo hace en silencio. Luego le pide perdón al oso.';
    }),
    Decision('Sacarlo con pescado', 'Cuesta 5 raciones. Rondará el muro, y la próxima horda traerá un 20 % menos', (a) {
      a.comida = max(0, a.comida - 5);
      a._apunta('menos', 20);
      return 'Sigue el rastro de peces hasta el bosque. Desde esa noche, allí hay alguien más con hambre.';
    }),
  ], si: (a) => a.hay(Edificio.almacen)),
  'apuesta': Capitulo('Doce huevos', (_) => '{q} dice que puede talar un árbol más deprisa de lo que el resto se come doce huevos. Ya hay huevos, hay árbol y hay gente mirando.', [
    Decision('Apostar por {q}', 'O ganáis 18 de madera, o 8 raciones menos', (a) {
      if (a._pasa(.55)) {
        a.madera += 18;
        a._aQ('Ganó la apuesta de los huevos', animo: 12, apoyo: 6);
        return 'Cae el árbol. Aplausos. Alguien tiene once huevos dentro y ninguna gana de aplaudir.';
      }
      a.comida = max(0, a.comida - 8);
      a._aQ('Perdió contra doce huevos', animo: -4);
      return 'El árbol sigue de pie. Los huevos, no. {q} dice que estaban pequeños.';
    }),
    Decision('Que compitan todos', 'Se pierde media tarde. Sube mucho el ánimo', (a) {
      a.madera = max(0, a.madera - 5);
      a._todos('La tarde de los huevos', animo: 10);
      return 'No gana nadie. Se declara fiesta local.';
    }),
    Decision('Todo el mundo a trabajar', '10 de madera. Nadie se ríe', (a) {
      a.madera += 10;
      a._todos('Se acabó la apuesta antes de empezar', animo: -3);
      return 'Se tala el árbol, en silencio y con hambre.';
    }),
  ], prudente: 1),
  'globo': Capitulo('Alguien en un globo', (_) => 'Pasa un globo a la altura de las chimeneas. Se asoma una persona muy educada. Pregunta si por aquí queda algo de país, y si tenéis leña.', [
    Decision('Darle leña', 'Cuesta 10 de madera. Dirá qué se ve desde arriba', (a) {
      if (!a._paga('madera', 10)) return 'No hay diez de madera. Dice que no pasa nada, bajando.';
      a.saber += 14;
      for (final v in a.vecinas) {
        v.conocida = true;
      }
      a._apunta('menos', 20);
      return 'Os dibuja el valle entero, con vecinos y con lo que se acerca. La letra es preciosa.';
    }),
    Decision('Pedirle que baje', 'Un minion más, y 6 de hierro del ancla', (a) {
      a.hierro += 6;
      final n = a._llegan(1, 'Bajó del globo porque se lo pedisteis');
      return n == 0 ? 'No tenéis sitio. Os deja el ancla, que pesaba.' : 'Baja. «Qué bien se está abajo», dice. No había tenido con quién comentarlo.';
    }),
    Decision('Saludar', 'Es gratis', (a) {
      a._todos('El globo', animo: 5);
      return 'Saluda toda la aldea. Desde arriba saluda a cada cual, por turno, hasta que se pierde de vista.';
    }),
  ]),
  'estatua': Capitulo('Te han hecho una estatua', (a) => 'De nieve. En la plaza. {q} ha tardado toda la noche. ${a.apoyo > 50 ? 'Se te parece, sobre todo en lo cansado.' : 'La nariz es una zanahoria enorme, y no parece casualidad.'}', [
    Decision('Poneros un sombrero igual', 'Se fiarán más de ti', (a) {
      a._todos('Te pusiste al lado de tu estatua', apoyo: 5, animo: 4);
      return 'Os hacen un dibujo. Nadie acierta cuál es cuál.';
    }),
    Decision('Sacarla fuera del muro', 'La próxima horda se entretendrá con ella: un 25 % menos', (a) {
      a._apunta('menos', 25);
      a._aQ('Pusiste su estatua de cebo', apoyo: -4);
      return 'Amanece con mordiscos en la zanahoria. Te representa.';
    }),
    Decision('Que haga una de cada minion', 'Sube el ánimo. {q} no trabajará hoy', (a) {
      a._todos('Una estatua para cada cual', animo: 7);
      a._aQ('Hizo a toda la aldea en nieve', apoyo: 8, animo: 6);
      return 'Ahora sois el doble. Desde el bosque impresiona.';
    }),
  ], prudente: 2),
  'carta': Capitulo('Una botella con carta', (_) => 'El hielo ha traído una botella. Dentro hay una carta de amor sin firma. {q} asegura que no es suya antes de que nadie pregunte.', [
    Decision('Leerla en la plaza', 'Sube el ánimo. A {q} no le va a gustar', (a) {
      a._todos('La carta de la botella', animo: 7);
      a._aQ('Leíste su carta en la plaza', apoyo: -14, animo: -8);
      return 'Es muy buena. Tres personas se dan por aludidas.';
    }),
    Decision('Dársela a {q} sin decir nada', 'Te lo agradecerá siempre', (a) {
      a._aQ('Le devolviste la carta sin decir nada', apoyo: 18, animo: 10);
      return '{q} se la guarda en el abrigo. Ese día trabaja silbando.';
    }),
    Decision('Contestarla y echarla al agua', 'Puede que venga alguien', (a) {
      final n = a._pasa(.6) ? a._llegan(1, 'Contestaste a su carta') : 0;
      return n > 0 ? 'Cuatro días es mucho para una botella. Llega antes quien la escribió, a pie y con otra copia.' : 'La botella se aleja despacio. Alguien la leerá.';
    }),
  ], prudente: 1),
  'setas': Capitulo('Setas de confianza', (_) => '{q} ha llenado dos cestas de setas. Dice que son buenas. Dice que está casi seguro del todo. Una brilla un poco.', [
    Decision('A la olla', '26 raciones. Puede haber fiebre', (a) {
      a.comida += 26;
      if (!a._pasa(.45)) return 'Buenísimas. La que brillaba también.';
      for (final p in [...a.gente].take(4)) {
        if (!p.enferma) p.enfermedad = 3;
      }
      return 'Buenísimas. Cuatro minions hablan con la pared hasta el jueves.';
    }),
    Decision('Que las estudien', 'Se aprende algo y salen 5 medicinas', (a) {
      a
        ..saber += 5
        ..medicina += 5;
      return 'Sale un jarabe. Sabe a cueva, pero baja la fiebre.';
    }),
    Decision('Echarlas al otro lado del muro', 'La próxima horda, un 18 % menos', (a) {
      a._apunta('menos', 18);
      return 'Algo se las come de noche. Algo pasa mala noche.';
    }),
  ], prudente: 1),
  'urraca': Capitulo('Faltan cucharas', (_) => 'Faltan nueve cucharas, un botón y el silbato de la guardia. {q} ha encontrado al ladrón: una urraca, con un nido que brilla como una joyería.', [
    Decision('Vaciar el nido', '9 de hierro', (a) {
      a.hierro += 9;
      return 'Hay de todo: hebillas, una medalla, dos dientes. La urraca toma nota de tu cara.';
    }),
    Decision('Cambiarle una cosa por otra', 'Avisará cuando venga alguien: todas las hordas, un 6 % menos', (a) {
      a._apunta('siempre', 6);
      a.hierro += 2;
      return 'Le dejáis un botón cada mañana. Ella chilla cuando se mueve algo en el bosque. Es barata.';
    }),
    Decision('Adoptarla', 'Sube el ánimo. Seguirán faltando cucharas', (a) {
      a._todos('La urraca de las cucharas', animo: 8);
      return 'Vive en el hombro de {q}. La sopa se bebe a sorbos.';
    }),
  ], prudente: 1),
  'musica': Capitulo('Alguien toca fatal', (_) => 'Ha llegado alguien con un acordeón roto. Toca fatal. Tan mal que anoche los perros se fueron, y lo que había en el bosque, también.', [
    Decision('Que toque desde el muro', 'La próxima horda, un 35 % menos. Baja el ánimo', (a) {
      a._apunta('menos', 35);
      a._todos('El acordeón, toda la noche', animo: -7);
      return 'Toca hasta el alba. No se acerca nadie. Dentro tampoco.';
    }),
    Decision('Arreglarle el acordeón', 'Cuesta 4 de hierro. Sube mucho el ánimo', (a) {
      if (!a._paga('hierro', 4)) return 'No hay hierro. Toca otra. Es la misma.';
      a._todos('La noche que el acordeón sonó bien', animo: 13);
      return 'Resulta que tocaba bien. Llevaba once años echándole la culpa a sus manos.';
    }),
    Decision('Darle sopa y despedirle', 'Cuesta 2 raciones', (a) {
      a.comida = max(0, a.comida - 2);
      a._todos('Fuisteis amables con quien tocaba mal', apoyo: 2);
      return 'Se va tocando. Tarda mucho en dejar de oírse.';
    }),
  ], prudente: 2),
  'tunel': Capitulo('Un hoyo de más', (_) => '{q} cavaba una letrina y ha salido dentro del almacén. Ahora hay un túnel que nadie pidió. Huele regular, pero es un buen túnel.', [
    Decision('Dejarlo como salida secreta', 'Quien huye corre la tercera parte de peligro. Pueden entrar a robar', (a) {
      a._apunta('tunel');
      a.comida = max(0, a.comida - 6);
      return 'Esa noche ya ha entrado un zorro. Pero la gente duerme sabiendo por dónde se sale.';
    }),
    Decision('Taparlo', 'Cuesta 6 de madera. {q} se disgusta', (a) {
      a._paga('madera', 6);
      a._aQ('Taparon su túnel', animo: -5);
      return '{q} pide un minuto de silencio. Se lo dais.';
    }),
    Decision('Seguir cavando', '16 de piedra', (a) {
      a.piedra += 16;
      a._aQ('Le dejaste seguir cavando', animo: 7, apoyo: 5, salud: -8);
      return 'Sale piedra buena. {q} también sale, al tercer día, muy feliz.';
    }),
  ], si: (a) => a.hay(Edificio.almacen)),
  'cumple': Capitulo('Hoy cumple años', (_) => 'Es el cumpleaños de {q}. No lo ha dicho. Lo ha comentado cuatro veces, mirando al techo.', [
    Decision('Una fiesta', 'Cuesta 9 raciones. Sube el ánimo de toda la aldea', (a) {
      if (!a._paga('comida', 9)) return 'No hay para fiesta. Le cantáis bajito, con sopa.';
      a._todos('El cumpleaños de aquel invierno', animo: 9, apoyo: 2);
      a._aQ('Le hicisteis una fiesta', apoyo: 14, animo: 14);
      return 'La tarta es una patata con una astilla encendida. {q} llora un poco. Es el humo, dice.';
    }),
    Decision('El día libre', 'Te lo agradecerá', (a) {
      a._aQ('Le diste libre el día de su cumpleaños', apoyo: 9, animo: 9, salud: 10);
      return 'Se queda en la cama hasta las diez. Lo cuenta como si hubiera cruzado un océano.';
    }),
    Decision('Un arma', 'Cuesta 4 de hierro. Aprenderá a usarla', (a) {
      if (!a._paga('hierro', 4)) return 'No hay hierro. Le regaláis la idea.';
      a.armas.update(Arma.lanza, (n) => n + 1, ifAbsent: () => 1);
      final q = a.todos.where((p) => p.id == a.pistas['q']).firstOrNull;
      if (q != null) q.mana[Oficio.guardia] = min(1.8, q.sabe(Oficio.guardia) + .35);
      a._aQ('Le regalaste una lanza por su cumpleaños', apoyo: 8, animo: 5);
      return '«Una lanza», dice {q}. «No tenías por qué.» No la suelta en todo el día.';
    }),
  ], prudente: 1),
  'inspeccion': Capitulo('Inspección de muros', (_) => 'Una persona con carpeta quiere inspeccionar el muro. Trabaja para un ministerio que ya no existe. Nadie se lo ha dicho, y nadie se atreve.', [
    Decision('Pasar la inspección', 'Cuesta 14 de madera. El muro entero queda al 100 %', (a) {
      if (!a._paga('madera', 14)) return 'Faltan catorce de madera. Os pone un «necesita mejorar».';
      for (final t in a.muro) {
        t.vida = 1;
      }
      return 'Señala cada clavo. Tiene razón en todos. Firma, sella y sonríe por primera vez en años.';
    }),
    Decision('Contarle la verdad', 'Quizá se quede', (a) {
      final n = a._llegan(1, 'Le contasteis que ya no había ministerio');
      a.saber += 5;
      return n == 0 ? 'Se sienta un rato. Luego dice que los muros siguen ahí, y se va a por el siguiente.' : 'Se sienta un rato. Luego pregunta si aquí hace falta alguien con carpeta.';
    }),
    Decision('Sobornarle con sopa', 'Cuesta 1 ración. Te dirá qué tramo atacan siempre', (a) {
      a.comida = max(0, a.comida - 1);
      a._apunta('menos', 15);
      return 'Se bebe la sopa y mira a los lados. «El de siempre es el del sur. Yo no he dicho nada.»';
    }),
  ], prudente: 2),
};
