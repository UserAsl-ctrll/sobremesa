/**
 * El resto de la electrónica: de qué es la corriente a cómo hablan dos chips. Mismo formato que `book.ts`, que lo junta todo.
 * Aquí casi todo son cuentas (`calc`); lo que se puede montar de verdad en el solucionador va con `wire`.
 */
import type { Card, Case, Slot, Trial } from './book.ts';
import type { Note } from './notes.ts';
import { big, dato, es, opt, vary } from './nums.ts';

const luz = (id: string, lv: Card['lv'], needs: string[], name: string, law: string, math: string, why: string): Card => ({ id, field: 'luz', name, lv, needs, law, math, why });

export const CARD_E: Record<string, Card> = {
  carga: luz('carga', 0, [], 'Qué es la corriente', 'La corriente es carga que pasa: un amperio es un culombio cada segundo', 'Q = I · t', 'Es lo que hay detrás de los amperios hora de cualquier batería'),
  kirchhoff: luz('kirchhoff', 0, ['paralelo'], 'Nudos y vueltas', 'Lo que entra en un nudo sale de él, y dando una vuelta entera a un circuito las tensiones suman cero', 'Σ I = 0 y Σ V = 0', 'Con estas dos reglas se resuelve cualquier circuito, por enredado que esté'),
  interna: luz('interna', 0, ['serie'], 'La resistencia de dentro', 'Toda fuente lleva una resistencia dentro: cuanta más corriente le pides, más tensión se queda ella', 'V = V vacío − I · r', 'Explica por qué una batería vieja marca bien y se hunde al arrancar algo'),
  cuerpo: luz('cuerpo', 0, ['ohm'], 'Lo que te puede hacer', 'No daña la tensión sola, sino la corriente que atraviesa el cuerpo: con 10 mA ya puede que no sueltes, y con 30 se puede parar el corazón', 'I = V / R del cuerpo', 'Es lo primero que hay que saber antes de tocar nada enchufado'),
  filtro: luz('filtro', 1, ['condensador'], 'Filtro RC', 'Una resistencia y un condensador dejan pasar lo lento y se tragan lo rápido, a partir de una frecuencia que eliges', 'fc = 1 / (2π · R · C)', 'Quita el zumbido de una señal con dos piezas de céntimos'),
  sensor: luz('sensor', 1, ['divisor'], 'Leer un sensor que cambia de resistencia', 'Un termistor o una fotorresistencia se ponen en un divisor, y de la tensión del centro se saca cuánto resisten', 'Rs = R · V / (Vcc − V)', 'Así se miden temperatura, luz, humedad o posición con la misma cuenta'),
  zener: luz('zener', 1, ['diodo'], 'Diodo zener', 'Puesto al revés, un zener conduce al llegar a su tensión y no deja que suba más; la resistencia de delante carga con lo que sobra', 'Iz = (Vin − Vz) / R − I carga', 'Protege una entrada o da una referencia fija con dos piezas'),
  transistor: luz('transistor', 1, ['diodo'], 'Transistor como interruptor', 'Una corriente pequeña en la base deja pasar una grande por el colector; para abrirlo del todo se le da una décima parte', 'Rb = (V pin − 0,7) / Ib', 'Es la pieza que inventó la electrónica: con ella lo pequeño manda sobre lo grande'),
  opto: luz('opto', 1, ['led', 'transistor'], 'Separar con luz', 'Un LED y un transistor que lo mira pasan la señal sin que haya un solo cable entre los dos lados', 'Ic = I led · CTR', 'Un fallo en el lado peligroso no llega al lado donde están tus manos'),
  alterna: luz('alterna', 1, ['potencia'], 'Corriente alterna', 'Va y viene; lo que marca el aparato es el valor eficaz, el que calienta igual que una continua, y el pico es mayor', 'V pico = V eficaz · √2', 'Una pieza elegida por lo que marca el multímetro revienta con el pico'),
  trafo: luz('trafo', 1, ['alterna', 'bobina'], 'Transformador', 'Dos bobinas en el mismo hierro cambian la tensión según sus vueltas, y la corriente, al revés', 'V1 / V2 = N1 / N2 = I2 / I1', 'Permite llevar la electricidad lejos con poca corriente, y separa de la red'),
  rectificador: luz('rectificador', 1, ['alterna', 'condensador'], 'De alterna a continua', 'Un puente de cuatro diodos le da la vuelta a la mitad de la onda, y un condensador rellena los huecos', 'ΔV = I / (2 · f · C)', 'Es la entrada de cualquier aparato que se enchufe a la pared'),
  pullup: luz('pullup', 1, ['divisor'], 'Una entrada nunca se deja al aire', 'Una entrada suelta lee cualquier cosa: una resistencia la sujeta en alto, y el pulsador la baja', 'V = Vcc · Rf / (R + Rf)', 'La mitad de los aparatos que se vuelven locos solos tienen esto mal'),
  binario: luz('binario', 1, [], 'Contar con ceros y unos', 'Cada cifra vale el doble que la de su derecha; con n cifras se cuentan 2 elevado a n cosas', '0 … 2ⁿ − 1', 'Es el idioma en el que piensa cualquier chip'),
  logica: luz('logica', 1, ['binario'], 'Puertas lógicas', 'Cada puerta decide con una regla fija: Y pide las dos, O se conforma con una, y las que llevan N dan lo contrario', 'Y, O, NO, O exclusiva', 'Con estas pocas reglas, repetidas millones de veces, está hecho un ordenador'),
  micro: luz('micro', 1, ['led', 'binario'], 'Lo que puede dar un micro', 'Una pata da unos pocos miliamperios y el chip entero tiene su propio tope: lo que pase de ahí va con transistores', 'I total = n · I', 'Un micro decide, pero no tiene fuerza: el que empuja es otro'),
  reactancia: luz('reactancia', 2, ['alterna', 'condensador', 'bobina'], 'Resistir según la frecuencia', 'A un condensador le cuesta dejar pasar lo lento y a una bobina, lo rápido', 'Xc = 1 / (2π·f·C) y XL = 2π·f·L', 'Separa graves de agudos, y ruido de señal'),
  resonancia: luz('resonancia', 2, ['reactancia'], 'Resonancia', 'Una bobina y un condensador juntos se pasan la energía de uno a otro, siempre al mismo ritmo', 'f = 1 / (2π · √(L · C))', 'Así elige una radio una emisora entre todas las que hay en el aire'),
  amplificador: luz('amplificador', 2, ['transistor'], 'Amplificar con un transistor', 'A medio abrir, el transistor copia una señal pequeña en grande: la ganancia la ponen dos resistencias', 'G = Rc / Re', 'Hace oír lo que un micrófono apenas susurra'),
  opamp: luz('opamp', 2, ['divisor'], 'Amplificador operacional', 'Hace lo que haga falta en su salida para que sus dos entradas queden iguales; dos resistencias deciden cuánto amplifica', 'G = 1 + R2 / R1', 'Convierte los milivoltios de un sensor en algo que se puede leer'),
  comparador: luz('comparador', 2, ['opamp'], 'Comparador', 'Mira dos tensiones y dice cuál es mayor, sin medias tintas; una de ellas la fijas tú', 'V corte = V ref · (R1 + R2) / R2', 'Corta solo antes de que una batería se estropee, sin micro ni programa'),
  temporizador: luz('temporizador', 2, ['condensador'], 'Un reloj con un 555', 'Un condensador se llena y se vacía entre dos tensiones, y el chip cambia su salida cada vez que llega a una', 'T = 0,693 · (R1 + 2·R2) · C', 'Hace parpadear, pitar o esperar sin programar nada'),
  pwm: luz('pwm', 2, ['mosfet'], 'Regular a golpes', 'Encender y apagar muy deprisa reparte la potencia según el tiempo que está encendido, sin quemar lo que sobra', 'P media = D · P', 'Baja una luz o frena un motor sin tirar energía en calor'),
  motor: luz('motor', 2, ['bobina', 'mosfet'], 'Motores', 'Parado, un motor es solo su hilo y traga muchísima corriente; al girar genera su propia tensión y la frena', 'I arranque = V / R y E = V − I · R', 'Lo que se elige por la corriente de trabajo se quema al arrancar'),
  buck: luz('buck', 2, ['pwm', 'regulador', 'bobina'], 'Convertidor reductor', 'Un interruptor trocea la entrada y una bobina la alisa: la salida es la parte del tiempo que está encendido', 'D = Vout / Vin', 'Baja la tensión perdiendo un 10 % en vez de la mitad'),
  datos: luz('datos', 2, ['binario'], 'Cómo hablan dos chips', 'En serie, los bits van uno detrás de otro a una velocidad pactada; cada letra lleva uno de aviso y otro de cierre', 't = 10 · letras / baudios', 'Es como se conecta casi todo: sensores, radios y GPS'),
};

type Media = Omit<Case, 'trial' | 'card' | 'goals' | 'wire'> & Partial<Pick<Case, 'goals' | 'wire'>>;
const reto = (id: string, lv: Trial['lv'], make: (seed: number) => Media, breaks?: string[]): Trial => ({ id, card: id, lv, ...(breaks ? { breaks } : {}), make: (seed) => ({ trial: id, card: id, goals: [], wire: () => [], ...make(seed) }) });
/** Un número que se teclea y se comprueba contra la cuenta del reto. */
const dice = (id: string, name: string, unit: string, help?: string, scale?: number): Slot => ({ id, name, unit, of: { part: '', read: id }, ...(help ? { help } : {}), ...(scale ? { scale } : {}) });
const elige = (id: string, name: string, l: [number, string][], help?: string): Slot => ({ id, name, unit: '', opts: l.map(([v, n]) => ({ v, name: n })), ...(help ? { help } : {}) });
const bien = (name: string) => ({ k: 'bien', min: 1, unit: '', name });
const barato = (name: string) => ({ k: 'barato', min: 1, unit: '', name });
const kohm = (v: number) => (v >= 1000 ? `${es(v / 1000)} kΩ` : `${es(v)} Ω`);

