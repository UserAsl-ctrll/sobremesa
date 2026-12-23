part of 'aldea.dart';

/// Tus viajes: el camino en el mapa grande y el sitio al que llegas.
/// Mientras viajas pasa el tiempo en casa, pero no te enteras de nada hasta volver.

/// Lo que se ve de camino. El reloj lo lleva `_AldeaJuegoState`, como siempre.
class _EnCamino extends StatelessWidget {
  const _EnCamino(this.a);
  final Aldea a;
  @override
  Widget build(BuildContext context) {
    final e = a.tuya!, ida = a.dia < e.llega, s = a.alMando;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.end, children: [
      Container(
        decoration: _hoja(papel, sombra: 4),
        padding: const EdgeInsets.all(8),
        child: AspectRatio(aspectRatio: mundoAncho / mundoAlto, child: CustomPaint(painter: _MundoPintor(a, e.lugar, e.aldea))),
      ),
      const SizedBox(height: 10),
      Container(
        key: const ValueKey('en_camino'),
        decoration: _hoja(papel, sombra: 4),
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(ida ? 'De camino a ${e.aldea >= 0 ? a.vecinas[e.aldea].nombre : a.lugares[e.lugar].sitio.conArticulo}' : 'De vuelta a casa', style: ax(Letra.cabecera)),
          Text('${e.gente.isEmpty ? 'Llegas' : 'Llegáis'} ${ida ? 'el día ${a.cuando(e.llega)}' : 'a casa el día ${a.cuando(e.vuelve)}'}.', style: ax(Letra.texto)),
          if (e.gente.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final p in e.gente) _sello(p, 40, p.salud < 40 ? Tono.peligro : papel2)]),
          ],
          if (_lleva(a).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('En ${e.viaje == Viaje.barco ? 'el bote' : e.viaje == Viaje.pie ? 'las mochilas' : 'el trineo'}: ${_lleva(a)}.', style: ax(Letra.texto))),
          const SizedBox(height: 8),
          Text(s == null ? 'Nadie manda ahora en casa.' : 'En casa decide ${s.nombre}. Hasta que vuelvas no sabrás cómo va.', style: ax(Letra.texto, color: pizarra)),
        ]),
      ),
    ]);
  }
}

String _lleva(Aldea a) {
  final c = a.tuya!.carga.entries.where((e) => e.value >= 1).map((e) => '${e.value.round()} ${cosas[e.key]}').toList();
  return c.length < 2 ? c.join() : '${c.sublist(0, c.length - 1).join(', ')} y ${c.last}';
}

/// El sitio, con su propio reloj: un segundo son siete minutos.
class _EnSitio extends StatefulWidget {
  const _EnSitio(this.a, {super.key, required this.alSalir, required this.alGuardar});
  final Aldea a;
  final VoidCallback alSalir, alGuardar;
  @override
  State<_EnSitio> createState() => _EnSitioState();
}

class _EnSitioState extends State<_EnSitio> with SingleTickerProviderStateMixin {
  Aldea get a => widget.a;
  late final Estancia m = Estancia(a);
  late final Ticker _reloj = createTicker(_late);
  Duration _ultimo = Duration.zero;
  double _debe = 0, _hasta = 9, _escala0 = 1;
  Offset _foco = Offset.zero;
  int _dichos = 0, _golpes = 0;
  bool _parado = false, _deprisa = false, _abierto = false;

  /// El rincón que has tocado, a la espera de que decidas cómo mirarlo.
  int _elegido = -1;
  String? _aviso;

  @override
  void initState() {
    super.initState();
    _dichos = a.visita!.dicho.length;
    _aviso = a.visita!.dicho.lastOrNull?.$2;
    unawaited(_reloj.start());
  }

  @override
  void dispose() {
    _reloj.dispose();
    m.dispose();
    super.dispose();
  }

  void _di(String t) {
    _aviso = t;
    _hasta = m.reloj + 7;
  }

  void _late(Duration t) {
    final dt = min(.1, (t - _ultimo).inMicroseconds / 1e6);
    _ultimo = t;
    m.reloj += dt;
    final v = a.visita;
    if (v == null) return;
    if (!_parado && !_abierto && a.asuntos.isEmpty) {
      _debe += dt * (_deprisa ? 18 : 7);
      while (_debe >= 1 && a.visita != null) {
        _debe -= 1;
        m.avanza();
        if (v.golpes.length > _golpes) Sonido.toca('tajo');
        _golpes = v.golpes.length;
        if (v.dicho.lastOrNull case (_, final d) when v.dicho.length != _dichos || d != _aviso && v.dicho.last.$1 == v.minuto) {
          _dichos = v.dicho.length;
          _di(d);
          Sonido.toca('papel');
        }
        if (v.llegado) {
          v.llegado = false;
          _debe = 0;
          unawaited(_llega());
          break;
        }
        if (a.asuntos.isNotEmpty) {
          _debe = 0;
          Sonido.toca(const {'sitio_cae', 'sitio_caes', 'sitio_puerta', 'sitio_noche'}.contains(a.asuntos.first.tipo) ? 'peligro' : 'campana');
          widget.alGuardar();
          break;
        }
      }
      if (_elegido >= 0 && v.rincones[_elegido].hecho && !v.esAldea) _suelta();
    }
    m.parte = _debe.clamp(0, 1);
    m.avisa();
    // Las cifras no hace falta rehacerlas en cada imagen.
    if ((m.reloj * 5).floor() != ((m.reloj - dt) * 5).floor()) setState(() {});
  }

