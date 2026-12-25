# Sobremesa

Tres juegos en una app Flutter para Android e iOS. Sin cuentas y sin anuncios. El póker entre móviles va por la wifi. Los duelos de Pólvora, por internet con invitación, por Bluetooth o por la wifi; solo los de internet usan un servidor, que pasa los mensajes y no guarda la partida.
La ficha para las tiendas está en [docs/descripcion.md](docs/descripcion.md).

![Pantallas](docs/pantallas.png)

| Juego | En una frase | Jugadores |
|---|---|---|
| **Pólvora** | Ajedrez a cuchillo en un tablero de 8 × 8, y ninguna partida se repite. Se gana al comerse al rey, que lleva chaleco. Cada bando tiene tres barreras para cortar el paso, y las armas, los poderes y las almas se estrenan de una en una, partida a partida. El móvil se ajusta a quien juega. Además, una aventura de cuatro capítulos con tu propia banda, una mazmorra en solitario con cartas, acertijos de una sola pieza con contrarreloj y partidas cortas en tableros pequeños | 1 contra el móvil, o 2: por internet, por Bluetooth, por la wifi o en un solo móvil; a solas, también la aventura, la mazmorra, los acertijos, el combate de hoy y un asalto de nueve tableros con jefes |
| **Empalizada** | Simulador de gobierno. Un valle pintado, visto desde arriba. Empiezas en un claro con cuatro minions, buscas a los demás, levantas la aldea y aguantas las hordas hasta la primavera. Siempre hay una frase que dice qué pasa y un botón que lo hace. Vives entre ellas con tu propio personaje: hablas, prometes, regalas y te ganas a cada una, o te haces enemigos. Aprenden solas y hay animales. Tú llevas la economía y las decisiones gordas; la aldea crece sola, de cuatro tiendas a una villa de piedra. Democracia, dictadura o comunismo, facciones que se organizan solas, máquinas en las puertas, expediciones a las que puedes ir en persona y otras tres aldeas que puedes visitar, hasta la primavera. Lo que viven les cambia el carácter, cada cual entiende las noticias a su manera y tiene sus propios planes. Alguna noche alguien abre la puerta desde dentro, y te toca averiguar quién. Al llegar la primavera se ve la película de lo que habéis vivido, con un cartel para compartir y un código para que otra persona juegue el mismo valle. Hasta cinco inviernos separados por años | 1 |
| **Póker** | Se aprende jugando: ocho clases y consejos en plena partida. Seis tipos con fichas de mentira, mesa de fieltro y tomates que volar. Quien queda en último lugar paga prenda | 1 contra hasta cinco rivales de la app, sin internet; de 2 a 6 en un solo móvil que se pasa; o cada cual con el suyo en la misma wifi |

