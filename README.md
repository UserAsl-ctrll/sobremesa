# Sobremesa

Pólvora, un ajedrez a cuchillo, y Bancales, un go en una montaña que se mueve, en una app Flutter para Android e iOS. Sin cuentas y sin anuncios. Los duelos, por internet con invitación, por Bluetooth o por la wifi; solo los de internet usan un servidor, que pasa los mensajes y no guarda la partida.
La ficha para las tiendas está en [docs/descripcion.md](docs/descripcion.md).

![Pantallas](docs/pantallas.png)

| Juego | En una frase | Jugadores |
|---|---|---|
| **Pólvora** | Ajedrez a cuchillo en un tablero de 8 × 8, y ninguna partida se repite. Se gana al comerse al rey, que lleva chaleco. Cada bando tiene tres barreras para cortar el paso, un arsenal de cartas de guerra (ataque aéreo, dron, tanque, nube tóxica, minas y muro) que se eligen, se compran o se ganan pujando. Contra el móvil, cada partida es una batalla con una sola cosa especial: barriles, cartas de guerra, almas y poderes, forja o una ley. Nada cae sin marcarse antes, y el móvil dice qué ha hecho y para qué. Se ajusta a quien juega. Con otra persona es igual: una batalla distinta cada vez, y los poderes también se marcan un turno antes. En el tablero pequeño también, sin cartas de guerra y a dos rondas. Las partidas cortas contra el móvil van igual: en el asalto, cada tablero es una batalla y cada jefe añade lo suyo. También se puede jugar a medias con la máquina contra un rival más fuerte: ella calcula y tú decides. Además, una aventura de cuatro capítulos con tu propia banda, una mazmorra en solitario con cartas, un rey solo con escopeta contra nueve escuadras (La recortada), acertijos de una sola pieza con contrarreloj y partidas cortas en tableros pequeños | 1 contra el móvil, o 2: por internet, por Bluetooth, por la wifi o en un solo móvil; a solas, también la aventura, la mazmorra, La recortada, los acertijos, el combate de hoy y un asalto de nueve tableros con jefes |
| **Bancales** | Go de verdad en un tablero con tres alturas: lo alto vale más, y un desnivel de dos corta el aire. Ocho cartas que mueven la montaña, pagadas con el agua de las capturas y los manantiales. Ocho pasos hasta la cumbre, con una carta o una mejora en cada uno | 1 contra el móvil, o 2 en el mismo o en dos móviles |

