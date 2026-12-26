# Verdant Covenant

Una ciudad que vive sola después del fin del mundo. Tú pintas barrios, pones impuestos, leyes y rumbo; los vecinos construyen, trabajan, compran, quiebran y se mudan por su cuenta. Uno de los dos juegos de Sobremesa; los archivos se llaman Dique. TypeScript y Canvas, sin dependencias en marcha y sin una sola imagen: todos los píxeles se calculan.

## Ponerlo en marcha

```
npm install
npm run dev      # http://localhost:5173, se rehace al guardar
npm run build    # ../assets/dique/index.html, la página que lleva la app
node test/ciudad.mjs     # la juega con el dedo a cuatro tamaños de móvil (necesita Playwright); con `- 320`, solo ese
node test/pantalla.mjs   # lo mismo con la partida antigua; con `- 320 guided`, solo su guía
npm test         # reglas y libros de cuentas
npm run sim -- 7 10   # diez días de la semilla 7 sin pantalla
```

## Dónde está cada cosa

| Carpeta | Qué hace | Qué no hace nunca |
|---|---|---|
| `src/town` | **La ciudad que se juega.** Reglas y cuentas, sin pantalla | Tocar la pantalla o el reloj. Solo `people.ts`, la gente que se ve, usa `Math.random` |
| `src/sim` | La ciudad de antes de la 0.85, que solo ve quien tenía una. `data.ts` tiene todos los números y recetas; `sim.ts` da un paso | Tocar la pantalla, el reloj o `Math.random` |
| `src/data` | La historia (`world.json`), leyes, formas de decidir, corrientes, la ciudad vecina, notas y archivo, en JSON | Llevar código |
| `src/render` | Pinta un estado. `paint.ts` esculpe piezas, `models.ts` las define, `ground.ts` el suelo, `draw.ts` lo junta | Cambiar el estado |
| `src/ui` | Paneles y controles | Aplicar reglas: solo da órdenes a `sim` |
| `src/phone.ts` | Lo que se le pide al móvil cuando va dentro de la app. En un navegador no hace nada | |
| `src/main.ts` | El bucle que une las tres | |

**Añadir un edificio:** una entrada en `KIND` (`data.ts`) y un dibujo en `models.ts`. Los menús, el transporte y las averías salen solos.

## La ciudad

Todo está en `src/town`, unas novecientas líneas. Se pinta con `src/render/town.ts` y `blocks.ts`, y se maneja con `src/ui/town.ts`.

| Archivo | Qué tiene |
|---|---|
| `data.ts` | **Todos los números:** zonas, sueldos, precios, servicios, rangos, leyes y rumbos. Para cambiar el juego casi siempre basta con esto |
| `city.ts` | El valle, las parcelas, las calles, el dinero y la partida guardada. `draft…` propone y `apply` lo hace |
| `economy.ts` | El mes de una casa, una tienda, un taller, una huerta y un servicio |
| `life.ts` | Luz, agua, humo, valor del suelo, ánimo y qué le falta a cada edificio para crecer |
| `growth.ts` | Qué hace falta, quién construye, quién llega y quién se va |
| `events.ts` | Preguntas, préstamos, incendios, sequías y robos |
| `council.ts` | El consejo: quien construye cuando tú solo marcas el rumbo |
| `advice.ts` | La frase de arriba: una cosa cada vez y el menú que la arregla |
| `people.ts` | La gente que se ve. Es una muestra, y cada cual va adonde trabaja o compra de verdad |

**Cómo corre el dinero.** Un taller paga sueldos; la casa los cobra, paga impuestos y compra comida y cosas en una tienda a la que se llega andando; la tienda las compra a una huerta y a un taller de aquí o, más caras, a las caravanas; lo que sobra se vende fuera, a un precio que baja cuanto más vendes. Cada edificio tiene su caja. Quien la vacía tres meses, cierra, y sus trabajadores buscan otra cosa.

**Lo que siempre se cumple**, y se prueba en `test/town.test.ts`: no se crea ni se pierde una moneda; sin nadie que mande la ciudad no prospera; haciendo solo lo que dice la frase de arriba se llega a aldea; un barrio cuesta lo que dice y sale unido a la entrada; lo guardado sigue igual.

**Tiempo.** Diez pasos por segundo, un día por segundo, treinta días al mes. La gente anda siempre al mismo paso: lo que se acelera es el calendario. Medido con el consejo en ocho valles: aldea en el mes 2 a 4, pueblo en el 7 a 10 y las primeras casas de dos plantas hacia el 14 a 18.

**Añadir un servicio:** una entrada en `SERVICE` y un dibujo en `render/blocks.ts`. Añadir una pregunta: una entrada en `ASKS`. Los menús salen solos.

# La partida antigua

Lo que sigue cuenta la ciudad de antes de la 0.85. Solo la ve quien tenía una guardada, en «Partida antigua».

## Cuándo se interrumpe

`ui/calm.ts` decide qué merece una tarjeta. El consejero (`tips`) sigue mirando todo; la tabla `WHEN` dice desde qué urgencia interrumpe cada cosa y desde cuál aparta a las demás.

- **Lo que no está en la tabla no interrumpe.** Va a «Pendiente» (`ui/todo.ts`), detrás de la línea con el siguiente paso.
- **De una en una.** La tarjeta se queda hasta que se contesta o se acaba. Después hay veinte segundos (`REST`) sin nada, salvo peligro.
- **Lo que se quita no vuelve,** salvo que empeore. Si se le hizo caso y un día después sigue igual, lo repite.
- **Las noticias** (`loud`) solo dicen lo que se pierde, cómo acaba un ataque y los logros. Lo demás está en el mapa y en el diario.
- Si algo pide respuesta, la partida baja a 1×: se puede ir deprisa sin perderse una decisión.

Medido con quien hace lo que dice la tarjeta, sin mirar la lista:

| | Antes | Ahora |
|---|---|---|
| Tarjetas en los diez minutos tras la guía (8 ciudades) | 61 | 19 |
| Noticias en esos diez minutos | 31 | 5 |
| Muertos en los doce días siguientes (16 ciudades) | 0,4 | 0,4 |
| Gente al final | 45 | 42 |

La primera versión callaba también la falta de luz y las bombas sin canal: en una de cuatro ciudades murieron once personas de sed. Al añadir un aviso, conviene volver a medir.

**Añadir un aviso:** su línea en `tips` (`sim/advisor.ts`) y, solo si pide una decisión, su nombre en `WHEN`.

## Cómo se pinta

El mundo se pinta una vez, píxel a píxel, en un lienzo pequeño, y luego se amplía de un golpe (`draw.ts`). Por eso el zoom admite cualquier escala y sigue a los dedos. Los letreros van después, a la nitidez de la pantalla.
El suelo se prepara a ratos cortos en cada fotograma: primero lo que falta a la vista, luego lo que ha cambiado y luego lo que se vería al alejarse. Nada se pinta entero de golpe, salvo al abrir una ciudad.

## Lo que siempre se cumple

