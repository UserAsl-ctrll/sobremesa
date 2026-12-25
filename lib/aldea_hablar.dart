part of 'aldea.dart';

/// Tratar con la gente: la barra que sale al tocar a alguien, la conversación, los regalos y los animales.

const _fases = ['', 'Ya no te saluda. Habla con esa persona antes de que vaya a más.', 'Habla mal de ti por las esquinas. Lo siguiente será hacerte daño.', 'Ya ha actuado contra ti. Escucha, pide perdón, busca quien medie o ponle vigilancia.'];

Color _colorLazo(Lazo l) => switch (l) { Lazo.enemistad => rojoA, Lazo.recelo => Tono.comida, Lazo.desconocido => pizarra, Lazo.trato => Tono.madera, _ => verdeA };

/// Un corazón y lo que sois, con una barra que va de no poder verte a dar la cara por ti.
Widget _lazo(Aldea a, Persona p, {bool barra = true}) {
  final l = a.lazo(p);
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [Icono(l == Lazo.enemistad ? 'roto' : 'amor', 18), const SizedBox(width: 6), Expanded(child: Text(l.nombre, style: ax(Letra.texto, color: _colorLazo(l))))]),
    if (barra) Padding(padding: const EdgeInsets.only(top: 3), child: _barra((p.carino + 100) / 200, color: _colorLazo(l), alto: 10)),
  ]);
}

String _fe(Persona p) => p.palabra.n < 1 ? 'Todavía no sabe si cumples lo que dices' : p.palabra.media > .7 ? 'Se fía de tu palabra' : p.palabra.media > .45 ? 'Tiene dudas de tu palabra' : 'No se cree lo que prometes';

/// Qué tiene entre manos y cuánto lleva.
Widget _loQueHace(Aldea a, Persona p) {
  final (t, x) = a.tarea(p);
  return Row(key: const ValueKey('lo_que_hace'), children: [
    Expanded(flex: 3, child: Text(t, maxLines: 2, style: ax(Letra.texto))),
    if (x != null) ...[const SizedBox(width: 10), Expanded(flex: 2, child: _barra(x, color: Tono.comida))],
  ]);
}

/// Sale abajo al tocar a alguien. El mapa sigue vivo detrás.
class _BarraPersona extends StatelessWidget {
  const _BarraPersona(this.a, this.p, {required this.alHacer, required this.alVer, required this.alCerrar, required this.alDecir});
  final Aldea a;
  final Persona p;
  final void Function(String) alDecir;
  final void Function(Quiere) alHacer;
  final VoidCallback alVer, alCerrar;