## Dónde se cambia cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Reglas de un juego | `lib/*_reglas.dart` (Dart puro, sin pantallas) |
| La pantalla de un juego | `lib/polvora.dart`, `lib/bancales.dart` |
| La portada, con un cartel por juego | `lib/portada.dart` |
| Bancales: cartas (`Carta`: texto y precio), agua, puntos, y cómo piensa el rival (`Cabeza`) | `lib/bancales_reglas.dart`, y después `test/bancales_test.dart` y la medición de abajo |
| Bancales: los ocho pasos (`subida`: tablero, lo que piensa el rival, sus cartas, ventaja y texto) y los premios (`ofertas`) | `lib/bancales_subida.dart` |
| Bancales: las seis lecciones | `lib/bancales_escuela.dart`. La prueba comprueba que cada una se resuelve |
| Bancales: colores, letra, tablero y dibujos de las cartas | `lib/bancales_dibujo.dart` |
| Bancales en dos móviles | Las órdenes que valen, `lib/bancales_red.dart`; las pantallas, `lib/bancales_duelo.dart` |
| Bancales: menú, premios y niveles | `lib/bancales_menu.dart`. Los sonidos, `python3 herramientas/sonidos_bancales.py` |
| El logo: icono de la app, pantalla de arranque y menú | `SIGNOS` y los colores en `herramientas/icono.py`, y después `python3 herramientas/icono.py`. Deja en `docs/logo/` el vectorial y los transparentes, para fondo oscuro (`claro.png`) y claro (`oscuro.png`) |
| Qué hay en una partida «Sin suerte» | `Parte.sinSuerte`, en `lib/polvora_reglas.dart`. `test/polvora_sin_suerte_test.dart` juega 60 partidas y falla si se tira un solo dado |
| Lo que explica el juego: las lecciones (`_lecciones`), cada regla de «Cómo se juega» (`_temas`) y el consejo en plena partida (`consejos`) | `lib/polvora_guia.dart`. `test/polvora_guia_test.dart` resuelve solo todas las lecciones y falla si alguna no tiene salida |
| Lo mínimo que puede medir una letra o un botón | `letraMinima` y `dedo` en `test/medidas.dart`. `test/recorrido_test.dart` abre las pantallas en tres tamaños y falla si algo es más pequeño o no cabe |
| Leyes (`Ley`), terrenos, armas (`Arma`, con lo que sale cada una), cada cuántas bajas se gana una pistola (`cadaPistola`), premios de la máquina (`Suerte`), cosas del suelo (`Cosa`), cartuchos, poderes, almas (`Mejora`), recetas de la forja (`Receta`), retos, jefes, tableros y precios de Pólvora | `lib/polvora_reglas.dart`, y después `dart run herramientas/polvora.dart asalto` (o `azar`, `palanca`, `cartas`, `piezas`, `duelo`, `profundidad`, `tiempo`) para medir el equilibrio |
| Cómo se encuentran y hablan los móviles | `lib/red.dart`; cortarse, volver, frases y revancha, `lib/red_duelo.dart`. Las dos, para cualquier juego. El duelo de Pólvora, `lib/polvora_red.dart` |
| Historia, personajes, combates y premios de la aventura de Pólvora | `lib/polvora_cuento.dart`: listas de textos y datos. Un combate nuevo es una `Opcion` más |
| Qué se estrena en cada combate, cicatrices, niveles, y cuánto se adapta la app a quien juega (`tino`) | `lib/polvora_viaje.dart`, y después `dart run herramientas/polvora_aventura.dart novato` (o `normal`, `experto`) |
| Qué entra en cada duelo con otra persona (`_partesDuelo`, en `lib/polvora.dart`) y en qué orden se estrenan las cosas en el 8 × 8 (`estrenos`) | `Parte` en `lib/polvora_reglas.dart` |
| Las batallas contra el móvil: qué trae cada una y cuál toca (`Batalla`), y los planes con los que juega (`Estilo`) | `lib/polvora_reglas.dart`; después, `dart run herramientas/sentido.dart 11`. Lo que dice que ha hecho, `porQue` en `lib/polvora_centauro_reglas.dart` |
| Qué trae cada batalla en el tablero pequeño (`cortas` y `partesCorta`, en `Batalla`) y cada uno del asalto (`partesTablero`). Si cambia, se compensa con `extraRival` y se mide con `herramientas/polvora.dart asalto` | `lib/polvora_reglas.dart`; después, `dart run herramientas/sentido.dart 6 12 animas corto` |
| Que los poderes avisen un turno antes entre dos personas | `Parte.aviso` y `_cumple`, en `lib/polvora_reglas.dart`. Si cambian las reglas, sube el número de versión de `lib/red.dart`: así dos móviles con reglas distintas no se emparejan |
| Cuántas cartas de racha caben (`maxTratos`) | `lib/polvora_menu.dart` |
| Tablero de 8 × 8: cuántas barreras (`cuantosMuros`), cuándo dan las doce (`doce`) y cuánto sube o baja el nivel (`Partida.ajusta`) | `lib/polvora_reglas.dart`; después, `dart run herramientas/polvora.dart grande 40` |
| El arsenal del 8 × 8: cartas de guerra (`Ataque`: texto y precio), monedas de salida, cada cuántas jugadas hay puja (`cadaPuja`) y cuánto dura la nube (`dura`) | `lib/polvora_arsenal.dart`, y después `dart run herramientas/polvora.dart centauro 60 1 5 0 25   # a medias con la máquina: nivel del rival (0 a 11), quién juega (0 a 2) y cuántas preguntas
dart run herramientas/polvora.dart arsenal 40`. La hoja y el botón, `lib/polvora_cartas.dart`; cómo entra cada una en escena, `_despliega` en `lib/polvora_escena.dart` |
| A medias con la máquina: cuántas veces se pregunta (`consultas`), cuánto mejor es el rival (`ventajaRival`) y qué ideas propone | `lib/polvora_centauro_reglas.dart`. La pantalla, `lib/polvora_centauro.dart` |
| Menús de Pólvora | `lib/polvora_menu.dart` |
| Letra, botones, cajas y decorados de todo lo que no es el tablero, a píxel como él | `lib/polvora_traje.dart`. Un icono nuevo son unas filas de letras más en `iconos`, en `lib/polvora_sprites.dart` |
| Por dónde viajan los mensajes entre móviles | Cada camino es una `Via`: la wifi, en `lib/red.dart`; internet, en `lib/red_lejos.dart`; Bluetooth, en `lib/red_cerca.dart`. El servidor de internet, `servidor/sala.js` |
| Los acertijos de Pólvora: cómo se hacen y lo difíciles que son | `lib/polvora_cadena_reglas.dart`. La pantalla, `lib/polvora_cadena.dart` |
| La mazmorra: cartas (`Truco`), quién baja, con qué mazo y qué maña (`Maestro`), encargos (`Encargo`), sótanos, vidas y dureza (`niveles`) | `lib/polvora_mazmorra_reglas.dart`, y después `dart run herramientas/mazmorra.dart`. La pantalla, `lib/polvora_mazmorra.dart` |
| La recortada: cartas (`Mia`, `Suya`), jefes que tuercen una regla (`Capitan`), escuadras, vidas y relojes | `lib/polvora_recortada_reglas.dart`, y después `dart run herramientas/recortada.dart`. La pantalla, `lib/polvora_recortada.dart` |
| Cuánto se despista la app en cada nivel de Pólvora | `cabezas` y `Cabeza.para` en `lib/polvora_reglas.dart` |
| Pantallas de la aventura | `lib/polvora_aventura.dart` |
| Quién vuelve a ayudar o a vengarse (`Cuenta`), las apuestas (`encargo`), la crónica y las siguientes vueltas (`Viaje.otra`) | `lib/polvora_viaje.dart` |
| Hallazgos: uno nuevo es una línea en `Hazana` y su condición en `hazanas` | `lib/polvora_hazanas.dart`. Los papeles que abren: `papeles`, en `lib/polvora_cuento.dart` |
| El repaso de una partida perdida | `tropiezo` en `lib/polvora_reglas.dart`; cómo se cuenta, `_Repaso` en `lib/polvora_album.dart` |
| Llevar piezas con el dedo, y cuánto vibra cada cosa | `TableroTactil._dedo` en `lib/polvora.dart`, y `coge`, `lleva`, `deja` y `_tacto` en `lib/polvora_escena.dart` |
| Qué apunta el cuaderno de pruebas | `lib/polvora_cuaderno.dart` |
| Lecciones de la escuela de cuchillo y pistas de la primera partida | `_lecciones`, `_pistas` y `_primerasGrande` en `lib/polvora.dart` |
| Figuras del tablero de Pólvora | `lib/polvora_sprites.dart`: cada letra es un píxel. Cada pieza tiene su altura y su silueta (`cimas` dice dónde empieza la cabeza). La cara (`caras`) solo la tienen los forzudos y cambia de `Gesto`: cuándo, en `TableroPintor.gesto`, y el cuchillo solo se ve en la que se elige. Los aspectos salen de sumar 6 cuerpos, 6 adornos (`almas`), brazos, escudo, cuchillo, cesta y 8 armas |
| El salón, la luna y el público de Pólvora | `lib/polvora_salon.dart` |
| Cómo anda cada pieza (`_camina`), cómo apuñala (`_apunala` y `_punaladas`), cómo remata cada arma a cámara lenta (`_remata`), cómo cae el rey (`_caeRey`) y la fiesta del final (`_celebra`), cómo ataca cada arma (`_tira`), colores, explosiones, lugares y frases de Pólvora | `lib/polvora_escena.dart`. Sonidos y música: `herramientas/sonidos_polvora.py` y `herramientas/sonidos_comunes.py` |
| Rivales del tablero grande: nombre, plan y frases | `Adversario`, en `lib/polvora_reglas.dart`. Su cara, `rival_…` en `iconos` (`lib/polvora_sprites.dart`). Lo que recuerdan, `recuerdoDe`, `rencorDe` y `saludoDe` en `lib/polvora_menu.dart`; cómo cazan la pieza que los tumbó, `acosa`. Medirlo: `dart run herramientas/polvora.dart rencor 60 1 2` |
| El vídeo del mejor golpe | `clipDe`, en `lib/polvora_clip.dart`: vuelve a representar el golpe y lo guarda como GIF (`lib/gif.dart`). La representación es la misma del juego: lo que cambie en `lib/polvora_escena.dart` sale también en el vídeo |

