part of 'polvora.dart';

// Lo que se descubre, lo que se repasa y lo que se apunta: el álbum de hallazgos, la jugada en la que se torció una partida y el cuaderno de pruebas.

const _album = 'polvora_album';
Set<Hazana> _hallados(Memoria m) => {for (final x in Hazana.values) if (m.numero(_album, 0) & 1 << x.index != 0) x};

/// Apunta los que sean nuevos y los devuelve.
List<Hazana> _halla(Memoria m, Set<Hazana> l) {
  final ya = m.numero(_album, 0), nuevos = [for (final x in l) if (ya & 1 << x.index == 0) x];
  if (nuevos.isNotEmpty) m.ponNumero(_album, nuevos.fold(ya, (n, x) => n | 1 << x.index));
  return nuevos;
}

/// Un botón que copia un texto y lo dice.
class _Copiar extends StatefulWidget {
  const _Copiar(this.t, this.texto, {this.color = oro});
  final String t, texto;
  final Color color;
  @override
  State<_Copiar> createState() => _CopiarState();
}

class _CopiarState extends State<_Copiar> {
  bool _hecho = false;
  @override
  Widget build(BuildContext context) => BotonNoche(_hecho ? 'Copiado. Pégalo donde quieras' : widget.t, () {
        toque('papel');
        unawaited(Clipboard.setData(ClipboardData(text: widget.texto)));
        setState(() => _hecho = true);
      }, key: const ValueKey('copiar'), color: widget.color, alto: 50, letra: 18);
}

/// Dieciséis huecos. Los que faltan dan una pista, y nada más.
class AlbumPantalla extends StatelessWidget {
  const AlbumPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  Widget build(BuildContext context) {
    final l = _hallados(memoria);
    return _Marco(
      titulo: 'Hallazgos · ${l.length} de ${Hazana.values.length}',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
        Text('Cosas que pasan cuando las reglas se cruzan. Nadie te va a decir cómo.', textAlign: TextAlign.center, style: tx(18, color: cian)),
        for (final x in Hazana.values)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _Caja(
              borde: l.contains(x) ? oro : borde,
              child: Row(children: [
                if (l.contains(x)) Dibujo(x.dibujo, 48) else SizedBox(width: 48, height: 48, child: Center(child: Text('?', style: tx(34, color: gris)))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l.contains(x) ? x.nombre : 'Por descubrir', style: tx(20, color: l.contains(x) ? oro : hueso)), Text(l.contains(x) ? x.texto : x.pista, style: tx(16, color: l.contains(x) ? hueso : cian))])),
              ]),
            ),
          ),
        const SizedBox(height: 22),
        _titular('Los papeles perdidos'),
        for (final (n, t, x) in papeles)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: l.length < n
                ? _Caja(child: Text('Con $n hallazgos.', textAlign: TextAlign.center, style: tx(17, color: gris)))
                : Container(padding: const EdgeInsets.all(16), decoration: marca(hueso), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: tx(20, color: sangre)), Text(x, style: tx(18, color: noche))])),
          ),
      ]),
    );
  }
}

/// Cuántos hallazgos hacen falta para el tercer final.
int get _paraMapa => papeles.last.$1;

// ---------------------------------------------------------------- El repaso

/// Una jugada tuya: cómo estaba todo, qué hiciste y qué vino después.
class _Toma {
  _Toma(this.antes, this.jugada);
  final String antes;
  final Jugada jugada;
  final respuestas = <Jugada>[];
}

Tropiezo? _repasa((List<(Arena, Jugada)>, Arena) x) => tropiezo(x.$1, x.$2);

/// Lo que hiciste y lo que había, uno detrás de otro. Devuelve si se quiere volver allí.
class _Repaso extends StatefulWidget {
  const _Repaso({required this.p, required this.r, required this.respuestas, required this.vuelve});

  /// La partida justo antes de la jugada.
  final Partida p;
  final Tropiezo r;
  final List<Jugada> respuestas;
  final bool vuelve;
  @override
  State<_Repaso> createState() => _RepasoState();
}

class _RepasoState extends State<_Repaso> {
  bool _mejor = false;
  Partida get p => widget.p;
  String _quien(int c) => p.quienEs(c)?.nombre ?? nombreDe(c);

  /// La jugada, contada.
  String _cuenta(Jugada m) {
    final a = p.arena;
    if (esGuerra(m)) return 'Usar una carta: ${Ataque.values[m.$1 - guerra].nombre.toLowerCase()}';
    if (esTirada(m)) return 'Tirar de la máquina';
    if (esForja(m)) return 'Forjar: ${Receta.values[m.$1 - forja].nombre.toLowerCase()}';
    if (esMuro(m)) return 'Levantar una barrera';
    if (m.$1 < 0) return 'Meter un refuerzo';
    final c = a.tab[m.$1 % poder], v = a.tab[m.$2];
    if (esPoder(m)) return '${_quien(c)} suelta su poder';
    if (v == barril) return '${_quien(c)} revienta un barril';
    if (esPieza(v)) return '${_quien(c)} va a por ${const ['el peón', 'el caballo', 'el alfil', 'la torre', 'la dama', 'el rey'][fichaDe(v).index]}';
    return '${_quien(c)} se mueve';
  }

