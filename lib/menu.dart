/// «Eres lo que comiste»: la carta con los seis platos y la pantalla de cada mesa.
library;

import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'memoria.dart';
import 'menu_piezas.dart';
import 'menu_reglas.dart';
import 'plato_piezas.dart' show Relato;

typedef Linea = (String, String);
List<Linea> _lineas(dynamic l) => [for (final x in l as List) ((x as List)[0] as String, x[1] as String)];

/// Los textos (`assets/menu.json`) y los tableros (`assets/mesas.json`).
class Menu {
  Menu.deJson(this.textos, List<dynamic> m) : mesas = [for (final x in m) Mesa.deJson(x as Map<String, dynamic>)];
  final Map<String, dynamic> textos;
  final List<Mesa> mesas;
  static const porPlato = 4;
  Map<String, dynamic> plato(int i) => (textos['platos'] as List)[i ~/ porPlato] as Map<String, dynamic>;
  Map<String, dynamic> texto(int i) => (plato(i)['mesas'] as List)[i % porPlato] as Map<String, dynamic>;
  Color color(int i) => Color(int.parse('FF${plato(i)['color']}', radix: 16));
  String nombre(String q) => (textos['nombres'] as Map)[q] as String;
  Map<String, dynamic> get pregunta => textos['pregunta'] as Map<String, dynamic>;
  Map<String, dynamic> get decision => textos['decision'] as Map<String, dynamic>;
}

const _reglas = [
  'Cómete la pieza que está en el plato.',
  'Te mueves como la pieza de «Ahora». Lo que comes entra en «Luego», y con el siguiente bocado pasa a «Ahora».',
  'Si paras al alcance de una pieza, te come. Los puntos rojos avisan según lo que cada pieza parece.',
  'Entre iguales no se muerde: si ahora pareces una torre, las torres te dejan en paz.',
  'El peón anda recto, un paso en cualquier dirección, y come en diagonal. Las demás se mueven como en el ajedrez.',
  'Toca una pieza para escucharla y ver por dónde muerde. Si la tienes a tiro, mantén el dedo encima. También puedes dudar de ella y anotar lo que crees que es.',
  'Deshacer es gratis. Hay tres estrellas: por acabar, por no pagar pistas y por hacerlo en las jugadas ideales.',
];

class MenuPantalla extends StatelessWidget {
  const MenuPantalla({super.key, required this.menu, required this.memoria, required this.sueltos});
  final Menu menu;
  final Memoria memoria;

  /// Los 40 niveles cortos, sin historia.
  final Widget Function() sueltos;

  @override
  Widget build(BuildContext context) => Pantalla(
        titulo: 'Eres lo que comiste',
        reglas: _reglas,
        child: ListenableBuilder(
          listenable: memoria,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('El rey blanco ha desaparecido. Tú eres un peón con hambre.', style: letra(18, peso: FontWeight.w600)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 8),
                decoration: BoxDecoration(color: crema, borderRadius: BorderRadius.circular(6), boxShadow: const [BoxShadow(color: Color(0x80000000), offset: Offset(5, 6))]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Menú de la noche', textAlign: TextAlign.center, style: titular(28, color: tinta)),
                  for (var k = 0; k < menu.mesas.length; k += Menu.porPlato) _plato(context, k),
                ]),
              ),
              const SizedBox(height: 20),
              Boton('Bocados sueltos, sin historia', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => sueltos())), key: const ValueKey('sueltos')),
            ]),
          ),
        ),
      );

  bool _abierta(int i) => i == 0 || memoria.estrellas('menu', i - 1) > 0;

  Widget _plato(BuildContext context, int k) {
    final p = menu.plato(k), ya = _abierta(k);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(width: double.infinity, height: 2, child: CustomPaint(painter: Raya(vertical: false))),
        const SizedBox(height: 10),
        Text(p['plato'] as String, style: letra(15, color: const Color(0xFF6B625B), peso: FontWeight.w600)),
        Text(ya ? p['titulo'] as String : '. . . . . . . .', semanticsLabel: ya ? null : 'Plato cerrado', style: titular(22, color: ya ? tinta : const Color(0xFF8D847C))),
        const SizedBox(height: 8),
        Row(children: [for (var i = k; i < k + Menu.porPlato; i++) Expanded(child: Center(child: _mesa(context, i)))]),
      ]),
    );
  }

  Widget _mesa(BuildContext context, int i) {
    final e = memoria.estrellas('menu', i), ya = _abierta(i);
    return Semantics(
      button: true,
      label: '${menu.plato(i)['plato']}, mesa ${i % Menu.porPlato + 1}${ya ? '' : ', cerrada'}',
      child: Material(
        shape: CircleBorder(side: BorderSide(color: ya ? tinta : const Color(0xFFCFC7BA), width: 2.5)),
        color: e > 0 ? menu.color(i) : (ya ? Colors.white : const Color(0xFFE6DFD2)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('mesa$i'),
          onTap: ya
              ? () {
                  toque('papel');
                  Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MesaPantalla(menu, i, memoria)));
                }
              : null,
          child: SizedBox.square(
            dimension: 58,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (ya) Text('${i % Menu.porPlato + 1}', textScaler: TextScaler.noScaling, style: titular(21, color: tinta)) else const Icon(Icons.lock_rounded, size: 20, color: Color(0xFF8D847C)),
              if (e > 0) Estrellas(e, lado: 13, color: tinta),
            ]),
          ),
        ),
      ),
    );
  }
}

