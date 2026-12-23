# Sobremesa

Cinco juegos de mesa en una app Flutter para Android e iOS. Sin cuentas, sin anuncios y sin conexión.
La ficha para las tiendas está en [docs/descripcion.md](docs/descripcion.md).

![Pantallas](docs/pantallas.png)

| Juego | En una frase | Jugadores |
|---|---|---|
| **Pólvora** | Ajedrez a tiros en píxeles. Comer es disparar, cada pieza tiene nombre y un poder, pasan trenes y los cartuchos se subastan | 2 en el mismo móvil o 1 contra la app, a duelo; o un asalto de nueve tableros con jefes |
| **Un plato de más** | Una casa, seis cenas y seis asesinatos encadenados. Registra, coloca a cada persona y descubre qué dabas por hecho | 1, 6 casos con historia y 40 sueltos |
| **Picante** | Sirve cartas boca abajo y di que llevan el plato pedido. A quien pillen mintiendo, se come un picante | Mano a mano contra la app o contra otra persona en el mismo móvil, o mesa de hasta 5 |
| **El último en entrar** | Ordena quién llegó. Todos dicen la verdad menos quien entró en último lugar | 1, 20 casos |
| **Eres lo que comiste** | Eres un peón con hambre y el rey blanco ha desaparecido. Lo que comes decide cómo te mueves y quién te confunde con los suyos | 1, 24 mesas con historia y 40 sueltas |

## Dónde se cambia cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Reglas de un juego | `lib/*_reglas.dart` (Dart puro, sin pantallas) |
| La pantalla de un juego | `lib/polvora.dart`, `lib/picante.dart`, `lib/ultimo.dart`, `lib/menu.dart`, `lib/plato.dart`. Niveles sueltos: `lib/bocado.dart`, `lib/croqueta.dart` |
| Colores, letras y piezas comunes | `lib/diseno.dart` |
| Cartuchos, poderes, retos, jefes, tableros y precios de Pólvora | `lib/polvora_reglas.dart`, y después `dart run herramientas/polvora.dart asalto` (o `cartas`, `piezas`, `duelo`) para medir el equilibrio |
| Lecciones de la escuela de tiro | `_lecciones` en `lib/polvora.dart` |
| Figuras e iconos de Pólvora | `lib/polvora_sprites.dart`: cada letra es un píxel |
| Tiros, explosiones, lugares y frases de Pólvora | `lib/polvora_escena.dart`. Sonidos y música: `herramientas/sonidos_polvora.py` |
| Reglas o baraja de Picante | Después, volver a entrenar la IA: `herramientas/entrena.dart` → `assets/picante_ia.json` |
| Carácter de los rivales | `caracteres` en `lib/picante_reglas.dart`, y después `herramientas/equilibrio.dart` |
| Historia de Eres lo que comiste | `assets/menu.json` (textos, a mano) |
| Tableros de Eres lo que comiste | `pedidos` en `herramientas/mesas.dart` → `assets/mesas.json` |
| Niveles sueltos de ajedrez y croqueta | `herramientas/generar.dart` → `assets/niveles.json` |
| Casos y confesiones de El último en entrar | `assets/ultimo.json` (casos nuevos con `herramientas/casos.dart`, textos a mano) |
| Historia, pistas y giros de Un plato de más | `assets/plato.json`, y después `python3 herramientas/verifica.py` |
| Retratos y muebles | `herramientas/retratos.py` → `assets/svg/` |

Para añadir un sexto juego: sus reglas, su pantalla y un tablero más en `Portada`.

### Escribir un caso de Un plato de más

Cada caso es un bloque de `assets/plato.json`. Las casillas son «fila columna», de `00` a `55`. Cada pista lleva su texto y su dato (`p`):
`en`, `junto`, `misma`, `distinta`, `oeste`, `norte`, `vacia`, `cuantos` o `solo`. Los giros son cuatro: `miente`, `misma`, `hueco` y `victima`.
`verifica.py` avisa si el caso tiene más de una solución, si se resuelve sin el giro o si lo arregla otro giro.

## Comprobar

```sh
flutter test                                              # reglas y partidas enteras en 4 tamaños de pantalla
dart run herramientas/generar.dart > assets/niveles.json  # niveles nuevos (borra los anteriores)
dart run herramientas/mesas.dart                          # tableros nuevos de Eres lo que comiste (unos 8 minutos)
python3 herramientas/verifica.py                          # comprueba los niveles con reglas escritas aparte
dart run herramientas/polvora.dart cartas                  # cuánto ayuda cada cartucho de Pólvora
dart run herramientas/equilibrio.dart                     # rivales equilibrados y sin trucos fáciles para ganarles
```

Dibujos propios. Letras Figtree, Bagel Fat One, Jersey 15 y MaquinaCoja (Courier Prime modificada), con licencia OFL (`assets/fuentes/`).
