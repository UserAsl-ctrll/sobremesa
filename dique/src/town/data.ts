/** Every number of the city. To add a building: one entry in SERVICE and its drawing in render/blocks.ts. The menus come out on their own. */
export const N = 128, CHUNK = 16;
/** Ten ticks a second at 1x. An hour is fifteen seconds, a day six minutes, and everything that happens happens inside that day: nothing has a calendar of its own. */
export const HOUR = 150, DAY = 24 * HOUR, SEASON = 7, YEAR = 4 * SEASON;
export const SEASONS = ['primavera', 'verano', 'otoño', 'invierno'];

// ---------------------------------------------------------------- What there is in the store
export type Good = 'food' | 'wood' | 'scrap' | 'parts';
export const GOODS: Good[] = ['food', 'wood', 'scrap', 'parts'];
/** `pay`: what the store gives whoever brings one. `ask`: what it charges here. `out` and `in`: what a caravan pays and charges. */
export const GOOD: Record<Good, { name: string; one: string; color: string; pay: number; ask: number; out: number; in: number; from: string }> = {
  food: { name: 'Comida', one: 'comida', color: '#8CC152', pay: 2, ask: 2.2, out: 1.6, in: 4, from: 'La dan las huertas' },
  wood: { name: 'Madera', one: 'madera', color: '#B07A3A', pay: 0.5, ask: 1, out: 0.8, in: 2.2, from: 'La traen del bosque muerto' },
  scrap: { name: 'Chatarra', one: 'chatarra', color: '#9A6A5A', pay: 0.5, ask: 1, out: 0.6, in: 2, from: 'La sacan de las ruinas' },
  parts: { name: 'Piezas', one: 'piezas', color: '#5FA9B8', pay: 4, ask: 4.5, out: 7.5, in: 10, from: 'Las hacen los talleres con chatarra' },
};
export type Pile = Record<Good, number>;
export const pile = (food = 0, wood = 0, scrap = 0, parts = 0): Pile => ({ food, wood, scrap, parts });
/** What an hour of work for everybody is worth, what a shop charges for a day of food and what is put aside from every wage. */
export const WAGE = 1, SHOP = 3, TAX = 18, TAX_MAX = 40, START = { cash: 1800, pile: pile(150, 140, 70, 45) };
/** What fits in the town hall, what a store adds, and what a caravan can carry. */
export const ROOM = 220, SHELF = 400, VAN = 60;
/** What a caravan lends, and what is given back each day, with a tenth of it on top. */
export const LOAN = 1000, DEBT = 40;
/** What the town hall gives by itself: an old panel, in kW, and the well, in cubic metres a day. */
export const HALL = { kw: 4, water: 8 };