export const TRIAL_E: Record<string, Trial> = {
  carga: reto('carga', 0, (seed) => {
    const ah = vary(seed, [1.3, 2.6, 3.9]), i = vary(seed + 1, [0.5, 0.65, 1.3]), plazo = vary(seed + 2, [3.5, 5]), h = ah / i, da = h <= plazo ? 1 : 0;
    return {
      title: 'La radio de la patrulla está vacía',
      text: `La patrulla sale dentro de ${es(plazo)} horas y la batería de la radio está a cero. Hay un cargador, pero nadie sabe si llegará a tiempo.`,
      ask: 'Di cuánto tarda en llenarse, cuánta carga le va a entrar, y si la radio sale cargada.',
      mide: { puntos: [dato('ah', 'Lo que guarda la batería, en su etiqueta', ah, 'Ah'), dato('i', 'Corriente que da el cargador', i, 'A')] },
      slots: [dice('h', 'Tiempo hasta llenarse', 'h', 'Un amperio hora es un amperio durante una hora'), dice('q', 'Carga que entra', 'C', 'Un culombio es un amperio durante un segundo, y una hora tiene 3600'), elige('da', 'La radio', [[1, 'Sale llena'], [0, 'No da tiempo: llevar otra']])],
      goals: [bien('Con ese tiempo, esa no es la decisión')], key: { da },
      calc: (p) => ({ h, q: ah * 3600, bien: p.da === da ? 1 : 0 }),
      pasos: () => [`Tiempo: ${es(ah)} Ah / ${es(i)} A = ${es(h)} h`, `Carga: ${es(ah)} A × 3600 s = ${big(ah * 3600)} C`, `Hay ${es(plazo)} horas: ${da ? 'llega' : 'no llega'}`],
      tip: `Divide lo que cabe entre lo que entra cada hora. Para los culombios, cuenta cuántos segundos hay en una hora.`,
    };
  }),
  kirchhoff: reto('kirchhoff', 0, (seed) => {
    const sol = vary(seed, [8.2, 10.4, 12.6]), a = vary(seed + 1, [2, 3]), b = vary(seed + 2, [4, 5.5]), d = vary(seed + 3, [1.5, 7]), ib = sol - a - b - d, entra = ib > 0 ? 1 : 0;
    return {
      title: 'Hace sol y la batería se vacía',
      text: 'En la caja de conexiones se juntan cinco cables: el de las placas, el de las luces, el de la nevera, el de la bomba y el de la batería. Dicen que la batería está rota, porque con sol se vacía.',
      ask: 'Mide los otros cuatro y di qué pasa por el de la batería: cuánta corriente y hacia dónde.',
      mide: { puntos: [dato('sol', 'Llega de las placas', sol, 'A'), dato('a', 'Se va a las luces', a, 'A'), dato('b', 'Se va a la nevera', b, 'A'), dato('d', 'Se va a la bomba', d, 'A')] },
      slots: [dice('i', 'Corriente en el cable de la batería', 'A', 'En el nudo no se queda nada: lo que entra tiene que salir'), elige('va', 'Hacia dónde va', [[1, 'Entra: se está cargando'], [0, 'Sale: se está vaciando']])],
      goals: [bien('Mira otra vez si llega más de lo que se va, o al revés')], key: { va: entra },
      wire: () => [{ id: 'sol', kind: 'panel', a: 1, b: 0, isc: sol, voc: 22 }, { id: 'luces', kind: 'load', a: 1, b: 0, w: a * 12 }, { id: 'nevera', kind: 'load', a: 1, b: 0, w: b * 12 }, { id: 'bomba', kind: 'load', a: 1, b: 0, w: d * 12 }, { id: 'bat', kind: 'battery', a: 1, b: 0, v: 12 }],
      calc: (p) => ({ i: Math.abs(ib), bien: p.va === entra ? 1 : 0 }),
      pasos: () => [`Se van: ${es(a)} + ${es(b)} + ${es(d)} = ${es(a + b + d)} A`, `Llegan ${es(sol)} A de las placas`, entra ? `Sobran ${es(sol)} − ${es(a + b + d)} = ${es(ib)} A, que entran en la batería` : `Faltan ${es(a + b + d)} − ${es(sol)} = ${es(-ib)} A, que los pone la batería: no está rota, se gasta más de lo que llega`],
      tip: 'Suma lo que se va del nudo y compáralo con lo que llega. La diferencia no puede desaparecer: es la batería.',
    };
  }, ['battery']),
  interna: reto('interna', 0, (seed) => {
    const r = vary(seed, [0.04, 0.12, 0.2]), i1 = 5, i2 = vary(seed + 1, [15, 20]), voc = 12.6, v1 = voc - i1 * r, v2 = voc - i2 * r, min = 10.5, vale = v2 >= min ? 1 : 0;
    return {
      title: 'Al arrancar la bomba se apaga la radio',
      text: `Sin nada enchufado la batería marca como nueva. Pero al arrancar la bomba, que pide ${i2} A, la radio se reinicia: necesita ${es(min)} V como poco.`,
      ask: 'Saca la resistencia que lleva dentro, di qué tensión queda al arrancar, y si hay que cambiarla.',
      mide: { puntos: [dato('voc', 'Tensión sin nada enchufado', voc, 'V'), dato('v1', 'Tensión con las luces encendidas', v1, 'V'), dato('i1', 'Corriente de las luces', i1, 'A')] },
      slots: [dice('r', 'Resistencia interna', 'mΩ', 'Lo que baja la tensión, dividido por la corriente que la hace bajar', 0.001), dice('v', 'Tensión al arrancar la bomba', 'V'), elige('q', 'La batería', [[1, 'Vale: el fallo está en otro sitio'], [0, 'Hay que cambiarla']])],
      goals: [bien('Compara lo que queda al arrancar con lo que necesita la radio')], key: { q: vale },
      wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: voc }, { id: 'dentro', kind: 'res', a: 1, b: 2, r: 0 }, { id: 'bomba', kind: 'load', a: 2, b: 0, w: i2 * 12 }],
      calc: (p) => ({ r, v: v2, bien: p.q === vale ? 1 : 0 }),
      pasos: () => [`Con ${i1} A baja ${es(voc)} − ${es(v1)} = ${es(voc - v1)} V`, `Resistencia interna: ${es(voc - v1)} V / ${i1} A = ${es(r)} Ω, o sea ${es(r * 1000)} mΩ`, `Al arrancar: ${es(voc)} − ${i2} A × ${es(r)} Ω = ${es(v2)} V, y la radio pide ${es(min)}`],
      tip: 'La tensión en vacío no dice nada: mira cuánto baja con una corriente que conoces, y repite la cuenta con la del arranque.',
    };
  }, ['battery']),
  cuerpo: reto('cuerpo', 0, (seed) => {
    const r = vary(seed, [1000, 2000, 10000, 15000]), v = 230, i = v / r, salta = i >= 0.03 ? 1 : 0;
    return {
      title: 'El cable pelado del comedor',
      text: 'En el comedor, el cable de 230 V que sale del inversor está pelado, y alguien iba a taparlo con cinta sin cortar la corriente. Hay un diferencial, que corta seguro si se escapan 30 mA o más.',
      ask: 'Di cuánta corriente le atravesaría el cuerpo hasta el suelo, y si el diferencial cortaría con seguridad.',
      mide: { puntos: [dato('v', 'Tensión del cable', v, 'V'), dato('r', r === 1000 ? 'Resistencia hasta el suelo, con las manos mojadas' : r === 2000 ? 'Resistencia hasta el suelo, con las manos secas' : 'Resistencia hasta el suelo, con calzado de goma húmedo', r / 1000, 'kΩ')] },
      slots: [dice('i', 'Corriente por el cuerpo', 'mA', 'Es la ley de Ohm, y la resistencia eres tú y lo que pisas', 0.001), elige('d', 'El diferencial de 30 mA', [[1, 'Corta seguro'], [0, 'Puede que no corte']])],
      goals: [bien('Compara esa corriente con los 30 mA')], key: { d: salta },
      calc: (p) => ({ i, bien: p.d === salta ? 1 : 0 }),
      pasos: () => [`Corriente: ${v} V / ${big(r)} Ω = ${es(i)} A, o sea ${es(i * 1000)} mA`, salta ? 'Pasa de 30 mA: el diferencial corta, pero ya te has llevado la sacudida' : 'No llega a 30 mA: puede que no corte, y con más de 10 ya puede que no consigas soltar el cable', 'Siempre igual: cortar, comprobar con el aparato que no hay tensión, y entonces tocar'],
      tip: 'Divide la tensión por la resistencia del cuerpo y pásalo a miliamperios.',
    };
  }),

  filtro: reto('filtro', 1, (seed) => {
    const r = vary(seed, [4700, 10000, 47000]), C = [0.1, 1, 10, 100], f = 50;
    const cuenta = (c: number) => { const t = r * c * 1e-6, fc = 1 / (2 * Math.PI * t); return { fc, queda: 100 / Math.hypot(1, f / fc), tarda: 5 * t }; };
    return {
      title: 'La sonda del suelo zumba',
      text: 'La sonda de humedad está lejos y su cable recoge el zumbido de la red. La lectura baila sin parar, aunque la humedad cambia despacio. En la entrada ya hay una resistencia: falta el condensador.',
      ask: 'Elige el condensador para que quede menos del 10 % del zumbido y la lectura no tarde más de 2 segundos en asentarse. Di en qué frecuencia corta.',
      mide: { puntos: [dato('r', 'Resistencia de la entrada', r / 1000, 'kΩ'), dato('f', 'Frecuencia del zumbido', f, 'Hz')] },
      slots: [{ id: 'c', name: 'Condensador', unit: 'µF', opts: opt(C, (v) => `${es(v)} µF`) }, dice('fc', 'Frecuencia de corte', 'Hz', 'Con R en ohmios y C en faradios')],
      goals: [{ k: 'queda', max: 10, unit: '%', name: 'Aún pasa demasiado zumbido' }, { k: 'tarda', max: 2, unit: 's', name: 'Tarda demasiado en asentarse' }],
      key: { c: C.find((c) => cuenta(c).queda <= 10 && cuenta(c).tarda <= 2)! },
      wire: (p) => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: 0.1 }, { id: 'r', kind: 'res', a: 1, b: 2, r }, { id: 'c', kind: 'cap', a: 2, b: 0, cap: p.c * 1e-6 }],
      calc: (p) => cuenta(p.c),
      pasos: (p) => { const q = cuenta(p.c); return [`R · C = ${es(r / 1000)} kΩ × ${es(p.c)} µF = ${es(r * p.c * 0.001)} ms`, `Corta en 1 / (6,283 × ${es(r * p.c * 1e-6)} s) = ${es(q.fc)} Hz`, `El zumbido, a 50 Hz, está ${es(f / q.fc)} veces por encima: queda un ${es(q.queda)} %`, `Se asienta en unas cinco veces R · C: ${es(q.tarda)} s`]; },
      tip: 'Para dejar un 10 %, el corte tiene que quedar unas diez veces por debajo de los 50 Hz.',
    };
  }),
  sensor: reto('sensor', 1, (seed) => {
    const T: [number, number][] = [[0, 32.7], [10, 19.9], [25, 10], [40, 5.33]], [t, rs] = vary(seed, T), v = (3.3 * rs) / (rs + 10);
    return {
      title: 'A cuántos grados está el semillero',
      text: 'El termistor del semillero va a masa, con una resistencia de 10 kΩ por arriba hasta los 3,3 V. Su tabla dice: 32,7 kΩ a 0 °C, 19,9 a 10, 10 a 25 y 5,33 a 40.',
      ask: 'Mide el punto del medio, di cuánto resiste ahora el termistor y a qué temperatura está.',
      mide: { puntos: [dato('v', 'Tensión en el punto del medio', v, 'V'), dato('vcc', 'Tensión de arriba', 3.3, 'V')] },
      slots: [dice('rs', 'Resistencia del termistor', 'kΩ', 'Por las dos resistencias pasa la misma corriente'), elige('t', 'Temperatura', T.map(([q]) => [q, `${q} °C`]))],
      goals: [bien('Busca en la tabla la resistencia que te ha salido')], key: { t },
      piezas: ['termistor', 'ldr'],
      wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: 3.3 }, { id: 'r', kind: 'res', a: 1, b: 2, r: 10000 }, { id: 'termistor', kind: 'res', a: 2, b: 0, r: 0 }],
      calc: (p) => ({ rs, bien: p.t === t ? 1 : 0 }),
      pasos: () => [`En la de 10 kΩ quedan 3,3 − ${es(v)} = ${es(3.3 - v)} V`, `Corriente: ${es(3.3 - v)} V / 10 kΩ = ${es((3.3 - v) / 10)} mA`, `Termistor: ${es(v)} V / ${es((3.3 - v) / 10)} mA = ${es(rs)} kΩ`, `En la tabla, eso son ${t} °C`],
      tip: 'Saca primero la corriente con la resistencia que conoces. Con esa misma corriente y la tensión del termistor sale lo que resiste.',
    };
  }),
  zener: reto('zener', 1, (seed) => {
    const vin = vary(seed, [9, 12, 15]), il = vary(seed + 1, [0.01, 0.03]), vz = 5.1, R = [47, 100, 220, 470, 1000];
    const cuenta = (r: number) => { const it = (vin - vz) / r; return { iz: it - il, pz: vz * it }; };
    const vale = (r: number) => cuenta(r).iz >= 0.005 && cuenta(r).pz <= 0.5;
    return {
      title: 'La sonda se quema cuando sube la tensión',
      text: 'La sonda del vivero trabaja a 5 V y la línea da más. Alguien puso un zener de 5,1 V y medio vatio, pero sin resistencia delante, y el zener se quemó.',
      ask: 'Elige la resistencia de delante. Al zener le tienen que quedar 5 mA o más, y si se desconecta la sonda no puede pasar de 0,5 W. Di cuánta corriente le queda.',
      mide: { puntos: [dato('vin', 'Tensión de la línea', vin, 'V'), dato('il', 'Corriente que gasta la sonda', il * 1000, 'mA')] },
      slots: [{ id: 'r', name: 'Resistencia', unit: 'Ω', opts: opt(R, kohm) }, dice('iz', 'Corriente por el zener', 'mA', 'La que pasa por la resistencia, menos la que se lleva la sonda', 0.001)],
      goals: [{ k: 'iz', min: 0.005, unit: 'A', name: 'Al zener le queda tan poca corriente que deja de sujetar la tensión' }, { k: 'pz', max: 0.5, unit: 'W', name: 'Al quitar la sonda, el zener se quema' }],
      key: { r: [...R].reverse().find(vale)! },
      piezas: ['zener', 'resistencia'],
      wire: (p) => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: vin }, { id: 'r', kind: 'res', a: 1, b: 2, r: p.r }, { id: 'zener', kind: 'diode', a: 0, b: 2, vf: vz }, { id: 'sonda', kind: 'load', a: 2, b: 0, w: il * vz }],
      calc: (p) => cuenta(p.r),
      pasos: (p) => { const it = (vin - vz) / p.r; return [`En la resistencia quedan ${vin} − 5,1 = ${es(vin - vz)} V`, `Pasan ${es(vin - vz)} V / ${kohm(p.r)} = ${es(it * 1000)} mA`, `Al zener le quedan ${es(it * 1000)} − ${es(il * 1000)} = ${es((it - il) * 1000)} mA`, `Sin sonda se lo traga todo: 5,1 V × ${es(it * 1000)} mA = ${es(vz * it)} W`]; },
      tip: 'Saca los límites: la corriente total tiene que ser al menos la de la sonda más 5 mA, y como mucho 0,5 W / 5,1 V.',
    };
  }),
  transistor: reto('transistor', 1, (seed) => {
    const ic = vary(seed, [0.05, 0.08, 0.12]), vp = vary(seed + 1, [3.3, 5]), R = [100, 180, 330, 470, 1000, 10000];
    const cuenta = (r: number) => ({ ib: (vp - 0.7) / r }), vale = (r: number) => cuenta(r).ib >= ic / 10 && cuenta(r).ib <= 0.02;
    return {
      title: 'El micro no puede con el relé',
      text: 'El micro tiene que encender el relé de la bomba, pero una pata suya no da más de 20 mA. En medio va un transistor NPN. El que hay se calienta: se queda a medio abrir.',
      ask: 'Elige la resistencia de la base. Tiene que recibir al menos una décima parte de la corriente del relé, sin pasarse de los 20 mA de la pata. Di cuánta corriente entra por la base.',
      mide: { puntos: [dato('ic', 'Corriente del relé', ic * 1000, 'mA'), dato('vp', 'Tensión de la pata del micro', vp, 'V')] },
      slots: [{ id: 'r', name: 'Resistencia de la base', unit: 'Ω', opts: opt(R, kohm) }, dice('ib', 'Corriente de la base', 'mA', 'Entre la base y el emisor hay un diodo: se queda con 0,7 V', 0.001)],
      goals: [{ k: 'ib', min: ic / 10, unit: 'A', name: 'El transistor se queda a medio abrir y se calienta: a la base solo le llegan' }, { k: 'ib', max: 0.02, unit: 'A', name: 'Es más de lo que da una pata del micro' }],
      key: { r: [...R].reverse().find(vale)! },
      piezas: ['transistor', 'rele'],
      calc: (p) => cuenta(p.r),
      pasos: (p) => [`Hacen falta ${es(ic * 1000)} mA / 10 = ${es(ic * 100)} mA en la base`, `En la resistencia quedan ${es(vp)} − 0,7 = ${es(vp - 0.7)} V`, `Corriente de la base: ${es(vp - 0.7)} V / ${kohm(p.r)} = ${es(cuenta(p.r).ib * 1000)} mA`],
      tip: 'Calcula la corriente que hace falta en la base y divide por ella lo que queda después de quitar los 0,7 V. Elige la más cercana por debajo.',
    };
  }, ['pump']),
  opto: reto('opto', 1, (seed) => {
    const v = vary(seed, [12, 24]), ctr = vary(seed + 1, [0.5, 1]), rp = 1000, R = [470, 1000, 2200, 4700, 10000];
    const cuenta = (r: number) => { const f = (v - 1.2) / r; return { f, ic: f * ctr }; }, vale = (r: number) => cuenta(r).f <= 0.02 && cuenta(r).ic >= 3.3 / rp;
    return {
      title: 'Un rayo se llevó tres micros',
      text: `El sensor del pozo está a cien metros y cada tormenta quema el micro que lo lee. Se separan con un optoacoplador: su LED cae 1,2 V y aguanta 20 mA, y a la salida deja pasar un ${ctr * 100} % de lo que entra. Para que el micro lea un cero, la salida tiene que tragar 3,3 mA.`,
      ask: 'Elige la resistencia del LED y di cuánta corriente puede tragar la salida.',
      mide: { puntos: [dato('v', 'Tensión que manda el sensor', v, 'V')] },
      slots: [{ id: 'r', name: 'Resistencia del LED', unit: 'Ω', opts: opt(R, kohm) }, dice('ic', 'Corriente que puede tragar la salida', 'mA', 'La del LED, por el porcentaje de la hoja', 0.001)],
      goals: [{ k: 'f', max: 0.02, unit: 'A', name: 'El LED de dentro no aguanta tanto' }, { k: 'ic', min: 3.3 / rp, unit: 'A', name: 'La salida no llega a bajar a cero: solo puede tragar' }],
      key: { r: R.find(vale)! },
      calc: (p) => cuenta(p.r),
      pasos: (p) => [`En la resistencia quedan ${v} − 1,2 = ${es(v - 1.2)} V`, `Por el LED: ${es(v - 1.2)} V / ${kohm(p.r)} = ${es(cuenta(p.r).f * 1000)} mA, y aguanta 20`, `A la salida: ${es(cuenta(p.r).f * 1000)} × ${es(ctr)} = ${es(cuenta(p.r).ic * 1000)} mA, y hacen falta 3,3`],
      tip: 'Es la cuenta del LED con su resistencia. Después se multiplica por el porcentaje para saber qué pasa al otro lado.',
    };
  }),
  alterna: reto('alterna', 1, (seed) => {
    const v = vary(seed, [12, 24, 48, 230]), f = vary(seed + 1, [50, 60]), pico = v * Math.SQRT2, C = [16, 25, 50, 100, 400], justo = C.find((c) => c >= pico)!;
    return {
      title: 'El condensador reventó al enchufarlo',
      text: 'En la fuente del taller, el multímetro marcaba una tensión y pusieron un condensador que aguantaba justo esa. Duró un segundo.',
      ask: 'Di a cuánto llega la tensión en su punto más alto, cuánto dura cada vuelta de la onda, y elige el condensador más barato que la aguanta.',
      mide: { puntos: [dato('v', 'Tensión alterna en el multímetro', v, 'V'), dato('f', 'Frecuencia', f, 'Hz')] },
      slots: [dice('pico', 'Tensión de pico', 'V', 'El multímetro da el valor eficaz: el pico es 1,414 veces mayor'), dice('t', 'Lo que dura una vuelta', 'ms', 'La frecuencia es cuántas caben en un segundo'), { id: 'c', name: 'Condensador que aguante', unit: 'V', opts: opt(C, (q) => `${q} V`) }],
      goals: [{ k: 'aguanta', min: pico, unit: 'V', name: 'El pico lo revienta: ese condensador solo aguanta' }, barato('Aguanta, pero hay uno más barato que también')], key: { c: justo },
      piezas: ['osciloscopio', 'electrolitico'],
      calc: (p) => ({ pico, t: 1000 / f, aguanta: p.c, barato: p.c > justo ? 0 : 1 }),
      pasos: () => [`Pico: ${v} V × 1,414 = ${es(pico)} V`, `Una vuelta: 1000 ms / ${f} = ${es(1000 / f)} ms`, `El primero de la lista que pasa de ${es(pico)} V es el de ${justo}`],
      tip: 'Multiplica lo que marca el multímetro por la raíz de dos, y busca el primero que lo supere.',
    };
  }),
  trafo: reto('trafo', 1, (seed) => {
    const n1 = vary(seed, [920, 1150, 2300]), v2 = vary(seed + 1, [12, 24]), i2 = vary(seed + 2, [2, 4]), v1 = 230, n2 = (n1 * v2) / v1, i1 = (i2 * v2) / v1;
    return {
      title: 'Rebobinar el transformador del taller',
      text: `Al transformador de la soldadora pequeña se le quemó el bobinado de salida. El de entrada está bien. Tiene que volver a dar ${v2} V y ${i2} A.`,
      ask: 'Di cuántas vueltas hay que darle al hilo de salida y cuánta corriente pedirá a la entrada, sin contar pérdidas.',
      mide: { puntos: [dato('v1', 'Tensión de entrada', v1, 'V'), dato('n1', 'Vueltas del bobinado de entrada', n1, 'vueltas')] },
      slots: [dice('n2', 'Vueltas de salida', 'vueltas', 'Todas las vueltas, las de un lado y las del otro, tocan a los mismos voltios'), dice('i1', 'Corriente de entrada', 'A', 'La potencia que entra es la que sale')],
      key: {},
      piezas: ['transformador', 'bobina'],
      calc: () => ({ n2, i1 }),
      pasos: () => [`Cada voltio son ${big(n1)} / ${v1} = ${es(n1 / v1)} vueltas`, `Salida: ${v2} V × ${es(n1 / v1)} = ${es(n2)} vueltas`, `Potencia: ${v2} V × ${i2} A = ${v2 * i2} W`, `Entrada: ${v2 * i2} W / ${v1} V = ${es(i1)} A`],
      tip: 'Mira cuántas vueltas tocan a cada voltio en la entrada. En la salida tocan las mismas.',
    };
  }),
  rectificador: reto('rectificador', 1, (seed) => {
    const v = vary(seed, [12, 15]), i = vary(seed + 1, [0.5, 1]), max = vary(seed + 2, [1.2, 2.5]), C = [470, 1000, 2200, 4700, 10000], alto = v * Math.SQRT2 - 1.4;
    const dv = (c: number) => i / (100 * c * 1e-6), justo = C.find((c) => dv(c) <= max)!;
    return {
      title: 'La emisora zumba',
      text: `La fuente de la emisora se hizo con un transformador, un puente de diodos y un condensador pequeño. Se oye un zumbido de fondo: la tensión baja y sube cien veces por segundo. No puede variar más de ${es(max)} V.`,
      ask: 'Di hasta qué tensión se llena el condensador, elige el más pequeño que quita el zumbido, y di cuánto variará con él.',
      mide: { puntos: [dato('v', 'Alterna a la salida del transformador', v, 'V'), dato('i', 'Corriente que gasta la emisora', i, 'A')] },
      slots: [dice('alto', 'Tensión más alta', 'V', 'El pico de la alterna, menos los dos diodos por los que pasa siempre: 1,4 V'), { id: 'c', name: 'Condensador', unit: 'µF', opts: opt(C, (q) => `${big(q)} µF`) }, dice('dv', 'Lo que varía', 'V', 'Entre recarga y recarga pasan 10 ms')],
      goals: [{ k: 'dv', max, unit: 'V', name: 'Sigue zumbando: la tensión varía' }, barato('Quita el zumbido, pero hay uno más pequeño que también')], key: { c: justo },
      piezas: ['puente', 'electrolitico'],
      calc: (p) => ({ alto, dv: dv(p.c), barato: p.c > justo ? 0 : 1 }),
      pasos: (p) => [`Pico: ${v} V × 1,414 = ${es(v * Math.SQRT2)} V, menos 1,4 de los diodos: ${es(alto)} V`, `En 10 ms, la emisora saca ${es(i)} A × 0,01 s = ${es(i * 0.01)} C`, `Varía: ${es(i * 0.01)} C / ${big(p.c)} µF = ${es(dv(p.c))} V`],
      tip: 'Lo que baja el condensador es la carga que le sacan entre dos recargas, dividida por su capacidad.',
    };
  }),
  pullup: reto('pullup', 1, (seed) => {
    const rf = vary(seed, [22000, 47000, 100000]), R = [1000, 4700, 10000, 47000, 100000], v = (r: number) => (3.3 * rf) / (rf + r), vale = (r: number) => 3.3 / r <= 0.001 && v(r) >= 2.31;
    return {
      title: 'El timbre del almacén suena solo',
      text: 'El pulsador del timbre une la entrada del micro con masa. Cuando nadie lo toca, la entrada queda al aire, y los días húmedos el timbre suena solo: por la caja mojada se escapa algo de corriente a masa.',
      ask: 'Elige la resistencia que sujeta la entrada en alto. Sin pulsar tienen que quedar 2,31 V o más, y al pulsar no puede gastar más de 1 mA. Di qué tensión queda sin pulsar.',
      mide: { puntos: [dato('vcc', 'Tensión del micro', 3.3, 'V'), dato('rf', 'Lo que resiste la caja mojada hasta masa', rf / 1000, 'kΩ')] },
      slots: [{ id: 'r', name: 'Resistencia', unit: 'Ω', opts: opt(R, kohm) }, { id: 'v', name: 'Tensión sin pulsar', unit: 'V', of: { part: 'fuga', read: 'v' }, tol: 0.03, help: 'Con la fuga forma un divisor' }],
      goals: [{ k: 'v', part: 'fuga', min: 2.31, name: 'El micro lee un cero sin que nadie pulse' }, { k: 'pulsa', max: 1, unit: 'mA', name: 'Al pulsar gasta demasiado' }],
      key: { r: [...R].reverse().find(vale)! },
      piezas: ['pulsador', 'resistencia'],
      wire: (p) => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: 3.3, r: 0.01 }, { id: 'r', kind: 'res', a: 1, b: 2, r: p.r }, { id: 'fuga', kind: 'res', a: 2, b: 0, r: rf }],
      mas: (p) => ({ pulsa: 3300 / p.r }),
      pasos: (p) => [`Sin pulsar: 3,3 V × ${es(rf / 1000)} / (${es(p.r / 1000)} + ${es(rf / 1000)}) = ${es(v(p.r))} V`, `Al pulsar: 3,3 V / ${kohm(p.r)} = ${es(3300 / p.r)} mA`],
      tip: 'Cuanto más pequeña, mejor sujeta, pero más gasta al pulsar. Busca la mayor que aún aguanta la humedad.',
    };
  }),
  binario: reto('binario', 1, (seed) => {
    const n = vary(seed, [178, 201, 150, 229]), hasta = vary(seed + 1, [200, 900, 3500]), B = [8, 10, 12, 16], justo = B.find((q) => 2 ** q > hasta)!;
    const bits = n.toString(2), suma = [...bits].map((q, k) => (q === '1' ? 2 ** (bits.length - 1 - k) : 0)).filter(Boolean);
    return {
      title: 'Los ocho interruptores de la compuerta',
      text: `La compuerta del río se identifica con ocho interruptores: arriba es 1 y abajo es 0. El mando nuevo pide su número normal. Además, el mando tiene que contar hasta ${big(hasta)} aperturas.`,
      ask: 'Di qué número marcan los interruptores, y elige el contador más pequeño al que le quepan esas aperturas.',
      mide: { puntos: [dato('b', 'Los interruptores, de izquierda a derecha', +bits, '')] },
      slots: [dice('n', 'El número de la compuerta', '', 'El de más a la derecha vale 1; cada uno hacia la izquierda, el doble'), { id: 'q', name: 'Contador', unit: 'bits', opts: opt(B, (v) => `${v} bits`) }],
      goals: [{ k: 'cabe', min: hasta, unit: 'aperturas', name: 'Se queda corto: como mucho cuenta' }, barato('Cabe, pero hay un contador más pequeño que también vale')], key: { q: justo },
      piezas: ['integrado', 'micro'],
      calc: (p) => ({ n, cabe: 2 ** p.q - 1, barato: p.q > justo ? 0 : 1 }),
      pasos: (p) => [`Las cifras valen 128, 64, 32, 16, 8, 4, 2 y 1`, `Están arriba: ${suma.join(' + ')} = ${n}`, `Con ${p.q} bits se llega a ${big(2 ** p.q - 1)}, y hacen falta ${big(hasta)}`],
      tip: 'Escribe debajo de cada interruptor lo que vale y suma solo los que están a 1.',
    };
  }),
  logica: reto('logica', 1, (seed) => {
    const P: [string, (a: number, b: number) => number][] = [['Y (AND)', (a, b) => a & b], ['O (OR)', (a, b) => a | b], ['NO-Y (NAND)', (a, b) => 1 - (a & b)], ['O exclusiva (XOR)', (a, b) => a ^ b]];
    const W: [string, string][] = [
      ['La bomba arranca sola con el aljibe vacío', 'La bomba solo puede arrancar si hay agua (A) y además hay batería (B).'],
      ['Solo una puerta avisa', 'La luz del almacén tiene que encenderse si se abre la puerta de delante (A) o la de atrás (B), o las dos.'],
      ['La alarma que no se calla', 'La alarma tiene que sonar siempre, salvo cuando la verja (A) y el gallinero (B) están los dos cerrados.'],
      ['Dos interruptores para una luz', 'La luz de la escalera tiene un interruptor abajo (A) y otro arriba (B): tiene que encenderse cuando están en posiciones distintas.'],
    ];
    const w = vary(seed, [0, 1, 2, 3]), a = vary(seed + 1, [0, 1]), b = vary(seed + 2, [0, 1]), T = [[0, 0], [0, 1], [1, 0], [1, 1]];
    const fallos = (g: number) => T.filter(([x, y]) => P[g][1](x, y) !== P[w][1](x, y)).length;
    return {
      title: W[w][0], text: `${W[w][1]} Un 1 es que sí y un 0 es que no.`,
      ask: 'Elige la puerta que lo cumple siempre, y di qué da ahora mismo con lo que marcan los dos cables.',
      mide: { puntos: [dato('a', 'Cable A', a, ''), dato('b', 'Cable B', b, '')] },
      slots: [elige('g', 'Puerta', P.map(([n], k) => [k, n])), dice('sal', 'Lo que da ahora', '', 'Un 1 o un 0')],
      goals: [{ k: 'fallos', max: 0, unit: 'de los 4 casos', name: 'Esa puerta no hace lo que se pide en' }], key: { g: w },
      piezas: ['integrado', 'pulsador'],
      calc: (p) => ({ fallos: fallos(p.g ?? 0), sal: P[p.g ?? 0][1](a, b) }),
      pasos: (p) => [...T.map(([x, y]) => `A = ${x} y B = ${y}: da ${P[p.g][1](x, y)}${P[p.g][1](x, y) === P[w][1](x, y) ? '' : `, y tenía que dar ${P[w][1](x, y)}`}`), `Ahora, con A = ${a} y B = ${b}: da ${P[p.g][1](a, b)}`],
      tip: 'Escribe los cuatro casos posibles de A y B, pon al lado lo que tiene que salir, y busca la puerta que da eso mismo.',
    };
  }),
  micro: reto('micro', 1, (seed) => {
    const n = vary(seed, [8, 12, 16]), i = vary(seed + 1, [10, 15, 19]), total = n * i, cabe = total <= 200 ? 1 : 0;
    return {
      title: 'El panel de luces apaga el micro',
      text: 'El panel de la casa común enciende un LED por cada zona, cada uno en su pata del micro. Con pocas luces va bien; con todas, el micro se reinicia. Su hoja dice: 20 mA por pata y 200 mA el chip entero.',
      ask: 'Di cuánta corriente sale del micro con todas encendidas, y si puede con ellas él solo.',
      mide: { puntos: [dato('n', 'LED que hay en el panel', n, ''), dato('i', 'Corriente de cada uno', i, 'mA')] },
      slots: [dice('total', 'Corriente total', 'mA'), elige('q', 'Cómo se conectan', [[1, 'Directos a las patas'], [0, 'Cada uno con su transistor']])],
      goals: [bien('Compara el total con lo que aguanta el chip entero, no solo cada pata')], key: { q: cabe },
      calc: (p) => ({ total, bien: p.q === cabe ? 1 : 0 }),
      pasos: () => [`Cada pata da ${i} mA, y aguanta 20: por ahí va bien`, `El chip entero: ${n} × ${i} = ${total} mA, y aguanta 200`, cabe ? 'Cabe: el fallo no es de corriente, hay que mirar la alimentación' : 'No cabe: la corriente tiene que venir de la fuente, por transistores'],
      tip: 'Hay dos límites, el de cada pata y el del chip. Tienen que cumplirse los dos.',
    };
  }),

  reactancia: reto('reactancia', 2, (seed) => {
    const c = vary(seed, [4.7, 10, 22]), x = (f: number) => 1 / (2 * Math.PI * f * c * 1e-6);
    return {
      title: 'El altavoz de los agudos se quema',
      text: 'El altavoz de los agudos es de 8 Ω y los graves lo rompen. En serie con él va un condensador, que tiene que frenar lo lento y dejar pasar lo rápido.',
      ask: 'Di cuánto frena ese condensador a un grave de 50 Hz y a un agudo de 5.000 Hz.',
      mide: { puntos: [dato('c', 'Condensador que hay puesto', c, 'µF')] },
      slots: [dice('x1', 'Lo que resiste a 50 Hz', 'Ω', 'Xc = 1 / (6,283 · f · C), con C en faradios'), dice('x2', 'Lo que resiste a 5.000 Hz', 'Ω')],
      key: {}, piezas: ['ceramico', 'bobina'],
      wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: 12 }, { id: 'c', kind: 'cap', a: 1, b: 2, cap: c * 1e-6 }, { id: 'altavoz', kind: 'res', a: 2, b: 0, r: 8 }],
      calc: () => ({ x1: x(50), x2: x(5000) }),
      pasos: () => [`A 50 Hz: 1.000.000 / (6,283 × 50 × ${es(c)} µF) = ${es(x(50))} Ω, mucho más que el altavoz: el grave casi no pasa`, `A 5.000 Hz, cien veces más rápido, frena cien veces menos: ${es(x(5000))} Ω, y el agudo pasa`],
      tip: 'Haz la cuenta una vez. Cien veces más frecuencia es cien veces menos freno.',
    };
  }),
  resonancia: reto('resonancia', 2, (seed) => {
    const l = vary(seed, [100, 200]), bueno = vary(seed + 1, [100, 220, 470]), C = [47, 100, 220, 470], f = (c: number) => 1 / (2 * Math.PI * Math.sqrt(l * 1e-6 * c * 1e-12)) / 1000, busca = Math.round(f(bueno) / 10) * 10;
    return {
      title: 'La emisora del otro valle',
      text: `Al otro lado de la sierra emiten en ${big(busca)} kHz. La radio del almacén tiene su bobina, pero le falta el condensador que elige la emisora.`,
      ask: 'Elige el condensador que la sintoniza, con un 3 % de margen, y di en qué frecuencia resuena.',
      mide: { puntos: [dato('l', 'Bobina de la antena', l, 'µH')] },
      slots: [{ id: 'c', name: 'Condensador', unit: 'pF', opts: opt(C, (v) => `${v} pF`) }, { ...dice('f', 'Frecuencia', 'kHz', 'Pasa la bobina a henrios y el condensador a faradios'), tol: 0.02 }],
      goals: [{ k: 'f', min: busca * 0.97, unit: 'kHz', name: 'Se queda por debajo de la emisora' }, { k: 'f', max: busca * 1.03, unit: 'kHz', name: 'Se queda por encima de la emisora' }],
      key: { c: bueno }, piezas: ['bobina', 'ceramico'],
      calc: (p) => ({ f: f(p.c) }),
      pasos: (p) => { const lc = Math.sqrt(l * 1e-6 * p.c * 1e-12) * 1e9; return [`L · C = ${l} µH × ${p.c} pF, y su raíz son ${es(lc)} ns`, `Una vuelta entera: 6,283 × ${es(lc)} = ${es(2 * Math.PI * lc)} ns`, `Frecuencia: 1.000.000 / ${es(2 * Math.PI * lc)} = ${es(f(p.c))} kHz, y la emisora está en ${big(busca)}`]; },
      tip: 'Con cuatro veces más condensador, la frecuencia baja a la mitad. Prueba uno y corrige.',
    };
  }),
  amplificador: reto('amplificador', 2, (seed) => {
    const vcc = vary(seed, [9, 12]), pide = vary(seed + 1, [20, 40]), re = 100, ic = 0.001, R = [1000, 2200, 4700, 10000, 22000];
    const cuenta = (r: number) => ({ g: r / re, vc: Math.max(0.1, vcc - ic * r) }), vale = (r: number) => cuenta(r).g >= pide && cuenta(r).vc >= 3;
    return {
      title: 'El micrófono de la asamblea no se oye',
      text: `El micrófono da muy poca señal y hay que amplificarla ${pide} veces o más con un transistor. En reposo pasa 1 mA por él, y en su emisor hay 100 Ω, contando los 26 que pone el propio transistor.`,
      ask: 'Elige la resistencia del colector. En reposo, el colector tiene que quedar a 3 V o más, para que la señal tenga sitio donde moverse. Di cuánto amplifica y a qué tensión queda.',
      mide: { puntos: [dato('vcc', 'Tensión de la alimentación', vcc, 'V'), dato('ic', 'Corriente en reposo', 1, 'mA')] },
      slots: [{ id: 'r', name: 'Resistencia del colector', unit: 'Ω', opts: opt(R, kohm) }, dice('g', 'Amplifica', 'veces'), dice('vc', 'Tensión del colector en reposo', 'V')],
      goals: [{ k: 'g', min: pide, unit: 'veces', name: 'No llega a oírse: solo amplifica' }, { k: 'vc', min: 3, unit: 'V', name: 'La señal choca con el suelo y sale rota: en reposo queda a' }],
      key: { r: R.find(vale)! },
      calc: (p) => cuenta(p.r),
      pasos: (p) => [`Amplifica: ${kohm(p.r)} / 100 Ω = ${es(cuenta(p.r).g)} veces`, `En la resistencia se quedan 1 mA × ${kohm(p.r)} = ${es(ic * p.r)} V`, ic * p.r >= vcc ? `Son más de los ${vcc} V que hay: el transistor se queda aplastado abajo, a unos 0,1 V` : `El colector queda a ${vcc} − ${es(ic * p.r)} = ${es(cuenta(p.r).vc)} V`],
      tip: 'Más resistencia amplifica más, pero también baja más la tensión de reposo. Hay que cumplir las dos cosas.',
    };
  }),
  opamp: reto('opamp', 2, (seed) => {
    const mv = vary(seed, [20, 50, 100]), R = [10, 27, 56, 150, 470], cuenta = (r: number) => ({ vo: Math.min(5, (mv / 1000) * (1 + r)) }), vale = (r: number) => cuenta(r).vo <= 3.3 && cuenta(r).vo >= 2.5;
    return {
      title: 'La báscula del grano no pasa de cero',
      text: 'La célula de carga del granero da unos pocos milivoltios con el silo lleno, y el aparato que la lee trabaja de 0 a 3,3 V. Va con un operacional alimentado a 5 V; la resistencia que va a masa, R1, es de 1 kΩ.',
      ask: 'Elige R2 para que el silo lleno dé entre 2,5 y 3,3 V, y di cuánto saldrá.',
      mide: { puntos: [dato('mv', 'Señal con el silo lleno', mv, 'mV')] },
      slots: [{ id: 'r', name: 'R2', unit: 'kΩ', opts: opt(R, (v) => `${v} kΩ`) }, dice('vo', 'Tensión con el silo lleno', 'V', 'G = 1 + R2 / R1')],
      goals: [{ k: 'vo', max: 3.3, unit: 'V', name: 'Se sale de lo que puede leer el aparato' }, { k: 'vo', min: 2.5, unit: 'V', name: 'Desaprovecha casi todo el margen: solo llega a' }],
      key: { r: R.find(vale)! }, piezas: ['operacional', 'resistencia'],
      calc: (p) => cuenta(p.r),
      pasos: (p) => [`Amplifica: 1 + ${p.r} / 1 = ${p.r + 1} veces`, `Salida: ${mv} mV × ${p.r + 1} = ${es((mv * (p.r + 1)) / 1000)} V`, ...((mv * (p.r + 1)) / 1000 > 5 ? ['Pero está alimentado a 5 V y no puede dar más: se queda en 5 V'] : [])],
      tip: 'Divide 3 V entre la señal para saber cuánto amplificar, quítale 1 y ya tienes R2 en kilohmios.',
    };
  }),
  comparador: reto('comparador', 2, (seed) => {
    const w = vary(seed, [0, 1, 2]), [lo, hi] = [[10.6, 11.1], [11.5, 12], [9.9, 10.4]][w], R = [22, 27, 30, 33, 47], vc = (r: number) => (2.5 * (100 + r)) / r;
    return {
      title: 'Las baterías se mueren de vaciarse',
      text: `Nadie apaga nada y las baterías se vacían hasta el fondo. Se pone un comparador que corta solo: compara 2,5 V fijos con un trozo de la tensión de la batería, sacado con un divisor de 100 kΩ arriba y R2 abajo. Tiene que cortar entre ${es(lo)} y ${es(hi)} V.`,
      ask: 'Elige R2 y di a qué tensión de la batería cortará.',
      mide: { puntos: [dato('ref', 'Referencia fija', 2.5, 'V'), dato('r1', 'Resistencia de arriba', 100, 'kΩ')] },
      slots: [{ id: 'r', name: 'R2', unit: 'kΩ', opts: opt(R, (v) => `${v} kΩ`) }, { ...dice('vc', 'Corta a', 'V', 'La tensión de batería que deja justo 2,5 V en el punto del medio'), tol: 0.015 }],
      goals: [{ k: 'vc', min: lo, unit: 'V', name: 'Corta demasiado tarde, con la batería ya dañada' }, { k: 'vc', max: hi, unit: 'V', name: 'Corta demasiado pronto y desaprovecha la batería' }],
      key: { r: [30, 27, 33][w] }, piezas: ['operacional', 'celda'],
      calc: (p) => ({ vc: vc(p.r) }),
      pasos: (p) => [`Por R2 pasan 2,5 V / ${p.r} kΩ = ${es(2500 / p.r)} µA justo al cortar`, `Las dos resistencias suman ${100 + p.r} kΩ`, `Corta a ${es(2500 / p.r)} µA × ${100 + p.r} kΩ = ${es(vc(p.r))} V`],
      tip: 'Dale la vuelta al divisor: V batería = 2,5 · (100 + R2) / R2.',
    };
  }, ['battery']),
  temporizador: reto('temporizador', 2, (seed) => {
    const w = vary(seed, [0, 1, 2]), quiere = [0.5, 1, 2][w], R = [10, 33, 68, 150, 330], t = (r: number) => 0.693 * (1 + 2 * r) * 0.01;
    return {
      title: 'La baliza del puente',
      text: `La baliza del puente tiene que dar un destello cada ${es(quiere)} s para que se vea de noche. Se hace con un 555. Ya están puestos el condensador y R1.`,
      ask: 'Elige R2 para acercarte a ese ritmo, con un 10 % de margen, y di cuánto dura cada vuelta.',
      mide: { puntos: [dato('c', 'Condensador', 10, 'µF'), dato('r1', 'R1', 1, 'kΩ')] },
      slots: [{ id: 'r', name: 'R2', unit: 'kΩ', opts: opt(R, (v) => `${v} kΩ`) }, dice('t', 'Lo que dura una vuelta', 's', 'Kilohmios por microfaradios dan milisegundos')],
      goals: [{ k: 't', max: quiere * 1.1, unit: 's', name: 'Va demasiado lenta' }, { k: 't', min: quiere * 0.9, unit: 's', name: 'Va demasiado rápida' }],
      key: { r: [33, 68, 150][w] }, piezas: ['temporizador', 'electrolitico'],
      calc: (p) => ({ t: t(p.r) }),
      pasos: (p) => [`R1 + 2 · R2 = 1 + 2 × ${p.r} = ${1 + 2 * p.r} kΩ`, `T = 0,693 × ${1 + 2 * p.r} kΩ × 10 µF = ${es(t(p.r) * 1000)} ms, o sea ${es(t(p.r))} s`],
      tip: 'R1 casi no cuenta. Cada kilohmio de R2 añade unos 14 milisegundos.',
    };
  }),
  pwm: reto('pwm', 2, (seed) => {
    const r = vary(seed, [3, 4]), quiere = vary(seed + 1, [12, 18, 24]), v = 12, lleno = (v * v) / r, d = (quiere / lleno) * 100;
    return {
      title: 'La manta de semillas las cuece',
      text: `La manta que calienta las semillas va a toda potencia y las cuece. Necesitan ${quiere} W, y se regula encendiéndola y apagándola mil veces por segundo con un MOSFET.`,
      ask: 'Di qué parte del tiempo tiene que estar encendida y qué corriente media gastará.',
      mide: { puntos: [dato('v', 'Tensión de la línea', v, 'V'), dato('r', 'Resistencia de la manta', r, 'Ω')] },
      slots: [dice('d', 'Tiempo encendida', '%', 'Compara lo que necesita con lo que da a toda potencia'), dice('im', 'Corriente media', 'A')],
      key: {}, piezas: ['mosfet', 'micro'],
      wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: v }, { id: 'manta', kind: 'res', a: 1, b: 2, r }, { id: 'm', kind: 'mosfet', a: 2, b: 0, r: 0.01 }],
      calc: () => ({ d, im: ((d / 100) * v) / r }),
      pasos: () => [`A toda potencia: ${v}² / ${r} = ${es(lleno)} W`, `Encendida: ${quiere} / ${es(lleno)} = ${es(d)} % del tiempo`, `Cuando está encendida pasan ${v} / ${r} = ${es(v / r)} A; de media, ${es(((d / 100) * v) / r)} A`],
      tip: 'Saca primero lo que da encendida del todo. La parte que necesitas es la parte del tiempo.',
    };
  }),
  motor: reto('motor', 2, (seed) => {
    const w = vary(seed, [0, 1, 2]), r = [0.5, 0.8, 1.2][w], i = vary(seed + 1, [2, 3]), v = 12, ia = v / r, D = [5, 12, 20, 30], justo = D.find((q) => q >= ia)!;
    return {
      title: 'El motor de la compuerta quema transistores',
      text: 'El motor de la compuerta gasta poco cuando gira, y le pusieron transistores para esa corriente. Se queman siempre en el mismo momento: al arrancar.',
      ask: 'Di qué corriente pide al arrancar, elige los transistores más pequeños que la aguantan, y di qué tensión genera el motor cuando gira.',
      mide: { puntos: [dato('v', 'Tensión de la línea', v, 'V'), dato('r', 'Resistencia del motor, parado', r, 'Ω'), dato('i', 'Corriente cuando ya gira', i, 'A')] },
      slots: [dice('ia', 'Corriente al arrancar', 'A', 'Parado, un motor es solo un hilo'), { id: 'q', name: 'Transistores', unit: 'A', opts: opt(D, (q) => `De ${q} A`) }, dice('e', 'Tensión que genera girando', 'V', 'Lo que falta: la línea, menos lo que se queda en el hilo')],
      goals: [{ k: 'aguanta', min: ia, unit: 'A', name: 'Se queman al arrancar: solo aguantan' }, barato('Aguantan, pero los hay más pequeños que también')], key: { q: justo },
      piezas: ['motor', 'mosfet'],
      wire: () => [{ id: 'linea', kind: 'src', a: 1, b: 0, v: v }, { id: 'motor', kind: 'res', a: 1, b: 2, r }, { id: 'm', kind: 'mosfet', a: 2, b: 0, r: 0.01 }],
      calc: (p) => ({ ia, e: v - i * r, aguanta: p.q, barato: p.q > justo ? 0 : 1 }),
      pasos: () => [`Al arrancar: ${v} V / ${es(r)} Ω = ${es(ia)} A`, `Girando, en el hilo se quedan ${i} A × ${es(r)} Ω = ${es(i * r)} V`, `El motor genera ${v} − ${es(i * r)} = ${es(v - i * r)} V, y por eso ya casi no traga corriente`],
      tip: 'La corriente de arranque es la ley de Ohm con la resistencia del hilo. La de giro no sirve para elegir.',
    };
  }, ['pump']),
  buck: reto('buck', 2, (seed) => {
    const vin = vary(seed, [12, 24]), khz = vary(seed + 1, [100, 300]), vo = 5, d = vo / vin, L = [10, 33, 100, 330], di = (l: number) => ((vin - vo) * d) / (khz * 1e3 * l * 1e-6), justo = L.find((l) => di(l) <= 0.6)!;
    return {
      title: 'Cargar los móviles sin tirar la mitad',
      text: `En la casa común quieren una toma de 5 V y 2 A. Con un regulador lineal se tira en calor más de lo que se usa, así que se monta un reductor conmutado a ${khz} kHz.`,
      ask: 'Di qué parte del tiempo está encendido el interruptor y elige la bobina más pequeña con la que la corriente no sube y baja más de 0,6 A.',
      mide: { puntos: [dato('vin', 'Tensión de la línea', vin, 'V')] },
      slots: [dice('d', 'Tiempo encendido', '%'), { id: 'l', name: 'Bobina', unit: 'µH', opts: opt(L, (v) => `${v} µH`) }, dice('di', 'Lo que sube y baja la corriente', 'A', 'Mientras está encendido, la bobina recibe entrada menos salida: ΔI = V · t / L')],
      goals: [{ k: 'di', max: 0.6, unit: 'A', name: 'La corriente va a tirones: varía' }, barato('Vale, pero hay una bobina más pequeña que también')], key: { l: justo },
      piezas: ['regulador', 'bobina'],
      calc: (p) => ({ d: d * 100, di: di(p.l), barato: p.l > justo ? 0 : 1 }),
      pasos: (p) => [`Encendido: 5 / ${vin} = ${es(d * 100)} % del tiempo`, `Cada vuelta dura 1000 / ${khz} = ${es(1000 / khz)} µs, y está encendido ${es((d * 1000) / khz)} µs`, `La bobina recibe ${vin} − 5 = ${vin - vo} V: sube ${vin - vo} V × ${es((d * 1000) / khz)} µs / ${p.l} µH = ${es(di(p.l))} A`],
      tip: 'La parte del tiempo es la salida entre la entrada. Con el tiempo encendido y los voltios de la bobina sale cuánto sube la corriente.',
    };
  }),
  datos: reto('datos', 2, (seed) => {
    const w = vary(seed, [0, 1, 2]), n = [48, 120, 240][w], B = [2400, 9600, 19200, 57600], t = (b: number) => (n * 10 * 1000) / b, justo = B.find((b) => t(b) <= 100)!;
    return {
      title: 'La estación del tiempo se atasca',
      text: 'La estación del tiempo manda un mensaje diez veces por segundo por un cable largo, y llegan cortados: no ha acabado uno cuando empieza el siguiente. Cuanto más despacio se hable, mejor aguanta el cable.',
      ask: 'Elige la velocidad más baja con la que el mensaje cabe en 100 ms, y di cuánto tarda.',
      mide: { puntos: [dato('n', 'Letras de cada mensaje', n, '')] },
      slots: [{ id: 'b', name: 'Velocidad', unit: 'baudios', opts: opt(B, (v) => `${big(v)} baudios`) }, dice('t', 'Lo que tarda un mensaje', 'ms', 'Cada letra son 8 bits, más uno de aviso y otro de cierre')],
      goals: [{ k: 't', max: 100, unit: 'ms', name: 'Se pisan los mensajes: cada uno tarda' }, barato('Cabe, pero también cabría más despacio')], key: { b: justo },
      piezas: ['micro', 'integrado'],
      calc: (p) => ({ t: t(p.b), barato: p.b > justo ? 0 : 1 }),
      pasos: (p) => [`Bits: ${n} letras × 10 = ${big(n * 10)}`, `Tarda: ${big(n * 10)} / ${big(p.b)} = ${es((n * 10) / p.b)} s, o sea ${es(t(p.b))} ms`],
      tip: 'Los baudios son bits por segundo. Cuenta diez bits por letra.',
    };
  }),
};

