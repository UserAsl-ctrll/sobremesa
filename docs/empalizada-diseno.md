# Sistema de diseño de Empalizada

Vale solo para Empalizada. Cada juego de Sobremesa tiene su propio aspecto.

El código manda: si este documento y el código no dicen lo mismo, se corrige el documento.

## Seis ideas que lo deciden todo

1. **Se mira antes que se lee.** Si algo pasa en la aldea, se ve en el mapa: quién duerme al raso, cuánta leña hay, qué muro falta. El panel lo explica después.
2. **Tú gobiernas, ellos viven.** Un botón solo existe si la decisión es de quien gobierna: economía, leyes, máquinas, expediciones y respuestas. Tú dices qué se levanta, dónde y en qué orden; las manos y las relaciones son cosa suya.
3. **Siempre se dice qué falta.** Nada aparece bloqueado sin su porqué: «Faltan 12 de madera», «Se puede volver a tratar el día 9».
4. **Tu tiempo es la moneda.** Hablar, ayudar y regalar gastan el día, y nadie llega a todo el mundo. Una enemistad siempre avisa antes de hacer daño.
5. **Un significado, un color.** El naranja es lo elegido o lo que toca hacer. El rojo es peligro. El verde es lo que está en vigor o va bien.

6. **El mapa es el mando.** Se construye tocando un solar y se tala tocando el bosque. Quien no sabe qué hacer tiene un aviso de una línea que, al tocarlo, lleva al sitio y dice cómo. Si no hace falta nada, no sale nada.

7. **Los menús son la mesa de quien manda.** Papel, tinta y mucho aire: el mapa ya lleva todo el detalle. Las líneas tiemblan y se pasan un poco en las esquinas, el color cae algo fuera de su línea y la sombra es de una pieza, lila y al suroeste. No hay madera ni degradados.

## Auditoría

Lo que había antes de la 0.19 y lo que se hizo.

| Qué | Antes | Ahora |
|---|---|---|
| Colores escritos a mano en los paneles | 24 | 2, y los dos son transparencias. Aparte, las tres banderas |
| Tamaños de letra | 14 | 5, con nombre |
| Letra de un botón apagado | contraste 4,4 | 5,3 |
| Decidir quién trabaja en qué | 24 botones de más y menos | 6 mandos de cinco puntos |
| Niveles por edificio | 1 | hasta 3 |

## Sonido

Todo sale de `herramientas/sonidos_empalizada.py`: no hay grabaciones de nadie. Para cambiar uno, se toca su función y se ejecuta `python3 herramientas/sonidos_empalizada.py nombre`. En el juego manda `lib/aldea_oido.dart`.

| Qué | Cuándo |
|---|---|
| Música: `calma`, `noche`, `tension`, `horda` | `musicaDe`. Manda lo que asusta; si no, la hora. Las cuatro están en re y comparten melodía, así que una se funde con otra sin chocar |
| Ambiente: `viento`, `ventisca`, `pajaros`, `fuego`, `agua` | `ambienteDe`. El fuego y el agua, solo si se mira cerca |
| Golpes: hacha, pico, martillo, yunque, pasos | `golpesDesde`, justo cuando el golpe cae en el dibujo. De lejos y fuera de la pantalla no se oyen |
| Animales: búho, lobo, perro, gallo | De noche, al llegar un ataque y al amanecer. El perro y el gallo, solo si los tenéis |

- **Los bucles empiezan y acaban en silencio.** Cada móvil deja un hueco distinto al repetir, y así no se oye.
- **La música no cambia cada poco.** Con el tiempo deprisa, el día y la noche se persiguen: cada una dura al menos 20 segundos. Un susto sí entra al momento.
- **Lo que se repite tiene tres o cuatro variantes**, para que no suene a máquina.
- **Suena la última pantalla que lo pide** (`Oido`): la película calla a la aldea, y al cerrarla vuelve.
- La música se puede quitar y dejar lo demás, en el botón de las tres rayas. El botón del menú lo calla todo.

## Interfaz

### Color

Están en `lib/aldea_piezas.dart` (`Tono` y las constantes de arriba) y en `lib/aldea_colores.dart` (los que comparte con el mapa).

| Nombre | Para qué | Contraste con su letra |
|---|---|---|
| `papel`, `Tono.clara` | Papel: el fondo de un panel, y la hoja que va encima | más de 12 |
| `papel2`, `Tono.linea` | Huecos de las barras y bordes finos | – |
| `Tono.tabla` | Un botón normal: papel blanco con su línea | más de 12 |
| `naranjaA` | El botón principal y lo elegido. Es la lumbre: solo uno por pantalla | 8,1 |
| `salvia` | Lo que está en vigor y el fondo de las caras | 9,5 |
| `Tono.tablero` | El fondo oscuro de la cuadrilla en marcha y del cartel, con letra `crema` | 7,5 |
| `Tono.alerta` | Una cifra que va mal, sobre `tablero` | 4,7 |
| `Tono.noche` | Ese mismo tablero, de noche | 7,7 |
| `Tono.apagado` | Lo que no se puede usar ahora, con `letraApagada` | 4,8 |
| `Tono.sombra`, `teja`, `pino`, `prado`, `calle`, `lago`, `flor` | Las aguadas del plano y de la fila de casas sobre un panel | dibujo |
| `tintaA` | Letra, y la línea que rodea cada cosa | – |
| `pizarra`, `Tono.letraSuave` | Letra secundaria, sobre papel | 7,6 y 6,2 |
| `_naranja` | Títulos dentro de una tarjeta y avisos escritos | 5,4 |
| `rojoA` | Peligro, y botones que no tienen vuelta atrás | 6,6 |
| `Tono.comida`, `Tono.madera` | Las dos líneas de la gráfica. Siempre con su nombre al lado | gráfico, más de 3 |
| `Tono.economia`, `leyes`, `aldea`, `inventos`, `gente`, `diario` | La cabecera pintada de cada panel, con el título en crema y contorno de tinta | por el contorno |

### Letra

Dos familias: **Delineante** (Architects Daughter), letra de plano a mano, para lo que se nombra (`titulo` y `cabecera`), y **Nunito** para lo que se lee y se pulsa. La función `ax` elige sola. Cinco tamaños en `Letra`:

| Nombre | Para qué |
|---|---|
| `nota` | Lo que acompaña: qué pasará, qué cuesta |
| `texto` | Todo lo que se lee seguido |
| `boton` | Botones y títulos pequeños |
| `titulo` | El nombre de una tarjeta y las cifras de una lista |
| `cabecera` | El título del panel y el número que importa |

Una cifra suelta, un orden o un precio van siempre en Nunito: a mano, el 1 parece una raya.

### Espacio y forma

- Entre líneas de lo mismo, 4 o 6. Entre bloques de una tarjeta, 8. Entre tarjetas, 10. Dentro de una tarjeta, 14.
- Lo que se toca mide al menos 48 de alto, y los botones del mapa, 52. Cerrar, volver y acercar son discos de papel (`_redonda`). La letra más pequeña es de 13,5.

### Materiales

Están en `lib/aldea_materiales.dart` y se pintan con código: no hay imágenes.

| Función | Qué sale | Para qué |
|---|---|---|
| `_tablero(color)` | Una pieza con línea de tinta y sombra lila | Lo que se pulsa |
| `_hoja(color)` | Una hoja, más o menos despegada según `sombra` | Lo que se lee |
| `_Filo` | Pinos y casitas a mano | El borde de arriba de un panel |
| `_Rotulador(color)` | Dos pasadas de rotulador | Detrás del título de un panel |

### Dibujos

- `Icono` reparte: lo que manda (cerrar, más, parar) es un trazo; las cosas (comida, leña, leyes) son dibujos de `assets/aldea`. Salen de Fluent Emoji (Microsoft, licencia MIT) y `herramientas/pintor/iconos.py` les pone pocos colores, luz dura y línea de tinta, como a las piezas del mapa. Con `valle/` delante, `Icono` enseña una pieza del mapa: así un edificio es el mismo en el menú y en la aldea.
- `Retrato` (`lib/aldea_retrato.dart`) dibuja a cada persona con línea de tinta y sombras duras: piel, pelo, edad, gorro del oficio y lo que siente. En el mapa esa persona es una ficha con su mismo pelo y el color de su oficio. En las conversaciones, parpadea.

### La cuadrilla en píxel

Tu gente es de píxel: en el mapa, en la mesa de obras, en su ficha, al repartir oficios y en los avisos. Lo demás del mapa sigue pintado, también las plagas y quien saquea: así se sabe de un vistazo quién es de casa. La cara grande queda para hablar y para la ficha, que es donde se ven las cicatrices.

Las hace `herramientas/pintor/cuadrilla.py` en `assets/aldea/cuadrilla.webp`. En el juego las reparte `Figura` (`lib/aldea_minions.dart`); en un menú, `Muneco`.

| Qué | Cuánto |
|---|---|
| Figura | 32 × 40 píxeles. Pisa siempre en la fila 38 |
| Filas | Los trece oficios en el orden de `Oficio`, quien manda, otras dos de obra, quien no tiene oficio, la infancia, quien manda en cada abrigo y las cargas |
| Columnas | quieta, anda 1, anda 2, carga 1, carga 2, golpe 1, golpe 2, sentada, dormida |
| Colores | Tiza, ámbar y naranja, con dos sombras cada uno; carbón, y uno o dos más en lo que llevan |
| En el mapa | Un píxel son 0,043 casillas. Con fiebre o un mordisco, todo se tiñe de verde |

- El cuerpo es el mismo para todo el mundo: una cápsula con visera y botas. Cambian el traje, la visera y la carga.
- El pecho se queda casi liso. Lo que explica el oficio va detrás.
- Sin degradados ni bordes suaves. En los menús, cada píxel mide un número entero de puntos del móvil.

### Movimiento en los menús

- Lo que se pulsa cede un poco. Lo que llega sube 14 puntos y aparece (`_Entra`). Las barras se llenan, los pliegos se abren despacio y lo que dice la gente sale letra a letra; un toque lo enseña entero.
- Nada pasa de 350 ms, salvo el habla. Con las animaciones apagadas en el móvil, todo sale quieto.

### Piezas

| Pieza | Cuándo | Estados |
|---|---|---|
| `Tecla` | La base de todo lo que se pulsa | normal, pulsada (encoge), elegida (con filo claro), apagada.  |
| `Boton` | Una acción. Debajo dice qué pasará | fuerte, normal, peligro, apagado |
| `_palanca` | Subir o bajar un grado con dos botones: un sector, la leña que se guarda | la nota dice cuánto y a cuánta gente ocupa; los cuadros, el grado |
| `_Pliego` | Todo lo que no hace falta ver de entrada. Cerrado dice lo importante en una línea; al tocarlo se abre | cerrado, abierto; `abierto: true` si es lo primero que se busca |
| `_paneles` | Dos páginas del mismo asunto en un panel: Economía e Inventos, Gente y Diario | la página elegida, con el color del panel |
| `_rotulo` | El título de un grupo dentro de un panel | |
| `_elige` | Una entre pocas que no van en orden: hacia dónde se investiga | elegida, normal |
| `_tarjetaLey` | Una ley: lo que está en vigor y lo que se puede proponer | se puede, no se puede hasta un día, fija |
| `_caja` | Un tema. `viva`, con borde naranja, solo para lo que hay que mirar primero | normal, viva |
| `_barra` | Cuánto, de un vistazo. Siempre con el dato escrito cerca | color normal, rojo si va mal |
| `_Curva` | Cómo ha ido una reserva, día a día | – |
| `_planoDe` | Un edificio, en su nivel | – |
| `_sello` | La cara de alguien, con lo que siente | cinco caras; fondo rojo si va contra ti |
| `_BarraPersona`, `_BarraBicho` | Lo que puedes hacer con quien has tocado. Ocupa el sitio de los mandos y el mapa sigue vivo | cada tecla se apaga si no se puede, y la línea gris dice por qué |
| `_lazo` | Lo que sois tú y esa persona: corazón o corazón roto, palabra y barra | rojo, naranja, gris, azul y verde, siempre con su palabra |
| `_panelHabla` | Una conversación: la cara en grande y lo que dice en un `_Bocadillo` | un dibujo de papel marca las respuestas que son una promesa |
| Punto rojo de las tres rayas | Ahí dentro hay algo que atender. No se usa para novedades | – |
| `_Aviso` | El globo: todo lo que pide respuesta o explica algo. Arriba, a lo ancho de su texto, con borde fino. Nunca llega abajo | normal, corre prisa (borde rojo), con cruz para recogerlo o sin ella si hay que contestar |
| `_Opcion` | Una respuesta dentro del globo: qué haces y qué pasará. 44 px de alto como poco | normal, la principal en naranja |
| `_Disco` | A la izquierda, uno por cada cosa que espera. El borde se vacía según se acaba el plazo | normal, poco plazo, abierto |
| `_Tira` | Una línea que sale junto a los discos y se va sola en seis segundos | – |
| `_TarjetaApuro` | Un apuro: cuatro caras, y cada una dice cómo lo ve. Se arrastra al mapa o se toca | nadie disponible |
| `_BarraSitio` | Un sitio del valle: qué hay, cuánto peligro y el mejor equipo ya hecho. «Elegir» abre el panel entero | se puede, no se puede y por qué, ya hay gente fuera |
| `_Meta` | Arriba, bajo las cifras: lo que se persigue ahora y cuánto falta. Al tocarlo salen la fundación, la horda, la historia y las cartas | con barra, sin barra |
| `_Cartas` | Elegir una ventaja de tres, al empezar y tras cada horda. El tiempo se para | – |
| `_tresOrdenes` | Bandera, fuego y campana, solo si hay horda o se la ve venir | lista, elegida («Toca en el mapa dónde»), cargando |
| `_BarraDe` | Lo que se toca en el mapa: un edificio, el muro o quien se ha perdido. Qué es, qué hace y un botón | – |
| `_Consejo` | Una explicación corta la primera vez que algo pasa (`_consejos`). Se releen en «Cómo se juega» | – |
| `_educa` | «Bien hecho» y «Así no» | solo sale si esa persona ha hecho hoy algo por su cuenta |