## Dónde se cambia cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Reglas de un juego | `lib/*_reglas.dart` (Dart puro, sin pantallas) |
| La pantalla de un juego | `lib/poquer.dart`, `lib/polvora.dart`, `lib/aldea.dart` |
| El icono de la app en el móvil | `docs/logo.png`, y después `python3 herramientas/icono.py` |
| La portada | `lib/portada.dart`: una rueda que se gira con el dedo. Cada juego es una línea de `_mundos`: nombre, letra, color, escena y lo que se cuenta de él |
| Lo mínimo que puede medir una letra o un botón | `letraMinima` y `dedo` en `test/medidas.dart`. `test/recorrido_test.dart` abre las pantallas en tres tamaños y falla si algo es más pequeño o no cabe |
| Leyes (`Ley`), terrenos, armas (`Arma`, con lo que sale cada una), cada cuántas bajas se gana una pistola (`cadaPistola`), premios de la máquina (`Suerte`), cosas del suelo (`Cosa`), cartuchos, poderes, almas (`Mejora`), recetas de la forja (`Receta`), retos, jefes, tableros y precios de Pólvora | `lib/polvora_reglas.dart`, y después `dart run herramientas/polvora.dart asalto` (o `azar`, `palanca`, `cartas`, `piezas`, `duelo`, `profundidad`, `tiempo`) para medir el equilibrio |
| Oficios, leyes, edificios, inventos y armas de Empalizada | `lib/aldea_datos.dart`: listas de nombres, textos y números. Añadir una ley o un edificio es añadir una línea; su efecto especial, si lo tiene, va en `lib/aldea_reglas.dart` |
| Cómo siente, recuerda y actúa la gente de Empalizada | `razonesApoyo` y `razonesAnimo` en `lib/aldea_reglas.dart`. La pantalla enseña esas mismas razones. Después, `dart run herramientas/aldea.dart` |
| Facciones, consejo y plan de Empalizada | `lib/aldea_poder.dart`. Qué defiende cada facción, lo duro de cada invierno y las clases de zombi son números en `lib/aldea_datos.dart` |
| Máquinas, expediciones y otras aldeas de Empalizada | `lib/aldea_mundo.dart`. Lo que cuesta y hace cada máquina, y lo que hay en cada sitio, son números en `lib/aldea_datos.dart` |
| Irte tú de viaje: quién se queda al mando y qué decide | `lib/aldea_salida.dart` |
| Lo que hay y lo que pasa en las ruinas | `lib/aldea_visita.dart`. Se mide con `dart run herramientas/aldea.dart 20 viajero duro` |
| La gente, los tratos, las conversaciones y las escenas de las otras aldeas | `lib/aldea_ajena.dart` |
| Cómo se ven las ruinas y las otras aldeas | Las piezas, en `herramientas/pintor/lugares.py`; la cámara y el pintado, en `lib/aldea_sitio.dart`; botones y paneles, en `lib/aldea_camino.dart` |
| Cómo crece la aldea de Empalizada: quién hace qué, qué se construye y por qué, el muro, las camas y por dónde se anda | `lib/aldea_evolucion.dart`. Los sectores, las etapas y lo que cuesta cada nivel son números en `lib/aldea_datos.dart` |
| La mesa de obras de Empalizada: qué se levanta, dónde y en qué orden | Las reglas, `lib/aldea_cola.dart`. La pantalla, `lib/aldea_mesa.dart`, y su plano a tinta, `lib/aldea_plano.dart`. Se mide con `dart run herramientas/aldea.dart obras` |
| Las cicatrices, la crónica final y las leyendas de Empalizada | `lib/aldea_cicatrices.dart` y `lib/aldea_cronica.dart`: dos listas, una línea por cada una. El libro, `lib/aldea_libro.dart`. Se mide con `dart run herramientas/aldea.dart cronicas` |
| Cómo se ve crecer una obra de Empalizada, los solares y la zona de tala | `lib/aldea_obra.dart`. Cuánto tarda y cuántos viajes pide, `Casa` en `lib/aldea_reglas.dart` y `_construye` en `lib/aldea_evolucion.dart` |
| Lo que hay encima del mapa: la franja del día, los medidores y el aviso | `lib/aldea_vista.dart` |
| Las caritas | `lib/aldea_caritas.dart`: una línea por carita |
| Las huellas de Empalizada y lo que se lee al tocarlas | `lib/aldea_huellas.dart`: una línea por animal |
| Lo que se oye en Empalizada: música, ambiente y golpes | Los sonidos, `herramientas/sonidos_empalizada.py`: una función por sonido. Cuándo suena cada uno, `lib/aldea_oido.dart` |
| Las casas abandonadas de la aldea | `herramientas/pintor/viejas.py` y `lib/aldea_viejas.dart` |
| Edificios, muro, vehículos y trastos de Empalizada | Los pinta `herramientas/pintor`. Uno nuevo es una función en `edificios.py`, una línea en `hornea.py` y ejecutar `python3 hornea.py nombre`. Qué pieza le toca a cada cosa, en `lib/aldea_casas.dart` y `lib/aldea_lugares.dart` |
| La gente de Empalizada en píxel: mapa, fichas, oficios y avisos | `herramientas/pintor/cuadrilla.py`: el cuerpo es común, cada oficio es una función con lo que lleva a la espalda. Ejecútalo y rehace la hoja. En el juego, `Figura` y `Muneco`, en `lib/aldea_minions.dart` |
| Empezar de cero, las cartas de ventaja, las hordas y las historias de Empalizada | `lib/aldea_fundacion.dart`, `lib/aldea_ventajas.dart`, `lib/aldea_hordas.dart` y `lib/aldea_trama.dart`. La dificultad se mide con `dart run herramientas/aldea.dart 50 "solo el botón"` |
| El botón «Ahora» de Empalizada: qué toca hacer | `lib/aldea_guia.dart`: una lista de pasos, de más a menos urgentes. Se mide con un robot que solo pulsa ese botón: `dart run herramientas/aldea.dart 40 "solo el botón" suave` |
| La memoria de cada persona de Empalizada, y si sabe que le obligas | `lib/aldea_conciencia.dart`. Se mide con `dart run herramientas/aldea.dart conciencia` |
| Menús, letra, iconos y caras de Empalizada | `lib/aldea_materiales.dart` (papel, tinta y sombra), `lib/aldea_piezas.dart` (todas las piezas), `lib/aldea_retrato.dart` (las caras) y `assets/aldea` (los iconos) |
| Cuánto dura el día de Empalizada, a qué hora hace cada cual lo suyo y qué se lee al tocar a alguien | `lib/aldea_jornada.dart` |
| Lo que pasa en Empalizada sin parar el juego: avisos con plazo y apuros a los que mandar a alguien | `lib/aldea_apuros.dart`: una lista. Añadir uno es añadir una entrada. Los globos que lo enseñan, en `lib/aldea_globos.dart` |
| Quién abrió la puerta de Empalizada: las pistas, los motivos y el juicio | `lib/aldea_caso.dart`. Lo que se ve, en `lib/aldea_juicio.dart` |
| La película del invierno de Empalizada, su cartel y el código del valle | Qué se cuenta y el código, en `lib/aldea_rollo.dart`. Lo que se ve, en `lib/aldea_cine.dart` |
| El cerebro de cada persona de Empalizada | `lib/aldea_cerebro.dart`. Se mide con `dart run herramientas/aldea.dart cerebro` |
| Por dónde vienen las hordas y las barricadas | `lib/aldea_hordas.dart` |
| El valle de Empalizada | Dónde cae cada cosa, en `lib/aldea_terreno.dart`; el suelo, en `lib/aldea_suelo.dart` y `shaders/valle.frag`; los árboles, en `lib/aldea_bosque.dart` |
| Las curiosidades de la nieve de Empalizada | `lib/aldea_gracias.dart`: una lista. Añadir una es añadir una entrada al final |
| De qué habla la gente de Empalizada | `lib/aldea_charla.dart`: una lista de temas. Añadir uno es añadir una entrada |
| Cómo cambia de carácter la gente de Empalizada, y cuándo una ley se vuelve costumbre | `lib/aldea_mente.dart`: la tabla `_huellas` dice qué deja cada vivencia |
| Cómo se entiende cada noticia y cómo corre | `lib/aldea_hechos.dart`: la tabla `sucesos` tiene las lecturas de cada hecho |
| Lo que se propone cada persona | `lib/aldea_afan.dart`: la lista `Afan` y, en `_posibles`, por qué nace cada propósito |
| Los años, las pruebas de cada invierno, qué pueblo sois y lo que queda de ti | `lib/aldea_anos.dart` |
| Cómo se ve todo eso | `lib/aldea_alma.dart`. Para medirlo: `dart run herramientas/aldea.dart mente` y `… anos` |
| Cariño, promesas, enemistades, regalos y tu personaje | `lib/aldea_trato.dart` |
| Cómo aprenden | `lib/aldea_aprende.dart`. Se mide con `dart run herramientas/aldea.dart trato` |
| Animales; bodas, entierros y paseos | `lib/aldea_animales.dart` y `lib/aldea_vida.dart` |
| Partidas guardadas de Empalizada | `lib/aldea_guardado.dart`: comprime y abre, también las de versiones anteriores |
| Gente y mapa de Empalizada | Las fichas, en `lib/aldea_minions.dart`. Lo que se ve, en qué orden y con qué luz, en `lib/aldea_mapa.dart` y `lib/aldea_capas.dart`. El gesto de cada oficio, en `lib/aldea_escena.dart` |
| Pantallas de Empalizada | `lib/aldea.dart` y `lib/aldea_paneles.dart`; hablar, regalar y la barra de persona, `lib/aldea_hablar.dart`; el objetivo, las cartas, las órdenes y los consejos, `lib/aldea_mando.dart`; los avisos, `lib/aldea_globos.dart`; la bienvenida y la tarjeta de cada sitio, `lib/aldea_ahora.dart`; el mapa del mundo, `lib/aldea_fuera.dart`. Botones, barras, tarjetas, letra y colores, una sola vez en `lib/aldea_piezas.dart`. Cómo se usa todo, en [`docs/empalizada-diseno.md`](docs/empalizada-diseno.md) |
| Reglas, ciegas y forma de jugar de la app en el póker | `lib/poquer_reglas.dart`, y después `dart run herramientas/poquer.dart 30 texas` (o el tipo que toque) |
| Los tipos de póker | `enum Tipo` en `lib/poquer_reglas.dart`: nombre, texto, cartas y descartes. El menú, la sala y la red los leen de ahí |
| Cómo se encuentran y hablan los móviles | `lib/red.dart`, para cualquier juego. La mesa de póker, `lib/poquer_red.dart`; el duelo de Pólvora, `lib/polvora_red.dart` |
| Mesa, tapetes (`Mantel`), fichas y efectos del póker | `lib/poquer_mesa.dart`. Caras y cosas que se lanzan, en `assets/caras/`. Sonidos, `herramientas/sonidos_poquer.py` |
| Clases de póker: cartas, lo que dice la maestra y lo que hay que tocar | `clases` en `lib/poquer_maestro.dart`. Las pruebas comprueban que cada clase acaba como dice |
| Los consejos en plena partida | `aconseja` en `lib/poquer_maestro.dart`, y después `dart run herramientas/poquer.dart consejos` para ver si sirven |
| Prendas, nivel de los rivales y duración de una partida | `lib/poquer_casa.dart`: listas de textos y números |
| Historia, personajes, combates y premios de la aventura de Pólvora | `lib/polvora_cuento.dart`: listas de textos y datos. Un combate nuevo es una `Opcion` más |
| Qué se estrena en cada combate, cicatrices, niveles, y cuánto se adapta la app a quien juega (`tino`) | `lib/polvora_viaje.dart`, y después `dart run herramientas/polvora_aventura.dart novato` (o `normal`, `experto`) |
| Qué entra en un duelo «Sencillo» y qué en uno «Con todo», y en qué orden se estrenan las cosas en el 8 × 8 (`estrenos`) | `Parte` en `lib/polvora_reglas.dart` |
| Tablero de 8 × 8: cuántas barreras (`cuantosMuros`), cuándo dan las doce (`doce`) y cuánto sube o baja el nivel (`Partida.ajusta`) | `lib/polvora_reglas.dart`; después, `dart run herramientas/polvora.dart grande 40` |
| Menús de Pólvora | `lib/polvora_menu.dart` |
| Letra, botones, cajas y decorados de todo lo que no es el tablero, a píxel como él | `lib/polvora_traje.dart`. Un icono nuevo son unas filas de letras más en `iconos`, en `lib/polvora_sprites.dart` |
| Por dónde viajan los mensajes entre móviles | Cada camino es una `Via`: la wifi, en `lib/red.dart`; internet, en `lib/red_lejos.dart`; Bluetooth, en `lib/red_cerca.dart`. El servidor de internet, `servidor/sala.js` |
| Los acertijos de Pólvora: cómo se hacen y lo difíciles que son | `lib/polvora_cadena_reglas.dart`. La pantalla, `lib/polvora_cadena.dart` |
| La mazmorra: cartas (`Truco`), quién baja, con qué mazo y qué maña (`Maestro`), encargos (`Encargo`), sótanos, vidas y dureza (`niveles`) | `lib/polvora_mazmorra_reglas.dart`, y después `dart run herramientas/mazmorra.dart`. La pantalla, `lib/polvora_mazmorra.dart` |
| Cuánto se despista la app en cada nivel de Pólvora | `cabezas` y `Cabeza.para` en `lib/polvora_reglas.dart` |
| Pantallas de la aventura | `lib/polvora_aventura.dart` |
| Quién vuelve a ayudar o a vengarse (`Cuenta`), las apuestas (`encargo`), la crónica y las siguientes vueltas (`Viaje.otra`) | `lib/polvora_viaje.dart` |
| Hallazgos: uno nuevo es una línea en `Hazana` y su condición en `hazanas` | `lib/polvora_hazanas.dart`. Los papeles que abren: `papeles`, en `lib/polvora_cuento.dart` |
| El repaso de una partida perdida | `tropiezo` en `lib/polvora_reglas.dart`; cómo se cuenta, `_Repaso` en `lib/polvora_album.dart` |
| Llevar piezas con el dedo, y cuánto vibra cada cosa | `TableroTactil._dedo` en `lib/polvora.dart`, y `coge`, `lleva`, `deja` y `_tacto` en `lib/polvora_escena.dart` |
| Qué apunta el cuaderno de pruebas | `lib/polvora_cuaderno.dart` |
| Lecciones de la escuela de cuchillo y pistas de la primera partida | `_lecciones`, `_pistas` y `_primerasGrande` en `lib/polvora.dart` |
| Figuras del tablero de Pólvora | `lib/polvora_sprites.dart`: cada letra es un píxel. Los aspectos salen de sumar 6 cuerpos, 6 adornos (`almas`), brazos, escudo, cuchillo, cesta y 8 armas |
| El salón, la luna y el público de Pólvora | `lib/polvora_salon.dart` |
| Cómo anda cada pieza (`_camina`), cómo apuñala (`_apunala` y `_punaladas`), cómo remata a cámara lenta (`_remata`), cómo ataca cada arma (`_tira`), colores, explosiones, lugares y frases de Pólvora | `lib/polvora_escena.dart`. Sonidos y música: `herramientas/sonidos_polvora.py` |