Para añadir otro juego: sus reglas, su pantalla, su cartel en `lib/portada.dart` y su recorrido en `test/recorrido_test.dart`.

### Cómo está medido Bancales

`dart compile exe herramientas/bancales.dart -o /tmp/b`, y después `/tmp/b subida 50 3 50`: un jugador automático sube la montaña y se ve qué parte gana en cada paso. El segundo 50 es lo que piensa: 15 es alguien que empieza, 50 alguien que se defiende y 200 alguien que juega bien. Con `cartas` se ve cuánto ayuda cada carta sola, y con `niveles`, cuánto separa un nivel de otro.

Última medición, en tanto por ciento de partidas ganadas (los dos últimos pasos, con solo dos a cinco partidas, son orientativos):

| Juega | El vado | La acequia | El molino | La cantera | El robledal | La ermita | El collado | La cumbre |
|---|---|---|---|---|---|---|---|---|
| Empieza | 61 | 56 | 56 | 48 | 22 | 31 | 0 | 0 |
| Se defiende | 78 | 71 | 76 | 56 | 37 | 35 | 40 | 33 |
| Juega bien | 94 | 89 | 93 | 76 | 72 | 85 | 40 | 0 |

Cada derrota seguida baja un 40 % lo que piensa el rival, así que nadie se queda atascado en un paso. Las medidas de arriba son sin esa rebaja.

