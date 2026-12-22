# Sobremesa

Tres juegos de mesa en una app Flutter para Android e iOS. Sin cuentas, sin anuncios y sin conexión.

![Pantallas](docs/pantallas.png)

| Juego | En una frase | Jugadores |
|---|---|---|
| **Picante** | Sirve cartas boca abajo y di que llevan el plato pedido. A quien pillen mintiendo, se come un picante | 2 a 5, personas (pasándose el móvil) o la app |
| **Eres lo que comiste** | Ajedrez en solitario: la pieza que comes decide cómo te mueves dos bocados después | 1, 40 niveles |
| **La última croqueta** | Coloca a cuatro sospechosos y la croqueta en el plano con pistas de dominó. Quien comparta sala, se la comió | 1, 40 casos |

## Dónde se cambia cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Reglas de un juego | `lib/*_reglas.dart` (Dart puro, sin pantallas) |
| La pantalla de un juego | `lib/picante.dart`, `lib/bocado.dart`, `lib/croqueta.dart` |
| Colores, letras y piezas comunes | `lib/diseno.dart` |
| Carácter de los rivales | `caracteres` en `lib/picante_reglas.dart`, y después `herramientas/equilibrio.dart` |
| Niveles | `herramientas/generar.dart` → `assets/niveles.json` |

Para añadir un cuarto juego: sus reglas, su pantalla y un tablero más en `Portada`.

## Comprobar

```sh
flutter test                                              # reglas y partidas enteras en 4 tamaños de pantalla
dart run herramientas/generar.dart > assets/niveles.json  # niveles nuevos (borra los anteriores)
python3 herramientas/verifica.py                          # cada nivel tiene una sola solución
dart run herramientas/equilibrio.dart                     # rivales equilibrados
```

Dibujos propios. Letras Figtree y Bagel Fat One, con licencia OFL (`assets/fuentes/`).
