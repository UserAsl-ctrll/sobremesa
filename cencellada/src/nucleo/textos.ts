/** Todo lo que se lee. Tono: humor seco de quien cobra poco, y algo que no encaja. */
export const TEXTOS = {
  /** Lo que hay en cada puerta. Nunca abre nadie. */
  puertas: {
    ochoa: ['Dejas las cajas en el porche. El dinero está en un sobre.', 'La nota dice: «Déjelo donde ayer». Ayer no hay nada.', 'Hay luz arriba. Llamas dos veces. El sobre ya estaba aquí.'],
    molino: ['El molino gira sin río. El sobre está bajo una piedra.', 'La nota dice: «No haga ruido». Dejas todo con cuidado.', 'Alguien ha barrido la nieve de la puerta. No hay escoba.'],
    aserradero: ['La sierra sigue caliente. No sale nadie a firmar.', 'Firmas tú el albarán. Es lo que pone la nota.', 'Hay un casco con tu número de pie. No, de cabeza.'],
    ermita: ['La campana da una. Dejas el paquete en el banco de siempre.', 'El cepillo tiene justo lo que te deben.', 'Hay velas encendidas. Más que la última vez.'],
    escuela: ['En la pizarra han copiado tu matrícula cincuenta veces.', 'Suena el timbre. No sale nadie al recreo.', 'Los pupitres están puestos mirando a la ventana. A ti.'],
    refugio: ['Dejas la carga junto a la estufa. Está templada.', 'El libro de visitas tiene tu letra. No recuerdas haber firmado.', 'Una taza en la mesa. Aún echa humo.'],
    antena: ['La antena zumba en el mismo tono que tu motor.', 'La nota dice: «Gracias por venir cada noche». Has venido poco.', 'Cable nuevo, caja vieja. El sobre está pegado con cinta.'],
  } as Record<string, string[]>,
  /** Cómo se llega desde la Cooperativa. No hay GPS: esto es todo lo que dan. */
  senas: {
    ochoa: 'Hacia tu casa y sigue recto al oeste. La última del valle por ese lado.',
    molino: 'Al norte hasta el cruce. Ahí, a la izquierda, siguiendo el río seco.',
    aserradero: 'Al norte hasta el cruce y a la derecha. Bosque cerrado, luego se huele.',
    ermita: 'Pasa Casa Remedios, y en el cruce, recto. Se ve el campanario.',
    escuela: 'Pasa Casa Remedios, y en el cruce, a la derecha. Muchas curvas.',
    refugio: 'Hacia tu casa, y ahí a la izquierda. Rodea el lago; por encima también se llega.',
    antena: 'Al norte, y en el cruce, recto. Busca la luz roja.',
  } as Record<string, string>,
  paquetes: [
    'Dentro hay una foto de esta furgoneta. Conduce otra persona, con tu chaqueta. Detrás han escrito: «Hay tres sitios donde el 103,7 se oye limpio. Solo de noche».',
    'Dentro hay un albarán. Destino: una puerta sin nombre, pasado el Molino, donde se acaban los postes. Fecha de entrega: mañana. Está firmado por ti.',
    'Dentro hay un mapa con tres cruces: el Molino, la Ermita y la Antena, por ese orden. Y una frase: «Quien reparte acaba leyendo la lista».',
  ],
  remedios: ['«Si ves a alguien en la carretera, no pares. No es por miedo, es por la hora».', '«El café es de ayer. Pero hoy también es ayer, según se mire».', '«A los de la Escuela les llevas mucho papel para no tener niños».', '«La Cooperativa paga poco. Pero paga puntual, que es lo que asusta».', '«La otra persona que repartía también compraba este café».', '«¿Otra vez tú? Si acabas de irte».'],
  mostrador: ['«Coge lo que quieras. Lo que no cojas lo lleva el otro». No hay otro.', '«Firma aquí. Y aquí. Aquí no, que ya está firmado».', '«Si se te cae una caja, tú no la has visto y yo tampoco. Pero la pagas».', '«El de nóminas dice que existes. Enhorabuena».', '«De noche se paga más. Nadie pregunta por qué».'],
  casa: ['La estufa tira. La cama está hecha, y tú nunca la haces.', 'Hay una carta del banco y otra del banco.', 'Por la ventana se ve la Cooperativa. Alguien ha dejado la luz.'],
  refugio: ['Leña, una caña y el lago helado. Nadie pide nada.', 'El hielo cruje como si cambiara de postura.', 'Desde aquí se cuentan siete luces en el valle. Hay seis casas.'],
  valle: ['Radio Valle, la emisora que escucha toda la comarca, es decir, usted.', 'El concurso de quesos queda aplazado hasta que haya quesos.', 'Se ha perdido un perro. Responde al nombre de perro.', 'Tráfico: una furgoneta. Circula con normalidad.', 'La máquina quitanieves pasará el martes. No diga qué martes.', 'Recuerde: si ve los postes, hay carretera. Si no los ve, había.', 'Hoy cumple años alguien. Usted sabrá.'],
  valleNoche: ['Seguimos aquí. Usted también, por lo que vemos.', 'Tráfico: una furgoneta. Va detrás de otra. No, perdón: una furgoneta.', 'Si oye esta emisión con claridad, está demasiado cerca.', 'Buenas noches a quien reparte. Y a quien va en la caja.', 'Ha terminado nuestra programación. Esto que oye es otra cosa.'],
  verbena: ['♪ Orquesta Los Puntuales, «Bolero del quitanieves» ♪', '♪ «Te espero en el kilómetro cuatro», versión larga ♪', '♪ «Pasodoble de la letra del coche» ♪'],
  coop: ['Aviso a reparto: las cajas no se sientan delante.', 'Aviso a reparto: hay envíos en el mostrador. Hay siempre.', 'Aviso a reparto: lo pesado, abajo y contra la cabina. Lo dice el seguro.', 'Aviso a reparto: el tercer piso de cajas es decisión suya.'],
  ordinales: ['Primera', 'Segunda', 'Tercera'],
  cifras: ['cero', 'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve'],
  bunker: 'Un micrófono, una silla y una lista de reparto. Está tu ruta de mañana, con la hora a la que se te cae una caja. En la pared hay una chaqueta como la tuya, gastada por los codos. El transmisor lleva encendido treinta y nueve años.',
  finales: {
    puerto: { titulo: 'Carretera abierta', texto: 'Pagas la última letra y subes el Puerto con la caja vacía. Al otro lado no nieva. En el primer bar te preguntan de dónde vienes. Dices el nombre del valle y te lo hacen repetir. En la radio, muy lejos, alguien lee tu ruta de hoy.' },
    relevo: { titulo: 'El relevo', texto: 'Te sientas. La silla está templada. Lees la lista despacio, para que se entienda entre la niebla: destino, bultos, hora. A las ocho en punto se enciende un motor en la Cooperativa. Te alegra que alguien haya cogido el trabajo.' },
    silencio: { titulo: 'Silencio', texto: 'Bajas la palanca y la niebla se levanta de golpe. Se ve el valle entero por primera vez. No hay humo en ninguna chimenea. En cada puerta están tus cajas, todas, apiladas y sin abrir. Llevas mucho más tiempo aquí de lo que pensabas.' },
    embargo: { titulo: 'Fin de contrato', texto: 'Dos letras sin pagar. Vienen a por la furgoneta a primera hora, y son muy educados. En la caja encuentran un paquete a tu nombre. Te piden que firmes. Mañana empieza otra persona.' },
  },
} as const;