Todas las que se pulsan se anuncian como botón, dicen si están elegidas y admiten letra al 150 %. Las pruebas abren cada panel en cuatro tamaños de pantalla, desde 320×568.

### La pantalla callada

| Pieza | Regla |
|---|---|
| Franja del día | El color del cielo a esa hora y por dónde va el sol. Sin reloj |
| Cuatro medidores | Fuego, comida, techo y confianza. Un aro que se vacía, sin cifras. Verde, ámbar por debajo de la mitad, rojo por debajo de un cuarto |
| Al tocar un medidor | Lo que queda, en una frase, y la única decisión: que vaya primero. Caben dos |
| Avisos | Un disco a la izquierda y una línea que se va sola. Al tocarlos, un globo arriba. Abajo no sale nunca nada que no hayas tocado tú, salvo las tres órdenes de la batalla |
| Corona | Te busca. Solo entonces tocar el suelo es un paseo |
| Tocar la nieve | Quita todos los mandos. Otra vez, vuelven. Lo que urge sale igual |
| Cámara | En la aldea, no en quien manda |
| Caritas | `lib/aldea_caritas.dart`. Solo cuando algo pasa de un límite, a ratos, y una por grupo si a varias personas juntas les pasa lo mismo |

Decidir no pone el tiempo en marcha: en pausa se planea.

### Cómo se monta un panel

1. Una frase que dice qué decides tú ahí, y qué no.
2. Lo urgente, en una caja `viva`.
3. Los mandos.
4. Lo que solo se consulta, al final.

## El mundo

### Un mapa pintado, visto desde arriba

El valle parece un mapa de batalla pintado a mano, mirado a 90 grados. **Sin tejados:** siempre se ve lo que hay dentro. Una casilla de las reglas son dos cuadros de esos mapas, y no se dibuja ninguna cuadrícula.

Todo el arte es propio. Imita una manera de pintar; no copia ni calca ningún mapa.

| Qué | Cómo se hace | Dónde |
|---|---|---|
| Casas, muro, árboles, vehículos, trastos, fichas y animales | Imágenes que pinta un programa en Python: color, luz, tinta y sombra | `herramientas/pintor` → `assets/valle` |
| Hierba, tierra, piedra, agua, roca y nieve | Un sombreador mezcla dos texturas según el terreno de cada partida | `shaders/valle.frag`, `lib/aldea_suelo.dart` |
| En qué orden y con qué luz | Suelo, sombras, objetos, fichas, copas, noche y luces | `lib/aldea_mapa.dart`, `lib/aldea_capas.dart` |

Cada pieza son hasta tres imágenes: el dibujo, su sombra (`_s`) y la nieve que le cae encima (`_n`). `lib/aldea_pincel.dart` las pone: `c.cosa('carro1', o)` pinta la sombra, la pieza y, si toca, la nieve. `test/aldea_piezas_test.dart` comprueba que no falta ninguna.

El suelo se guarda en trozos ya hechos (`Losas`): solo se calcula lo que aparece. Si un móvil no puede con el sombreador, se queda con colores lisos y los mismos contornos.

### La mesa de obras

Es donde se manda construir. El martillo del mapa la abre, y su aro dice cuánto lleva la obra. Las reglas están en `lib/aldea_cola.dart`; la pantalla, en `lib/aldea_mesa.dart`; el plano, en `lib/aldea_plano.dart`.

| Parte | Qué hace |
|---|---|
| El plano | La aldea de verdad, a tinta. El número de cada obra es su sitio en la cola. Se toca un solar para elegir dónde y un edificio para ver en qué se convierte |
| En orden | La cola. Se arrastra para cambiar la prioridad. Cada línea dice qué falta o cuánto queda |
| Manos | Pocas, las justas o muchas: cuánta gente deja lo suyo para construir |
| Levantar algo | Todo lo que existe, por para qué sirve. Lo que no se puede dice por qué al tocarlo |
| Una obra | Sus niveles en fila, creciendo; qué da, qué cuesta y cuánto tarda |

Un pedido (`Turno`) es `clave`, `solar` (dónde, o -1), `tajo` (en qué parcela está ya, o -1) y `suyo` (se le ocurrió a la aldea). Se guarda en `cl`.