### De dónde sale la profundidad de Pólvora

Pocas reglas que se multiplican. Seis piezas por seis almas (o ninguna) dan 42 formas de moverse y otros tantos poderes. Tres materiales, de tres en tres,
dan diez recetas justas. Y aun naciendo piezas, toda ronda acaba: desde la jugada `Arena.medianoche` las bajas ya no apagan la mecha, así que ninguna pasa de
`Arena.cota` (120 jugadas en un tablero de 5 × 6). Al cambiar una regla que toque lo que se guarda o se manda, sube la `version` de `Partida` y la `v` de `lib/red.dart`.

Los combos salen de tres reglas de `Arena` que se llaman entre sí: la patada (`_patea`, un barril pegado rueda y explota al chocar), la carambola (`_despide`, quien
aguanta una bala o una explosión sale despedido, y si tiene algo detrás el golpe se lo lleva eso) y las llamas (`fuegos`, donde revienta un barril). `cadena` cuenta lo que
desataría una jugada sin destapar la suerte: es lo que se dibuja antes de confirmar. Se prueban en `test/polvora_combos_test.dart`.

Los cuatro ejércitos del tablero grande son `Tropa`: una fila de atrás, unas cartas fijas y quién lleva pistola. No tienen reglas propias, así que añadir uno es una línea; luego hay que igualarlo con la herramienta.

