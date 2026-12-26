/**
 * «Las siete noches»: everything that is told and every number, and nothing else. To change the story or how hard it is, this is the only file to open.
 * How it is played is in saga.ts, how it looks in ui/saga.ts and render/cast.ts.
 */
export type Side = 'wall' | 'green' | 'motor';
export type Who = Side | 'chief';
/** The three that live inside, and the one who is outside. `hut` is where they stand during the day. */
export const PEOPLE: Record<Who, { name: string; side: string; color: string; wants: string; gives: string; hut: [number, number] }> = {
  wall: { name: 'Candela', side: 'La Muralla', color: '#E2572B', wants: 'Nadie entra', gives: 'Lucha delante y recibe los golpes por ti', hut: [66, 57] },
  green: { name: 'Elvira', side: 'El Verde', color: '#5FA53C', wants: 'La tierra primero', gives: 'Dispara de lejos y cura a quien tiene cerca', hut: [57, 60] },
  motor: { name: 'Tomás', side: 'El Motor', color: '#2F86C9', wants: 'Todo tiene arreglo', gives: 'Suelta rayos que saltan de uno a otro', hut: [71, 60] },
  chief: { name: 'Cardo', side: 'Los de fuera', color: '#8A4FB0', wants: 'Entrar', gives: '', hut: [62, 78] },
};
export const SIDES: Side[] = ['wall', 'green', 'motor'];
/** Below this somebody packs and leaves. */
export const BREAK = -2;

// ---------------------------------------------------------------- What is built, by walking up to it with coins
export type Spot = 'heart' | 'north' | 'south' | 'beach' | 'wallN' | 'wallS' | 'homes' | 'garden' | 'spears' | 'bows' | 'forge' | 'clinic';
/** `at` is where you stand to pay. `does` says what each level brings, in as few words as there are. */
export const SPOTS: Record<Spot, { name: string; at: [number, number]; cost: number[]; does: string[]; from: number }> = {
  homes: { name: 'Casas', at: [55, 58], cost: [5, 10, 18], does: ['+3 monedas cada día', '+3 más', '+4 más'], from: 1 },
  wallN: { name: 'Muro norte', at: [64, 43], cost: [6, 14], does: ['Cierra el hueco', 'De hormigón'], from: 1 },
  north: { name: 'Torre norte', at: [66, 42], cost: [7, 16], does: ['Dispara', 'Dispara el doble'], from: 1 },
  spears: { name: 'Cuartel', at: [70, 58], cost: [7, 14, 24], does: ['2 lanzas te siguen', '2 lanzas más', '2 lanzas más'], from: 1 },
  wallS: { name: 'Muro sur', at: [64, 71], cost: [6, 14], does: ['Cierra la playa', 'De hormigón'], from: 2 },
  south: { name: 'Torre sur', at: [61, 71], cost: [7, 16], does: ['Dispara', 'Dispara el doble'], from: 2 },
  bows: { name: 'Tiradores', at: [66, 63], cost: [8, 18], does: ['2 arcos te siguen', '2 arcos más'], from: 2 },
  garden: { name: 'Huerto', at: [62, 66], cost: [6, 13], does: ['+4 monedas cada día', '+5 más'], from: 2 },
  heart: { name: 'La presa', at: [62, 55], cost: [10, 20], does: ['Aguanta la mitad más', 'Aguanta el doble'], from: 2 },
  forge: { name: 'Forja', at: [76, 58], cost: [10, 20], does: ['Pegas más fuerte', 'El golpe se recarga antes'], from: 3 },
  beach: { name: 'Torre de la playa', at: [81, 70], cost: [8, 16], does: ['Dispara', 'Dispara el doble'], from: 3 },
  clinic: { name: 'Clínica', at: [67, 45], cost: [8, 15], does: ['Aguantas más', 'Te levantas antes'], from: 3 },
};
export const INCOME = 6, LOOT = 0.32;
/** Each night they come a little tougher; after a lost night, a little tired. */
export const TOUGH = (night: number, falls: number) => (1 + Math.max(0, night - 1) * 0.07) * (1 - Math.min(falls, 3) * 0.08);

