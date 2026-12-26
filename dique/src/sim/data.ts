/** All the numbers of the game. To add a building: one entry in KIND, and its look in render/models.ts. */
export const N = 128, CHUNK = 16;
/** 10 ticks are one second at 1x. A day is two minutes. */
export const DAY = 1200, SEASON_DAYS = 6;

export const RES = ['scrap', 'stone', 'biomass', 'rawWater', 'ore', 'conductors', 'concrete', 'water', 'cells', 'biofuel', 'rations', 'meals', 'parts', 'medkits', 'ammo', 'sludge', 'tainted', 'cores'] as const;
export type Res = (typeof RES)[number];
export type Bag = Partial<Record<Res, number>>;

export const RES_INFO: Record<Res, { name: string; price: number; color: string }> = {
  scrap: { name: 'Chatarra', price: 1, color: '#8D7F73' },
  stone: { name: 'Piedra', price: 1, color: '#A7A9A6' },
  biomass: { name: 'Biomasa', price: 1.5, color: '#6FA35A' },
  rawWater: { name: 'Agua cruda', price: 0.3, color: '#4F8C96' },
  ore: { name: 'Mineral', price: 2, color: '#B07A4A' },
  conductors: { name: 'Conductores', price: 3, color: '#D08A3C' },
  concrete: { name: 'Hormigón', price: 3, color: '#C9C8C1' },
  water: { name: 'Agua limpia', price: 1.2, color: '#7CC4D8' },
  cells: { name: 'Células solares', price: 14, color: '#3E6FB0' },
  biofuel: { name: 'Biocombustible', price: 4, color: '#C4B23A' },
  rations: { name: 'Raciones', price: 1.5, color: '#9A8F63' },
  meals: { name: 'Comidas', price: 3, color: '#E0A85A' },
  parts: { name: 'Piezas', price: 6, color: '#7E8794' },
  medkits: { name: 'Botiquines', price: 8, color: '#D8545A' },
  ammo: { name: 'Munición', price: 4, color: '#B5653A' },
  sludge: { name: 'Lodo', price: 0, color: '#5E5A3C' },
  tainted: { name: 'Biomasa contaminada', price: 0, color: '#9BB03A' },
  cores: { name: 'Núcleos de sifón', price: 20, color: '#B9A6FF' },
};

export const SEASONS = [
  { name: 'Primavera', solar: 0.85, wind: 0.9, water: 1, rain: 8, growth: 1.2, mud: 1.5, cold: 0 },
  { name: 'Verano', solar: 1.15, wind: 0.5, water: 0.55, rain: 0, growth: 1, mud: 1, cold: 0 },
  { name: 'Otoño', solar: 0.7, wind: 1.15, water: 1, rain: 10, growth: 1.05, mud: 1.6, cold: 0.4 },
  { name: 'Invierno', solar: 0.42, wind: 1.2, water: 0.9, rain: 6, growth: 0.45, mud: 1.2, cold: 1 },
] as const;

export interface Recipe { in: Bag; out: Bag; ticks: number }
export type Kind = 'command' | 'mill' | 'habitat' | 'pump' | 'purifier' | 'greenhouse' | 'bakery' | 'cistern' | 'depot' | 'market' | 'clinic' | 'solar' | 'turbine' | 'battery' | 'generator' | 'quarry' | 'scrapyard' | 'mixer' | 'cellfab' | 'foundry' | 'digester' | 'armory' | 'warehouse' | 'dock' | 'tower' | 'pile' | TownKind | RigKind;
/** Villages on the islands to the east. They are drawn and touched like a building, but nobody here builds, mends or attacks them. */
/** From here to the east, everything belongs to others. */
export const ABROAD = 100;
export type RigKind = 'platform';
export type TownKind = 'wreck' | 'lighthouse' | 'fishery';
export interface KindDef {
  name: string; text: string; w: number; h: number; cost: Bag; group: 'Agua y comida' | 'Energía' | 'Industria' | 'Vida' | 'Defensa' | '';
  slots: number; power: number; recipes?: Recipe[]; sells?: Res[]; business?: boolean; store?: number; beds?: number; gen?: number; signal: number;
  /** Where it can go: next to water, by the canal, on rock or on ruins. */
  needs?: 'water' | 'canal' | 'rock' | 'ruins';
  /** It belongs to someone else. */
  away?: true;
}
const k = (d: Partial<KindDef> & Pick<KindDef, 'name' | 'text' | 'w' | 'h' | 'cost' | 'group'>): KindDef => ({ slots: 0, power: 0, signal: 1, ...d });

