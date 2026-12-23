part of 'aldea.dart';

const _naranja = Color(0xFFA9501A);

/// Una tarjeta blanca con borde de tinta.
Widget _caja(List<Widget> l, {bool viva = false}) => Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: viva ? tintaA : sombraNieve, width: 2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l),
    );

Widget _barra(double x, {Color color = tintaA}) => Container(height: 10, color: nieve2, alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: x.clamp(0, 1), heightFactor: 1, child: ColoredBox(color: color)));

// ---------------------------------------------------------------- Oficios

Future<void> _panelTrabajo(BuildContext context, Aldea a) => _panel(context, 'Oficios', (x, pinta) {
      Widget boton(Oficio o, int n, bool vale) => IconButton(
            key: ValueKey('${o.name}${n > 0 ? '+' : '-'}'),
            tooltip: n > 0 ? 'Añadir a ${o.nombre}' : 'Quitar de ${o.nombre}',
            style: IconButton.styleFrom(backgroundColor: vale ? tintaA : nieve2, disabledBackgroundColor: nieve2, shape: const RoundedRectangleBorder()),
            onPressed: vale
                ? () {
                    a.pon(o, n);
                    toque();
                    pinta();
                  }
                : null,
            icon: Icon(n > 0 ? Icons.add : Icons.remove, color: vale ? Colors.white : humo, size: 20),
          );
      return [
        Text(a.libres == 0 ? 'Todo el mundo tiene oficio.' : a.libres == 1 ? 'Queda una persona libre.' : 'Quedan ${a.libres} personas libres.', style: ax(18, color: a.libres > 0 ? _naranja : tintaA)),
        const SizedBox(height: 10),
        Boton('Que se organicen', () {
          a.reparte();
          toque();
          pinta();
        }, key: const ValueKey('reparte'), fuerte: false, sub: 'Reparte por urgencia. No mira gustos'),
        for (final o in Oficio.values)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(children: [
              Container(width: 8, height: 44, decoration: BoxDecoration(color: ropa[o], border: Border.all(color: tintaA))),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(o.nombre, style: ax(19)), Text(o.texto, style: ax(15, color: pizarra))])),
              boton(o, -1, a.cuantos(o) > 0),
              SizedBox(width: 30, child: Text('${a.cuantos(o)}', key: ValueKey('n_${o.name}'), textAlign: TextAlign.center, style: ax(21))),
              boton(o, 1, a.libres > 0),
            ]),
          ),
      ];
    });

// ---------------------------------------------------------------- Leyes y gobierno

Future<void> _panelLeyes(BuildContext context, Aldea a) {
  String? dicho;
  var golpe = false;
  return _panel(context, 'Gobierno y leyes', (x, pinta) {
    final (si, no) = a.encuesta;
    final demo = a.gobierno == Gobierno.democracia, faltan = (a.marcas['eleccion'] ?? cadaEleccion) - a.dia;
    return [
      if (dicho != null) Container(margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsets.all(10), color: const Color(0xFFFFE7B8), child: Text(dicho!, key: const ValueKey('dicho'), style: ax(17))),
      _caja([
        Text(a.gobierno.o.nombre, style: ax(21, color: _naranja)),
        Text(demo ? 'Elecciones ${faltan <= 0 ? 'hoy' : faltan == 1 ? 'mañana' : 'en $faltan días'}. Si fueran ahora: $si a favor y $no en contra.' : 'Nadie te vota. ${a.ley(Ley.informantes) == 0 ? 'El apoyo que ves incluye el miedo.' : 'Tus informantes te cuentan lo que se piensa de verdad.'}', style: ax(17)),
        const SizedBox(height: 10),
        Boton('Hacer una fiesta', a.puedeFiesta ? () {
          a.fiesta();
          dicho = 'Esta noche hay fiesta.';
          pinta();
        } : null, key: const ValueKey('fiesta'), fuerte: false, sub: a.puedeFiesta ? 'Cuesta ${a.costeFiesta.round()} raciones. Une a la gente' : 'Una cada seis días, con la despensa llena y sin peligro'),
        const SizedBox(height: 8),
        Boton(golpe ? 'Sí, hacerlo' : demo ? 'Disolver la asamblea' : 'Devolver el voto', () {
          if (golpe) {
            a.cambiaGobierno();
            dicho = a.cronica.last.$2;
          }
          golpe = !golpe;
          pinta();
        }, key: const ValueKey('golpe'), fuerte: false, peligro: golpe, sub: golpe ? 'La aldea no lo olvidará. Cierra este panel para dejarlo' : demo ? 'Mandarás sin votos' : 'La asamblea volverá a decidir'),
      ], viva: true),
      const SizedBox(height: 8),
      for (final l in Ley.values)
        if (!l.soloDictadura || !demo)
          _caja([
            Text(l.nombre, style: ax(20)),
            if (!a.puedeProponer(l)) Text('Se puede volver a tratar el día ${a.marcas['ley_${l.name}']}.', style: ax(15, color: pizarra)),
            for (final (i, o) in l.opciones.indexed) ...[
              const SizedBox(height: 7),
              if (i == a.ley(l))
                Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), color: nieve2, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${o.nombre}: en vigor', style: ax(18)), Text(o.texto, style: ax(15))]))
              else
                Boton(o.nombre, a.puedeProponer(l) ? () {
                  toque();
                  a.propone(l, i);
                  dicho = a.cronica.last.$2;
                  pinta();
                } : null, key: ValueKey('${l.name}$i'), fuerte: false, sub: '${o.texto}. ${demo ? 'Votarían a favor ${a.aFavor(l, i).length} de ${a.votan}' : 'Basta con ordenarlo'}'),
            ],
          ]),
    ];
  });
}