// ---------------------------------------------------------------- Who comes
export type Beast = 'scav' | 'ram' | 'weaver' | 'siphon' | 'tide' | 'raider' | 'chief';
/** `how` is what somebody needs to know to beat it, said the first time it comes. */
export const BEASTS: Record<Beast, { name: string; many: string; hp: number; v: number; hit: number; every: number; reach: number; coin: number; how: string }> = {
  scav: { name: 'Carroñero', many: 'carroñeros', hp: 24, v: 2.7, hit: 5, every: 0.8, reach: 1.1, coin: 0.5, how: 'Rápidos y flojos. Que no te rodeen.' },
  raider: { name: 'Saqueador', many: 'saqueadores', hp: 46, v: 2.2, hit: 8, every: 1, reach: 1.2, coin: 1, how: 'Van primero a por quien tengan cerca. Llévatelos lejos de la presa.' },
  ram: { name: 'Ariete', many: 'arietes', hp: 170, v: 1.25, hit: 34, every: 2.6, reach: 1.7, coin: 3, how: 'Lleva coraza. Se queda aturdido tras cada embestida: pégale entonces.' },
  weaver: { name: 'Tejedor', many: 'tejedores', hp: 52, v: 1.7, hit: 7, every: 1.7, reach: 5, coin: 2, how: 'Escupe de lejos y apaga las torres. Ve tú a por él.' },
  siphon: { name: 'Sifón', many: 'sifones', hp: 80, v: 1.3, hit: 9, every: 1.2, reach: 3.2, coin: 2, how: 'Flota sobre los muros, derecho a la presa.' },
  tide: { name: 'Cría de marea', many: 'crías de marea', hp: 13, v: 3.3, hit: 3, every: 0.7, reach: 1, coin: 0.25, how: 'Vienen a montones. Usa el golpe.' },
  chief: { name: 'Cardo', many: 'Cardo', hp: 900, v: 2.1, hit: 16, every: 1.1, reach: 1.7, coin: 10, how: 'Cuando levanta el bastón, sal del círculo.' },
};
export type Lane = 'north' | 'south' | 'beach';
export const LANES: Record<Lane, { name: string; from: [number, number]; door: [number, number] }> = { north: { name: 'Por el norte', from: [62, 31], door: [62, 40] }, south: { name: 'Por el sur', from: [62, 84], door: [62, 74] }, beach: { name: 'Por la playa', from: [82, 82], door: [82, 74] } };
/** A night is a list of groups: at which second, from where, which and how many. Night 0 is the one you arrive in. */
export type Group = [number, Lane, Beast, number];
export const NIGHTS: { title: string; says: string; list: Group[] }[] = [
  { title: 'La llegada', says: '', list: [[1.5, 'south', 'scav', 2], [9, 'south', 'scav', 4]] },
  { title: 'Primera noche', says: '¿Un guarda nuevo? El último también creía que un muro bastaba.', list: [[1, 'north', 'scav', 4], [10, 'north', 'scav', 6], [20, 'north', 'raider', 3], [28, 'north', 'scav', 7], [36, 'north', 'raider', 3]] },
  { title: 'Segunda noche', says: 'Conozco cada piedra de esa ciudad. Las puse yo.', list: [[1, 'north', 'scav', 6], [9, 'south', 'scav', 6], [16, 'north', 'raider', 4], [22, 'south', 'raider', 4], [32, 'south', 'scav', 9], [36, 'north', 'raider', 4]] },
  { title: 'Tercera noche', says: 'He traído algo para vuestra puerta. Decidle a Candela que se aparte.', list: [[1, 'south', 'scav', 8], [7, 'north', 'ram', 1], [16, 'south', 'raider', 5], [24, 'north', 'scav', 10], [32, 'south', 'ram', 2], [36, 'north', 'raider', 6], [46, 'south', 'scav', 10]] },
  { title: 'Cuarta noche', says: '¿Ya te han contado quién soy? Pregúntales por la noche de la puerta.', list: [[1, 'beach', 'tide', 14], [7, 'north', 'weaver', 2], [14, 'south', 'raider', 6], [22, 'beach', 'tide', 18], [28, 'north', 'ram', 2], [36, 'south', 'weaver', 3], [42, 'north', 'raider', 7], [52, 'beach', 'tide', 16]] },
  { title: 'Quinta noche', says: 'Yo no los mando. Yo solo corro delante de lo que viene.', list: [[1, 'north', 'raider', 7], [8, 'south', 'siphon', 3], [16, 'beach', 'tide', 18], [22, 'north', 'ram', 2], [30, 'south', 'raider', 8], [36, 'beach', 'siphon', 3], [44, 'north', 'scav', 14], [52, 'south', 'siphon', 3], [56, 'north', 'weaver', 3]] },
  { title: 'Sexta noche', says: 'Mañana baja el río. Esta noche no va a quedar puerta.', list: [[1, 'south', 'ram', 2], [6, 'north', 'scav', 14], [14, 'beach', 'tide', 20], [20, 'north', 'weaver', 3], [26, 'south', 'raider', 9], [34, 'beach', 'siphon', 4], [42, 'north', 'ram', 3], [50, 'south', 'scav', 16], [56, 'beach', 'siphon', 3], [60, 'north', 'raider', 8]] },
  { title: 'La crecida', says: '', list: [] },
];
/** The last night is one of two, according to whether the gate was opened. */
export const LAST: Record<'fight' | 'open', { says: string; list: Group[] }> = {
  fight: { says: 'Un año durmiendo al otro lado de esta puerta. Hoy duermo dentro.', list: [[1, 'south', 'raider', 6], [10, 'north', 'ram', 2], [20, 'beach', 'raider', 6], [30, 'north', 'weaver', 3], [40, 'south', 'chief', 1], [44, 'south', 'raider', 5], [62, 'north', 'scav', 12], [76, 'beach', 'raider', 6]] },
  open: { says: 'Ahí está. Es de lo que huíamos todos. ¡Espalda con espalda!', list: [[1, 'beach', 'tide', 14], [10, 'beach', 'siphon', 3], [20, 'north', 'tide', 16], [30, 'south', 'siphon', 3], [40, 'beach', 'tide', 20], [48, 'north', 'ram', 3], [58, 'south', 'tide', 20], [66, 'beach', 'siphon', 4], [74, 'north', 'tide', 18]] },
};

