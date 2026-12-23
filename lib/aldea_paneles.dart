part of 'aldea.dart';

// ---------------------------------------------------------------- Economía

/// Las leyes que son dinero, y no convivencia. Se votan igual, pero se deciden mirando las cuentas.
const _leyesEconomia = {Ley.raciones, Ley.jornada, Ley.bienes};
const _iconoSector = {Sector.comida: 'i_comida', Sector.calor: 'i_lena', Sector.obras: 'i_obra', Sector.defensa: 'i_aviso', Sector.cuidados: 'i_medicina', Sector.saber: 'i_idea'};

/// Dónde se aprieta. Quién hace cada cosa ya lo arreglan entre ellos.
Future<void> _panelEconomia(BuildContext context, Aldea a) {
  String? dicho;
  return _panel(context, 'Economía', (x, pinta) {
    final libres = a.adultos.where((p) => p.oficio == null).length;
    return [
      if (dicho != null) _dicho(dicho!),
      Text('Tú decides en qué se vuelca la aldea. Quién hace cada cosa lo arreglan entre ellos.', style: ax(Letra.texto)),
      if (a.historia.length > 2) _caja([
        Text('Lo que hay guardado, día a día', style: ax(Letra.boton)),
        const SizedBox(height: 6),
        _Curva([...a.historia, (a.comidaVista.round(), a.maderaVista.round(), a.gente.length)]),
      ]),
      for (final s in Sector.values) _sector(a, s, pinta),
      if (libres > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text(libres == 1 ? 'Una persona adulta no puede trabajar ahora.' : '$libres personas adultas no pueden trabajar ahora.', style: ax(Letra.texto, color: pizarra))),
      _caja([
        Row(children: [const Icono('i_lena', 30), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Leña que no se toca', style: ax(Letra.boton)), Text('Lo que se guarda para el fuego. Con el resto se construye', style: ax(Letra.nota, color: pizarra))]))]),
        const SizedBox(height: 8),
        _escala('reserva', [for (final d in reservas) d == 0 ? 'Nada' : '$d días'], a.reserva, (n) {
          a.reserva = n;
          pinta();
        }),
        const SizedBox(height: 6),
        Text(a.maderaLibre < 1 ? 'Ahora no sobra leña para obras.' : 'Para obras quedan ${a.maderaLibre.floor()} de madera y ${a.piedra.floor()} de piedra.', key: const ValueKey('para_obras'), style: ax(Letra.texto)),
      ]),
      const SizedBox(height: 14),
      Text('Reparto y trabajo', style: ax(Letra.titulo, color: _naranja)),
      for (final l in Ley.values)
        if (_leyesEconomia.contains(l) && a.rige(l)) _tarjetaLey(a, l, (t) {
          dicho = t;
          pinta();
        }),
    ];
  }, icono: 'i_oficio', color: Tono.economia);
}

Widget _sector(Aldea a, Sector s, VoidCallback pinta) {
  final n = a.enSector(s).length, quienes = [for (final o in a.oficiosDe(s)) if (a.cuantos(o) > 0) '${a.cuantos(o)} en ${o.nombre}'].join(', ');
  return _caja([
    Row(children: [
      Icono(_iconoSector[s]!, 34),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.nombre, style: ax(Letra.titulo)), Text(s.texto, style: ax(Letra.nota, color: pizarra))])),
      Text('$n', key: ValueKey('n_${s.name}'), style: ax(Letra.cabecera)),
    ]),
    const SizedBox(height: 8),
    _escala(s.name, [for (final e in esfuerzos) e.$1], a.esfuerzo[s]!, (n) {
      a.ajusta(s, n);
      pinta();
    }),
    const SizedBox(height: 6),
    Text(quienes.isEmpty ? 'Nadie se dedica a esto.' : '$quienes.', style: ax(Letra.texto, color: quienes.isEmpty && a.esfuerzo[s]! > 0 ? _naranja : tintaA)),
  ]);
}

