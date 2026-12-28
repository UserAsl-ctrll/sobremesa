# Cencellada

> **Dormido.** No sale en la app; el código y las pruebas siguen vivos. Cómo despertarlo, en el [README](../README.md#juegos-dormidos).

Reparto en un valle nevado: 3D de baja resolución, carga que pesa y una radio que inquieta. Es una sola página que la app abre desde `assets/cencellada/index.html`. No usa internet.

```sh
npm install
npm run dev        # http://localhost:5174, se rehace al guardar. Flechas o WASD, espacio para el freno de mano
npm run build      # la página que lleva la app: hay que ejecutarlo antes de compilarla
npm test           # reglas y física, con un piloto que lleva la caja llena a cada sitio
npm run pantalla   # todas las pantallas en horizontal, a cinco tamaños, y un envío entero. FOTOS=carpeta guarda las fotos
npm run turnos -- 6 11   # cuánto se gana al día: 6 partidas a 11 m/s
```

## Dónde se cambia cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Precios, pagas, deuda, gasolina, sueño y frío | `REGLAS` en `src/nucleo/partida.ts`, y después `npm run turnos` |
| Tienda y taller | `COSAS` y `TALLER`, en el mismo archivo |
| Sitios y carreteras | `SITIOS`, `CRUCES` y `CARRETERAS` en `src/nucleo/mundo.ts`. El relieve, los árboles, los postes y los carteles salen solos |
| Cómo se conduce y lo que agarra cada suelo | `src/nucleo/fisica.ts` y `suelo` en `mundo.ts` |
| Cuánto aguanta cada piso de cajas | `AGUANTE` en `src/nucleo/carga.ts` |
| Emisoras y dónde se oye la 103,7 | `src/nucleo/radio.ts` |
| Lo que pasa de noche | `DESDE` en `src/nucleo/sucesos.ts` (cuándo) y `ocurre` en `src/main.ts` (qué se ve) |
| Pruebas contrarreloj y medallas | `src/nucleo/crono.ts` |
| Cualquier texto de la historia | `src/nucleo/textos.ts` |
| Niebla, faros, tramado y escarcha | `src/vista/sombreador.ts` |
| Edificios, furgoneta y cajas | `src/vista/modelos.ts`; los cuartos, `interiores.ts` |

## Cómo está hecho

- Se juega siempre en horizontal. `encaja()`, en `src/main.ts`, da la medida: si el móvil está de pie y no gira, tumba la página; en un ordenador, la encaja en una ventana apaisada. `abre(pantalla, ancho)` reparte: la escena a la izquierda y el papel a la derecha, o la escena entera con los mandos encima.
- `src/nucleo/` no sabe nada de pantallas: paso fijo de 1/120 s y azar con semilla. Con lo mismo sale siempre lo mismo.
- `src/vista/` dibuja con three.js y un solo material, a unos 330 puntos de lado corto. Ni modelos ni sonidos vienen de archivos: se hacen por código.
- La partida entera es un objeto que se guarda como texto. No hace falta base de datos. Si cambia su forma, sube `v` y convierte la anterior en `lee`.
- Medallas y finales se guardan aparte de la partida, para que empezar de cero no los borre.
