"""Dibuja los retratos y los muebles de «Un plato de más». La maceta (c_planta.svg) es una copia de planta.svg.
Uso: python3 herramientas/retratos.py   (escribe en assets/svg/)"""
import re

N = "#211F20"
P = lambda d, f, x="": f'<path d="{d}" fill="{f}" {x}/>'
L = lambda d, c=N, w=2.4: f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
O = lambda x, y, r, f, ry=None: f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{ry or r}" fill="{f}"/>'
R = lambda x, y, w, h, f, r=0: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}"/>'

def cara(piel, sombra, ropa, detras="", pelo="", encima="", ojos="normal", boca="recta", cejas=N, cuello=""):
    """Busto: pelo de detrás, hombros, cabeza con media cara en sombra, pelo de delante y complementos."""
    s = detras + P("M6 64C6 50 18 46 32 46s26 4 26 18Z", ropa) + P("M25 38h14v10c0 5-14 5-14 0Z", sombra) + cuello
    s += P("M18 24c0-11 6-16 14-16s14 5 14 16c0 12-6 20-14 20S18 36 18 24Z", piel) + P("M32 8c8 0 14 5 14 16 0 12-6 20-14 20 3-8 4-14 1-20s-2-10-1-16Z", sombra)
    e = {"normal": O(26, 26, 2, N) + O(38, 26, 2, N), "cansado": O(26, 27, 2, N) + O(38, 27, 2, N) + L("M22.500 25h7M34.500 25h7", N, 2),
         "cerrado": L("M23 27c2 2 4 2 6 0M35 27c2 2 4 2 6 0", N, 2), "abierto": O(26, 26, 3.6, "#fff") + O(38, 26, 3.6, "#fff") + O(26.5, 26, 1.8, N) + O(37.5, 26, 1.8, N),
         "lado": O(26, 26, 3.4, "#fff") + O(38, 26, 3.4, "#fff") + O(27.6, 26, 1.8, N) + O(39.6, 26, 1.8, N)}[ojos]
    b = {"recta": L("M28 37h8", N, 2.2), "sonrie": L("M26 36c3 3.500 9 3.500 12 0", N, 2.2), "triste": L("M28 38c2-2 6-2 8 0", N, 2.2), "torcida": L("M28 37c3 0 6 0 9-2", N, 2.2), "roja": P("M27 36c2-1.500 3.500-1.500 5-.5 1.500-1 3-1 5 .5-2 3.500-8 3.500-10 0Z", "#C92A25")}[boca]
    return s + e + L("M22 21.500l7-1M35 20.500l7 1", cejas, 2.2) + L("M32 27l-1.500 4.500h2.500", "#00000055", 1.8) + b + pelo + encima

