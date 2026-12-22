import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'diseno.dart';
import 'memoria.dart';
import 'picante_ia.dart';
import 'picante_reglas.dart';

const _reglas = [
  'En cada ronda se pide un plato. Sirve de 1 a 3 cartas boca abajo y di que todas lo llevan. Puede ser mentira.',
  'Quien va después elige: se lo cree y sirve, o destapa.',
  'Si era mentira, se come un picante quien sirvió. Si era verdad, se lo come quien dudó.',
  'Si era verdad y había una carta con el plato repetido, pica el doble.',
  'Con tres picantes estás fuera. Gana quien aguante hasta el final.',
];
const _negro = Color(0xFF000000);
String _cuantas(int n) => const ['', 'Una', 'Dos', 'Tres'][n];

/// Carta partida: comida arriba y comida abajo. La mitad que coincide con el plato se ilumina.
class CartaPartida extends StatelessWidget {
  const CartaPartida(this.carta, {super.key, required this.ancho, this.plato, this.arriba = false, this.marca});
  final Carta? carta;
  final double ancho;
  final int? plato;
  final bool arriba;

  /// Al destapar: si la carta decía la verdad.
  final bool? marca;

  @override
  Widget build(BuildContext context) {
    Widget mitad(int x) => Expanded(
          child: Center(
            child: Container(
              padding: EdgeInsets.all(ancho * .05),
              decoration: BoxDecoration(color: x == plato ? const Color(0xFFFFDF85) : null, borderRadius: BorderRadius.circular(ancho * .16)),
              child: dibujo(caras[x], ancho * .5),
            ),
          ),
        );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: ancho,
      height: ancho * 1.5,
      transform: Matrix4.translationValues(0, arriba ? -16 : 0, 0),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFAF7),
        borderRadius: BorderRadius.circular(ancho * .2),
        border: marca != null || arriba ? Border.all(color: marca == false ? rojo : (marca == true ? verde : amarillo), width: 4) : null,
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 10, offset: Offset(-3, 1))],
      ),
      child: carta == null
          ? Padding(padding: EdgeInsets.all(ancho * .12), child: const CustomPaint(painter: Rayado(), child: SizedBox.expand()))
          : CustomPaint(painter: const Raya(vertical: false), child: Column(children: [mitad(carta!.a), mitad(carta!.b)])),
    );
  }
}

enum _Modo { app, persona, grupo }

enum _Silla { persona, app, vacia }

/// Contra quién se juega: mano a mano con la app, con otra persona o una mesa de hasta cinco.
class Mesas extends StatefulWidget {
  const Mesas({super.key, required this.memoria, required this.cerebro});
  final Memoria memoria;
  final Cerebro cerebro;
  @override
  State<Mesas> createState() => _MesasState();
}

class _MesasState extends State<Mesas> {
  var modo = _Modo.app;

  /// Rival del mano a mano. Quien juega es siempre Plátano.
  int rival = 1;
  final sillas = [_Silla.persona, _Silla.app, _Silla.app, _Silla.vacia, _Silla.vacia];

  Map<int, bool> get mesa => switch (modo) {
        _Modo.app => {0: true, rival: false},
        _Modo.persona => {0: true, 1: true},
        _Modo.grupo => {for (var p = 0; p < 5; p++) if (sillas[p] != _Silla.vacia) p: sillas[p] == _Silla.persona},
      };

