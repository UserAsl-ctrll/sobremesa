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
# Un plato de más: sin el giro no hay solución; con él, una. Y ningún otro giro del mismo tipo lo arregla.
J = json.load(open("assets/plato.json")); H = J["casa"]
sala = lambda x: H[x[0]][x[1]] if H[x[0]][x[1]] != "#" else x
P = lambda s: (int(s[0]), int(s[1]))
def cierto(p,a,O):
    t=p[0];v=[a.get(q,None) if isinstance(q,str) else q for q in p[1:]]
    j=lambda x,o:abs(x[0]-O[o][0])+abs(x[1]-O[o][1])==1
    if t=='en':return sala(v[0])==p[2]
    if t=='noen':return sala(v[0])!=p[2]
    if t=='junto':return j(v[0],p[2])
    if t=='nojunto':return not j(v[0],p[2])
    if t=='misma':return sala(v[0])==sala(v[1])
    if t=='distinta':return sala(v[0])!=sala(v[1])
    if t=='oeste':return v[0][1]<v[1][1]
    if t=='norte':return v[0][0]<v[1][0]
    if t=='vacia':return all(sala(x)!=p[1] for x in a.values())
    if t=='cuantos':return len({x for x in a.values() if sala(x)==p[1]})==p[2]
    if t=='solo':return len({x for x in a.values() if sala(x)==sala(v[0])})==1
    raise Exception(t)
def resuelve(c,ps,huecos=(),misma=None,cuerpo=None,tope=5):
    O={o['que']:P(o['en']) for o in c['cosas']};B=set(O.values())
    g=c['gente']+[c['victima']];cu=cuerpo or c['victima']
    ren=lambda q:(misma[0] if misma and q==misma[1] else q)
    ps=[[p[0]]+[ren(cu if q=='cuerpo' else q) if isinstance(q,str) else q for q in p[1:]] for p in ps if p]
    g=[q for q in g if not misma or q!=misma[1]]
    C=[(r,k) for r in range(6) for k in range(6) if (r,k) not in B and (H[r][k]!='#' or (r,k) in huecos)]
    D={}
    for q in g:
        D[q]=[x for x in C if all(cierto(p,{q:x},O) for p in ps if (p[0] in('en','noen','junto','nojunto') and p[1]==q)) and not any(p[0]=='vacia' and sala(x)==p[1] for p in ps)]
    g.sort(key=lambda q:len(D[q]));S=[]
    def rec(i,a):
        if len(S)>=tope:return
        if i==len(g):
            if all(cierto(p,a,O) for p in ps):S.append(dict(a))
            return
        for x in D[g[i]]:
            if any(x[0]==y[0] or x[1]==y[1] for y in a.values()):continue
            a[g[i]]=x
            if all(cierto(p,a,O) for p in ps if p[0] in('oeste','norte','misma','distinta') and p[1] in a and p[2] in a):rec(i+1,a)
            del a[g[i]]
    rec(0,{});return S
for c in J["casos"]:
    junta = lambda L: [p for o in L for p in o["p"]]
    E, D = junta(c["cosas"]), [d for d in c["dichos"]]
    kw, antes, otros = {}, len(resuelve(c, E + junta(D))), []
    g, parejas = c["gente"] + [c["victima"]], list(it.combinations(c["gente"] + [c["victima"]], 2))
    if c["giros"]:
        k = c["giros"][0]
        muros, juntas, muertos = [x for x in ((1, 2), (2, 4), (4, 2)) if resuelve(c, E + junta(D), [x])], [set(x) for x in parejas if resuelve(c, E + junta(D), misma=x)], [q for q in g if resuelve(c, E + junta(D), cuerpo=q)]
        otros = [muros, juntas, muertos] == [[P(k["en"])] if k["tipo"] == "hueco" else [], [{k["a"], k["b"]}] if k["tipo"] == "misma" else [], [k["es"]] if k["tipo"] == "victima" else []]
        if k["tipo"] == "miente": D[k["dicho"]] = k["luego"]
        if k["tipo"] == "misma": kw["misma"] = (k["a"], k["b"])
        if k["tipo"] == "victima": kw["cuerpo"] = k["es"]
        if k["tipo"] == "hueco": kw["huecos"] = [P(k["en"])]
    s = resuelve(c, E + junta(D), **kw)
    if s != [{q: P(x) for q, x in c["sitios"].items()}] or antes != (0 if c["giros"] else 1) or otros is False: mal += 1; print("MAL plato", c["ano"], antes, s, otros)