enum _Fase { intro, juego, despues, pregunta, acierto, decide, desenlace }

class MesaPantalla extends StatefulWidget {
  const MesaPantalla(this.menu, this.i, this.memoria, {super.key});
  final Menu menu;
  final int i;
  final Memoria memoria;
  @override
  State<MesaPantalla> createState() => _MesaPantallaState();
}

class _MesaPantallaState extends State<MesaPantalla> {
  late final Menu menu = widget.menu;
  late final int i = widget.i;
  late final Mesa mesa = menu.mesas[i];
  late final ultima = i + 1 == menu.mesas.length;
  late _Fase fase = i % Menu.porPlato == 0 ? _Fase.intro : _Fase.juego;
  late final historia = [Estado.de(mesa)];
  late String aviso = menu.texto(i)['antes'] as String;

  /// Quien te ha comido en la última jugada, la pieza que miras y la casilla de la pista.
  int? mordida, mirada, pista;

  /// Lo que has anotado de cada pieza: su clase o, sin clase, que no muerde.
  final notas = <int, Pieza?>{};
  bool avisado = false, pagada = false;

  /// La primera vez que se sale al mantel, el juego no lo señala.
  late bool mantelVisto = i > 16 || widget.memoria.estrellas('menu', 16) > 0;
  String? respuesta;
  int final_ = 0;

  Estado get e => historia.last;
  int get jugadas => historia.length - 1;
  int get estrellas => 1 + (pagada ? 0 : 1) + (jugadas <= mesa.par ? 1 : 0);

  Pieza _parece(int g) => notas[g] ?? mesa.guardias[g].parece;

  /// La mesa tal como la ve quien juega: apariencias más sus notas.
  Estado get _creo => Estado(mesa.como(guardias: [for (final (g, x) in mesa.guardias.indexed) Guardia(_parece(g), _parece(g), x.ruta)]), e.yo, e.ahora, e.luego, e.pasos,
      reglas: Reglas(reyMuerde: !ultima, mansas: {for (final n in notas.entries) if (n.value == null) n.key}));

  bool _peligro(int a) {
    final x = _creo.mueve(a);
    return !x.ganado && x.mordisco != null;
  }