// ---------------------------------------------------------------- What people raise on their own where you let them
export type Zone = 'home' | 'shop' | 'work' | 'farm';
export const ZONES: Zone[] = ['home', 'farm', 'work', 'shop'];
export const ZONE: Record<Zone, { name: string; text: string; color: string }> = {
  home: { name: 'Viviendas', text: 'Cada familia levanta su casa', color: '#5FA845' },
  farm: { name: 'Huertas', text: 'Dan de comer. La tierra oscura rinde más', color: '#D9B92B' },
  work: { name: 'Talleres', text: 'Convierten chatarra en piezas', color: '#DB6E2B' },
  shop: { name: 'Mercado', text: 'Reparte la comida por el barrio', color: '#3F8FC4' },
};
export const NAMES: Record<Zone, string[]> = { home: ['', 'Cabaña', 'Casa', 'Torre jardín'], shop: ['', 'Puesto', 'Tienda', 'Galería'], work: ['', 'Desguace', 'Taller', 'Laboratorio'], farm: ['', 'Huerta', 'Invernadero', 'Granja vertical'] };
/** By level, for one tile and for four: beds in a home, posts elsewhere. */
export const BEDS = [[0, 3, 5, 9], [0, 8, 16, 30]], POSTS: Record<Exclude<Zone, 'home'>, number[][]> = { shop: [[0, 1, 1, 2], [0, 2, 3, 4]], work: [[0, 1, 2, 3], [0, 3, 5, 8]], farm: [[0, 1, 1, 1], [0, 3, 4, 5]] };
/** In a day's work, some six hours once the way and the loads are taken off, each worker: food from good land, parts, and the scrap each part takes. A shop worker looks after so many people. */
export const GROWS = [0, 6.5, 9.5, 15], MAKES = [0, 3.5, 5, 7.5], TAKES = [0, 1.5, 1.3, 1], SERVES = 26, SMOKE = [0, 1, 0.8, 0.1];
/** What each level takes to build, for one tile (four take three times as much), and the hours of work. */
export const RAISE: Record<Zone, { need: Pile; hours: number }[]> = {
  home: [{ need: pile(), hours: 0 }, { need: pile(0, 8, 4, 0), hours: 14 }, { need: pile(0, 16, 6, 4), hours: 34 }, { need: pile(0, 24, 10, 16), hours: 80 }],
  shop: [{ need: pile(), hours: 0 }, { need: pile(0, 6, 2, 0), hours: 10 }, { need: pile(0, 14, 4, 4), hours: 30 }, { need: pile(0, 20, 8, 14), hours: 70 }],
  work: [{ need: pile(), hours: 0 }, { need: pile(0, 6, 8, 0), hours: 16 }, { need: pile(0, 12, 14, 6), hours: 40 }, { need: pile(0, 16, 10, 20), hours: 90 }],
  farm: [{ need: pile(), hours: 0 }, { need: pile(0, 3, 0, 0), hours: 5 }, { need: pile(0, 6, 6, 4), hours: 16 }, { need: pile(0, 10, 8, 14), hours: 40 }],
};
export const PLOT = 1, ROADS = [{ name: '', cost: 0 }, { name: 'Calle', cost: 2 }, { name: '', cost: 0 }, { name: 'Paseo', cost: 6 }, { name: 'Puente', cost: 14 }];

// ---------------------------------------------------------------- Four ways of seeing it
export type Fac = 0 | 1 | 2 | 3;
export const FACS: Fac[] = [0, 1, 2, 3];
/** Two questions make four sides: machines or hands, and people or land first. Neighbours share one answer; opposites share none. */
export const FAC = [
  { id: 'huerta', name: 'La Huerta', of: 'de la Huerta', color: '#7DB93A', believes: 'Nadie paga por comer. Todo se decide hablando', flaw: 'Tarda en decidir y no quiere oír hablar de racionar' },
  { id: 'fragua', name: 'La Fragua', of: 'de la Fragua', color: '#EE7A28', believes: 'La dignidad sale del oficio. Hay que levantar esto ya', flaw: 'Humo, árboles cortados y «solo esta colina»' },
  { id: 'raiz', name: 'La Raíz', of: 'de la Raíz', color: '#C2456B', believes: 'La tierra pone el límite. Ya tuvimos nuestro turno', flaw: 'Cerraría la puerta a quien llega' },
  { id: 'red', name: 'La Red', of: 'de la Red', color: '#4F86E0', believes: 'Medir, planear y repartir. Se cayó todo por no saber', flaw: 'Lo quiere tener todo contado, también a ti' },
];
/** From -2, hates it, to 2, dreams of it: huerta, fragua, raíz, red. */
export type Views = [number, number, number, number];

