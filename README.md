# Sobremesa

Cinco juegos de mesa en una app Flutter para Android e iOS. Sin cuentas, sin anuncios y sin conexión.

![Pantallas](docs/pantallas.png)

| Juego | En una frase | Jugadores |
|---|---|---|
| **Picante** | Sirve cartas boca abajo y di que llevan el plato pedido. A quien pillen mintiendo, se come un picante | Mano a mano contra la app o contra otra persona en el mismo móvil, o mesa de hasta 5 |
| **Guerra de migas** | Defiende la merienda en un mapa de caminos. Los dados son la fuerza y las fichas de dominó, las órdenes | 1, 15 batallas que cambian en cada intento |
| **El último en entrar** | Ordena quién llegó. Todos dicen la verdad menos quien entró en último lugar | 1, 20 casos |
| **Eres lo que comiste** | Ajedrez en solitario: la pieza que comes decide cómo te mueves dos bocados después | 1, 40 niveles |
| **La última croqueta** | Coloca a cuatro sospechosos y la croqueta en el plano con pistas de dominó. Quien comparta sala, se la comió | 1, 40 casos |

## Dónde se cambia cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Reglas de un juego | `lib/*_reglas.dart` (Dart puro, sin pantallas) |
| La pantalla de un juego | `lib/picante.dart`, `lib/migas.dart`, `lib/ultimo.dart`, `lib/bocado.dart`, `lib/croqueta.dart` |
| Colores, letras y piezas comunes | `lib/diseno.dart` |
| Reglas o baraja de Picante | Después, volver a entrenar la IA: `herramientas/entrena.dart` → `assets/picante_ia.json` |
| Carácter de los rivales | `caracteres` en `lib/picante_reglas.dart`, y después `herramientas/equilibrio.dart` |
| Niveles de ajedrez y croqueta | `herramientas/generar.dart` → `assets/niveles.json` |
| Casos y confesiones de El último en entrar | `assets/ultimo.json` (casos nuevos con `herramientas/casos.dart`, textos a mano) |
| Mapas y dificultad de las batallas | `herramientas/batallas.dart` → `assets/batallas.json` |

Para añadir un sexto juego: sus reglas, su pantalla y un tablero más en `Portada`.

## Comprobar

```sh
flutter test                                              # reglas y partidas enteras en 4 tamaños de pantalla
dart run herramientas/generar.dart > assets/niveles.json  # niveles nuevos (borra los anteriores)
dart run herramientas/batallas.dart > assets/batallas.json # mapas nuevos, medidos con miles de batallas simuladas
python3 herramientas/verifica.py                          # cada nivel tiene una sola solución
dart run herramientas/equilibrio.dart                     # rivales equilibrados y sin trucos fáciles para ganarles
```

Dibujos propios. Letras Figtree y Bagel Fat One, con licencia OFL (`assets/fuentes/`).
