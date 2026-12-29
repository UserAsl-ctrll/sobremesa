/** Todos los números del juego. El suelo se mide en píxeles del dibujo y la velocidad, en píxeles por segundo. */
export type Suelo = 'asfalto' | 'tierra' | 'barro' | 'arena' | 'hielo' | 'nieve' | 'hierba';
/** agarre: lo que tarda en dejar de resbalar. frena: velocidad que se pierde. polvo: cuánto levanta. */
export const SUELOS: Record<Suelo, { agarre: number; frena: number; polvo: number }> = {
  asfalto: { agarre: 6.4, frena: 0, polvo: 0.25 }, tierra: { agarre: 3.7, frena: 0.02, polvo: 1 }, barro: { agarre: 3, frena: 0.06, polvo: 0.7 }, arena: { agarre: 3.3, frena: 0.05, polvo: 1 },
  hielo: { agarre: 1.7, frena: 0, polvo: 0.15 }, nieve: { agarre: 2.7, frena: 0.04, polvo: 0.8 }, hierba: { agarre: 3.2, frena: 0.3, polvo: 0.6 },
};
export type Bioma = 'cantera' | 'bosque' | 'costa' | 'nieve';
/** Cada punto dice por dónde pasa; el suelo vale desde ese punto hasta que otro diga lo contrario. */
export type Circuito = { id: string; nombre: string; bioma: Bioma; puntos: [number, number, Suelo?][]; rampas: number[]; charcos: number[] };
export const CIRCUITOS: Circuito[] = [
  { id: 'cantera', nombre: 'La Cantera', bioma: 'cantera', rampas: [0.62], charcos: [], puntos: [[620, 240, 'asfalto'], [980, 220], [1350, 270], [1560, 470, 'tierra'], [1470, 740], [1200, 790], [1000, 600], [740, 560], [600, 760], [760, 980], [720, 1200], [430, 1230], [230, 1000], [220, 640], [330, 360, 'asfalto']] },
  { id: 'cementera', nombre: 'La Cementera', bioma: 'cantera', rampas: [0.18, 0.7], charcos: [0.42], puntos: [[500, 1240, 'asfalto'], [220, 1130, 'tierra'], [210, 820], [450, 700], [640, 500], [480, 290], [760, 200, 'asfalto'], [1100, 260], [1160, 520, 'tierra'], [1000, 760], [1220, 940], [1480, 760], [1700, 900], [1640, 1180], [1300, 1260, 'asfalto'], [900, 1230]] },
  { id: 'castanar', nombre: 'El Castañar', bioma: 'bosque', rampas: [0.36], charcos: [0.2, 0.75], puntos: [[700, 220, 'tierra'], [1050, 260], [1240, 460, 'barro'], [1520, 420], [1700, 640], [1560, 900, 'tierra'], [1260, 860], [1060, 1060], [1180, 1290], [820, 1330], [640, 1100, 'barro'], [800, 860], [700, 620], [420, 700], [220, 540], [300, 280, 'tierra']] },
  { id: 'aserradero', nombre: 'El Aserradero', bioma: 'bosque', rampas: [0.1, 0.55], charcos: [0.32, 0.85], puntos: [[900, 1300, 'tierra'], [500, 1310], [230, 1140, 'barro'], [330, 860], [640, 880], [780, 680], [560, 480], [260, 480], [300, 220, 'tierra'], [700, 210], [1040, 330], [1080, 640, 'barro'], [1330, 740], [1400, 460], [1660, 380, 'tierra'], [1760, 700], [1660, 1060], [1330, 1160]] },
  { id: 'faro', nombre: 'El Faro', bioma: 'costa', rampas: [0.5], charcos: [], puntos: [[560, 1260, 'asfalto'], [240, 1100], [260, 760, 'arena'], [540, 640], [480, 340], [760, 210], [1060, 330, 'asfalto'], [1020, 640], [1260, 800], [1400, 520, 'arena'], [1640, 440], [1770, 720], [1660, 1040, 'asfalto'], [1330, 1130], [960, 1060]] },
  { id: 'dunas', nombre: 'Las Dunas', bioma: 'costa', rampas: [0.14, 0.45, 0.78], charcos: [], puntos: [[900, 210, 'arena'], [1300, 230], [1640, 400], [1680, 760], [1400, 860], [1160, 660], [900, 560], [760, 800], [1000, 1020], [1300, 1180], [1100, 1390], [640, 1340], [350, 1180, 'asfalto'], [230, 800], [280, 420], [540, 240]] },
  { id: 'lago', nombre: 'El Lago Helado', bioma: 'nieve', rampas: [0.3], charcos: [], puntos: [[600, 230, 'nieve'], [1000, 210], [1240, 400, 'hielo'], [1560, 380], [1740, 650], [1570, 920], [1250, 880, 'nieve'], [980, 700], [700, 660], [560, 880], [820, 1080, 'hielo'], [760, 1310], [400, 1280], [220, 980, 'nieve'], [240, 520]] },
  { id: 'refugio', nombre: 'El Refugio', bioma: 'nieve', rampas: [0.22, 0.66], charcos: [], puntos: [[1000, 1330, 'nieve'], [600, 1320], [270, 1200, 'hielo'], [240, 880], [540, 800, 'nieve'], [760, 960], [1000, 820], [860, 560], [520, 520], [300, 300], [640, 200, 'hielo'], [1100, 230], [1500, 260, 'nieve'], [1740, 500], [1560, 740], [1300, 620], [1230, 960], [1530, 1010], [1680, 1240], [1360, 1360]] },
];
export const circuito = (id: string): Circuito => CIRCUITOS.find((c) => c.id === id)!;