- **Se trabaja en lo primero de la cola que se pueda pagar.** Lo que estaba a medias se queda como está y sigue luego: no se pierde nada.
- Si lo primero no se puede pagar, se guarda para ello, y mientras se acaba lo que ya tiene material puesto.
- «Lo primero» para la obra de ahora. El botón de «Ahora» no: apunta la suya detrás de lo que está a medias.
- Con la cola vacía eligen ellos, y lo suyo sale marcado.

| Se ajusta | Dónde | Ahora |
|---|---|---|
| Cuántas caben | `Cola.maximo` | 8 |
| Cuánto tira cada opción de manos | `manosObra` | 0,45 · 1 · 5. De quince adultos, construyen uno o ninguno, uno, o cuatro |
| Obra por persona y día, para decir el plazo | `Cola.alDia` | 10,5. Se mide con `herramientas/aldea.dart obras` |

### Una obra, de la nieve al último mueble

Nada se convierte en nada al pulsar un botón. Una obra necesita sitio, gente que vaya, material que alguien lleve a cuestas y tiempo.

| Avance | Qué hace la gente | Qué se ve |
|---|---|---|
| 0 a ,10 | Limpia el solar con la pala. Si había una casa vieja, la desmonta | La ruina cae por filas. Asoma la tierra entre estacas y la nieve se amontona en los bordes |
| ,10 a ,36 | Pone el suelo | Tablas, una a una (`_a`) |
| ,36 a ,80 | Levanta paredes | Suben dando la vuelta al edificio, con andamio (`_b`) |
| ,80 a 1 | Mete los muebles | La pieza acabada va apareciendo |

- **Material.** `Casa.acopio`, de 0 a 1, dice cuánto ha llegado. El trabajo no pasa de `Casa.tope`. Lo traen quienes construyen, viaje a viaje desde el almacén, y quienes vuelven de talar, que lo sueltan al pie de la obra. El montón de al lado crece y mengua.
- **Tiempo.** Con ventisca se para, salvo el muro. Unas horas al fundar; entre uno y dos días después.
- **Sitio.** `porSitio` dice qué cambia: junto al fuego se vive mejor, pegado al muro se duerme peor, la torre alcanza más desde el borde, y cerca del almacén se acaba antes.
- Lo que crece (`_creciendo`) sustituye lo viejo por lo nuevo sin dejar de usarse.

Se pinta en `lib/aldea_obra.dart` y se calcula en `_construye`.

### Cambiar o añadir una pieza

1. En `herramientas/pintor`, una función que la dibuja: `edificios.py`, `viejas.py`, `trastos.py`, `lugares.py`, `gente.py` o `fichas.py` (animales y criaturas).
   Un cuarto con la planta que se quiera es `recinto`: se le dan las esquinas, las puertas, las ventanas y los suelos.
2. Una línea en `hornea.py`. Si algo no cabe en su lienzo, lo avisa.
3. `python3 hornea.py nombre` la pinta sola. Hacen falta `skia-python`, `numpy`, `scipy` y `pillow`.

### El valle

Es un solo mapa: se aleja hasta ver el valle entero (`Mundo.delValle`) y se acerca hasta la aldea (`Mundo.justa`), con la lupa, con dos dedos o tocando. Cada partida tiene su terreno (`Terreno`): el lago, los cerros y los sitios cambian de lado. Lo que nadie ha pisado sale con niebla.

- **Lo que se mueve:** expediciones por su camino, barcas en el agua y la horda, que se ve venir desde el mediodía. Si viene por fuera de la pantalla, una flecha roja dice por dónde.
- **Los perdidos** tienen un bocadillo amarillo por encima de los árboles. Verde, si ya va alguien.
- Los nombres de los sitios van en letra normal, por encima de todo.

### Curiosidades

Cosas sin sentido, una por día los primeros doce días: un pingüino con maleta, un sofá en venta, un muñeco que cada mañana está más cerca. Se tocan, sueltan una frase y se cuentan. No dan ni quitan nada. Están en `lib/aldea_gracias.dart`, también las del valle.

### Luz y estaciones

- La luz viene del nordeste. Las sombras caen todas al mismo lado y van en una capa, así que no se suman.
- De noche el mapa se tiñe de azul y solo guarda su color lo que alumbra algo: el fuego, los faroles y las casas con gente.
- Se empieza en otoño, la nieve cuaja poco a poco y en primavera vuelve el verde. Es el premio.

### Edificios

Cada uno se reconoce por su planta y por lo que tiene dentro: la cruz y las camillas de la enfermería, los sacos del almacén, el banco del taller, los pupitres de la escuela. Con cada nivel gana cuartos y cambia de material: troncos, yeso con el ladrillo asomando y piedra, siempre con postes claros. Ninguna es una caja: la cabaña es una ele, una ele al revés o una te, con dos dormitorios y una sala con su fuego; las demás se parten en cuartos con tabiques. Las tiendas son cuatro distintas (campaña, yurta, dos canadienses y la larga con toldo). La torre crece de vigía a dos alturas y a torreón redondo; el huerto acaba en un jardín de cristal con estanque, y el calabozo tiene tres celdas y el cuarto de la guardia. Tienen porche, chimenea por fuera, tarimas y enredadera, y cada una está un poco torcida (`giroDe`). La cabaña tiene tres variantes. Donde no caben los cuartos nuevos se usa la planta estrecha (`_estrecha`). Una obra pasa por cuatro fases.

**Las camas.** `lecho` (y `catre`, en las tiendas), en `edificios.py`, dibuja una cama y apunta en `piezas.json` dónde queda la almohada y hacia dónde los pies. El mapa acuesta ahí a cada cual (`Mundo.camaDe`). Para cambiar una planta basta con mover el `lecho` y volver a hornear; `test/aldea_piezas_test.dart` avisa si faltan camas para la gente que cabe.

### Muro

Empalizada, troncos dobles y piedra. Mejora tramo a tramo, así que durante días conviven dos muros. Los tramos dañados se ven astillados y los rotos dejan hueco.

### Gente

Personas vistas desde arriba, con piernas, brazos que se doblan, manos y el traje de su oficio: piel de lobo quien caza, sueste quien pesca, yelmo con penacho quien hace guardia. La sombra va cortada, como en un tebeo; nada de brillos de juguete. Quien duerme enseña la cara. El pañuelo dice la facción. Quien es menor es más pequeño. Tú llevas aro dorado y corona, y nadie más. La cara, en grande, sale en la ficha y al hablar.

