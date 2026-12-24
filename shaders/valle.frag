// El suelo del valle: hierba, tierra, adoquín, agua, roca y nieve, pintados a pincel.
// Todo va en casillas del juego. La luz viene del nordeste.
#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec4 uZona;    // Lo que abarca `uCampo`: esquina y tamaño.
uniform vec4 uTiempo;  // Nieve que ha cuajado, otoño, adoquín en los caminos, finura (0 de lejos, 1 de cerca).
uniform vec4 uPueblo;  // Centro de la aldea, hasta dónde llegan sus calles de piedra y cuánta tienen.
uniform vec2 uLados;   // Los píxeles de `uRuido` y de `uPiedras`, sin el borde.
uniform sampler2D uCampo;    // Distancias en casillas, de -4 a 8: agua, tierra pisada, roca.
uniform sampler2D uRuido;
uniform sampler2D uPiedras;
out vec4 color;

vec3 campo(vec2 p) { return texture(uCampo, (p - uZona.xy) / uZona.zw).rgb * 12. - 4.; }
vec2 vuelta(float n, vec2 p) { return (fract(p / 32.) * n + 1.) / (n + 2.); }
vec3 ruido(vec2 p) { return texture(uRuido, vuelta(uLados.x, p)).rgb; }
float m(vec2 p) { return ruido(p).r; }
// Una raya de ancho `w` donde `v` vale cero.
float raya(float v, float w) { v /= w; return exp(-v * v); }
// Una piedra del empedrado: junta, luz y sitio de su centro.
vec4 piedra(vec2 p, float f) {
  vec3 v = texture(uPiedras, vuelta(uLados.y, p * f)).rgb;
  vec2 c = (v.gb - .5) * 1.6;
  return vec4(v.r * .6, dot(-c, vec2(.7, -.7)), p + c / f);
}
vec3 tinta(vec3 c, float a) { return mix(c, vec3(.13, .085, .10), clamp(a, 0., 1.)); }

// Lo alta que está la roca, por escalones, según lo dentro que se esté.
const float PISO = 2.5;
float altura(float d) {
  if (d <= 0.) return 0.;
  float s = d / PISO;
  return floor(s) + smoothstep(.14, .40, fract(s));
}

// Lo que se sale el borde de la roca, para que no siga una curva limpia. Cuanto más adentro, más se tuerce.
float bulto(vec2 p) { return (m(p) - .5) * .8 + (m(p * .33 + 5.) - .5) * 1.6 + (m(p * .11 + 2.) - .5) * 5. * smoothstep(-1., 3., campo(p * .5).b); }

