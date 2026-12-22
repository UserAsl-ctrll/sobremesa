"""Verificador independiente: no usa el código del juego. Comprueba que cada nivel tiene una única solución."""
import json, itertools as it
N = json.load(open("assets/niveles.json")); mal = 0
R = [(0, 1), (0, -1), (1, 0), (-1, 0)]; D = [(a, b) for a in (1, -1) for b in (1, -1)]
L = [(a * x, b * y) for a in (1, -1) for b in (1, -1) for x, y in ((1, 2), (2, 1))]
M = {0: ([(-1, 1), (-1, -1)], 1), 1: (L, 1), 2: (D, 9), 3: (R, 9), 4: (R + D, 9), 5: (R + D, 1)}
def caminos(yo, a, l, piezas, h):
    if not piezas: return [[]]
    r = []
    for dx, dy in M[a][0]:
        x, y = yo % 5, yo // 5
        for _ in range(M[a][1]):
            y += dx; x += dy; i = y * 5 + x
            if not (0 <= x < 5 and 0 <= y < 5) or i in h: break
            if i in piezas:
                if piezas[i] != 5 or len(piezas) == 1:
                    r += [[i] + c for c in caminos(i, l, piezas[i], {k: v for k, v in piezas.items() if k != i}, h)]
                break
    return r
for i, n in enumerate(N["bocado"], 1):
    if caminos(n["i"], *n["s"], {k: v for k, v in n["p"]}, n["h"]) != [n["r"]]: mal += 1; print("MAL bocado", i)
def vec(c): return [k for k in range(25) if abs(k % 5 - c % 5) + abs(k // 5 - c // 5) == 1]
for i, n in enumerate(N["croqueta"], 1):
    s, o, sol = n["s"], dict(map(tuple, n["o"])), []
    def ok(f, p):
        t, a, b = f; x = p[a]
        if t < 2: return (s[x] == b) == (t == 0)
        if t < 4: return any(o.get(v) == b for v in vec(x)) == (t == 2)
        y = p[b]; return [s[x] == s[y], x % 5 < y % 5, x // 5 < y // 5][t - 4]
    for f in it.permutations(range(5)):
        for c in it.permutations(range(5)):
            p = [f[k] * 5 + c[k] for k in range(5)]
            if not any(x in o for x in p) and all(ok(q, p) for q in n["f"]): sol.append(p)
    if sol != [n["r"]] or sum(s[x] == s[sol[0][4]] for x in sol[0][:4]) != 1: mal += 1; print("MAL croqueta", i, sol)
F = {"antes": lambda o, q, a, b: o[q] < o[a], "despues": lambda o, q, a, b: o[q] > o[a], "justo": lambda o, q, a, b: o[q] - o[a] == 1,
     "puesto": lambda o, q, a, b: o[q] == a, "primero": lambda o, q, a, b: o[a] == 0, "tarde": lambda o, q, a, b: o[a] >= 2,
     "par": lambda o, q, a, b: o[a] < o[b], "seguidos": lambda o, q, a, b: abs(o[a] - o[b]) == 1, "miente": lambda o, q, a, b: o[a] == len(o) - 1}
C = json.load(open("assets/ultimo.json"))
for i, c in enumerate(C, 1):
    n = len(c["orden"])
    s = [list(o) for o in it.permutations(range(n)) if all(F[t](o, q, a, b) != (o[q] == n - 1) for q, (t, a, b) in enumerate(c["frases"]))]
    if s != [c["orden"]] or not c["pregunta"] or not c["confesion"]: mal += 1; print("MAL último", i, s)
total = len(N["bocado"]) + len(N["croqueta"]) + len(C)
print(f"{total - mal}/{total} niveles con una sola solución"); raise SystemExit(mal > 0)
