part of 'aldea_reglas.dart';

/// Cartas de una entre tres: lo que traéis al llegar y lo que se aprende de cada horda.
///
/// Cada una cambia una cosa del motor, y se engancha con un `tiene(...)` justo donde pasa. Para añadir una: una línea aquí y su enganche.
/// `icono` es una palabra que describe el dibujo.
enum Ventaja {
  // Lo que traéis.
  herramientas('Caja de herramientas', 'Las obras van un 60 % más rápido', 'martillo', deInicio: true),
  semillas('Saco de semillas', 'El huerto se puede levantar desde el principio, y da el doble', 'semillas', deInicio: true),
  escopeta('La escopeta de la abuela', 'Un arma de fuego desde el primer día. La lleva quien mejor dispara', 'escopeta', deInicio: true),
  mapa('Mapa con tachones', 'Quien sale a buscar a alguien va al doble de paso. Las expediciones corren la mitad de peligro', 'mapa', deInicio: true),
  botiquin('Botiquín de verdad', '10 medicinas, y tres de cada cuatro mordeduras se curan', 'botiquin', deInicio: true),
  corneta('Corneta abollada', 'La campana no asusta ni amarga a nadie, y se puede tocar dos veces por noche', 'corneta', deInicio: true),
  gallinas('Seis gallinas indignadas', 'Huevos cada día para dos o tres personas. Se crían solas', 'gallina', deInicio: true),
  madrugon('Gente de campo', 'La jornada empieza a las seis: dos horas más de trabajo al día', 'gallo', deInicio: true),
  mantas('Mantas para todo el mundo', 'Se gasta un 40 % menos de leña, y dormir al raso no pesa', 'manta', deInicio: true),
  perros('Dos perros con mal genio', 'Avisan, y muerden a lo que se acerque a tu gente', 'perro', deInicio: true),

  // Lo que se aprende de una horda.
  brea('Barriles de brea', 'El fuego ocupa casi el triple y dura más', 'barril'),
  banderas('Segunda bandera', 'Se pueden defender dos sitios a la vez: la primera bandera se queda donde estaba', 'banderas'),
  espinas('Muro que pincha', 'Quien golpea el muro se hace daño', 'espinas'),
  rebrote('Bosque que rebrota', 'La leña rinde un 50 % más y los árboles vuelven en cuatro días', 'brote'),
  cebo('Carne en el bosque', 'La caza rinde el doble. A cambio, las hordas traen un 20 % más', 'carne'),
  literas('Literas', 'En cada casa duermen dos más, y en cada tienda, uno', 'litera'),
  luto('Por quienes faltan', 'Cada muerte abarata los inventos un 8 %, hasta la mitad', 'vela'),
  clavos('Palos con clavos', 'Quien pelea con un palo hace el doble de daño', 'clavo'),
  zanja('Zanja', 'Lo que se acerca al muro va a la mitad de paso', 'zanja'),
  venganza('Cuentas pendientes', 'Si cae un minion, esa noche el resto pega el doble', 'puno'),
  abono('Abono raro', 'Cada enemigo caído da media ración. No preguntéis', 'calavera'),
  bolsillos('Mirarles los bolsillos', 'Uno de cada seis llevaba hierro encima', 'bolsillo'),
  escudos('Puertas viejas por escudo', 'Quien pelea recibe la mitad de daño', 'escudo'),
  cepos('Cepos', 'Los ocho primeros que llegan cada noche se dejan media vida en el camino', 'cepo'),
  verbena('Se celebra', 'Aguantar una horda sube el ánimo y el apoyo de todo el mundo, sin gastar comida', 'farolillo'),
  hiedra('Un muro que se cura', 'Cada amanecer, el muro recupera un tercio de lo que le falta', 'hiedra'),
  catapulta('Catapulta de feria', 'Una catapulta gratis en la puerta del sur, y todas las máquinas disparan el doble', 'catapulta'),
  rumor('Se corre la voz', 'Tras cada horda llegan dos minions que han oído hablar de vosotros', 'puerta'),
  hielo('Agua en el muro', 'Se hiela y aguanta el doble, pero hace falta un 25 % más de leña para calentarse', 'copo'),
  punteria('Buena puntería', 'Se dispara y se golpea desde dos casillas más lejos', 'diana'),
  olla('Olla sin fondo', 'Se gasta una quinta parte menos de comida', 'olla'),
  estacas('Cabezas en estacas', 'Cuando caen dos tercios de una horda, el resto huye', 'estaca');

  const Ventaja(this.nombre, this.texto, this.icono, {this.deInicio = false});
  final String nombre, texto, icono;
  final bool deInicio;
}

extension Ventajas on Aldea {
  bool tiene(Ventaja v) => ventajas.contains(v);

  void _ofrece({bool deInicio = false}) {
    final l = [for (final v in Ventaja.values) if (v.deInicio == deInicio && !tiene(v)) v];
    oferta = [for (var k = 0; k < 3 && l.isNotEmpty; k++) l.removeAt(z.nextInt(l.length))];
  }

  void ningunaVentaja() => oferta = [];

  void coge(Ventaja v) {
    if (!oferta.contains(v)) return;
    oferta = [];
    ventajas.add(v);
    cuenta('${v.nombre}. ${v.texto}.', gordo: true);
    // Lo que se nota nada más cogerla.
    switch (v) {
      case Ventaja.escopeta:
        armas.update(Arma.mosquete, (n) => n + 1, ifAbsent: () => 1);
      case Ventaja.botiquin:
        medicina += 10;
      case Ventaja.gallinas:
        for (var k = 0; k < 6; k++) {
          bichos.add(Bicho(_ids++, Especie.gallina, _enCorral(), manso: 100));
        }
      case Ventaja.perros:
        for (var k = 0; k < 2; k++) {
          final usados = {for (final b in bichos) b.nombre};
          bichos.add(Bicho(_ids++, Especie.perro, _cerca(centro, 3), manso: 100, dueno: (adultos.where((p) => perroDe(p.id) == null).firstOrNull ?? gente.first).id, nombre: _uno([for (final n in nombresPerro) if (!usados.contains(n)) n])));
        }
      case Ventaja.literas:
        _reparteCamas();
      case Ventaja.catapulta:
        maquinas[1] ??= Maquina.catapulta;
      default:
    }
  }
}