void main() {
  vec2 P = FlutterFragCoord().xy, p = P * 2.;
  vec3 n = ruido(p);
  float wx = n.r, fle = n.g, pin = n.b, wy = m(p + vec2(11.3, 19.7)), fino = uTiempo.w, nieve = uTiempo.x;
  vec3 f = campo(P);

  // ---- Hierba, a aguadas.
  vec3 v1 = vec3(100., 150., 64.), v2 = vec3(76., 130., 60.), v3 = vec3(54., 106., 60.), v4 = vec3(128., 176., 72.), v5 = vec3(142., 186., 82.);
  v1 = mix(v1, vec3(148., 146., 66.), uTiempo.y); v2 = mix(v2, vec3(120., 124., 58.), uTiempo.y); v3 = mix(v3, vec3(88., 100., 58.), uTiempo.y);
  v4 = mix(v4, vec3(182., 160., 74.), uTiempo.y); v5 = mix(v5, vec3(198., 142., 66.), uTiempo.y);
  vec3 c = v1;
  float h = (fle - .5) * .24, a, k;
  a = m(p * .30 + 1.) + h; c = mix(c, v2, smoothstep(.52, .545, a) * .75) * (1. - .15 * fino * raya(a - .53, .010));
  a = m(p * .42 + 7.) + h; c = mix(c, v3, smoothstep(.585, .61, a) * .72) * (1. - .17 * fino * raya(a - .595, .010));
  a = m(p.yx * .36 + 13.) + h; c = mix(c, v4, smoothstep(.585, .61, a) * .7) * (1. - .10 * fino * raya(a - .595, .010));
  a = m(p * .8 + 21.) + h; c = mix(c, v5, smoothstep(.65, .675, a) * .55);
  // Prados más oscuros y más claros, para cuando se mira de lejos.
  a = m(p * .055 + 3.);
  c *= mix(vec3(.80, .86, .86), vec3(1.10, 1.06, .98), smoothstep(.36, .64, a));
  c *= .90 + .20 * pin;
  // Briznas.
  vec2 q = vec2(p.x * 2.7 + wx * 5. + floor(p.y * 3.3 + wy * 2.) * .37, p.y * 3.3 + wy * 2.);
  c *= 1. - .15 * fino * step(abs(fract(q.x) - .5), .045) * step(fract(q.y), .45) * step(.54, fle);

  // ---- Tierra.
  float d = f.g * 2. + (fle - .5) * 1.25 + (wx - .5) * .9;
  // La hierba que bordea el camino, más viva y con su propio borde.
  a = f.g * 2. + (fle - .5) * .8 + (m(p * .5 + 27.) - .5) * 3.4;
  c = mix(c, mix(vec3(134., 184., 66.), vec3(166., 170., 68.), uTiempo.y) * (.92 + .16 * pin), .66 * smoothstep(-1.7, -1.6, a)) * (1. - .16 * fino * raya(a + 1.7, .07));
  d = max(d, (m(p * .7 + 31.) - .655) * 7. + (fle - .5) * 1.1);
  vec3 t = vec3(144., 124., 93.) * (.84 + .32 * m(p * .8 + vec2(wx, wy) + 3.)) * (.95 + .1 * pin);
  t = mix(t, vec3(168., 148., 113.), .45 * smoothstep(.55, .59, m(p * .6 + 17.) + (fle - .5) * .2));
  // Adoquín: a corros en los caminos, y cada vez más en las calles.
  vec4 z = piedra(p + vec2(fle - .5, wx - .5) * .10, 1.);
  float calle = uPueblo.w * (1. - smoothstep(uPueblo.z * .6, uPueblo.z, distance(z.zw * .5, uPueblo.xy)));
  float hay = step(1. - max(uTiempo.z, calle), m(z.zw * .34 + 5.) + (fract(dot(floor(z.zw * 4.), vec2(.37, .73))) - .5) * .10) * smoothstep(.32, .5, d) * fino;
  vec3 pz = vec3(152., 142., 126.) * (.86 + .24 * m(p * 2.)) * (.93 + .5 * z.y * .5);
  float junta = raya(z.x - .06, .030) * smoothstep(.30, .60, m(p * 1.6 + 9.));
  t = mix(t, mix(t, pz, .52 * smoothstep(.05, .13, z.x)) * (1. - .60 * junta), hay);
  a = smoothstep(-.03, .03, d);
  c = mix(c, t, a);
  c *= 1. - .27 * raya(d + .10, .13) - .34 * fino * raya(d, .032) * step(.44, fle);
  c *= 1. - .12 * raya(d - .16, .2);

  // ---- Nieve cuajada.
  if (nieve > 0.) {
    float s = m(p * .16 + 4.) * .55 + m(p * .5 + 7.) * .3 + (fle * .6 + wx * .4) * .15 - (1.0 - nieve * .92) + .10 - .12 * a;
    vec3 b = mix(vec3(214., 226., 238.), vec3(240., 246., 250.), smoothstep(.40, .62, m(p * .55 + 2.) + (pin - .5) * .16)) * (.975 + .03 * pin);
    b *= 1. - .05 * fino * raya(m(p * .55 + 2.) + (pin - .5) * .16 - .5, .012);
    // En los caminos la nieve está pisada.
    b = mix(b, vec3(176., 172., 170.) * (.9 + .2 * m(p * .8)), .72 * a);
    c = mix(c * (1. - .34 * raya(s + .012, .016)), b, smoothstep(-.004, .008, s));
    c *= 1. - .12 * raya(s - .012, .012);
  }

  // ---- Agua.
  float w = f.r * 2. + (fle - .5) * .4 + (wx - .5) * .6;
  if (w > -1.2) {
    vec3 ar = mix(t * vec3(1.08, 1.03, .94), vec3(206., 214., 222.), nieve * .8);
    c = mix(c, ar, smoothstep(-.95, -.75, w));
    c *= 1. - .16 * raya(w + .85, .05);
    vec3 b = mix(vec3(66., 146., 152.), vec3(20., 74., 106.), smoothstep(0., 3.6, w));
    b = mix(b, vec3(12., 48., 82.), .65 * smoothstep(3., 8., w));
    b *= .84 + .30 * m(vec2(p.x * .5 + wx * 2.2, p.y * 1.4 + wy * 2.2));
    // Espuma: crestas largas que se deshilachan.
    float cr = abs(fract(w * .30 + wx * 1.5 + m(p * .25 + 9.) * 2.4) - .5), rota = m(p * vec2(.9, .7) + 23.);
    float es = max(step(cr, .034 * smoothstep(.50, .70, rota) * 2.) * step(w, 9.), step(abs(w - .10), .05 + .10 * (fle - .5)) * step(.36, rota));
    b = mix(b, vec3(150., 206., 206.), .35 * raya(cr, .09) * smoothstep(.5, .7, rota));
    b = mix(b, vec3(228., 243., 240.), es * .82);
    if (nieve > .7) {
      float g = m(p * .45 + 3.) + (fle - .5) * .1;
      b = mix(vec3(150., 190., 210.), vec3(196., 220., 232.), smoothstep(.42, .62, g)) * (.94 + .1 * pin);
      vec4 gr = piedra(p + 3., .16);
      b = mix(b, vec3(236., 245., 250.), raya(gr.x, .012) * .8 * step(.45, wy));
      b = mix(b, vec3(240., 246., 250.), smoothstep(.56, .575, m(p * .3 + 41.) + (fle - .5) * .15));
    }
    a = smoothstep(-.02, .03, w);
    c = mix(c, b, a) * (1. - .45 * raya(w + .03, .05));
  }

  // ---- Roca, por escalones: repisa clara, pared agrietada y cascotes al pie.
  float r = f.b + bulto(p) + (fle - .5) * .16;
  // Lo que tapa la luz: lo alto que está el suelo hacia el nordeste.
  float yo = altura(r), som = 0.;
  if (f.b > -3.6) {
    for (int i = 1; i <= 7; i++) {
      float l = float(i) * .20;
      vec2 o = P + vec2(l * .76, -l * .65);
      float ot = altura(campo(o).b + bulto(o * 2.));
      som = max(som, smoothstep(.0, .25, ot - yo - l * .62));
    }
  }
  if (r > -.75) {
    vec2 g = vec2(campo(P + vec2(.35, 0.)).b - campo(P - vec2(.35, 0.)).b, campo(P + vec2(0., .35)).b - campo(P - vec2(0., .35)).b);
    float mira = dot(-normalize(g + .0001), vec2(.7, -.7));
    float s = r / PISO, u = r > 0. ? fract(s) : 0.;
    vec3 base = vec3(112., 106., 126.) * (.84 + .32 * m(p * .5 + 3.));
    // Cascotes, y alguno suelto por la hierba.
    vec4 ch = piedra(p + 7., .80), me = piedra(p + vec2(wx, wy) * 1.6, .34), gr = piedra(p + vec2(wy, wx) * 2.2 + 9., .17);
    vec3 cas = base * (.80 + .85 * ch.y);
    cas = mix(cas, base * 1.35, .55 * smoothstep(.06, .16, ch.y) * smoothstep(.06, .12, ch.x));
    cas = tinta(cas, .85 * smoothstep(.085, .035, ch.x));
    // La pared: peñas grandes, con la cara que mira a la luz más clara y la otra azulada.
    float cara = me.y + (pin - .5) * .16 + (wx - .5) * .2;
    vec3 pa = base * mix(vec3(.60, .60, .70), vec3(.88), smoothstep(-.10, .02, cara));
    pa = mix(pa, base * 1.24 + 8., smoothstep(.10, .14, cara)) * (.88 + .16 * mira);
    pa *= 1. - .22 * fino * raya(cara - .12, .02);
    pa = tinta(pa, .85 * smoothstep(.055, .022, me.x) + .40 * fino * raya(m(p * 1.3 + 4.) - .5, .010));
    // La repisa: losas enormes, casi lisas.
    float cr = gr.y + (pin - .5) * .20 + (wx - .5) * .3;
    vec3 re = mix(base * 1.12, base * 1.34 + 12., smoothstep(-.06, .10, cr)) * (.94 + .12 * pin);
    re = tinta(re, .62 * smoothstep(.026, .010, gr.x) + .34 * fino * raya(m(p * .9 + 8.) - .5, .009) * step(.46, wy));
    float sn = smoothstep(.35, .75, nieve);
    re = mix(re, vec3(236., 243., 249.) * (.95 + .07 * pin), sn * smoothstep(.40, .44, m(p * .7 + 2.) + (u - .7) * .4 + .10 + (fle - .5) * .1));
    pa = mix(pa, vec3(224., 233., 243.), sn * smoothstep(.13, .17, cara + (fle - .5) * .1) * smoothstep(.05, .1, me.x));
    cas = mix(cas, vec3(222., 232., 242.), sn * .8 * smoothstep(.10, .16, ch.y) * smoothstep(.06, .1, ch.x));
    float corte = .42 + (fle - .5) * .06 + (ch.x - .15) * .12;
    vec3 ro = mix(cas, pa, smoothstep(.13, .15, u + (ch.x - .15) * .22));
    ro = mix(ro, re, smoothstep(corte - .008, corte + .008, u));
    // Al pie, oscuro; en el canto de la repisa, una línea de luz.
    ro *= 1. - .34 * smoothstep(.22, .0, u);
    ro = mix(ro, vec3(206., 200., 214.), .50 * raya(u - corte - .022, .014) * smoothstep(-.4, .5, mira));
    ro = tinta(ro, .80 * raya(u - corte, .010));
    // El borde: piedras enteras, no un corte.
    float dentro = step(.0, r + (ch.x - .12) * 1.4 - .02);
    float suelta = step(.09, ch.x) * step(-.70, r) * step(.62, fract(dot(floor(ch.zw * 5.), vec2(.317, .711))));
    c *= 1. - .42 * smoothstep(-.75, .0, r);
    c = mix(c, ro, max(dentro, suelta));
  }
  c *= mix(vec3(1.), vec3(.40, .43, .54), som * .95);

  // ---- El papel.
  c *= (.88 + .24 * m(p * .16)) * (.965 + .07 * pin);
  k = dot(c, vec3(.333));
  c = (k + (c - k) * .92) * vec3(1.03, 1., .97) / 255.;
  color = vec4(clamp(c, 0., 1.), 1.);
}