/// Comida y madera de los últimos treinta días. Una sola escala, y el nombre al final de cada línea.
class _Curva extends StatelessWidget {
  const _Curva(this.h);
  final List<(int, int, int)> h;
  @override
  Widget build(BuildContext context) {
    final l = h.length > 30 ? h.sublist(h.length - 30) : h, u = l.last;
    Widget marca(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 14, height: 5, color: c), const SizedBox(width: 6), Text(t, style: ax(Letra.nota))]);
    return Semantics(
      label: 'Comida: ${u.$1}. Madera: ${u.$2}. Hace ${l.length - 1} días, ${l.first.$1} y ${l.first.$2}.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 84, child: CustomPaint(painter: _CurvaPintor(l))),
        const SizedBox(height: 6),
        Wrap(spacing: 18, runSpacing: 2, children: [marca(Tono.comida, 'Comida ${u.$1}'), marca(Tono.madera, 'Madera ${u.$2}')]),
      ]),
    );
  }
}

class _CurvaPintor extends CustomPainter {
  _CurvaPintor(this.h);
  final List<(int, int, int)> h;
  @override
  bool shouldRepaint(_CurvaPintor o) => o.h.length != h.length || o.h.last != h.last;
  @override
  void paint(Canvas c, Size s) {
    final tope = h.fold(20, (n, x) => max(n, max(x.$1, x.$2))).toDouble();
    for (var k = 0; k < 3; k++) {
      final y = (1 + (s.height - 2) * k / 2).roundToDouble();
      c.drawLine(Offset(0, y), Offset(s.width, y), Paint()..color = k == 2 ? tintaA : papel2..strokeWidth = k == 2 ? 2 : 1);
    }
    // A escalones, como todo lo demás.
    void linea(int Function((int, int, int)) f, Color k) {
      final w = s.width / h.length, p = Path();
      for (final (i, x) in h.indexed) {
        final y = s.height - 3 - (s.height - 8) * f(x) / tope;
        i == 0 ? p.moveTo(0, y) : p.lineTo(i * w, y);
        p.lineTo((i + 1) * w, y);
      }
      c.drawPath(p, Paint()..color = k..style = PaintingStyle.stroke..strokeWidth = 3..isAntiAlias = false);
    }

    linea((x) => x.$2, Tono.madera);
    linea((x) => x.$1, Tono.comida);
  }
}

// ---------------------------------------------------------------- Leyes y gobierno