| Para | Dónde |
|---|---|
| Cambiar el gorro, el traje o la herramienta de un oficio | `gorro`, `traje` y `util`, en `gente.py` |
| Cambiar cómo se mueve | `minion`, en `lib/aldea_minions.dart`. Se dice dónde va cada mano y el codo se dobla solo |

Un gesto se compone de tres cosas: la postura (`Pose`), lo que salta (astillas, chispas, agua) y lo que cambia alrededor (el árbol tiembla y cae). Están en `_gestoDe`, en `lib/aldea_escena.dart`.

### Huellas

Quien camina deja huella: la gente, suela y tacón, izquierda y derecha; los animales y las criaturas, la suya. Se borran con las horas, y antes si hay ventisca. Cada mañana amanecen junto al muro tres rastros de animales que no se ven en el juego. Al tocar unas huellas se lee de quién son, hacia dónde van, de cuándo y en qué se conocen. Lo que se lee sale del rastro: nunca es un adorno falso.

Una huella nueva es una línea en `Pisa`, en `lib/aldea_huellas.dart`: nombre, señal, tamaño, forma de andar y dibujo. Todas van en una sola imagen, así que pintar mil cuesta como pintar una.

### La aldea de antes

En los solares libres quedan casas de otra gente: plantas en ele y en te, con varios cuartos, helechos por dentro y vallas de cuerda. No cambian las reglas. Al construir en un solar, su casa vieja desaparece.

| Para | Dónde |
|---|---|
| Añadir una planta | Una línea en `VIEJAS`, en `herramientas/pintor/viejas.py`, y `Vieja.plantas` en `lib/aldea_viejas.dart` |
| Decidir dónde salen | `viejasDe`, en `lib/aldea_viejas.dart` |

### Movimiento

- Nada se mueve porque sí: si algo se mueve, alguien está haciendo algo.
- Un golpe dura entre 1,1 y 2,1 segundos. Las piernas se mueven según lo que se ha andado (`zancada`), así que nadie corre en el sitio. Lo que salta se apaga antes del siguiente.
- Lo que cambia se nota: una casa terminada levanta polvo y dice su nombre; un hinchado que revienta sacude la vista.
- Si el móvil pide menos movimiento, se quitan nieve, humo y zetas.

## Cómo va una partida

1. **Fundar** (`aldea_fundacion`): tú, cuatro minions y un claro. Cinco pasos: fuego, encontrar al resto, almacén, techo y muro. Con el botón se tarda de 3 a 6 días.
2. **Cartas** (`aldea_ventajas`): una de tres al empezar y otra tras cada horda. Hay 31.
3. **Hordas** (`aldea_hordas`): cada siete días, con una plaga distinta por partida (muertos, setas o bichos), cada una con su manía y su jefe.
4. **Historia** (`aldea_trama`): una de cuatro por partida, con encargos y decisiones que vuelven.

Medido con `herramientas/aldea.dart`, de 63 a 112 partidas por casilla en el suave y el duro. El cruel es de una versión anterior:

| Llega a primavera | Suave | Duro | Cruel |
|---|---|---|---|
| Solo pulsando el botón | 98 % | 55 % | 22 % |
| Jugando bien | 100 % | 96 % | 78 % |

La perilla es `oleada`, en `aldea_hordas`.

### El tiempo

Un paso son diez minutos de los suyos. Cuántos pasos caben en un segundo lo dice `ritmos`, en `aldea_jornada`, y no toca la dificultad.

| Velocidad | Lo que dura un día entero |
|---|---|
| ×1 | 2 min 20 s |
| ×2 | 1 min |
| ×3 | 25 s |
| Dejar pasar el rato | 15 s, y se para si hace falta alguien |

- De noche, si no pasa nada, el tiempo corre el triple. Con un ataque baja solo a ×1.
- Si vas andando, nunca va más lento que ×2: no se hace esperar a quien juega.
- Cada persona lleva su reloj, con hasta media hora de diferencia. Hay quien madruga y a quien se le pegan las sábanas.
- A la una se para a comer. Quien está cerca va al fuego; el resto come donde trabaja. Las guardias no paran.
- Con la carga llena se anda más despacio. Un rato libre dura al menos media hora.
- Al tocar a alguien se lee qué hace y cuánto lleva (`tarea`). En el mapa, el anillo se va llenando.

Si cambia lo que carga cada oficio (`cupo`), lo que produce se vuelve a igualar con `viajes`.

### Lo que pasa sin parar la aldea

`lib/aldea_apuros.dart` son las reglas y `lib/aldea_globos.dart`, lo que se ve. Hay dos clases de `Pendiente`:

- **Asunto:** espera una respuesta tuya. Si no llega, decide otra persona según lo que ella es, y se cuenta.
- **Apuro:** pasa en un punto del mapa y se arregla mandando a alguien.

```
Pendiente { id, clave, desde, hasta, asunto?, sitio?, otro, quien, faena, visto }
cuadra(x, p) = ,42 + oficio (,3) o destreza (,14) + rasgo a favor (,22) - rasgo en contra (,28)
             + (salud - 70) / 300 + (ánimo - 50) / 400 + trato con quien lo pasa mal / 250      // de ,08 a ,96
```

Solo paran el tiempo las escenas: votar, el consejo, la hoguera, el misterio de la puerta, una despedida y lo que decides lejos de casa (`_para`).

| Número | Vale | Si se pasa | Si se queda corto |
|---|---|---|---|
| Horas para contestar | 4 pelea, 5 mordida, 8 protesta, 16 plan, 30 historia, 10 lo demás | No hay prisa ninguna | Se decide sin ti y da rabia |
| Horas para mandar a alguien | de 3 (fuego) a 9 (muro) | Lo mismo | No da tiempo a leer |
| Un apuro cada | 1 o 2 días, uno a la vez, de 8 a 17 h | «Muy lioso» | Media hora mirando sin nada que hacer |
| Tiempo con un globo abierto | ,3 pasos por segundo (`despacio`) | Se acaba el plazo mientras lees | Parece parado |
| Con algo pendiente | ×2 como mucho | Se pasa sin verlo | Cansa |