- **Nada aparece ni desaparece.** Por cada recurso: al empezar + hecho − gastado = lo que hay en almacenes, obras y manos. Lo mismo con el dinero. Lo comprueba una prueba con órdenes al azar.
- **La luz también cuenta.** Generada + batería = usada + guardada + sobrante. Si falta, se corta por prioridad.
- **Misma semilla y mismas órdenes, misma partida.** Diez pasos fijos por segundo, y el azar vive dentro de la partida guardada.
- **Una sola posición, dos vistas.** Con `x`, `y` en casillas y `z` en niveles:
  - 60°: `X = (x − y) · 16`, `Y = (x + y) · 8 − z · 9`
  - 90°: `X = x · 16`, `Y = y · 16`
  - La cámara guarda `x`, `y` y aumento, por eso Tab no pierde el sitio ni la selección.

## El valle

El objetivo del juego. Cada casilla de tierra tiene una vida de 0 (ceniza) a 4 (vergel) en `s.life`, y `s.green` es la parte del valle que está verde **y es vuestra**. Se empieza con un 13 % y se gana con el 80 %.

- **`valley.ts`** dice qué puede crecer, dónde llega el agua y **todo lo que el verde cambia en el resto del juego**: riadas (`roots`), verano (`shade`), biomasa (`yieldOf`) y ataques (`scent`). Para que influya en algo más se añade una función ahí y se usa donde importe.
- **`green.ts`** la hace crecer, veinte veces al día. Lo vivo contagia a lo de al lado, más deprisa junto al canal y en primavera. Lo frenan el lodo, el humo y un canal bajo. Los intrusos la pisan y una riada deja barro donde brota.
- **Plantar** es una obra más (`lay(s, 'plant', …)`): alguien va andando, gasta biomasa y deja un corro vivo. Con `s.tend` salen solos cuando no hay nada más urgente.
- **Los capítulos** son umbrales de `s.green` en `src/data/world.json`, con el prólogo, las facciones y lo que vende la tecnológica. Cambiar la historia es cambiar ese archivo.

Ritmo medido con un robot, a 45 días y con ataques, contando las ciudades que llegan: plantando a mano cada día, entre el 72 y el 74 %; dejando que planten solos, entre el 65 y el 71 %; sin plantar nunca, entre el 54 y el 62 %. Las reparaciones van antes que plantar: con la misma prioridad caían ciudades.

## Meridiano

`corp.ts`. La empresa que sobrevivió a los gobiernos, en una plataforma en el mar. Alquila semilla, luz y centinelas, y cada día cobra un 3 % más.

- **Lo alquilado no es vuestro.** Lo que crece de su semilla lleva la marca `RENTED`: no cuenta para el pacto, se extiende como suyo y muere si faltan dos pagos.
- **Quiere comprar el valle** en el tercer capítulo. El dinero es de verdad y lo que cuesta, también.
- **La salida** es copiar la semilla (`copy`): hacen falta materiales y la amistad de una aldea o de Cabecera. Todo lo suyo pasa a ser vuestro.

## La interfaz

Papel y tinta sobre el mapa vivo, con el mismo contorno grueso que las casas y los muros. Arriba, una línea con lo que tiene la ciudad: luz, agua, comida, verde y día; cada dato abre su panel. Abajo, siete iconos rellenos y con nombre. **Todo lo demás está en «Ciudad»**. Cada sección tiene un color (`TONE`, en `kit.ts`), el mismo en su botón, su icono y sus barras: añadir una es su color, su icono y un `t('clave', 'Nombre')` en `city()`. Cambiar el aspecto entero son las variables del principio de `style.css`.

## Los grupos

`groups.ts`. Quien recuerda lo mismo se junta bajo una bandera, elige portavoz y pide **una cosa que se puede comprobar**: agua para 18 h, una tienda cerca, un tope de precio.

```
pide → contestas → promesa → cumplida (o trato, que debe durar tres días)
     → no, silencio o promesa rota → plante de medio día
```

- **Piden lo que de verdad les falta.** Si la tienda está lejos, quieren una allí y plantan la bandera en el sitio.
- **«A medias»** exige apoyo, y el tercio más enfadado se marcha.
- **En un plante** siguen el agua, la comida y la clínica.
- **Añadir una petición:** su nombre en `AskId` y en la lista de un tema (`data.ts`), y una entrada en `ASKS` (`groups.ts`).

Medido con robots, 12 partidas de 13 días con el muro cerrado: sin contestar nunca, 168 muertes y 56 % de apoyo; prometiendo y cumpliendo, 119 y 73 %.

## Leyes y corrientes

Las reglas chocan entre sí, no hay sucesos escritos: una ley mueve números, los números mueven a la gente, y la gente se junta, se planta o te apoya.

- **Una ley son mandos** (`rules.ts`). Cada mando (`KNOBS`) es un número por el que multiplica el resto de la simulación, y 1 no cambia nada. `rule(s, 'farm')` da el producto de todo lo que está en vigor.
- **Se cumple a medias** (`comply`). Depende del apoyo, de las guardias, de cómo se aprobó y de cuánta gente está en contra. Al 60 % de cumplimiento, la ley hace el 60 % de su efecto.
- **Cinco corrientes.** Cada persona se inclina por la de su trabajo, así que cambiar oficios cambia la política. Por encima del 70 % de confianza ayudan; por debajo del 30 % se plantan y se nota en el trabajo.
- **Cuatro formas de decidir**: asamblea, carta técnica, pacto de gremios y mando de emergencia. Cambian quién vota, cuánto tarda, cuántas leyes caben y a quién molesta.
- **Los del no.** Si a bastante gente le pesa la misma ley, se junta y pide que la quites (`repeal`). Va por el mismo camino que cualquier otro grupo.

**Añadir una ley** es una entrada más en `src/data/laws.json`:

```json
{ "id": "siesta", "group": "Trabajo", "name": "Siesta", "text": "Se para a la hora de más calor", "upkeep": 0,
  "mods": { "tired": 0.8, "industry": 0.93 }, "likes": { "silt": 1, "ledger": -1 }, "loophole": "Unos paran y otros no" }
```

`npm run build` y las pruebas la revisan y dicen en castellano qué está mal. No hay que tocar código, salvo que haga falta un mando nuevo: su línea en `KNOBS` y un `rule(s, 'mando')` donde importe.

Medido con un robot que sigue los consejos, 25 días con ataques, 24 ciudades y ninguna ley puesta:

| | Muertes | Ciudades que caen | Vivos al final |
|---|---|---|---|
| Antes de las corrientes | 492 | 2 | 796 |
| Con corrientes, rumores y crónica | 390 | 1 | 859 |

Cada ley se probó sola en 6 ciudades durante 20 días. Son pocas para ordenarlas, pero bastan para ver las que hunden la ciudad: «Turno largo» tumbaba 2 de 6 y se suavizó. En 12 ciudades nuevas no cae ninguna, y mueren 169 personas frente a 155 sin leyes.

## Rumores y crónica

- **De boca en boca** (`rumor.ts`). Quien ha vivido algo fuerte se lo cuenta a quien tiene cerca. Llega cambiado, pesa menos y guarda quién lo contó (`told`). Vivirlo en persona borra el rumor.
- **La crónica** (`chronicle.ts`) apunta qué pasó y qué lo causó (`why`). La causa no se adivina: la pone quien escribe la entrada, o viaja en el recuerdo de la gente (`by`). El panel la enseña de la primera causa a la última. Se guardan las 160 últimas.
- **Notas de campo** (`notes.json`). Datos de verdad que se ganan al vivir algo parecido.

## Los primeros diez minutos

En `guide.ts` (reglas) y `ui/guide.ts` (textos). Una partida nueva empieza con guía: una sola cosa cada vez, en este orden (`BEATS`):