Future<void> _panelLeyes(BuildContext context, Aldea a) {
  String? dicho;
  Gobierno? cambio;
  return _panel(context, 'Gobierno y leyes', (x, pinta) {
    final (si, no) = a.encuesta;
    final faltan = (a.marcas['eleccion'] ?? cadaEleccion) - a.dia, cuando = faltan <= 0 ? 'hoy' : faltan == 1 ? 'mañana' : 'en $faltan días';
    final callan = a.ley(Ley.informantes) == 0 ? 'El apoyo que ves incluye el miedo.' : 'Tus informantes te cuentan lo que se piensa de verdad.', plan = a.plan;
    return [
      if (dicho != null) _dicho(dicho!),
      _caja([
        Text(a.gobierno.o.nombre, style: ax(Letra.titulo, color: _naranja)),
        Text(switch (a.gobierno) {
          Gobierno.democracia => 'Elecciones $cuando. Si fueran ahora: $si a favor y $no en contra.',
          Gobierno.dictadura => 'Nadie te vota. $callan',
          Gobierno.comunismo => 'Congreso $cuando. En el consejo hay ${a.delegados.length} personas, una por oficio. $callan',
        }, style: ax(Letra.texto)),
        if (plan != null) ...[
          const SizedBox(height: 8),
          Text('El plan: ${plan.hecho.round()} de ${plan.meta.round()} ${plan.que == 'comida' ? 'raciones' : 'de madera'}. Acaba el día ${a.cuando(plan.hasta)}.', key: const ValueKey('plan'), style: ax(Letra.texto)),
          _barra(plan.hecho / plan.meta, color: Tono.plan),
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
        if (!_leyesEconomia.contains(l) && a.rige(l)) _tarjetaLey(a, l, (t) {
          dicho = t;
          pinta();
        }),
      const SizedBox(height: 10),
      Text('Las raciones, la jornada y la propiedad se deciden en Economía.', style: ax(Letra.texto, color: pizarra)),
    ];
  }, icono: 'i_ley', color: Tono.leyes);
}

/// Una ley con lo que está en vigor y lo que se puede proponer.
Widget _tarjetaLey(Aldea a, Ley l, void Function(String) dice) => _caja([
      Text(l.nombre, style: ax(Letra.titulo)),
      if (a.arraigo(l) >= 12 && !l.soloDictadura) ...[
        const SizedBox(height: 4),
        _barra(a.arraigo(l) / 100, color: a.costumbre(l) ? Tono.saber : Tono.linea, alto: 10),
        Text(a.costumbre(l) ? 'Ya es costumbre: ${a.opcion(l).costumbre}. Quitarla dolerá.' : 'Se va haciendo costumbre.', style: ax(Letra.nota, color: pizarra)),
      ],
      if (a.fija(l)) Text('En comunismo no se discute.', style: ax(Letra.nota, color: pizarra)) else if (!a.puedeProponer(l)) Text('Se puede volver a tratar el día ${a.marcas['ley_${l.name}']}.', style: ax(Letra.nota, color: pizarra)),
      for (final (i, o) in l.opciones.indexed) ...[
        const SizedBox(height: 7),
        if (i == a.ley(l))
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), decoration: _hoja(salvia), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${o.nombre}: en vigor', style: ax(Letra.boton)), Text(o.texto, style: ax(Letra.nota))]))
        else
          Boton(o.nombre, a.puedeProponer(l) ? () {
            toque();
            a.propone(l, i);
            dice(a.cronica.last.$2);
          } : null, key: ValueKey('${l.name}$i'), fuerte: false, sub: '${o.texto}. ${a.gobierno == Gobierno.dictadura ? 'Basta con ordenarlo' : '${a.gobierno == Gobierno.comunismo ? 'En el consejo, votarían' : 'Votarían'} a favor ${a.aFavor(l, i).length} de ${a.votan}'}'),
      ],
    ]);

// ---------------------------------------------------------------- La aldea

/// Cómo crece la aldea. Aquí casi no hay botones: lo deciden ellos.
Future<void> _panelAldea(BuildContext context, Aldea a) => _panel(context, 'La aldea', (x, pinta) {
      final e = a.etapa, sigue = e == Etapa.villa ? null : Etapa.values[e.index + 1], raso = a.alRaso.length, meta = a.meta, quien = a.persona(meta?.quien ?? -1), manos = a.cuantos(Oficio.constructor);
      final vida = a.muro.fold(0.0, (n, t) => n + t.vida.clamp(0, 1)) / a.muro.length, niveles = [for (var n = 1; n < 4; n++) a.muro.where((t) => t.nivel == n).length];
      final otros = a.proyectos.where((p) => p.nombre != meta?.nombre).map((p) => (p.nombre, p.por)).toSet().take(4).toList();
      final grupos = <(Edificio, int), int>{};
      for (final c in a.casas) {
        if (c.nivel > 0 && c.que != Edificio.hoguera) grupos.update((c.que, c.nivel), (n) => n + 1, ifAbsent: () => 1);
      }
      return [
        if (a.verde) ...[_primavera(x, a, pinta), const SizedBox(height: 14)],
        if (a.prueba case final p?) ...[_caja([Text('Este invierno. ${p.nombre}', style: ax(Letra.titulo, color: rojoA)), Text('${p.texto}. ${p.consejo}.', style: ax(Letra.texto))]), const SizedBox(height: 14)],
        _Etapas(a),
        const SizedBox(height: 8),
        Text(e.nombre, key: const ValueKey('etapa'), style: ax(Letra.cabecera, color: _naranja)),
        Text('${e.texto}. ${sigue == null ? 'No hay nada más grande por aquí.' : 'Lo siguiente: ${sigue.nombre.toLowerCase()}.'}', style: ax(Letra.texto)),
        if (sigue != null) Padding(padding: const EdgeInsets.only(top: 6), child: _barra((a.desarrollo - e.desde) / (sigue.desde - e.desde), color: Tono.saber)),
        const SizedBox(height: 6),
        Text('Qué se levanta, dónde y para quién lo deciden ellos. De ti dependen la leña, la piedra y las manos.', style: ax(Letra.texto, color: pizarra)),
        _epoca(a),
        for (final c in a.casas)
          if (c.enObra)
            _caja([
              Row(children: [
                _planoDe(c.futuro ?? c.que, c.futuro == null ? c.nivel + 1 : 1),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('En obras', style: ax(Letra.texto, color: pizarra)),
                    Text((c.futuro ?? c.que).nombreEn(c.futuro == null ? c.nivel + 1 : 1), style: ax(Letra.titulo)),
                    const SizedBox(height: 6),
                    _barra(c.avance, color: brasa),
                    const SizedBox(height: 4),
                    Text(manos == 0 ? 'Nadie construye. Sube Obras en Economía.' : manos == 1 ? 'Una persona construye.' : '$manos personas construyen.', style: ax(Letra.texto, color: manos == 0 ? _naranja : tintaA)),
                  ]),
                ),
              ]),
            ], viva: true),
        if (a.ensanche > 0) _caja([Text('En obras: un muro más ancho', style: ax(Letra.titulo)), const SizedBox(height: 6), _barra(1 - a.ensanche / 60, color: brasa)], viva: true),
        if (meta != null)
          _caja([
            Row(children: [
              if (meta.que ?? meta.casa?.que case final q?) ...[_planoDe(q == Edificio.tienda && meta.casa != null ? Edificio.cabana : q, meta.casa == null || q == Edificio.tienda ? 1 : meta.casa!.nivel + 1), const SizedBox(width: 12)],
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Quieren levantar', style: ax(Letra.texto, color: pizarra)), Text(meta.nombre, key: const ValueKey('meta'), style: ax(Letra.titulo)), Text('${meta.por}.', style: ax(Letra.texto))])),
            ]),
            if (quien != null) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [_sello(quien, 30, papel2), const SizedBox(width: 10), Expanded(child: Text('Lo pide ${quien.nombre}, de ${_oficio(quien)}.', style: ax(Letra.texto)))])),
            const SizedBox(height: 8),
            Text(manos == 0 ? 'Nadie construye. Sube Obras en Economía.' : a.loQueFalta(meta), key: const ValueKey('falta'), style: ax(Letra.texto, color: _naranja)),
          ], viva: true),
        _caja([
          Text('Dónde duermen', style: ax(Letra.boton, color: _naranja)),
          Text(raso == 0 ? 'Todo el mundo tiene cama. Hay ${a.techo} y sois ${a.gente.length}.' : raso == 1 ? '${a.alRaso.first.nombre} duerme al raso, junto al fuego.' : '$raso personas duermen al raso, junto al fuego.', key: const ValueKey('raso'), style: ax(Letra.texto)),
        ]),
        _caja([
          Text('El muro', style: ax(Letra.boton, color: _naranja)),
          const SizedBox(height: 4),
          _barra(vida, color: vida < .5 ? rojoA : verdeA),
          const SizedBox(height: 4),
          Text('Está al ${(vida * 100).round()} %. ${[for (final (k, n) in niveles.indexed) if (n > 0) '${const ['Empalizada', 'Troncos dobles', 'Piedra'][k]}: ${(n * 100 / a.muro.length).round()} %'].join('. ')}.', style: ax(Letra.texto)),
          if (a.muroPosible < 3) Text(a.muroPosible == 1 ? 'Para hacerlo mejor hay que inventar algo.' : 'Para hacerlo de piedra hay que inventar algo más.', style: ax(Letra.texto, color: pizarra)),
        ]),
        if (otros.isNotEmpty)
          _caja([
            Text('También se habla de', style: ax(Letra.boton, color: _naranja)),
            for (final (n, por) in otros) Padding(padding: const EdgeInsets.only(top: 4), child: Text('$n. $por.', style: ax(Letra.texto))),
          ]),
        if (grupos.isNotEmpty)
          _caja([
            Text('Lo que hay en pie', style: ax(Letra.boton, color: _naranja)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final MapEntry(key: (q, n), value: v) in grupos.entries) SizedBox(width: 88, child: Column(children: [_planoDe(q, n), const SizedBox(height: 2), Text('${q.nombreEn(n)}${v > 1 ? ' ×$v' : ''}', textAlign: TextAlign.center, style: ax(Letra.nota))])),
            ]),
          ]),
        ..._maquinas(a, pinta),
        ?_costumbres(a),
        ?_libro(a),
      ];
    }, icono: 'i_obra', color: Tono.aldea);