Las misiones (bomba, fuga y plaza) son un `Partida.suelta` con una `Meta` en el tablero: `Arena._mide` dice si se ha cumplido o se ha acabado el plazo, y `_nota` se lo explica a la app. Los 30 niveles
salen de `lib/polvora_misiones_reglas.dart`; sus tableros (`semillasMision`) los elige la herramienta de abajo, así que al cambiar una regla de combate conviene volver a medirlos.

Al acabar se repiten los tres golpes más brutos (`Partida.proezas`, que ordena `aplica`: valor de lo comido, más lo vistoso y el remate). `Proeza.relato` los cuenta en una línea.

La cuenta del golpe, los tratos y el órdago están en `lib/polvora_ordago.dart` (reglas) y `lib/polvora_lances.dart` (pantalla). La cuenta suma lo que desata una jugada y solo se enseña; lo que vale cada suceso está en `puntosDe`. El órdago dobla `enJuego` una vez por partida: quien se retira pierde lo sencillo y, contra el móvil, conserva la racha.

La racha: cada victoria seguida contra el móvil da a elegir entre tres tratos (`tratos`): una carta para ti (`Cartucho.locas`) y otra para él (`pegas`, las más suaves), hasta `maxCartuchos`; al perder o abandonar se van todas. Si algo de lo que llevas tiene pareja (`Duo`), sale en uno de los tratos, y con el móvil lo mismo. Cada carta tuya se paga con una suya de su talla (`fuerzas`, medidas con `herramientas/polvora.dart locas`), y el ejército del móvil lo elige `tropaRival` para que case con sus cartas. Lo guarda
`lib/polvora_menu.dart` (`_apuntaRacha`) y se elige en `CartasPantalla`. Una carta nueva va al final de `Cartucho`, con su dibujo en `iconos` y su efecto en `Arena`.

### Cómo se ajusta la dificultad de Pólvora

En el tablero de 8 × 8, el nivel del móvil va de 0 a 12 (en pantalla, del 1 al 12). `Partida.ajusta` lo sube 0,8 si ganas y lo baja 1,2 si pierdes; tras un paseo de menos de 40 jugadas,
una vez y media. Como baja más de lo que sube, se queda donde ganas unas seis de cada diez. Quien juega ve jugadas legales, jaque y piezas que caerían gratis; el móvil no hace trampas ni ve la suerte.
Cuando se despista (`Cabeza.grande`, `torpeza`) juega con sentido: anda en vez de comer, o no ve que podía ganar, pero no se deja seis puntos a la vista. Se mide con `herramientas/polvora.dart despistes`: con los despistes al azar de antes, en el nivel 2 regalaba cinco puntos o más en el 52 % de sus jugadas y ahora en el 43 %; en el 3, del 36 % al 27 %, y quien empieza gana lo mismo.
Probado y descartado, porque empataba con el de antes: que cuente quién ronda a su rey (gana 100 de 210) y que recuerde qué jugadas cortaban (32 de 66).

En la aventura es parecido:

`Viaje.tino` va de 0 a 12: sube al ganar sin perder a nadie y baja con cada derrota. De él salen cuántas jugadas ve la app y cuánta gente trae, y desde 4, también lo que sabe hacer.
Antes de cada combate se dice cómo van a jugar. La medida que hay que cuidar es cuántas veces gana a la primera quien empieza: ningún combate debería bajar de la mitad.

Dejar una partida contra el móvil con ocho jugadas o más cuenta como perdida (`abandonoDesde`), y se avisa antes.

### A medias con la máquina