  @override
  Widget build(BuildContext context) {
    final va = a.yo.con == p.id, duerme = p.hace == Hace.duerme, puede = a.enPie && !duerme && a.puedeCharlar(p);
    final nota = !a.enPie
        ? 'Aún no te tienes en pie'
        : va && a.yo.ayuda
            ? 'Estás echando una mano'
            : va
                ? 'Vas para allá'
                : duerme
                    ? 'Está durmiendo'
                    : p.busca > 0
                        ? 'Te está buscando'
                        : p.fase > 0
                            ? 'Va contra ti'
                            : !a.puedeCharlar(p)
                                ? a.porQueNoCharla(p)
                                : p.yugo >= 45 && !a.esconde(p)
                                ? 'Sabe que le obligas'
                                : p.afan != null && p.hace == Hace.afan
                                    ? (a.sabesAfan(p) ? a.quiere(p) : p.afan!.que.hace)
                                    : a.piensa(p) ?? _estado(a, p);
    Widget tecla(String k, String t, String i, VoidCallback? f) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Tecla(
              key: ValueKey('trato_$k'),
              color: k == 'hablar' ? naranjaA : Tono.tabla,
              relleno: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              alTocar: f,
              child: Column(mainAxisSize: MainAxisSize.min, children: [Opacity(opacity: f == null ? .4 : 1, child: Icono(i, 28)), const SizedBox(height: 2), SizedBox(height: 20, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: ax(Letra.nota, color: f == null ? Tono.letraApagada : tintaA))))]),
            ),
          ),
        );
    return Container(
      key: const ValueKey('barra_persona'),
      padding: const EdgeInsets.all(10),
      decoration: _hoja(papel, sombra: 3, curva: 26),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Stack(clipBehavior: Clip.none, children: [
            Padding(padding: const EdgeInsets.only(right: 4), child: _sello(p, 66, fondo: p.fase > 0 ? Tono.peligro : salvia)),
            Positioned(right: -8, bottom: -4, child: Muneco.de(p, 42)),
          ]),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p.nombre}, ${_oficio(p)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ax(Letra.boton)),
              Text(nota, maxLines: 2, overflow: TextOverflow.ellipsis, style: ax(Letra.nota, color: p.busca > 0 ? _naranja : p.fase > 0 ? rojoA : pizarra)),
              _lazo(a, p),
            ]),
          ),
          const SizedBox(width: 8),
          _redonda('i_cierra', 'Cerrar', alCerrar, key: const ValueKey('cierra_barra')),
        ]),
        const SizedBox(height: 8),
        _loQueHace(a, p),
        if (a.puedeEducar(p)) ...[const SizedBox(height: 8), _educa(a, p, alDecir)],
        const SizedBox(height: 10),
        Row(children: [
          tecla('hablar', 'Hablar', 'i_habla', puede ? () => alHacer(Quiere.hablar) : null),
          tecla('ayudar', p.menor ? 'Jugar' : 'Ayudar', 'i_oficio', a.enPie && !duerme && a.puedeAyudar(p) ? () => alHacer(Quiere.ayudar) : null),
          tecla('regalar', 'Regalar', 'amor', a.enPie && !duerme && a.puedeRegalar(p) ? () => alHacer(Quiere.regalar) : null),
          tecla('ficha', 'Ficha', 'i_libro', alVer),
        ]),
      ]),
    );
  }
}

/// Lo mismo, para un animal.
class _BarraBicho extends StatelessWidget {
  const _BarraBicho(this.a, this.b, {required this.alIr, required this.alCerrar});
  final Aldea a;
  final Bicho b;
  final VoidCallback alIr, alCerrar;
  @override
  Widget build(BuildContext context) {
    final de = b.dueno == -2 ? 'Te sigue a ti' : a.persona(b.dueno) == null ? null : 'Va con ${a.persona(b.dueno)!.nombre}', puede = a.enPie && a.puedeAcariciar(b);
    return Container(
      key: const ValueKey('barra_bicho'),
      padding: const EdgeInsets.all(10),
      decoration: _hoja(papel, sombra: 3, curva: 26),
      child: Row(children: [
        _lamina(Icono('b_${b.especie.name}', 48), lado: 58),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.nombre.isEmpty || !b.vive ? b.especie.nombre : b.nombre, style: ax(Letra.boton)),
            Text(b.guarda >= a.dia ? 'No se mueve de la tumba' : b.vive ? de ?? b.especie.texto : 'No es de nadie. Con comida y paciencia, se queda', maxLines: 2, overflow: TextOverflow.ellipsis, style: ax(Letra.nota, color: pizarra)),
            if (!b.vive) Padding(padding: const EdgeInsets.only(top: 3), child: _barra(b.manso / 60, color: verdeA, alto: 10)),
          ]),
        ),
        const SizedBox(width: 6),
        Tecla(key: const ValueKey('acaricia'), color: naranjaA, alTocar: puede ? alIr : null, child: Text(b.vive ? 'Acariciar' : 'Dar comida', style: ax(Letra.texto, color: puede ? tintaA : Tono.letraApagada))),
        const SizedBox(width: 4),
        _redonda('i_cierra', 'Cerrar', alCerrar, key: const ValueKey('cierra_barra')),
      ]),
    );
  }
}