**Casos que hay que vigilar**

- De noche y durante un ataque, los plazos esperan. No sale ningún apuro con la horda cerca.
- Se muere o se va la persona de la que trata: el aviso desaparece.
- A quien mandaste le muerden o le encierran por el camino: el apuro vuelve a quedar libre.
- Nadie puede ir: se dice, y al acabar el plazo pasa lo que tenga que pasar.
- A mitad del plazo, alguien que te aprecia y lo ve claro puede ir por su cuenta.
- Partida guardada de antes: no trae pendientes y se abre igual.

**Está bien si…**

- Ningún aviso llega a la mitad de abajo de la pantalla con la letra normal, ni tapa el sitio del que habla.
- Nadie muere de un apuro.
- Solo con el botón, en invierno duro, se llega entre el 50 y el 70 % de las veces. Sin atender nada, bastantes menos.

Se mide con `dart run herramientas/aldea.dart 45 "solo el botón" duro alpaso`, y sin contestar nunca, con `desatiende` en vez de `alpaso`.

### Las cicatrices

Un mal día abre una herida. Sale como un apuro más: si alguien va a su lado, no queda nada. Si en dos días no va nadie, queda una cicatriz. Todo está en `Marca` (`lib/aldea_cicatrices.dart`): qué la abre, qué trabajo evita y qué la cura. Su dibujo está en `_marca` (`lib/aldea_retrato.dart`).

- Con la cicatriz evita ese trabajo y se le da peor. Si vuelve y le sale bien, la supera, y desde entonces se le da mejor que antes.
- En la cara, la que duele va en su color. La superada va en oro, como una taza arreglada.
- Como mucho tres por persona, y ocho días entre una y otra.

### La crónica y el libro

Cada partida acaba en una página: un título, tres frases y un epitafio. Sale de lo que ha pasado (`lib/aldea_cronica.dart`): lo peor, cómo erais y qué fue de tres personas. En 82 partidas en duro no se repitió ninguna.

En la portada, «Tu libro» guarda las 30 últimas y las doce leyendas: finales que hay que buscarse. Las que faltan enseñan solo la pista. Una leyenda conseguida no se pierde aunque se borre su crónica. Para añadir una, una línea en `Leyenda` y su condición en `leyendas`.

### Alguien abrió la puerta

Una noche de ataque, desde el día 9, alguien descorre el cerrojo desde dentro. Pasa una o dos veces por invierno, y se juega así:

1. **La noche.** Es de verdad: quien abre anda hasta la puerta y entran por ella. Quien mire el mapa puede verlo.
2. **La mañana.** La puerta sigue abierta, con pisadas. En ella hay dos pistas, y cuatro personas bajo sospecha.
3. **Las preguntas.** Cada cual cuenta lo suyo, y hay hasta dos testigos. No gastan la charla del día. Si alguien calla, es por cariño, por miedo o porque no te aprecia.
4. **El fuego.** Reúnes a la gente cuando quieras, y como tarde a los dos días. Dices un nombre o te callas; entonces lo dicen los demás, y señalan a quien peor les cae.
5. **La verdad.** Si aciertas, cuenta por qué lo hizo y decides qué hacer. Si fallas, se sabe a los dos días y te dice qué pista lo desmentía.

La regla es una: **solo miente quien abrió**. Hay cinco clases de pista: huella, sombra, «vi a», «estuve con» y «su cama estaba vacía». Cada una guarda en `cabe` a quién podría señalar. `_urde` solo da por bueno un caso si todas juntas dejan a una persona, si las de la puerta no bastan y si a quien miente no se le nota por ser distinto.

El motivo sale de lo vivido: lo que más le duele de ti, su facción, el miedo o la compasión.

### La película del invierno

Al llegar la primavera, o al acabar la partida, la aldea crece otra vez desde el claro vacío en veinte segundos. Se para en los seis momentos que mejor la cuentan. Después sale un cartel con la historia, quién se acuerda de ti y el código del valle. Una vez por semana hay otra de ocho segundos, y la larga se puede ver cuando se quiera en «La aldea».

- **No se graba vídeo.** `Rollo` apunta cada hora solo lo que cambia: casas, muro y quién está. `_rueda` guarda cada momento gordo. Un invierno entero ocupa menos de 1 KB en la partida.
- **Se representa con un doble.** `Plato` es una copia de la aldea y `pon(t)` la deja como estaba en ese segundo. El mapa la pinta como a cualquier otra. Mirarla no cambia nada de la partida.
- **El montaje se elige solo** (`mejores`): cada clase de toma tiene un `peso`, y repetir clase resta.
- **Todo lo que se lee pasó de verdad.** Lo que recuerdan sale de sus recuerdos (`deTi`), no de frases inventadas.
- **El código** (`codigoDe` y `valleDe`) lleva la semilla, el invierno y una comprobación en siete letras. Da el mismo valle, la misma gente al empezar y la misma dificultad. A partir de ahí, el tiempo y las hordas cambian según lo que se decida. No pasa por internet.

Las partidas de antes de la 0.36 empiezan a apuntar el día que se abren.

### Poner algo por delante, y lo que cuesta

Las cuatro prioridades son sectores: `calor`, `comida`, `obras` y `cuidados`. Defensa y saber siguen en Economía. Caben dos a la vez.

```
prioridades: List<Sector>        // como mucho dos
prisa(s): 0..8                   // días seguidos por delante; baja uno por día al dejarlo
agobio(p) = max(0, prisa - 4)    // 0..4, para quien trabaja en ese sector
  rinde  × (1 - ,02 · agobio)
  ánimo  - 1,5 · agobio          // «Lleva días sin parar»
  apoyo  - ,8 · agobio           // «Le metes prisa todos los días»
```

| Número | Vale | Si se pasa | Si se queda corto | Cómo se mira |
|---|---|---|---|---|
| Viajes por obra | total / 6, de 2 a 8 | Una persona sola no acaba nunca | No se ve acarrear | Horas por edificio |
| Trabajo en obra | × 1,6 | Aparece de golpe | La aldea no crece | Lo mismo |
| Días sin coste | 4 | La prisa sale gratis | Solo con el botón se pierde siempre | `dart run herramientas/aldea.dart` |
| Zona de tala | 3,6 casillas | Da igual dónde se toque | Se agota en un día | Avisos de «ya no quedan árboles» |