export const KIND: Record<Kind, KindDef> = {
  command: k({ name: 'Casa común', text: 'La caja y el almacén de todo el mundo', w: 3, h: 3, cost: { concrete: 60 }, group: '', power: 1, store: 240, signal: 2 }),
  habitat: k({ name: 'Viviendas', text: 'Seis camas. En invierno gastan más luz', w: 2, h: 2, cost: { concrete: 14 }, group: 'Vida', power: 0.6, beds: 6 }),
  pump: k({ name: 'Bomba', text: 'Saca agua del canal y da presión a las tuberías', w: 2, h: 2, cost: { concrete: 8, parts: 4 }, group: 'Agua y comida', slots: 1, power: 3, recipes: [{ in: {}, out: { rawWater: 6 }, ticks: 30 }], needs: 'water', signal: 2 }),
  purifier: k({ name: 'Depuradora', text: 'Limpia el agua. Deja lodo', w: 2, h: 2, cost: { concrete: 10, parts: 4 }, group: 'Agua y comida', slots: 1, power: 3, recipes: [{ in: { rawWater: 5 }, out: { water: 5, sludge: 1 }, ticks: 40 }] }),
  greenhouse: k({ name: 'Invernadero', text: 'Biomasa a partir de agua cruda. Depende de la estación', w: 3, h: 2, cost: { concrete: 10, scrap: 6 }, group: 'Agua y comida', slots: 1, power: 1, recipes: [{ in: { rawWater: 2 }, out: { biomass: 4 }, ticks: 50 }] }),
  bakery: k({ name: 'Cocina', text: 'Comidas de verdad. Sin luz o sin agua, saca raciones', w: 2, h: 2, cost: { concrete: 10, parts: 2 }, group: 'Agua y comida', slots: 2, power: 3, recipes: [{ in: { biomass: 4, water: 2 }, out: { meals: 4 }, ticks: 55 }, { in: { biomass: 5 }, out: { rations: 4 }, ticks: 55 }], sells: ['meals', 'rations'], business: true }),
  depot: k({ name: 'Fuente', text: 'Vende agua limpia', w: 2, h: 2, cost: { concrete: 8 }, group: 'Agua y comida', slots: 0, power: 0.5, sells: ['water'], business: true }),
  cistern: k({ name: 'Depósito de agua', text: 'Guarda agua limpia y recoge la lluvia. Fuera del muro guarda también comida', w: 2, h: 2, cost: { concrete: 12, scrap: 4 }, group: 'Agua y comida', signal: 0.5 }),
  market: k({ name: 'Mercado', text: 'Agua, comidas y raciones en un solo sitio', w: 3, h: 2, cost: { concrete: 12, scrap: 6 }, group: 'Vida', slots: 1, power: 1, sells: ['meals', 'rations', 'water'], business: true, signal: 2 }),
  clinic: k({ name: 'Clínica', text: 'Prepara botiquines y cura', w: 2, h: 2, cost: { concrete: 12, parts: 3 }, group: 'Vida', slots: 1, power: 2, recipes: [{ in: { biomass: 2, water: 1 }, out: { medkits: 1 }, ticks: 140 }], sells: ['medkits'], business: true }),
  solar: k({ name: 'Placas solares', text: 'Hasta 7 kW a mediodía. Se gastan con el tiempo', w: 2, h: 2, cost: { cells: 2, concrete: 3 }, group: 'Energía', gen: 7, signal: 0.5 }),
  turbine: k({ name: 'Aerogenerador', text: 'Hasta 4 kW, según el viento', w: 1, h: 1, cost: { parts: 4, concrete: 3 }, group: 'Energía', gen: 4, signal: 1.5 }),
  mill: k({ name: 'Noria', text: 'Hasta 9 kW, día y noche, según el agua que pase. Dos en el mismo tramo se la reparten', w: 1, h: 2, cost: { parts: 5, concrete: 4 }, group: 'Energía', gen: 9, needs: 'canal', signal: 0.5 }),
  battery: k({ name: 'Batería', text: 'Guarda la luz del día para la noche', w: 1, h: 1, cost: { conductors: 6, parts: 2 }, group: 'Energía', signal: 0.5 }),
  generator: k({ name: 'Generador', text: '12 kW quemando biocombustible. Solo cuando falta luz', w: 2, h: 2, cost: { concrete: 6, parts: 6 }, group: 'Energía', gen: 12, recipes: [{ in: { biofuel: 1 }, out: {}, ticks: 60 }], signal: 4 }),
  quarry: k({ name: 'Cantera', text: 'Piedra y algo de mineral', w: 2, h: 2, cost: { scrap: 14 }, group: 'Industria', slots: 2, power: 1, recipes: [{ in: {}, out: { stone: 3, ore: 1 }, ticks: 60 }], needs: 'rock', signal: 3 }),
  scrapyard: k({ name: 'Desguace', text: 'Chatarra y conductores de las ruinas', w: 2, h: 2, cost: { stone: 8 }, group: 'Industria', slots: 2, power: 1, recipes: [{ in: {}, out: { scrap: 3, conductors: 1 }, ticks: 60 }], needs: 'ruins', signal: 3 }),
  mixer: k({ name: 'Hormigonera', text: 'Chatarra y piedra, hechas hormigón', w: 2, h: 2, cost: { scrap: 10, stone: 10 }, group: 'Industria', slots: 1, power: 4, recipes: [{ in: { scrap: 2, stone: 2 }, out: { concrete: 4 }, ticks: 60 }], signal: 3 }),
  foundry: k({ name: 'Taller de piezas', text: 'Piezas para reparar y mejorar', w: 2, h: 2, cost: { concrete: 12 }, group: 'Industria', slots: 1, power: 4, recipes: [{ in: { scrap: 2, ore: 1 }, out: { parts: 2 }, ticks: 80 }], business: true, signal: 3 }),
  cellfab: k({ name: 'Fábrica de células', text: 'Para levantar placas y arreglar las gastadas', w: 2, h: 2, cost: { concrete: 14, parts: 6 }, group: 'Industria', slots: 1, power: 5, recipes: [{ in: { ore: 2, conductors: 2 }, out: { cells: 1 }, ticks: 110 }], signal: 2 }),
  digester: k({ name: 'Digestor', text: 'Hace combustible con lodo y biomasa, y limpia la biomasa contaminada', w: 2, h: 2, cost: { concrete: 10, parts: 2 }, group: 'Industria', slots: 1, power: 1, recipes: [{ in: { sludge: 2, biomass: 2 }, out: { biofuel: 2 }, ticks: 80 }, { in: { tainted: 3 }, out: { biomass: 3, biofuel: 1 }, ticks: 80 }], signal: 2 }),
  armory: k({ name: 'Armería', text: 'Munición para las torres', w: 2, h: 2, cost: { concrete: 12, parts: 4 }, group: 'Defensa', slots: 1, power: 2, recipes: [{ in: { parts: 1, scrap: 1 }, out: { ammo: 6 }, ticks: 90 }], business: true, signal: 2 }),
  warehouse: k({ name: 'Almacén', text: 'Guarda lo que sobra, cerca de donde hace falta', w: 3, h: 2, cost: { concrete: 12 }, group: 'Industria', store: 320 }),
  dock: k({ name: 'Muelle', text: 'Donde cargan y descargan las barcazas', w: 2, h: 2, cost: { concrete: 10, scrap: 6 }, group: 'Industria', store: 200, needs: 'water' }),
  tower: k({ name: 'Torre', text: 'Dispara a siete casillas. Gasta munición', w: 1, h: 1, cost: { concrete: 8, parts: 2 }, group: 'Defensa', power: 0.5, signal: 0.5 }),
  pile: k({ name: 'Montón', text: 'Material suelto. Se recoge solo', w: 1, h: 1, cost: {}, group: '' }),
  wreck: k({ name: 'Varadero', text: 'Viven en un carguero encallado y lo desguazan para vender lo que sale', w: 5, h: 2, cost: {}, group: '', signal: 0, away: true }),
  lighthouse: k({ name: 'Farallón', text: 'Cuidan el último faro encendido y hacen placas con lo que trae el mar', w: 3, h: 3, cost: {}, group: '', signal: 0, away: true }),
  fishery: k({ name: 'Almadraba', text: 'Casas sobre pilotes, redes y ahumaderos. Les sobra pescado', w: 4, h: 3, cost: {}, group: '', signal: 0, away: true }),
  platform: k({ name: 'Meridiano', text: 'Una torre blanca en mitad del mar. Las luces no se apagan nunca', w: 4, h: 4, cost: {}, group: '', signal: 0, away: true }),
};