Sale de una idea del ajedrez avanzado: una persona, una máquina y una buena manera de trabajar juntas ganan a quien no podrían por separado. El rival empieza tres niveles por encima del tuyo y sube o baja uno con cada partida; tu nivel a solas no se toca.
La máquina enseña tres jugadas y qué contestaría el rival a cada una. Una es la mejor y no dice cuál. Al acabar se cuenta en cuántos turnos se decidía algo (`Consulta.importa`) y cuántos acertaste a solas y con ideas.
Se mide con `herramientas/polvora.dart centauro`. Quien empieza, contra el nivel 6, gana 2 de 16 a solas, ninguna de 16 si hace las ideas a ciegas y 6 de 15 si las mira antes de elegir. Con 15 preguntas ganaba 7 de 37, y sin límite, 14 de 23. Son jugadores simulados, no personas.

### Cómo está medida La mazmorra

Un rey solo baja nueve sótanos con un mazo de cartas que mueven como las piezas. Todo está a la vista, así que lo que se mide es cuánto piensa quien juega.
Con 80 bajadas simuladas del Rey sin trono en el primer nivel: a lo loco no sale nadie, mirando una carta sale el 3 %, y mirando dos, el 69 %. Los sótanos donde más se cae son el 6 y el 9, los de jefe.
Cada vez que se sale, la siguiente bajada es más dura: en el último nivel, mirando dos cartas sale el 21 %, y con La Relojera, el 43 %. Son jugadores simulados, no personas.

### Cómo está medida La recortada

Un rey solo con una escopeta, nueve asaltos y un jefe cada tres. `Recortada.duele` juega de mentira antes de dejarte jugar, así que el aviso no falla nunca: hay una prueba con cien partidas al azar.
Quien mira si le van a dar pero no adónde irá cada cual gana el 37 % en la dureza normal, el 25 % en la primera, el 16 % en la tercera y el 5 % en la última (de 80 a 120 partidas cada una, y sin usar la vuelta atrás). Son jugadores simulados, no personas.

Las cartas se relacionan de tres maneras. `Pareja` (tuyas) y `Liga` (suyas) son dos cartas que juntas hacen algo más: una nueva es una línea ahí y su efecto con `par` o `liga`. `respuestas` dice con qué contestan a cada carta tuya. Y en cuanto llevas algo, uno de los tres tratos al menos cierra una pareja.
Los rivales miran lo que llevas (`_amenaza` y `_mueve`): no se ponen donde un tiro tuyo los tumba, se acercan cuando te quedas sin cartuchos y, según avanzas, te cierran las salidas entre todos.
Para medir varias cartas juntas, se unen con un más: `dart run herramientas/recortada.dart 1 100 persona postas+culatazo`.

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

Para añadir una carta de guerra: un valor más en `Ataque`, su caso en `blancosDe` (dónde se puede usar), `zonaDe` (a qué casillas afecta, que es también lo que se enseña antes) y `_ataca` (qué hace), su dibujo `guerra_nombre` y su entrada en `_despliega`. Precio, compra, puja, guardado, red y vista previa salen solos.

### El servidor para jugar por internet

`servidor/sala.js` es un Worker de Cloudflare con un Durable Object por sala. Junta a dos móviles por un código de seis letras y pasa lo que dice uno al otro: no sabe jugar ni guarda la partida.
Las reglas siguen en el móvil de quien abre, igual que por la wifi. La sala se borra al cerrar el duelo o a las tres horas.

```sh
cd servidor && npx wrangler dev                                                # en este ordenador
SALAS=ws://localhost:8787 flutter test test/polvora_lejos_test.dart test/bancales_lejos_test.dart  # las pruebas, contra él
cd servidor && npx wrangler deploy                                             # publicarlo
flutter build apk --dart-define=SALAS=wss://sobremesa-salas.TU-CUENTA.workers.dev   # la app, con su dirección
```

