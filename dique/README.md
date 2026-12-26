# Verdant Covenant

Una ciudad que vive sola después del fin del mundo. Tú pintas barrios, pones impuestos, leyes y rumbo; los vecinos construyen, trabajan, compran, quiebran y se mudan por su cuenta. Uno de los dos juegos de Sobremesa; los archivos se llaman Dique. TypeScript y Canvas, sin dependencias en marcha y sin una sola imagen: todos los píxeles se calculan.

## Ponerlo en marcha

```
npm install
npm run dev      # http://localhost:5173, se rehace al guardar
npm run build    # ../assets/dique/index.html, la página que lleva la app
node test/ciudad.mjs     # la juega con el dedo a cuatro tamaños de móvil (necesita Playwright); con `- 320`, solo ese
npm test         # reglas y libros de cuentas
```

## Dónde está cada cosa

| Carpeta | Qué hace | Qué no hace nunca |
|---|---|---|
| `src/town` | Reglas y cuentas, sin pantalla | Tocar la pantalla o el reloj. Solo `people.ts`, la gente que se ve, usa `Math.random` |
| `src/render` | Pinta un estado. `paint.ts` esculpe piezas, `models.ts` y `blocks.ts` las definen, `ground.ts` el suelo, `town.ts` lo junta | Cambiar el estado |
| `src/ui` | Paneles y controles | Aplicar reglas: solo da órdenes a `town` |
| `src/phone.ts` | Lo que se le pide al móvil cuando va dentro de la app. En un navegador no hace nada | |
| `src/main.ts` | El bucle que une las tres | |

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
