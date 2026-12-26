/** Every number of the city. To add a service: one entry in SERVICE and its look in render/blocks.ts. */
export const N = 128, CHUNK = 16;
/** Ten ticks are a day and a day is a second at 1x. A month is thirty days, and everybody settles accounts once a month. */
export const DAY = 10, MONTH = 30, YEAR = 12;
export const MONTHS = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

// ---------------------------------------------------------------- What grows on its own
export type Zone = 'home' | 'shop' | 'work' | 'farm';
export const ZONES: Zone[] = ['home', 'shop', 'work', 'farm'];
export const ZONE: Record<Zone, { name: string; text: string; color: string; cost: number }> = {
  home: { name: 'Viviendas', text: 'Aquí se hacen su casa. Buscan trabajo cerca, agua, luz y aire limpio', color: '#5FA845', cost: 4 },
  shop: { name: 'Tiendas', text: 'Compran a huertas y talleres y venden a las casas. Si no ganan, cierran', color: '#3F8FC4', cost: 6 },
  work: { name: 'Talleres', text: 'Convierten la chatarra de las ruinas en cosas útiles. Dan trabajo y humo', color: '#D9902B', cost: 6 },
  farm: { name: 'Huertas', text: 'Dan de comer. La tierra oscura rinde más', color: '#8A6FB0', cost: 3 },
};
/** Per tile and level: people in a home, posts in the rest. */
export const BEDS = [0, 5, 11, 24], POSTS: Record<Exclude<Zone, 'home'>, number[]> = { shop: [0, 1, 2.5, 5], work: [0, 4, 7, 12], farm: [0, 0.75, 1, 1.5] };
export const NAMES: Record<Zone, string[]> = { home: ['', 'Chabola', 'Casa', 'Torre jardín'], shop: ['', 'Puesto', 'Tienda', 'Galería'], work: ['', 'Desguace', 'Fábrica', 'Laboratorio'], farm: ['', 'Huerta', 'Invernadero', 'Granja vertical'] };
/** Units per worker and month, smoke, light per post and days to build, by level. */
export const MAKES = [0, 6, 9, 14], GROWS = [0, 14, 20, 30], SMOKE = [0, 1, 1.3, 0.15], DRAWS = [0, 0.5, 1, 1.5], DAYS = [0, 18, 35, 60];

// ---------------------------------------------------------------- Money
/** What a month of work is worth, by what the post asks for: no schooling, school, university. */
export const WAGE = [0, 20, 32, 50], WORKERS = 0.55;
export const TRADES = ['', 'Peones', 'Técnicos', 'Científicos'];
/** Each unit: in the shop, from who makes it, brought by caravan to a shop or to a home, and sold outside. */
export const PRICE = { food: { shop: 6, made: 3.5, bring: 4.5, van: 8, out: 3 }, goods: { shop: 12, made: 7, bring: 9, van: 15, out: 7.5 }, scrap: { shop: 0, made: 1.5, bring: 3, van: 0, out: 0 } };
export type Good = 'food' | 'goods';
/** What somebody uses in a month, by the level of their home. */
export const EATS = 1, USES = [0, 0.3, 0.75, 1.4];
/** People one shop worker looks after. */
export const SERVES = 20;
/** Scrap that goes into each thing a workshop makes. */
export const TAKES = 0.5;
export const START = 14000, TAX = 9, TAX_MAX = 20;
export const ROADS = [{ name: '', cost: 0, room: 1, step: 9 }, { name: 'Calle', cost: 6, room: 110, step: 4 }, { name: '', cost: 0, room: 1, step: 4 }, { name: 'Avenida', cost: 18, room: 400, step: 3 }, { name: 'Puente', cost: 40, room: 260, step: 4 }];
export const KEEP_ROAD = 0.2;
export const LOANS = [{ sum: 5000, rank: 0 }, { sum: 15000, rank: 2 }, { sum: 40000, rank: 3 }], INTEREST = 0.008, TERM = 48;

