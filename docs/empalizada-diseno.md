# Sistema de diseño de Empalizada

Vale solo para Empalizada. Cada juego de Sobremesa tiene su propio aspecto.

El código manda: si este documento y el código no dicen lo mismo, se corrige el documento.

## Cinco ideas que lo deciden todo

1. **Se mira antes que se lee.** Si algo pasa en la aldea, se ve en el mapa: quién duerme al raso, cuánta leña hay, qué muro falta. El panel lo explica después.
2. **Tú gobiernas, ellos viven.** Un botón solo existe si la decisión es de quien gobierna: economía, leyes, máquinas, expediciones y respuestas. Las casas, el muro y las relaciones se enseñan, no se mandan.
3. **Siempre se dice qué falta.** Nada aparece bloqueado sin su porqué: «Faltan 12 de madera», «Se puede volver a tratar el día 9».
4. **Tu tiempo es la moneda.** Hablar, ayudar y regalar gastan el día, y nadie llega a todo el mundo. Una enemistad siempre avisa antes de hacer daño.
5. **Un significado, un color.** El naranja es lo elegido o lo que toca hacer. El rojo es peligro. El verde es lo que está en vigor o va bien.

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
| `papel` | Fondo de paneles y tarjetas de asunto | 15,0 |
| `papel2` | Lo que no se puede usar ahora | 5,3 |
| `tintaA` | Letra, bordes y contornos | – |
| `pizarra` | Letra secundaria | 6,9 |
| `naranjaA` | La opción elegida y el botón principal | 8,4 |
| `salvia` | Lo que está en vigor y el fondo de las láminas | 9,3 |
| `_naranja` | Títulos dentro de una tarjeta y avisos escritos | 4,8 |
| `rojoA` | Peligro, y botones que no tienen vuelta atrás | 5,4 |
| `Tono.noche` | La barra de abajo | 10,3 |
| `Tono.comida`, `Tono.madera` | Las dos líneas de la gráfica. Siempre con su nombre al lado | gráfico, más de 3 |
| `Tono.economia`, `leyes`, `aldea`, `inventos`, `gente`, `diario` | La cabecera de cada panel | más de 6,7 |

### Letra

Una sola familia, Jersey 15. Cinco tamaños en `Letra`:

| Nombre | Para qué |
|---|---|
| `nota` | Lo que acompaña: qué pasará, qué cuesta |
| `texto` | Todo lo que se lee seguido |
| `boton` | Botones y títulos pequeños |
| `titulo` | El nombre de una tarjeta y las cifras de una lista |
| `cabecera` | El título del panel y el número que importa |

### Espacio y forma

- Entre líneas de lo mismo, 4 o 6. Entre bloques de una tarjeta, 8. Entre tarjetas, 10. Dentro de una tarjeta, 14.
- Las esquinas van mordidas (`Muesca`). No hay esquinas redondas ni sombras difuminadas: la profundidad es un escalón de 3 píxeles que desaparece al pulsar.
- Todo lo que se toca mide al menos 46 de alto.

### Piezas

| Pieza | Cuándo | Estados |
|---|---|---|
| `Tecla` | La base de todo lo que se pulsa | normal, pulsada (baja 3), elegida (hundida), apagada |
| `Boton` | Una acción. Debajo dice qué pasará | fuerte, normal, peligro, apagado |
| `_escala` | Un grado, de menos a más: cuánto se aprieta en un sector | el elegido en naranja, y los de debajo en crema |
| `_elige` | Una entre pocas que no van en orden: hacia dónde se investiga | elegida, normal |
| `_tarjetaLey` | Una ley: lo que está en vigor y lo que se puede proponer | se puede, no se puede hasta un día, fija |
| `_caja` | Un tema. `viva`, con borde negro, solo para lo que hay que mirar primero | normal, viva |
| `_barra` | Cuánto, de un vistazo. Siempre con el dato escrito cerca | color normal, rojo si va mal |
| `_Curva` | Cómo ha ido una reserva, día a día | – |
| `_planoDe` | Un edificio, en su nivel | – |
| `_sello` | La cara de alguien, con lo que siente | cinco caras; fondo rojo si va contra ti |
| `_BarraPersona`, `_BarraBicho` | Lo que puedes hacer con quien has tocado. Ocupa el sitio de los mandos y el mapa sigue vivo | cada tecla se apaga si no se puede, y la línea gris dice por qué |
| `_lazo` | Lo que sois tú y esa persona: corazón o corazón roto, palabra y barra | rojo, naranja, gris, azul y verde, siempre con su palabra |
| `_panelHabla` | Una conversación. Lo suyo en blanco, lo tuyo en crema | un pergamino marca las respuestas que son una promesa |
| Punto rojo de la barra | Ahí hay algo que atender. No se usa para novedades | – |

