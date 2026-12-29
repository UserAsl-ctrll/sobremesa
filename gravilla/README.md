# Gravilla

Carreras de coches pequeños en circuitos de tierra, vistas desde arriba y a píxeles. Es una sola página que la app abre desde `assets/gravilla/index.html`. No usa internet ni archivos de imagen o sonido: todo se pinta y suena por código.

```sh
npm install
npm run dev        # http://localhost:5175, se rehace al guardar. Flechas o WASD, espacio para derrapar y Mayús para el nitro
npm run build      # la página que lleva la app: hay que ejecutarlo antes de compilarla
npm test           # circuitos, carreras enteras, una temporada y lo que se guarda
npm run pantalla   # todas las pantallas a cinco tamaños y los mandos con dos dedos. FOTOS=carpeta guarda las fotos
npm run nivel -- 6 0   # cuánto gana quien juega: seis carreras de cada, solo la primera copa (0 a 3)
npm run medir      # tiempo y derrape de un buen piloto en cada circuito, para poner las medallas
```

## Dónde se cambia cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Circuitos, coches, precios, piezas, rivales y sus frases, sorpresas, copas y premios | `src/nucleo/datos.ts`: son listas. Añadir uno es añadir una línea, y después `npm test` y `npm run nivel` |
| Cómo corre, derrapa y choca un coche, y cómo piensan los rivales | `src/nucleo/carrera.ts` |
| Ancho de la pista, distancia de la valla y trazada | `src/nucleo/pista.ts` |
| Medallas, dinero, carreras locas, dificultad que se ajusta y rencores | `src/nucleo/progreso.ts` |
| Cómo es cada coche, árbol o valla | `src/vista/cosas.ts`: se montan con cubos y `cubos.ts` los gira |
| Colores y textura del suelo | `src/vista/suelo.ts` |
| Cámara, polvo, noche y lluvia | `src/vista/escena.ts` |
| Motor, golpes y música | `src/sonido.ts` |
| Menús, mandos y textos | `src/main.ts` y `src/estilo.css` |

## Cómo está hecho

- `src/nucleo/` no sabe nada de pantallas: paso fijo de 1/60 s y azar con semilla. Con lo mismo sale siempre lo mismo. Avisa de lo que pasa con `sucesos`, y el dibujo y el sonido los leen.
- Se dibuja en un lienzo de dos dimensiones, a 236 píxeles de alto. El suelo se pinta una vez al entrar en el circuito y se parte en baldosas, donde las ruedas dejan marca.
- El volante lleva una ayuda que se apaga en la pausa. Sin tocar nada se llega a la meta, pero no se gana.
- La partida es un objeto que se guarda como texto. Si cambia su forma, sube `v` y convierte la anterior en `abre`.
