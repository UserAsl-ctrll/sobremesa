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

/// Una fila de opciones de las que solo vale una.
Widget _elige<T extends Enum>(List<(T, String)> l, T ahora, void Function(T) f) => Row(children: [
      for (final (r, t) in l)
        Expanded(
          child: Semantics(
            selected: ahora == r,
            button: true,
            child: InkWell(
              key: ValueKey('elige_${r.name}'),
              onTap: () {
                toque();
                f(r);
              },
              child: Container(height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: ahora == r ? tintaA : Colors.white, border: Border.all(color: tintaA, width: 2)), child: FittedBox(child: Text(t, style: ax(17, color: ahora == r ? Colors.white : tintaA)))),
            ),
          ),
        ),
    ]);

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
  Gobierno? cambio;
  return _panel(context, 'Gobierno y leyes', (x, pinta) {
    final (si, no) = a.encuesta;
    final faltan = (a.marcas['eleccion'] ?? cadaEleccion) - a.dia, cuando = faltan <= 0 ? 'hoy' : faltan == 1 ? 'mañana' : 'en $faltan días';
    final callan = a.ley(Ley.informantes) == 0 ? 'El apoyo que ves incluye el miedo.' : 'Tus informantes te cuentan lo que se piensa de verdad.', plan = a.plan;
    return [
      if (dicho != null) Container(margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsets.all(10), color: const Color(0xFFFFE7B8), child: Text(dicho!, key: const ValueKey('dicho'), style: ax(17))),
      _caja([
        Text(a.gobierno.o.nombre, style: ax(21, color: _naranja)),
        Text(switch (a.gobierno) {
          Gobierno.democracia => 'Elecciones $cuando. Si fueran ahora: $si a favor y $no en contra.',
          Gobierno.dictadura => 'Nadie te vota. $callan',
          Gobierno.comunismo => 'Congreso $cuando. En el consejo hay ${a.delegados.length} personas, una por oficio. $callan',
        }, style: ax(17)),
        if (plan != null) ...[
          const SizedBox(height: 8),
          Text('El plan: ${plan.hecho.round()} de ${plan.meta.round()} ${plan.que == 'comida' ? 'raciones' : 'de madera'}. Acaba el día ${plan.hasta}.', key: const ValueKey('plan'), style: ax(17)),
          _barra(plan.hecho / plan.meta, color: const Color(0xFFC62F3B)),
        ],
        const SizedBox(height: 10),
        Boton('Hacer una fiesta', a.puedeFiesta ? () {
          a.fiesta();
          dicho = 'Esta noche hay fiesta.';
          pinta();
        } : null, key: const ValueKey('fiesta'), fuerte: false, sub: a.puedeFiesta ? 'Cuesta ${a.costeFiesta.round()} raciones. Une a la gente' : 'Una cada seis días, con la despensa llena y sin peligro'),
        const SizedBox(height: 8),
        for (final g in Gobierno.values)
          if (g != a.gobierno)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Boton(cambio == g ? 'Sí, hacerlo' : switch (g) { Gobierno.democracia => 'Devolver el voto', Gobierno.dictadura => 'Quedarte con todo el poder', Gobierno.comunismo => 'Hacer la revolución' }, () {
                if (cambio == g) {
                  a.cambiaGobierno(g);
                  dicho = a.cronica.last.$2;
                }
                cambio = cambio == g ? null : g;
                pinta();
              }, key: ValueKey('cambia_${g.name}'), fuerte: false, peligro: cambio == g, sub: cambio == g ? 'La aldea no lo olvidará. Cierra este panel para dejarlo' : 'Pasar a ${g.o.nombre.toLowerCase()}'),
            ),
      ], viva: true),
      const SizedBox(height: 8),
      for (final l in Ley.values)
        if (a.rige(l))
          _caja([
            Text(l.nombre, style: ax(20)),
            if (a.fija(l)) Text('En comunismo no se discute.', style: ax(15, color: pizarra)) else if (!a.puedeProponer(l)) Text('Se puede volver a tratar el día ${a.marcas['ley_${l.name}']}.', style: ax(15, color: pizarra)),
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
                } : null, key: ValueKey('${l.name}$i'), fuerte: false, sub: '${o.texto}. ${a.gobierno == Gobierno.dictadura ? 'Basta con ordenarlo' : '${a.gobierno == Gobierno.comunismo ? 'En el consejo, votarían' : 'Votarían'} a favor ${a.aFavor(l, i).length} de ${a.votan}'}'),
            ],
          ]),
    ];
  });
}

