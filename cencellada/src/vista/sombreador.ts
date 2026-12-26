/**
 * El aspecto: todo se dibuja con un solo material (color por vértice, luz del día, faros, farolas y niebla) en una imagen pequeña,
 * y después se trama a pocos colores. La niebla se recorre a pasos dentro del haz de los faros: por eso se ve la luz en el aire.
 *
 * La cuarta componente del color dice cómo brilla: 0 nada, 1 ventana (se puede ir la luz), 1–2 luz propia, 3 reflectante.
 */
import * as T from 'three';

export const LUCES = 5;
export const u = {
  uSol: { value: new T.Vector3(0.4, 0.8, 0.3) }, uSolC: { value: new T.Color(1, 1, 1) }, uAmb: { value: new T.Color(0.5, 0.5, 0.6) }, uNiebla: { value: new T.Color(0.7, 0.75, 0.8) }, uDens: { value: 0.006 },
  uFaroP: { value: new T.Vector3() }, uFaroD: { value: new T.Vector3(0, 0, 1) }, uFaro: { value: 0 }, uFaroL: { value: 20 }, uVentana: { value: 1 }, uT: { value: 0 }, uTam: { value: new T.Vector2(300, 400) },
  uLuzP: { value: Array.from({ length: LUCES }, () => new T.Vector4(0, -999, 0, 1)) }, uLuzC: { value: Array.from({ length: LUCES }, () => new T.Color(1, 0.6, 0.25)) },
};
const vert = /* glsl */ `
  attribute vec4 tinte;
  varying vec4 vC; varying vec3 vP; varying vec3 vN; varying vec3 vL;
  uniform vec2 uTam;
  #ifdef MAPA
  varying vec2 vUv;
  #endif
  void main() {
    vec4 p = vec4(position, 1.0); vec3 n = normal;
    #ifdef USE_INSTANCING
    p = instanceMatrix * p; n = mat3(instanceMatrix) * n;
    #endif
    vec4 w = modelMatrix * p;
    vP = w.xyz; vN = normalize(mat3(modelMatrix) * n); vC = tinte; vL = position;
    #ifdef MAPA
    vUv = uv;
    #endif
    vec4 q = projectionMatrix * viewMatrix * w;
    // Los vértices caen en una rejilla: el temblor de las consolas antiguas.
    if (q.w > 0.0) { vec2 g = uTam * 0.75; q.xy = floor(q.xy / q.w * g + 0.5) / g * q.w; }
    gl_Position = q;
  }`;
const frag = /* glsl */ `
  precision highp float;
  varying vec4 vC; varying vec3 vP; varying vec3 vN; varying vec3 vL;
  uniform vec3 uSol, uSolC, uAmb, uNiebla, uFaroP, uFaroD; uniform float uDens, uFaro, uFaroL, uVentana, uT;
  uniform vec4 uLuzP[${LUCES}]; uniform vec3 uLuzC[${LUCES}];
  #ifdef MAPA
  varying vec2 vUv; uniform sampler2D uMapa;
  #endif
  float azar(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
  float haz(vec3 p) {
    vec3 l = p - uFaroP; float d = length(l), c = dot(l / max(d, 0.01), uFaroD);
    return smoothstep(0.84, 0.985, c) / (1.0 + d * d / (uFaroL * uFaroL)) * uFaro;
  }
  void main() {
    vec3 n = normalize(vN); vec4 base = vC;
    #ifdef MAPA
    base = vec4(texture2D(uMapa, vUv).rgb, 3.0);
    #endif
    base.rgb *= 0.9 + 0.2 * azar(floor(vL * 5.0 + 0.01));
    vec3 aFaro = normalize(uFaroP - vP);
    float h = haz(vP);
    vec3 luz = uAmb * (0.72 + 0.28 * n.y) + uSolC * max(0.0, dot(n, uSol));
    luz += vec3(1.0, 0.86, 0.6) * h * (0.35 + 0.9 * max(0.0, dot(n, aFaro))) * 1.5;
    for (int i = 0; i < ${LUCES}; i++) { vec3 l = uLuzP[i].xyz - vP; float d = length(l); luz += uLuzC[i] * (0.3 + 0.7 * max(0.0, dot(n, l / max(d, 0.01)))) * pow(max(0.0, 1.0 - d / uLuzP[i].w), 1.6); }
    vec3 c = base.rgb * luz;
    if (base.a > 2.5) c += base.rgb * h * 2.2; else if (base.a > 1.0) c = mix(c, base.rgb, base.a - 1.0); else c = mix(c, base.rgb, base.a * uVentana);
    // La niebla, más espesa abajo, y la luz de los faros flotando en ella.
    vec3 rayo = vP - cameraPosition; float d = length(rayo); rayo /= d;
    float baja = clamp(1.25 - (vP.y - uFaroP.y) * 0.035, 0.45, 1.5), f = 1.0 - exp(-pow(d * uDens * baja, 1.35));
    float aire = 0.0;
    if (uFaro > 0.0) for (int i = 1; i <= 5; i++) { float s = 6.0 + float(i) * 5.0 - 2.5 * azar(floor(gl_FragCoord.xyy)); if (s < d) aire += haz(cameraPosition + rayo * s); }
    for (int i = 0; i < ${LUCES}; i++) { vec3 a = uLuzP[i].xyz - cameraPosition; float s = clamp(dot(a, rayo), 0.0, d), e = length(a - rayo * s); aire += 0.0; c += uLuzC[i] * exp(-e * 1.5) * 0.35 * min(1.0, uDens * 90.0) * step(1.0, uLuzP[i].w); }
    c = mix(c, uNiebla, f) + vec3(1.0, 0.84, 0.58) * aire * min(0.075, uDens * 3.0);
    gl_FragColor = vec4(c, 1.0);
  }`;