  @override
  Widget build(BuildContext context) {
    final m = mesa, falta = !m.values.contains(true) ? 'Falta al menos una persona' : (m.length < 2 ? 'Faltan rivales' : null);
    return Pantalla(
      titulo: 'Picante',
      reglas: _reglas,
      child: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), children: [
            Text('Di qué has servido. Miente si hace falta. A quien pillen, se come el picante.', style: letra(18, peso: FontWeight.w600)),
            const SizedBox(height: 16),
            _opcion(_Modo.app, 'Contra la app', 'Mano a mano. Unos tres minutos'),
            _opcion(_Modo.persona, 'Contra una persona', 'Mano a mano, pasándoos este móvil'),
            _opcion(_Modo.grupo, 'Mesa grande', 'Hasta cinco, mezclando personas y app'),
            const SizedBox(height: 10),
            ...switch (modo) {
              _Modo.app => [Text('Elige rival', style: letra(16, color: tenue)), const SizedBox(height: 10), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var p = 1; p < 5; p++) _cara(p)]), const SizedBox(height: 12), Text('${nombres[rival]}: ${caracteres[rival].mania.toLowerCase()}', textAlign: TextAlign.center, style: letra(17, peso: FontWeight.w600))],
              _Modo.persona => [Row(mainAxisAlignment: MainAxisAlignment.center, children: [dibujo(caras[0], 72), Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Text('contra', style: letra(17, color: tenue))), dibujo(caras[1], 72)]), const SizedBox(height: 12), Text('Antes de cada turno el móvil tapa las cartas, para que nadie vea las del otro', textAlign: TextAlign.center, style: letra(16, color: tenue))],
              _Modo.grupo => [Text('Toca cada silla para cambiar quién se sienta', style: letra(16, color: tenue)), const SizedBox(height: 10), for (var p = 0; p < 5; p++) _silla(p)],
            },
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Boton(falta ?? 'Repartir', key: const ValueKey('repartir'), color: rojo, falta != null ? null : () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Picante(sillas: m, memoria: widget.memoria, cerebro: widget.cerebro)))),
        ),
      ]),
    );
  }

  Widget _opcion(_Modo m, String t, String sub) {
    final si = modo == m, sobre = si ? tinta : crema;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: si,
        child: Material(
          color: si ? rojo : pizarra,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: ValueKey('modo${m.name}'),
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              toque();
              setState(() => modo = m);
            },
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: titular(20, color: sobre)), Text(sub, style: letra(15, color: si ? tinta : tenue))])),
          ),
        ),
      ),
    );
  }

  Widget _cara(int p) => Semantics(
        button: true,
        selected: rival == p,
        label: nombres[p],
        child: GestureDetector(
          key: ValueKey('rival$p'),
          onTap: () {
            toque('nota$p');
            setState(() => rival = p);
          },
          child: AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: rival == p ? amarillo : pizarra, borderRadius: BorderRadius.circular(18)), child: dibujo(caras[p], 48)),
        ),
      );

  Widget _silla(int p) {
    final s = sillas[p], color = switch (s) { _Silla.persona => amarillo, _Silla.app => crema, _Silla.vacia => pizarra }, sobre = s == _Silla.vacia ? tenue : tinta;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: ValueKey('silla$p'),
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            toque('nota$p');
            setState(() => sillas[p] = _Silla.values[(s.index + 1) % 3]);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(children: [
              Opacity(opacity: s == _Silla.vacia ? .4 : 1, child: dibujo(caras[p], 48)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(nombres[p], style: titular(18, color: sobre)), if (s == _Silla.app) Text(caracteres[p].mania, style: letra(15, color: sobre))])),
              Text(switch (s) { _Silla.persona => 'Persona', _Silla.app => 'La app', _Silla.vacia => 'Libre' }, style: letra(16, color: sobre, peso: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}

class Picante extends StatefulWidget {
  const Picante({super.key, required this.sillas, required this.memoria, required this.cerebro, this.azar});

  /// Personaje → si lo lleva una persona.
  final Map<int, bool> sillas;
  final Memoria memoria;
  final Cerebro cerebro;
  final Random? azar;
  @override
  State<Picante> createState() => _PicanteState();
}

class _PicanteState extends State<Picante> {
  late Mesa mesa;
  final elegidas = <int>{};
  Destape? destape;

  /// Con varias personas, el móvil se tapa antes de enseñar una mano.
  bool telon = false;
  int? mirando;

  int get personas => widget.sillas.values.where((h) => h).length;
  Jugador get actual => mesa.actual;
  bool get meToca => actual.humano && !telon && destape == null && mesa.ganador == null;
  String nombre(int j) => personas == 1 && mesa.jugadores[j].humano ? 'Tú' : nombres[mesa.jugadores[j].personaje];

  @override
  void initState() {
    super.initState();
    _empieza();
  }

  void _empieza() {
    mesa = Mesa([for (final e in widget.sillas.entries) Jugador(e.key, humano: e.value)], widget.azar ?? Random());
    destape = null;
    elegidas.clear();
    mirando = personas == 1 ? mesa.jugadores.indexWhere((j) => j.humano) : null;
    _sigue();
  }

  /// Prepara el turno: espera a la persona, tapa el móvil o deja pensar a la app.
  void _sigue() {
    telon = actual.humano && mirando != mesa.turno;
    if (actual.humano) return;
    final m = mesa, t = mesa.turno, r = mesa.ronda;
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (!mounted || m != mesa || t != mesa.turno || r != mesa.ronda || destape != null) return;
      final c = mesa.piensa(widget.cerebro);
      c == null ? _destapa() : _sirve(c);
    });
  }

  void _sirve(List<Carta> c) {
    toque('carta');
    setState(() {
      mesa.sirve(c);
      elegidas.clear();
      _sigue();
    });
  }

  void _destapa() {
    setState(() => destape = mesa.destapa());
    golpe(destape!.verdad ? 'encaja' : 'peligro');
    if (mesa.ganador case final g? when widget.sillas.containsValue(false)) widget.memoria.partida(ganada: mesa.jugadores[g].humano);
  }

  void _otraRonda() => setState(() {
        destape = null;
        mesa.reparte();
        _sigue();
      });

  /// Si ya no queda ninguna persona, la app termina la partida de golpe.
  void _acaba() {
    setState(() {
      while (mesa.ganador == null) {
        mesa.reparte();
        for (var c = mesa.piensa(widget.cerebro); c != null; c = mesa.piensa(widget.cerebro)) {
          mesa.sirve(c);
        }
        destape = mesa.destapa();
      }
    });
    golpe('campana');
    widget.memoria.partida(ganada: false);
  }

  @override
  Widget build(BuildContext context) => Pantalla(
        titulo: 'Ronda ${mesa.ronda}',
        fondo: _negro,
        reglas: _reglas,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (var j = 0; j < mesa.jugadores.length; j++) Expanded(child: _jugador(j))]),
            const SizedBox(height: 8),
            Expanded(child: telon ? _tapado() : _centro()),
            const SizedBox(height: 10),
            _mano(),
            const SizedBox(height: 14),
            _botones(),
          ]),
        ),
      );

  Widget _jugador(int j) {
    final x = mesa.jugadores[j], turno = mesa.turno == j && destape == null;
    return Semantics(
      label: '${nombre(j)}, ${x.fuera ? 'fuera' : '${x.mano.length} cartas, ${x.picantes} de $maxPicantes picantes'}${turno ? ', le toca' : ''}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        decoration: BoxDecoration(color: turno ? pizarra : Colors.transparent, borderRadius: BorderRadius.circular(16)),
        child: Opacity(
          opacity: x.fuera ? .35 : 1,
          child: Column(children: [
            dibujo(caras[x.personaje], 42),
            const SizedBox(height: 3),
            FittedBox(fit: BoxFit.scaleDown, child: Text(nombre(j), style: letra(14, peso: FontWeight.w600))),
            FittedBox(fit: BoxFit.scaleDown, child: Text(x.fuera ? 'Fuera' : (x.mano.length == 1 ? '1 carta' : '${x.mano.length} cartas'), style: letra(13, color: tenue))),
            const SizedBox(height: 3),
            FittedBox(fit: BoxFit.scaleDown, child: Row(children: [for (var k = 0; k < maxPicantes; k++) Opacity(opacity: k < x.picantes ? 1 : .22, child: dibujo('picante', 17))])),
          ]),
        ),
      ),
    );
  }

  Widget _tapado() => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 300,
          child: Column(children: [
            Rebote(key: ValueKey('telon${mesa.turno}'), child: dibujo(caras[actual.personaje], 110)),
            const SizedBox(height: 12),
            Text('Turno de ${nombre(mesa.turno)}', textAlign: TextAlign.center, style: titular(26)),
            const SizedBox(height: 6),
            Text('Pásale el móvil sin mirar sus cartas', textAlign: TextAlign.center, style: letra(17, color: tenue)),
          ]),
        ),
      );

  Widget _centro() {
    final plato = nombres[mesa.plato].toLowerCase(), d = destape, s = d?.servido ?? mesa.servido, g = mesa.ganador;
    final String frase, detalle;
    if (g != null) {
      frase = nombre(g) == 'Tú' ? 'Has ganado' : 'Gana ${nombre(g)}';
      detalle = 'Es quien más aguanta en esta mesa';
    } else if (d != null) {
      final n = d.picantes == 2 ? 'dos picantes' : 'un picante', q = nombre(d.come);
      frase = d.verdad ? 'Era verdad' : 'Era mentira';
      detalle = '${nombre(d.quien) == 'Tú' ? 'Destapas tú' : 'Destapa ${nombre(d.quien)}'}. ${q == 'Tú' ? 'Te comes $n' : '$q se come $n'}${mesa.jugadores[d.come].fuera ? (q == 'Tú' ? '. Estás fuera' : ' y se va a la calle') : ''}';
    } else if (s != null) {
      frase = '«${_cuantas(s.cartas.length)} de $plato»';
      final yo = nombre(s.quien) == 'Tú';
      detalle = mesa.obligado ? (yo ? 'Son tus últimas cartas: se destapan' : 'Son sus últimas cartas: hay que destapar') : (yo ? '${nombre(mesa.turno)} se lo está pensando' : 'Lo dice ${nombre(s.quien)}');
    } else {
      frase = 'Hoy se pide $plato';
      detalle = nombre(mesa.turno) == 'Tú' ? 'Empiezas tú' : 'Empieza ${nombre(mesa.turno)}';
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 330,
        child: Column(children: [
          if (g != null)
            Rebote(child: dibujo(caras[mesa.jugadores[g].personaje], 130))
          else
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 92, height: 92, alignment: Alignment.center, decoration: BoxDecoration(color: amarillo, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFC79614), width: 5)), child: dibujo(caras[mesa.plato], 58)),
              if (s != null) ...[
                const SizedBox(width: 18),
                Rebote(
                  key: ValueKey('servido${s.quien}${mesa.ronda}${s.cartas.length}${d != null}'),
                  child: Row(children: [for (final c in s.cartas) Align(widthFactor: s.cartas.length > 1 ? .84 : 1, child: CartaPartida(d == null ? null : c, ancho: 68, plato: d == null ? null : mesa.plato, marca: d == null ? null : lleva(c, mesa.plato)))]),
                ),
              ],
            ]),
          const SizedBox(height: 14),
          Text(frase, textAlign: TextAlign.center, style: titular(28)),
          const SizedBox(height: 4),
          Text(detalle, textAlign: TextAlign.center, style: letra(17, color: tenue)),
        ]),
      ),
    );
  }

  Widget _mano() => LayoutBuilder(builder: (_, k) {
        final ancho = (k.maxWidth / (enMano - (enMano - 1) * .14)).clamp(0.0, 92.0), alto = ancho * 1.5 + 16;
        final j = mirando, ve = j != null && !telon && !mesa.jugadores[j].fuera && (personas == 1 || j == mesa.turno) && mesa.ganador == null;
        if (!ve) return SizedBox(height: alto);
        final mano = mesa.jugadores[j].mano, paso = ancho * .86;
        return SizedBox(
          width: mano.isEmpty ? 0 : ancho + paso * (mano.length - 1),
          height: alto,
          child: Stack(clipBehavior: Clip.none, children: [
            for (final (i, c) in mano.indexed)
              Positioned(
                left: i * paso,
                top: 16,
                child: Semantics(
                  button: true,
                  selected: elegidas.contains(i),
                  label: 'Carta de ${nombres[c.a]} y ${nombres[c.b]}',
                  child: GestureDetector(
                    key: ValueKey('mano$i'),
                    onTap: meToca && !mesa.obligado
                        ? () {
                            toque();
                            setState(() => elegidas.remove(i) || elegidas.length == maxServidas ? null : elegidas.add(i));
                          }
                        : null,
                    child: CartaPartida(c, ancho: ancho, plato: mesa.plato, arriba: elegidas.contains(i)),
                  ),
                ),
              ),
          ]),
        );
      });

  Widget _botones() {
    if (mesa.ganador != null) return Boton('Otra partida', key: const ValueKey('otra'), color: rojo, () => setState(_empieza));
    if (destape != null) {
      final quedan = mesa.vivos.any((j) => mesa.jugadores[j].humano);
      return Boton(quedan ? 'Siguiente ronda' : 'Ver quién gana', key: const ValueKey('ronda'), color: crema, quedan ? _otraRonda : _acaba);
    }
    if (telon) {
      return Boton('Soy ${nombre(mesa.turno)}, enseña mis cartas', key: const ValueKey('soy'), color: amarillo, () => setState(() {
            mirando = mesa.turno;
            telon = false;
          }));
    }
    final n = elegidas.length;
    return Row(children: [
      Expanded(child: Boton('Destapar', key: const ValueKey('destapar'), meToca && mesa.servido != null ? _destapa : null)),
      const SizedBox(width: 12),
      Expanded(child: Boton(n == 0 ? 'Servir' : 'Servir $n', key: const ValueKey('servir'), color: rojo, meToca && n > 0 ? () => _sirve([for (final i in elegidas) actual.mano[i]]) : null)),
    ]);
  }
}