// ---------------------------------------------------------------- What is told
export interface Line { who: Who; text: string }
export interface Choice { label: string; hint: string; by: Side; not: Side; does: Deed[]; then: Line }
/** What a choice changes: a level given, coins, people who join, a mark kept for later, or trees that go. */
export type Deed = ['level', Spot] | ['coin', number] | ['flag', Flag] | ['fell'] | ['bloom'];
export type Flag = 'guests' | 'told' | 'paid' | 'open' | 'arc';
export interface Day { lines: Line[]; ask?: { by: Side; text: string; a: Choice; b: Choice } }
export const DAYS: Day[] = [
  { lines: [] },
  { lines: [{ who: 'motor', text: 'En siete noches baja la crecida. Quien tenga la presa ese día beberá un año entero. Los demás, no.' }, { who: 'wall', text: 'Por eso vienen todas las noches. Y por eso estás tú aquí: el último guarda ya no está.' }],
    ask: { by: 'wall', text: 'Hacen falta tablones para cerrar el norte. Solo hay un sitio con árboles.', a: { label: 'Talar la arboleda', hint: 'El muro norte sube hoy, gratis', by: 'wall', not: 'green', does: [['level', 'wallN'], ['fell']], then: { who: 'green', text: 'Mi madre plantó esos árboles. Acuérdate de su sombra cuando apriete el sol.' } }, b: { label: 'Dejar los árboles', hint: 'Elvira te paga con su cosecha: 5 monedas', by: 'green', not: 'wall', does: [['coin', 5], ['bloom']], then: { who: 'wall', text: 'Muy bonito. Cuando entren por el hueco, que les den fruta.' } } } },
  { lines: [{ who: 'green', text: 'Hay seis personas en la puerta sur. Vienen de fuera. Traen un crío con fiebre.' }],
    ask: { by: 'green', text: 'Candela dice que uno puede ser de los suyos. ¿Qué hacemos?', a: { label: 'Que entren', hint: 'Dos arcos más, para siempre', by: 'green', not: 'wall', does: [['flag', 'guests'], ['level', 'bows']], then: { who: 'wall', text: 'Seis bocas y una duda. Yo no voy a dormir esta noche. ¿Y tú?' } }, b: { label: 'La puerta no se abre', hint: 'Candela refuerza el sur, gratis', by: 'wall', not: 'green', does: [['level', 'wallS']], then: { who: 'green', text: 'Se han ido hacia la playa. El crío ya no lloraba.' } } } },
  { lines: [{ who: 'motor', text: 'Con las placas del huerto puedo montar algo que muerda. Un arco eléctrico, en la torre norte.' }],
    ask: { by: 'motor', text: 'Elvira se queda sin riego. Yo me quedo sin excusas.', a: { label: 'Monta el arco', hint: 'La torre norte sube un nivel y sus rayos saltan', by: 'motor', not: 'green', does: [['level', 'north'], ['flag', 'arc']], then: { who: 'green', text: 'La tierra también se rompe, Tomás. Lo que pasa es que no chirría.' } }, b: { label: 'El huerto no se toca', hint: 'El huerto sube un nivel', by: 'green', not: 'motor', does: [['level', 'garden'], ['bloom']], then: { who: 'motor', text: 'Vale. Tiraremos tomates.' } } } },
  { lines: [{ who: 'motor', text: 'Mira lo que se le ha caído a su jefe. Es una placa de guarda. De esta ciudad.' }, { who: 'green', text: 'Cardo guardaba esta puerta antes que tú. Una noche la abrió para que entrara gente, y esa noche murieron doce de los nuestros.' }, { who: 'wall', text: 'Lo echamos. Yo cerré. Todavía había gente suya fuera cuando cerré.' }],
    ask: { by: 'green', text: 'La ciudad no lo sabe. ¿Se lo contamos?', a: { label: 'Contarlo en la plaza', hint: 'La gente dona 8 monedas. Cardo se enterará', by: 'green', not: 'wall', does: [['flag', 'told'], ['coin', 8]], then: { who: 'wall', text: 'Ahora los niños me miran las manos.' } }, b: { label: 'Que quede entre nosotros', hint: 'Candela te debe una: el cuartel sube', by: 'wall', not: 'green', does: [['level', 'spears']], then: { who: 'green', text: 'Los muros también se hacen con lo que no se dice.' } } } },
  { lines: [{ who: 'chief', text: 'Un trato, guarda. Diez cubos de agua y esta noche mando a la mitad. Tengo gente que no llega a mañana.' }],
    ask: { by: 'motor', text: 'Son diez cubos. Yo lo haría. Candela, no.', a: { label: 'Darles el agua', hint: 'Esta noche viene la mitad', by: 'motor', not: 'wall', does: [['flag', 'paid']], then: { who: 'chief', text: 'Hacía un año que nadie de ahí dentro me daba nada.' } }, b: { label: 'Ni una gota', hint: 'Con esa agua se vende: 10 monedas', by: 'wall', not: 'motor', does: [['coin', 10]], then: { who: 'chief', text: 'Entonces vendremos todos.' } } } },
  { lines: [{ who: 'green', text: 'El mar ha bajado de golpe. Nunca lo había visto tan lejos.' }, { who: 'motor', text: 'Nadie huye tanto tiempo de una ciudad. Huyen de otra cosa. Mira la arena.' }],
    ask: { by: 'motor', text: 'Queda material para una sola cosa.', a: { label: 'Reforzar la presa', hint: 'La presa sube un nivel', by: 'motor', not: 'wall', does: [['level', 'heart']], then: { who: 'wall', text: 'Si pelean en la presa, es que ya hemos perdido la calle.' } }, b: { label: 'Armar a la gente', hint: 'El cuartel sube un nivel', by: 'wall', not: 'motor', does: [['level', 'spears']], then: { who: 'motor', text: 'Más lanzas. Siempre más lanzas.' } } } },
  { lines: [{ who: 'chief', text: 'Vengo sin nadie. Lo que sube del mar esta noche no distingue entre dentro y fuera.' }, { who: 'chief', text: 'Abre, y peleamos en el mismo lado. O cierra, y entro por encima de ti.' }],
    ask: { by: 'green', text: 'Es la misma puerta. Esta vez decides tú.', a: { label: 'Abrir la puerta', hint: 'Cardo y los suyos luchan a tu lado contra lo que viene', by: 'green', not: 'wall', does: [['flag', 'open']], then: { who: 'chief', text: 'La última vez que se abrió, la abrí yo. Gracias.' } }, b: { label: 'No se abre', hint: 'Luchas contra Cardo. Candela pelea con todo', by: 'wall', not: 'green', does: [['coin', 8]], then: { who: 'chief', text: 'Ya. Me lo imaginaba.' } } } },
];
/** What is shouted once, the first time somebody walks out. */
export const LEAVES: Record<Side, string> = { wall: 'Me llevo a los míos. Una puerta que se abre para todos no la guarda nadie.', green: 'Me voy con quien todavía mira el suelo antes de pisarlo.', motor: 'Aquí se me pide todo y se me escucha nada. Suerte con los cables.' };
/** How it ends: the first one that fits. `if` looks at the marks, at who has left and at how the dam came out of it, from 0 to 1. */
export const ENDINGS: { id: string; title: string; text: string; if: (q: { open: boolean; gone: number; dam: number }) => boolean }[] = [
  { id: 'door', title: 'La puerta abierta', text: 'Con el agua llegó la mañana. Nadie volvió a cerrar. Hay una mesa larga en medio de la calle, y en una punta se sienta Cardo.', if: (q) => q.open && q.gone === 0 },
  { id: 'half', title: 'Media mesa', text: 'La puerta está abierta y el río baja lleno. Pero hay sillas vacías: no todos han querido compartir la mesa.', if: (q) => q.open },
  { id: 'alone', title: 'Una llave y nadie más', text: 'La presa es tuya. La ciudad, casi vacía. Guardas muy bien una puerta que ya no cruza nadie.', if: (q) => q.gone > 1 },
  { id: 'scar', title: 'Por los pelos', text: 'El agua entra por las grietas de una presa que no aguantará otra noche así. Pero hoy hay agua. Hoy basta.', if: (q) => q.dam < 0.35 },
  { id: 'key', title: 'La llave', text: 'El río es vuestro un año entero. En la puerta sur, por fuera, alguien ha dejado una placa de guarda.', if: () => true },
];
export const AFTER: Record<Side, { with: string; without: string }> = {
  wall: { with: 'Candela ha quitado el cerrojo de su propia casa.', without: 'Candela guarda otra puerta, en otra parte.' },
  green: { with: 'Elvira ha plantado un árbol donde cayó el último ariete.', without: 'Donde estaba el huerto de Elvira crece lo que quiere.' },
  motor: { with: 'Tomás ha hecho una campana con las chapas. Suena fatal. La adora.', without: 'La máquina de Tomás se paró un martes. Nadie sabe encenderla.' },
};