// ---------------------------------------------------------------- Obras

Future<void> _panelObras(BuildContext context, Aldea a) => _panel(context, 'Obras', (x, pinta) {
      final muro = a.muro.fold(0.0, (n, t) => n + t.vida.clamp(0, 1)) / a.muro.length, manos = a.cuantos(Oficio.constructor);
      return [
        Text('Tenéis ${a.madera.floor()} de madera y ${manos == 0 ? 'nadie' : manos == 1 ? 'una persona' : '$manos personas'} en Construcción. Primero acaban las obras; luego reparan el muro.', style: ax(17)),
        const SizedBox(height: 10),
        Text('Muro: ${(muro * 100).round()} %', style: ax(18)),
        _barra(muro, color: muro < .5 ? rojoA : tintaA),
        for (final c in a.casas)
          if (!c.hecha) _caja([Text('En obras: ${c.que.nombre.toLowerCase()}', style: ax(18, color: _naranja)), _barra(1 - c.falta / c.que.obra)]),
        for (final e in Edificio.values)
          if (e.madera > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                SizedBox(width: 56, height: 44, child: RawImage(image: Dibujos.edificio(e), filterQuality: FilterQuality.none, fit: BoxFit.contain)),
                const SizedBox(width: 10),
                Expanded(
                  child: Boton('${e.nombre}${a.hechas(e) > 0 ? ' (${a.hechas(e)})' : ''}', a.puedeConstruir(e) ? () {
                    toque('martillo');
                    a.construye(e);
                    pinta();
                  } : null, key: ValueKey('obra_${e.name}'), fuerte: false, sub: '${e.texto}. ${e.madera} de madera'),
                ),
              ]),
            ),
      ];
    });

// ---------------------------------------------------------------- Inventos

Future<void> _panelSaber(BuildContext context, Aldea a) => _panel(context, 'Inventos', (x, pinta) {
      final n = a.cuantos(Oficio.inventor);
      return [
        Text('Os defendéis con: ${a.mejorArma == Arma.palo ? 'palos y piedras' : [for (final e in a.armas.entries) if (e.key != Arma.palo && e.value > 0) '${e.key.nombre.toLowerCase()} (${e.value})'].join(', ')}${a.mejorArma != Arma.palo && a.armas.length < 2 ? 'palos y piedras. Falta que Herrería haga ${a.mejorArma.nombre.toLowerCase()}' : ''}.', style: ax(18)),
        const SizedBox(height: 10),
        if (a.posibles.isEmpty)
          Text('No queda nada por descubrir.', style: ax(18))
        else ...[
          Text('Siguiente descubrimiento', style: ax(18)),
          _barra(a.saber / a.costeInvento, color: const Color(0xFF2F8C86)),
          Text(n == 0 ? 'Nadie investiga. Pon a alguien en Investigación.' : 'Investigan $n. Nunca se sabe qué saldrá, solo hacia dónde se mira.', style: ax(16, color: n == 0 ? _naranja : pizarra)),
          const SizedBox(height: 10),
          Text('Mirar hacia', style: ax(18)),
          const SizedBox(height: 6),
          Row(children: [
            for (final (r, t) in const [(Rama.defensa, 'Defensa'), (Rama.comida, 'Comida'), (Rama.salud, 'Salud'), (Rama.vida, 'Vida')])
              Expanded(
                child: Semantics(
                  selected: a.mira == r,
                  button: true,
                  child: InkWell(
                    key: ValueKey('rama_${r.name}'),
                    onTap: () {
                      toque();
                      a.mira = r;
                      pinta();
                    },
                    child: Container(height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: a.mira == r ? tintaA : Colors.white, border: Border.all(color: tintaA, width: 2)), child: FittedBox(child: Text(t, style: ax(17, color: a.mira == r ? Colors.white : tintaA)))),
                  ),
                ),
              ),
          ]),
          _caja([
            Text('Podría salir', style: ax(18)),
            for (final i in a.posibles) Text('${i.nombre}. ${i.texto}.', style: ax(16, color: i.rama == a.mira ? tintaA : pizarra)),
          ]),
        ],
        if (a.inventos.isNotEmpty)
          _caja([
            Text('Ya sabéis', style: ax(18, color: _naranja)),
            for (final i in a.inventos) Text('${i.nombre}. ${i.texto}.', style: ax(16)),
          ], viva: true),
      ];
    });

