/**
 * Las fotos del taller: piezas de verdad, por fuera y abiertas. Los archivos están en `assets/dique`, junto a la página, y van dentro de la app.
 * Son de Wikimedia Commons y casi todas obligan a decir de quién son: por eso cada una lleva autor, licencia y de dónde sale, y se ve debajo de la foto.
 */
export interface Foto {
  file: string;
  w: number;
  h: number;
  pie: string;
  autor: string;
  lic: string;
  /** La página del original. */
  de: string;
  /** Si está recortada: la licencia pide decir que se ha cambiado. */
  corte?: boolean;
  /** Los números que van encima: dónde, en tanto por ciento, y qué señala cada uno. */
  marcas: [number, number, string][];
}
export const FOTO: Record<string, Foto[]> = {
  resistencia: [
    { file: "foto-resistencia-1.webp", w: 595, h: 339, pie: "Una de 470 Ω. Lee las bandas empezando por la que está más cerca de un extremo.", autor: "oomlout", lic: "CC BY-SA 2.0", de: "https://commons.wikimedia.org/wiki/File:470_ohms_5%25_axial_resistor.jpg", corte: true, marcas: [[26, 13, "Amarillo: 4."], [39, 23, "Violeta: 7."], [48, 32, "Marrón: un cero detrás. 47 y un cero, 470 Ω."], [65, 42, "Oro: puede fallar un 5 %."]] },
    { file: "foto-resistencia-2.webp", w: 787, h: 381, pie: "La misma clase de resistencia, cortada por la mitad.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Carbon_film_resistor_cross_section.jpg", corte: true, marcas: [[49, 51, "El cuerpo gris es cerámica. No conduce: solo sujeta."], [21, 28, "Las tapas metálicas abrazan los dos extremos."], [2, 49, "La patilla va unida a la tapa."], [61, 25, "La capa que resiste va pegada a la cerámica, bajo la pintura. Es tan fina que a este tamaño no se distingue."]] },
    { file: "foto-resistencia-3.webp", w: 750, h: 1000, pie: "De un octavo de vatio a veinte. Cuanto más grande, más calor aguanta.", autor: "David Ludovino", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Carbon_and_ceramic_resistors_of_different_power_ratings.jpg", marcas: [] },
  ],
  electrolitico: [
    { file: "foto-electrolitico-1.webp", w: 537, h: 720, pie: "Uno de 400 V y 150 µF, de los que hay a la entrada de una fuente.", autor: "Willtron", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Condensador_electrolitico_150_microF_400V.jpg", corte: true, marcas: [[18, 60, "La franja clara recorre todo el lado del negativo."], [54, 57, "Lo que aguanta y lo que guarda: 400 V y 150 µF."], [39, 36, "105 °C: la temperatura máxima a la que puede trabajar."]] },
    { file: "foto-electrolitico-2.webp", w: 900, h: 440, pie: "Cortado a lo largo. Las patas quedan a la izquierda.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Electrolytic_capacitor_cross_section_lengthwise.jpg", corte: true, marcas: [[5, 35, "Las patas entran por aquí, a través del tapón de goma, que es lo oscuro."], [28, 35, "Cada pata se une a una lengüeta de aluminio."], [65, 61, "Estas rayas son las láminas enrolladas, vistas de canto."], [92, 48, "El bote de aluminio que lo cierra todo."]] },
    { file: "foto-electrolitico-3.webp", w: 614, h: 590, pie: "Cortado a lo ancho: el rollo entero.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Electrolytic_capacitor_cross_section.jpg", corte: true, marcas: [[28, 24, "Las láminas dan vueltas una sobre otra. Entre vuelta y vuelta va el papel con el líquido."], [33, 49, "Las dos lengüetas, una por cada lámina."], [81, 22, "El bote."]] },
    { file: "foto-electrolitico-4.webp", w: 900, h: 675, pie: "Desmontado y desenrollado: así de largas son las láminas que caben dentro.", autor: "Seapong", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:ElectrolyticCapacitorDisassembled.jpg", marcas: [[50, 28, "Una lámina de aluminio, con su pata."], [66, 28, "La otra lámina, con la suya."], [56, 57, "El papel que las separa."], [82, 52, "El tapón de goma."], [94, 38, "El bote."]] },
  ],
  ceramico: [
    { file: "foto-ceramico-1.webp", w: 667, h: 1000, pie: "Uno grande, para alta tensión. No tiene lado positivo ni negativo.", autor: "Retired electrician", lic: "CC0", de: "https://commons.wikimedia.org/wiki/File:%D0%9A13_high-voltage_disc_capacitor_(d%3D33mm)_01.jpg", marcas: [] },
    { file: "foto-ceramico-2.webp", w: 836, h: 453, pie: "Uno de disco, cortado.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Ceramic_disc_capacitor_cross_section.jpg", corte: true, marcas: [[25, 21, "La funda de resina."], [63, 41, "La línea fina del centro es el disco de cerámica, con metal en sus dos caras."], [34, 51, "Lo brillante es la soldadura que une cada pata a su cara."]] },
    { file: "foto-ceramico-3.webp", w: 845, h: 447, pie: "Uno de capas, de los que van pegados a los chips. En una pieza así caben muchísimas placas.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:MLCC_cross_section.jpg", corte: true, marcas: [[50, 39, "Cada raya es una placa de metal, con cerámica entre una y otra."], [7, 34, "Este extremo recoge la mitad de las placas."], [90, 34, "Y este, la otra mitad."]] },
    { file: "foto-ceramico-4.webp", w: 900, h: 675, pie: "El mismo, más de cerca: aquí se cuentan las placas una a una.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:MLCC_cross_section_detail.jpg", marcas: [] },
  ],
  diodo: [
    { file: "foto-diodo-1.webp", w: 615, h: 520, pie: "Un 6A8, para corrientes grandes.", autor: "Mataresephotos", lic: "CC BY 3.0", de: "https://commons.wikimedia.org/wiki/File:6a8_diode.jpg", corte: true, marcas: [[77, 50, "La franja marca el cátodo, el lado por el que sale la corriente."]] },
    { file: "foto-diodo-2.webp", w: 749, h: 410, pie: "Un 1N4007 cortado. Todo el trabajo lo hace la lámina del centro.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Silicon_diode_cross_section.jpg", corte: true, marcas: [[49, 44, "La pastilla de silicio: aquí está la unión que solo deja pasar en un sentido."], [35, 58, "El cobre de cada pata se ensancha para sujetarla y sacarle el calor."], [21, 18, "El plástico negro solo protege."]] },
  ],
  led: [
    { file: "foto-led-1.webp", w: 596, h: 403, pie: "LED de 5 mm: verde, rojo y uno transparente.", autor: "Thavlosk", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Green,_Red_and_Blue_LEDs.jpg", corte: true, marcas: [] },
    { file: "foto-led-2.webp", w: 574, h: 1000, pie: "Un LED cortado por la mitad. Este lleva dos chips, para dar dos colores.", autor: "TubeTimeUS", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Bicolor_LED_cross_section.jpg", corte: true, marcas: [[31, 50, "A su derecha, uno de los dos chips. La luz sale de ahí, no del plástico."], [50, 45, "El hilo que los une, más fino que un pelo."], [50, 15, "La resina hace de lente y junta la luz hacia la punta."], [29, 81, "Las patas, que además sujetan los chips."]] },
    { file: "foto-led-3.webp", w: 900, h: 727, pie: "Otro muy de cerca, encendido.", autor: "Mister rf", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:LED_-_5mm_Green.jpg", marcas: [[45, 55, "El chip, encendido."], [62, 49, "La copa: un espejo que manda la luz hacia arriba."], [62, 36, "El hilo que cierra el circuito con la otra pata."]] },
  ],
  mosfet: [
    { file: "foto-mosfet-1.webp", w: 281, h: 529, pie: "Con esta forma, la TO-220, se venden muchos MOSFET de potencia.", autor: "Suyash Dwivedi", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Power_MOSFET.jpg", corte: true, marcas: [[77, 21, "La chapa saca el calor y se atornilla al disipador. Suele estar unida a la pata del centro, el drenador."], [27, 81, "Visto de frente, lo habitual es: puerta, drenador y fuente. Antes de montarlo, mira su hoja de datos."]] },
    { file: "foto-mosfet-2.webp", w: 900, h: 628, pie: "Un IRF350 sin tapa. Es de cápsula metálica redonda, pero por dentro la idea es la misma.", autor: "Mister rf", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:IRF350_die.jpg", marcas: [[47, 24, "El chip de silicio."], [33, 55, "La puerta: un hilo delgado, porque casi no lleva corriente."], [60, 47, "La fuente: un hilo más grueso, por donde pasa todo."], [48, 85, "La base de metal es el drenador."]] },
    { file: "foto-mosfet-3.webp", w: 900, h: 727, pie: "La esquina del chip de un IRF530. Cada puntito es un transistor diminuto, y todos trabajan a la vez, en paralelo.", autor: "Mister rf", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:IRF530_die_details.jpg", marcas: [] },
  ],
  fusible: [
    { file: "foto-fusible-1.webp", w: 900, h: 720, pie: "Tres fusibles del mismo tamaño y distinta tripa.", autor: "Medvedev", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Different_Types_of_5x20_Fuses.jpg", marcas: [[26, 55, "De cristal: se ve el hilo entero."], [48, 55, "Relleno de arena, que apaga la chispa al cortar."], [71, 55, "De cerámica, para cortar corrientes más grandes."]] },
    { file: "foto-fusible-2.webp", w: 691, h: 404, pie: "Uno fundido, de 10 A y 250 V.", autor: "TheresNothingOutThere", lic: "CC BY 4.0", de: "https://commons.wikimedia.org/wiki/File:Blown_10A_250V_fuse.jpg", corte: true, marcas: [[51, 70, "El hilo está partido, justo encima de este número. Por aquí ya no pasa nada, y el cable se ha salvado."]] },
  ],
  rele: [
    { file: "foto-rele-1.webp", w: 900, h: 713, pie: "Cuatro relés para placa.", autor: "FDominec", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Electronic_component_relays.jpg", marcas: [[23, 28, "La tapa transparente deja ver la bobina y los contactos."], [82, 68, "En este viene dibujado su esquema, visto por debajo."]] },
    { file: "foto-rele-2.webp", w: 845, h: 706, pie: "Un relé sin su tapa.", autor: "Raimond Spekking", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Caso_SMG20_-_controller_board_-_Song_Chuan_302WP-1AH-CM02-8547.jpg", corte: true, marcas: [[19, 54, "La bobina: al darle corriente se vuelve un imán."], [24, 11, "El imán tira de esta pieza de hierro."], [72, 45, "El hierro mueve este empujador."], [83, 26, "Y el empujador junta los dos contactos. Por ahí pasa la corriente grande."]] },
  ],
  bobina: [
    { file: "foto-bobina-1.webp", w: 900, h: 675, pie: "Hilo de cobre esmaltado sobre un anillo de material magnético.", autor: "Peripitus", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Toroidal_inductor.jpg", marcas: [] },
    { file: "foto-bobina-2.webp", w: 900, h: 799, pie: "Cuatro formas de hacer lo mismo.", autor: "Miguel", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Electronic_component_inductors.jpg", marcas: [[54, 14, "Un cable con unas vueltas en un anillo, para quitar ruido."], [22, 72, "Bobina sobre una barra."], [49, 78, "Bobina sobre un anillo: casi todo el campo se queda dentro."], [76, 72, "Bobina recubierta."]] },
  ],
  integrado: [
    { file: "foto-integrado-1.webp", w: 900, h: 731, pie: "Tres chips iguales, con catorce patas.", autor: "Kimmo Palosaari", lic: "dominio público", de: "https://commons.wikimedia.org/wiki/File:Three_IC_circuit_chips.JPG", marcas: [[55, 66, "La muesca dice dónde se empieza a contar. Con ella hacia arriba, la pata 1 es la primera de la izquierda."]] },
    { file: "foto-integrado-2.webp", w: 788, h: 485, pie: "Uno de cápsula cerámica, con la tapa quitada.", autor: "Deutsches Museum, Johann Detter", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Siemens_SAB8256A_CDIP_open.jpg", corte: true, marcas: [[32, 47, "Todo el chip es este cuadrado. El resto de la cápsula está para sacar las patas."], [84, 61, "La tapa."]] },
    { file: "foto-integrado-3.webp", w: 900, h: 776, pie: "Otro, más de cerca, en una cápsula metálica redonda.", autor: "Mister rf", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Integrated_circuit_wire_bonding.jpg", marcas: [[65, 54, "El chip."], [46, 69, "Un hilo finísimo por cada pata."], [26, 79, "La pata, aislada del metal por un anillo de vidrio."]] },
  ],
  celda: [
    { file: "foto-celda-1.webp", w: 827, h: 1000, pie: "Una LiFePO4 de 3,2 V y 302 Ah. Cuatro en serie hacen una batería de 12 V.", autor: "Aeroid", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:CATL_Lifepo4_302Ah.jpg", marcas: [[21, 14, "Un borne."], [49, 21, "La válvula: si coge presión, se abre por aquí."], [78, 27, "El otro borne."]] },
    { file: "foto-celda-2.webp", w: 900, h: 833, pie: "Una celda de litio cilíndrica, antes de cerrarla. La moneda es de un céntimo.", autor: "RudolfSimon", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Lithium-Ion_Cell_cylindric.JPG", marcas: [[40, 28, "El rollo: las láminas y su separador, enrollados."], [12, 48, "La lengüeta que lo une a la tapa."], [66, 40, "El bote."], [78, 87, "La tapa."]] },
  ],
  celula: [
    { file: "foto-celula-1.webp", w: 900, h: 436, pie: "La misma célula por delante y por detrás.", autor: "WhistlingBird", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Silicon_solar_cell_(PERC)_front_and_back.jpg", marcas: [[25, 50, "La cara que mira al sol."], [75, 50, "La trasera, también con su metal para cerrar el circuito."]] },
    { file: "foto-celula-2.webp", w: 900, h: 905, pie: "Una célula entera, de frente.", autor: "Elvis untot.", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Detail_of_polycrystalline_silicon_solar_cell.jpg", marcas: [[17, 40, "Las cintas anchas juntan la corriente y la sacan."], [33, 62, "Las rayas finas la recogen de toda la superficie y la llevan a las cintas."]] },
  ],
  union: [
    { file: "foto-union-1.webp", w: 900, h: 593, pie: "Una regleta y tres cables preparados de distinta manera.", autor: "Simon A. Eugster", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Screw_terminal_with_crimped_wire.jpg", marcas: [[52, 46, "El tornillo aprieta el cable dentro de la regleta."], [78, 47, "Cable de hilos con su puntera engarzada: así no se abre al apretar."], [53, 75, "Cable rígido, que entra tal cual."]] },
    { file: "foto-union-2.webp", w: 900, h: 448, pie: "Engarzar un terminal, en tres pasos.", autor: "Hundehalter", lic: "CC BY-SA 3.0", de: "https://commons.wikimedia.org/wiki/File:Crimping_three_steps.jpg", marcas: [[12, 80, "Pelar la punta y tener el terminal que toca."], [47, 80, "Meter el cable hasta el fondo."], [90, 45, "Apretar con su tenaza: se ven las marcas."]] },
  ],
  sonda: [
    { file: "foto-sonda-1.webp", w: 242, h: 1000, pie: "Dos electrodos de laboratorio. El de la bola es el que mide.", autor: "Nolf", lic: "dominio público", de: "https://commons.wikimedia.org/wiki/File:Zilverchloridereferentie-_en_PH-glaselektrode.jpg", marcas: [] },
    { file: "foto-sonda-2.webp", w: 440, h: 747, pie: "Los mismos, de cerca.", autor: "Nolf", lic: "dominio público", de: "https://commons.wikimedia.org/wiki/File:Zilverchloridereferentie-_en_PH-glaselektrode_dichtbij.jpg", corte: true, marcas: [[74, 86, "La bola de vidrio fino: aquí nace la tensión que dice el pH."], [73, 43, "Dentro van los hilos con los que se toma esa tensión."], [18, 31, "El electrodo de referencia, contra el que se compara."]] },
  ],
  regulador: [
    { file: "foto-regulador-1.webp", w: 836, h: 583, pie: "Un 7805: tres patas y una chapa con agujero para atornillarlo.", autor: "oomlout", lic: "CC BY-SA 2.0", de: "https://commons.wikimedia.org/wiki/File:LM7805C_5_Volt_Regulator.jpg", corte: true, marcas: [[16, 25, "La chapa: por aquí sale el calor."], [53, 32, "El modelo va escrito aquí: 78 es tensión positiva y 05, los voltios."]] },
    { file: "foto-regulador-2.webp", w: 634, h: 720, pie: "Otro 7805, atornillado a su disipador como debe ser.", autor: "Raimond Spekking", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Analog_Monitor_Splitter_(unbranded)_-_Motorola_MC7805CT-3149.jpg", corte: true, marcas: [[48, 17, "El tornillo aprieta la chapa contra el aluminio."], [17, 42, "El disipador, con las aletas de pie."], [35, 78, "Entrada. Después, masa y salida."]] },
    { file: "foto-regulador-3.webp", w: 900, h: 473, pie: "Un módulo conmutado: hace el mismo trabajo tirando mucho menos calor.", autor: "MAmberg", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Spannungsregler.jpg", marcas: [[11, 72, "Condensador de entrada."], [36, 82, "El chip, debajo de su disipador."], [65, 90, "La bobina, que alisa los pulsos."], [90, 72, "Condensador de salida."], [66, 5, "El tornillo que ajusta la tensión de salida."]] },
  ],
  disipador: [
    { file: "foto-disipador-1.webp", w: 836, h: 547, pie: "El de una cápsula TO-220, por las dos caras.", autor: "Suyash Dwivedi", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Heat_sink_to220.jpg", corte: true, marcas: [[25, 18, "El agujero del tornillo."], [23, 61, "Aquí se apoya la chapa, con su pasta."], [76, 61, "Las aletas."]] },
    { file: "foto-disipador-2.webp", w: 718, h: 1000, pie: "Cuanta más aleta y más sitio, menos grados por cada vatio.", autor: "Lucasbosch", lic: "CC BY-SA 4.0", de: "https://commons.wikimedia.org/wiki/File:Black_anodised_aluminium_heatsinks_6.5%E2%80%9335_mm_width_with_dimensions.jpg", marcas: [] },
  ],
};