export const material = new T.ShaderMaterial({ uniforms: u, vertexShader: vert, fragmentShader: frag });
export const conMapa = (t: T.Texture) => new T.ShaderMaterial({ uniforms: { ...u, uMapa: { value: t } }, vertexShader: vert, fragmentShader: frag, defines: { MAPA: '' }, side: T.DoubleSide });

/** Nieve que cae: unos cientos de copos en un cubo que sigue a la cámara. */
export const nieve = (() => {
  const n = 900, p = new Float32Array(n * 3);
  for (let i = 0; i < p.length; i++) p[i] = Math.abs(Math.sin(i * 127.1) * 43758.5453) % 1;
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(p, 3));
  const m = new T.ShaderMaterial({
    transparent: true, depthWrite: false, uniforms: { ...u, uCae: { value: new T.Vector3() }, uCuanta: { value: 0.3 }, uEstela: { value: new T.Vector3() } },
    vertexShader: /* glsl */ `uniform vec3 uCae, uFaroP, uFaroD; uniform float uCuanta, uFaro; varying float vA; varying float vH;
      void main() { vec3 b = vec3(26.0, 16.0, 26.0), w = mod(position * b + uCae - cameraPosition, b) - b * 0.5 + cameraPosition; vec4 q = viewMatrix * vec4(w, 1.0); gl_Position = projectionMatrix * q;
        vA = step(position.x * 0.97 + 0.01 * position.y, uCuanta) * smoothstep(13.0, 7.0, length(q.xyz)); vec3 l = w - uFaroP; float d = length(l); vH = smoothstep(0.8, 0.97, dot(l / d, uFaroD)) * uFaro / (1.0 + d * d / 200.0); gl_PointSize = clamp(9.0 / -q.z, 1.0, 3.0); }`,
    fragmentShader: /* glsl */ `precision highp float; uniform vec3 uAmb, uSolC; varying float vA; varying float vH; void main() { if (vA < 0.03) discard; gl_FragColor = vec4((uAmb + uSolC * 0.4) * 1.15 + vec3(1.0, 0.88, 0.66) * vH, vA * 0.85); }`,
  });
  const o = new T.Points(g, m); o.frustumCulled = false; o.renderOrder = 5;
  return o;
})();

/** El último paso: escarcha en los bordes, párpados, grano y tramado a 5 bits por color. */
export const final = {
  uFoto: { value: null as T.Texture | null }, uTam: u.uTam, uT: u.uT, uEscarcha: { value: 0 }, uParpado: { value: 0 }, uGrano: { value: 0.03 }, uNegro: { value: 0 },
};
export const matFinal = new T.ShaderMaterial({
  uniforms: final, depthTest: false, depthWrite: false,
  vertexShader: 'varying vec2 v; void main() { v = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }',
  fragmentShader: /* glsl */ `precision highp float; varying vec2 v; uniform sampler2D uFoto; uniform vec2 uTam; uniform float uT, uEscarcha, uParpado, uGrano, uNegro;
    float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
    float bayer(vec2 p) { vec2 a = floor(mod(p, 2.0)), b = floor(mod(p * 0.5, 2.0)); return (mod(a.x * 2.0 + a.y * 3.0, 4.0) * 4.0 + mod(b.x * 2.0 + b.y * 3.0, 4.0)) / 16.0; }
    void main() {
      vec2 px = floor(v * uTam); vec3 c = texture2D(uFoto, (px + 0.5) / uTam).rgb;
      c = c / (1.0 + max(0.0, max(c.r, max(c.g, c.b)) - 0.85) * 0.75); c = pow(max(c, 0.0), vec3(0.88));
      float b = max(abs(v.x - 0.5), abs(v.y - 0.5)) * 2.0, cristal = azar(floor(px / 3.0)) * 0.34 + azar(floor(px / 9.0 + 3.0)) * 0.3;
      c = mix(c, vec3(0.78, 0.88, 0.95) * (0.35 + 0.65 * length(c) + 0.2 * cristal), smoothstep(1.7 - uEscarcha * 1.0, 2.0 - uEscarcha * 0.85, b + cristal));
      float ojo = abs(v.y - 0.5) * 2.0 + (v.x - 0.5) * (v.x - 0.5) * 0.7; c *= 1.0 - smoothstep(1.0 - uParpado * 1.1, 1.25 - uParpado * 1.1, ojo) * step(0.01, uParpado);
      c += (azar(px + floor(uT * 14.0)) - 0.5) * uGrano; c *= 1.0 - uNegro;
      gl_FragColor = vec4(floor(clamp(c, 0.0, 1.0) * 27.0 + bayer(px)) / 27.0, 1.0);
    }`,
});
