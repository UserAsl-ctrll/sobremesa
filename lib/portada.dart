/// La portada de Sobremesa: un cartel por juego. Cada cartel lleva el estilo del suyo.
library;

import 'package:material_ui/material_ui.dart';

import 'bancales.dart';
import 'bancales_dibujo.dart';
import 'bancales_reglas.dart';
import 'memoria.dart';
import 'polvora.dart';
import 'polvora_traje.dart' as traje;

class Portada extends StatelessWidget {
  const Portada({super.key, required this.memoria});
  final Memoria memoria;

  Widget _cartel(BuildContext context, {required String clave, required String nombre, required String dice, required Color fondo, required TextStyle letrero, required TextStyle letra, required Widget dibujo, required Widget Function() abre}) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Material(
          color: fondo,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey(clave),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => abre())),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(height: 168, child: ClipRect(child: ExcludeSemantics(child: dibujo))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(nombre, style: letrero), const SizedBox(height: 2), Text(dice, style: letra)]),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 12), children: [
                Row(children: [
                  ExcludeSemantics(child: Image.asset('assets/logo/logo.webp', height: 62, filterQuality: FilterQuality.medium)),
                  const SizedBox(width: 12),
                  const Flexible(child: Text('Sobremesa', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: Color(0xFFFFEBCF)))),
                ]),
                const SizedBox(height: 18),
                _cartel(
                  context,
                  clave: 'juego_polvora',
                  nombre: 'Pólvora',
                  dice: 'Ajedrez a cuchillo',
                  fondo: const Color(0xFF18203C),
                  letrero: const TextStyle(fontFamily: 'Jersey15', fontSize: 38, color: Color(0xFFFFEBCF), height: 1),
                  letra: const TextStyle(fontSize: 16, color: Color(0xFFB5A8D0)),
                  dibujo: const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.bottomCenter, child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [traje.Dibujo('caballo', 84), traje.Dibujo('dama', 124), traje.Dibujo('rey', 124, bando: 1), traje.Dibujo('torre', 84, bando: 1)])),
                  abre: () => PolvoraPantalla(memoria: memoria),
                ),
                _cartel(
                  context,
                  clave: 'juego_bancales',
                  nombre: 'Bancales',
                  dice: 'El go, en una montaña que se mueve',
                  fondo: papel,
                  letrero: titulo(32),
                  letra: const TextStyle(fontSize: 16, color: suave),
                  dibujo: OverflowBox(maxHeight: 420, maxWidth: 420, child: CustomPaint(size: const Size(420, 420), painter: Terrazas(Vista(_muestra, avisa: false)))),
                  abre: () => BancalesPantalla(memoria: memoria),
                ),
              ]),
            ),
          ),
        ),
      );

  static final _muestra = Monte(7, [for (final f in const ['0011100', '0112110', '0122211', '1112210', '1122100', '0111000', '0010000']) for (final c in f.split('')) int.parse(c)],
      tab: [for (final f in const ['.......', '.......', '..x.o..', '.xx.oo.', '..xo.o.', '.......', '.......']) for (final c in f.split('')) '.xo'.indexOf(c)], fuentes: {20 + 8});
}