| Momento | Qué se hace | Qué se aprende |
|---|---|---|
| `wall` | Tocar el hueco del muro | Lo que se manda, lo hace gente |
| `boat` | Dejar entrar o no a cuatro personas | Decidir tiene precio |
| `cook` | Poner otra cocina | Construir |
| `folk` | Conocer a alguien | Cada persona tiene nombre y memoria |
| `plant` | Plantar fuera | Para qué se juega |
| `watch` | Esperar al muro, o adelantar | El tiempo es vuestro |
| `signs` | Llamar a tres vecinos o dejar comida fuera | Los avisos y la defensa |
| `fight`, `told` | Cerrar las puertas y ver qué ha salido de lo que se decidió | Las consecuencias |

- **No hay nada fingido.** La barca, la cocina y el ataque siguen las mismas reglas de siempre. La guía decide cuándo llegan y calla lo demás: grupos, visitas, capítulos y consejos esperan.
- **Cada paso acaba cuando el mundo lo dice** (`DONE`), se haya hecho como se haya hecho. Si nadie toca nada, el ataque llega igual a los `GUIDE.most`.
- **La ✕ la quita** tras preguntar. Vuelve todo, sin prisa.
- Va dentro de la partida (`s.guide`), así que se puede guardar a medias. Las partidas de antes no la tienen y no cambian.

**Añadir un momento:** su nombre en `BEATS`, cuándo acaba en `DONE` y su tarjeta en `ui/guide.ts`.

El primer ataque, en 24 ciudades simuladas: sin hacer nada entran en 19; llamando a tres vecinos, en 2; dejando comida fuera, en 1. A los 18 días, quien empezó con guía y quien no tienen la misma gente y las mismas muertes.

## Cabecera, la ciudad de río arriba

No es una simulación más simple: es **otra partida entera** (`s.rival`), que avanza con el mismo `step()` y que lleva `bot.ts`, leyendo los mismos consejos que ve quien juega. Cualquier regla nueva vale para las dos sin tocar nada más. Lo que pasa entre ambas está en `rival.ts`.

- **El río es el mismo.** `s.pass` es la parte del caudal que dejan pasar. En verano, sin pacto ni amistad, se quedan casi la mitad. Si cierran la presa te llega el 12 %, y la lluvia de arriba tampoco baja: el canal baja día a día y, cuando un tramo queda por debajo de un tercio, sus bombas casi no sacan. Se sale pactando, cerrando compuertas para guardar lo que hay o llevando la bomba al mar.
- **Nada aparece de la nada.** Lo que trae un carro ha salido de sus almacenes, y lo que se lleva entra en ellos. Las pruebas cuadran las cuentas de las dos ciudades.
- **Confianza** (`s.pact.trust`). Sube al cumplir, ayudar y regalar. Baja al fallar un pago, decir que no o robar. Por debajo de 30 cierran la presa; por debajo de 12 la abren de golpe; por encima de 60 aguantan parte de tus riadas, frenan a quien viene por el norte y te mandan agua o comida cuando te falta, sin pedirla.
- **Con sed, no hay pacto que valga.** Lo rompen y tu crónica cuenta por qué, con las causas sacadas de la suya: «En Cabecera: se acaba el agua → rompe el pacto y cierra la presa».
- **Robar lo hacen dos de los tuyos.** Si los pillan, uno se queda arriba, con su nombre, y aquí se nota en el apoyo.
- **La gente se muda** a donde se vive mejor. Llega con su nombre y sus recuerdos, así que trae también los rumores de arriba.
- **Puede caer.** Si se quedan menos de cinco, deja de contestar para siempre y quien queda baja a tu puerta.

Cómo es y qué necesita está en `src/data/rival.json`.

Medido con un robot, 24 ciudades de 25 días por forma de jugar: cooperando mueren 336 personas y no cae ninguna ciudad; robando, 420 y cae una; sin tratar con ella, 460 y caen dos.

## El mundo de antes

Las partidas empiezan en la primavera de 2091. `src/data/archive.json` guarda lo que queda escrito del mundo anterior, y cada página sale cuando aquí se repite algo parecido: la de la guerra de las cuencas, cuando te cierran el río. Son ficción, y por eso van aparte de las notas de campo, que son datos de verdad.

## El agua

`hydro.ts` calcula y `flood.ts` moja. El canal baja en cuatro tramos (`REACH`), cada uno con su nivel y su compuerta: cerrada, a medias o abierta.

```
río → presa → tramo alto → medio → bajo → mar
        si un tramo se llena, el agua sale por la orilla y corre por el suelo
```

- **Una riada se anuncia.** `outlook` la ensaya en una copia de la partida y dice qué edificios mojará con las compuertas como están. El aviso trae el botón que lo arregla.
- **El agua busca lo bajo.** La paran los muros, las puertas cerradas y los edificios: un muro en la orilla es un dique.
- **Lo que hace al pasar:** gasta edificios, echa a perder comida, enferma a quien pilla dentro y arranca los puentes de madera (`BRIDGE`).
- **Y lo que deja:** barro. Un invernadero sobre barro da más, y la tierra se cansa con el uso.
- **Noria:** da luz mientras su tramo corra. Con la compuerta cerrada, se para.

Edificios dañados por una riada, media de 3 partidas:

| Tamaño | Sin hacer nada | Todo cerrado | Todo abierto |
|---|---|---|---|
| 220, la primera | 1,3 | 1,0 | 0 |
| 345 | 2,3 | 4,3 | 0 |
| 525 | 6 | 8 | 2 |
| 900, la mayor | 11 | 13 | 7,3 |

## Aguantar el año

Un robot juega 25 días; el año tiene 24. Seis mapas, los mismos en cada fila:

| | Aguantan | Mueren |
|---|---|---|
| Sigue los consejos, sin ataques | 6 de 6 | 1 a 9 |
| Sigue los consejos, con ataques | 5 de 6 | 9 a 52 |
| No toca nada, con ataques | 0 de 6 | todas las personas |

Lo que lo sostiene:

- **Nada se construye tapando el paso** (`boxes`, en `path.ts`): ni una calle, ni un rincón, ni la puerta del vecino. Quien esté justo donde sube una casa sale de ella (`out`, en `agents.ts`).
- **A igual prioridad, las manos y la luz van primero a lo vital** (`VITAL`, en `data.ts`): agua, comida y clínica.
- **Un viaje basta.** Quien llega a la tienda compra hasta quedar bien, y nadie se acuesta con sed si hay una abierta.
- **Nadie muere de sed junto a un depósito lleno.** Si no hay agua a la venta y la sed aprieta, beben de la depuradora o del almacén. Antes los porteadores con sed dejaban de trabajar y ya nadie llevaba agua al mercado.
- **El consejo señala el atasco real** (`narrow`, en `economy.ts`): si las cocinas están a oscuras pide luz, y si están vacías pide manos.
- **Las cadenas largas avisan al romperse:** sin cantera no hay mineral, sin mineral no hay piezas y sin piezas no hay bombas.
- **Las puertas que se cierran por un ataque se abren solas al acabar.**

## La fiebre

`health` y `fever`, en `society.ts`, con todos los números en `FEVER`. Viene del lodo en la calle, del contagio de cerca, del frío en casa y de comer solo raciones. En cama se cura en un día y quita mucha menos salud; pasarla protege ocho días. El panel Gente dice de dónde viene hoy y qué ayudaría más (`remedy`), y lleva la cuenta de qué ha muerto cada cual.