Para añadir otro juego: sus reglas, su pantalla, una escena más en `Portada` y su recorrido en `test/recorrido_test.dart`.

### Cómo va una mesa de póker

El móvil que abre la mesa (`Anfitrion`) reparte, lleva las reglas y escucha en el puerto 47113. Los demás (`Invitado`) mandan lo que tocan y reciben
solo lo que su asiento puede ver (`Mesa.vista`), un JSON por línea. Las pantallas no saben cuál de los dos tienen delante: usan `Silla`.
El póker va solo por la wifi.

### De dónde sale la profundidad de Pólvora

Pocas reglas que se multiplican. Seis piezas por seis almas (o ninguna) dan 42 formas de moverse y otros tantos poderes. Tres materiales, de tres en tres,
dan diez recetas justas. Y aun naciendo piezas, toda ronda acaba: desde la jugada `Arena.medianoche` las bajas ya no apagan la mecha, así que ninguna pasa de
`Arena.cota` (120 jugadas en un tablero de 5 × 6). Al cambiar una regla que toque lo que se guarda o se manda, sube la `version` de `Partida` y la `v` de `lib/red.dart`.

### Cómo se ajusta la dificultad de Pólvora

En el tablero de 8 × 8, el nivel del móvil va de 0 a 12 (en pantalla, del 1 al 12). `Partida.ajusta` lo sube 0,8 si ganas y lo baja 1,2 si pierdes; tras un paseo de menos de 40 jugadas,
una vez y media. Como baja más de lo que sube, se queda donde ganas unas seis de cada diez. Quien juega ve jugadas legales, jaque y piezas que caerían gratis; el móvil no hace trampas ni ve la suerte.

