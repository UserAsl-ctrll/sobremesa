# Verdant Covenant

> **Dormido.** No sale en la app; el código y las pruebas siguen vivos. Cómo despertarlo, en el [README](../README.md#juegos-dormidos).

Una ciudad que vive sola después del fin del mundo. Tú marcas zonas, levantas lo de todos, repartes manos y reservas, y pactas con cuatro bandos; cada vecino vive su vida y se acuerda de lo que haces. Uno de los dos juegos de Sobremesa; los archivos se llaman Dique. TypeScript y Canvas, sin dependencias en marcha y sin una sola imagen: todos los píxeles se calculan.

## Ponerlo en marcha

```
npm install
npm run dev      # http://localhost:5173, se rehace al guardar
npm run build    # ../assets/dique/index.html, la página que lleva la app
node test/ciudad.mjs     # la juega con el dedo a cuatro tamaños de móvil (necesita Playwright); con `- 320`, solo ese
npm test         # reglas, libros de cuentas, circuitos y temario
```

## Dónde está cada cosa

| Carpeta | Qué hace | Qué no hace nunca |
|---|---|---|
| `src/town` | Reglas y cuentas, sin pantalla | Tocar la pantalla o el reloj, o usar `Math.random`: la suerte se guarda con la partida |
| `src/render` | Pinta un estado. `paint.ts` esculpe piezas, `models.ts` y `blocks.ts` las definen, `ground.ts` el suelo, `town.ts` lo junta. `scheme.ts` dibuja el circuito del reto y `piece.ts` cada componente por fuera y por dentro | Cambiar el estado |
| `src/ui` | Paneles y controles | Aplicar reglas: solo da órdenes a `town` |
| `src/phone.ts` | Lo que se le pide al móvil cuando va dentro de la app. En un navegador no hace nada | |
| `src/main.ts` | El bucle que une las tres | |

## La ciudad

Todo está en `src/town`. Se pinta con `src/render/town.ts`, `blocks.ts` y `sprites.ts`, y se maneja con `src/ui/town.ts` (qué hace cada botón) y `panels.ts` (qué dice cada ficha).

| Archivo | Qué tiene |
|---|---|
| `data.ts` | **Todos los números:** duración del día, zonas, materiales, precios, edificios, rangos, bandos y leyes. Para cambiar el juego casi siempre basta con esto |
| `city.ts` | El valle, las parcelas, las calles, el almacén, el dinero y la partida guardada. `draft…` propone y `apply` lo hace |
| `folk.ts` | Cada persona: qué hace ahora, a dónde va, qué lleva y por qué |
| `memory.ts` | Qué recuerda, cuánto le pesa, cómo se le pasa y cómo le cambia el ánimo o el bando |
| `politics.ts` | Los veinte asientos, las votaciones, las promesas y las decisiones que llegan |
| `economy.ts` | Las cajas de cada negocio, los préstamos y la caravana |
| `life.ts` | Luz, agua, humo, suelo, tiempo, ánimo y servicios |
| `growth.ts` | Qué hace falta, quién construye, quién llega y quién se va |
| `council.ts` | El consejo: construye y reparte cuando el jugador no quiere |
| `advice.ts` | La frase de arriba: una cosa cada vez y el menú que la arregla |
| `circuit.ts` | El banco de pruebas eléctrico: resuelve un circuito de continua, en reposo o paso a paso en el tiempo, y dice qué se quema, con qué número y contra qué límite |
| `control.ts` | Lazos cerrados: un PID de verdad contra algo que tarda en responder, y las cuatro medidas con las que se juzga un mando |
| `book.ts` | **El temario:** cada concepto con su ley y su fórmula, y el problema de la ciudad que obliga a usarla. Para añadir uno, una entrada en `CARD` y otra en `TRIAL` |
| `lab.ts` | Qué se ha roto, qué sabes, y si lo que propones funciona de verdad |
| `notes.ts` | **El libro:** el ejemplo resuelto de cada concepto, cómo se hace con las manos y qué buscar en vídeo |
| `pieces.ts` | **El taller:** qué es cada pieza, para qué sirve y cómo está hecha por dentro |
| `electronica.ts`, `componentes.ts` | El resto de la electrónica: 26 conceptos y 19 piezas más, y de las 35 cómo se conectan y cómo saber si están rotas |
| `ruta.ts` | **El camino:** los siete tramos en que se aprende la electrónica, en orden. Todo concepto, pieza y práctica está en uno y solo uno, y nada pide saber algo que venga después |
| `practicas.ts` | **Las prácticas:** once montajes con piezas de verdad y pilas, con el número que tiene que marcar el aparato |
| `path.ts`, `mayor.ts` | Caminos por el mapa, y el personaje del jugador |

**Tiempo.** Diez pasos por segundo. Un día son 24 horas y dura seis minutos; una estación, siete días; un año, cuatro estaciones. La gente trabaja, cena y duerme a sus horas. Se puede ir a ×3 y ×8, y saltar la noche.

**Cómo corren las cosas.** Comida, madera, chatarra y piezas existen de verdad: alguien las cultiva, las corta o las saca de una ruina y las lleva en bici o carretilla. Una obra no avanza hasta que llega su material y hay manos. Lo que pasa de la reserva que marca el jugador se lo lleva la caravana.

**Quién construye.** La cuadrilla de Obras hace primero lo que el jugador marca con prisa, luego huertas y lo de todos. Cada familia levanta su casa y cada dueño su negocio al salir del trabajo, y quien no tiene tarea ayuda a sus vecinos. Viene gente según las camas terminadas, no según los solares. Cuanto mayor es el sitio, más se da por hecho: una cabaña es suerte en un campamento y poca cosa en una ciudad.

**El cuaderno.** De vez en cuando algo se para: la bomba, las placas, el taller. Para arreglarlo hay que resolver un problema de electricidad con números, y lo que se propone no lo juzga nadie de oídas. Las piezas se eligen del almacén y las medidas se escriben; si falta un dato no se adivina, se pide. Si falla, se dice con qué número y contra qué límite.

**El bucle de un problema**, siempre el mismo: algo se rompe → se ve la pieza de verdad y se mide cómo está (`mide`) → se propone modelo, valores y números → el solucionador lo monta → si no cumple, dice qué límite se pasa y enseña la cuenta con lo que se ha elegido (`pasos`, y la del calor sale sola) → si cumple, vuelve a funcionar y queda la ficha con tu montaje. Con datos a medias no se monta nada: «Especificación incompleta. Falta: …». El reto `regulador` es el modelo a copiar: usa todo, incluidas las hojas de datos (`hoja`). Todos los retos, los de electricidad y los de la huerta, miden antes y enseñan su cuenta, hecha con la fórmula del libro y no con el solucionador: una prueba comprueba que los dos dan lo mismo. Una prueba comprueba que en cada elección de cada reto haya alguna mala.

Hay tres maneras de comprobarlo, y un reto usa una:

| Cómo se juzga | Qué hace | Para qué |
|---|---|---|
| `wire` | Monta el circuito y lo resuelve en reposo (`circuit.ts`: análisis nodal, las fuentes por su equivalente de corriente, diodos a trozos, reguladores lineales y conmutados, y límites de corriente, potencia, tensión y temperatura de unión) | Ohm, fusibles, cables, LED, MOSFET |
| `sim` | Lo mismo paso a paso en el tiempo, con condensadores y bobinas, y algo que cambia por el camino | Constantes de tiempo, y la punta de tensión al cortar una bobina |
| `ctrl` | Un lazo cerrado (`control.ts`): PID con su paso, sus topes y su anti-windup contra algo que tarda en responder | Mandos, retardo, sobredosis |
| `calc` | Cuentas con nombre, sin circuito | Resolución de un conversor, calibrar una sonda, balance de riego, mezcla de un compost, hierro bloqueado por el pH |

**El libro.** Cada concepto tiene su página, y se abre desde el cuaderno o desde el propio problema: lo que dice la ley, su fórmula, **un ejemplo resuelto con otros números** -que enseña el camino sin dar la respuesta, por eso no cuenta como pista-, **cómo se hace eso de verdad con las manos** -polaridades, qué se mide en serie y qué en paralelo, cómo se calibra una sonda, por qué el montón de compost huele- y qué buscar para verlo hecho en vídeo. Eso último es una búsqueda, no un enlace guardado: los enlaces caducan y la búsqueda no. Sale del juego, que por dentro nunca abre internet. Todo eso está en `notes.ts`.

**El taller.** Treinta y cinco piezas y herramientas, en fotos reales, por fuera y abiertas: la resistencia con su surco en espiral, el electrolítico con sus dos láminas enrolladas, el LED con su copa y su hilo de oro, el MOSFET con su puerta aislada, la celda de batería con sus capas, la célula solar con su unión. Cada una cuenta qué es, para qué sirve, cómo está hecha y por qué eso le da sus propiedades, y cómo se lee lo que lleva escrito -el código de colores, el 104 de un cerámico, los 470 µF 25 V de un electrolítico-. Las palabras están en `town/pieces.ts`. Las fotos, en `assets/dique/foto-*.webp`, y en `town/photos.ts` su pie, sus números y de quién es cada una (Wikimedia Commons: autor y licencia siempre a la vista). Para añadir una: el archivo y su entrada; las pruebas avisan si falta algo. Una pieza sin fotos enseña el dibujo de `render/piece.ts`; se llega desde el cuaderno, desde la ficha del concepto o tocando la pieza en el esquema.

**El esquema.** En los retos de circuito se dibuja lo que estás montando, a partir de las mismas piezas que después se resuelven, con sus símbolos de toda la vida y los valores que has elegido (`render/scheme.ts`). Cambia al cambiar una pieza, y lo que aún no has elegido pone «—».

El temario está en `book.ts`, en dos campos que van por su cuenta: **electricidad**, 51 conceptos de nivel 0 a 3, desde cómo se une un cable a otro, de la ley de Ohm a seguir el punto de máxima potencia de un panel, y **huerta**, 8 de nivel 0 a 1, del agua que guarda un suelo a por qué una planta amarillea rodeada de hierro. Cada ficha trae su ley, su fórmula y su problema; cada uno con su ley, su fórmula y su problema. Una ficha se da por sabida a la tercera vez seguida sin fallo ni pista, y se sube de nivel sabiendo cuatro del nivel de abajo. Si no arreglas una avería en cuatro días la arregla la cuadrilla, cuesta dinero y no se aprende nada.

**Lo que siempre se cumple**, y se prueba en `test/town.test.ts`: no se crea ni se pierde una moneda; no hay vehículo sin carga, dueño y destino; sin nadie que mande no se prospera; haciendo solo lo que dice la frase de arriba se llega a aldea; una ley sale si junta once asientos; una promesa rota se recuerda; ningún bando desaparece.

**Partidas de antes.** Las de versiones anteriores a la 0.87 no caben en estas reglas. No se borran: `main.ts` las deja como estaban en `old`.

**Añadir un edificio:** una entrada en `SERVICE` y un dibujo en `render/blocks.ts`. **Una ley:** una entrada en `LAWS` y su efecto donde toque. **Una decisión:** una entrada en `MATTERS`. **Un recuerdo:** una entrada en `KIND`. Los menús salen solos.