## Las barcazas

Todo en `boats.ts`. Cada barcaza da vueltas a sus paradas (`stops`, de dos a seis). En cada una **deja lo que no recoge allí**, a partes iguales con las paradas que quedan, y carga lo que le hayas marcado. No hay más reglas:

- **Cola.** En un muelle cabe una, y desde reforzado, dos. Las demás esperan por orden de llegada y el mapa dice cuántas.
- **Las compuertas son esclusas.** Pasar gasta agua del tramo de arriba. Abierta del todo no se puede, ni en plena riada, ni con el canal casi seco. Quien abre todo para la riada se queda un rato sin barcos por el canal.
- **El muelle vende.** Donde una barcaza deja agua o comida, la gente las compra allí mismo y lo cobra la caja. Por mar se llega aunque las puertas estén cerradas.
- **No sobra.** Solo carga lo que cabe en las paradas que vienen: hasta 60 de cada material, y agua y comida según cuánta gente viva cerca (`pile`). Nadie lleva a un muelle lo que ya está más cerca de su destino (`onward`).

Cuánto cambia, con 16 personas en la playa y las puertas cerradas cinco días, en cuatro partidas: a pie, con su mercado, mueren 82; con la barcaza, 8. Con las puertas abiertas dan casi lo mismo, y ahorra el mercado. En el año entero, siguiendo los consejos (6 partidas en calma y 6 con ataques, 25 días), aguantan 11 de 12, igual que antes de las barcazas.

## Las aldeas

Tres islas con gente que no es tuya. `trade.ts` tiene las cuentas del trueque y `towns.ts` lo que les pasa. Qué da y qué busca cada una está en `TOWNS`, en `data.ts`; añadir otra es una entrada allí, un modelo en `models.ts` y su isla en `isles`, en `world.ts`.

| | Da | Busca | Si es amiga |
|---|---|---|---|
| **Varadero**, un carguero encallado | Chatarra, piezas | Agua, biomasa, botiquines | Si te rompen el muro, manda piezas |
| **Farallón**, un faro | Células, conductores | Comida, agua, hormigón | Avisa de por dónde vendrá el próximo ataque |
| **Almadraba**, un pueblo de pescadores | Comida, biomasa | Piezas, chatarra, hormigón, botiquines | Si te quedas sin comida, manda la suya |

- **Trueque sin dinero.** Lo que dejas cuenta como crédito y te llevas lo que valga. Pagan más por lo que más les falta, y mejor cuanto más se fían.
- **Piden ayuda.** Prometer y llegar da confianza; prometer y no llegar quita más que decir que no. Si nadie llega, parte de su gente huye a tu muelle, y puedes acogerla o no. La tuya se acuerda.
- **Lo de casa, primero** (`KEEP` y `short`): no sale agua ni comida si queda para menos de un día. Lo que espera en el muelle vuelve a ser de casa cuando nadie lo quiere.
- **Una barcaza comercia con una sola aldea.** Por una promesa hace una parada más, y al acabar vuelve sola a lo suyo.

Lo que cuesta, con el robot del año entero en seis mapas: en calma mueren 31 personas tratando con las aldeas y 25 sin tratar con ellas; con ataques, 123 y 124. La primera versión costaba 69: la única barcaza se iba al mar y el barrio de la playa, que bebía de ella, se quedaba sin agua. Por eso existen las dos últimas reglas y el consejo de hacer otra barcaza.

## Después de un ataque

Todo en `repair.ts`. Nada se levanta solo: qué va primero lo decides tú.

- **Ruinas.** Lo que cae queda en el mapa como estaba (`s.fallen`): sitio, giro, nivel y qué parte daba a la ciudad (`share`). El aviso lo dice: «Cayó la bomba. Hacía el 60 % de agua cruda».
- **Levantarla primero** (`raise`). Vuelve al mismo sitio y al mismo nivel por la mitad de todo lo invertido (`price`). Va con prioridad alta hasta que está en pie y luego vuelve a la normal. Si falta un material y no queda en ninguna parte, el aviso dice cuál (`lacking`).
- **Cerrar los huecos** (`mend`). Un toque vuelve a encargar todos los tramos y puertas rotos.
- **A punto de caer** (`shaky`). Avisa de una máquina de agua, comida o salud por debajo del 45 %, y un toque la pone primero.
- **Un respiro.** Si un ataque derriba algo, el siguiente no crece. Si no consiguen nada, vuelven con más.

Medido con el robot, 24 partidas de 25 días con ataques:

| | Muertes | Ciudades que caen | Vivos al final |
|---|---|---|---|
| Antes | 560 | 4 | 572 |
| Con ruinas, avisos y respiro | 492 | 2 | 796 |

## Lo que no se borra

Todo en `scars.ts`. La lista es `s.scars`; el suelo manchado, `s.stain`. Nada se borra: solo se le contesta.

- **Brechas.** Los tramos que caen juntos la misma noche son una sola, con nombre: «Brecha del invierno 3». Al cerrarla aguanta un 15 % menos y se ve remendada. **Reforzarla** cuesta hormigón y chatarra, y pasa a aguantar un 30 % más que un muro nuevo. Si vuelve a caer, se empieza otra vez.
- **Duelos.** Tres muertos o más de lo mismo, cerca y en dos días y medio, dan nombre a la calle: «La sed del verano 1». Durante 72 días (tres años) nadie elige vivir allí, quien vive lo lleva peor y alguno se muda. Se puede levantar un **recuerdo** (6 de hormigón: pesa un tercio y alivia a los suyos), **pasar página** (gratis: se olvida cuatro veces antes, y quien perdió a alguien no te lo perdona) o no hacer nada.
- **Aguantes.** Donde un ataque de cuatro o más no tira el muro queda una bandera, una por estación, y esa calle vive con orgullo.
- **Edificios y suelo.** Lo que cae y vuelve a levantarse lleva la cuenta (`fell`). Si se quitan los escombros, queda la planta en el suelo. La escoria de un ariete deja una mancha oscura, y ahí salen flores cuando la tierra revive.
- **Dónde se ve.** Panel «Memoria», capa «Memoria» del mapa con los nombres, y la ficha de cada muro y edificio. Los nombres salen también en la última pantalla.
- **La fama** (`fame`) va de −1 a 1 y se calcula de la lista: no se guarda. Una partida antigua recupera lo que su crónica aún recuerda (`recall`).
- **Añadir una marca:** su peso y sus días en `WEIGHS`, su color en `TINT` (`render/scars.ts`) y su texto en `ui/scars.ts`.

Medido con el robot de siempre, que ni refuerza ni levanta recuerdos, 12 ciudades de 25 días: no cae ninguna, 475 personas vivas y 204 muertes. Antes de las marcas eran 475 y 220.

Midiéndolo apareció un fallo viejo que mató a una ciudad entera: un montón de material cerraba la única entrada de una tienda, y quien la veía con agua se rendía sin probar otra. Ahora los montones nunca tapan la última entrada (`heap`) y la gente sigue buscando (`decide`).

## El agua guardada y la que viene

`thirst.ts`. La sed mataba más que los ataques, y casi siempre a quien vivía fuera del muro con las puertas cerradas.

