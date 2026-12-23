/// Las normas de la casa: cómo de fuertes son los rivales, cuánto dura una partida y qué se juega quien pierde.
library;

enum Nivel {
  facil('Fáciles', 'Entran con casi todo y apenas suben. Para empezar'),
  normal('Normales', 'Cada cual con su carácter'),
  dificil('Difíciles', 'Aprietan y se tiran faroles');

  const Nivel(this.nombre, this.texto);
  final String nombre, texto;
}

enum Ritmo {
  rapida('Rápida', 'Se acaba en cuanto alguien se queda sin fichas. Nadie espera mirando', 4, true),
  normal('Hasta el final', 'Gana quien se lo lleva todo', 8, false);

  const Ritmo(this.nombre, this.texto, this.manosPorNivel, this.acabaConUno);
  final String nombre, texto;
  final int manosPorNivel;
  final bool acabaConUno;
}

/// Las fichas no valen dinero, pero algo hay que jugarse. Quien queda en último lugar cumple una prenda.
enum Prenda {
  nada('Nada', 'Solo las fichas', []),
  familia('En familia', 'Para todas las edades', [
    'Quita la mesa.',
    'Friega los platos de hoy.',
    'Prepara el desayuno de mañana.',
    'Imita a alguien de la mesa hasta que lo adivinen.',
    'Cuenta la vez que más vergüenza pasaste.',
    'Habla cantando hasta que alguien se ría.',
    'Haz un dibujo de quien ha ganado en un minuto.',
    'Baja la basura.',
    'Di algo bueno de cada persona de la mesa.',
    'Trae agua a todo el mundo, haciendo una reverencia.',
    'Baila la canción que elija quien ha ganado.',
    'Cuenta un chiste. Si nadie se ríe, cuenta otro.',
    'Quien ha ganado elige la próxima película.',
    'Di un trabalenguas tres veces seguidas sin fallar.',
    'Cuenta cómo se conocieron dos personas de la familia.',
    'Pon la mesa la próxima vez, con servilletas dobladas.',
  ]),
  pareja('En pareja', 'Para dos', [
    'Prepara la cena de mañana.',
    'Cuenta qué pensaste la primera vez que os visteis.',
    'Un masaje en los hombros de cinco minutos.',
    'La otra persona elige el plan del próximo domingo.',
    'Escribe tres cosas que te gustan de quien ha ganado, y léelas.',
    'Baila una lenta en el salón.',
    'Abrazo de un minuto entero, sin hablar.',
    'Cuenta un sueño que aún no habéis cumplido.',
    'Enseña la última foto que hiciste de la otra persona.',
    'Un café en la cama, mañana.',
    'La otra persona elige la serie toda la semana.',
    'Recuerda el mejor viaje juntos con todos los detalles que puedas.',
    'Imita a la otra persona cuando se levanta.',
    'Planea una cita sorpresa para este mes.',
    'Di un piropo que no hayas dicho nunca.',
    'Los platos de hoy son tuyos.',
  ]),
  amigos('Entre amigos', 'Para echarse unas risas', [
    'Manda un audio cantando al grupo.',
    'Cuenta la peor cita de tu vida.',
    'Quien ha ganado te pone un mote hasta el final de la noche.',
    'Enseña la foto más ridícula que tengas en el móvil.',
    'Paga la próxima ronda, aunque sea de agua.',
    'Habla con acento de otro sitio durante dos manos.',
    'Llama a alguien y dile solo que le echas de menos.',
    'Haz diez sentadillas mientras te aplauden.',
    'Lee en voz alta tu último mensaje enviado.',
    'Imita a alguien del grupo hasta que lo adivinen.',
    'Cuenta algo que nadie de la mesa sepa de ti.',
    'Defiende durante un minuto que la tortilla va sin patata.',
    'Haz un brindis solemne por quien ha ganado.',
    'Pon la canción que te da vergüenza que te guste.',
    'Quien ha ganado te hace la próxima foto de perfil.',
    'Baila sin música veinte segundos.',
  ]);

  const Prenda(this.nombre, this.texto, this.lista);
  final String nombre, texto;
  final List<String> lista;
}

/// Cuánto ayuda la app a cada persona mientras juega.
enum Ayuda {
  nada('Sin ayuda', 'Ya sabes jugar'),
  pistas('Pistas', 'Qué llevas y cuánto ganarías con eso'),
  consejos('Consejos', 'Qué llevas, qué haría yo y por qué');

  const Ayuda(this.nombre, this.texto);
  final String nombre, texto;
}