/// Las cuatro etapas en fila: las que ya fueron, la de ahora y las que faltan, en sombra.
class _Etapas extends StatelessWidget {
  const _Etapas(this.a);
  final Aldea a;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (k, (e, n)) in const [(Edificio.tienda, 1), (Edificio.cabana, 1), (Edificio.cabana, 2), (Edificio.cabana, 3)].indexed)
          Expanded(
            child: Container(
              height: 88,
              margin: EdgeInsets.only(left: k == 0 ? 0 : 6),
              padding: const EdgeInsets.all(4),
              decoration: _hoja(k == a.etapa.index ? naranjaA : k < a.etapa.index ? salvia : papel2, borde: k > a.etapa.index ? Tono.linea : tintaA),
              child: ColorFiltered(
                colorFilter: k > a.etapa.index ? const ColorFilter.mode(Tono.linea, BlendMode.srcIn) : const ColorFilter.mode(Color(0x00000000), BlendMode.dst),
                child: CustomPaint(painter: _Recorte(Maquetas.edificio(e, nivel: n, tono: 0), _marcoDe(e, n)), child: const SizedBox.expand()),
              ),
            ),
          ),
      ]);
}

// ---------------------------------------------------------------- Inventos

Future<void> _panelSaber(BuildContext context, Aldea a) => _panel(context, 'Inventos', (x, pinta) {
      final n = a.cuantos(Oficio.inventor);
      return [
        Text('Os defendéis con: ${a.mejorArma == Arma.palo ? 'palos y piedras' : [for (final e in a.armas.entries) if (e.key != Arma.palo && e.value > 0) '${e.key.nombre.toLowerCase()} (${e.value})'].join(', ')}${a.mejorArma != Arma.palo && a.armas.length < 2 ? 'palos y piedras. Falta que Herrería haga ${a.mejorArma.nombre.toLowerCase()}' : ''}.', style: ax(Letra.boton)),
        const SizedBox(height: 10),
        if (a.posibles.isEmpty)
          Text('No queda nada por descubrir.', style: ax(Letra.boton))
        else ...[
          Text('Siguiente descubrimiento', style: ax(Letra.boton)),
          _barra(a.saber / a.costeInvento, color: Tono.saber),
          Text(n == 0 ? 'Nadie investiga. Pon a alguien en Investigación.' : 'Investigan $n. Nunca se sabe qué saldrá, solo hacia dónde se mira.', style: ax(Letra.texto, color: n == 0 ? _naranja : pizarra)),
          const SizedBox(height: 10),
          Text('Mirar hacia', style: ax(Letra.boton)),
          const SizedBox(height: 6),
          _elige(const [(Rama.defensa, 'Defensa'), (Rama.comida, 'Comida'), (Rama.salud, 'Salud'), (Rama.vida, 'Vida')], a.mira, (r) {
            a.mira = r;
            pinta();
          }),
          _caja([
            Text('Podría salir', style: ax(Letra.boton)),
            for (final i in a.posibles) Text('${i.nombre}. ${i.texto}.', style: ax(Letra.texto, color: i.rama == a.mira ? tintaA : pizarra)),
          ]),
        ],
        if (a.inventos.isNotEmpty)
          _caja([
            Text('Ya sabéis', style: ax(Letra.boton, color: _naranja)),
            for (final i in a.inventos) Text('${i.nombre}. ${i.texto}.', style: ax(Letra.texto)),
          ], viva: true),
      ];
    }, icono: 'i_idea', color: Tono.inventos);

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
        ..._pendientes(context, a, (p) async {
          await _panelPersona(context, a, p);
          pinta();
        }),
        for (final f in a.conocidas) _faccion(a, f, pinta),
        if (a.conocidas.isEmpty) Text('De momento, nadie se ha organizado. Que sepas.', key: const ValueKey('sin_facciones'), style: ax(Letra.texto)),
        const SizedBox(height: 14),
        Text('Cada persona', style: ax(Letra.titulo, color: _naranja)),
        Text('Primero, quien menos te apoya.', style: ax(Letra.texto, color: pizarra)),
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
                _sello(p, 38, p.menor ? Tono.aviso : papel2),
                Container(width: 6, height: 38, margin: const EdgeInsets.only(left: 4, right: 8), color: a.conocidas.any((f) => f.bando == p.bando) ? Color(p.bando!.color) : null),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${p.nombre}, ${p.edad.floor()}', style: ax(Letra.boton)), Text('${_oficio(p)}. ${_estado(a, p)}', style: ax(Letra.texto, color: pizarra))])),
                if (!p.menor) SizedBox(width: 70, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${a.apoyoDe(p).round()}', style: ax(Letra.boton, color: a.apoyoDe(p) < 35 ? rojoA : tintaA)), _barra(a.apoyoDe(p) / 100, color: a.apoyoDe(p) < 35 ? rojoA : verdeA)])),
              ]),
            ),
          ),
      ];
    }, icono: 'i_gente', color: Tono.gente);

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
      Expanded(child: Text(b.nombre, key: ValueKey('faccion_$n'), style: ax(Letra.titulo))),
      Text('${l.length}', style: ax(Letra.titulo)),
    ]),
    Text('${b.texto}.${p == null ? '' : ' Habla por ellos ${p.nombre}.'}', style: ax(Letra.texto)),
    const SizedBox(height: 4),
    Text('$piensa.${f.consejera ? ' Se sientan a tu lado.' : ''}${f.prohibida ? ' Están prohibidos y se reúnen a escondidas.' : f.secreta ? ' Se reúnen a escondidas.' : ''}', style: ax(Letra.texto, color: f.trato < -12 ? rojoA : tintaA)),
    _barra((f.trato + 100) / 200, color: Color(b.color)),
    if (f.promesa >= 0) Text('Les prometiste «${Ley.values[f.promesa ~/ 10].opciones[f.promesa % 10].nombre.toLowerCase()}». Hasta el día ${a.cuando(f.plazo)}.', style: ax(Letra.texto, color: _naranja)) else if (d != null) Text('Quieren «${d.$1.nombre.toLowerCase()}: ${d.$1.opciones[d.$2].nombre.toLowerCase()}».', style: ax(Letra.texto)),
    const SizedBox(height: 8),
    Boton('Ir a hablar', a.puedeHablar(f) ? () => haz(a.habla) : null, key: ValueKey('habla_$n'), fuerte: false, sub: a.puedeHablar(f) ? 'No cuesta nada. Una vez cada cinco días' : 'Se puede volver el día ${a.cuando(a.marcas['habla_$n'] ?? 0)}'),
    if (!f.consejera) ...[
      const SizedBox(height: 6),
      Boton('Sentarles a tu lado', a.puedeNombrar ? () => haz(a.nombra) : null, key: ValueKey('nombra_$n'), fuerte: false, sub: a.puedeNombrar ? '${b.ayuda}. Solo hay un sitio, y ${b.contrario.nombre} se enfadará' : 'Ese sitio no se puede cambiar hasta el día ${a.cuando(a.marcas['consejera'] ?? 0)}'),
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
          for (final (t, n) in l.take(8)) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 44, child: Text('${n > 0 ? '+' : '−'}${n.abs().round()}', style: ax(Letra.texto, color: n > 0 ? verdeA : rojoA))), Expanded(child: Text(t, style: ax(Letra.texto)))]),
        ]);
    return [
      Row(children: [
        _sello(p, 76),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_oficio(p), style: ax(Letra.titulo)), Text(_estado(a, p), style: ax(Letra.texto, color: pizarra)), Text(p.rasgos.map((r) => r.nombre).join(', '), style: ax(Letra.texto, color: pizarra)), if (a.conocidas.any((f) => f.bando == p.bando)) Text('Con ${p.bando!.nombre}', style: ax(Letra.texto, color: Color(p.bando!.color)))])),
      ]),
      const SizedBox(height: 10),
      for (final (t, v, k) in [('Salud', p.salud, verdeA), ('Ánimo', p.animo, brasa), if (!p.menor) (calla ? 'Apoyo que dice tener' : 'Apoyo', a.apoyoDe(p), tintaA), ('Miedo', p.miedo, rojoA)])
        Padding(padding: const EdgeInsets.only(top: 5), child: Row(children: [SizedBox(width: 118, child: Text(t, style: ax(Letra.texto))), Expanded(child: _barra(v / 100, color: k)), SizedBox(width: 36, child: Text('${v.round()}', textAlign: TextAlign.end, style: ax(Letra.texto)))])),
      _vuestro(a, p, pinta),
      ?_proposito(a, p),
      if (p.edad >= 5) _quienEs(a, p),
      ?_aprendido(a, p),
      if (!p.menor)
        _caja([
          Text('Por qué te apoya o no', style: ax(Letra.boton, color: _naranja)),
          if (calla) Text('No te lo va a decir. Con miedo, la gente calla. Sin informantes, tendrás que mirar cómo vive y qué recuerda.', style: ax(Letra.texto)) else motivos(a.razonesApoyo(p)),
        ]),
      _caja([Text('Por qué está así', style: ax(Letra.boton, color: _naranja)), if (a.razonesAnimo(p).isEmpty) Text('Sin alegrías ni penas.', style: ax(Letra.texto)) else motivos(a.razonesAnimo(p))]),
      _caja([
        Text('Lo que recuerda', style: ax(Letra.boton, color: _naranja)),
        if (p.recuerdos.isEmpty) Text('Todavía nada importante.', style: ax(Letra.texto)),
        for (final r in p.recuerdos.reversed) Text('Día ${a.cuando(r.dia)}. ${r.texto}', style: ax(Letra.texto)),
      ]),
      if (p.vida.isNotEmpty)
        _caja([
          Text('Su vida hasta aquí', style: ax(Letra.boton, color: _naranja)),
          for (final (d, t) in p.vida.reversed) Text('Día ${a.cuando(d)}. $t', style: ax(Letra.texto)),
        ]),
      _caja([
        Text('Su gente', style: ax(Letra.boton, color: _naranja)),
        if (pareja != null) Text('Pareja: ${pareja.nombre}', style: ax(Letra.texto)),
        if (hijos.isNotEmpty) Text('Hijos e hijas: ${nombres(hijos)}', style: ax(Letra.texto)),
        if (padres.isNotEmpty) Text('Familia: ${nombres(padres)}', style: ax(Letra.texto)),
        if (amigos.isNotEmpty) Text('Se lleva bien con: ${nombres(amigos)}', style: ax(Letra.texto)),
        if (malos.isNotEmpty) Text('No puede ver a: ${nombres(malos)}', style: ax(Letra.texto)),
        if (pareja == null && hijos.isEmpty && padres.isEmpty && amigos.isEmpty && malos.isEmpty) Text('Nadie en especial.', style: ax(Letra.texto)),
      ]),
      if (!p.menor || a.ley(Ley.menores) == 1 && p.edad >= 8) ...[
        const SizedBox(height: 12),
        Text('Le gustaría: ${p.prefiere!.nombre}', style: ax(Letra.texto)),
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
        if (p.fijo && !cambia)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Boton('Que elija por su cuenta', () {
              a.asigna(p, null);
              pinta();
            }, key: const ValueKey('suelta_oficio'), fuerte: false, sub: 'Ahora hace lo que le mandaste'),
          ),
        if (cambia) Padding(padding: const EdgeInsets.only(top: 6), child: Text('El número es lo bien que se le da. Lo normal es 65.', style: ax(Letra.texto, color: pizarra))),
      ],
    ];
  }, icono: 'i_gente', color: p.bando != null && a.conocidas.any((f) => f.bando == p.bando) ? Color.lerp(Color(p.bando!.color), Colors.white, .45)! : salvia);
}