const MALE = /^(invernadero|aerogenerador|digestor|mercado|taller|desguace|almacén|muelle|generador|depósito)/;
export const male = (k: Kind) => MALE.test(KIND[k].name.toLowerCase());
/** «la bomba», «el taller de piezas», «las viviendas». */
export const the = (k: Kind) => { const n = KIND[k].name.toLowerCase(); return `${/^(viviendas|placas)/.test(n) ? 'las' : male(k) ? 'el' : 'la'} ${n}`; };

/** One thing a village may ask for in a hurry, and what happens if it does not get there. */
interface Plea { res: Res; n: number; voice: string; from: string; sick?: true }
interface TownInfo { x: number; y: number; /** What it can give and what it uses up in a day. */ gives: Bag; wants: Bag; pleas: Plea[]; /** What a friend does. */ friend: string; /** What it sends when you need it. */ aid?: Bag }
/** To add a village: one entry here, its KIND, and its look in render/models.ts. */
export const TOWNS: Record<TownKind, TownInfo> = {
  wreck: {
    x: 106, y: 66, gives: { scrap: 26, parts: 5 }, wants: { water: 18, biomass: 14, medkits: 1 }, friend: 'Si te rompen el muro, mandan piezas y chatarra', aid: { parts: 8, scrap: 14 },
    pleas: [{ res: 'water', n: 24, voice: 'Se ha roto la desaladora. Bebemos lo que gotea del casco', from: 'de la sed' }, { res: 'medkits', n: 3, voice: 'Una plancha se ha venido abajo con cuatro debajo', from: 'del derrumbe', sick: true }],
  },
  lighthouse: {
    x: 109, y: 34, gives: { cells: 1.6, conductors: 8 }, wants: { meals: 9, water: 10, concrete: 5 }, friend: 'Desde arriba lo ven todo: avisan de por dónde vendrá la próxima intrusión',
    pleas: [{ res: 'meals', n: 16, voice: 'Tres semanas de mala mar. Quedan dos sacos y somos muchos', from: 'del hambre' }, { res: 'concrete', n: 18, voice: 'El mar se come la roca. Si cae el faro, cae todo', from: 'del mar' }],
  },
  fishery: {
    x: 108, y: 99, gives: { meals: 16, biomass: 14 }, wants: { parts: 4, scrap: 16, concrete: 6, medkits: 1 }, friend: 'Si os quedáis sin comida, mandan una barca con lo que tengan', aid: { meals: 26 },
    pleas: [{ res: 'medkits', n: 3, voice: 'Empezó con una tos. Ya son nueve casas cerradas', from: 'de la fiebre', sick: true }, { res: 'parts', n: 8, voice: 'Los motores no arrancan y las redes siguen ahí fuera', from: 'del hambre' }],
  },
};
/** What always stays at home, however much another village may want it. Water and meals are counted in days. */
export const KEEP: Bag = { water: 1, meals: 1, biomass: 24, concrete: 16, medkits: 3, parts: 10, scrap: 16 };
/** The trust that turns a village into a friend. */
export const FRIEND = 65;

