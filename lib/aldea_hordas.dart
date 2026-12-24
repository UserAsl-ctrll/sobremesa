part of 'aldea_reglas.dart';

/// Lo que aprenden los muertos: por qué lado del muro les fue mejor. Vuelven por ahí, hasta que les va mal.
///
/// Es la misma idea que el cerebro de la gente, en pequeño: probar, apuntar el resultado y repetir lo que funciona.
const lados = ['este', 'sur', 'oeste', 'norte'];

extension Hordas on Aldea {
  /// Una de cada tres veces prueba por otro sitio; si no, por donde más daño hizo. Devuelve el ángulo, en centésimas.
  int _porDonde() {
    var l = z.nextInt(4);
    if (!_pasa(.34)) {
      for (var k = 0; k < 4; k++) {
        if ((marcas['mella$k'] ?? 0) > (marcas['mella$l'] ?? 0)) l = k;
      }
    }
    marcas['lado'] = l;
    return ((l * pi / 2 + (z.nextDouble() - .5) * .9) * 100).round();
  }

  /// Cuánto les falta por llegar: de 0, saliendo del bosque, a 1, en el muro. Nada, si no viene nadie.
  double? get hordaCerca => marcas.containsKey('por') && hora >= 12 ? ((hora - 12) / 10).clamp(0, 1) : null;
  double get hordaRumbo => (marcas['por'] ?? 0) / 100;
  String get hordaLado => lados[marcas['lado'] ?? 0];

  /// Una barricada delante del lado por el que vienen: esa noche, el muro sufre la mitad.
  static const maderaBarricada = 12;
  bool get puedeBarricada => hordaCerca != null && marcas['barricada'] != dia && madera >= maderaBarricada + gastoMadera;
  void barricada() {
    if (!puedeBarricada) return;
    madera -= maderaBarricada;
    marcas['barricada'] = dia;
    cuenta('Estacas y nieve prensada al $hordaLado. Que vengan.', gordo: true);
  }

  /// Dónde están clavadas las estacas, mientras duran.
  Iterable<Punto> get estacas sync* {
    if (marcas['barricada'] != dia && !(marcas['barricada'] == dia - 1 && hora < 12)) return;
    final l = marcas['lado'] ?? 0, d = radio + 3.0;
    for (var k = -4; k <= 4; k++) {
      final u = k * 1.5;
      yield switch (l) { 0 => Punto(28 + d, 28 + u), 1 => Punto(28 + u, 28 + d), 2 => Punto(28 - d, 28 + u), _ => Punto(28 + u, 28 - d) };
    }
  }

  /// Lo que aguanta el muro de más por ese lado.
  double _frena(Tramo t) => marcas['barricada'] == dia || marcas['barricada'] == dia - 1 && hora < 8 ? .5 : 1;

  /// Al acabar, hacen cuentas: muro roído y sangre.
  void _mella(double n) {
    final k = 'mella${marcas['lado'] ?? 0}';
    marcas[k] = ((marcas[k] ?? 0) * .5 + n * 50).round();
  }
}