  void _responde(int i) {
    toque();
    final r = a.responde(i);
    if (r.isNotEmpty) _di(r);
    if (a.visita == null) return widget.alSalir();
    _dichos = a.visita!.dicho.length;
    widget.alGuardar();
    setState(() {});
  }

  Future<void> _abre(Future<void> Function() f) async {
    if (_abierto) return;
    toque();
    _abierto = true;
    await f();
    _abierto = false;
    if (!mounted) return;
    widget.alGuardar();
    _dichos = a.visita?.dicho.length ?? 0;
    setState(() {});
  }

  /// Has llegado junto a alguien de la aldea.
  Future<void> _llega() async {
    final p = a.aqui(a.visita!.aQuien);
    a.visita!.aQuien = -1;
    if (p == null || !a.esAjena(p)) return;
    if (p == a.anfitriona!.paisanos.first) return _abre(() => _panelLider(context, a, p));
    if (a.puedeCharlar(p)) return _abre(() => _panelHabla(context, a, p));
    _di('${p.nombre} ya ha hablado contigo hoy.');
  }

  void _suelta() => setState(() => _elegido = m.elegido = -1);
  void _elige(int k) => setState(() => _elegido = m.elegido = k);

  void _tocaSitio(Offset o) {
    if (a.asuntos.isNotEmpty) return;
    final p = m.personaEn(o), k = p == null ? m.rinconEn(o) : -1;
    toque();
    if (p != null) {
      _suelta();
      if (a.esAjena(p)) {
        a.vaPersona(p.id);
        m.suelta = false;
      } else {
        a.saluda(p);
      }
    } else if (k >= 0) {
      _elige(k);
    } else {
      _suelta();
      a.vaSitio(desdeIso(o));
      m.suelta = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = a.visita;
    if (v == null) return const SizedBox();
    final asunto = a.asuntos.firstOrNull;
    return LayoutBuilder(
      builder: (context, z) => Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            key: const ValueKey('sitio'),
            onScaleStart: (d) {
              _escala0 = m.escala;
              _foco = d.localFocalPoint;
            },
            onScaleUpdate: (d) {
              m
                ..escala = _escala0 * d.scale
                ..arrastra(d.localFocalPoint - _foco)
                ..avisa();
              _foco = d.localFocalPoint;
            },
            onTapUp: (d) => _tocaSitio(m.alDibujo(d.localPosition, z.biggest)),
            child: RepaintBoundary(child: CustomPaint(painter: SitioPintor(m, quieto: MediaQuery.disableAnimationsOf(context)), size: Size.infinite)),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(children: [
                  _arriba(v),
                  const SizedBox(height: 6),
                  _cifras(v),
                  const SizedBox(height: 8),
                  if (asunto != null)
                    Expanded(child: Align(alignment: Alignment.bottomCenter, child: _Tarjeta(a, asunto, _responde)))
                  else ...[
                    Expanded(child: Align(alignment: Alignment.topCenter, child: IgnorePointer(child: _aviso != null && m.reloj < _hasta ? _Papel(_aviso!) : const SizedBox()))),
                    const SizedBox(height: 8),
                    _elegido >= 0 ? _barraRincon(v, _elegido) : _mandos(v),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _arriba(Visita v) {
    final h = v.minuto ~/ 60, fin = v.esAldea ? cierran : anochece, falta = fin - v.minuto, noche = falta <= 0;
    return Row(children: [
      Tecla(dice: 'Volver', minimo: 52, relleno: const EdgeInsets.all(14), alTocar: () {
        widget.alGuardar();
        unawaited(Navigator.maybePop(context));
      }, child: const Icono('i_atras', 20)),
      const SizedBox(width: 6),
      Expanded(
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: _hoja(noche ? Tono.noche : papel),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text('$h:${(v.minuto % 60).toString().padLeft(2, '0')}. ${noche ? 'Es de noche' : falta > 60 ? 'Quedan ${falta ~/ 60} h ${v.esAldea ? 'para que cierren' : 'de luz'}' : 'Quedan $falta min ${v.esAldea ? 'para que cierren' : 'de luz'}'}', style: ax(Letra.boton, color: noche ? Colors.white : tintaA)),
              ),
            ),
            _barra(1 - falta / (fin - amanece), color: falta < 60 ? rojoA : naranjaA, alto: 8),
          ]),
        ),
      ),
      const SizedBox(width: 6),
      for (final (k, dice, i, elegida, f) in [('pausa', 'Parar', 'i_ritmo0', _parado, () => _parado = !_parado), ('deprisa', 'Deprisa', 'i_ritmo2', _deprisa, () => _deprisa = !_deprisa)])
        Padding(
          padding: EdgeInsets.only(left: k == 'pausa' ? 0 : 6),
          child: Tecla(key: ValueKey('sitio_$k'), dice: dice, minimo: 52, elegida: elegida, color: elegida ? naranjaA : papel, relleno: const EdgeInsets.all(15), alTocar: () {
            toque();
            setState(f);
          }, child: Icono(i, 18)),
        ),
    ]);
  }

  Widget _cifras(Visita v) {
    final e = a.tuya!, lleva = e.cabe - a.hueco, peor = e.gente.isEmpty ? 100.0 : e.gente.map((p) => p.salud).reduce(min);
    Widget c(String i, String t, String x, double lleno, bool mal) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(children: [
              SizedBox(height: 24, child: FittedBox(child: Row(children: [Icono(i, 20), const SizedBox(width: 4), Text(x, style: ax(Letra.titulo, color: mal ? rojoA : tintaA))]))),
              const SizedBox(height: 3),
              _barra(lleno, color: mal ? rojoA : verdeA, alto: 8),
              const SizedBox(height: 2),
              SizedBox(height: 20, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: ax(Letra.nota, color: pizarra)))),
            ]),
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 6, 5, 4),
      decoration: _hoja(papel),
      child: Row(children: [
        if (v.esAldea) c('amor', 'Trato', _corto(a.anfitriona!.trato), (a.anfitriona!.trato + 100) / 200, a.anfitriona!.trato < -12) else c('i_aviso', 'Ruido', v.ruido < 20 ? 'Poco' : v.ruido < 55 ? 'Bastante' : 'Mucho', v.ruido / 100, v.ruido >= 55),
        c('trineo', 'Carga', '${lleva.round()} de ${e.cabe.round()}', lleva / max(1, e.cabe), false),
        c('corazon', 'Tú', a.yo.salud > 70 ? 'Bien' : a.yo.salud > 35 ? 'Regular' : 'Mal', a.yo.salud / 100, a.yo.salud <= 35),
        if (e.gente.isNotEmpty) c('i_gente', 'Grupo', peor > 60 ? 'Bien' : peor > 30 ? 'Heridas' : 'Muy mal', peor / 100, peor <= 30),
      ]),
    );
  }

  static String _corto(double t) => t > 45 ? 'Amistad' : t > 12 ? 'Bueno' : t > -12 ? 'Normal' : 'Malo';

  Widget _barraRincon(Visita v, int k) {
    final r = v.rincones[k], p = a.puedeIr(k), t = (r.falta / .95).round();
    void va(VoidCallback f) {
      toque();
      f();
      m.suelta = false;
      _suelta();
    }

    return Container(
      key: const ValueKey('barra_rincon'),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: _hoja(papel, sombra: 3),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.nombre, style: ax(Letra.titulo)),
              Text(v.esAldea ? 'Acércate a mirar' : r.hecho ? 'Ya está vacío' : 'Con cuidado, unos $t minutos', style: ax(Letra.nota, color: pizarra)),
            ]),
          ),
          Tecla(key: const ValueKey('cierra_rincon'), dice: 'Cerrar', relleno: const EdgeInsets.all(9), alTocar: _suelta, child: const Icono('i_cierra', 18)),
        ]),
        const SizedBox(height: 6),
        if (v.esAldea)
          Boton('Ir a mirar', () => va(() => a.vaRincon(k)), key: const ValueKey('mirar'))
        else if (!r.hecho) ...[
          Row(children: [
            Expanded(child: Boton('Con cuidado', () => va(() => a.vaRincon(k)), key: const ValueKey('cuidado'), sub: 'Sin ruido')),
            const SizedBox(width: 8),
            Expanded(child: Boton('Deprisa', () => va(() => a.vaRincon(k, prisa: true)), key: const ValueKey('prisa'), fuerte: false, sub: 'Se oye, y algo se queda')),
          ]),
          if (p != null) ...[const SizedBox(height: 6), Boton('Que vaya ${p.nombre}', () => va(() => a.mandaRincon(k)), key: const ValueKey('manda_rincon'), fuerte: false, dibujo: Retrato(p, 30))],
        ],
      ]),
    );
  }

  Widget _mandos(Visita v) => Row(children: [
        if (v.tareas.length - (v.tareas.containsKey(Visita.tuNumero) ? 1 : 0) > 0) ...[
          Expanded(
            child: Boton('Que vuelvan', () {
              toque();
              setState(a.juntaos);
            }, key: const ValueKey('juntaos'), fuerte: false),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Boton(v.esAldea ? 'Despedirse' : 'Volver a casa', () {
            toque();
            if (v.esAldea) {
              setState(a.despedida);
            } else {
              a.marchaos();
              widget.alSalir();
            }
          }, key: const ValueKey('sitio_sale'), fuerte: !v.esAldea && (a.hueco < 1 || v.deNoche || v.rincones.every((r) => r.hecho))),
        ),
      ]);
}