export const NOTE_E: Record<string, Note> = {
  carga: {
    ejemplo: ['Un hilo de cobre está lleno de electrones que se pueden mover. Al conectar una pila, todos empujan a la vez.', 'Por una bombilla pasan 0,5 A durante 10 minutos, que son 600 s.', 'Q = I · t = 0,5 · 600 = 300 C.', 'La misma carga en amperios hora: 300 / 3600 = 0,0833 Ah, o sea 83 mAh.', 'La tensión es lo que empuja, la corriente lo que pasa, y la resistencia lo que estorba.'],
    monta: ['En los esquemas la corriente se dibuja del positivo al negativo. Los electrones van al revés, pero las cuentas salen igual.', 'Los electrones avanzan muy despacio, milímetros por segundo. Lo que va rapidísimo es el empujón.'],
    busca: 'qué es la corriente eléctrica electrones culombio amperio',
  },
  kirchhoff: {
    ejemplo: ['A una caja llegan 6 A del cargador, y salen 2 A a una luz y 1,5 A a una radio.', 'Lo que falta sale por el tercer cable: 6 − 2 − 1,5 = 2,5 A.', 'La segunda regla: con 12 V y dos resistencias seguidas que se quedan 7 V y 5 V, la vuelta entera da 12 − 7 − 5 = 0.', 'Si la vuelta no suma cero, hay una medida mal tomada o una pieza que no has visto.'],
    monta: ['Para encontrar una avería, mide la tensión de cada pieza de la vuelta. Donde salga lo que no toca, ahí está el fallo.'],
    busca: 'leyes de Kirchhoff nudos y mallas ejercicio resuelto',
  },
  interna: {
    ejemplo: ['Una pila marca 9 V sola y 8,4 V al dar 0,3 A.', 'Baja 0,6 V: r = 0,6 / 0,3 = 2 Ω.', 'Si le pides 1 A se quedaría en 9 − 1 · 2 = 7 V.', 'Con las puntas en corto daría como mucho 9 / 2 = 4,5 A.'],
    monta: ['Una batería se prueba siempre con carga. En vacío, una muerta puede marcar como una nueva.', 'Mide en los bornes de la batería, no en el cable: si no, mides también lo que se pierde en él.'],
    busca: 'resistencia interna de una batería cómo medirla',
  },
  cuerpo: {
    ejemplo: ['Con 24 V y las manos secas, unos 20.000 Ω: 24 / 20.000 = 0,0012 A, o sea 1,2 mA. Se nota apenas un cosquilleo.', 'Con 230 V y las manos mojadas, unos 1.500 Ω: 230 / 1.500 = 0,153 A, o sea 153 mA. Eso mata.', 'La resistencia de la piel no es fija: baja con el agua, con el sudor y con la propia tensión.', 'El camino también cuenta: de mano a mano pasa por el pecho.'],
    monta: ['Antes de tocar: cortar, comprobar con el aparato que no hay tensión, y asegurarse de que nadie pueda volver a darla.', 'Un condensador grande sigue cargado después de desenchufar. Se descarga con una resistencia y se comprueba.', 'El diferencial solo nota lo que se escapa al suelo. Si tocas los dos cables a la vez, no corta.', 'Un fusible protege el cable, no a la persona: a ti te mata mucha menos corriente de la que hace falta para fundirlo.', 'Si alguien está enganchado, no se le toca: primero se corta la corriente, y después se llama al 112.'],
    busca: 'efectos de la corriente en el cuerpo humano diferencial 30 mA',
  },
  filtro: {
    ejemplo: ['Una resistencia de 1 kΩ y un condensador de 100 nF.', 'fc = 1 / (6,283 · 1.000 · 0,0000001) = 1.592 Hz.', 'A esa frecuencia la señal sale al 71 %. A diez veces más, al 10 %.', 'Por debajo de 159 Hz casi ni se entera de que hay un filtro.'],
    monta: ['El condensador va pegado a la entrada que se quiere limpiar, con el camino a masa lo más corto posible.', 'Cambiando de sitio la resistencia y el condensador se hace lo contrario: pasa lo rápido y se queda lo lento.'],
    busca: 'filtro RC paso bajo frecuencia de corte explicado',
  },
  sensor: {
    ejemplo: ['Una fotorresistencia con una resistencia de 4,7 kΩ hasta 5 V. En el medio se miden 2 V.', 'En la fija quedan 5 − 2 = 3 V, así que pasan 3 / 4.700 = 0,638 mA.', 'La fotorresistencia vale 2 / 0,000638 = 3.133 Ω.', 'De noche subiría a cientos de kilohmios, y el punto del medio se iría casi a 5 V.'],
    monta: ['La resistencia fija se elige parecida a lo que vale el sensor en la zona que te interesa: ahí es donde más se nota el cambio.', 'La corriente calienta al propio termistor. Con resistencias de miles de ohmios ese error no se nota.'],
    busca: 'termistor NTC divisor de tensión calcular temperatura',
  },
  zener: {
    ejemplo: ['Línea de 18 V, zener de 12 V y una carga que gasta 5 mA.', 'Con 390 Ω pasan (18 − 12) / 390 = 0,0154 A, o sea 15,4 mA.', 'Al zener le quedan 15,4 − 5 = 10,4 mA: de sobra para sujetar.', 'Sin carga se traga los 15,4 mA: 12 · 0,0154 = 0,185 W.'],
    monta: ['Va al revés que un diodo normal: la raya, hacia el positivo.', 'Sirve para poca corriente. Para dar más de unas decenas de miliamperios se usa un regulador.'],
    busca: 'diodo zener como regulador resistencia limitadora cálculo',
  },
  transistor: {
    ejemplo: ['Una sirena de 200 mA mandada desde una salida de 5 V.', 'Para abrirlo del todo, una décima parte en la base: 200 / 10 = 20 mA.', 'Rb = (5 − 0,7) / 0,02 = 215 Ω: se pone de 200.', 'Abierto se queda con 0,2 V: calienta 0,2 · 0,2 = 0,04 W, nada.', 'A medio abrir, con 6 V encima, serían 6 · 0,2 = 1,2 W, y uno pequeño se quema.'],
    monta: ['NPN: el emisor a masa, y la carga entre el positivo y el colector. PNP es lo mismo del revés.', 'Si la carga es una bobina, un relé o un motor, lleva su diodo en paralelo.', 'Mira la hoja para saber qué pata es cada una: dos transistores iguales por fuera pueden tenerlas cambiadas.'],
    busca: 'transistor NPN como interruptor calcular resistencia de base',
  },
  opto: {
    ejemplo: ['Un optoacoplador con un CTR del 80 % y 5 mA en su LED.', 'A la salida puede tragar 5 · 0,8 = 4 mA.', 'Con una resistencia de 2,2 kΩ a 3,3 V hacen falta 3,3 / 2.200 = 0,0015 A, o sea 1,5 mA: sobra.', 'El CTR baja con los años, así que se deja margen del doble.'],
    monta: ['Las masas de los dos lados no se unen nunca. Si se unen, el optoacoplador no sirve de nada.', 'En la placa se deja un hueco sin cobre debajo de él, para que nada salte de un lado a otro.'],
    busca: 'optoacoplador PC817 cómo funciona CTR aislamiento',
  },
  alterna: {
    ejemplo: ['Un enchufe de 120 V eficaces y 60 Hz.', 'Pico: 120 · 1,414 = 170 V.', 'De la punta de arriba a la de abajo hay 340 V.', 'Cada vuelta dura 1 / 60 = 0,0167 s, o sea 16,7 ms.', 'Una estufa calienta igual con 120 V eficaces de alterna que con 120 V de continua: eso es lo que significa eficaz.'],
    monta: ['En el multímetro, alterna es la V con la onda y continua, la V con la raya. En la escala equivocada marca cero, y cero no quiere decir que no haya tensión.', 'Los condensadores y los diodos se eligen por el pico, nunca por lo que marca el aparato.'],
    busca: 'valor eficaz RMS y valor pico corriente alterna',
  },
  trafo: {
    ejemplo: ['Un transformador de 230 V a 9 V, con 1.840 vueltas a la entrada.', 'Por voltio: 1.840 / 230 = 8 vueltas.', 'Salida: 9 · 8 = 72 vueltas.', 'Si da 3 A, son 27 W: a la entrada pide 27 / 230 = 0,117 A.'],
    monta: ['Solo funciona con alterna. Con continua, el bobinado es un hilo de cobre y se quema.', 'Las pérdidas son reales: se le dan un 5 % más de vueltas a la salida.', 'El lado de pocas vueltas lleva hilo grueso, porque ahí va mucha corriente.'],
    busca: 'transformador relación de vueltas cómo funciona',
  },
  rectificador: {
    ejemplo: ['Transformador de 9 V y una carga de 0,2 A, con 1.000 µF.', 'Pico: 9 · 1,414 = 12,7 V, menos 1,4 de los diodos: 11,3 V.', 'Entre recargas pasan 10 ms: se van 0,2 · 0,01 = 0,002 C.', 'Baja 0,002 / 0,001 = 2 V: va y viene entre 11,3 y 9,3 V.'],
    monta: ['En el puente, las patas con la onda son la entrada de alterna, y las marcadas + y −, la salida.', 'Detrás suele ir un regulador, que quita lo que queda de ondulación. Tiene que recibir siempre más tensión de la que da.', 'El condensador sigue cargado al desenchufar.'],
    busca: 'puente rectificador con condensador de filtro rizado',
  },
  pullup: {
    ejemplo: ['Una entrada a 5 V con 10 kΩ hasta el positivo y una fuga de 90 kΩ.', 'V = 5 · 90 / (10 + 90) = 4,5 V: se lee un 1 sin dudas.', 'Al pulsar gasta 5 / 10.000 = 0,0005 A, o sea 0,5 mA.', 'Con 1 MΩ quedaría en 5 · 90 / 1.090 = 0,413 V: se leería un 0 sin tocar nada.'],
    monta: ['Lo normal son 10 kΩ. Muchos micros traen una dentro, de unos 30 a 50 kΩ, que se activa por programa.', 'Un pulsador rebota: al apretar da varios golpes en milésimas. Se quita con un condensador o esperando unos milisegundos.'],
    busca: 'resistencia pull-up y pull-down pulsador microcontrolador',
  },
  binario: {
    ejemplo: ['El número 1101, leído de derecha a izquierda: 1, 2, 4 y 8.', 'Hay un 1 en el 8, en el 4 y en el 1: 8 + 4 + 1 = 13.', 'Al revés, el 20: 16 + 4, o sea 10100.', 'Con 5 cifras se cuentan 32 cosas, del 0 al 31.'],
    monta: ['Ocho bits son un byte. En hexadecimal, cada cifra resume cuatro bits: 1111 es F.', 'Un contador que llega a su tope vuelve a cero sin avisar. Es un fallo clásico en los programas.'],
    busca: 'sistema binario explicado convertir a decimal',
  },
  logica: {
    ejemplo: ['Un horno que solo enciende con la puerta cerrada (A) y el reloj en marcha (B).', 'Los cuatro casos: 0 y 0 da 0, 0 y 1 da 0, 1 y 0 da 0, 1 y 1 da 1.', 'Solo enciende con las dos: es una puerta Y.', 'Con la O bastaría una: tres de los cuatro casos = 1, y encendería con la puerta abierta.'],
    monta: ['Un 1 no es una tensión exacta: a 5 V vale cualquier cosa por encima de unos 3,5 V, y es un 0 por debajo de 1,5.', 'Las entradas que no se usan se atan a masa o al positivo. Al aire, el chip gasta más y hace cosas raras.', 'Con puertas NO-Y se pueden hacer todas las demás.'],
    busca: 'puertas lógicas AND OR NAND XOR tabla de verdad',
  },
  micro: {
    ejemplo: ['Un micro con 5 zumbadores de 30 mA.', 'Cada pata daría 30 mA y aguanta 20: ya no vale, aunque el total sea 5 · 30 = 150 mA.', 'Con un transistor por zumbador, la pata solo da 3 mA.', 'El total del micro baja a 5 · 3 = 15 mA.'],
    monta: ['Pegado a cada pata de alimentación va un condensador de 100 nF. Sin él, el micro se reinicia cuando cambia algo.', 'Una pata de 3,3 V no se conecta a una señal de 5 V sin un divisor.', 'Un programa que se cuelga se recupera solo con el perro guardián: un reloj que reinicia el chip si nadie lo toca.'],
    busca: 'corriente máxima por pin microcontrolador transistor driver',
  },
  reactancia: {
    ejemplo: ['Un condensador de 1 µF a 1.000 Hz.', 'Xc = 1 / (6,283 · 1.000 · 0,000001) = 159 Ω.', 'Una bobina de 10 mH a la misma frecuencia: XL = 6,283 · 1.000 · 0,01 = 62,8 Ω.', 'Al doblar la frecuencia, el condensador frena la mitad y la bobina, el doble.'],
    monta: ['Un condensador frena pero no se calienta como una resistencia: guarda energía y la devuelve.', 'Los electrolíticos llevan polaridad. Para una señal de sonido se usan los que no la tienen.'],
    busca: 'reactancia capacitiva e inductiva explicada',
  },
  resonancia: {
    ejemplo: ['Una bobina de 1 mH y un condensador de 1 µF.', 'L · C = 0,001 · 0,000001, y su raíz es 0,0000316 s.', 'f = 1 / (6,283 · 0,0000316) = 5.033 Hz.', 'Es como un columpio: empujando a su ritmo, con poco sube mucho.'],
    monta: ['Las radios antiguas giran un condensador variable. Las de ahora lo hacen con un diodo que cambia de capacidad.', 'Un cristal de cuarzo hace lo mismo con mucha más precisión: por eso lleva el reloj de los micros.'],
    busca: 'circuito LC resonancia sintonizar radio',
  },
  amplificador: {
    ejemplo: ['Alimentación de 15 V, 2 mA en reposo, Rc de 3,3 kΩ y 220 Ω en el emisor, todo contado.', 'G = 3.300 / 220 = 15 veces.', 'En Rc se quedan 0,002 · 3.300 = 6,6 V.', 'El colector descansa a 15 − 6,6 = 8,4 V: puede subir y bajar unos 6 V sin tocar los topes.'],
    monta: ['La señal entra y sale por condensadores, para que no arrastre la tensión de reposo.', 'La base se fija con un divisor de dos resistencias, y así el punto de reposo no depende del transistor que toque.', 'La salida sale del revés: cuando la entrada sube, la salida baja.', 'El transistor pone su propia resistencia en el emisor: unos 26 Ω con 1 mA, y la mitad con 2. Se suma a Re.'],
    busca: 'amplificador emisor común ganancia punto de reposo',
  },
  opamp: {
    ejemplo: ['Una señal de 0,2 V, con R1 de 2 kΩ y R2 de 18 kΩ.', 'G = 1 + 18 / 2 = 10 veces.', 'A la salida quedan 0,2 · 10 = 2 V.', 'Con R2 en 0 Ω la ganancia es 1: copia la señal sin gastarla, y se llama seguidor.'],
    monta: ['La salida no puede pasar de su alimentación, y los corrientes se quedan a más de un voltio de ella. Los llamados de carril a carril sí llegan.', 'La resistencia que vuelve va siempre a la entrada marcada con el menos. En la otra, el circuito se engancha en un tope.', 'Lleva su condensador de 100 nF al lado, como todos los chips.'],
    busca: 'amplificador operacional no inversor ganancia explicado',
  },
  comparador: {
    ejemplo: ['Referencia de 1,2 V y un divisor de 47 kΩ arriba y 15 kΩ abajo.', 'Corta a 1,2 · (47 + 15) / 15 = 4,96 V.', 'Con 10 kΩ abajo cortaría a 1,2 · 57 / 10 = 6,84 V.', 'Menos resistencia abajo hace que corte antes.'],
    monta: ['Justo en el límite, el ruido lo haría cambiar mil veces. Una resistencia de la salida a la entrada separa los dos puntos: eso es la histéresis.', 'Al cortar, la batería sube sola un poco. Sin histéresis volvería a conectar, y así sin parar.', 'La salida de muchos comparadores solo sabe tirar hacia abajo: necesita su resistencia al positivo.'],
    busca: 'comparador con histéresis corte por batería baja',
  },
  temporizador: {
    ejemplo: ['R1 de 10 kΩ, R2 de 47 kΩ y un condensador de 1 µF.', 'R1 + 2 · R2 = 10 + 94 = 104 kΩ.', 'T = 0,693 · 104 = 72 ms, unas 14 veces por segundo.', 'Encendido está 0,693 · 57 = 39,5 ms de esos 72.'],
    monta: ['El 555 vigila si el condensador pasa de dos tercios de la alimentación o baja de un tercio. Por eso el ritmo casi no depende de la tensión.', 'La pata 4 va al positivo: si queda al aire, se para cuando quiere.', 'Los electrolíticos se desvían hasta un 20 %, y el ritmo con ellos.'],
    busca: '555 astable cálculo de frecuencia montaje en protoboard',
  },
  pwm: {
    ejemplo: ['Una luz de 20 W encendida el 30 % del tiempo.', 'P media = 0,3 · 20 = 6 W.', 'La tensión media de una línea de 24 V sería 0,3 · 24 = 7,2 V.', 'Con una resistencia para bajarla, lo que sobra se habría ido en calor.'],
    monta: ['A menos de 100 veces por segundo, una luz parpadea a la vista. Por debajo de 20.000, un motor pita.', 'Cada cambio calienta un poco el MOSFET, así que correr más de la cuenta tampoco es gratis.', 'Hazlo con uno de nivel lógico: a medio abrir se quema.'],
    busca: 'PWM ciclo de trabajo control de velocidad y luz',
  },
  motor: {
    ejemplo: ['Un motor de 24 V con 2 Ω de hilo, que girando gasta 1,5 A.', 'Arranque: 24 / 2 = 12 A, ocho veces más.', 'Girando se quedan 1,5 · 2 = 3 V en el hilo.', 'Genera 24 − 3 = 21 V. Si se atasca, esos 21 desaparecen y vuelve a pedir 12 A.'],
    monta: ['Con cuatro transistores en puente se le da la vuelta a la corriente y gira al revés. Nunca se encienden los dos del mismo lado: es un corto.', 'Subir la potencia poco a poco al arrancar evita el golpe de corriente.', 'Las escobillas hacen chispas y ruido: se le suelda un condensador de 100 nF entre los bornes.'],
    busca: 'motor DC corriente de arranque puente H explicado',
  },
  buck: {
    ejemplo: ['De 9 V a 3 V, a 200 kHz y con 47 µH.', 'Encendido, D = 3 / 9 = 33,3 % del tiempo.', 'Cada vuelta dura 5 µs: está encendido 1,67.', 'La bobina recibe 9 − 3 = 6 V: sube 6 · 1,67 / 47 = 0,213 A.', 'Al apagar, la corriente sigue por el diodo y baja lo mismo que subió.'],
    monta: ['La vuelta que forman el condensador de entrada, el interruptor y el diodo tiene que ser lo más corta posible. Es lo que más ruido mete.', 'La bobina no puede saturarse: se elige por la corriente máxima, no solo por sus microhenrios.', 'Un módulo hecho cuesta menos que las piezas. Montarlo sirve para entenderlo.'],
    busca: 'convertidor buck reductor cómo funciona bobina diodo',
  },
  datos: {
    ejemplo: ['Un GPS que manda 80 letras a 4.800 baudios.', 'Son 80 · 10 = 800 bits.', 'Tarda 800 / 4.800 = 0,167 s, o sea 167 ms.', 'Como mucho cabrían unos seis mensajes por segundo.'],
    monta: ['El que habla de uno va al que escucha del otro: TX con RX, cruzados. Y las dos masas, unidas.', 'Si la velocidad no es la misma en los dos lados, salen letras sin sentido.', 'I2C usa dos cables para muchos aparatos, cada uno con su número. SPI usa cuatro y es mucho más rápido.'],
    busca: 'comunicación serie UART I2C SPI diferencias',
  },
};