# Eres lo que comiste, la historia. Reglas escritas otra vez desde cero: casillas (fila, columna) en una mesa de 8 × 7.
from collections import deque
K = [(1,2),(2,1),(-1,2),(-2,1),(1,-2),(2,-1),(-1,-2),(-2,-1)]; Q = [(0,1),(0,-1),(1,0),(-1,0)]; X = [(1,1),(1,-1),(-1,1),(-1,-1)]
ANDA = [(Q,1),(K,1),(X,9),(Q,9),(Q+X,9),(Q+X,1)]; COME = [(X,1)] + ANDA[1:]
def camino(m, mantel=None, disfraz=True, rey=False, quietas=False, cree=False):
    mantel = m["m"] if mantel is None else mantel; C = {divmod(x, 7) for x in m["c"]}
    G = [(g[1] if cree else g[0], [divmod(x, 7) for x in g[2]]) for g in m["g"]]
    def llega(de, como, ocup):
        for d in como[0]:
            x = de
            for _ in range(como[1]):
                x = (x[0]+d[0], x[1]+d[1])
                if not (0 <= x[0] < 8 and 0 <= x[1] < 7) or x in C or not mantel and (x[0] in (0,7) or x[1] in (0,6)): break
                yield x
                if x in ocup: break
    ini = (divmod(m["i"], 7), *m["s"], (0,)*len(G)); antes = {ini: None}; cola = deque([ini])
    while cola:
        e = cola.popleft(); yo, a, l, f = e; en = {G[i][1][k]: i for i, k in enumerate(f) if k is not None}
        for x in [x for x in llega(yo, ANDA[a], en) if x not in en] + [x for x in llega(yo, COME[a], en) if x in en]:
            na, nl, nf = a, l, list(f)
            if x in en: na, nl, nf[en[x]] = l, G[en[x]][0], None
            if nf[0] is None:
                r = [x]
                while antes[e]: r.append(antes[e][1]); e = antes[e][0]
                return [p*7+q for p, q in r[::-1]]
            sit = {G[i][1][k] for i, k in enumerate(nf) if k is not None} | {x}
            if any(k is not None and not (disfraz and G[i][0] == na) and (rey or G[i][0] != 5) and x in llega(G[i][1][k], COME[G[i][0]], sit) for i, k in enumerate(nf)): continue
            for i, k in enumerate(nf):
                if k is None or len(G[i][1]) == 1 or quietas: continue
                s = {G[j][1][h] for j, h in enumerate(nf) if h is not None} | {x}; n = (k+1) % len(G[i][1]); d = G[i][1][n]
                if d not in s and d in llega(G[i][1][k], ANDA[G[i][0]], s): nf[i] = n
            e2 = (x, na, nl, tuple(nf))
            if e2 not in antes: antes[e2] = (e, x); cola.append(e2)
def gana(m, r):
    """¿Funciona este camino en la mesa de verdad? Se mira dejando solo esas jugadas."""
    G = [(g[0], [divmod(x, 7) for x in g[2]]) for g in m["g"]]; C = {divmod(x, 7) for x in m["c"]}
    yo, (a, l), f = divmod(m["i"], 7), m["s"], [0]*len(G)
    def llega(de, como, ocup):
        for d in como[0]:
            x = de
            for _ in range(como[1]):
                x = (x[0]+d[0], x[1]+d[1])
                if not (0 <= x[0] < 8 and 0 <= x[1] < 7) or x in C or not m["m"] and (x[0] in (0,7) or x[1] in (0,6)): break
                yield x
                if x in ocup: break
    for x in (divmod(x, 7) for x in r):
        en = {G[i][1][k]: i for i, k in enumerate(f) if k is not None}
        if x not in llega(yo, (COME if x in en else ANDA)[a], en): return False
        if x in en: a, l, f[en[x]] = l, G[en[x]][0], None
        if f[0] is None: return True
        yo = x; sit = {G[i][1][k] for i, k in enumerate(f) if k is not None} | {x}
        if any(k is not None and G[i][0] not in (a, 5) and x in llega(G[i][1][k], COME[G[i][0]], sit) for i, k in enumerate(f)): return False
        for i, k in enumerate(f):
            if k is None or len(G[i][1]) == 1: continue
            s = {G[j][1][h] for j, h in enumerate(f) if h is not None} | {x}; n = (k+1) % len(G[i][1])
            if G[i][1][n] not in s and G[i][1][n] in llega(G[i][1][k], ANDA[G[i][0]], s): f[i] = n
    return False
B = json.load(open("assets/mesas.json"))
falla = lambda m, **k: not (r := camino(m, **k)) or not gana(m, r)
for i, m in enumerate(B):
    r = camino(m); ok = bool(r) and len(r) == m["par"] and gana(m, r)
    if 4 <= i < 8: ok &= not camino(m, disfraz=False)          # sin disfraz no se puede
    if 8 <= i < 12: ok &= falla(m, quietas=True)                # hay que contar con la ronda
    if 12 <= i < 16 or i in (21, 22): ok &= falla(m, cree=True) # fiarse de las caras no funciona
    if i in (16, 17, 18, 20, 21, 22): ok &= not camino(m, mantel=False)  # hay que salir del tablero
    if i == 19: ok &= not camino(m, rey=True)                   # el punto rojo del rey es mentira
    if i % 4 == 0 and i < 23: ok &= m["s"] == [0, 0]            # cada noche, dos peones dentro
    if i == 23: ok &= m["s"] == [5, 5]
    if not ok: mal += 1; print("MAL mesa", i, m["par"], r)
total = len(B) + len(N["bocado"]) + len(N["croqueta"]) + len(C) + len(J['casos'])
print(f"{total - mal}/{total} niveles correctos"); raise SystemExit(mal > 0)
