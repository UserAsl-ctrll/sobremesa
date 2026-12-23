/// Los hallazgos de Pólvora: cosas que pasan cuando las reglas se cruzan. Nadie dice cómo, solo se da una pista.
///
/// Para añadir uno: una línea aquí, al final, y su condición en [hazanas].
library;

import 'polvora_reglas.dart';

enum Hazana {
  tres('Tres de una', 'Tres rivales caen en la misma jugada.', 'A veces una jugada vale por tres.', 'bazuca'),
  domino('Dominó', 'Un barril enciende otro barril.', 'Los barriles se contagian.', 'barril'),
  hoyo('Cuidado con el escalón', 'Alguien cae a un agujero de un empujón.', 'Con fuerza de sobra y un agujero cerca…', 'pozo'),
  tren('Billete de ida', 'El tren se lleva a un rival.', 'Hay quien no mira al cruzar las vías.', 'perforante'),
  suelo('Mal sitio', 'El suelo se hunde con un rival encima.', 'La paciencia también mata.', 'trinchera'),
  david('Pequeño, pero matón', 'Un peón acaba con una dama.', 'El tamaño no importa.', 'peon'),
  corona('Vestido nuevo', 'Un peón llega al fondo y se convierte en dama.', 'Todo recto, sin mirar atrás.', 'dama'),
  leyenda('De oro', 'Alguien de los tuyos se convierte en leyenda.', 'Una vida no basta. Dos tampoco.', 'relicario'),
  cesta('Merienda real', 'Una dama o un rey acaban debajo de una cesta.', 'La realeza también cabe ahí debajo.', 'cesta'),
  gordo('La casa pierde', 'Tres iguales en la máquina.', 'Algún día tenía que tocar.', 'ficha'),
  forja('Obra maestra', 'De la forja sale una torre.', 'Hay hierro de sobra. Falta saber qué hacer con él.', 'yunque'),
  propio('Daños colaterales', 'La misma explosión se lleva a alguien tuyo y a dos rivales.', 'Una tortilla, unos huevos.', 'granada'),
  sola('La última en pie', 'Ganas con una sola pieza.', 'No hace falta ser muchos. Solo quedar.', 'ultimo'),
  intacta('Ni un pelo', 'Ganas a cinco o más sin perder a nadie.', 'Hay noches en que todo sale.', 'chaleco'),
  doce('Pasada la medianoche', 'Ganas después de las doce.', 'Quien aguanta, gana. A veces.', 'relampago'),
  empujon('Hagan sitio', 'Empujas a dos rivales a la vez.', 'Una manzana al día.', 'manzana');

  const Hazana(this.nombre, this.texto, this.pista, this.dibujo);
  final String nombre, texto, pista, dibujo;
}

/// Lo que ha pasado en una jugada de `yo`. `ev` son sus sucesos, en orden.
Set<Hazana> hazanas(Arena antes, Jugada m, List<Evento> ev, Arena fin, int yo) {
  bool suya(int c) => esPieza(c) && bandoDe(c) != yo;
  bool mia(int c) => esPieza(c) && bandoDe(c) == yo;
  final r = <Hazana>{}, gana = fin.ganador == yo, bajas = fin.bajas[yo] - antes.bajas[yo];
  var barriles = 0, suyas = 0, deUna = 0, suyasBoom = 0, miasBoom = 0, empujes = 0;
  var boom = false;
  for (final (n, (s, a, _, c)) in ev.indexed) {
    switch (s) {
      case Suceso.explota:
        if (c == barril && ++barriles == 2) r.add(Hazana.domino);
        boom = true;
        suyasBoom = miasBoom = 0;
      case Suceso.muere:
        if (suya(c)) {
          suyas++;
          deUna++;
          if (boom) suyasBoom++;
        } else {
          if (boom) miasBoom++;
        }
        if (boom && miasBoom >= 1 && suyasBoom >= 2) r.add(Hazana.propio);
        if (suya(c) && n > 0 && ev[n - 1].$1 == Suceso.empuja && ev[n - 1].$3 == a) r.add(Hazana.hoyo);
        if (suya(c) && fichaDe(c) == Ficha.dama && n > 0 && ev[n - 1].$1 == Suceso.dispara && tipoDe(ev[n - 1].$4) == 1) r.add(Hazana.david);
      case Suceso.cae:
        if (suya(c)) {
          suyas++;
          r.add(Hazana.suelo);
        }
      case Suceso.empuja:
        if (suya(c) && ++empujes == 2) r.add(Hazana.empujon);
      case Suceso.gracia:
        suyas++;
      case Suceso.asciende:
        if (mia(c)) r.add(Hazana.corona);
      case Suceso.crece:
        if (mia(c) && esLeyenda(c)) r.add(Hazana.leyenda);
      case Suceso.enjaula:
        if (suya(c) && (fichaDe(c) == Ficha.dama || fichaDe(c) == Ficha.rey)) r.add(Hazana.cesta);
      case Suceso.maquina:
        if (c & 8 != 0 && c >> 9 & 1 == yo) r.add(Hazana.gordo);
      case Suceso.forja:
        if (Receta.values[c].crea == Ficha.torre) r.add(Hazana.forja);
      case Suceso.tren:
        // El tren no apunta a quién arrolla: es lo que falta en la cuenta.
        if (bajas > suyas + (ev.skip(n).any((e) => e.$1 == Suceso.gracia) ? 1 : 0)) r.add(Hazana.tren);
      case _:
    }
  }
  if (deUna >= 3) r.add(Hazana.tres);
  if (gana) {
    if (fin.cuantas(yo) == 1) r.add(Hazana.sola);
    if (fin.bajas[1 - yo] == 0 && fin.bajas[yo] >= 5) r.add(Hazana.intacta);
    if (fin.hechas > Arena.medianoche) r.add(Hazana.doce);
  }
  return r;
}