// ---------------------------------------------------------------- What the city puts
export type Sector = 'food' | 'make' | 'shop' | 'care' | 'build' | 'gather' | 'land';
export const SECTORS: Record<Sector, { name: string; text: string; color: string }> = {
  food: { name: 'Huertas', text: 'Cultivar la comida', color: '#8CC152' }, gather: { name: 'Recogida', text: 'Traer madera y chatarra', color: '#9A6A5A' }, build: { name: 'Obras', text: 'Llevar material y construir', color: '#E8A02A' },
  make: { name: 'Talleres', text: 'Hacer piezas', color: '#5FA9B8' }, shop: { name: 'Mercado', text: 'Repartir la comida', color: '#3F8FC4' }, care: { name: 'Cuidados', text: 'Salud, escuela, cocina y máquinas', color: '#D9587A' }, land: { name: 'Tierra', text: 'Curar el suelo muerto y plantar', color: '#4E9A48' },
};
export const SECTOR_IDS = Object.keys(SECTORS) as Sector[];
export type Care = 'health' | 'school' | 'fun';
export type ServiceId = 'hall' | 'store' | 'solar' | 'turbine' | 'wheel' | 'digester' | 'battery' | 'pump' | 'cistern' | 'reeds' | 'clinic' | 'school' | 'kitchen' | 'repair' | 'square' | 'arena' | 'park' | 'grove' | 'nursery' | 'dock' | 'mother';
export interface Service { name: string; text: string; group: Group; w: number; h: number; need: Pile; hours: number; jobs: number; rank: number; views: Views; kw?: number; bank?: number; water?: number; tank?: number; clean?: number; care?: Care; reach?: number; serves?: number; smoke?: number; shore?: true; open?: true }
export type Group = 'Energía' | 'Agua' | 'Cuidar' | 'Encuentro' | 'Tierra' | '';
export const GROUPS: Group[] = ['Energía', 'Agua', 'Cuidar', 'Encuentro', 'Tierra'];
const v = (s: Partial<Service> & Pick<Service, 'name' | 'text' | 'group' | 'w' | 'h' | 'need' | 'hours' | 'views'>): Service => ({ jobs: 0, rank: 0, ...s });
/** Power in kW, storage in kWh, water in cubic metres a day. The sizes are those of a real village: see README. */
export const SERVICE: Record<ServiceId, Service> = {
  hall: v({ name: 'Casa común', text: 'Aquí se guarda, se reparte y se discute', group: '', w: 3, h: 3, need: pile(), hours: 0, views: [0, 0, 0, 0] }),
  solar: v({ name: 'Placas solares', text: 'Mucha luz a mediodía, nada de noche. En invierno, la mitad', group: 'Energía', w: 2, h: 2, need: pile(0, 4, 10, 14), hours: 40, kw: 40, views: [0, 1, 0, 2] }),
  turbine: v({ name: 'Aerogenerador', text: 'Trabaja también de noche, si sopla', group: 'Energía', w: 1, h: 1, need: pile(0, 4, 8, 8), hours: 26, kw: 12, views: [0, 1, -1, 1] }),
  battery: v({ name: 'Baterías', text: 'Guardan 200 kWh del mediodía para la noche', group: 'Energía', w: 1, h: 1, need: pile(0, 0, 10, 12), hours: 24, bank: 200, views: [0, 1, -1, 2] }),
  wheel: v({ name: 'Noria', text: 'El río da 9 kW día y noche. Con sequía, la mitad', group: 'Energía', w: 2, h: 2, need: pile(0, 26, 8, 6), hours: 60, kw: 9, shore: true, views: [1, 1, 0, 1] }),
  digester: v({ name: 'Biodigestor', text: 'Hace gas y abono con las sobras. Da 6 kW fijos', group: 'Energía', w: 2, h: 2, need: pile(0, 6, 16, 10), hours: 56, kw: 6, jobs: 1, rank: 1, views: [1, 1, 1, 1] }),
  pump: v({ name: 'Bomba del río', text: '18 m³ al día, para unas 150 personas y sus huertas', group: 'Agua', w: 2, h: 2, need: pile(0, 8, 10, 8), hours: 36, water: 18, shore: true, views: [1, 1, -1, 1] }),
  cistern: v({ name: 'Aljibe', text: 'Recoge la lluvia y guarda 60 m³ para cuando no llueva', group: 'Agua', w: 2, h: 2, need: pile(0, 10, 14, 2), hours: 50, tank: 60, views: [2, 0, 2, 0] }),
  reeds: v({ name: 'Filtro de juncos', text: 'Las raíces limpian el agua sucia de 120 personas. Menos enfermos', group: 'Agua', w: 2, h: 2, need: pile(0, 8, 6, 1), hours: 44, clean: 120, jobs: 1, rank: 1, open: true, views: [1, -1, 2, 1] }),
  clinic: v({ name: 'Consultorio', text: 'Quien enferma se cura antes', group: 'Cuidar', w: 2, h: 2, need: pile(0, 22, 8, 10), hours: 80, jobs: 2, rank: 1, care: 'health', reach: 24, serves: 120, views: [1, 0, 0, 1] }),
  school: v({ name: 'Escuela', text: 'Quien aprende hace mejor su oficio y mejora su casa', group: 'Cuidar', w: 2, h: 2, need: pile(0, 26, 6, 6), hours: 90, jobs: 2, rank: 1, care: 'school', reach: 26, serves: 120, views: [1, 0, 0, 2] }),
  kitchen: v({ name: 'Comedor común', text: 'Cena para 60: gasta un 20 % menos de comida y ahí se hacen amigos', group: 'Cuidar', w: 2, h: 2, need: pile(0, 18, 6, 3), hours: 56, jobs: 2, care: 'fun', reach: 16, serves: 60, views: [2, 0, 0, -1] }),
  repair: v({ name: 'Casa de arreglos', text: 'Las obras gastan un 15 % menos y la basura de 60 vecinos vuelve a ser chatarra', group: 'Cuidar', w: 2, h: 2, need: pile(0, 12, 16, 6), hours: 60, jobs: 2, rank: 1, views: [1, 2, 1, 0] }),
  store: v({ name: 'Almacén', text: 'Caben 400 más de cada cosa', group: 'Cuidar', w: 2, h: 2, need: pile(0, 24, 8, 0), hours: 44, views: [0, 1, 0, 1] }),
  square: v({ name: 'Plaza', text: 'Fuente, bancos y sitio para verse al salir del trabajo', group: 'Encuentro', w: 2, h: 2, need: pile(0, 8, 10, 0), hours: 36, care: 'fun', reach: 16, serves: 90, open: true, views: [2, 0, 0, 0] }),
  arena: v({ name: 'Corro de asambleas', text: 'Música y votaciones. Aquí se escucha: cuesta menos sacar una ley', group: 'Encuentro', w: 3, h: 3, need: pile(0, 50, 30, 10), hours: 190, rank: 2, care: 'fun', reach: 34, serves: 320, open: true, views: [2, 0, 1, 1] }),
  dock: v({ name: 'Embarcadero', text: 'La caravana viene cada dos días en vez de cada cuatro', group: 'Encuentro', w: 2, h: 2, need: pile(0, 40, 14, 10), hours: 110, shore: true, rank: 2, views: [0, 2, -1, 1] }),
  park: v({ name: 'Jardín', text: 'Un respiro para los de al lado', group: 'Tierra', w: 1, h: 1, need: pile(0, 3, 0, 0), hours: 8, care: 'fun', reach: 8, serves: 25, open: true, views: [1, -1, 1, 0] }),
  grove: v({ name: 'Bosque denso', text: 'Muchas especies juntas: se come el humo y despierta la tierra de alrededor', group: 'Tierra', w: 2, h: 2, need: pile(0, 4, 0, 0), hours: 28, smoke: -1.6, open: true, views: [1, -1, 2, 0] }),
  nursery: v({ name: 'Vivero', text: 'De aquí salen los plantones: quien trabaja la tierra cura el doble', group: 'Tierra', w: 2, h: 2, need: pile(0, 14, 4, 2), hours: 40, jobs: 1, open: true, views: [1, -1, 2, 0] }),
  mother: v({ name: 'Árbol madre', text: 'Lo que dirá que aquí hubo gente que lo hizo bien', group: 'Tierra', w: 3, h: 3, need: pile(200, 120, 60, 90), hours: 480, rank: 4, care: 'fun', reach: 60, serves: 2000, smoke: -5, open: true, views: [2, 1, 2, 1] }),
};
export const SERVICES = Object.keys(SERVICE) as ServiceId[];
/** What a person uses: kW on average, by the level of the home, and cubic metres of water a day. What a field drinks each day, by level. */
export const KW = [0.12, 0.15, 0.22, 0.3], WATER = 0.05, DRINKS = [0, 1.2, 0.7, 0.5], DRAWS = [0, 0.8, 1.6, 2.4];
/** Beber y cocinar va antes que todo: por mucha sed que pase el valle, a las casas nunca les falta esta parte de su agua. Lo que se elige reparte el resto. */
export const DRINK = 0.65;

