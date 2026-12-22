/// Cerebro de los rivales de Picante. Sin interfaz.
///
/// Es una tabla: para cada situación, con qué frecuencia conviene cada jugada.
/// La calcula `herramientas/entrena.dart` jugando contra sí misma; aquí solo se consulta.
library;

/// Cartas agrupadas por lo que importa: dobles del plato, sencillas del plato y malas.
typedef Grupo = ({int dobles, int buenas, int malas});

extension Cuenta on Grupo {
  int get total => dobles + buenas + malas;
  Grupo menos(Grupo x) => (dobles: dobles - x.dobles, buenas: buenas - x.buenas, malas: malas - x.malas);
}

/// Lo que sabe quien decide: su mano, cuántas cartas dice el rival haber servido (0 si nadie) y cuántas le quedan.
int situacion(Grupo mano, int servidas, int rival) => ((((mano.dobles * 6) + mano.buenas) * 6 + mano.malas) * 4 + servidas) * 6 + rival;

/// Jugadas posibles, siempre en el mismo orden. Null es destapar.
List<Grupo?> jugadas(Grupo mano, int servidas, int rival) => [
      if (servidas > 0) null,
      if (servidas == 0 || rival > 0)
        for (var n = 1; n <= 3; n++)
          for (var d = 0; d <= n && d <= mano.dobles; d++)
            for (var b = 0; b <= n - d && b <= mano.buenas; b++)
              if (n - d - b <= mano.malas) (dobles: d, buenas: b, malas: n - d - b),
    ];

class Cerebro {
  const Cerebro(this.tabla);
  Cerebro.deJson(Map<String, dynamic> j) : tabla = {for (final e in j.entries) int.parse(e.key): (e.value as List).cast<int>()};
  final Map<int, List<int>> tabla;

  /// Peso de cada jugada. Si la situación no se entrenó, todas valen igual.
  List<double> pesos(Grupo mano, int servidas, int rival) {
    final n = jugadas(mano, servidas, rival).length, t = tabla[situacion(mano, servidas, rival)];
    return [for (var i = 0; i < n; i++) t == null || t.length != n ? 1 : t[i].toDouble()];
  }
}