**Casos que hay que vigilar**

- Una sola persona construyendo: tiene que alternar viaje y trabajo, y no quedarse esperando material.
- Muere quien llevaba las tablas: ese viaje se pierde y otra persona hace el siguiente.
- El solar elegido deja de estar libre: la obra va al mejor que quede.
- La zona de tala se agota: se borra sola y se cuenta.
- Aldea sin nadie en un sector: el medidor lo dice, y al ponerlo por delante cambia el reparto.

**Está bien si…**

- Ninguna obra avanza sin que alguien haya llegado a ella con material.
- Con la aldea tranquila, el centro del mapa queda libre.
- Se puede jugar un invierno entero sin abrir el menú de las tres rayas.
- Con la prisa puesta más de cuatro días, la gente lo dice.

## Salir de casa

Al irte cambian tres cosas, y conviene no mezclarlas:

1. **El camino** (`_EnCamino`): el mapa grande a pantalla completa y, encima, tu grupo. De noche, la fogata (`NochePintor`). En casa pasa el tiempo, pero no se enseña nada de lo que ocurre allí. Quien se queda al mando decide según su carácter y lo cuenta a la vuelta.
2. **Las ruinas** (`_EnSitio`): un segundo son cinco minutos. Se toca un rincón y se elige cómo mirarlo. Arriba siempre está lo que obliga a decidir: luz, ruido, carga y salud.
3. **Otra aldea** (`_EnSitio`): la misma pantalla, con el trato donde iba el ruido. Una lupa es «se puede rebuscar» y un ojo es «se puede mirar». El suelo sale del mismo sombreador que el valle (`_pisoDe`).

El motor de las visitas (`Visita`) no sabe nada de la pantalla: `ticSitio` avanza un minuto y `herramientas/aldea.dart` lo usa igual que el móvil.

## Lo que pasa por dentro

Siete sistemas, cada uno en su archivo. No hay ningún modelo de lenguaje en el móvil: son tablas escritas a mano y sumas que se pueden leer.

1. **La mente** (`aldea_mente`): lo que se recuerda deja huella. De noche se asienta en lo que valora cada cual (libertad, igualdad, orden) y, si empuja mucho, le da la vuelta a un rasgo. Siempre con un porqué que se enseña.
2. **Los hechos** (`aldea_hechos`): un hecho tiene varias lecturas. Cada persona se queda con la que mejor encaja con lo que valora, su carácter, su miedo y lo que siente por ti. Luego la cuenta junto al fuego.
3. **Los propósitos** (`aldea_afan`): nacen de lo vivido, ocupan la tarde (de 18 a 20 h) y acaban bien, mal o dejándolo.
4. **Los años** (`aldea_anos`): `dia` nunca vuelve atrás; el día de este invierno es `diaInv`. Para enseñar un día se usa siempre `cuando(d)`.
5. **El cerebro** (`aldea_cerebro`): una IA muy pequeña, dentro del móvil. Cada persona tiene siete ideas (seguir, charlar, descansar, coger comida sin permiso, echar horas, vigilar, cuidar) y siente diez cosas, la última «sabe que le obligas». Son 70 pesos, un byte cada uno. Dos veces al día elige la idea que más promete, mira cómo le ha ido de verdad y corrige los pesos. «Bien hecho» y «Así no» también los corrigen, y un poco los de quien mira. Junto al fuego se imita a quien se aprecia, y quien nace se parece a sus padres.
6. **Las hordas** (`aldea_hordas`): apuntan por qué lado hicieron más daño y vuelven por ahí. Una barricada en ese lado reduce el daño a la mitad esa noche.

7. **La memoria y la conciencia** (`aldea_conciencia`). Un recuerdo vuelve si es reciente, si pesó o si viene a cuento, y recordarlo lo refresca. De noche cada cual junta los suyos y saca una idea general, por ejemplo «Aquí se hace lo que tú digas». Y lleva la cuenta de lo que hace sin querer (`ataduras`): el oficio que le mandaste, las normas que no quiere, estar bajo encierro. Con eso se da cuenta, o no, de que le obligas. Quien lo sabe trabaja peor, disimula cuando no miras y, si no tiene miedo, se planta. Quien tiene miedo te dice que sí.

Con `conciencia = false` se apaga el séptimo. `dart run herramientas/aldea.dart conciencia 40` mide si se dan cuenta de verdad, en 40 partidas:

| Le cambias de oficio… | Lo sabe a los 4 días | A los 14 | Rinde |
|---|---|---|---|
| Mandándoselo | 51 % | 77 % | 86 % |
| Mandándoselo y hablando después | 3 % o menos | 3 % o menos | 101 % |
| Pidiéndoselo (la mitad dice que no) | 0 % | 0 % | 101–103 % |
| A quien nadie obliga | 0,1–0,3 % | 0,1–0,3 % | – |

Con `cerebros = false` se apaga el quinto. `dart run herramientas/aldea.dart cerebro` mide si aprende:

| Medida, invierno suave | Días 1 a 8 | Días 30 a 42 |
|---|---|---|
| Sin aprender: cómo les sale lo que eligen | 0,18 | 0,16 |
| Aprendiendo | 0,19 | 0,21 |
| Cuánto fallan al prever, aprendiendo | 0,16 | 0,09 |
| Veces que cogen comida sin permiso, si las corriges | 1,9 % | 0,9 % |
| Lo mismo, si las alabas por ello | 4,3 % | 19,4 % |

Con `pensando = false` se apagan los tres primeros. Sirve para medir qué aportan.

Cómo se enseña:

- Lo nuevo llega poco a poco: la primera noticia lo explica, las leyes de noticias y de saber salen cuando ya hacen falta, y la primera partida empieza sin preguntar nada, con tres tarjetas de una frase.
- Una noticia son una barra partida, un número por lectura y la frase tal como se dice. El color nunca va solo.
- La raya de la ficha es cómo era al llegar. Lo que se ve entre la raya y la barra es lo que ha cambiado.
- Un propósito que no te han contado se insinúa por lo que hace, sin decir cuál es.

## Recetas