// ---------------------------------------------------------------- Obras

Future<void> _panelObras(BuildContext context, Aldea a) => _panel(context, 'Obras', (x, pinta) {
      final muro = a.muro.fold(0.0, (n, t) => n + t.vida.clamp(0, 1)) / a.muro.length, manos = a.cuantos(Oficio.constructor);
      return [
        Text('Tenéis ${a.maderaVista.floor()} de madera y ${manos == 0 ? 'nadie' : manos == 1 ? 'una persona' : '$manos personas'} en Construcción. Primero acaban las obras; luego reparan el muro.', style: ax(17)),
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
          _elige(const [(Rama.defensa, 'Defensa'), (Rama.comida, 'Comida'), (Rama.salud, 'Salud'), (Rama.vida, 'Vida')], a.mira, (r) {
            a.mira = r;
            pinta();
          }),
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
        : p.huelga >= a.dia
        ? 'En huelga'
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
        for (final f in a.conocidas) _faccion(a, f, pinta),
        if (a.conocidas.isEmpty) Text('De momento, nadie se ha organizado. Que sepas.', key: const ValueKey('sin_facciones'), style: ax(17)),
        const SizedBox(height: 14),
        Text('Cada persona', style: ax(21, color: _naranja)),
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
                Container(width: 6, height: 38, margin: const EdgeInsets.only(left: 4, right: 8), color: a.conocidas.any((f) => f.bando == p.bando) ? Color(p.bando!.color) : null),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${p.nombre}, ${p.edad.floor()}', style: ax(19)), Text('${_oficio(p)}. ${_estado(a, p)}', style: ax(16, color: pizarra))])),
                if (!p.menor) SizedBox(width: 70, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${a.apoyoDe(p).round()}', style: ax(18, color: a.apoyoDe(p) < 35 ? rojoA : tintaA)), _barra(a.apoyoDe(p) / 100, color: a.apoyoDe(p) < 35 ? rojoA : verdeA)])),
              ]),
            ),
          ),
      ];
    });

Widget _faccion(Aldea a, Faccion f, VoidCallback pinta) {
  final b = f.bando, l = a.miembros(b), p = a.jefe(f), d = b == Bando.callados ? null : a.desea(b), n = b.name;
  final piensa = f.trato > 45 ? 'Te quieren' : f.trato > 12 ? 'Te miran bien' : f.trato > -12 ? 'Esperan a ver qué haces' : f.trato > -30 ? 'Desconfían de ti' : 'Quieren que caigas';
  void haz(void Function(Faccion) que) {
    toque();
    que(f);
    pinta();
  }

  return _caja([
    Row(children: [
      Container(width: 14, height: 30, color: Color(b.color)),
      const SizedBox(width: 10),
      Expanded(child: Text(b.nombre, key: ValueKey('faccion_$n'), style: ax(21))),
      Text('${l.length}', style: ax(21)),
    ]),
    Text('${b.texto}.${p == null ? '' : ' Habla por ellos ${p.nombre}.'}', style: ax(16)),
    const SizedBox(height: 4),
    Text('$piensa.${f.consejera ? ' Se sientan a tu lado.' : ''}${f.prohibida ? ' Están prohibidos y se reúnen a escondidas.' : f.secreta ? ' Se reúnen a escondidas.' : ''}', style: ax(17, color: f.trato < -12 ? rojoA : tintaA)),
    _barra((f.trato + 100) / 200, color: Color(b.color)),
    if (f.promesa >= 0) Text('Les prometiste «${Ley.values[f.promesa ~/ 10].opciones[f.promesa % 10].nombre.toLowerCase()}». Hasta el día ${f.plazo}.', style: ax(16, color: _naranja)) else if (d != null) Text('Quieren «${d.$1.nombre.toLowerCase()}: ${d.$1.opciones[d.$2].nombre.toLowerCase()}».', style: ax(16)),
    const SizedBox(height: 8),
    Boton('Ir a hablar', a.puedeHablar(f) ? () => haz(a.habla) : null, key: ValueKey('habla_$n'), fuerte: false, sub: a.puedeHablar(f) ? 'No cuesta nada. Una vez cada cinco días' : 'Se puede volver el día ${a.marcas['habla_$n']}'),
    if (!f.consejera) ...[
      const SizedBox(height: 6),
      Boton('Sentarles a tu lado', a.puedeNombrar ? () => haz(a.nombra) : null, key: ValueKey('nombra_$n'), fuerte: false, sub: a.puedeNombrar ? '${b.ayuda}. Solo hay un sitio, y ${b.contrario.nombre} se enfadará' : 'Ese sitio no se puede cambiar hasta el día ${a.marcas['consejera']}'),
    ],
    if (!f.prohibida) ...[
      const SizedBox(height: 6),
      Boton('Prohibirla', () => haz(a.prohibe), key: ValueKey('prohibe_$n'), fuerte: false, sub: 'No desaparece. Se esconde'),
    ],
  ], viva: f.consejera);
}

