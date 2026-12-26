/// La cuenta del golpe y el órdago en pantalla. Todo va debajo del tablero.
part of 'polvora.dart';

class _CuentaGolpe extends StatelessWidget {
  const _CuentaGolpe(this.g);
  final Golpe g;
  @override
  Widget build(BuildContext context) => Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: TweenAnimationBuilder<double>(
            key: ValueKey('${g.van}${g.nombre}'),
            tween: Tween(begin: 1.15, end: 1),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            builder: (_, k, w) => Transform.scale(scale: k, child: w),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(g.nombre ?? '+${g.suma}', style: tx(24, color: g.nombre == null ? hueso : g.bando == 0 ? oro : cian)),
              const SizedBox(width: 14),
              Text('${g.total}', key: const ValueKey('cuenta'), style: tx(40, color: g.bando == 0 ? oro : cian)),
            ]),
          ),
        ),
      );
}

/// Antes de cantarlo, lo que supone.
Future<bool?> _confirmaOrdago(BuildContext context, String rival) => showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: noche2,
      shape: hojaPx,
      builder: (x) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Órdago', style: tx(28, color: oro)),
            const SizedBox(height: 6),
            Text('Ganar esta partida pasa a valer dos. Si $rival no se atreve, se retira y ganas una ahora mismo.', style: tx(18)),
            const SizedBox(height: 6),
            Text('Solo hay un órdago por partida, y con él ya no se deshacen jugadas.', style: tx(16, color: cian)),
            const SizedBox(height: 16),
            BotonNoche('¡Órdago!', () => Navigator.pop(x, true), key: const ValueKey('canta_ordago')),
            const SizedBox(height: 10),
            BotonNoche('Mejor no', () => Navigator.pop(x, false), color: borde),
          ]),
        ),
      ),
    );

/// Alguien ha cantado: quien tiene que contestar decide aquí, y quien espera, espera.
class _CartelOrdago extends StatelessWidget {
  const _CartelOrdago({required this.titulo, required this.pierde, required this.responde, this.espera});
  final String titulo, pierde;

  /// A quién se espera. Si no hay nadie, contesta quien mira.
  final String? espera;
  final void Function(bool) responde;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
        decoration: tela(filo: oro),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(titulo, style: tx(26, color: oro))),
          if (espera case final t?)
            Text(t, textAlign: TextAlign.center, style: tx(18))
          else ...[
            Text(pierde, textAlign: TextAlign.center, style: tx(17)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: BotonNoche('Me retiro', () => responde(false), key: const ValueKey('retira'), color: borde, alto: 48)),
              const SizedBox(width: 8),
              Expanded(child: BotonNoche('Acepto', () => responde(true), key: const ValueKey('acepta'), alto: 48)),
            ]),
          ],
        ]),
      );
}
