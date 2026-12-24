# Sistema de diseño de Empalizada

Vale solo para Empalizada. Cada juego de Sobremesa tiene su propio aspecto.

El código manda: si este documento y el código no dicen lo mismo, se corrige el documento.

## Seis ideas que lo deciden todo

1. **Se mira antes que se lee.** Si algo pasa en la aldea, se ve en el mapa: quién duerme al raso, cuánta leña hay, qué muro falta. El panel lo explica después.
2. **Tú gobiernas, ellos viven.** Un botón solo existe si la decisión es de quien gobierna: economía, leyes, máquinas, expediciones y respuestas. Las casas, el muro y las relaciones se enseñan, no se mandan.
3. **Siempre se dice qué falta.** Nada aparece bloqueado sin su porqué: «Faltan 12 de madera», «Se puede volver a tratar el día 9».
4. **Tu tiempo es la moneda.** Hablar, ayudar y regalar gastan el día, y nadie llega a todo el mundo. Una enemistad siempre avisa antes de hacer daño.
5. **Un significado, un color.** El naranja es lo elegido o lo que toca hacer. El rojo es peligro. El verde es lo que está en vigor o va bien.

6. **Siempre hay un botón.** Quien no sabe qué hacer lee una frase y pulsa. Lo demás está detrás de «Más», para cuando apetezca.

7. **El píxel es del mapa.** El mundo se dibuja en píxel; lo que se lee y se pulsa, no. Menús, fichas, caras y conversaciones van con letra limpia, dibujos suaves y esquinas redondas.

## Auditoría

Lo que había antes de la 0.19 y lo que se hizo.

| Qué | Antes | Ahora |
|---|---|---|
| Colores escritos a mano en los paneles | 24 | 2, y los dos son transparencias. Aparte, las tres banderas |
| Tamaños de letra | 14 | 5, con nombre |
| Letra de un botón apagado | contraste 4,4 | 5,3 |
| Decidir quién trabaja en qué | 24 botones de más y menos | 6 mandos de cinco puntos |
| Niveles por edificio | 1 | hasta 3 |

## Interfaz

### Color

Están en `lib/aldea_piezas.dart` (`Tono` y las constantes de arriba) y en `lib/aldea_dibujos.dart` (los que comparte con el mapa).

| Nombre | Para qué | Contraste con su letra |
|---|---|---|
| `papel` | Fondo de paneles y tarjetas: blanco de nieve | 16,0 |
| `papel2`, `Tono.linea` | Huecos de las barras y bordes finos | – |
| `Tono.apagado` | Lo que no se puede usar ahora, con `letraApagada` | 4,7 |
| `tintaA` | Letra | – |
| `pizarra` | Letra secundaria | 7,5 |
| `naranjaA` | El botón principal y lo elegido. Es la lumbre: solo uno por pantalla | 7,8 |
| `salvia` | Lo que está en vigor y el fondo de las caras | 12,2 |
| `_naranja` | Títulos dentro de una tarjeta y avisos escritos | 5,5 |
| `rojoA` | Peligro, y botones que no tienen vuelta atrás | 5,4 |
| `Tono.noche` | La cabecera de noche | 11,2 |
| `Tono.comida`, `Tono.madera` | Las dos líneas de la gráfica. Siempre con su nombre al lado | gráfico, más de 3 |
| `Tono.economia`, `leyes`, `aldea`, `inventos`, `gente`, `diario` | La cabecera de cada panel, que se deshace en blanco | más de 10 |

### Letra

Dos familias: **Fraunces**, con su remate blando, para lo que se nombra (`titulo` y `cabecera`), y **Nunito** para lo que se lee y se pulsa. La función `ax` elige sola. Cinco tamaños en `Letra`:

| Nombre | Para qué |
|---|---|
| `nota` | Lo que acompaña: qué pasará, qué cuesta |
| `texto` | Todo lo que se lee seguido |
| `boton` | Botones y títulos pequeños |
| `titulo` | El nombre de una tarjeta y las cifras de una lista |
| `cabecera` | El título del panel y el número que importa |

### Espacio y forma

- Entre líneas de lo mismo, 4 o 6. Entre bloques de una tarjeta, 8. Entre tarjetas, 10. Dentro de una tarjeta, 14.
- Todo sale de `_hoja`: esquinas de 18, 20 en las tarjetas y 26 en lo que flota sobre el mapa. La sombra es suave y solo la lleva lo que se puede pulsar o lo que flota.
- Lo que se toca mide al menos 48 de alto, y los botones del mapa, 52. Cerrar, volver y acercar son círculos (`_redonda`). La letra más pequeña es de 13,5.

### Dibujos