Future<void> _panelPersona(BuildContext context, Aldea a, Persona p) {
  var cambia = false;
  return _panel(context, '${p.nombre}, ${p.edad.floor()} años', (x, pinta) {
    final calla = a.callan, pareja = a.persona(p.pareja);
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
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_oficio(p), style: ax(20)), Text(_estado(a, p), style: ax(17, color: pizarra)), Text(p.rasgos.map((r) => r.nombre).join(', '), style: ax(17, color: pizarra)), if (a.conocidas.any((f) => f.bando == p.bando)) Text('Con ${p.bando!.nombre}', style: ax(17, color: Color(p.bando!.color)))])),
      ]),
      const SizedBox(height: 10),
      for (final (t, v, k) in [('Salud', p.salud, verdeA), ('Ánimo', p.animo, brasa), if (!p.menor) (calla ? 'Apoyo que dice tener' : 'Apoyo', a.apoyoDe(p), tintaA), ('Miedo', p.miedo, rojoA)])
        Padding(padding: const EdgeInsets.only(top: 5), child: Row(children: [SizedBox(width: 118, child: Text(t, style: ax(16))), Expanded(child: _barra(v / 100, color: k)), SizedBox(width: 36, child: Text('${v.round()}', textAlign: TextAlign.end, style: ax(16)))])),
      if (!p.menor)
        _caja([
          Text('Por qué te apoya o no', style: ax(19, color: _naranja)),
          if (calla) Text('No te lo va a decir. Con miedo, la gente calla. Sin informantes, tendrás que mirar cómo vive y qué recuerda.', style: ax(17)) else motivos(a.razonesApoyo(p)),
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

Future<void> _panelCuentas(BuildContext context, Aldea a) {
  String? dicho;
  return _panel(context, 'Cuentas', (x, pinta) {
      Widget f(String t, String v, [String? s]) => Padding(padding: const EdgeInsets.only(top: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: ax(19)), if (s != null) Text(s, style: ax(16, color: pizarra))])), Text(v, style: ax(21))]));
      String ayer(String k) => a.ayer.isEmpty ? 'Mañana sabrás cuánto entra' : 'Ayer entraron ${(a.ayer[k] ?? 0).round()}';
      return [
        if (dicho != null) Text(dicho!, key: const ValueKey('recuento_dicho'), style: ax(18, color: _naranja)),
        f('Comida', '${a.comidaVista.floor()}', '${ayer('comida')}. Hacen falta ${a.gastoComida.round()} al día'),
        f('Madera', '${a.maderaVista.floor()}', '${ayer('madera')}. El fuego quema ${a.gastoMadera.round()} al día'),
        if (a.gobierno == Gobierno.comunismo) ...[
          const SizedBox(height: 8),
          Boton('Contar el almacén', a.puedeContar ? () {
            toque();
            dicho = a.cuentaDeVerdad();
            pinta();
          } : null, key: const ValueKey('recuento'), fuerte: false, sub: a.puedeContar ? 'Son los números que te dan. Al consejo no le gustará que no te fíes' : 'Se puede volver a contar el día ${a.marcas['recuento']}'),
        ],
        f('Hierro', '${a.hierro.floor()}', 'Lo trae Exploración. Con él se hacen armas'),
        f('Medicinas', '${a.medicina.floor()}', 'Las trae Exploración'),
        f('Caza en el bosque', '${(a.caza * 100).round()} %', 'Baja si cazáis mucho y se recupera sola'),
        f('Camas', '${a.techo}', 'Sois ${a.gente.length}'),
        f('Personas enfermas', '${a.gente.where((p) => p.enferma).length}'),
        f('Personas enterradas', '${a.muertos}'),
        f('Muertos vivientes abatidos', '${a.bajas}'),
      ];
    });
}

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