| Quiero añadir… | Dónde |
|---|---|
| Un edificio | Una línea en `Edificio` (`aldea_datos`), su dibujo en `herramientas/pintor` y su nombre en `casa` (`aldea_casas`). Por qué lo querría la gente, en `proyectos` (`aldea_evolucion`) |
| Una ventaja | Una línea en `Ventaja` (`aldea_ventajas`), su efecto con `tiene(…)` donde toque y su icono, `assets/aldea/v_….webp` |
| Un consejo | Una línea al final de `_consejos` (`aldea_mando`): cuándo sale y qué dice |
| Una clase de criatura | Una línea en `Muerto`, cuánto sale en cada `Plaga` (`aldea_datos`), lo que hace en `_mueve1` (`aldea_hordas`) y su dibujo en `fichas.py` |
| Una historia | Un valor en `Trama` y su lista de capítulos en `aldea_trama` |
| Un oficio | Una línea en `Oficio`, su sector en `_de` y su puesto en `_tajo` (`aldea_evolucion`), su color y su gorro en el mapa (`aldea_minions`), su gorro en `_gorro` (`aldea_retrato`) y su gesto en `_gestoDe` (`aldea_escena`) |
| Un sector de la economía | Una línea en `Sector`. El mando sale solo |
| Una ley | Una línea en `Ley`. Si es de dinero, también en `_leyesEconomia` (`aldea_paneles`) |
| Un tema de conversación | Una entrada en `temas` (`aldea_charla`): cuándo le pasa, qué dice y qué puedes contestar. Con `promete`, la respuesta queda apuntada. La prueba «cada tema se puede abrir» lo comprueba sola |
| Una vivencia que marque | Una línea en `_huellas` (`aldea_mente`): cómo empieza el recuerdo, hacia qué rasgo tira y qué hace valorar |
| Una noticia | Una entrada en `sucesos` (`aldea_hechos`) con dos lecturas o más, y una llamada a `sucede` donde pase. Al menos una tiene que dejarte bien |
| Un propósito | Una línea en `Afan`, cuándo nace en `_posibles`, dónde se pone en `_lugarAfan`, cómo acaba en `_logra` (`aldea_afan`) y cómo lo confiesa en `_confiesa` (`aldea_charla`) |
| Una clase de pista | Su texto y su `cabe` en `_urde` o `_declara`, y cómo se explica en `_explica` (`aldea_caso`). La prueba «todos los casos tienen una sola respuesta» lo comprueba sola |
| Una toma de la película | Un valor en `Toma` con su peso y su sitio en `_donde` (`aldea_rollo`), una llamada a `_rueda` donde pase y su icono en `_iconoToma` (`aldea_cine`) |
| Un motivo para abrir la puerta | Un valor en `Motivo`, cuándo empuja en `_ganas` y cómo lo confiesa en `_confesion` (`aldea_caso`) |
| Una prueba de invierno | Una línea en `Prueba` (`aldea_anos`) y su número donde toque en `aldea_reglas` |
| Una época | Una línea en `Epoca` y lo que pide, en `pide` (`aldea_anos`) |
| Una clase de promesa | Un caso en `diceDe` y otro donde se comprueba si se ha cumplido (`aldea_trato`) |
| Algo que cuente como obligar | Cómo empieza el recuerdo, en `_aLaFuerza`, o una línea en `ataduras` (`aldea_conciencia`) |
| Una conclusión que puedan sacar | Una línea en `Cree`: qué piensa, qué recuerdos la prueban y cuáles la desmienten |
| Un icono | El dibujo original en una carpeta, `python3 iconos.py carpeta` y su nombre en `Icono('…')` |
| Una curiosidad | Otra `Gracia` al final de `gracias` (`lib/aldea_gracias.dart`): su frase, sus dibujos y, si quiere, sus marcas en la nieve. El sitio se busca solo. Siempre al final: el orden guarda cuáles se han visto |
| Un sitio al que ir | Una línea en `Sitio` (`aldea_datos`) y sus seis rincones en `_parajes` (`aldea_visita`): nombre, dónde está y cuánto se tarda. El dibujo de cada rincón, en `herramientas/pintor/lugares.py` |
| Algo que pasa al rebuscar | Un caso en `_caso`, con su asunto `sitio_…`, y su respuesta en `_respondeSitio` (`aldea_visita`) |
| Una conversación de otra aldea | Una entrada en `temasAjenos` (`aldea_ajena`), igual que las de casa. La clave empieza por `j_` |
| Una escena de otra aldea | Una entrada en `escenasAjenas` (`aldea_ajena`): cuándo toca, qué cuenta y qué hace cada respuesta |
| Un apuro | Una entrada en `apuros` (`aldea_apuros`): dibujo, frase, horas, a quién se le da bien, a quién le cuesta, dónde es y qué pasa si sale bien, si sale mal y si no va nadie |
| Un animal | Una línea en `Especie`, lo que hace en `Animales` (`aldea_animales`) y su dibujo en `herramientas/pintor/fichas.py` |
| Una manera de trabajar | Su nombre en `maneras` (`aldea_aprende`). Cuál funciona mejor lo sortea cada aldea |
| Un paso de «Ahora» | Una función en `_pasos` (`aldea_guia`), en su sitio según lo que urja: cuándo toca, qué frase, qué botón y qué hace. Después, `dart run herramientas/aldea.dart 40 "solo el botón"` |
| Una idea que pueda tener la gente | Una línea en `Idea`, sus pesos en `_instinto`, dónde se hace en `_haceIdea` y lo que da en `_vive` (`aldea_cerebro`) |
| Algo gracioso en el valle | Otra al final de `graciasValle` (`aldea_gracias`) |
| Un color | Un nombre en `Tono`. Nunca dentro de un panel |

## Sí y no

| Sí | No |
|---|---|
| Decir quién pide una obra, por qué y qué cuesta | Colocar cada casa a mano |
| Enseñar la reserva como un montón que crece | Un número flotando sobre el mapa |
| Avisar con el botón que lo arregla: «Más gente a por leña» | «Error: sin constructores» |
| Dibujos, nombres y textos propios | Copiar los de otro juego |

## Pendiente

- No se ha probado en un móvil de verdad: faltan por confirmar la fluidez y el tamaño de los dedos.
- El lector de pantalla lee los paneles, pero no describe el mapa.