Sin `SALAS`, la app no enseña «Por internet».

### Cómo va un duelo de Pólvora en dos móviles

Quien abre (`DueloAbierto`, puerto 47114) guarda la partida buena. Cada toque es una orden (`['mueve', 12, 7]`, `['compra', 3]`): `Partida.vale` dice si se puede
y `Partida.hace` la cumple. Los dos móviles cumplen las mismas órdenes en el mismo orden y, como el azar sale de la semilla, llegan a la misma partida.
La puja de cada cual no se reparte hasta que están las dos. Si uno se corta, al volver recibe la partida entera.
Quien entra juega arriba en las reglas y se ve abajo en la pantalla: `Arena.vuelta` gira solo lo que se dibuja.

Por Bluetooth, quien abre se anuncia (`Faro`) y quien entra se conecta al más cercano (`entraCerca`). Los mensajes se parten en trozos, porque caben pocas letras cada vez.

Para poner en red otro juego: una clase sobre `Abierto` y otra sobre `Invitado` (`lib/red_duelo.dart`) que digan cómo es su partida y qué órdenes valen, un puerto nuevo y una línea en `_servicios` (`lib/red_cerca.dart`). `lib/bancales_red.dart` es el ejemplo más corto. `Rastreador` busca partidas y lee códigos.

Si cambian las reglas de un juego, sube el número de versión (`v`, en `lib/red.dart`): los dos móviles tienen que cumplir y contar igual.

## Comprobar

```sh
flutter test                                              # reglas, partidas enteras y tamaño de letras y botones
FOTOS=/tmp/fotos flutter test test/recorrido_test.dart    # además, guarda una foto de cada pantalla (la carpeta tiene que existir)
dart run herramientas/polvora.dart locas                   # cuánto ayuda cada carta de la racha en el tablero grande
dart run herramientas/polvora.dart racha 60 1 0            # cuánto se gana según las victorias seguidas (0 a 2: quién juega)
dart run herramientas/polvora.dart ordago 60               # cuánto canta y acepta órdagos la app, y cuánto suman los golpes
dart run herramientas/polvora.dart tropas 120 1            # cuánto gana cada ejército a los demás (50 % es lo justo)
dart run herramientas/polvora.dart misiones 60 1 1         # cuánto se gana en cada nivel de cada misión (0 a 2: quién juega)
dart run herramientas/polvora.dart elige 170 1 0           # busca los tableros de una misión (0 bomba, 1 fuga, 2 plaza)
dart run herramientas/polvora.dart cartas                  # cuánto ayuda cada cartucho de Pólvora
dart run herramientas/polvora.dart grande 40              # 8 × 8: cuánto gana cada tipo de jugador y en qué nivel se queda
dart run herramientas/sentido.dart 11 12                 # si lo que pasa tiene sentido: de qué se muere, cuánto cae sin aviso y cuántos turnos son ajedrez (el primero, el nivel)
dart run herramientas/polvora.dart arsenal 40 1 5        # cartas de guerra: cuántas se usan, qué material mueven y cuánto gana quien las usa (el último, el nivel)
dart run herramientas/polvora.dart profundidad             # opciones por turno, remontadas y recetas que se usan
dart run herramientas/polvora.dart azar                    # cuánto manda la suerte: leyes, armas, premios y partidas repetidas
dart run herramientas/polvora_aventura.dart novato         # cuánto gana a la primera, combate a combate, quien empieza (o normal, experto)
dart run herramientas/mazmorra.dart 160 0 0              # La mazmorra: hasta dónde llega cada tipo de jugador, por nivel (0 a 3) y por quién baja (0 a 3)
dart run herramientas/recortada.dart 0 100 persona       # La recortada: hasta dónde llega cada jugador, por dureza (0 a 5); al final, el nombre de una carta para medirla
```

Dibujos propios. Letras Inter y Jersey 15, con licencia OFL (`assets/fuentes/`).