- `Icono` reparte: lo que manda (cerrar, más, parar) es un trazo; las cosas (comida, leña, leyes) son dibujos de `assets/aldea`, de Fluent Emoji (Microsoft, licencia MIT). Uno nuevo es un archivo `.webp` de 112 × 112 con el nombre que se le pida.
- `Retrato` (`lib/aldea_retrato.dart`) dibuja a cada persona con trazos: piel, pelo, edad, gorro del oficio y lo que siente. Es la misma que se ve en el mapa. En las conversaciones, parpadea.

### Movimiento en los menús

- Lo que se pulsa cede un poco. Lo que llega sube 14 puntos y aparece (`_Entra`). Las barras se llenan, los pliegos se abren despacio y lo que dice la gente sale letra a letra; un toque lo enseña entero.
- Nada pasa de 350 ms, salvo el habla. Con las animaciones apagadas en el móvil, todo sale quieto.

### Piezas

| Pieza | Cuándo | Estados |
|---|---|---|
| `Tecla` | La base de todo lo que se pulsa | normal, pulsada (encoge), elegida (con borde), apagada |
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
| `_panelHabla` | Una conversación: la cara en grande y lo que dice en un `_Bocadillo` | un pergamino marca las respuestas que son una promesa |
| Punto rojo de «Más» | Ahí dentro hay algo que atender. No se usa para novedades | – |
| `_TarjetaAhora` | Abajo, siempre: qué pasa y el botón que lo hace. Sin nada urgente, «Dejar pasar el rato» corre hasta que haga falta alguien | normal, urgente (fondo de aviso), bienvenida |
| `_BarraSitio` | Un sitio del valle: qué hay, cuánto peligro y el mejor equipo ya hecho. «Elegir» abre el panel entero | se puede, no se puede y por qué, ya hay gente fuera |
| `_educa` | «Bien hecho» y «Así no» | solo sale si esa persona ha hecho hoy algo por su cuenta |

Todas las que se pulsan se anuncian como botón, dicen si están elegidas y admiten letra al 150 %. Las pruebas abren cada panel en cuatro tamaños de pantalla, desde 320×568.

### Cómo se monta un panel

1. Una frase que dice qué decides tú ahí, y qué no.
2. Lo urgente, en una caja `viva`.
3. Los mandos.
4. Lo que solo se consulta, al final.

## El mundo

### Nieve, tinta y poco más

El mapa se mira desde muy lejos y casi todo es papel en blanco.

- **Tres tintas:** `papelMapa`, `sombraMapa` y `negroMapa`. Árboles, casas, muro, ruinas y trastos pasan solos por ellas (`entinta`, en `lib/aldea_dibujos.dart`): se dibujan con su color de siempre y el mapa los pinta en blanco y negro.
- **El color es para lo vivo:** gente, animales, fuego, ventanas encendidas y curiosidades. También el rojo de cruces y banderas. Así se encuentra a cualquiera de un vistazo.
- **El vacío se respeta.** En la nieve solo hay motas, huellas y sombras. Los árboles van a corros, con claros entre medias.
- **Dentro de las casas hay color:** al acercarse y quitar el tejado, se nota que ahí se vive.
- **En primavera vuelve el color** a todo: prado, abetos, roca, tejados y agua. Es el premio.

### El valle

Hay dos mapas en uno, y se pasa de uno a otro con el botón de la lupa, con dos dedos o tocando la aldea.

- **De lejos** (`lib/aldea_valle.dart` y `lib/aldea_lejos.dart`): el valle entero, en tres terrazas separadas por paredones, con río, lago, bosques y caminos. Un píxel del valle son cuatro del mapa de cerca (`vecesValle`). El terreno se calcula una vez y se guarda como imagen: pintarlo cuesta menos que la vista de cerca.
- **Lo que se mueve** se pinta encima: gente como puntos de color, expediciones por su camino y la horda, que se ve venir desde el mediodía. Si viene por fuera de la pantalla, una flecha roja dice por dónde.
- **De cerca**, la aldea de siempre. Entre los dos se funden (`cortaValle`).
- Los nombres de los sitios van en letra normal, por encima de todo, para que se lean a cualquier distancia.

### Curiosidades

Cosas sin sentido que aparecen en la nieve, una por día los primeros doce días: un pingüino con maleta, un sofá en venta, un muñeco que cada mañana está más cerca. Se tocan, sueltan una frase y se cuentan. No dan ni quitan nada: son para mirar. Están en `lib/aldea_gracias.dart`. En el valle hay otras cinco, en `graciasValle` (`lib/aldea_lejos.dart`).

### Perspectiva

De entrada se ve el valle (`Mundo.delValle`); de cerca, la aldea entera con el bosque alrededor (`Mundo.justa`). La escala se ajusta a puntos enteros de la pantalla, para que ningún píxel salga más gordo que otro.