- **El depósito** (`cistern`) guarda agua limpia, recoge la lluvia (`rain` en `SEASONS`, y mucho más con temporal) y surte a las tiendas de cerca. Se bebe de él gratis, pero cuenta como si estuviera más lejos (`FARTHER`), para no quitar clientes.
- **Si cerca vive gente que se queda fuera**, guarda también tres comidas para cada persona (`larder`). Quién se queda fuera lo dice `cutOff`: a qué casas no se llega con todas las puertas cerradas. No está escrito a mano, depende de tu muro.
- **La previsión** (`forecast`) hace correr el canal de verdad seis días por delante con `fall`, la misma función que lo mueve en el juego. Si se cambia el canal, la previsión cambia sola.
- **Las compuertas** (`sluices`): prueba las dieciséis posiciones y propone una solo si es claramente mejor, para no marear.
- **En el límite, nadie espera a un mostrador:** quien se muere de sed o de hambre toma lo que haya en un almacén, aunque no pueda pagar.

## La tierra

`soil.ts`. Cada casilla tiene fuerza (`s.rich`) y suciedad (`s.foul`), de 0 a 100. Lo normal es 55 y limpia.

- **`around(s, campo)` es el único sitio que dice qué suma y qué resta:** el cultivo, la tierra viva de alrededor, un digestor cerca que abona y el humo de cada fábrica a menos de ocho casillas. La simulación lo aplica y la ficha lo enseña, así que nunca dicen cosas distintas.
- **Los cultivos son datos** (`src/data/crops.json`): cuánto dan, cuánto cansan y cuánto limpian. Para añadir uno: una entrada ahí y sus hojas en `beds` (`render/models.ts`). La construcción se para si hay un dato raro.
- **`suits`** dice qué pide cada campo. De ahí salen el aviso, el botón de sembrar todos y la ley «Descanso de la tierra», que lo hace sola. No cambia de idea en dos días, para no marear.
- **Cuánto pesa:** agotada da un 20 %, normal un 100 % y muy fuerte un 150 % (`ground`).
- **Lo sucio no se come:** por encima de 50 sale biomasa contaminada, y la limpia el digestor.
- **Fuera de los campos** el humo mancha y ahí no agarra casi nada. Lo vivo limpia y da fuerza. Una riada deja barro muy bueno, o lodo si se había vertido.
- La tierra muy fuerte se ve en el mapa como tierra labrada (`FERTILE`), y deja de verse cuando se cansa.

## Dónde compra la gente

`supply.ts`. Cada tienda con agua tiene su gente: quienes la tienen más cerca **andando**, rodeando muros y pasando puentes (`spread`, en `path.ts`).

- **`survey`** mira la ciudad: cuánta gente tiene cada tienda, cuánto tarda quien vive más lejos y para cuánto queda. La ficha, la lista de Transporte, el mapa «Tiendas» y el aviso salen de ahí.
- **`supplies`**, cada 120 pasos, deja escrito en la partida lo que usan las reglas: `b.folk` (gente por tienda) y `c.away` (lo lejos que queda cada persona). Así una partida guardada sigue exactamente igual.
- **Reparto:** una tienda pide agua y comida para un día de su gente (`aim`) y corre más prisa cuanta más tenga (`haste`). `s.first` es la que se sirve antes que ninguna otra; se quita sola al llenarse.
- **Quien va lejos lleva algo encima** (`flask`, `snack`): si vive o trabaja lejos, si ha andado mucho para comprar o si sale a una obra apartada. No vacían una tienda para eso.
- **Un depósito es tienda solo si no hay otra cerca** (`sole`). Al lado de una tienda, guarda lo que sobra.
- **Eligen por el camino, no en línea recta** (`shops`, en `agents.ts`), y si la tienda se queda sin nada mientras van, cambian de idea. Esconderse de un ataque termina donde empieza la sed.

## La fiebre

`fever.ts`. Cada contagio pasa en un sitio, y queda apuntado en `s.cases` (dos días): el mapa, el panel y el aviso solo cuentan esa lista.

- **De dónde viene.** El lodo derramado (`s.leak`) enferma a quien está cerca y se apaga a 13 casillas. Quien tiene fiebre deja suciedad (`b.germ`) donde se para, y otros la cogen ahí. También cuentan el frío, el contagio de cerca y beber de la bomba.
- **Al principio no se nota** (`aware`): unas siete horas siguen con su vida y dejan rastro.
- **Limpiar** (`scrub`) es una obra más: va quien construye, con dos de agua. Se acaba el vertido o la suciedad, y el sitio queda limpio dos días.
- **La clínica tiene camas** (`wards`: cuatro, y dos más por mejora). Ahí nadie contagia, se come, se bebe y se cura antes. Sin cama libre, se quedan en casa.
- **Ajustar:** los números están juntos en `FEVER`.

## La defensa

Quien ataca elige el tramo del muro cuando salen los rastros (`LEAD`, 0,8 días antes) y **ya no lo cambia**. Lo que enseña la pantalla es lo que va a pasar.

- **`breach.ts`** no depende de nada más que del estado: qué tramo es (`breachAt`), qué torres lo cubren y qué hay a medio hacer allí. Lo puede preguntar cualquiera.
- **`defence.ts`** pone el resto. `wayIn` busca el camino. `odds` **ensaya el combate en pequeño** con los mismos golpes, balas y muros, y dice «Aguanta», «Va justo», «No aguanta» o «Está abierto». `verdict` guarda la respuesta unos instantes, porque el mapa la pide en cada imagen.
- **Tres respuestas** (`Step`): reforzar el tramo, levantar una torre o llamar a voluntarios. Cada botón enseña cómo quedaría. Si falta material, munición o tiempo, lo dice en vez de prometer.
- **La ciudad se da prisa.** Dos más se suman a la obra (`HELP`), nadie empieza otra cosa, y la torre nace con munición. La guardia bebe, come y duerme antes, y espera detrás del tramo. Con ellos delante, las torres tienen la luz primero. El resto se mete en la casa más cercana.
- **Ajustar:** `TOWER` y `GUARD` en `breach.ts`; `TIGHT` y `LOST` en `defence.ts`; cuánto crecen los ataques, en `threats` (`waveSize`).

En 16 ciudades de 25 días, jugadas por `bot.ts`: preparándose entran en 23 de 156 ataques y mueren 38 personas; sin prepararse, en 59 de 147 y mueren 82. Lo que anuncia se cumple unas cinco de cada seis veces.

## Lo que cuenta cada ataque

Todo en `tales.ts`. Mientras dura, `s.wave.by` apunta golpe a golpe quién dispara (`fought`), quién recibe (`wounded`) y quién muere (`downed`). Al acabar, `tell` cierra la cuenta en `s.tales` y le pone nombre. **No se inventa nada:** cada frase de `ui/tales.ts` sale de un dato apuntado.

- **El nombre** es lo primero que lo distingue y no se ha usado: quién cayó, qué se llevaron, quién paró a más, cuántos había. Nunca hay dos iguales.
- **Haber estado cuenta.** Cada ataque en el muro suma un 10 % a los golpes de esa persona, hasta un 30 % (`GRIT`). La guardia llama primero a quien ya ha estado y lo devuelve a su oficio el último.
- **Sus nombres en el muro** (`carve`): una placa con una luz, en un tramo en pie junto a donde golpearon. Cuesta 4 de hormigón. Quien defienda ese tramo pega un 15 % más, y `odds` lo tiene en cuenta. Si el muro cae ahí, la placa se pierde y se puede volver a poner.
- **Nadie dispara a lo que ya ha caído**, así que a cada uno lo para una sola persona o una torre.
- **Dónde se ve:** el aviso del final (al tocarlo se abre la historia), el panel «Memoria», la ficha de cada persona, la de cada tramo, la capa «Memoria» y la última pantalla. El consejero solo pregunta si alguien cayó.
- Se guardan 24. La más antigua sin placa deja sitio.