Todas las que se pulsan se anuncian como botón, dicen si están elegidas y admiten letra al 150 %. Las pruebas abren cada panel en cuatro tamaños de pantalla, desde 320×568.

### Cómo se monta un panel

1. Una frase que dice qué decides tú ahí, y qué no.
2. Lo urgente, en una caja `viva`.
3. Los mandos.
4. Lo que solo se consulta, al final.

## El mundo

### Perspectiva

Isométrica 2:1. Una casilla son 16×8 píxeles (`iso`). La altura se dibuja en píxeles, hacia arriba. El suelo tiene cerros con escalones (`relieve`).

### Luz

- La luz viene del oeste. La pared sur va clara y la este, un 28 % más oscura.
- La sombra la decide `sol(hora)`: larga al amanecer y al atardecer, corta a mediodía. Todas van en una capa, así que no se suman.
- De noche solo se ve lo que alumbra algo: el fuego, los faroles y las ventanas. Junto al fuego, la sombra de cada persona huye de él.
- Una ventana se enciende si dentro hay alguien. Cuando todos duermen queda el rescoldo.

### Edificios

| Nivel | Se nota en | Materiales |
|---|---|---|
| 1 | Una planta | Troncos, tablas o lona |
| 2 | Un piso más, con sus ventanas | Entramado de vigas y cal |
| 3 | Otra silueta: silo, dientes de sierra, azotea, cúpula o torreón | Piedra y ladrillo |

La silueta de cada edificio se reconoce sin color. El tejado azul es cosa de la guardia y la escuela; el verde azulado, de la salud. Las cabañas cambian de tejado para distinguirse entre sí.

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

## Recetas

| Quiero añadir… | Dónde |
|---|---|
| Un edificio | Una línea en `Edificio` (`aldea_datos`), un caso en `_levanta` y en `interior`, y su altura en `_altos` (`aldea_edificios`). Por qué lo querría la gente, en `proyectos` (`aldea_evolucion`) |
| Un oficio | Una línea en `Oficio`, su sector en `_de` y su puesto en `_tajo` (`aldea_evolucion`), su ropa (`aldea_dibujos`) y su gesto en `_gestoDe` (`aldea_escena`) |
| Un sector de la economía | Una línea en `Sector`. El mando sale solo |
| Una ley | Una línea en `Ley`. Si es de dinero, también en `_leyesEconomia` (`aldea_paneles`) |
| Un tema de conversación | Una entrada en `temas` (`aldea_charla`): cuándo le pasa, qué dice y qué puedes contestar. Con `promete`, la respuesta queda apuntada. La prueba «cada tema se puede abrir» lo comprueba sola |
| Una clase de promesa | Un caso en `diceDe` y otro donde se comprueba si se ha cumplido (`aldea_trato`) |
| Un sitio al que ir | Una línea en `Sitio` (`aldea_datos`) y sus seis rincones en `_parajes` (`aldea_visita`): nombre, dónde está y cuánto se tarda. El dibujo de cada rincón, un caso en `_parajea` (`aldea_parajes`) |
| Algo que pasa al rebuscar | Un caso en `_caso`, con su asunto `sitio_…`, y su respuesta en `_respondeSitio` (`aldea_visita`) |
| Una conversación de otra aldea | Una entrada en `temasAjenos` (`aldea_ajena`), igual que las de casa. La clave empieza por `j_` |
| Una escena de otra aldea | Una entrada en `escenasAjenas` (`aldea_ajena`): cuándo toca, qué cuenta y qué hace cada respuesta |
| Un animal | Una línea en `Especie`, lo que hace en `Animales` (`aldea_animales`) y su dibujo en `Gente.animal` (`aldea_gente`) |
| Una manera de trabajar | Su nombre en `maneras` (`aldea_aprende`). Cuál funciona mejor lo sortea cada aldea |
| Un color | Un nombre en `Tono`. Nunca dentro de un panel |

## Sí y no

| Sí | No |
|---|---|
| Decir quién pide una obra y por qué | Un botón de «construir» |
| Enseñar la reserva como un montón que crece | Un número flotando sobre el mapa |
| Avisar con lo que se puede hacer: «Sube Obras en Economía» | «Error: sin constructores» |
| Dibujos, nombres y textos propios | Copiar los de otro juego |

## Pendiente

- No se ha probado en un móvil de verdad: faltan por confirmar la fluidez y el tamaño de los dedos.
- El lector de pantalla lee los paneles, pero no describe el mapa.