/** What a barge can carry, and what the first one brings from the quarry. Raw water goes by pipe. */
export const GOODS: Res[] = RES.filter((r) => r !== 'rawWater'), BASIC: Res[] = ['stone', 'ore', 'scrap', 'conductors', 'biomass'];

/** What people die of. The first that fits is the one that counts. */
export const CAUSES = { thirst: 'de sed', hunger: 'de hambre', fever: 'de fiebre', cold: 'de frío', blow: 'por un golpe' } as const;
export type Cause = keyof typeof CAUSES;

/** Water, food and health. At the same priority they get hands and light before anything else, and nobody strikes there. */
export const VITAL: Kind[] = ['pump', 'purifier', 'greenhouse', 'bakery', 'clinic'];

/** T0 to T4. The first four are ordered by hand; T4 also needs the green to have grown. */
export const TIERS = [
  { name: 'Plano', eff: 0, text: 'Faltan material y manos' },
  { name: 'Estructura', eff: 0.6, text: 'Funciona a medias' },
  { name: 'En marcha', eff: 1, text: 'Todo conectado' },
  { name: 'Solarpunk', eff: 1.25, text: 'Placas en el tejado: gasta menos luz' },
  { name: 'Vergel', eff: 1.5, text: 'Aguanta más y anima. Hay que podarlo' },
] as const;
export const UPGRADE: Bag[] = [{}, {}, { parts: 3 }, { cells: 1, parts: 2 }, { biomass: 10, parts: 2 }];