// ---------------------------------------------------------------- Cuentas y diario

Future<void> _panelCuentas(BuildContext context, Aldea a) {
  String? dicho;
  return _panel(context, 'Cuentas', (x, pinta) {
      Widget f(String i, String t, String v, [String? s]) => Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [Icono(i, 30), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: ax(Letra.boton)), if (s != null) Text(s, style: ax(Letra.texto, color: pizarra))])), Text(v, style: ax(Letra.titulo))]));
      String ayer(String k) => a.ayer.isEmpty ? 'Mañana sabrás cuánto entra' : 'Ayer entraron ${(a.ayer[k] ?? 0).round()}';
      return [
        if (dicho != null) Text(dicho!, key: const ValueKey('recuento_dicho'), style: ax(Letra.boton, color: _naranja)),
        f('i_comida', 'Comida', '${a.comidaVista.floor()}', '${ayer('comida')}. Hacen falta ${a.gastoComida.round()} al día'),
        f('i_lena', 'Madera', '${a.maderaVista.floor()}', '${ayer('madera')}. El fuego quema ${a.gastoMadera.round()} al día'),
        if (a.gobierno == Gobierno.comunismo) ...[
          const SizedBox(height: 8),
          Boton('Contar el almacén', a.puedeContar ? () {
            toque();
            dicho = a.cuentaDeVerdad();
            pinta();
          } : null, key: const ValueKey('recuento'), fuerte: false, sub: a.puedeContar ? 'Son los números que te dan. Al consejo no le gustará que no te fíes' : 'Se puede volver a contar el día ${a.cuando(a.marcas['recuento'] ?? 0)}'),
        ],
        f('piedra', 'Piedra', '${a.piedra.floor()}', 'Sale de la cantera. Con ella se construye mejor'),
        f('i_hierro', 'Hierro', '${a.hierro.floor()}', 'Lo trae Exploración. Con él se hacen armas'),
        f('i_medicina', 'Medicinas', '${a.medicina.floor()}', 'Las trae Exploración'),
        f('i_caza', 'Caza en el bosque', '${(a.caza * 100).round()} %', 'Baja si cazáis mucho y se recupera sola'),
        f('i_cama', 'Camas', '${a.techo}', 'Sois ${a.gente.length}'),
        f('fiebre', 'Personas enfermas', '${a.gente.where((p) => p.enferma).length}'),
        f('i_tumba', 'Personas enterradas', '${a.muertos}'),
        f('i_calavera', 'Muertos vivientes abatidos', '${a.bajas}'),
      ];
    }, icono: 'i_comida', color: naranjaA);
}

List<Widget> _cronica(Aldea a, {bool soloGordo = false}) {
  final l = <Widget>[];
  var d = -1;
  for (final (dia, t, g) in a.cronica.reversed) {
    if (soloGordo && !g) continue;
    if (dia != d) l.add(Padding(padding: const EdgeInsets.only(top: 10), child: Text('Día ${a.cuando(dia)}', style: ax(Letra.boton, color: _naranja))));
    d = dia;
    l.add(Text(t, style: ax(Letra.texto, color: g ? tintaA : pizarra)));
  }
  return l;
}