La cámara mira a 80 grados del suelo, casi desde arriba (`grados`, en `lib/aldea_maqueta.dart`). Una casilla son 16 × 16 píxeles y la altura se ve a menos de un tercio (`alza`): lo justo para que cada casa enseñe el alero y la puerta. Con 90 grados todo serían tejados; con menos de 75 las casas se tapan. Cambiar `grados` mueve el mapa entero.

A esa altura un edificio se conoce por su tejado, así que cada uno tiene el suyo: la carpa redonda de la tienda, la cruz de la enfermería, la chimenea y la rueda del taller, los troncos del almacén.

### Luz

- La luz viene del nordeste y siempre está baja. La pared sur va clara y la este, en sombra.
- La sombra la decide `sol(hora)`: pálida, de borde duro y siempre larga, hacia abajo y a la izquierda; más al amanecer y al atardecer. Todas van en una capa, así que no se suman.
- De noche solo se ve lo que alumbra algo: el fuego, los faroles y las ventanas. Junto al fuego, la sombra de cada persona huye de él.
- Una ventana se enciende si dentro hay alguien. Cuando todos duermen queda el rescoldo.

### Edificios

| Nivel | Se nota en | Materiales |
|---|---|---|
| 1 | Una planta | Troncos, tablas o lona |
| 2 | Un piso más, con sus ventanas | Entramado de vigas y cal |
| 3 | Otra silueta: silo, dientes de sierra, azotea, cúpula o torreón | Piedra y ladrillo |

La silueta de cada edificio se reconoce sin color, porque en el mapa no lo tiene.

De lejos se ve el tejado. A partir de `cerca` se va borrando y se ve el interior, con una cama para cada persona que vive allí.

### Muro

Empalizada, troncos dobles con pasarela, y piedra con almenas. Mejora tramo a tramo, así que durante días conviven dos muros. La guardia sube a la pasarela cuando la hay.

### Gente

Cada persona mide unos 12 píxeles de alto: cabeza grande, cuerpo corto y el equipo a la espalda. El sombrero y el equipo dicen el oficio; el pañuelo, la facción. Está en `lib/aldea_gente.dart`, con los retratos y los animales.

Hay cinco caras (`Cara`): normal, alegre, triste, enfadada y asustada. La decide `caraDe(p)`, y es la misma en el mapa y en el retrato de 40×40.

Tú llevas capucha del color que elijas y una flecha encima. Eres la única figura con flecha.

Al tocar a alguien se dibujan sus lazos: verde y corazón, rosa y pareja, rojo y corazón roto. Donde hay mucha gente junta solo salen algunos bocadillos; el de quien te busca sale siempre.

| Postura | Para qué |
|---|---|
| `pie` | Andar (4 pasos), esperar, apuntar |
| `golpea` | Todo lo que lleva herramienta: 4 fases, subir, caer, dar y volver |
| `agachada` | Rebuscar, cuidar, cocinar, acechar |
| `sentada` | El fuego y la escuela |

Un gesto se compone de tres cosas: la postura, lo que salta (astillas, chispas, agua) y lo que cambia alrededor (el árbol tiembla y cae, la boya se hunde). Están en `_gestoDe`, en `lib/aldea_escena.dart`.

Dormir tiene dos dibujos: en cama, con manta, y al raso, en saco junto al fuego.

### Movimiento

- Nada se mueve porque sí: si algo se mueve, alguien está haciendo algo.
- Un golpe dura entre 0,7 y 1,3 segundos. Lo que salta se apaga antes del siguiente.
- Si el móvil pide menos movimiento, se quitan nieve, humo y zetas.

## Salir de casa

Al irte cambian tres cosas, y conviene no mezclarlas:

1. **El camino** (`_EnCamino`): el mapa grande y tu grupo. En casa pasa el tiempo, pero no se enseña nada de lo que ocurre allí. Quien se queda al mando decide según su carácter y lo cuenta a la vuelta.
2. **Las ruinas** (`_EnSitio`): un segundo son siete minutos. Se toca un rincón y se elige cómo mirarlo. Arriba siempre está lo que obliga a decidir: luz, ruido, carga y salud.
3. **Otra aldea** (`_EnSitio`): la misma pantalla, con el trato donde iba el ruido. Una lupa es «se puede rebuscar» y un ojo es «se puede mirar».

El motor de las visitas (`Visita`) no sabe nada de la pantalla: `ticSitio` avanza un minuto y `herramientas/aldea.dart` lo usa igual que el móvil.

## Lo que pasa por dentro

