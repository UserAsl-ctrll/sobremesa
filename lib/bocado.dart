import 'package:material_ui/material_ui.dart';

import 'bocado_reglas.dart';
import 'diseno.dart';
import 'memoria.dart';

const _reglas = [
  'Come todas las piezas del tablero. Cada movimiento tiene que comerse una.',
  'Te mueves como la pieza de «Ahora». Lo que comes entra en «Luego», y manda en el bocado siguiente.',
  'Elige qué comes pensando dos jugadas por delante.',
  'Si hay un rey, se come en último lugar. Los agujeros no se pueden cruzar, salvo de un salto con el caballo.',
  'Deshacer es gratis. Cada pista cuesta una estrella.',
];
const _consejos = ['Toca una pieza marcada para comértela', 'Lo que comes pasa a «Luego» y manda en el bocado siguiente', 'Mira «Luego» antes de comer: será tu próximo movimiento'];

class Bocado extends StatefulWidget {
  const Bocado(this.retos, this.i, this.memoria, {super.key});
  final List<Reto> retos;
  final int i;
  final Memoria memoria;
  @override
  State<Bocado> createState() => _BocadoState();
}

class _BocadoState extends State<Bocado> {
  late final Reto reto = widget.retos[widget.i];
  late final historia = [Tablero.de(reto)];
  final comidas = <int>[];
  int estrellas = 3;
  int? pista;

  Tablero get t => historia.last;

  void _come(int i) {
    if (!t.bocados.contains(i)) return;
    toque('nota${comidas.length % 5}');
    setState(() {
      historia.add(t.come(i));
      comidas.add(i);
      pista = null;
    });
    if (t.ganado) {
      golpe('campana');
      widget.memoria.gana('bocado', widget.i, estrellas);
    } else if (t.bocados.isEmpty) {
      golpe('peligro');
    }
  }

  void _deshaz() => setState(() {
        historia.removeLast();
        comidas.removeLast();
        pista = null;
      });

  /// Vuelve al último punto bueno del camino y señala el siguiente bocado.
  void _pide() => setState(() {
        var k = 0;
        while (k < comidas.length && comidas[k] == reto.solucion[k]) {
          k++;
        }
        historia.length = k + 1;
        comidas.length = k;
        if (pista == null) estrellas = (estrellas - 1).clamp(1, 3);
        pista = reto.solucion[k];
      });

  @override
  Widget build(BuildContext context) {
    final sinSalida = !t.ganado && t.bocados.isEmpty, ultimo = widget.i + 1 == widget.retos.length;
    final aviso = t.ganado
        ? 'Plato limpio'
        : sinSalida
            ? 'Desde aquí no puedes comer nada. Deshaz y prueba otro orden'
            : widget.i < _consejos.length
                ? _consejos[widget.i]
                : '${t.ahora.nombre}: ${t.ahora.ayuda.toLowerCase()}';
    return Pantalla(
      titulo: 'Nivel ${widget.i + 1}',
      extra: Estrellas(estrellas),
      reglas: _reglas,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        child: Column(children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Material(
                  color: azul,
                  borderRadius: BorderRadius.circular(24),
                  child: CustomPaint(
                    painter: const Grabado(azul),
                    child: Padding(padding: const EdgeInsets.all(22), child: LayoutBuilder(builder: (_, k) => _tablero(k.maxWidth / lado))),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (t.ganado) Rebote(child: Estrellas(estrellas, lado: 48)) else _estomago(),
          Container(constraints: const BoxConstraints(minHeight: 52), alignment: Alignment.center, padding: const EdgeInsets.symmetric(vertical: 6), child: Text(aviso, textAlign: TextAlign.center, style: letra(16, color: sinSalida ? const Color(0xFFFF9A94) : crema, peso: FontWeight.w600))),
          if (t.ganado)
            Boton(ultimo ? 'Volver a los niveles' : 'Siguiente nivel', key: const ValueKey('siguiente'), color: amarillo, () => ultimo ? Navigator.pop(context) : Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => Bocado(widget.retos, widget.i + 1, widget.memoria))))
          else
            Row(children: [
              Expanded(child: Boton('Pista', _pide, key: const ValueKey('pista'))),
              const SizedBox(width: 12),
              Expanded(child: Boton('Deshacer', comidas.isEmpty ? null : _deshaz, key: const ValueKey('deshacer'), color: sinSalida ? amarillo : pizarra)),
            ]),
        ]),
      ),
    );
  }

  Widget _estomago() {
    Widget mitad(String t, Pieza p, bool fuerte) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedSwitcher(duration: const Duration(milliseconds: 220), transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w), child: KeyedSubtree(key: ValueKey('$t${comidas.length}'), child: dibujo(p.name, 38, color: fuerte ? tinta : const Color(0xFF77706A)))),
          Text(t, textScaler: TextScaler.noScaling, style: letra(14, color: tinta, peso: fuerte ? FontWeight.w700 : FontWeight.w500)),
        ]);
    return Semantics(label: 'Ahora te mueves como ${t.ahora.nombre}. Luego, como ${t.luego.nombre}', excludeSemantics: true, child: Domino(mitad('Ahora', t.ahora, true), mitad('Luego', t.luego, false), alto: 76));
  }

  Widget _tablero(double c) {
    final legales = t.bocados;
    return Stack(children: [
      for (var i = 0; i < lado * lado; i++)
        Positioned(
          left: (i % lado) * c,
          top: (i ~/ lado) * c,
          width: c,
          height: c,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Semantics(
              button: legales.contains(i),
              label: t.piezas[i] == null ? null : '${t.piezas[i]!.nombre}, fila ${i ~/ lado + 1}, columna ${i % lado + 1}${legales.contains(i) ? ', se puede comer' : ''}',
              child: GestureDetector(
                key: ValueKey('c$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _come(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: reto.huecos.contains(i) ? carbon : (t.piezas[i] != null ? crema : const Color(0xFFA5E2EE)),
                    borderRadius: BorderRadius.circular(c * .2),
                    border: legales.contains(i) ? Border.all(color: pista == i ? amarillo : rojo, width: pista == i ? 7 : 4) : null,
                  ),
                  alignment: Alignment.center,
                  child: t.piezas[i] == null ? null : dibujo(t.piezas[i]!.name, c * .6, color: tinta),
                ),
              ),
            ),
          ),
        ),
      AnimatedPositioned(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        left: (t.yo % lado) * c,
        top: (t.yo ~/ lado) * c,
        width: c,
        height: c,
        child: IgnorePointer(
          child: Semantics(
            label: 'Tú, fila ${t.yo ~/ lado + 1}, columna ${t.yo % lado + 1}',
            child: Container(
              margin: const EdgeInsets.all(1),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: tinta, borderRadius: BorderRadius.circular(c * .24), boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 4))]),
              child: dibujo(t.ahora.name, c * .66, color: amarillo),
            ),
          ),
        ),
      ),
    ]);
  }
}