export const ROADS = [
  { name: 'Campo', cost: 2.2, speed: 0.11, res: 0 },
  { name: 'Camino', cost: 1.1, speed: 0.18, res: 0 },
  { name: 'Calzada', cost: 0.8, speed: 0.22, res: 1 },
  { name: 'Avenida', cost: 0.55, speed: 0.3, res: 2 },
  { name: 'Puente', cost: 0.8, speed: 0.22, res: 3 },
  { name: 'Escalera', cost: 1.6, speed: 0.1, res: 2 },
] as const;
export const WALLS = [
  { name: '', hp: 0, cost: {} as Bag },
  { name: 'Barrera de chatarra', hp: 90, cost: { scrap: 2 } as Bag },
  { name: 'Muro de hormigón', hp: 220, cost: { concrete: 2 } as Bag },
  { name: 'Bastión verde', hp: 420, cost: { concrete: 4 } as Bag },
] as const;
export const GATES = ['Abierta', 'Inspección', 'Toque de queda', 'Cerrada', 'Tapiada'] as const;

export const ZONES = [
  { name: 'Sin barrio', color: '' }, { name: 'Vivienda', color: '#EAEAE6' }, { name: 'Industria', color: '#E85D1A' }, { name: 'Huerta', color: '#6FA35A' }, { name: 'Mercado', color: '#F2A900' },
  { name: 'Logística', color: '#7CC4D8' }, { name: 'Cuarentena', color: '#B05AC4' }, { name: 'Perímetro', color: '#D8545A' },
] as const;

