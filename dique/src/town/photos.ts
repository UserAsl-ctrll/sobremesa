/**
 * Las fotos del taller: piezas de verdad, por fuera y abiertas. Los archivos están en `assets/dique`, junto a la página, y van dentro de la app.
 * Son de Wikimedia Commons y casi todas piden decir de quién son: por eso cada una lleva autor, licencia y de dónde sale, y se ve debajo de la foto.
 */
export interface Foto { file: string; pie: string; autor: string; lic: string; de: string }
export const FOTO: Record<string, Foto[]> = {};