  void _toca(int a) {
    if (mordida != null || e.ganado) return;
    if (!e.jugadas.contains(a)) return _mira(e.quien(a));
    final esperado = !_peligro(a), g = e.quien(a), n = e.mueve(a), m = n.ganado ? null : n.mordisco;
    toque(g == null ? 'carta' : 'nota${jugadas % 5}');
    setState(() {
      mirada = pista = null;
      avisado = false;
      if (mesa.mantel && esMantel(a) && !mantelVisto) mantelVisto = true;
      historia.add(m == null && !n.ganado ? n.ronda : n);
      mordida = m;
      if (m != null) {
        aviso = esperado ? 'Te han comido, y nada lo avisaba. Eso no lo hace ${_una(_parece(m))}. Deshaz, toca esa pieza y duda de ella.' : 'Te ha comido ${_una(_parece(m))}. Deshaz y prueba otro camino.';
      } else if (g != null && !n.ganado && mesa.guardias[g].tipo != _parece(g)) {
        aviso = 'Parecía ${_una(_parece(g))}, pero tu estómago dice que era ${_una(mesa.guardias[g].tipo)}.';
      } else {
        aviso = g == null ? '${e.ahora.nombre}: ${_anda(e.ahora)}' : 'Ahora pareces ${_una(e.ahora)}. ${e.ahora.nombre}: ${_anda(e.ahora)}';
      }
    });
    if (m != null) {
      golpe('peligro');
    } else if (n.ganado) {
      golpe('campana');
      widget.memoria.gana('menu', i, estrellas);
    }
  }

  static String _una(Pieza p) => '${p == Pieza.torre || p == Pieza.dama ? 'una' : 'un'} ${p.nombre.toLowerCase()}';

  static String _anda(Pieza p) => switch (p) {
        Pieza.peon => 'un paso recto. Come en diagonal.',
        Pieza.caballo => 'salta en L por encima de todo.',
        Pieza.alfil => 'en diagonal hasta donde vea.',
        Pieza.torre => 'en línea recta hasta donde vea.',
        Pieza.dama => 'en cualquier dirección hasta donde vea.',
        Pieza.rey => 'un paso en cualquier dirección.',
      };

  void _mira(int? g) => setState(() => mirada = g == mirada ? null : g);

  void _deshaz() => setState(() {
        historia.removeLast();
        mordida = mirada = pista = null;
        avisado = false;
        aviso = 'Una jugada atrás.';
      });

  /// La primera ayuda es gratis y dice si vas bien. La segunda enseña la jugada y cuesta una estrella.
  void _pide() {
    var atras = 0;
    while (mordida != null || e.salida == null) {
      historia.removeLast();
      mordida = null;
      atras++;
    }
    final s = e.salida!;
    setState(() {
      mirada = null;
      if (atras > 0) {
        aviso = 'Por ahí ya no se llegaba. Vuelvo a la última jugada buena: quedan ${s.length}.';
        pista = null;
        avisado = true;
      } else if (!avisado) {
        aviso = 'Vas bien: ${s.length == 1 ? 'te falta una jugada' : 'se puede en ${s.length} jugadas'}. Si quieres ver la siguiente, pide otra pista. Cuesta una estrella.';
        avisado = true;
      } else {
        pagada = true;
        pista = s.first;
        aviso = esMantel(s.first) ? 'Mira fuera del tablero.' : 'Prueba la casilla amarilla${_peligro(s.first) ? ', aunque el punto sea rojo' : ''}.';
      }
    });
  }