// ---------------------------------------------------------------- Gente

String _estado(Aldea a, Persona p) => p.mordida >= 0
    ? 'Tiene una mordedura'
    : p.preso > 0
        ? 'Sin poder salir'
        : p.rebelde
            ? 'Protesta contra ti'
            : p.enferma
                ? 'Con fiebre'
                : p.salud < 50
                    ? 'Con heridas'
                    : p.hambre > 40
                        ? 'Pasa hambre'
                        : p.animo > 68
                            ? 'Feliz'
                            : p.animo < 35
                                ? 'Triste'
                                : 'Bien';
String _oficio(Persona p) => p.oficio?.nombre ?? (p.menor ? 'Menor' : 'Sin oficio');

Future<void> _panelGente(BuildContext context, Aldea a) => _panel(context, 'Gente', (x, pinta) {
      final l = [...a.gente]..sort((p, q) => p.menor != q.menor ? (p.menor ? 1 : -1) : a.apoyoDe(p).compareTo(a.apoyoDe(q)));
      return [
        Text('Primero, quien menos te apoya.', style: ax(17, color: pizarra)),
        for (final p in l)
          InkWell(
            key: ValueKey('persona${p.id}'),
            onTap: () async {
              await _panelPersona(context, a, p);
              pinta();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Retrato(p, 38),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${p.nombre}, ${p.edad.floor()}', style: ax(19)), Text('${_oficio(p)}. ${_estado(a, p)}', style: ax(16, color: pizarra))])),
                if (!p.menor) SizedBox(width: 70, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${a.apoyoDe(p).round()}', style: ax(18, color: a.apoyoDe(p) < 35 ? rojoA : tintaA)), _barra(a.apoyoDe(p) / 100, color: a.apoyoDe(p) < 35 ? rojoA : verdeA)])),
              ]),
            ),
          ),
      ];
    });