export type Forma = 'panda' | 'escara' | 'furgo' | 'cupe' | 'buggy' | 'cuna';
/** Tope en píxeles por segundo; empuje y agarre, contra 1; el peso decide quién manda en un choque. */
export type Coche = { id: Forma; nombre: string; cuenta: string; precio: number; tope: number; empuje: number; agarre: number; peso: number; color: string };
export const COCHES: Coche[] = [
  { id: 'panda', nombre: 'Lata', cuenta: 'Cabe en un armario y se porta bien', precio: 0, tope: 262, empuje: 1, agarre: 1, peso: 1, color: '#f0902a' },
  { id: 'escara', nombre: 'Bicho', cuenta: 'Sale disparado de las curvas', precio: 500, tope: 264, empuje: 1.2, agarre: 1.02, peso: 0.95, color: '#4fcba0' },
  { id: 'furgo', nombre: 'Panadera', cuenta: 'Pesa lo suyo: los demás se apartan', precio: 900, tope: 268, empuje: 0.95, agarre: 1.04, peso: 1.9, color: '#efe6d2' },
  { id: 'buggy', nombre: 'Saltamontes', cuenta: 'En la tierra no hay quien lo pare', precio: 1500, tope: 272, empuje: 1.15, agarre: 1.18, peso: 0.85, color: '#c8d93a' },
  { id: 'cupe', nombre: 'Gamberro', cuenta: 'Se va de atrás y le encanta', precio: 2300, tope: 283, empuje: 1.12, agarre: 0.88, peso: 1.1, color: '#e0423a' },
  { id: 'cuna', nombre: 'Cuña', cuenta: 'El más rápido, y no perdona', precio: 3500, tope: 292, empuje: 1.2, agarre: 1.02, peso: 1, color: '#5a63e0' },
];
export const coche = (id: string): Coche => COCHES.find((c) => c.id === id) ?? COCHES[0];
export const PIEZAS = { motor: { nombre: 'Motor', cuenta: 'Más velocidad' }, ruedas: { nombre: 'Ruedas', cuenta: 'Más agarre' }, nitro: { nombre: 'Nitro', cuenta: 'Dura más' } } as const;
export type Pieza = keyof typeof PIEZAS;
export const PRECIO_PIEZA = [150, 350, 700];