En la aventura es parecido:

`Viaje.tino` va de 0 a 12: sube al ganar sin perder a nadie y baja con cada derrota. De él salen cuántas jugadas ve la app y cuánta gente trae, y desde 4, también lo que sabe hacer.
Antes de cada combate se dice cómo van a jugar. La medida que hay que cuidar es cuántas veces gana a la primera quien empieza: ningún combate debería bajar de la mitad.

Dejar una partida contra el móvil con ocho jugadas o más cuenta como perdida (`abandonoDesde`), y se avisa antes.

### Cómo está medida La mazmorra

Un rey solo baja nueve sótanos con un mazo de cartas que mueven como las piezas. Todo está a la vista, así que lo que se mide es cuánto piensa quien juega.
Con 80 bajadas simuladas del Rey sin trono en el primer nivel: a lo loco no sale nadie, mirando una carta sale el 3 %, y mirando dos, el 69 %. Los sótanos donde más se cae son el 6 y el 9, los de jefe.
Cada vez que se sale, la siguiente bajada es más dura: en el último nivel, mirando dos cartas sale el 21 %, y con La Relojera, el 43 %. Son jugadores simulados, no personas.

### Cómo se hacen los acertijos

`Cadena.de` camina hacia delante dejando a alguien en cada parada, y se queda solo con los tableros que tienen una única solución. Con el mismo número sale siempre el mismo,
así que no hay nada que guardar ni que descargar, y el de hoy es igual para todo el mundo. La dificultad se mide jugando al azar: en el nivel 4 sale el 47 % de las veces y en el 25, el 3 %.