  /// Quién cae en lo que se ve, de cada lado.
  String _balance(Jugada m, List<Jugada> sigue) {
    var a = p.arena;
    final mios = <String>[], suyas = <Ficha>[];
    for (final j in [m, ...sigue]) {
      if (a.ganador != null) break;
      final n = a.juega(j), quedan = {for (final c in [...n.tab, ...n.reservas[0]]) if (esPieza(c)) idDe(c)};
      mios.addAll([for (final c in a.tab) if (esPieza(c) && bandoDe(c) == 0 && idDe(c) != 0 && !quedan.contains(idDe(c))) _quien(c)]);
      final de = [for (final c in a.tab) if (esPieza(c) && bandoDe(c) == 1) fichaDe(c)];
      for (final c in n.tab) {
        if (esPieza(c) && bandoDe(c) == 1) de.remove(fichaDe(c));
      }
      if (n.bajas[0] > a.bajas[0]) suyas.addAll(de.take(n.bajas[0] - a.bajas[0]));
      a = n;
    }
    const uno = ['un peón', 'un caballo', 'un alfil', 'una torre', 'una dama', 'un rey'], varios = ['peones', 'caballos', 'alfiles', 'torres', 'damas', 'reyes'];
    final suyos = [for (final f in Ficha.values) if (suyas.where((x) => x == f).length case final n when n > 0) n == 1 ? uno[f.index] : '${const ['', '', 'dos', 'tres', 'cuatro'].elementAtOrNull(n) ?? n} ${varios[f.index]}'];
    String lista(List<String> l) => l.length < 2 ? l.join() : '${l.take(l.length - 1).join(', ')} y ${l.last}';
    if (a.ganador == 0) return 'Y se acababa ahí.';
    if (mios.isEmpty && suyos.isEmpty) return _mejor ? 'Nadie cae, y tu banda queda mejor puesta.' : 'Nadie cae todavía, pero había algo mejor.';
    if (mios.isEmpty) return '${suyas.length == 1 ? 'Cae' : 'Caen'} ${lista(suyos)} de enfrente, y tú no pierdes a nadie.';
    return '${mios.length == 1 ? 'Cae' : 'Caen'} ${lista(mios)}${suyos.isEmpty ? ', a cambio de nada' : ', a cambio de ${lista(suyos)}'}.';
  }

  @override
  Widget build(BuildContext context) {
    final m = _mejor ? widget.r.mejor : widget.r.hecha, sigue = _mejor ? widget.r.sigue : widget.respuestas;
    Widget boton(String t, bool b) => Expanded(child: Semantics(selected: _mejor == b, child: BotonNoche(t, () => _mejor == b ? null : setState(() {
          toque('rodillo');
          _mejor = b;
        }), key: ValueKey(b ? 'habia' : 'hiciste'), color: _mejor == b ? (b ? oro : sangre) : borde, alto: 48, letra: 18)));
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Aquí se torció', textAlign: TextAlign.center, style: tx(26, color: oro)),
          Text('Turno ${p.marcas.turnos + 1}. Costó más o menos ${_vale(widget.r.coste)}.', textAlign: TextAlign.center, style: tx(17, color: cian)),
          const SizedBox(height: 10),
          Row(children: [boton('Lo que hiciste', false), const SizedBox(width: 8), boton('Lo que había', true)]),
          const SizedBox(height: 10),
          _Repeticion(Proeza(p.arena, m, 0, ''), (c) => p.quienEs(c)?.nombre ?? '', key: ValueKey('repaso$_mejor'), repite: true, sigue: sigue),
          const SizedBox(height: 6),
          SizedBox(height: 76, child: Text('${_cuenta(m)}. ${_balance(m, sigue)}', textAlign: TextAlign.center, style: tx(19))),
          if (widget.vuelve) ...[BotonNoche('Volver a este turno', () => Navigator.pop(context, true), key: const ValueKey('volver_ahi'), color: cian), const SizedBox(height: 8)],
          BotonNoche('Entendido', () => Navigator.pop(context, false), key: const ValueKey('entendido')),
        ]),
      ),
    );
  }

  static String _vale(double x) => x < 3 ? 'dos peones' : x < 4.5 ? 'un caballo' : x < 7 ? 'una torre' : x < 10 ? 'una dama' : 'la partida entera';
}

// ---------------------------------------------------------------- El cuaderno

class CuadernoPantalla extends StatefulWidget {
  const CuadernoPantalla({super.key, required this.memoria});
  final Memoria memoria;
  @override
  State<CuadernoPantalla> createState() => _CuadernoPantallaState();
}

class _CuadernoPantallaState extends State<CuadernoPantalla> {
  late final c = Cuaderno(widget.memoria);
  @override
  Widget build(BuildContext context) => _Marco(
        titulo: 'Cuaderno de pruebas',
        child: _Hoja(hijos: [
          Text('Deja el móvil a alguien, no le expliques nada y mira. Esto apunta lo que no se ve. No sale de este móvil si no lo copias.', textAlign: TextAlign.center, style: tx(18, color: cian)),
          for (final x in c.resumen) Padding(padding: const EdgeInsets.only(top: 12), child: _Caja(child: Text(x, style: tx(19)))),
        ], botones: [
          _Copiar('Copiar el informe', c.informe),
          BotonNoche('Empezar de cero con otra persona', c.sesiones == 0 ? null : () {
            toque('papel');
            setState(c.borra);
          }, key: const ValueKey('de_cero'), color: borde, alto: 48, letra: 18),
        ]),
      );
}
