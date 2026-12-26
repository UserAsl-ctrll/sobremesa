/// Las cartas de guerra en pantalla: el botón de la banda y la hoja del arsenal.
part of 'polvora.dart';

/// Lo que se ha tocado en el arsenal: una carta para usar, una barrera o la de salida.
typedef _Pedido = ({Ataque? usa, Ataque? elige});

/// Las seis cartas y las barreras. Mientras no se haya elegido la de salida, solo se ven las tres que se ofrecen.
Future<_Pedido?> _abreArsenal(BuildContext context, Arena a, int b, String nombre, bool mia) {
  final elige = mia && a.salida[b].isNotEmpty;
  return showModalBottomSheet<_Pedido>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: noche2,
    shape: hojaPx,
    builder: (x) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(elige ? 'Elige una carta' : mia ? 'Arsenal' : 'Arsenal de $nombre', style: tx(26, color: oro)),
          if (elige)
            Text('Es gratis y es tuya. Úsala cuando quieras.', style: tx(16))
          else ...[
            Row(children: [const Dibujo('moneda', 24), Text(' ${a.monedas[b]}', style: tx(24, color: oro)), const SizedBox(width: 12), Expanded(child: Text('Puja en ${a.paraPuja} jugadas', textAlign: TextAlign.right, style: tx(16, color: cian)))]),
            Text('Una baja da 1 moneda y perder una pieza, 2. Los reyes van blindados.', style: tx(15)),
          ],
          const SizedBox(height: 8),
          if (elige)
            for (final i in a.salida[b]) _CartaGuerra(Ataque.values[i], alTocar: () => Navigator.pop(x, (usa: null, elige: Ataque.values[i])))
          else ...[
            _CartaGuerra(null, quedan: a.muros[b], alTocar: mia && a.muros[b] > 0 ? () => Navigator.pop(x, (usa: null, elige: null)) : null),
            for (final q in [...Ataque.values]..sort((p, q) => (a.mano[b].contains(q.index) ? 1 : 0) - (a.mano[b].contains(p.index) ? 1 : 0)))
              _CartaGuerra(q, precio: q.precio, tuyas: a.mano[b].where((i) => i == q.index).length, vale: a.puede(b, q), alTocar: mia && a.puede(b, q) ? () => Navigator.pop(x, (usa: q, elige: null)) : null),
          ],
          const SizedBox(height: 14),
          BotonNoche('Cerrar', () => Navigator.pop(x), key: const ValueKey('cierra_arsenal'), color: violeta),
        ]),
      ),
    ),
  );
}

/// Una carta en un renglón: dibujo, lo que hace y lo que cuesta. Sin carta, es la barrera suelta.
class _CartaGuerra extends StatelessWidget {
  const _CartaGuerra(this.x, {required this.alTocar, this.precio, this.tuyas = 0, this.quedan, this.vale = true});
  final Ataque? x;
  final int? precio, quedan;
  final int tuyas;
  final bool vale;
  final VoidCallback? alTocar;
  @override
  Widget build(BuildContext context) {
    final si = quedan == null ? vale : quedan! > 0;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        button: true,
        enabled: alTocar != null,
        child: GestureDetector(
          key: ValueKey('carta_${x?.name ?? 'barrera'}'),
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: _Caja(
            margen: 6,
            borde: tuyas > 0 ? oro : (si ? violeta : borde),
            child: Row(children: [
              Dibujo(x?.dibujo ?? 'barrera', 44, apagado: !si),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: '${x?.nombre ?? 'Barrera'}\n', style: tx(19, color: si ? oro : gris)),
                  TextSpan(text: '${x?.texto ?? 'Corta el paso en una casilla'}.', style: tx(15, color: si ? hueso : gris)),
                ])),
              ),
              const SizedBox(width: 8),
              if (tuyas > 0 || quedan != null)
                Text(quedan != null ? 'Quedan $quedan' : tuyas > 1 ? 'Tuyas: $tuyas' : 'Tuya', style: tx(15, color: si ? oro : gris))
              else if (precio != null) ...[Dibujo('moneda', 20, apagado: !si), Text(' $precio', style: tx(20, color: si ? oro : gris))],
            ]),
          ),
        ),
      ),
    );
  }
}

/// El botón de la banda: las monedas que hay y, al empezar, que falta elegir carta.
class _BotonArsenal extends StatelessWidget {
  const _BotonArsenal({super.key, required this.a, required this.b, required this.puesto, required this.viva, required this.elige, required this.alTocar});
  final Arena a;
  final int b;
  final bool puesto, viva, elige;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) {
    final algo = Ataque.values.any((x) => a.puede(b, x)), llama = elige && viva;
    return _Boton(
      voz: llama ? 'Arsenal: elige una carta' : 'Arsenal: ${a.monedas[b]} monedas, ${a.mano[b].length} cartas y ${a.muros[b]} barreras',
      puesto: puesto,
      vivo: viva && algo,
      alTocar: alTocar,
      fondo: llama ? oro : null,
      child: llama
          ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Dibujo('guerra_aereo', 22), FittedBox(child: Text('Elige', textScaler: TextScaler.noScaling, style: tx(14, color: noche)))])
          : Row(mainAxisAlignment: MainAxisAlignment.center, children: [Dibujo(a.mano[b].isEmpty ? 'guerra_aereo' : Ataque.values[a.mano[b].last].dibujo, 24), const SizedBox(width: 3), Text('${a.monedas[b]}', textScaler: TextScaler.noScaling, style: tx(18, color: oro))]),
    );
  }
}

/// A quién pilla una carta, antes de usarla.
String _cuentaAtaque(Arena a, Ataque x, int z) {
  final b = a.turno, zona = a.zonaDe(x, z, b);
  int hay(int de) => zona.where((i) => esPieza(a.tab[i]) && tipoDe(a.tab[i]) != 6 && bandoDe(a.tab[i]) == de).length;
  final s = hay(1 - b), m = hay(b), quien = '$s ${s == 1 ? 'rival' : 'rivales'}${m == 0 ? '' : ' y $m ${m == 1 ? 'pieza tuya' : 'piezas tuyas'}'}';
  return switch (x) { Ataque.aereo => 'Apunta a $quien', Ataque.gas => 'Marea a $quien', _ => '' };
}