Medido con `bot.ts` en 16 ciudades de 25 días, preparándose: entran en 17 de 147 ataques y mueren 33 personas. Antes de esto eran 23 de 156 y 38: la dificultad apenas cambia.

## La gente que cambia la ciudad

Todo en `ties.ts`, y sale de lo que `tales.ts` apuntó. `willing` dice si se puede llamar a alguien al muro; `eager`, quién va antes.

- **Quien enseña** (`s.school`). Con tres ataques a la espalda alguien puede dejar el muro y enseñar, una persona cada vez. Cada 0,8 días llama a tres que estén en condiciones. Van andando al patio (`act: 'drill'`) y la lección **solo cuenta para quien llega y si el maestro está**. Cada una vale como un ataque vivido (`drill`), con el mismo tope del 30 %. Si muere o se va, se acaba la escuela. El patio busca otro sitio si se construye encima.
- **Quien no quiere subir** (`c.wont`). Al caer alguien en un ataque, `grieve` busca a quien más ha aguantado entre quienes aprendieron de esa persona, vivían con ella o habían estado a su lado en dos ataques. Hay tres a la vez como mucho.
- **Lo que pide** sale de cómo pasó (`wish`): una torre si nada cubría ese tramo, un muro mejor si se rompió, y si no, su nombre en el muro. Un toque lo hace (`grant`), pero vuelve cuando está **terminado**. Desde entonces sube por quien perdió (`vow`): va la primera y pega un 10 % más.
- **Obligarle** (`force`) lo devuelve hoy, con un 30 % menos de fuerza en el siguiente ataque y tres puntos menos de apoyo. **Sin hacer nada**, se le pasa en cinco días.
- **Dónde se ve:** el patio y el bocadillo en el mapa, la ficha de cada persona, «Quién defiende el muro» en Gente, un aviso del consejero y las historias de los ataques.
- **Añadir algo que pedir:** una línea en `wish`, `granted`, `TOLL` y `grant`, y su texto en `ASK` (`ui/ties.ts`).

Medido con `bot.ts`, que concede lo que piden y pone a enseñar a quien puede, en 16 ciudades de 25 días: 16 brechas en 147 ataques y 26 muertes (antes, 17 en 147 y 33). En ocho de esas ciudades: siete negativas en cinco de ellas, y una escuela por ciudad desde el día 14 o el 17.

## Los enemigos que aprenden

Lo que traen y quién mira está en `cunning.ts`. Lo decide el jefe (`chief.ts`, más abajo).

- **Qué traen** (`Trick`): **chapas** contra las torres o **humo** contra la gente. Lo que toque pega un 40 % menos (`blunt`), y con algo encima vienen un 8 % menos. Nunca traen dos cosas a la vez, ni nada en los dos primeros ataques.
- **El cebo** no funciona tres veces seguidas (`wary`).
- **El ojeador** (`s.omen.eye`). Desde el segundo ataque, alguien mira desde fuera mientras llegan las señales. Dos personas pueden ir a por él (`hunt`, `act: 'hunt'`): si llegan, el ataque viene sin truco, cuenta qué piensa el jefe y una vuelve con 20 de salud menos. Cada ojeador perdido hace que el siguiente se vaya antes (`s.wild.shy`). Cuando uno escapa, vuelven a confiarse.
- **Lo que se ve es lo que pasa:** el truco se decide con las primeras señales y no cambia. `odds` ya lo cuenta, así que «Aguanta» o «No aguanta» lo incluye.
- **Dónde se ve:** «Lo que han aprendido» en Lo de fuera, el ojeador, las chapas y el humo en el mapa, un aviso y las historias.
- **Añadir un truco:** su nombre en `Trick`, sus planes en `PLANS` (y volver a entrenar), qué cambia en `blunt` y su texto en `DOES` (`ui/cunning.ts`).

## Quién manda fuera: el jefe y su cerebro

Dos archivos. `brain.ts` calcula y `chief.ts` tiene carácter.

**El cerebro** es una red neuronal muy pequeña: trece datos de entrada, ocho neuronas y 121 números en `src/data/brain.json`. Corre dentro del juego, sin internet, y solo piensa una vez por ataque.

- **Qué ve** (`look`): lo que se ve desde fuera de cada lado (muro, huecos, torres, guardia, distancia) y lo que recuerda (cómo le fue allí, quién paró a los suyos). No ve nada que un vecino no pudiera ver.
- **Qué decide** (`muster`): puntúa nueve planes, tres lados por tres formas de venir (sin nada, con chapas o con humo), y elige. Lo hace un día y cuarto antes. Con algo encima vienen menos.
- **Cómo aprende de esta ciudad** (`learn`): la red no cambia mientras se juega. Al lado lleva seis notas, una por lado y una por forma de venir, que se corrigen tras cada ataque y se olvidan poco a poco. Se guardan en `s.chief.own`.
- **Por qué** (`reasons`): se quita cada dato y se mira cuánto cambia la nota. Solo se dice si pesa y es verdad.
- **Los primeros ataques** se equivoca más a propósito (`HEAD`), para que haya tiempo de aprender a jugar.

**El jefe** hace algo con esa nota:

- Si lo ve claro, **exige comida** a cambio de no venir. Quien paga gana tres días, pero los alimenta: vuelven siendo más y piden más.
- Si no lo ve claro, puede ir **de farol**: si no se paga, se da la vuelta. No se sabe hasta que alguien pilla al ojeador.
- Si pierde varias veces seguidas, puede **ofrecer paz**: deja materiales y vuelve con más gente.
- Si le queman el campamento, **se venga**: no habla y va a lo más seguro. El humor (`mood`) se enfría con los días.

### La alianza y la traición

Todo en `ally.ts`. Tras un trato cumplido (pagar, aceptar la paz o cerrar un trato en su campamento), y si no está enfadado, el jefe propone asaltar Cabecera juntos en vez de atacar (`proposes`).

- **Se prepara en dos días.** Se elige cuánta guardia va: dos, tres o cuatro. Mientras tanto no ataca.
- **No hay dados en la traición** (`tempted`). Diecinueve horas antes de salir, la red mira vuestro muro sin quienes se van y el de Cabecera con todos los que irán. Si el vuestro le parece más fácil, os traiciona. Lo que os debe (`faith`) solo inclina un poco la balanza. Un muro mejor o menos gente fuera lo cambia.
- **Se puede saber.** Cuando ya lo ha decidido manda un ojeador. Si lo pilláis, cuenta si va en serio.
- **Si es una trampa y lo sabéis,** la guardia puede fingir que se va y esperarlo en casa. Si no lo sabéis, llega con esa gente en el camino del norte.
- **Si cumple,** el asalto se juega de verdad en la partida de Cabecera (`launch` sobre `s.rival`): sus torres, su muro y su gente. Si entran, la mitad del botín sale de sus almacenes y la presa queda abierta cuatro días. En los dos casos se acaban los tratos y la confianza baja 35.
- **También podéis traicionarlo vosotros** (`inform`): Cabecera se fía más, el jefe pierde gente y vuelve a vengarse.
- Quien ha traicionado o ha sido vendido no vuelve a proponerlo. Tras un asalto ganado hace falta otro trato.

