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

## La amenaza se cambia entera

`threat.ts` define `ThreatAdapter` (`spawnVectors`, `attractionSignals`, `attackProfiles`, `onImpact`). Lo que hay ahora son muñecos de prueba de alambre. `useThreat(otro)` los sustituye sin tocar nada más.

## Simplificado a propósito en esta entrega

- El agua cruda va por tubería invisible, según la presión. Todo lo demás se lleva a mano, en carro o en gabarra.
- El canal es un depósito con tres posiciones de compuerta, no agua que corre casilla a casilla.
- Hay una ruta de gabarras, entre el muelle y la cantera.
- El enfado es de cada persona; todavía no hay grupos con nombre.

## Entrega 2

1. **Agua de verdad:** esclusas por tramo, riadas que arrancan puentes, cultivos que se inundan.
2. **Barcos con ruta:** varias paradas, cola en el muelle, carga elegida por parada.
3. **Facciones:** quien recuerda lo mismo se junta, pide algo y negocia.