/// Una conversación: lo que te dice, lo que puedes contestar y lo que cambia.
Future<void> _panelHabla(BuildContext context, Aldea a, Persona p) {
  var c = a.conversa(p);
  final antes = p.carino;
  String? dicho;
  Cara? cara;
  var promesa = false;
  return _panel(context, p.nombre, (x, pinta) {
    final cambio = p.carino - antes;
    return [
      Row(children: [
        _sello(p, 126, fondo: p.fase > 0 ? Tono.peligro : salvia, cara: cara, vivo: true),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a.anfitriona?.paisanos.firstOrNull == p ? 'Manda aquí' : _oficio(p), style: ax(Letra.titulo)), Text(p.rasgos.map((r) => r.nombre).join(', '), style: ax(Letra.nota, color: pizarra)), const SizedBox(height: 6), _lazo(a, p), const SizedBox(height: 4), Text(_fe(p), style: ax(Letra.nota, color: pizarra))])),
      ]),
      const SizedBox(height: 8),
      if (dicho == null) ...[
        Text(c.saludo, style: ax(Letra.texto, color: pizarra)),
        KeyedSubtree(key: const ValueKey('dice'), child: _Bocadillo(c.texto, key: ValueKey(c.texto))),
        const SizedBox(height: 4),
        for (final (i, r) in c.respuestas.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Boton(r.texto, () {
              _toque();
              final n = p.carino;
              dicho = a.contesta(c, r);
              promesa = r.promete;
              cara = p.carino - n > 2 ? Cara.alegre : p.carino - n < -2 ? Cara.enfado : Cara.normal;
              pinta();
            }, key: ValueKey('responde$i'), fuerte: false, aUnLado: true, sub: r.sub.isEmpty ? null : r.sub, dibujo: r.promete ? const Icono('i_ley', 26) : null),
          ),
      ] else ...[
        KeyedSubtree(key: const ValueKey('contesta'), child: _Bocadillo(dicho!, key: ValueKey(dicho))),
        const SizedBox(height: 10),
        Row(children: [
          Icono(cambio < -1 ? 'roto' : 'amor', 26),
          const SizedBox(width: 8),
          Expanded(child: Text(cambio > 6 ? 'Te aprecia bastante más' : cambio > 1 ? 'Te aprecia un poco más' : cambio < -6 ? 'Le has hecho daño' : cambio < -1 ? 'No le ha gustado' : 'Todo sigue igual', style: ax(Letra.boton, color: cambio > 1 ? verdeA : cambio < -1 ? rojoA : pizarra))),
        ]),
        if (promesa) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [const Icono('i_ley', 20), const SizedBox(width: 8), Expanded(child: Text('Queda apuntado en Gente. Si no lo cumples, dejará de fiarse.', style: ax(Letra.texto)))])),
        const SizedBox(height: 14),
        if (a.puedePreguntar(p)) ...[
          Boton('«¿Qué se cuenta por ahí?»', () {
            _toque();
            dicho = a.pregunta(p);
            promesa = false;
            pinta();
          }, key: const ValueKey('pregunta'), fuerte: false, sub: p.carino < 12 ? 'No tenéis mucha confianza' : 'Cuanto más te aprecia, más cuenta'),
          const SizedBox(height: 8),
        ],
        if (a.puedeSincerarse(p)) ...[
          Boton('«¿Lo haces porque quieres?»', () {
            _toque();
            c = a.leePreguntas(p);
            dicho = null;
            cara = a.esconde(p) ? Cara.susto : p.yugo >= 45 ? Cara.triste : Cara.normal;
            promesa = false;
            pinta();
          }, key: const ValueKey('quiere'), fuerte: false, sub: 'Sobre ${p.oficio!.nombre.toLowerCase()}. Quien te teme no dirá la verdad'),
          const SizedBox(height: 8),
        ],
        Boton('Despedirse', () => Navigator.pop(x), key: const ValueKey('despide')),
      ],
    ];
  }, icono: 'i_habla', color: salvia);
}

Future<void> _panelRegala(BuildContext context, Aldea a, Persona p) {
  String? dicho;
  return _panel(context, 'Un regalo para ${p.nombre}', (x, pinta) => [
        Row(children: [_sello(p, 90), const SizedBox(width: 12), Expanded(child: Text(dicho ?? (p.sabes ? 'Sabes lo que le gusta de verdad: ${a.gusto(p).nombre.toLowerCase()}.' : 'A cada persona le gusta de verdad una cosa. Habla con ella, o pregunta a sus amistades.'), key: const ValueKey('regalo_dicho'), style: ax(Letra.boton)))]),
        const SizedBox(height: 8),
        _lazo(a, p),
        const SizedBox(height: 6),
        if (dicho == null)
          for (final r in Regalo.values)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Boton(r.nombre, a.tengo(r) ? () {
                _toque();
                dicho = a.regala(p, r);
                pinta();
              } : null, key: ValueKey('regalo_${r.name}'), fuerte: p.sabes && a.gusto(p) == r, sub: a.tengo(r) ? r.precio : 'No queda bastante', dibujo: Icono(const ['i_comida', 'i_lena', 'i_hierro', 'i_medicina'][r.index], 28)),
            )
        else
          Padding(padding: const EdgeInsets.only(top: 10), child: Boton('Listo', () => Navigator.pop(x), key: const ValueKey('regalo_listo'))),
      ], icono: 'amor', color: Tono.gente);
}