### Tres bandos

En `third.ts`, con una sola regla (`turn`): antes de cada ataque, el jefe compara vuestro muro con el de Cabecera y va a por el más fácil. Cada ataque seguido que se estrella contra vosotros le hace mirar más río arriba. Empieza tras el tercer ataque y no se repite en cinco días.

Cuando le toca a Cabecera, busca a alguien:

- **Si se fía de vosotros** (confianza de 30 o más) pide gente. Podéis mandar a dos de la guardia. Saben que viene, pero no por dónde: quien va se lo dice, y su guardia ya está en el muro cuando empieza. Sola, la pillan por sorpresa. Se probó a elegir cuántos van y no cambiaba nada: lo que decide es el aviso.
- **Si no se fía,** paga al jefe con comida de sus almacenes para que venga a por vosotros, y ese ataque trae más gente. Se deshace haciendo las paces: les dais algo que les falte.

**La gente que va es la misma que vuelve** (`lend.ts`). Mientras está allí no cuenta aquí, y nadie ocupa su puesto en la guardia. El combate se juega en la partida de Cabecera. Vuelven con sus heridas y sus recuerdos, y quien cae se llora aquí. Van de azul, el color de quien ha venido a ayudar.

**Cabecera recuerda** (`pact.past`): cuántas veces la ayudasteis, avisasteis, dejasteis sola o asaltasteis. Eso mueve el punto al que vuelve su confianza con los días (`settles`). Quien la ayudó recibe el favor: manda dos guardias cuando vuestro muro no parece aguantar.

El jefe también lo ve: ayudar a Cabecera le molesta.

Medido en 12 ciudades de 28 días, con `bot.ts`:

| | Llamadas | Sobornos | Cabecera aguanta | Favores devueltos | Confianza al final | Muertes aquí |
|---|---|---|---|---|---|---|
| Ir siempre | 28 | 0 | 18 de 26 | 16 | 70 % | 15 |
| No ir nunca | 13 | 14 | 5 de 13 | 0 | 12 % | 14 |

Y desde la misma llamada, jugando los dos futuros (19 llamadas): sola, entran en 14; con dos de los vuestros, en 2.

### Volver a entrenarlo

Hace falta si cambian el muro, las torres, los enemigos o lo que ve (`SEES`).

```
mkdir ataques
node --experimental-strip-types tools/brain/play.ts 1 90 > ataques/a.jsonl
node --experimental-strip-types tools/brain/play.ts 1 60 25 upriver > ataques/cabecera.jsonl
node --experimental-strip-types tools/brain/train.ts ataques --write
```

`play.ts` guarda la partida antes de cada ataque y prueba los nueve planes desde ahí, en ciudades que se defienden de ocho formas distintas. Con `upriver` los ataques son contra Cabecera: sin ellos la red la cree mucho más fuerte de lo que es y traicionaría siempre. Es lo que más tarda: conviene repartirlo por semillas entre varios procesos. `train.ts` tarda segundos y siempre mide con ciudades, o con formas de defenderse, que no ha usado para aprender.

### Medido

Entrenada con 828 ataques en 114 partidas, 363 de ellos contra Cabecera. Cuántas veces consigue entrar el plan elegido:

| | Ciudades que no ha visto | Defensas que no ha visto |
|---|---|---|
| Al azar | 45 % | 45 % |
| La regla de antes | 46 % | 46 % |
| La red | 55 % | 55 % |
| La red, aprendiendo de la ciudad | 54 % | 56 % |
| Lo mejor posible | 71 % | 71 % |

La red gana a la regla. Lo que añade aprender de la ciudad es poco: entre uno y tres puntos contra defensas que no conoce y nada contra las que sí. Contra una ciudad que lo tiene todo acierta lo mismo que la regla: ahí casi nada entra. Sus números se pueden comparar entre ciudades, que es lo que pide la alianza: cuando dice 53 % contra Cabecera, entran el 53 % de las veces, y contra la vuestra el 55 %.

La partida entera, con `bot.ts` en 16 ciudades de 25 días y la red de la 0.77:

| | Muertes | Brechas | Ataques |
|---|---|---|---|
| 0.76, sin jefe | 24 | 19 | 145 |
| Pagar solo si el muro no aguantaría | 22 | 12 | 119 |
| Pagar siempre | 20 | 12 | 116 |
| No pagar nunca | 26 | 17 | 141 |

La alianza, con la red de la 0.78 y Cabecera jugando, en 12 ciudades de 28 días:

| | Muertes | Alianzas | Traiciones | Asaltos ganados |
|---|---|---|---|---|
| Decir siempre que no | 19 | 0 | | |
| Aceptar a ciegas | 14 | 16 | 6 | 5 de 7 |
| Aceptar y cazar al ojeador | 15 | 16 | 6 | 4 de 8 |

Con 12 ciudades, esas diferencias de muertes pueden ser suerte. Lo que se buscaba es que ninguna respuesta sea siempre la buena.

En las 16 ciudades de la primera tabla exige comida unas 29 veces, seis de ellas de farol, y ofrece paz cuatro.

## Su campamento

Todo en `camp.ts`. Es la forma de adelantarse en vez de esperar el siguiente ataque.

- **Se encuentra** al pillar a un ojeador (`found`). Es un sitio real, fuera del muro y al alcance a pie, y dura cuatro días (`s.camp`).
- **Se va andando** (`set`, `act: 'camp'`): comen y beben antes de salir, se esperan al llegar y mientras tanto faltan en casa. Solo da tiempo a una cosa.
- **Asaltarlo** (cinco personas): se compara la fuerza de quienes van con cuántos lo guardan (`force`). Si ganan, traen botín y el próximo ataque es la mitad. Siempre vuelven con heridas.
- **Robarles** (dos): la suerte depende de lo que saben (`luckOf`). Si sale bien, botín y un ataque un 35 % menor.
- **Pagarles** (una): comida a cambio de que el próximo ataque no venga. Si ya venía, se da la vuelta. A Los Cimentadores no les gusta.
- **Repetir cuesta más** (`s.wild.gone`): más guardias, menos suerte o un precio más alto.
- **Lo que se dice es lo que pasa:** la ficha usa las mismas funciones que deciden, y lo que se contó al salir es lo que se encuentran (`go.n`). Si alguien no llega, la fuerza baja. Durante un ataque casi no queda nadie guardándolo.
- **Añadir otra salida:** su nombre en `Way3` y `WAYS`, sus números en `CAMP`, qué pasa en `settle` y su texto en `ui/camp.ts`.

Medido en 16 ciudades de 25 días, con el jugador automático:

| Qué se hace con el campamento | Muertes | Brechas |
|---|---|---|
| Nada | 41 | 18 |
| Siempre asaltar | 32 | 16 |
| Siempre robar | 33 | 18 |
| Siempre pagar | 35 | 15 |
| Lo que convenga cada vez | 24 | 19 |

Las brechas apenas cambian: lo que baja son las muertes. Entre las tres salidas la diferencia es demasiado pequeña para ordenarlas.

