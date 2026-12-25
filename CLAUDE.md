# Reglas de Sobremesa

## Cada juego es único y va por separado

- Cada juego tiene su propio mundo: estilo visual, colores, letra, sonidos, interfaz, reglas y tono. Ninguno se parece a otro a propósito.
- El estilo de un juego no se lleva a los demás. Las imágenes de referencia valen solo para el juego del que se está hablando.
- Un encargo cambia un solo juego. Los demás no se tocan, salvo petición expresa. Si no queda claro de cuál se habla, es el último en el que se ha trabajado.
- No se propone unificar juegos ni extender a otro el rediseño, los personajes o las mecánicas de uno.
- En el código, cada juego vive en sus archivos (`dique*`, `polvora*`, `poquer*`…) y no usa nada de otro juego. Solo se comparte lo que no se ve como estilo: guardar, sonar, conectar y navegar (`memoria`, `sonido`, `red`, `main`). La portada es una rueda neutra: cada juego pone en ella su escena, su letra y su color.
- Un juego nuevo empieza de cero en su aspecto, con archivos propios.

## Distancias, tamaños y claridad

- Letra de 13 puntos o más y todo lo que se toca, de 44 × 44 o más. En un móvil de 320 de ancho, 11 y 36.
- Una pantalla, una decisión: un botón principal y el resto, más discreto. Lo que no hace falta de entrada va plegado o en otra pantalla.
- Ningún mensaje tapa el tablero, la mesa ni a la gente.
- Toda pantalla nueva entra en `test/recorrido_test.dart`, que comprueba las medidas en tres tamaños.
