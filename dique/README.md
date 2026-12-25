# Dique

Una colonia solarpunk entre un canal y el mar. Uno de los tres juegos de Sobremesa. TypeScript y Canvas, sin dependencias en marcha y sin una sola imagen: todos los píxeles se calculan.

## Ponerlo en marcha

```
npm install
npm run dev      # http://localhost:5173, se rehace al guardar
npm run build    # ../assets/dique/index.html, la página que lleva la app
node test/pantalla.mjs   # la abre a cuatro tamaños de móvil (necesita Playwright)
npm test         # reglas y libros de cuentas
npm run sim -- 7 10   # diez días de la semilla 7 sin pantalla
```

## Dónde está cada cosa

| Carpeta | Qué hace | Qué no hace nunca |
|---|---|---|
| `src/sim` | Reglas. `data.ts` tiene todos los números y recetas; `sim.ts` da un paso | Tocar la pantalla, el reloj o `Math.random` |
| `src/render` | Pinta un estado. `paint.ts` esculpe piezas, `models.ts` las define, `ground.ts` el suelo, `draw.ts` lo junta | Cambiar el estado |
| `src/ui` | Paneles y controles | Aplicar reglas: solo da órdenes a `sim` |
| `src/phone.ts` | Lo que se le pide al móvil cuando va dentro de la app. En un navegador no hace nada | |
| `src/main.ts` | El bucle que une las tres | |

**Añadir un edificio:** una entrada en `KIND` (`data.ts`) y un dibujo en `models.ts`. Los menús, el transporte y las averías salen solos.

## Lo que siempre se cumple

- **Nada aparece ni desaparece.** Por cada recurso: al empezar + hecho − gastado = lo que hay en almacenes, obras y manos. Lo mismo con el dinero. Lo comprueba una prueba con órdenes al azar.
- **La luz también cuenta.** Generada + batería = usada + guardada + sobrante. Si falta, se corta por prioridad.
- **Misma semilla y mismas órdenes, misma partida.** Diez pasos fijos por segundo, y el azar vive dentro de la partida guardada.
- **Una sola posición, dos vistas.** Con `x`, `y` en casillas y `z` en niveles:
  - 60°: `X = (x − y) · 16`, `Y = (x + y) · 8 − z · 9`
  - 90°: `X = x · 16`, `Y = y · 16`
  - La cámara guarda `x`, `y` y aumento, por eso Tab no pierde el sitio ni la selección.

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

## La amenaza se cambia entera

`threat.ts` define `ThreatAdapter` (`spawnVectors`, `attractionSignals`, `attackProfiles`, `onImpact`). Lo que hay ahora son muñecos de prueba de alambre. `useThreat(otro)` los sustituye sin tocar nada más.

## Simplificado a propósito en esta entrega

- El agua cruda va por tubería invisible, según la presión. Todo lo demás se lleva a mano, en carro o en gabarra.
- El canal es un depósito con tres posiciones de compuerta, no agua que corre casilla a casilla.
- Hay una ruta de gabarras, entre el muelle y la cantera.
- El enfado sale de cada persona. Los grupos no pelean entre ellos: compiten por lo mismo, tus manos y tu caja.

## Entrega 2

1. **Agua de verdad:** esclusas por tramo, riadas que arrancan puentes, cultivos que se inundan.
2. **Barcos con ruta:** varias paradas, cola en el muelle, carga elegida por parada.