/** genio: limpio esquiva, bruto embiste, loco se equivoca. */
export type Rival = { id: string; nombre: string; coche: Forma; color: string; genio: 'limpio' | 'bruto' | 'loco'; mano: number; pasa: string; dado: string; jurada: string };
export const RIVALES: Rival[] = [
  { id: 'nube', nombre: 'Nube', coche: 'escara', color: '#7fd8e8', genio: 'limpio', mano: 1, pasa: 'Con permiso', dado: '¡Oye!', jurada: 'Nube no olvida. Hoy no esquiva.' },
  { id: 'yaya', nombre: 'La Yaya', coche: 'panda', color: '#d86ab0', genio: 'bruto', mano: 0.94, pasa: '¡Aparta, que tengo prisa!', dado: '¡Te vas a enterar!', jurada: 'La Yaya ha preguntado por ti.' },
  { id: 'morcilla', nombre: 'Morcilla', coche: 'cupe', color: '#5b5470', genio: 'bruto', mano: 0.965, pasa: 'Adiós', dado: 'Eso lo pagas', jurada: 'Morcilla ha reforzado el parachoques.' },
  { id: 'becario', nombre: 'Becario', coche: 'panda', color: '#e8dc4a', genio: 'loco', mano: 0.9, pasa: '¿Y el freno?', dado: '¡Que es de empresa!', jurada: 'Becario va a por ti. O a por la valla.' },
  { id: 'tito', nombre: 'Tito Pan', coche: 'furgo', color: '#c9d2d8', genio: 'limpio', mano: 0.92, pasa: '¡Pan caliente!', dado: '¡Mis barras!', jurada: 'Tito Pan lleva una barra dura para ti.' },
];

export type Sorpresa = 'lluvia' | 'noche' | 'gallinas' | 'nitro' | 'gigantes' | 'enanos' | 'reves';
export const SORPRESAS: Record<Sorpresa, { nombre: string; cuenta: string }> = {
  lluvia: { nombre: 'Aguacero', cuenta: 'Todo resbala más' }, noche: { nombre: 'Se ha ido la luz', cuenta: 'Solo ves lo que alumbras' }, gallinas: { nombre: 'Se han escapado las gallinas', cuenta: 'Ellas cruzan cuando quieren' },
  nitro: { nombre: 'Barra libre de nitro', cuenta: 'Se carga solo, para todos' }, gigantes: { nombre: 'Coches gigantes', cuenta: 'La pista se queda pequeña' }, enanos: { nombre: 'Coches de juguete', cuenta: 'Cabéis todos, pero rebotáis' }, reves: { nombre: 'Al revés', cuenta: 'El mismo circuito, hacia atrás' },
};

export type Tipo = 'carrera' | 'fuera' | 'crono' | 'derrape';
export type Prueba = { circuito: string; tipo: Tipo; vueltas: number; sorpresas: Sorpresa[] };
export type Copa = { nombre: string; nivel: number; premio: number; pruebas: Prueba[] };
/** nivel: cuánto corren los rivales. */
export const COPAS: Copa[] = [
  { nombre: 'Copa del Polvo', nivel: 0.75, premio: 300, pruebas: [{ circuito: 'cantera', tipo: 'carrera', vueltas: 3, sorpresas: [] }, { circuito: 'cementera', tipo: 'fuera', vueltas: 9, sorpresas: [] }, { circuito: 'cantera', tipo: 'carrera', vueltas: 3, sorpresas: ['reves', 'gallinas'] }] },
  { nombre: 'Copa del Barro', nivel: 0.83, premio: 500, pruebas: [{ circuito: 'castanar', tipo: 'carrera', vueltas: 3, sorpresas: [] }, { circuito: 'aserradero', tipo: 'fuera', vueltas: 9, sorpresas: ['gallinas'] }, { circuito: 'castanar', tipo: 'carrera', vueltas: 3, sorpresas: ['reves', 'lluvia'] }] },
  { nombre: 'Copa de la Sal', nivel: 0.9, premio: 800, pruebas: [{ circuito: 'faro', tipo: 'carrera', vueltas: 3, sorpresas: [] }, { circuito: 'dunas', tipo: 'fuera', vueltas: 9, sorpresas: ['nitro'] }, { circuito: 'faro', tipo: 'carrera', vueltas: 4, sorpresas: ['noche'] }] },
  { nombre: 'Copa del Frío', nivel: 0.965, premio: 1400, pruebas: [{ circuito: 'lago', tipo: 'carrera', vueltas: 3, sorpresas: [] }, { circuito: 'refugio', tipo: 'fuera', vueltas: 9, sorpresas: ['gigantes'] }, { circuito: 'refugio', tipo: 'carrera', vueltas: 4, sorpresas: ['reves', 'noche'] }] },
];
export const PUNTOS = [10, 8, 6, 4, 2, 1];
export const PAGA = [160, 120, 90, 60, 45, 30];
/** Cada cuánto se va el último en «Último fuera», en segundos. */
export const CADA = 12;