export const RANKS = [
  { name: 'Campamento', people: 0, gift: 0 }, { name: 'Aldea', people: 36, gift: 300 }, { name: 'Pueblo', people: 90, gift: 600 }, { name: 'Villa', people: 200, gift: 1200 }, { name: 'Ciudad', people: 420, gift: 3000 },
];

// ---------------------------------------------------------------- What is voted
export type LawId = 'ration' | 'open' | 'short' | 'shift' | 'meter' | 'half' | 'clean' | 'learn';
export const LAWS: Record<LawId, { name: string; good: string; bad: string; rank: number; views: Views }> = {
  ration: { name: 'Mesa para todos', good: 'La comida no se paga: la pone la caja común', bad: 'La caja paga la cena de cada vecino', rank: 0, views: [2, -2, 0, -1] },
  open: { name: 'Puertas abiertas', good: 'Llega el doble de gente', bad: 'Vienen con menos y hay que darles casa', rank: 0, views: [2, 1, -2, -1] },
  short: { name: 'Jornada de seis horas', good: 'Todos más contentos y con más tardes', bad: 'Se hace una cuarta parte menos', rank: 0, views: [2, -2, 1, -1] },
  shift: { name: 'Jornada de diez horas', good: 'Se hace una cuarta parte más', bad: 'Cansancio, menos tardes y más enfermos', rank: 0, views: [-2, 2, -1, 1] },
  meter: { name: 'Contadores', good: 'Se gasta un 25 % menos de luz y agua', bad: 'A nadie le gusta que le cuenten las duchas', rank: 1, views: [-2, 0, 1, 2] },
  half: { name: 'La mitad salvaje', good: 'No se corta un árbol vivo y el valle revive el doble de rápido', bad: 'No se construye donde ya crece la vida', rank: 1, views: [1, -2, 2, 0] },
  clean: { name: 'Talleres sin humo', good: 'El humo baja a menos de la mitad', bad: 'Los talleres hacen un 12 % menos', rank: 1, views: [1, -2, 2, 1] },
  learn: { name: 'Escuela de noche', good: 'También aprenden los mayores', bad: 'Una hora menos de tarde libre', rank: 2, views: [0, 1, 0, 2] },
};
export const LAW_IDS = Object.keys(LAWS) as LawId[];

const ONE: Partial<Record<ServiceId, string>> = { hall: 'la Casa común', solar: 'unas placas solares', battery: 'unas baterías', wheel: 'una noria', pump: 'una bomba del río', school: 'una escuela', repair: 'una casa de arreglos', square: 'una plaza', mother: 'el Árbol madre' };
/** "Una escuela", "un aljibe": how it is said in the middle of a sentence. */
export const one = (id: ServiceId) => ONE[id] ?? `un ${SERVICE[id].name.toLowerCase()}`;