/// Lo que has prometido y quién va contra ti. Encabeza el panel de Gente.
List<Widget> _pendientes(BuildContext context, Aldea a, void Function(Persona) ver) => [
      if (a.promesas.isNotEmpty)
        _caja([
          Text('Lo que has prometido', style: ax(Letra.titulo, color: _naranja)),
          for (final x in [...a.promesas]..sort((x, y) => x.hasta.compareTo(y.hasta)))
            if (a.persona(x.quien) case final p?)
              Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [_sello(p, 34), const SizedBox(width: 10), Expanded(child: Text('A ${p.nombre}, que ${a.diceDe(x)}', style: ax(Letra.texto))), const SizedBox(width: 6), Text(x.hasta <= a.dia ? 'Hoy' : 'Día ${a.cuando(x.hasta)}', style: ax(Letra.boton, color: x.hasta - a.dia < 2 ? rojoA : tintaA))])),
        ]),
      if (a.enemigos.isNotEmpty)
        _caja([
          Text('Quien va contra ti', style: ax(Letra.titulo, color: rojoA)),
          for (final p in a.enemigos)
            InkWell(
              key: ValueKey('enemigo_${p.id}'),
              onTap: () => ver(p),
              child: Padding(padding: const EdgeInsets.only(top: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [_sello(p, 38, fondo: Tono.peligro), const SizedBox(width: 8), Expanded(child: Text('${p.nombre}. ${_fases[p.fase]}', style: ax(Letra.texto)))])),
            ),
        ]),
    ];

/// Lo que sois, para la ficha.
Widget _vuestro(Aldea a, Persona p, VoidCallback pinta) => _caja([
      Text('Vuestra relación', style: ax(Letra.boton, color: _naranja)),
      const SizedBox(height: 4),
      _lazo(a, p),
      const SizedBox(height: 4),
      Text('${_fe(p)}.${p.sabes ? ' Le gusta de verdad: ${a.gusto(p).nombre.toLowerCase()}.' : ''}', style: ax(Letra.texto)),
      for (final x in a.promesas.where((x) => x.quien == p.id)) Text('Le has dicho que ${a.diceDe(x)}. Hasta el día ${a.cuando(x.hasta)}.', style: ax(Letra.texto, color: _naranja)),
      if (p.fase > 0) ...[
        Text(_fases[p.fase], style: ax(Letra.texto, color: rojoA)),
        const SizedBox(height: 8),
        Boton(a.vigilada(p) ? 'Tiene un ojo encima' : 'Ponerle vigilancia', a.vigilada(p)
            ? null
            : () {
                _toque();
                a.vigila(p);
                pinta();
              }, key: const ValueKey('vigila'), fuerte: false, sub: a.vigilada(p) ? 'Hasta el día ${a.cuando(p.vigilado)}' : 'Ocho días. Si intenta algo, le pillarán'),
      ],
    ], viva: p.fase > 0);

/// Lo que ha aprendido trabajando, y de quién.
Widget? _aprendido(Aldea a, Persona p) {
  final l = a.loQueSabe(p), m = a.persona(p.maestro);
  if (l.isEmpty && m == null) return null;
  return _Pliego('aprendido', 'Lo que ha aprendido', m == null ? '${l.length} ${l.length == 1 ? 'cosa' : 'cosas'}' : 'Aprende de ${m.nombre}', [
    for (final t in l) Text(t, style: ax(Letra.texto)),
    if (m != null) Text('Aprende de ${m.nombre}.', style: ax(Letra.texto)),
  ]);
}