// ---------------------------------------------------------------- What the city puts
export type Dept = 'light' | 'health' | 'school' | 'safe' | 'fun' | 'roads';
export const DEPTS: Record<Dept, string> = { light: 'Luz, agua y basura', health: 'Salud', school: 'Escuelas', safe: 'Guardia y bomberos', fun: 'Parques y ocio', roads: 'Calles' };
export type ServiceId = 'hall' | 'turbine' | 'solar' | 'generator' | 'pump' | 'purifier' | 'recycler' | 'clinic' | 'hospital' | 'school' | 'college' | 'guard' | 'fire' | 'park' | 'square' | 'grove' | 'arena' | 'stop' | 'dock' | 'mother';
export type Care = 'health' | 'school' | 'safe' | 'fire' | 'fun';
export interface Service { name: string; text: string; group: 'Luz y agua' | 'Cuidar' | 'Vivir bien' | 'Comercio' | ''; w: number; h: number; cost: number; keep: number; jobs: number; tier: number; rank: number; dept: Dept; kw?: number; water?: number; waste?: number; clean?: number; care?: Care; reach?: number; serves?: number; smoke?: number; shore?: true }
const v = (s: Partial<Service> & Pick<Service, 'name' | 'text' | 'group' | 'w' | 'h' | 'cost' | 'keep' | 'dept'>): Service => ({ jobs: 0, tier: 1, rank: 0, ...s });
export const SERVICE: Record<ServiceId, Service> = {
  hall: v({ name: 'Ayuntamiento', text: 'Donde se cobra, se paga y se discute', group: '', w: 3, h: 3, cost: 0, keep: 20, jobs: 4, dept: 'roads' }),
  turbine: v({ name: 'Aerogenerador', text: '25 kW. Pequeño y sin humo', group: 'Luz y agua', w: 1, h: 1, cost: 450, keep: 8, dept: 'light', kw: 25 }),
  solar: v({ name: 'Placas solares', text: '70 kW. En invierno, la mitad', group: 'Luz y agua', w: 2, h: 2, cost: 1000, keep: 10, dept: 'light', kw: 70, rank: 1 }),
  generator: v({ name: 'Generador', text: '220 kW, con humo y combustible caro', group: 'Luz y agua', w: 2, h: 2, cost: 900, keep: 150, jobs: 2, dept: 'light', kw: 220, smoke: 3 }),
  pump: v({ name: 'Bomba de agua', text: 'Agua para 350 personas. Junto al río o el mar', group: 'Luz y agua', w: 2, h: 2, cost: 700, keep: 25, jobs: 2, dept: 'light', water: 350, shore: true }),
  purifier: v({ name: 'Depuradora', text: 'Limpia el agua de 500 personas. Menos enfermos', group: 'Luz y agua', w: 2, h: 2, cost: 1500, keep: 35, jobs: 3, dept: 'light', clean: 500, rank: 1 }),
  recycler: v({ name: 'Recicladora', text: 'Recoge la basura de 400 personas y la devuelve hecha chatarra', group: 'Luz y agua', w: 2, h: 2, cost: 1200, keep: 30, jobs: 6, dept: 'light', waste: 400, smoke: 0.4, rank: 1 }),
  clinic: v({ name: 'Clínica', text: 'Cuida a 400 personas', group: 'Cuidar', w: 2, h: 2, cost: 1400, keep: 40, jobs: 5, dept: 'health', care: 'health', reach: 30, serves: 400, rank: 1 }),
  school: v({ name: 'Escuela', text: 'De peones salen técnicos, que ganan más. Para 400 personas', group: 'Cuidar', w: 2, h: 2, cost: 1600, keep: 40, jobs: 6, dept: 'school', care: 'school', reach: 30, serves: 400, rank: 1 }),
  fire: v({ name: 'Bomberos', text: 'Llegan antes de que se queme la manzana', group: 'Cuidar', w: 2, h: 2, cost: 1300, keep: 35, jobs: 5, dept: 'safe', care: 'fire', reach: 38, serves: 900, rank: 1 }),
  guard: v({ name: 'Guardia', text: 'Menos robos y calles tranquilas', group: 'Cuidar', w: 2, h: 2, cost: 1300, keep: 35, jobs: 5, dept: 'safe', care: 'safe', reach: 34, serves: 700, rank: 2 }),
  hospital: v({ name: 'Hospital', text: 'Cuida a 2.500 personas de media ciudad', group: 'Cuidar', w: 3, h: 3, cost: 7000, keep: 160, jobs: 20, tier: 2, dept: 'health', care: 'health', reach: 70, serves: 2500, rank: 3 }),
  college: v({ name: 'Universidad', text: 'De técnicos salen científicos. Para 2.500 personas', group: 'Cuidar', w: 3, h: 3, cost: 9000, keep: 170, jobs: 20, tier: 2, dept: 'school', care: 'school', reach: 80, serves: 2500, rank: 3 }),
  park: v({ name: 'Jardín', text: 'Un respiro para los de al lado', group: 'Vivir bien', w: 1, h: 1, cost: 150, keep: 4, dept: 'fun', care: 'fun', reach: 9, serves: 120 }),
  grove: v({ name: 'Arboleda', text: 'Se come el humo y despierta la tierra muerta', group: 'Vivir bien', w: 2, h: 2, cost: 350, keep: 7, dept: 'fun', smoke: -1.6 }),
  square: v({ name: 'Plaza', text: 'Fuente, bancos y sitio para verse. Para 600 personas', group: 'Vivir bien', w: 2, h: 2, cost: 800, keep: 18, jobs: 1, dept: 'fun', care: 'fun', reach: 20, serves: 600, rank: 1 }),
  arena: v({ name: 'Anfiteatro', text: 'Música para media ciudad. Para 3.000 personas', group: 'Vivir bien', w: 3, h: 3, cost: 6000, keep: 110, jobs: 10, dept: 'fun', care: 'fun', reach: 60, serves: 3000, rank: 3 }),
  mother: v({ name: 'Árbol madre', text: 'Lo que dirá que aquí hubo gente que lo hizo bien', group: 'Vivir bien', w: 3, h: 3, cost: 25000, keep: 120, jobs: 6, dept: 'fun', care: 'fun', reach: 90, serves: 9000, smoke: -5, rank: 4 }),
  stop: v({ name: 'Parada de tranvía', text: 'Quita de la calle a la mitad de los que pasan cerca', group: 'Comercio', w: 1, h: 1, cost: 600, keep: 22, jobs: 1, dept: 'roads', rank: 2 }),
  dock: v({ name: 'Puerto', text: 'Fuera compran el doble de lo vuestro, y traer cosas cuesta menos', group: 'Comercio', w: 2, h: 2, cost: 3500, keep: 60, jobs: 8, dept: 'roads', shore: true, rank: 2 }),
};
export const SERVICES = Object.keys(SERVICE) as ServiceId[];
/** Light and water that a person uses in a month, whatever their home. */
export const KW = 0.22;