/// Con quien manda en la otra aldea: hablar, cambiar, aliarse y aprender. Todo se ve antes de aceptarlo.
Future<void> _panelLider(BuildContext context, Aldea a, Persona p) {
  final o = a.anfitriona!, v = a.visita!, e = a.tuya!;
  String? dicho;
  return _panel(context, p.nombre, (x, pinta) {
    void hace(String t) {
      dicho = t;
      toque();
      pinta();
    }

    final (doy, dan) = a.cambio(1);
    final i = a.ensenan;
    String prob(double n) => n > .75 ? 'Casi seguro que sí' : n > .5 ? 'Puede que sí' : n > .25 ? 'Lo tienes difícil' : 'Ahora mismo, no';
    return [
      if (dicho != null) _dicho(dicho!),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Container(padding: const EdgeInsets.fromLTRB(6, 6, 6, 0), decoration: _hoja(o.trato < -12 ? Tono.peligro : salvia), child: Retrato(p, 100)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Manda en ${o.nombre}', style: ax(Letra.titulo)),
            Text('${o.gobierno.o.nombre}. ${_trato(o.trato)}.', style: ax(Letra.texto)),
            _lazo(a, p),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      Boton('Hablar', a.puedeCharlar(p) ? () async {
        toque();
        await _panelHabla(x, a, p);
        if (x.mounted) pinta();
      } : null, key: const ValueKey('lider_hablar'), sub: a.puedeCharlar(p) ? 'De cómo va todo, de tú a tú' : 'Por hoy ya habéis hablado'),
      _caja([
        Text('Cambiar género', style: ax(Letra.titulo, color: _naranja)),
        Text('Les falta ${a.falta(o.compra)} y les sobra ${a.falta(o.vende)}.', style: ax(Letra.texto)),
        const SizedBox(height: 8),
        if ((e.carga[o.compra] ?? 0) < 1)
          Text('No has traído ${a.falta(o.compra)}. La próxima vez, sal con «Llevar género».', style: ax(Letra.texto, color: pizarra))
        else ...[
          Boton('Cambiar ${doy.round()} ${cosas[o.compra]} por ${dan.round()} ${cosas[o.vende]}', doy < 1 || dan < 1 ? null : () => hace(a.cambia(1)), key: const ValueKey('cambia'), sub: doy < 1 || dan < 1 ? 'No cabe nada más' : (e.carga[o.compra]! - doy) >= 1 ? 'Es lo que os cabe de vuelta. El resto os lo quedáis' : 'Os cabe todo de vuelta'),
          const SizedBox(height: 6),
          Boton('Regatear', v.regateado ? null : () => hace(a.regatea()), key: const ValueKey('regatea'), fuerte: false, sub: v.regateado ? 'Una vez por visita' : '${prob(a.probRegateo)}. Si sale mal, dará menos'),
        ],
      ]),
      _caja([
        Text('Más allá del trueque', style: ax(Letra.titulo, color: _naranja)),
        const SizedBox(height: 6),
        if (o.aliada)
          Text('Sois aldeas aliadas. Si os ataca una horda, vendrán.', style: ax(Letra.texto))
        else
          Boton('Proponer una alianza', v.propuesto ? null : () => hace(a.propone_()), key: const ValueKey('alianza'), fuerte: false, sub: v.propuesto ? 'Hoy ya ha contestado' : prob(a.probAlianza)),
        if (i != null) ...[
          const SizedBox(height: 6),
          Boton('Aprender: ${i.nombre.toLowerCase()}', a.puedeAprender ? () => hace(a.aprende()) : null, key: const ValueKey('aprende'), fuerte: false, sub: o.trato <= 20 ? 'Solo se lo enseñan a quien aprecian' : a.comida < 14 ? 'Piden 14 raciones, y no las tenéis' : '${i.texto}. Piden 14 raciones'),
        ],
      ]),
      const SizedBox(height: 14),
      Boton('Seguir paseando', () => Navigator.pop(x), key: const ValueKey('lider_cierra')),
    ];
  }, icono: 'm_aldea', color: _banderas[o.gobierno] == rojoA ? naranjaA : salvia);
}
