import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'memoria.dart';
import 'plato_piezas.dart';
import 'plato_reglas.dart';

const _reglas = [
  'Registra la casa: toca los objetos con un punto amarillo. Cada uno guarda algo.',
  'Coloca a cada persona en su casilla. Nadie comparte fila ni columna, y nadie se pone encima de un objeto.',
  '«Al lado» es arriba, abajo, a la izquierda o a la derecha, aunque haya una pared en medio.',
  'La víctima también cuenta como persona.',
  'Lo que encuentras es verdad. Lo que te dicen, depende.',
  '«Comprobar» marca las pistas que no cuadran con tu plano. Es gratis.',
  'Si las cuentas no salen de ninguna manera, algo que das por hecho es falso. Usa «Sospecho». Equivocarte cuesta una estrella.',
];
const _rosado = Color(0xFFFF9A94);
const _golpes = {TipoGiro.miente: 'Mentira', TipoGiro.misma: 'La misma persona', TipoGiro.hueco: 'Está hueco', TipoGiro.victima: 'El muerto es otro'};

/// La caja con los seis casos. Se abren en orden: es una sola historia.
class Caja extends StatelessWidget {
  const Caja({super.key, required this.plato, required this.memoria, required this.sueltos});
  final Plato plato;
  final Memoria memoria;

  /// Pantalla de los casos cortos, sin historia.
  final Widget Function() sueltos;

  @override
  Widget build(BuildContext context) => Pantalla(
        titulo: 'Un plato de más',
        reglas: _reglas,
        child: ListenableBuilder(
          listenable: memoria,
          builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
            Text('Una casa. Seis cenas. En la mesa siempre hay un plato que sobra.', style: letra(18, peso: FontWeight.w600)),
            const SizedBox(height: 18),
            for (final (i, c) in plato.casos.indexed) _carpeta(context, i, c),
            const SizedBox(height: 10),
            Boton('Casos sueltos, sin historia', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => sueltos())), key: const ValueKey('sueltos')),
          ]),
        ),
      );

  Widget _carpeta(BuildContext context, int i, CasoPlato c) {
    final e = memoria.estrellas('plato', i), abierto = i == 0 || memoria.estrellas('plato', i - 1) > 0, color = abierto ? Color(c.color) : pizarra, sobre = abierto ? tinta : tenue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Transform.rotate(
        angle: i.isEven ? -.012 : .012,
        child: Material(
          color: color,
          elevation: 6,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(4), topRight: Radius.circular(26), bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12))),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('caso$i'),
            onTap: abierto
                ? () {
                    toque('papel');
                    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CasoPantalla(plato, i, memoria)));
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${c.ano}', style: titular(34, color: sobre)),
                    Text(abierto ? c.titulo : 'Resuelve antes el caso anterior', style: letra(17, color: sobre, peso: FontWeight.w700)),
                    if (e > 0) Estrellas(e, color: tinta) else if (memoria.aMedias('plato$i') != null) Text('A medias', style: letra(15, color: sobre)),
                  ]),
                ),
                if (abierto) Transform.rotate(angle: .06, child: Retrato(c.victima, 70, muerto: e > 0)) else const Icon(Icons.lock_rounded, color: tenue, size: 30),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Fase { intro, plano, acusar, fin, decide, desenlace }

class CasoPantalla extends StatefulWidget {
  const CasoPantalla(this.plato, this.i, this.memoria, {super.key});
  final Plato plato;
  final int i;
  final Memoria memoria;
  @override
  State<CasoPantalla> createState() => _CasoPantallaState();
}

class _CasoPantallaState extends State<CasoPantalla> {
  late final CasoPlato caso = widget.plato.casos[widget.i];
  late Estado e = Estado(widget.plato, caso, 0);
  var fase = _Fase.intro;
  int estrellas = 3;
  final vistas = <String>{}, tachadas = <int>{};
  final donde = <String, int>{};
  final respuestas = <int, int>{};
  int? decision;