### Probar Pólvora con alguien

Deja el móvil, no expliques nada y mira. En el menú está el cuaderno de pruebas: cuánto tardó en mover la primera pieza, dónde perdió más, dónde dejó de jugar y si volvió otro día.
Se guarda solo en ese móvil, y sale cuando alguien toca «Copiar el informe».

### Por qué no hay dos partidas iguales de Pólvora

El tablero es finito, así que el número de partidas también lo es; lo que se busca es que no se puedan estudiar. Cada ronda empieza con una formación, un terreno, un refuerzo
y una ley sacados al azar (`destinoAl`), iguales para los dos bandos. Durante la ronda caen cosas y se tira de la máquina. La suerte vive en `Arena.azar`: con la misma semilla
y las mismas jugadas sale siempre lo mismo, y por eso dos móviles no se separan y una partida guardada sigue igual.
La app no hace trampas: `valora` piensa con `Arena.ciega`, que no destapa el azar y solo cuenta lo que suele valer. Hay una prueba para eso.
`Partida.caminos` es el exponente de cuántas partidas podían haber salido, contando las opciones de cada turno y cada golpe de suerte, como hizo Shannon con el ajedrez.

Para añadir un arma, una ley o un premio: un valor más en su `enum`, su caso en las reglas y su dibujo con el mismo nombre en `lib/polvora_sprites.dart`. El compilador avisa de lo que falte.