## Edificios que cambian

Un edificio se vuelve otra cosa según lo que tiene alrededor. No hay sucesos fijos: hay **sentidos**, que miden el sitio de 0 a 1, y **cambios**, que dicen qué sentidos piden.

- **Los sentidos** (`SENSES`, en `src/sim/drift.ts`): humedad, falta de luz, humo, escasez, desigualdad, falta de vigilancia, gente que pasa, calma, tierra viva y oficio.
- **Los cambios** (`src/data/drifts.json`): criadero de setas, bazar negro, casas de hollín, tertulia, patio vivo y taller maestro. Todos dan algo y casi todos cuestan algo.
- **El ritmo.** Se mira ocho veces al día. Si se cumple todo, avanza hasta completarse en `days` días; si deja de cumplirse, retrocede a menos de la mitad de velocidad. A medio camino ya se ve en el dibujo.
- **Lo que decides.** Que se quede (gratis y para siempre, pase lo que pase alrededor) o quitarlo (cuesta material y en seis días no vuelve). Cada decisión gusta a unas corrientes y molesta a otras. Si no haces nada, manda el sitio.
- **Dónde se ve.** El propio edificio, su ficha con los porqués, la lista de «Barrios» y la capa «Cambios» del mapa.

**Añadir un cambio:** una entrada en `drifts.json` y su dibujo en `LOOK` (`src/render/drift.ts`). Si el archivo tiene un error, `npm run build` se para y lo dice en claro. **Añadir un sentido:** una línea en `SENSES`.

Medido con el robot de siempre, que se queda lo bueno y quita lo malo, 12 ciudades de 25 días: no cae ninguna, 456 personas vivas y 199 muertes. Antes de los cambios eran 475 y 204. Los seis cambios aparecen sin forzarlos, uno cada dos o tres días.

Midiéndolo apareció un consejo sin pareja: el aviso decía «Cerrarla» con la presa baja y nadie volvía a decir que se abriera. Una ciudad murió de sed con el embalse al 91 %. Ahora, si hay agua de sobra arriba y las bombas de abajo están secas, propone abrir a medias (`free` en `advisor.ts`).

## El mar abierto

Todo en `sea.ts`. **Junto a la costa no pasa nada; entre la costa y las islas, sí** (`exposed`). Quien no comercia no corre este riesgo.

- **Temporales.** Se ven venir unas ocho horas antes. Mientras duran, la barcaza que esté fuera va despacio y pierde carga.
- **Saqueadores.** Cada tres a cinco días, si comercias o tienes una aldea amiga. Esperan en el horizonte y van a por una barcaza o a por una aldea. A la barcaza sin escolta le quitan hasta 10 de carga por cada uno. La aldea que se queda sola pierde confianza en ti y parte de su gente huye a tu muelle.
- **A puerto** (`harbor`). Las barcazas se saltan las aldeas y siguen con la ronda de la costa. Vuelven solas cuando pasa el peligro. Si no encuentran la barcaza en día y medio largo, los saqueadores van a por una aldea.
- **Escolta** (`defend`). Hasta tres guardias de verdad van andando al muelle, suben, comen de la carga y faltan en el muro. El panel cuenta solo a quien puede ir (`crewFor`) y dice antes si bastan (`odds`): por debajo de 0, pierden.

En 24 encuentros con un grupo pequeño, la escolta ganó los 24. Contra seis, un guardia o dos pierden siempre y tres van justos.

Medido con el robot, 8 partidas de 25 días por respuesta y sin ataques al muro:

| Respuesta | Ataques | Robos o saqueos | Confianza media | Muertes |
|---|---|---|---|---|
| Escolta | 30 | 1 | 43 | 44 |
| No hacer caso | 36 | 26 | 42 | 38 |
| A puerto | 36 | 24 | 35 | 44 |

Si la escolta gana, tardan al menos seis días en volver. Las muertes varían tanto de una partida a otra que esa diferencia no dice nada. Con ataques al muro, en 12 semillas aparte: 311 muertes contestando y 331 sin contestar.

La guardia que está en el mar falta en el muro. El panel avisa si no habrá vuelto para el próximo ataque por tierra (`late`): en una partida, mandarla igual dejó el muro vacío y se perdieron dos máquinas de agua.

## Lo que viene de fuera

Cinco criaturas, y cada una va a por algo distinto. Todo lo que se lee y casi todos los números están en `src/data/monsters.json`.

| Criatura | Va a por | Qué la frena | Quién lo paga |
|---|---|---|---|
| Carroñeros de ceniza | Huecos del muro; roban comida y biomasa | Cerrar el muro, dejarles cebo | El Libro Pálido |
| Arietes de escoria | Compuertas, que dejan atrancadas y abiertas. Al caer, un charco donde nadie repara | Torres con munición, apuntalar | Los Cimentadores |
| Tejedores de espora | Placas e invernaderos, que dejan de funcionar | Biofiltros; después, podar o esperar tres días | Coro Verde |
| Sifones de Meridiano | La batería, y apagan los edificios de alrededor | Bajar la luz un rato | Frente Voltio |
| Leva de marea | El puerto y, con la compuerta baja abierta, las bombas del canal | Cerrar la compuerta, armar a Los del Muelle | Los del Muelle |

- **Qué los atrae** (`wild.ts`, de 0 a 1): el verde y el agua (`bio`), la luz, el ruido y las antenas de Meridiano (`net`), y la semilla alquilada, sobre todo si se debe (`trail`). Deciden quién viene y cuántos.
- **Avisan.** Medio día antes hay huellas, humo, temblores o espuma en el mapa, y el panel «Amenazas» dice quién viene, por dónde y qué se puede preparar. La lista del aviso (`s.omen`) es la misma que ataca.
- **Lo que sueltan** se recoge al acabar: biomasa contaminada, que limpia un digestor; chatarra y mineral; conductores y núcleos. Con tres núcleos se copia la semilla de Meridiano sin pedir permiso a nadie.
- **Cambiarlos enteros.** `threat.ts` solo sabe de `ThreatAdapter`. `monsters.ts` es uno; `useThreat(otro)` pone otro, y así lo hacen las pruebas con sus muñecos (`test/dummies.ts`).
- **Añadir uno:** su entrada en `monsters.json`, su dibujo en `LOOK` (`render/beasts.ts`) y, si hace algo nuevo, su caso en `monsters.ts`.

Medido con un robot que no usa ninguna de las defensas nuevas, 12 ciudades de 25 días: no cae ninguna, 475 personas vivas y 220 muertes. Con los muñecos de antes eran 434 y 205.

## Simplificado a propósito en esta entrega

- El agua cruda va por tubería invisible, según la presión. Todo lo demás se lleva a mano, en carro o en barcaza.
- Dentro de un tramo del canal el nivel es el mismo en todas partes. Fuera de él, el agua sí corre casilla a casilla.
- Las barcazas no chocan entre ellas ni se hunden. Los saqueadores solo atacan en el mar: nunca desembarcan.
- El enfado sale de cada persona. Los grupos no pelean entre ellos: compiten por lo mismo, tus manos y tu caja.
- Las tres aldeas del mar son más simples que Cabecera: no tienen edificios, leyes ni corrientes propias.
- Cabecera está construida sobre el mismo trazado que tu ciudad. No tiene barcas ni aldeas amigas.
- El valle de Cabecera no cambia: solo cuenta el tuyo.
