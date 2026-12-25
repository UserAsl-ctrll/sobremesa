part of 'polvora.dart';

// Las misiones: tableros de un par de minutos con un encargo distinto de «acaba con todos».

/// Cómo ha acabado una misión, en dos palabras.
String comoAcaba(Arena a) {
  final x = a.meta!.que;
  if (a.ganador == 0) return a.cuantas(1) == 0 ? '¡Limpio!' : const ['¡Bomba desactivada!', '¡El rey está fuera!', '¡La plaza es tuya!'][x.index];
  if (a.cuantas(0) == 0) return 'Has caído';
  return x == Mision.fuga && a.reyDe(0) < 0 ? 'Cayó tu rey' : x == Mision.bomba ? '¡Bum! Se acabó el tiempo' : 'Se acabó el tiempo';
}

/// Debajo del tablero: lo que falta por hacer y los turnos que quedan.
class _Marcador extends StatelessWidget {
  const _Marcador(this.a);
  final Arena a;
  @override
  Widget build(BuildContext context) {
    final x = a.meta!, poco = a.plazo <= 3, que = switch (x.que) { Mision.bomba => 'Aguanta en la bomba', Mision.fuga => 'Tu rey, a la salida', Mision.zona => 'Plaza: ${a.lleva} de ${x.hace}' };
    return SizedBox(
      height: 26,
      child: Row(children: [
        Dibujo('mision_${x.que.name}', 22),
        const SizedBox(width: 8),
        Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(que, style: tx(16, color: oro)))),
        const SizedBox(width: 8),
        Text(a.plazo == 1 ? 'Último turno' : 'Quedan ${a.plazo} turnos', key: const ValueKey('plazo'), style: tx(16, color: poco ? _alerta : hueso)),
      ]),
    );
  }
}

class MisionesPantalla extends StatefulWidget {
  const MisionesPantalla({super.key, required this.memoria});
  final Memoria memoria;

  /// Cuántos niveles se han pasado de una misión.
  static int hechos(Memoria m, Mision x) => m.numero('polvora_mision_${x.name}', 0);
  static String resumen(Memoria m) {
    final n = Mision.values.fold(0, (n, x) => n + hechos(m, x)), todo = Mision.values.length * nivelesMision;
    return n == 0 ? 'Desactiva, escapa o aguanta' : n == todo ? 'Todas superadas' : '$n de $todo superadas';
  }

  @override
  State<MisionesPantalla> createState() => _MisionesPantallaState();
}

class _MisionesPantallaState extends State<MisionesPantalla> {
  Memoria get m => widget.memoria;

  /// Lo último que ha pasado, para contarlo al volver.
  (Mision, bool)? _ultima;

  Future<void> _juega(Mision x) async {
    toque('palanca');
    final n = min(MisionesPantalla.hechos(m, x), nivelesMision - 1);
    final fin = await Navigator.push<Partida>(context, MaterialPageRoute(builder: (_) => PolvoraJuego(partida: mision(x, n), memoria: m, clave: 'polvora_mision_c')));
    m.guarda('polvora_mision_c', null);
    Sonido.musica('musica');
    final gana = fin?.arena.ganador == 0;
    if (gana) {
      m.ponNumero('polvora_mision_${x.name}', n + 1);
      Sonido.toca('gordo');
    }
    if (mounted) setState(() => _ultima = fin == null ? null : (x, gana));
  }

  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Misiones',
        partes: Parte.junta(const [Parte.barriles, Parte.armas, Parte.almas, Parte.poderes]),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
          for (final x in Mision.values) Padding(padding: const EdgeInsets.only(bottom: 12), child: _tarjeta(x)),
        ]),
      );

  Widget _tarjeta(Mision x) {
    final n = MisionesPantalla.hechos(m, x), toda = n >= nivelesMision;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: ValueKey('mision_${x.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _juega(x),
        child: _Caja(
          margen: 12,
          borde: _ultima?.$1 == x ? (_ultima!.$2 ? oro : sangre) : borde,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Dibujo('mision_${x.name}', 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(x.nombre, style: tx(22)),
                  Text(
                    switch (_ultima) {
                      (final q, true) when q == x => toda ? '¡Superada entera!' : '¡Superado! Sigue el nivel ${n + 1}',
                      (final q, false) when q == x => 'Casi. Prueba otra vez',
                      _ => toda ? 'Superada entera' : 'Nivel ${n + 1} de $nivelesMision',
                    },
                    style: tx(17, color: oro),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 8),
            Text(x.texto, style: tx(16, color: cian)),
            const SizedBox(height: 12),
            Barra(n / nivelesMision),
          ]),
        ),
      ),
    );
  }
}