/** What the city becomes. Each step opens new things and brings a grant from those who watch from outside. */
export const RANKS = [
  { name: 'Campamento', people: 0, gift: 0 }, { name: 'Aldea', people: 80, gift: 3000 }, { name: 'Pueblo', people: 300, gift: 5000 },
  { name: 'Villa', people: 800, gift: 10000 }, { name: 'Ciudad', people: 2000, gift: 20000 }, { name: 'Capital', people: 5000, gift: 50000 },
];

// ---------------------------------------------------------------- General orders
export type LawId = 'ration' | 'school' | 'clean' | 'sort' | 'short' | 'open' | 'watch';
export const LAWS: Record<LawId, { name: string; good: string; bad: string; rank: number }> = {
  ration: { name: 'Ración garantizada', good: 'Nadie pasa hambre: paga la ciudad', bad: '8 por cada ración que falte', rank: 0 },
  open: { name: 'Puertas abiertas', good: 'Llega gente un 50 % más deprisa', bad: 'Más robos', rank: 0 },
  sort: { name: 'Reciclar todo', good: '40 % menos de basura', bad: '0,2 al mes por persona', rank: 1 },
  school: { name: 'Escuela obligatoria', good: 'Se aprende un 60 % más deprisa', bad: '8 % menos de manos', rank: 1 },
  clean: { name: 'Fábricas limpias', good: '45 % menos de humo', bad: 'Los talleres hacen un 12 % menos', rank: 2 },
  short: { name: 'Jornada corta', good: 'Todos bastante más contentos', bad: 'Se produce un 10 % menos', rank: 2 },
  watch: { name: 'Toque de queda', good: 'La mitad de robos', bad: 'Todos algo más tristes', rank: 2 },
};
/** What the council looks after first when it is left in charge. */
export const PLANS = { grow: { name: 'Crecer', text: 'Barrios nuevos en cuanto hay para pagarlos', save: 900 }, live: { name: 'Vivir bien', text: 'Primero escuelas, clínicas y parques', save: 1500 }, clean: { name: 'Aire limpio', text: 'Sin generadores, con arboledas', save: 1500 }, thrift: { name: 'Ahorrar', text: 'Solo lo imprescindible', save: 6000 } } as const;
export type Plan = keyof typeof PLANS;