  // Lo que sigue no se guarda.
  String? elegida, aviso, pistaDada;
  Dato? pista;
  bool avisoMalo = false, pruebas = false, buscaMuro = false;
  final malas = <Dato>{};
  Set<int> foco = {};

  @override
  void initState() {
    super.initState();
    if (widget.memoria.aMedias('plato${widget.i}') case final g?) {
      final j = jsonDecode(g) as Map<String, dynamic>;
      e = Estado(widget.plato, caso, j['giros'] as int);
      estrellas = j['estrellas'] as int;
      vistas.addAll((j['vistas'] as List).cast<String>());
      tachadas.addAll((j['tachadas'] as List).cast<int>());
      donde.addAll((j['donde'] as Map<String, dynamic>).cast<String, int>());
      fase = _Fase.values.byName(j['fase'] as String);
    } else {
      toque('trueno');
    }
  }

  void _guarda() => widget.memoria.guarda('plato${widget.i}', jsonEncode({'giros': e.giros, 'estrellas': estrellas, 'vistas': [...vistas], 'tachadas': [...tachadas], 'donde': donde, 'fase': fase.name}));

  void _cambia(VoidCallback f) {
    setState(() {
      malas.clear();
      foco = {};
      pista = null;
      aviso = null;
      avisoMalo = false;
      f();
    });
    _guarda();
  }

  void _dice(String t, {bool malo = false}) {
    aviso = t;
    avisoMalo = malo;
  }

  void _pierde() => estrellas = max(1, estrellas - 1);
  String nombre(String q) => widget.plato.gente[q]!.nombre;
  bool get _registrado => vistas.length == caso.cosas.length;

  // ---- Plano ----

  void _toca(int x) {
    if (fase != _Fase.plano) return;
    if (buscaMuro) return _golpea(x);
    final o = caso.cosas.where((o) => o.en == x).firstOrNull;
    if (o != null) {
      _registra(o);
      return;
    }
    if (!e.libre(x)) {
      setState(() => _dice(e.muro(x) ? 'Un muro grueso. En el plano no pone nada más.' : ''));
      return;
    }
    if (elegida case final q?) return _pon(q, x);
    final q = donde.entries.where((p) => p.value == x).firstOrNull?.key;
    toque('carta');
    _cambia(() {
      if (q != null) {
        donde.remove(q);
        elegida = q;
      } else if (!tachadas.remove(x)) {
        tachadas.add(x);
      }
    });
  }

  void _pon(String q, int x) {
    if (fase != _Fase.plano || !e.libre(x)) return;
    final o = donde.entries.where((p) => p.key != q && (p.value ~/ lado == x ~/ lado || p.value % lado == x % lado)).firstOrNull;
    if (o != null) {
      toque('carta');
      setState(() => _dice('${nombre(o.key)} ya ocupa esa fila o esa columna', malo: true));
      return;
    }
    toque('nota${e.gente.indexOf(q) % 5}');
    _cambia(() {
      donde[q] = x;
      tachadas.remove(x);
      elegida = null;
    });
  }