/** What people remember. `w` is how much it hurts (or helps, when negative) and `half` how many days it takes to halve. */
export const MEMORY = {
  priceShock: { text: 'Pagó de más', w: 6, half: 2 },
  stockout: { text: 'Fue a comprar y no quedaba', w: 7, half: 2 },
  blackout: { text: 'Pasó horas sin luz en casa', w: 5, half: 2 },
  curfew: { text: 'No le dejaron salir', w: 7, half: 6 },
  breach: { text: 'Vio caer el muro', w: 11, half: 4 },
  wage: { text: 'No cobró', w: 9, half: 3 },
  flood: { text: 'Se le inundó la casa', w: 9, half: 4 },
  death: { text: 'Murió alguien cerca', w: 10, half: 5 },
  place: { text: 'Vive donde murió mucha gente', w: 3, half: 2 },
  mourned: { text: 'Los suyos tienen un recuerdo', w: -9, half: 4 },
  buried: { text: 'Taparon a sus muertos', w: 9, half: 5 },
  hunger: { text: 'Pasó hambre o sed', w: 12, half: 3 },
  homeless: { text: 'Durmió al raso', w: 6, half: 2 },
  ration: { text: 'Comió raciones', w: 2, half: 1 },
  meal: { text: 'Comió bien', w: -2, half: 1 },
  garden: { text: 'Vive en un vergel', w: -4, half: 2 },
  square: { text: 'Pasó la tarde de tertulia', w: -4, half: 2 },
  heard: { text: 'Se le escuchó', w: -16, half: 2 },
  held: { text: 'El muro aguantó', w: -9, half: 3 },
  named: { text: 'Su nombre está en el muro', w: -8, half: 5 },
  learnt: { text: 'Le enseñaron a defenderse', w: -3, half: 3 },
  made: { text: 'Le obligaron a subir al muro', w: 14, half: 5 },
  kept: { text: 'Cumpliste lo que pidió', w: -14, half: 4 },
  passed: { text: 'Pidió algo y le dieron largas', w: 6, half: 2 },
  broken: { text: 'Le prometiste algo y no cumpliste', w: 13, half: 5 },
  welcome: { text: 'Abriste la puerta a quien huía', w: -6, half: 3 },
  robbed: { text: 'Se llevaron la carga', w: 3, half: 2 },
  escort: { text: 'La escolta volvió', w: -7, half: 3 },
  turned: { text: 'Dejaste a gente en el mar', w: 7, half: 3 },
  lawBad: { text: 'Le impusieron una ley que no quiere', w: 6, half: 3 },
  lawGood: { text: 'Salió la ley que quería', w: -6, half: 3 },
  green: { text: 'Vio volver el verde', w: -8, half: 4 },
  sold: { text: 'Vendiste el valle', w: 14, half: 6 },
  command: { text: 'Vive bajo mando de emergencia', w: 5, half: 6 },
} as const;
export type MemoryKind = keyof typeof MEMORY;