Future<void> _panelPersona(BuildContext context, Aldea a, Persona p) {
  var cambia = false;
  return _panel(context, '${p.nombre}, ${p.edad.floor()} años', (x, pinta) {
    final calla = a.gobierno == Gobierno.dictadura && a.ley(Ley.informantes) == 0, pareja = a.persona(p.pareja);
    String nombres(Iterable<Persona> l) => l.map((q) => q.nombre).join(', ');
    final hijos = a.gente.where((q) => q.padres.contains(p.id)), padres = a.gente.where((q) => p.padres.contains(q.id));
    final amigos = a.gente.where((q) => p.con(q.id) > 45 && q.id != p.pareja && !hijos.contains(q) && !padres.contains(q)), malos = a.gente.where((q) => p.con(q.id) < -30);
    Widget motivos(List<(String, double)> l) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (t, n) in l.take(8)) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 44, child: Text('${n > 0 ? '+' : '−'}${n.abs().round()}', style: ax(17, color: n > 0 ? verdeA : rojoA))), Expanded(child: Text(t, style: ax(17)))]),
        ]);
    return [
      Row(children: [
        Retrato(p, 64),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_oficio(p), style: ax(20)), Text(_estado(a, p), style: ax(17, color: pizarra)), Text(p.rasgos.map((r) => r.nombre).join(', '), style: ax(17, color: pizarra))])),
      ]),
      const SizedBox(height: 10),
      for (final (t, v, k) in [('Salud', p.salud, verdeA), ('Ánimo', p.animo, brasa), if (!p.menor) (calla ? 'Apoyo que dice tener' : 'Apoyo', a.apoyoDe(p), tintaA), ('Miedo', p.miedo, rojoA)])
        Padding(padding: const EdgeInsets.only(top: 5), child: Row(children: [SizedBox(width: 118, child: Text(t, style: ax(16))), Expanded(child: _barra(v / 100, color: k)), SizedBox(width: 36, child: Text('${v.round()}', textAlign: TextAlign.end, style: ax(16)))])),
      if (!p.menor)
        _caja([
          Text('Por qué te apoya o no', style: ax(19, color: _naranja)),
          if (calla) Text('No te lo va a decir. En una dictadura, la gente calla. Sin informantes, tendrás que mirar cómo vive y qué recuerda.', style: ax(17)) else motivos(a.razonesApoyo(p)),
        ]),
      _caja([Text('Por qué está así', style: ax(19, color: _naranja)), if (a.razonesAnimo(p).isEmpty) Text('Sin alegrías ni penas.', style: ax(17)) else motivos(a.razonesAnimo(p))]),
      _caja([
        Text('Lo que recuerda', style: ax(19, color: _naranja)),
        if (p.recuerdos.isEmpty) Text('Todavía nada importante.', style: ax(17)),
        for (final r in p.recuerdos.reversed) Text('Día ${r.dia}. ${r.texto}', style: ax(17)),
      ]),
      _caja([
        Text('Su gente', style: ax(19, color: _naranja)),
        if (pareja != null) Text('Pareja: ${pareja.nombre}', style: ax(17)),
        if (hijos.isNotEmpty) Text('Hijos e hijas: ${nombres(hijos)}', style: ax(17)),
        if (padres.isNotEmpty) Text('Familia: ${nombres(padres)}', style: ax(17)),
        if (amigos.isNotEmpty) Text('Se lleva bien con: ${nombres(amigos)}', style: ax(17)),
        if (malos.isNotEmpty) Text('No puede ver a: ${nombres(malos)}', style: ax(17)),
        if (pareja == null && hijos.isEmpty && padres.isEmpty && amigos.isEmpty && malos.isEmpty) Text('Nadie en especial.', style: ax(17)),
      ]),
      if (!p.menor || a.ley(Ley.menores) == 1 && p.edad >= 8) ...[
        const SizedBox(height: 12),
        Text('Le gustaría: ${p.prefiere!.nombre}', style: ax(17)),
        const SizedBox(height: 6),
        if (!cambia)
          Boton('Cambiar de oficio', () {
            cambia = true;
            pinta();
          }, key: const ValueKey('cambia_oficio'), fuerte: false)
        else
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final o in Oficio.values)
              IntrinsicWidth(
                child: Boton('${o.nombre} ${(p.sabe(o) * 100).round()}', () {
                  a.asigna(p, o);
                  cambia = false;
                  toque();
                  pinta();
                }, key: ValueKey('a_${o.name}'), fuerte: p.oficio == o),
              ),
          ]),
        if (cambia) Padding(padding: const EdgeInsets.only(top: 6), child: Text('El número es lo bien que se le da. Lo normal es 65.', style: ax(16, color: pizarra))),
      ],
    ];
  });
}

// ---------------------------------------------------------------- Cuentas y diario

Future<void> _panelCuentas(BuildContext context, Aldea a) => _panel(context, 'Cuentas', (x, _) {
      Widget f(String t, String v, [String? s]) => Padding(padding: const EdgeInsets.only(top: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: ax(19)), if (s != null) Text(s, style: ax(16, color: pizarra))])), Text(v, style: ax(21))]));
      String ayer(String k) => a.ayer.isEmpty ? 'Mañana sabrás cuánto entra' : 'Ayer entraron ${(a.ayer[k] ?? 0).round()}';
      return [
        f('Comida', '${a.comida.floor()}', '${ayer('comida')}. Hacen falta ${a.gastoComida.round()} al día'),
        f('Madera', '${a.madera.floor()}', '${ayer('madera')}. El fuego quema ${a.gastoMadera.round()} al día'),
        f('Hierro', '${a.hierro.floor()}', 'Lo trae Exploración. Con él se hacen armas'),
        f('Medicinas', '${a.medicina.floor()}', 'Las trae Exploración'),
        f('Caza en el bosque', '${(a.caza * 100).round()} %', 'Baja si cazáis mucho y se recupera sola'),
        f('Camas', '${a.techo}', 'Sois ${a.gente.length}'),
        f('Personas enfermas', '${a.gente.where((p) => p.enferma).length}'),
        f('Personas enterradas', '${a.muertos}'),
        f('Muertos vivientes abatidos', '${a.bajas}'),
      ];
    });

List<Widget> _cronica(Aldea a, {bool soloGordo = false}) {
  final l = <Widget>[];
  var d = -1;
  for (final (dia, t, g) in a.cronica.reversed) {
    if (soloGordo && !g) continue;
    if (dia != d) l.add(Padding(padding: const EdgeInsets.only(top: 10), child: Text('Día $dia', style: ax(18, color: _naranja))));
    d = dia;
    l.add(Text(t, style: ax(17, color: g ? tintaA : pizarra)));
  }
  return l;
}

Future<void> _panelDiario(BuildContext context, Aldea a) => _panel(context, 'Diario', (x, _) => _cronica(a));