PIEL, SP = "#F4C9A0", "#DDA675"
CLARA, SC = "#F9DEC6", "#E3B896"
MORENA, SM = "#C98A5B", "#A66A3E"
GENTE = {
 # Traje, bigote blanco y monóculo
 "aurelio": cara(CLARA, SC, "#4A3F5C", pelo=P("M17 22c-2-12 6-17 15-17s17 5 15 17c-2-5-4-8-8-9-6 1-12 1-16 0-3 2-5 5-6 9Z", "#E9E4DA"), encima=P("M22 34c3-3 7-3 10-1 3-2 7-2 10 1-3 2-7 3-10 1-3 2-7 1-10-1Z", "#E9E4DA") + f'<circle cx="38" cy="26" r="5" fill="#fff4" stroke="#FFC93C" stroke-width="2"/>' + L("M43 28c1 8 0 14-3 20", "#FFC93C", 1.4), cuello=P("M26 47l6 6 6-6 2 6-8 11-8-11Z", "#F3EEE2") + P("M32 52l3 4-3 8-3-8Z", "#C92A25"), cejas="#CFC8BB"),
 # Moño y perlas
 "elvira": cara(CLARA, SC, "#1F6B52", detras=O(32, 7, 8, "#5A2E1C"), pelo=P("M16 27C13 11 22 6 32 6s19 5 16 21c-2-7-6-11-12-13-7 5-15 5-20 13Z", "#5A2E1C"), boca="roja", ojos="cansado", cuello="".join(O(24 + i * 2.7, 47 + 3 * (1 - ((i - 3) / 3) ** 2), 1.8, "#fff") for i in range(7))),
 # Puro y pelo engominado
 "bruno": cara(PIEL, SP, "#8C3B2E", pelo=P("M17 23C15 9 24 5 34 6c9 1 14 6 13 17-3-6-7-8-14-9-6 0-12 2-16 9Z", "#2C2422") + L("M22 12c6-3 13-3 19 1", "#574742", 1.6), boca="torcida", encima=R(36, 34, 14, 4, "#7A4A2B", 2) + R(47, 34, 4, 4, "#FF7A3D", 2) + L("M52 30c3-4-2-6 1-10", "#B8B2AC", 2), cuello=P("M26 47l6 5 6-5v5l-6-1-6 1Z", "#F3EEE2") + P("M25 49l7 3-7 4ZM39 49l-7 3 7 4Z", N)),
 # Cofia
 "reme": cara(PIEL, SP, "#2E5A8C", pelo=P("M17 25c-1-7 2-12 6-14h18c4 2 7 7 6 14-3-4-5-7-7-8H24c-2 1-4 4-7 8Z", "#8B8791"), encima=P("M16 14C14 5 22 2 32 2s18 3 16 12c-10-4-22-4-32 0Z", "#fff") + P("M16 14c10-4 22-4 32 0v3c-10-4-22-4-32 0Z", "#D9D2C5"), ojos="normal", boca="sonrie", cuello=P("M22 48h20l4 16H18Z", "#F3EEE2")),
 # Calvo, gafas redondas
 "salcedo": cara(CLARA, SC, "#E8E2D6", pelo=P("M17 28c-3-6-1-11 2-13 0 5 0 8-2 13ZM47 28c3-6 1-11-2-13 0 5 0 8 2 13Z", "#9A8F86"), encima=f'<g fill="#ffffff66" stroke="{N}" stroke-width="1.800"><circle cx="26" cy="26" r="5"/><circle cx="38" cy="26" r="5"/><path d="M31 26h2" /></g>', boca="triste", cuello=P("M26 47l6 7 6-7 2 17H24Z", "#5C8AA6") + L("M20 50c0 8 3 10 6 10M44 50v7", "#4A4A50", 2), cejas="#9A8F86"),
 # Gorra de chófer
 "tomas": cara(PIEL, SP, "#3A4A5E", pelo=P("M18 22c0-4 2-7 4-8h20c2 1 4 4 4 8-4-3-24-3-28 0Z", "#C46A2C"), encima=P("M14 13C16 3 24 2 32 2s16 1 18 11c-10-3-26-3-36 0Z", "#26303E") + P("M17 13c10-3 20-3 30 0l3 6c-12-4-24-4-36 0Z", N) + O(32, 9, 3, "#FFC93C"), boca="sonrie", cejas="#A3521E", cuello=O(32, 54, 1.6, "#FFC93C") + O(32, 60, 1.6, "#FFC93C")),
 # Melena corta, mirada seria
 "ines": cara(CLARA, SC, "#B2323A", detras=P("M13 38C10 14 18 4 32 4s22 10 19 34c-4 4-9 4-12 2H25c-3 2-8 2-12-2Z", "#5A2E1C"), pelo=P("M17 24C17 10 24 6 33 6c9 0 14 6 14 18-3-5-6-8-9-9-8 3-15 3-21 9Z", "#6E3A24"), boca="recta", cuello=P("M24 47l8 9 8-9 3 2-11 15-11-15Z", "#F3EEE2")),
 # Raya al medio, bigotillo, pajarita
 "ibarra": cara(CLARA, SC, "#2B2B33", pelo=P("M17 24C15 10 23 5 32 6c9-1 17 4 15 18-1-6-5-10-15-12-10 2-14 6-15 12Z", N), encima=L("M27 34c2-1.500 4-1.500 5 0 1-1.500 3-1.500 5 0", N, 2), boca="sonrie", ojos="lado", cuello=P("M25 47l7 5 7-5v17H25Z", "#F3EEE2") + P("M24 48l8 4-8 5ZM40 48l-8 4 8 5Z", "#B2323A")),
 # Velo negro
 "roldan": cara(CLARA, SC, "#1A181A", detras=P("M10 60C6 24 14 3 32 3s26 21 22 57Z", "#2D292C"), pelo=P("M15 24C15 9 23 5 32 5s17 4 17 19c-6-7-11-9-17-9s-11 2-17 9Z", "#1A181A"), boca="roja", ojos="cansado", encima=f'<path d="M16 20c8-5 24-5 32 0v14c-8 5-24 5-32 0Z" fill="#1A181A66"/>' + L("M18 22l10 13M26 19l12 16M35 18l11 14M46 21 36 35M38 18 26 35M29 18 18 31", "#1A181A77", 1)),
 # Turbante con joya
 "zora": cara(CLARA, SC, "#6A3FA0", detras=P("M15 40C13 22 16 14 32 14s19 8 17 26c-3 2-5 2-6 0V22H21v18c-1 2-3 2-6 0Z", "#D9542B"), encima=P("M14 18C12 5 22 1 32 1s20 4 18 17C44 12 38 11 32 11s-12 1-18 7Z", "#FFC93C") + L("M18 12c8-6 18-8 28-7M16 16c8-8 22-10 32-6", "#D99A16", 2) + O(32, 10, 3.4, "#23B685"), boca="roja", ojos="abierto", cuello=L("M20 50c6 6 18 6 24 0", "#FFC93C", 2.4) + O(32, 56, 3, "#23B685")),
 # Gorra de capitán y barba
 "ferrer": cara(PIEL, SP, "#1F3A5F", pelo=P("M17 26c0 14 6 21 15 21s15-7 15-21c-2 5-4 6-7 6-4-2-12-2-16 0-3 0-5-1-7-6Z", "#4A2F20"), encima=P("M13 14C14 4 22 2 32 2s18 2 19 12c-10-4-28-4-38 0Z", "#fff") + P("M16 14c10-3 22-3 32 0v4c-10-3-22-3-32 0Z", N) + O(32, 9, 2.8, "#FFC93C") + L("M28 38h8", "#F4C9A0", 2), boca="recta", cejas="#4A2F20", cuello=P("M10 53l10-5 2 5-11 5ZM54 53l-10-5-2 5 11 5Z", "#FFC93C")),
 # Gorra de obra y pañuelo
 "quim": cara(MORENA, SM, "#6B7A3A", pelo=P("M18 25c0-4 1-8 3-10h22c2 2 3 6 3 10-3-3-4-5-5-6H23c-1 1-2 3-5 6Z", "#33261E"), encima=P("M15 16C16 6 23 3 33 3s16 4 16 11c4 1 7 2 8 4-14-2-28-4-42-2Z", "#A08356") + L("M20 12c8-4 18-4 26 0", "#7E6540", 1.6) + O(23, 34, 1, "#fff8") + O(41, 31, 1, "#fff8"), boca="torcida", cuello=P("M22 46c6 5 14 5 20 0l-3 8-7 5-7-5Z", "#F2504B")),
 # Gafas gruesas y flequillo
 "leo": cara(CLARA, SC, "#3F8FA8", pelo=P("M16 25C12 8 24 3 33 5c10-1 17 7 15 20-2-3-3-6-4-8l-5 3-3-4-6 4-4-4-6 4c-2 1-3 3-4 5Z", "#E0A63A"), encima=f'<g fill="#ffffffAA" stroke="{N}" stroke-width="2.400"><rect x="20" y="22" width="10.500" height="8.500" rx="2"/><rect x="33.500" y="22" width="10.500" height="8.500" rx="2"/></g>' + O(25.5, 26.5, 1.8, N) + O(38.5, 26.5, 1.8, N) + L("M30.500 25h3", N, 2), boca="sonrie", cejas="#0000", cuello=P("M25 47l7 5 7-5v5l-7 4-7-4Z", "#fff")),
 # Sombrero de campana y lápiz en la oreja
 "amparo": cara(MORENA, SM, "#D98A2B", detras=P("M15 36C13 22 16 12 32 12s19 10 17 24c-3 3-6 3-8 1H23c-2 2-5 2-8-1Z", "#241C1A"), pelo=P("M17 26c0-6 3-9 6-10h18c3 1 6 4 6 10-4-4-7-6-15-6s-11 2-15 6Z", "#241C1A"), encima=P("M12 18C13 6 21 2 32 2s19 4 20 16c-12-5-28-5-40 0Z", "#B2323A") + P("M15 13c10-4 24-4 34 0l1 4c-12-4-24-4-36 0Z", N) + L("M45 32l9-9", "#FFC93C", 3) + L("M45 32l-1 1", N, 3), boca="roja", ojos="lado"),
 # Chistera y perilla
 "baltasar": cara(PIEL, SP, "#5B2A52", pelo=P("M18 24c0-4 1-7 3-8h22c2 1 3 4 3 8-3-3-4-4-5-5H23c-1 1-2 2-5 5Z", "#3A2B25"), encima=R(20, -4, 24, 18, N, 2) + R(20, 9, 24, 4, "#B794E0") + R(13, 13, 38, 4, N, 2) + P("M28 40h8l-4 8Z", "#3A2B25") + L("M25 34c3 1 5 0 7-1 2 1 4 2 7 1", "#3A2B25", 2), boca="sonrie", ojos="lado", cuello=P("M25 48l7 4 7-4 1 6-8-1-8 1Z", "#FFC93C")),
 # Sin cara: quien juega
 "tu": P("M6 64C6 50 18 46 32 46s26 4 26 18Z", "#353133") + P("M25 38h14v10c0 5-14 5-14 0Z", "#4A4447") + P("M18 24c0-11 6-16 14-16s14 5 14 16c0 12-6 20-14 20S18 36 18 24Z", "#5A5356") + P("M10 19c2-3 6-3 9-4C20 5 25 2 32 2s12 3 13 13c3 1 7 1 9 4-6 3-38 3-44 0Z", N) + P("M19 13c8 2 18 2 26 0v4c-8 2-18 2-26 0Z", "#F2504B") + L("M28 26c0-5 8-5 8 0 0 3-4 3-4 6M32 37v.2", "#F3EEE2", 3),
}
M, MO, C = "#8A5A33", "#5F3B20", "#F3EEE2"
COSAS = {
 "chimenea": R(6, 8, 52, 8, "#C9C1B4", 2) + R(9, 16, 46, 44, "#A79E90") + P("M17 60V36c0-20 30-20 30 0v24Z", N) + P("M32 34c2 6 10 10 8 18-1 5-4 8-8 8s-8-3-8-8c0-5 4-6 4-11 3 1 4 3 4 5 1-3 1-8 0-12Z", "#FF7A2E") + P("M32 47c1 3 5 5 4 9-1 3-7 3-8 0s3-5 4-9Z", "#FFD34D"),
 "mesa": O(32, 34, 28, MO, 25) + O(32, 31, 28, M, 25) + "".join(O(x, y, 6.4, "#fff") + O(x, y, 4, "#DAD3C6") for x, y in [(32, 13), (49, 21), (49, 41), (32, 49), (15, 41), (15, 21)]) + R(30, 26, 4, 9, "#F2504B", 1) + O(32, 24, 2.2, "#FFD34D"),
 "piano": P("M6 12c0-4 3-6 7-6h22c14 0 23 9 23 21 0 9-8 9-10 15H6Z", N) + P("M12 12h22c10 0 17 6 17 14 0 5-5 6-8 10H12Z", "#4B4346") + R(6, 42, 44, 14, "#fff", 2) + "".join(R(11 + i * 6.2, 42, 3.4, 8, N) for i in range(6)) + L("M18 18l20 12M18 26l12 7", "#FFC93C", 1.4),
 "fogon": R(7, 8, 50, 50, "#5C6670", 5) + R(7, 8, 50, 14, "#7C8894", 5) + "".join(O(x, 15, 3, N) for x in (16, 26, 38, 48)) + R(14, 28, 36, 24, N, 4) + R(18, 32, 28, 16, "#FF7A2E", 3) + P("M24 48c-1-6 4-6 4-11 4 3 3 5 5 7 1-2 1-3 1-4 4 3 5 5 4 8Z", "#FFD34D"),
 "baul": P("M7 26C7 12 14 8 22 8h20c8 0 15 4 15 18Z", M) + R(7, 26, 50, 30, MO, 3) + R(7, 23, 50, 6, "#FFC93C") + R(16, 8, 5, 48, "#C98A2E") + R(43, 8, 5, 48, "#C98A2E") + R(27, 24, 10, 13, "#FFC93C", 2) + O(32, 30, 2, N),
 "libreria": R(6, 5, 52, 55, MO, 3) + R(10, 9, 44, 21, N) + R(10, 34, 44, 22, N) + "".join(R(12 + i * 6, y + (i * 5 % 4), 5, h - (i * 5 % 4), c, 1) for y, h, cs in ((12, 18, ["#F2504B", "#4FC3D9", C, "#23B685", "#FFC93C", "#B794E0", "#F2504B"]), (37, 19, ["#23B685", C, "#FFC93C", "#F2504B", "#4FC3D9", C, "#B794E0"])) for i, c in enumerate(cs)),
 "cama": R(8, 5, 48, 54, MO, 5) + R(12, 10, 40, 46, "#fff", 4) + R(16, 13, 14, 11, "#D7E6EA", 4) + R(34, 13, 14, 11, "#D7E6EA", 4) + P("M12 30h40v22c0 3-2 4-4 4H16c-2 0-4-1-4-4Z", "#3E7F96") + P("M12 30h40v6H12Z", "#6DB3C9"),
 "caja": R(8, 6, 48, 50, "#4B545C", 5) + R(13, 11, 38, 40, "#6D7983", 3) + O(30, 31, 11, N) + O(30, 31, 8, "#C9C1B4") + L("M30 24v14M23 31h14", N, 2.6) + R(45, 24, 4, 14, "#FFC93C", 2) + R(13, 56, 8, 4, N) + R(43, 56, 8, 4, N),
 "espejo": O(32, 30, 22, "#C98A2E", 27) + O(32, 30, 17, "#BFE3EA", 22) + L("M22 34l14-16M27 42l16-18", "#fff", 4) + R(22, 56, 20, 5, "#8A5A1B", 2),
 "telefono": P("M12 58c0-16 8-24 20-24s20 8 20 24Z", N) + O(32, 46, 9, C) + O(32, 46, 3.4, N) + "".join(O(32 + 6.2 * a, 46 + 6.2 * b, 1.3, N) for a, b in ((1, 0), (.5, .87), (-.5, .87), (-1, 0), (-.5, -.87), (.5, -.87))) + P("M4 26C4 8 60 8 60 26v5H45v-7c-8-3-18-3-26 0v7H4Z", "#353133"),
 "estatua": R(16, 50, 32, 11, "#A79E90", 2) + R(20, 45, 24, 6, "#C9C1B4", 2) + P("M22 45c-2-9 2-13 7-15v-3h6v3c5 2 9 6 7 15Z", "#E6E0D3") + O(32, 18, 9, "#E6E0D3", 11) + P("M32 7c5 0 9 5 9 11s-4 11-9 11c3-7 3-15 0-22Z", "#C4BCAE") + L("M27 17h3M34 17h3M30 23h4", "#8D8577", 2),
 "maleta": L("M24 18v-7h16v7", MO, 4) + R(5, 18, 54, 38, "#B0713A", 5) + R(5, 33, 54, 5, MO) + R(13, 18, 5, 38, MO) + R(46, 18, 5, 38, MO) + R(27, 31, 10, 9, "#FFC93C", 2) + R(21, 21, 11, 8, C, 1) + R(35, 43, 9, 9, "#4FC3D9", 4),
 "butaca": P("M12 36V20C12 9 20 6 32 6s20 3 20 14v16Z", "#A8323A") + P("M20 34V21c0-6 5-8 12-8s12 2 12 8v13Z", "#C94A50") + R(5, 28, 13, 28, "#8C262D", 6) + R(46, 28, 13, 28, "#8C262D", 6) + R(15, 36, 34, 17, "#D9636A", 5) + R(10, 55, 6, 6, N) + R(48, 55, 6, 6, N),
 "reloj": P("M17 10C17 3 47 3 47 10v52H17Z", M) + R(22, 30, 20, 27, MO, 3) + O(32, 17, 10, C) + L("M32 11v6l4 3", N, 2.2) + L("M32 31v14", "#FFC93C", 2) + O(32, 47, 4.6, "#FFC93C"),
 "planos": R(6, 24, 52, 34, MO, 3) + f'<g transform="rotate(-8 30 22)">{R(10, 6, 34, 34, "#4FC3D9", 1)}{L("M10 18h14v22M24 18h8M36 6v14h8", C, 2)}</g>' + f'<g transform="rotate(7 36 26)">{R(20, 10, 34, 34, "#F2504B", 1)}{L("M20 24h12v20M42 10v18h12", C, 2)}</g>' + R(6, 34, 52, 24, M, 3) + R(24, 41, 16, 9, C, 1),
 "martillo": f'<g transform="rotate(40 32 32)">{R(29, 18, 7, 44, M, 3)}{R(14, 6, 32, 15, "#6D7983", 3)}{R(14, 6, 8, 15, "#4B545C", 3)}</g>',
}
def opaco(s):
    """Flutter no lee los colores con transparencia: pasa #rgba y #rrggbbaa a color más opacidad."""
    def f(m):
        h = m[2] if len(m[2]) == 8 else "".join(c * 2 for c in m[2])
        return f'{m[1]}="#{h[:6]}" {m[1]}-opacity="{int(h[6:], 16) / 255:.2f}"'
    return re.sub(r'(fill|stroke)="#([0-9A-Fa-f]{8}|[0-9A-Fa-f]{4})"', f, s)

if __name__ == "__main__":
    for d, pre in ((GENTE, "g_"), (COSAS, "c_")):
        for k, v in d.items():
            open(f"assets/svg/{pre}{k}.svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">{opaco(v)}</svg>\n')