  Future<void> _registra(Objeto o) async {
    final cerrado = o.cierra != null && !vistas.contains(o.cierra);
    final nuevo = !cerrado && !vistas.contains(o.que);
    toque(cerrado ? 'peligro' : 'papel');
    if (nuevo) {
      _cambia(() {
        vistas.add(o.que);
        pruebas = true;
      });
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: pizarra,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
        child: Column(children: [
          Rebote(child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: cerrado ? tenue : crema, borderRadius: BorderRadius.circular(26)), child: dibujo('c_${o.que}', 110))),
          const SizedBox(height: 16),
          Text(cerrado ? 'Está cerrado con llave. Alguien la habrá escondido en otra parte.' : o.texto, textAlign: TextAlign.center, style: letra(18)),
          if (!cerrado) ...[
            if (o.nota case final n?) Padding(padding: const EdgeInsets.only(top: 18), child: Nota(n)),
            if (o.planos) ...[
              const SizedBox(height: 16),
              Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [for (final c in widget.plato.casos.take(5)) PlanoSobrante(widget.plato, c)]),
              const SizedBox(height: 12),
              Text('Cinco personas en una casa de seis filas y seis columnas. Siempre sobra una de cada.', textAlign: TextAlign.center, style: letra(17, color: amarillo, peso: FontWeight.w600)),
            ],
            for (final d in o.datos) Padding(padding: const EdgeInsets.only(top: 12), child: Text(e.texto(d), textAlign: TextAlign.center, style: letra(17, color: amarillo, peso: FontWeight.w700))),
          ],
          const SizedBox(height: 22),
          Boton(cerrado ? 'Seguir buscando' : 'Guardar', () => Navigator.pop(context), key: const ValueKey('cierra'), color: amarillo),
        ]),
      ),
    );
  }

  void _comprueba() {
    final ps = [for (final o in caso.cosas) if (vistas.contains(o.que)) ...o.datos, for (final d in e.dichos) ...d.datos];
    final f = [for (final p in ps) if (e.cumple(p, donde) == false) p], todos = donde.length == e.gente.length;
    _cambia(() {
      elegida = null;
      if (f.isNotEmpty) {
        malas.addAll(f);
        _dice(f.length == 1 ? 'Una pista no cuadra con tu plano' : '${f.length} pistas no cuadran con tu plano', malo: true);
        pruebas = !e.dichos.any((d) => d.datos.any(malas.contains));
      } else if (!todos) {
        _dice(donde.isEmpty ? 'Coloca a alguien primero' : 'De momento, todo cuadra');
      } else if (!_registrado) {
        _dice('Cuadra, pero aún te queda algo por registrar');
      } else if (e.pendiente != null) {
        _dice('Todo cuadra. Y aun así, nadie estaba con ${nombre(e.muerto)}.');
      } else {
        fase = _Fase.acusar;
      }
    });
    fase == _Fase.acusar ? golpe('campana') : toque(f.isEmpty ? 'encaja' : 'peligro');
  }

  // ---- Pistas ----

  void _pide() {
    final falta = caso.cosas.where((o) => !vistas.contains(o.que)).toList();
    toque('encaja');
    if (falta.isNotEmpty) {
      // Lo que está cerrado, para el final: primero la llave.
      final o = falta.firstWhere((o) => o.cierra == null || vistas.contains(o.cierra));
      return _cambia(() {
        foco = {o.en};
        _dice('Te queda algo por registrar en ${widget.plato.salas[widget.plato.casa[o.en]]}');
      });
    }
    final g = e.pendiente, sinSalida = g != null && e.soluciones(e.datos, tope: 1).isEmpty;
    final paso = sinSalida ? null : e.paso(donde);
    if (g != null && paso == null) {
      final k = 'giro${e.giros}', otra = pistaDada == k;
      return _cambia(() {
        pistaDada = k;
        if (otra) _pierde();
        _dice(otra ? g.pista : (sinSalida ? 'Con lo que das por hecho, nadie puede encajar. Algo es falso. Usa «Sospecho».' : 'Todos están en su sitio y la víctima, sola. Usa «Sospecho».'));
      });
    }
    if (paso == null) return _cambia(() => _dice('Todos están en su sitio. Pulsa «Comprobar».'));
    final k = 'paso${paso.quien}', otra = pistaDada == k;
    _cambia(() {
      // Quien esté mal puesto vuelve a la fila de abajo.
      donde.removeWhere((q, x) => caso.sitios[q] != x);
      pistaDada = k;
      pista = paso.pista;
      if (pista case final p?) pruebas = caso.cosas.any((o) => o.datos.contains(p));
      if (otra) {
        _pierde();
        donde[paso.quien] = paso.en;
        _dice('${nombre(paso.quien)} solo puede estar ahí');
      } else {
        elegida = paso.quien;
        _dice('Ya puedes colocar a ${nombre(paso.quien)}. Empieza por la pista marcada.');
      }
    });
  }

  // ---- Sospechas ----

  Future<void> _sospecha() async {
    toque();
    final s = await Navigator.push<(TipoGiro, List<Object>)>(context, MaterialPageRoute(builder: (_) => _Sospecha(e, vistas)));
    if (s == null || !mounted) return;
    final (tipo, x) = s;
    if (tipo == TipoGiro.hueco) {
      return _cambia(() {
        buscaMuro = true;
        elegida = null;
        _dice('Toca el muro que quieras golpear');
      });
    }
    final g = e.pendiente;
    switch (tipo) {
      case TipoGiro.miente:
        final (i, o) = (x[0] as int, x[1] as Objeto);
        if (!e.desmiente(o, e.dichos[i])) return _falla('Eso no lo desmiente. Las dos cosas pueden ser ciertas a la vez.');
        if (g?.tipo == tipo && g?.dicho == i) return _acierta(g!);
        // Chocan de verdad: la idea es buena y no cuesta nada, pero no explica el caso.
        return _cambia(() => _dice('Es cierto, chocan. Pero aunque mintiera, las cuentas seguirían sin salir. Tiene que haber otra explicación.'));
      case TipoGiro.misma:
        if (g?.tipo == tipo && x.toSet().containsAll([g!.a, g.b])) return _acierta(g);
      case TipoGiro.victima:
        if (g?.tipo == tipo && x[0] == g!.a) return _acierta(g);
      case TipoGiro.hueco:
    }
    _falla(g == null ? 'No hace falta: las cuentas pueden salir sin eso.' : 'Aunque fuera así, las cuentas seguirían sin salir.');
  }

  void _golpea(int x) {
    if (!e.muro(x)) return _cambia(() => buscaMuro = false);
    final g = caso.giros.skip(e.giros).where((g) => g.tipo == TipoGiro.hueco && g.en == x).firstOrNull;
    buscaMuro = false;
    if (g == null) return _falla('Golpeas. Suena macizo.');
    if (g != e.pendiente) return _cambia(() => _dice('Puede que sí. Pero antes, alguien te ha contado una mentira.'));
    _acierta(g);
  }

  void _falla(String t) {
    golpe('peligro');
    _cambia(() {
      _pierde();
      _dice(t, malo: true);
    });
  }

  Future<void> _acierta(Giro g) async {
    golpe('trueno');
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => PopScope(
          canPop: false,
          child: Scaffold(backgroundColor: Colors.black, body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Relato(g.cuenta, nombre: (q) => widget.plato.gente[q]!.nombre, titulo: _golpes[g.tipo], boton: 'Volver al plano', alAcabar: () => Navigator.pop(context)))))),
        ),
      ),
    );
    if (!mounted) return;
    _cambia(() {
      e = Estado(widget.plato, caso, e.giros + 1);
      donde.removeWhere((q, _) => !e.gente.contains(q));
      elegida = null;
      pistaDada = null;
      pruebas = false;
      _dice('Ahora las cuentas pueden salir');
    });
  }

  // ---- Acusación y final ----

  void _acusa() {
    final m = [for (final (i, p) in caso.preguntas.indexed) if (respuestas[i] != p.buena) i].length;
    if (m > 0) {
      golpe('peligro');
      return _cambia(() {
        _pierde();
        _dice(m == 1 ? 'Hay un error' : 'Hay dos errores o más', malo: true);
      });
    }
    golpe('campana');
    _cambia(() => fase = _Fase.fin);
  }

  void _termina() {
    widget.memoria.gana('plato', widget.i, estrellas);
    widget.memoria.guarda('plato${widget.i}', null);
    final sigue = widget.i + 1 < widget.plato.casos.length;
    if (sigue) {
      Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => CasoPantalla(widget.plato, widget.i + 1, widget.memoria)));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sigue = widget.i + 1 < widget.plato.casos.length;
    return Pantalla(
      titulo: fase == _Fase.intro ? '' : '${caso.ano}. ${caso.titulo}',
      extra: fase == _Fase.intro ? null : Estrellas(estrellas),
      reglas: _reglas,
      fondo: fase == _Fase.plano || fase == _Fase.acusar ? carbon : const Color(0xFF141213),
      child: switch (fase) {
        _Fase.intro => Relato(caso.intro, nombre: (q) => widget.plato.gente[q]!.nombre, sub: '${caso.ano}', titulo: caso.titulo, color: Color(caso.color), boton: 'Abrir el plano', alAcabar: () => _cambia(() => fase = _Fase.plano)),
        _Fase.plano || _Fase.acusar => _mesa(),
        _Fase.fin => Relato(caso.fin, key: const ValueKey('fin'), nombre: (q) => widget.plato.gente[q]!.nombre, boton: caso.decision != null ? 'Decidir' : (sigue ? 'Siguiente caso' : 'Cerrar la caja'), alAcabar: () => caso.decision == null ? _termina() : _cambia(() => fase = _Fase.decide)),
        _Fase.decide => _decide(caso.decision!),
        _Fase.desenlace => Relato(caso.decision!.opciones[decision ?? 0].$2, key: const ValueKey('desenlace'), nombre: (q) => widget.plato.gente[q]!.nombre, boton: 'Cerrar la caja', alAcabar: _termina),
      },
    );
  }

  Widget _decide(({String texto, List<(String, List<Linea>)> opciones}) d) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            dibujo('c_martillo', 120),
            const SizedBox(height: 18),
            Text(d.texto, textAlign: TextAlign.center, style: letra(20)),
            const SizedBox(height: 26),
            for (final (i, o) in d.opciones.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Boton(o.$1, key: ValueKey('decide$i'), color: i == 0 ? amarillo : crema, () {
                  golpe(i == 0 ? 'trueno' : 'encaja');
                  setState(() {
                    decision = i;
                    fase = _Fase.desenlace;
                  });
                }),
              ),
          ]),
        ),
      );

  Widget _mesa() => LayoutBuilder(builder: (context, k) {
        final l = min(k.maxWidth - 20, k.maxHeight * .52);
        return Column(children: [
          SizedBox.square(dimension: l, child: _mapa(l / lado)),
          if (fase == _Fase.acusar) Expanded(child: _acusacion()) else ...[
            _gente(k.maxWidth),
            Expanded(child: _libreta()),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
              child: Row(children: [
                Expanded(flex: 3, child: Boton('Pista', _pide, key: const ValueKey('pista'))),
                const SizedBox(width: 8),
                Expanded(flex: 4, child: Boton('Sospecho', _sospecha, key: const ValueKey('sospecho'), color: rojo)),
                const SizedBox(width: 8),
                Expanded(flex: 5, child: Boton('Comprobar', _comprueba, key: const ValueKey('comprobar'), color: amarillo)),
              ]),
            ),
          ],
        ]);
      });

  Widget _mapa(double c) {
    final luces = {for (final o in caso.cosas) if (vistas.contains(o.que)) widget.plato.casa[o.en]};
    for (final s in widget.plato.salas.keys) {
      if (!caso.cosas.any((o) => widget.plato.casa[o.en] == s)) luces.add(s);
    }
    return Stack(children: [
      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: Casa(widget.plato, Color(caso.color), luces, {...e.huecos})))),
      Positioned.fill(child: Lluvia(widget.plato.casa)),
      for (var x = 0; x < lado * lado; x++)
        Positioned(
          left: (x % lado) * c,
          top: (x ~/ lado) * c,
          width: c,
          height: c,
          child: DragTarget<String>(onWillAcceptWithDetails: (_) => fase == _Fase.plano && e.libre(x), onAcceptWithDetails: (d) => _pon(d.data, x), builder: (_, encima, _) => _casilla(x, c, encima.isNotEmpty)),
        ),
    ]);
  }

  Widget _casilla(int x, double c, bool encima) {
    final o = caso.cosas.where((o) => o.en == x).firstOrNull, q = donde.entries.where((p) => p.value == x).firstOrNull?.key;
    final ocupada = elegida != null && o == null && q == null && e.libre(x) && donde.entries.any((p) => p.key != elegida && (p.value ~/ lado == x ~/ lado || p.value % lado == x % lado));
    final sala = e.muro(x) ? 'muro' : widget.plato.salas[widget.plato.casa[x]]!;
    return Semantics(
      button: true,
      label: 'Fila ${x ~/ lado + 1}, columna ${x % lado + 1}, $sala${o != null ? ', ${widget.plato.nombreCosa[o.que]}${vistas.contains(o.que) ? '' : ', sin registrar'}' : q != null ? ', ${nombre(q)}' : tachadas.contains(x) ? ', tachada' : ''}',
      child: GestureDetector(
        key: ValueKey('c$x'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _toca(x),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: encima ? const Color(0xAAFFC93C) : (ocupada ? const Color(0x59141013) : null),
            border: foco.contains(x) || buscaMuro && e.muro(x) ? Border.all(color: amarillo, width: 4) : null,
          ),
          child: Stack(alignment: Alignment.center, children: [
            if (o != null) ...[
              Transform.translate(offset: const Offset(3, 4), child: dibujo('c_${o.que}', c * .74, color: const Color(0x4D000000))),
              dibujo('c_${o.que}', c * .74),
              if (!vistas.contains(o.que)) Positioned(right: c * .08, top: c * .08, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: amarillo, shape: BoxShape.circle, border: Border.all(color: tinta, width: 2)))),
            ] else if (q != null)
              Rebote(key: ValueKey('$q$x'), child: _mueve(q, Retrato(q, c * .84, muerto: q == e.muerto)))
            else if (tachadas.contains(x))
              Icon(Icons.close_rounded, size: c * .5, color: const Color(0xCC211F20)),
          ]),
        ),
      ),
    );
  }

  Widget _mueve(String q, Widget w) => fase != _Fase.plano
      ? w
      : Draggable<String>(
          data: q,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: Transform.translate(offset: const Offset(-34, -64), child: Retrato(q, 68, muerto: q == e.muerto)),
          childWhenDragging: Opacity(opacity: .3, child: w),
          onDragStarted: () => setState(() => elegida = null),
          child: w,
        );

  Widget _gente(double w) {
    final n = e.gente.length, l = min(56.0, (w - 20) / n - 8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (final q in e.gente)
          Semantics(
            button: true,
            selected: elegida == q,
            label: '${nombre(q)}${q == e.muerto ? ', la víctima' : ''}${donde.containsKey(q) ? ', en el plano' : ''}',
            child: GestureDetector(
              key: ValueKey('p_$q'),
              onTap: () {
                toque();
                setState(() {
                  elegida = elegida == q ? null : q;
                  aviso = elegida == null ? null : '${nombre(q)}. ${widget.plato.gente[q]!.quien}';
                  avisoMalo = false;
                });
              },
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: donde.containsKey(q) && elegida != q ? .4 : 1,
                  child: Column(children: [
                    _mueve(q, Retrato(q, l, muerto: q == e.muerto, elegido: elegida == q)),
                    SizedBox(width: l + 6, child: FittedBox(fit: BoxFit.scaleDown, child: Text(nombre(q), textScaler: TextScaler.noScaling, style: letra(12, color: elegida == q ? amarillo : crema, peso: FontWeight.w600)))),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _libreta() => ListView(padding: const EdgeInsets.fromLTRB(14, 2, 14, 8), children: [
        if (aviso case final t? when t.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Semantics(liveRegion: true, child: Text(t, textAlign: TextAlign.center, style: letra(15, color: avisoMalo ? _rosado : amarillo, peso: FontWeight.w700)))),
        Row(children: [
          Expanded(child: _pestana('Dicen', !pruebas, 'dicen', () => pruebas = false)),
          const SizedBox(width: 8),
          Expanded(child: _pestana('Encontrado ${vistas.length}/${caso.cosas.length}', pruebas, 'encontrado', () => pruebas = true)),
        ]),
        const SizedBox(height: 4),
        if (!pruebas)
          for (final (i, d) in e.dichos.indexed) _pista(Retrato(d.de, 46), '«${d.texto}»', d.datos, antes: identical(d, caso.dichos[i]) ? null : caso.dichos[i].texto)
        else if (vistas.isEmpty)
          Padding(padding: const EdgeInsets.all(18), child: Text('Toca en el plano los objetos con un punto amarillo', textAlign: TextAlign.center, style: letra(16, color: tenue)))
        else
          for (final o in caso.cosas.reversed)
            if (vistas.contains(o.que)) _pista(Container(width: 46, height: 46, padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: crema, borderRadius: BorderRadius.circular(11)), child: dibujo('c_${o.que}', 36)), o.texto, o.datos, objeto: o),
      ]);

  Widget _pestana(String t, bool si, String k, VoidCallback f) => Semantics(
        selected: si,
        button: true,
        child: InkWell(
          key: ValueKey(k),
          onTap: () => setState(f),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: si ? amarillo : pizarra, width: 3))),
            child: Text(t, textAlign: TextAlign.center, style: letra(16, color: si ? crema : tenue, peso: FontWeight.w700)),
          ),
        ),
      );

  /// Tarjeta de una pista. Tocarla señala en el plano aquello de lo que habla.
  Widget _pista(Widget figura, String t, List<Dato> datos, {String? antes, Objeto? objeto}) {
    final marcada = pista != null && datos.contains(pista);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: marcada ? const Color(0xFF5A4A1E) : pizarra,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            toque();
            if (objeto?.nota != null || objeto?.planos == true) {
              _registra(objeto!);
              return;
            }
            final f = <int>{for (final d in datos) ...[..._senala(d)]};
            setState(() => foco = f.length == foco.length && f.containsAll(foco) ? {} : f);
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              figura,
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (antes != null) Text(antes, style: letra(14, color: _rosado).copyWith(decoration: TextDecoration.lineThrough)),
                  Text(t, style: letra(15)),
                  if (objeto?.nota != null) Text('Tocar para leer la nota', style: letra(14, color: tenue)),
                  for (final d in datos)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text(e.texto(d), style: letra(15, color: malas.contains(d) ? _rosado : amarillo, peso: FontWeight.w700))),
                        if (malas.contains(d)) const Icon(Icons.close_rounded, size: 20, color: _rosado, semanticLabel: 'No cuadra'),
                      ]),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Iterable<int> _senala(Dato d) => [
        for (final v in d.skip(1))
          if (widget.plato.salas.containsKey(v)) ...[for (var x = 0; x < lado * lado; x++) if (widget.plato.casa[x] == v) x]
          else if (caso.cosas.where((o) => o.que == v).firstOrNull case final o?) o.en
          else if (v is String && donde[e.quien(v)] != null) donde[e.quien(v)]!,
      ];

  Widget _acusacion() {
    final listo = respuestas.length == caso.preguntas.length;
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 10), children: [
          Text(aviso ?? 'Todo cuadra. Ahora, cuenta qué pasó.', textAlign: TextAlign.center, style: letra(17, color: avisoMalo ? _rosado : amarillo, peso: FontWeight.w700)),
          for (final (i, p) in caso.preguntas.indexed) ...[
            Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(p.texto, style: titular(19))),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final (j, o) in p.opciones.indexed) _opcion(i, j, o, p.deGente)]),
          ],
        ]),
      ),
      Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 12), child: Boton('Esto es lo que pasó', listo ? _acusa : null, key: const ValueKey('acusa'), color: amarillo)),
    ]);
  }

  Widget _opcion(int i, int j, String o, bool gente) {
    final si = respuestas[i] == j;
    return Semantics(
      selected: si,
      button: true,
      child: Material(
        color: si ? amarillo : pizarra,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('r$i$j'),
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            toque();
            setState(() => respuestas[i] = j);
          },
          child: Padding(
            padding: gente ? const EdgeInsets.all(8) : const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: gente ? Column(children: [Retrato(o, 58), Text(nombre(o), style: letra(13, color: si ? tinta : crema, peso: FontWeight.w600))]) : Text(o, style: letra(16, color: si ? tinta : crema, peso: FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}

/// «Sospecho…»: las cuatro maneras de romper algo que se da por hecho. Están todas desde el primer caso.
class _Sospecha extends StatefulWidget {
  const _Sospecha(this.e, this.vistas);
  final Estado e;
  final Set<String> vistas;
  @override
  State<_Sospecha> createState() => _SospechaState();
}

class _SospechaState extends State<_Sospecha> {
  TipoGiro? tipo;
  final sel = <Object>[];
  Estado get e => widget.e;

  static const _textos = {
    TipoGiro.miente: ('Alguien miente', 'Elige qué dijo y qué objeto lo desmiente'),
    TipoGiro.misma: ('Dos nombres, una persona', 'Elige a las dos'),
    TipoGiro.hueco: ('Un muro está hueco', 'Golpea uno de los muros gruesos'),
    TipoGiro.victima: ('El muerto es otro', 'Elige quién ha muerto de verdad'),
  };

  void _elige(Object x) {
    toque();
    setState(() => sel.contains(x) ? sel.remove(x) : sel.add(x));
    if (sel.length == (tipo == TipoGiro.victima ? 1 : 2)) Navigator.pop(context, (tipo!, [...sel]));
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: tipo == null,
        onPopInvokedWithResult: (ya, _) {
          if (!ya) {
            setState(() {
              tipo = null;
              sel.clear();
            });
          }
        },
        child: Pantalla(
          titulo: tipo == null ? 'Sospecho que…' : _textos[tipo]!.$1,
          fondo: const Color(0xFF141213),
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 24), children: [
            if (tipo == null) ...[
              for (final t in TipoGiro.values) _fila(ValueKey('s_${t.name}'), null, _textos[t]!.$1, _textos[t]!.$2, () => t == TipoGiro.hueco ? Navigator.pop(context, (t, <Object>[])) : setState(() => tipo = t), grande: true),
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('Si te equivocas, pierdes una estrella.', textAlign: TextAlign.center, style: letra(15, color: tenue))),
            ] else if (tipo == TipoGiro.miente)
              if (sel.isEmpty) ...[
                _titulo('¿Qué es mentira?'),
                for (final (i, d) in e.dichos.indexed) _fila(ValueKey('d$i'), Retrato(d.de, 50), '«${d.texto}»', d.datos.map(e.texto).join('. '), () => _elige(i)),
              ] else ...[
                _titulo('¿Qué lo desmiente?'),
                if (!e.caso.cosas.any((o) => widget.vistas.contains(o.que) && o.datos.isNotEmpty)) Text('Todavía no has encontrado nada que sirva de prueba. Registra la casa.', style: letra(17, color: tenue)),
                for (final o in e.caso.cosas)
                  if (widget.vistas.contains(o.que) && o.datos.isNotEmpty) _fila(ValueKey('o_${o.que}'), Container(width: 50, height: 50, padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: crema, borderRadius: BorderRadius.circular(12)), child: dibujo('c_${o.que}', 38)), o.texto, o.datos.map(e.texto).join('. '), () => _elige(o)),
              ]
            else ...[
              _titulo(_textos[tipo]!.$2),
              for (final q in e.gente)
                if (tipo == TipoGiro.misma || q != e.muerto) _fila(ValueKey('q_$q'), Retrato(q, 58, elegido: sel.contains(q)), e.plato.gente[q]!.nombre, e.plato.gente[q]!.quien, () => _elige(q)),
            ],
          ]),
        ),
      );

  Widget _titulo(String t) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t, style: titular(24)));

  Widget _fila(Key k, Widget? figura, String t, String sub, VoidCallback f, {bool grande = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: pizarra,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: k,
            borderRadius: BorderRadius.circular(18),
            onTap: f,
            child: Padding(
              padding: EdgeInsets.all(grande ? 18 : 12),
              child: Row(children: [
                if (figura != null) ...[figura, const SizedBox(width: 14)],
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: grande ? titular(21) : letra(16)), if (sub.isNotEmpty) Text(sub, style: letra(15, color: grande ? tenue : amarillo, peso: FontWeight.w600))])),
              ]),
            ),
          ),
        ),
      );
}