### El servidor para jugar por internet

`servidor/sala.js` es un Worker de Cloudflare con un Durable Object por sala. Junta a dos móviles por un código de seis letras y pasa lo que dice uno al otro: no sabe jugar ni guarda la partida.
Las reglas siguen en el móvil de quien abre, igual que por la wifi. La sala se borra al cerrar el duelo o a las tres horas.

```sh
cd servidor && npx wrangler dev                                                # en este ordenador
SALAS=ws://localhost:8787 flutter test test/polvora_lejos_test.dart            # las pruebas, contra él
cd servidor && npx wrangler deploy                                             # publicarlo
flutter build apk --dart-define=SALAS=wss://polvora-salas.TU-CUENTA.workers.dev   # la app, con su dirección
```

Sin `SALAS`, la app no enseña «Por internet».

### Cómo va un duelo de Pólvora en dos móviles

Quien abre (`DueloAbierto`, puerto 47114) guarda la partida buena. Cada toque es una orden (`['mueve', 12, 7]`, `['compra', 3]`): `Partida.vale` dice si se puede
y `Partida.hace` la cumple. Los dos móviles cumplen las mismas órdenes en el mismo orden y, como el azar sale de la semilla, llegan a la misma partida.
La puja de cada cual no se reparte hasta que están las dos. Si uno se corta, al volver recibe la partida entera.
Quien entra juega arriba en las reglas y se ve abajo en la pantalla: `Arena.vuelta` gira solo lo que se dibuja.

Por Bluetooth, quien abre se anuncia (`Faro`) y quien entra se conecta al más cercano (`entraCerca`). Los mensajes se parten en trozos, porque caben pocas letras cada vez.

Para poner en red otro juego: un puerto nuevo, una `Puerta` para quien abre y un `Enlace` para quien entra. `Rastreador` busca partidas y lee códigos.

## Comprobar

```sh
flutter test                                              # reglas, partidas enteras y tamaño de letras y botones
FOTOS=/tmp/fotos flutter test test/recorrido_test.dart    # además, guarda una foto de cada pantalla (la carpeta tiene que existir)
dart run herramientas/polvora.dart cartas                  # cuánto ayuda cada cartucho de Pólvora
dart run herramientas/polvora.dart grande 40              # 8 × 8: cuánto gana cada tipo de jugador y en qué nivel se queda
dart run herramientas/polvora.dart profundidad             # opciones por turno, remontadas y recetas que se usan
dart run herramientas/polvora.dart azar                    # cuánto manda la suerte: leyes, armas, premios y partidas repetidas
dart run herramientas/polvora_aventura.dart novato         # cuánto gana a la primera, combate a combate, quien empieza (o normal, experto)
dart run herramientas/mazmorra.dart 160 0 0              # La mazmorra: hasta dónde llega cada tipo de jugador, por nivel (0 a 3) y por quién baja (0 a 3)
dart run herramientas/aldea.dart                          # cuánto dura la aldea con nueve formas de gobernar. Al final se puede poner suave, duro o cruel
dart run herramientas/aldea.dart cronica 3                # la historia entera de una partida
dart run herramientas/poquer.dart                         # cuánto gana la app al póker contra varias formas de jugar
dart run herramientas/poquer.dart consejos 65 texas        # cuánto gana quien hace siempre caso a los consejos
```

Dibujos propios, salvo las caras y los palos del póker y los iconos de los menús de Empalizada: Fluent Emoji de Microsoft, licencia MIT (`assets/caras/`, `assets/aldea/`; los de Empalizada, repintados con `herramientas/pintor/iconos.py`). Letras Inter, Jersey 15, Architects Daughter y Nunito, con licencia OFL (`assets/fuentes/`).