Seis sistemas, cada uno en su archivo. No hay ningún modelo de lenguaje en el móvil: son tablas escritas a mano y sumas que se pueden leer.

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
| Un edificio | Una línea en `Edificio` (`aldea_datos`), un caso en `_levanta` y en `interior`, y su altura en `_altos` (`aldea_edificios`). Por qué lo querría la gente, en `proyectos` (`aldea_evolucion`) |
| Un oficio | Una línea en `Oficio`, su sector en `_de` y su puesto en `_tajo` (`aldea_evolucion`), su ropa (`aldea_gente`), su gorro en `_gorro` (`aldea_retrato`) y su gesto en `_gestoDe` (`aldea_escena`) |
| Un sector de la economía | Una línea en `Sector`. El mando sale solo |
| Una ley | Una línea en `Ley`. Si es de dinero, también en `_leyesEconomia` (`aldea_paneles`) |
| Un tema de conversación | Una entrada en `temas` (`aldea_charla`): cuándo le pasa, qué dice y qué puedes contestar. Con `promete`, la respuesta queda apuntada. La prueba «cada tema se puede abrir» lo comprueba sola |
| Una vivencia que marque | Una línea en `_huellas` (`aldea_mente`): cómo empieza el recuerdo, hacia qué rasgo tira y qué hace valorar |
| Una noticia | Una entrada en `sucesos` (`aldea_hechos`) con dos lecturas o más, y una llamada a `sucede` donde pase. Al menos una tiene que dejarte bien |
| Un propósito | Una línea en `Afan`, cuándo nace en `_posibles`, dónde se pone en `_lugarAfan`, cómo acaba en `_logra` (`aldea_afan`) y cómo lo confiesa en `_confiesa` (`aldea_charla`) |
| Una prueba de invierno | Una línea en `Prueba` (`aldea_anos`) y su número donde toque en `aldea_reglas` |
| Una época | Una línea en `Epoca` y lo que pide, en `pide` (`aldea_anos`) |
| Una clase de promesa | Un caso en `diceDe` y otro donde se comprueba si se ha cumplido (`aldea_trato`) |
| Algo que cuente como obligar | Cómo empieza el recuerdo, en `_aLaFuerza`, o una línea en `ataduras` (`aldea_conciencia`) |
| Una conclusión que puedan sacar | Una línea en `Cree`: qué piensa, qué recuerdos la prueban y cuáles la desmienten |
| Un icono | Un `.webp` de 112 × 112 en `assets/aldea` y su nombre en `Icono('…')` |
| Una curiosidad | Otra `Gracia` al final de `gracias` (`lib/aldea_gracias.dart`): su frase, sus dibujos y, si quiere, sus marcas en la nieve. El sitio se busca solo. Siempre al final: el orden guarda cuáles se han visto |
| Un sitio al que ir | Una línea en `Sitio` (`aldea_datos`) y sus seis rincones en `_parajes` (`aldea_visita`): nombre, dónde está y cuánto se tarda. El dibujo de cada rincón, un caso en `_parajea` (`aldea_parajes`) |
| Algo que pasa al rebuscar | Un caso en `_caso`, con su asunto `sitio_…`, y su respuesta en `_respondeSitio` (`aldea_visita`) |
| Una conversación de otra aldea | Una entrada en `temasAjenos` (`aldea_ajena`), igual que las de casa. La clave empieza por `j_` |
| Una escena de otra aldea | Una entrada en `escenasAjenas` (`aldea_ajena`): cuándo toca, qué cuenta y qué hace cada respuesta |
| Un animal | Una línea en `Especie`, lo que hace en `Animales` (`aldea_animales`) y su dibujo en `Gente.animal` (`aldea_gente`) |
| Una manera de trabajar | Su nombre en `maneras` (`aldea_aprende`). Cuál funciona mejor lo sortea cada aldea |
| Un paso de «Ahora» | Una función en `_pasos` (`aldea_guia`), en su sitio según lo que urja: cuándo toca, qué frase, qué botón y qué hace. Después, `dart run herramientas/aldea.dart 40 "solo el botón"` |
| Una idea que pueda tener la gente | Una línea en `Idea`, sus pesos en `_instinto`, dónde se hace en `_haceIdea` y lo que da en `_vive` (`aldea_cerebro`) |
| Algo gracioso en el valle | Otra `GraciaValle` al final de `graciasValle` (`aldea_lejos`) |
| Un color | Un nombre en `Tono`. Nunca dentro de un panel |

## Sí y no

| Sí | No |
|---|---|
| Decir quién pide una obra y por qué | Un botón de «construir» |
| Enseñar la reserva como un montón que crece | Un número flotando sobre el mapa |
| Avisar con el botón que lo arregla: «Más gente a por leña» | «Error: sin constructores» |
| Dibujos, nombres y textos propios | Copiar los de otro juego |

## Pendiente

- No se ha probado en un móvil de verdad: faltan por confirmar la fluidez y el tamaño de los dedos.
- El lector de pantalla lee los paneles, pero no describe el mapa.
