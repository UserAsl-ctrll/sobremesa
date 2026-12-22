/// Lista de niveles, igual para los dos juegos en solitario.
library;

import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'memoria.dart';

class Niveles extends StatelessWidget {
  const Niveles({super.key, required this.titulo, required this.clave, required this.total, required this.color, required this.capitulos, required this.memoria, required this.abre});
  final String titulo, clave;
  final int total;
  final Color color;

  /// Nivel en el que empieza cada capítulo y su nombre.
  final Map<int, String> capitulos;
  final Memoria memoria;
  final Widget Function(int) abre;

  @override
  Widget build(BuildContext context) {
    final cortes = [...capitulos.keys, total];
    return Pantalla(
      titulo: titulo,
      child: ListenableBuilder(
        listenable: memoria,
        builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          for (var k = 0; k < capitulos.length; k++) ...[
            Padding(padding: const EdgeInsets.only(top: 14, bottom: 10), child: Text(capitulos.values.elementAt(k), style: letra(17, color: tenue, peso: FontWeight.w600))),
            GridView.extent(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              maxCrossAxisExtent: 88,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [for (var i = cortes[k]; i < cortes[k + 1]; i++) _casilla(context, i)],
            ),
          ],
        ]),
      ),
    );
  }

  Widget _casilla(BuildContext context, int i) {
    final e = memoria.estrellas(clave, i), abierto = memoria.abierto(clave, i, total);
    return Semantics(
      label: 'Nivel ${i + 1}${abierto ? '' : ', cerrado'}',
      button: true,
      child: Material(
        color: e > 0 ? color : (abierto ? crema : pizarra),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('nivel$i'),
          borderRadius: BorderRadius.circular(16),
          onTap: abierto ? () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => abre(i))) : null,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('${i + 1}', textScaler: TextScaler.noScaling, style: titular(24, color: abierto ? tinta : const Color(0xFF969089))),
            if (e > 0) Estrellas(e, lado: 15, color: tinta),
          ]),
        ),
      ),
    );
  }
}