/** Who gathers, and around what. Those who remember the same things end up under the same flag. `asks` go in order: the first one still open is what they want. */
export type AskId = 'ration' | 'water' | 'food' | 'near' | 'aid' | 'cap' | 'till' | 'wage' | 'power' | 'gaps' | 'mend' | 'guard' | 'curfew' | 'force' | 'beds' | 'clean' | 'kits' | 'dam' | 'repeal' | 'civil' | 'stone';
interface TopicInfo { name: string; color: string; kinds: MemoryKind[]; asks: AskId[]; near: Kind[]; voice: string }
export const TOPICS = {
  food: { name: 'Los de la cola', color: '#F2C14E', kinds: ['hunger', 'stockout', 'ration'], asks: ['ration', 'water', 'food', 'near', 'aid'], near: ['bakery', 'depot', 'command'], voice: 'Mi hija ya cuenta hasta cien. Aprendió haciendo cola' },
  prices: { name: 'La cuenta justa', color: '#7CC4D8', kinds: ['priceShock'], asks: ['cap', 'aid'], near: ['market', 'depot', 'command'], voice: 'Ayer valía la mitad y era el mismo pan' },
  pay: { name: 'Sin jornal', color: '#B58BD9', kinds: ['wage'], asks: ['till', 'wage'], near: ['command'], voice: 'Trabajar gratis ya lo hacía antes del desastre' },
  light: { name: 'Los de las velas', color: '#F6F3A0', kinds: ['blackout'], asks: ['power'], near: ['battery', 'turbine', 'command'], voice: 'De noche ya nos conocemos por la voz' },
  wall: { name: 'La ronda del muro', color: '#C9C8C1', kinds: ['breach'], asks: ['gaps', 'mend', 'guard'], near: ['tower', 'command'], voice: 'Yo estaba delante cuando cayó. No quiero volver a verlo' },
  street: { name: 'Las ventanas abiertas', color: '#9ED27A', kinds: ['curfew'], asks: ['curfew', 'force'], near: ['command'], voice: 'Vivimos detrás de un muro. No hace falta otro' },
  roof: { name: 'Los del raso', color: '#E39A6F', kinds: ['homeless'], asks: ['beds'], near: ['habitat', 'command'], voice: 'Las estrellas están muy bien. Una noche' },
  river: { name: 'Los del barro', color: '#5FB3A1', kinds: ['flood'], asks: ['dam', 'beds'], near: ['pump', 'command'], voice: 'He barrido el río de mi cocina con una escoba' },
  loss: { name: 'Las sillas vacías', color: '#F3B7C3', kinds: ['death', 'buried', 'place'], asks: ['stone', 'clean', 'kits', 'water', 'food'], near: ['clinic', 'command'], voice: 'Seguimos poniendo su plato' },
  law: { name: 'Los del no', color: '#E07A5F', kinds: ['lawBad', 'command'], asks: ['civil', 'repeal'], near: ['command'], voice: 'Firmaron por mí. Yo no estaba' },
} as const satisfies Record<string, TopicInfo>;
export type Topic = keyof typeof TOPICS;

export const UNREST = [
  { name: 'Calma', at: 0, text: 'Nadie levanta la voz' },
  { name: 'Quejas', at: 0.12, text: 'Se habla en los portales' },
  { name: 'Trabajo lento', at: 0.24, text: 'Quien tiene motivos rinde la mitad' },
  { name: 'Boicot', at: 0.36, text: 'Solo compran lo que no pueden dejar' },
  { name: 'Corte de calle', at: 0.48, text: 'Se plantan donde más se pasa' },
  { name: 'Motín', at: 0.64, text: 'Rompen lo que tienen delante y abren las puertas' },
] as const;

export const NAMES = ['Aina', 'Bruno', 'Cloe', 'Darío', 'Elia', 'Fidel', 'Gala', 'Hugo', 'Inés', 'Joel', 'Kira', 'Leo', 'Mara', 'Nico', 'Olga', 'Pau', 'Quim', 'Rita', 'Saúl', 'Tania', 'Unai', 'Vera', 'Wanda', 'Xavi', 'Yara', 'Zoe', 'Abel', 'Berta', 'Ciro', 'Dora', 'Eloy', 'Flora', 'Gael', 'Herta', 'Iván', 'Julia', 'Lucas', 'Mina', 'Noel', 'Paz',
  'Alba', 'Biel', 'Carme', 'Dani', 'Emma', 'Félix', 'Greta', 'Héctor', 'Irene', 'Jana', 'Lía', 'Marc', 'Nora', 'Óscar', 'Petra', 'Ramón', 'Sara', 'Teo', 'Úrsula', 'Víctor', 'Adela', 'Blas', 'Celia', 'Diego', 'Estela', 'Gema', 'Isaac', 'Jaime', 'Lola', 'Martín', 'Nadia', 'Pilar', 'Raúl', 'Sonia', 'Tomás', 'Violeta', 'Amparo', 'Candela', 'Elvira', 'Matías'];