  Future<void> _duda(int g) async {
    final r = await showModalBottomSheet<(Pieza?,)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pizarra,
      builder: (c) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('¿Qué crees que es?', style: titular(24)),
          const SizedBox(height: 6),
          Text('Es una nota tuya. Los puntos rojos la tendrán en cuenta.', style: letra(16, color: tenue)),
          const SizedBox(height: 16),
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final p in Pieza.values)
              Semantics(button: true, label: p.nombre, child: GestureDetector(key: ValueKey('es_${p.name}'), onTap: () => Navigator.pop(c, (p,)), child: Peana(p, 72, fuera: _parece(g) == p && (!notas.containsKey(g) || notas[g] != null) ? amarillo : null))),
          ]),
          const SizedBox(height: 16),
          Boton('No muerde', () => Navigator.pop(c, (null,)), key: const ValueKey('es_mansa'), color: verde),
        ]),
      ),
    );
    if (r != null && mounted) setState(() => notas[g] = r.$1);
  }

  void _sigue() {
    if (fase == _Fase.despues && i == menu.pregunta['tras']) return setState(() => fase = _Fase.pregunta);
    if (fase == _Fase.despues && ultima) return setState(() => fase = _Fase.decide);
    if (ultima) return Navigator.pop(context);
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => MesaPantalla(menu, i + 1, widget.memoria)));
  }

  Relato _relato(dynamic l, String boton, VoidCallback al, {String? titulo, String? sub}) =>
      Relato(_lineas(l), key: ValueKey(fase), nombre: menu.nombre, retrato: (q) => Peana(Pieza.values.byName(q), 58), boton: boton, alAcabar: al, titulo: titulo, sub: sub, color: menu.color(i));

  @override
  Widget build(BuildContext context) {
    final p = menu.plato(i), t = menu.texto(i);
    return Pantalla(
      titulo: fase == _Fase.intro ? '' : '${p['plato']} ${i % Menu.porPlato + 1}/${Menu.porPlato}',
      reglas: _reglas,
      extra: fase != _Fase.juego ? null : Semantics(label: '$jugadas jugadas. Lo ideal son ${mesa.par}', excludeSemantics: true, child: Text('$jugadas de ${mesa.par}', textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), style: letra(17, color: jugadas > mesa.par ? tenue : amarillo, peso: FontWeight.w700))),
      child: switch (fase) {
        _Fase.intro => _relato(p['intro'], 'Sentarse a la mesa', () => setState(() => fase = _Fase.juego), titulo: p['titulo'] as String, sub: p['plato'] as String),
        _Fase.juego => _juego(),
        _Fase.despues => _relato(t['despues'], ultima || i == menu.pregunta['tras'] ? 'Seguir' : 'Siguiente mesa', _sigue),
        _Fase.pregunta => _pregunta(),
        _Fase.acierto => _relato(menu.pregunta['acierto'], 'Siguiente mesa', _sigue),
        _Fase.decide => _decide(),
        _Fase.desenlace => _relato(((menu.decision['opciones'] as List)[final_] as Map)['final'], 'Fin', _sigue),
      },
    );
  }

  Widget _centrado(List<Widget> w) => LayoutBuilder(
        builder: (_, k) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: ConstrainedBox(constraints: BoxConstraints(minHeight: k.maxHeight), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: w)),
        ),
      );

  Widget _pregunta() {
    final r = menu.pregunta['respuestas'] as Map<String, dynamic>;
    Widget ficha(String q, Widget w, String nombre, VoidCallback al) => Semantics(button: true, label: nombre, excludeSemantics: true, child: GestureDetector(key: ValueKey('quien_$q'), onTap: al, child: SizedBox(width: 92, child: Column(children: [w, const SizedBox(height: 8), Text(nombre, textAlign: TextAlign.center, style: letra(16, peso: FontWeight.w600))]))));
    return _centrado([
      const SizedBox(height: 16),
      Text(menu.pregunta['texto'] as String, textAlign: TextAlign.center, style: titular(32, color: amarillo)),
      const SizedBox(height: 26),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 18, children: [
        for (final q in r.keys) ficha(q, Peana(Pieza.values.byName(q), 72), menu.nombre(q).split(',').first, () => setState(() => respuesta = q)),
        ficha('tu', const Peana(Pieza.peon, 72, tu: true), 'Tú', () {
          golpe('trueno');
          setState(() => fase = _Fase.acierto);
        }),
      ]),
      const SizedBox(height: 24),
      Text(respuesta == null ? 'Lo que sabes basta para contestar.' : '«${r[respuesta]}»', textAlign: TextAlign.center, style: letra(18, color: respuesta == null ? tenue : crema)),
      const SizedBox(height: 16),
    ]);
  }

  Widget _decide() => _centrado([
        dibujo('m_corona', 110),
        const SizedBox(height: 22),
        Text(menu.decision['texto'] as String, textAlign: TextAlign.center, style: letra(21, peso: FontWeight.w600)),
        const SizedBox(height: 26),
        for (final (k, o) in (menu.decision['opciones'] as List).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Boton((o as Map)['boton'] as String, () {
              toque('campana');
              setState(() {
                final_ = k;
                fase = _Fase.desenlace;
              });
            }, key: ValueKey('decide$k'), color: k == 0 ? amarillo : crema),
          ),
      ]);

  Widget _juego() => Padding(
        padding: const EdgeInsets.fromLTRB(10, 2, 10, 12),
        child: Column(children: [
          Expanded(child: Center(child: AspectRatio(aspectRatio: ancho / alto, child: LayoutBuilder(builder: (_, k) => _tablero(k.maxWidth / ancho))))),
          const SizedBox(height: 12),
          SizedBox(height: 104, child: e.ganado ? _fin() : _panel()),
          const SizedBox(height: 10),
          if (e.ganado)
            Boton('Seguir', () => setState(() => fase = _Fase.despues), key: const ValueKey('siguiente'), color: amarillo)
          else
            Row(children: [
              Expanded(child: Boton('Pista', _pide, key: const ValueKey('pista'))),
              const SizedBox(width: 12),
              Expanded(child: Boton('Deshacer', jugadas == 0 ? null : _deshaz, key: const ValueKey('deshacer'), color: mordida != null ? amarillo : pizarra)),
            ]),
        ]),
      );

  Widget _fin() => Rebote(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Estrellas(estrellas, lado: 44),
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(jugadas <= mesa.par ? (pagada ? 'Jugadas ideales' : 'Perfecto') : 'Se puede en ${mesa.par} jugadas. Has hecho $jugadas', style: letra(17, peso: FontWeight.w600)))),
        ]),
      );

  Widget _panel() {
    Widget mitad(String t, Pieza p, bool fuerte) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedSwitcher(duration: const Duration(milliseconds: 220), transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w), child: KeyedSubtree(key: ValueKey('$t${p.name}'), child: dibujo(p.name, 34, color: fuerte ? tinta : const Color(0xFF77706A)))),
          Text(t, textScaler: TextScaler.noScaling, style: letra(13, color: tinta, peso: fuerte ? FontWeight.w700 : FontWeight.w500)),
        ]);
    final g = mirada;
    return Row(children: [
      Semantics(label: 'Ahora eres ${e.ahora.nombre}. Luego, ${e.luego.nombre}', excludeSemantics: true, child: Domino(mitad('Ahora', e.ahora, true), mitad('Luego', e.luego, false), alto: 66)),
      const SizedBox(width: 14),
      Expanded(
        child: g == null
            ? Align(alignment: Alignment.centerLeft, child: SingleChildScrollView(child: Text(aviso, style: letra(16, color: mordida != null ? const Color(0xFFFF9A94) : crema, peso: FontWeight.w600))))
            : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Expanded(child: Align(alignment: Alignment.centerLeft, child: SingleChildScrollView(child: Text('${_parece(g).nombre}: «${(menu.plato(i)['dichos'] as Map)[mesa.guardias[g].parece.name] ?? '…'}»', style: letra(16, peso: FontWeight.w600))))),
                SizedBox(
                  height: 44,
                  child: TextButton(
                    key: const ValueKey('dudar'),
                    style: TextButton.styleFrom(backgroundColor: pizarra, foregroundColor: amarillo, minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () => _duda(g),
                    child: Text(notas.containsKey(g) ? (notas[g] == null ? 'Crees que no muerde' : 'Crees que es ${_una(notas[g]!)}') : 'Dudar de ella', maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), style: letra(15, color: amarillo, peso: FontWeight.w700)),
                  ),
                ),
              ]),
      ),
    ]);
  }

  Widget _tablero(double u) {
    final libre = mordida == null && !e.ganado, van = libre ? e.jugadas : <int>{}, creo = _creo;
    final muerde = mirada == null || e.pasos[mirada!] < 0 || notas.containsKey(mirada) && notas[mirada] == null ? <int>{} : creo.alcance(e.sitio(mirada!)!, _parece(mirada!), comiendo: true);
    // Dónde irá cada ronda en su próximo paso.
    final pasos = {for (final (g, x) in mesa.guardias.indexed) if (e.pasos[g] >= 0 && x.ruta.length > 1) x.ruta[(e.pasos[g] + 1) % x.ruta.length]};
    Rect en(int x) => Rect.fromLTWH(x % ancho * u, x ~/ ancho * u, u, u);
    Widget ve(int x) {
      final g = e.quien(x), va = van.contains(x), se = va && (mantelVisto || !esMantel(x)), mal = se && _peligro(x);
      final cosa = mesa.cosas.contains(x);
      return Positioned.fromRect(
        rect: en(x),
        child: Semantics(
          button: va || g != null,
          label: '${g != null ? '${_parece(g).nombre}${g == 0 ? ' en el plato' : ''}, ' : cosa ? 'Ocupada, ' : ''}fila ${x ~/ ancho}, columna ${x % ancho}${se ? (mal ? ', te comen' : ', puedes ir') : ''}',
          child: GestureDetector(
            key: ValueKey('c$x'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _toca(x),
            onLongPress: g == null ? null : () => _mira(g),
            child: Stack(alignment: Alignment.center, children: [
              if (pista == x) Container(margin: const EdgeInsets.all(2), decoration: BoxDecoration(color: amarillo, border: Border.all(color: tinta, width: 3), borderRadius: BorderRadius.circular(u * .2))),
              if (muerde.contains(x)) Container(color: const Color(0x73D42F2A)),
              if (cosa) dibujo(cosas[x % cosas.length], u * .8),
              if (pasos.contains(x)) SizedBox.square(dimension: u * .72, child: const CustomPaint(painter: Migas3())),
              if (se && g == null) SizedBox.square(dimension: u * .36, child: CustomPaint(painter: Punto(rojo: mal))),
            ]),
          ),
        ),
      );
    }

    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(child: CustomPaint(painter: Tablero(menu.color(i), migas: mesa.mantel ? 60 : 14))),
      for (var x = 0; x < casillas; x++) if (mesa.mantel || !esMantel(x)) ve(x),
      for (final (g, x) in mesa.guardias.indexed)
        if (e.sitio(g) case final s?)
          AnimatedPositioned.fromRect(
            key: ValueKey('g$g'),
            rect: en(mordida == g ? e.yo : s),
            // Se mueven cuando tú ya has llegado: primero tu jugada, luego la suya.
            duration: const Duration(milliseconds: 440),
            curve: const Interval(.5, 1, curve: Curves.easeInOut),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  if (g == 0) SizedBox.square(dimension: u * .98, child: const CustomPaint(painter: Plato())),
                  Peana(_parece(g), u * (g == 0 ? .68 : .8), amiga: libre && _parece(g) == e.ahora, fuera: van.contains(s) ? (_peligro(s) ? const Color(0xFFD42F2A) : amarillo) : (mirada == g ? rojo : null)),
                  if (notas.containsKey(g)) Positioned(right: u * .02, top: u * .02, child: Container(width: u * .3, height: u * .3, alignment: Alignment.center, decoration: const BoxDecoration(color: morado, shape: BoxShape.circle), child: Text('?', textScaler: TextScaler.noScaling, style: titular(u * .2, color: tinta)))),
                  if (x.ruta.length > 1) Positioned(left: u * .04, bottom: u * .02, child: Container(padding: EdgeInsets.all(u * .03), decoration: const BoxDecoration(color: tinta, shape: BoxShape.circle), child: Icon(Icons.directions_walk_rounded, size: u * .2, color: amarillo))),
                ]),
              ),
            ),
          ),
      AnimatedPositioned.fromRect(
        key: const ValueKey('yo'),
        rect: en(e.yo),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: IgnorePointer(
          child: Semantics(
            label: 'Tú, ${e.ahora.nombre}, fila ${e.yo ~/ ancho}, columna ${e.yo % ancho}',
            child: AnimatedOpacity(opacity: mordida == null ? 1 : 0, duration: const Duration(milliseconds: 440), curve: const Interval(.7, 1), child: Center(child: Peana(e.ahora, u * .86, tu: true))),
          ),
        ),
      ),
    ]);
  }
}
