part of 'aldea.dart';

String _trato(double t) => t > 45 ? 'Os aprecian' : t > 12 ? 'Os miran bien' : t > -12 ? 'Ni bien ni mal' : t > -30 ? 'Desconfían de vosotros' : 'Os la tienen jurada';
String _peligro(double r) => r < .12 ? 'poco' : r < .25 ? 'algo' : r < .42 ? 'bastante' : 'muchísimo';

/// El mapa grande: todo a tinta, y el color solo en las banderas y en quien viaja.
class _MundoPintor extends CustomPainter {
  _MundoPintor(this.a, this.lugar, this.aldea);
  final Aldea a;
  final int lugar, aldea;
  @override
  bool shouldRepaint(_MundoPintor o) => true;
  @override
  void paint(Canvas c, Size s) {
    final e = s.width / mundoAncho, q = Paint()..filterQuality = FilterQuality.none..isAntiAlias = false, tinta = Paint()..color = tintaA;
    c.save();
    c.scale(e);
    c.drawImage(Dibujos.mundo(), Offset.zero, q);
    final (hx, hy) = casaMundo;
    void senda(double x, double y, Color k, double grosor) {
      final n = (Offset(x - hx, y - hy).distance / 3.4).floor();
      for (var i = 3; i < n - 2; i++) {
        final t = i / n, dy = sin(t * pi) * -5;
        c.drawRect(Rect.fromLTWH((hx + (x - hx) * t).roundToDouble(), (hy + (y - hy) * t + dy).roundToDouble(), grosor, grosor), Paint()..color = k);
      }
    }

    void pon(String n, double x, double y, {bool elegido = false}) {
      final i = Dibujos.de(n);
      if (elegido) c.drawOval(Rect.fromCenter(center: Offset(x, y + i.height / 2 - 1), width: i.width + 9, height: 8), Paint()..color = brasa);
      c.drawImage(i, Offset((x - i.width / 2).roundToDouble(), (y - i.height / 2).roundToDouble()), q);
    }

    for (final (i, l) in a.lugares.indexed) {
      senda(l.x, l.y, i == lugar ? brasa : humo, i == lugar ? 1.6 : 1);
      pon('m_${l.sitio.name}', l.x, l.y, elegido: i == lugar);
    }
    for (final (i, v) in a.vecinas.indexed) {
      senda(v.x, v.y, i == aldea ? brasa : humo, i == aldea ? 1.6 : 1);
      pon(!v.conocida ? 'm_nose' : v.caida ? 'm_caida' : 'm_aldea', v.x, v.y, elegido: i == aldea);
      if (!v.conocida || v.caida) continue;
      c.drawRect(Rect.fromLTWH(v.x.roundToDouble() + 2, v.y.roundToDouble() - 15, 1, 9), tinta);
      c.drawRect(Rect.fromLTWH(v.x.roundToDouble() + 3, v.y.roundToDouble() - 15, 7, 4), Paint()..color = banderas[v.gobierno]!);
      if (v.aliada) c.drawImage(Dibujos.de('amor'), Offset(v.x.roundToDouble() - 14, v.y.roundToDouble() - 13), q);
    }
    pon('m_casa', hx, hy);
    for (final x in a.expediciones) {
      final (dx, dy) = x.aldea >= 0 ? (a.vecinas[x.aldea].x, a.vecinas[x.aldea].y) : (a.lugares[x.lugar].x, a.lugares[x.lugar].y);
      final ahora = a.dia + a.hora / 24, ida = x.llega + 8 / 24, vuelta = x.vuelve + 8 / 24, sale = x.sale + 8 / 24;
      final t = (ahora < ida ? (ahora - sale) / max(.1, ida - sale) : 1 - (ahora - ida) / max(.1, vuelta - ida)).clamp(.12, .95), y = hy + (dy - hy) * t - sin(t * pi) * 5;
      final i = Dibujos.de(x.viaje == Viaje.barco ? 'barco1' : x.viaje == Viaje.trineo ? 'trineo' : 'm_gente');
      c.drawImageRect(i, Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()), Rect.fromCenter(center: Offset(hx + (dx - hx) * t, y - 3), width: i.width * .8, height: i.height * .8), q);
    }
    c.restore();
    // Los nombres, a tamaño de letra normal.
    void nombre(String t, double x, double y) {
      final l = TextPainter(text: TextSpan(text: t, style: ax(Letra.nota)), textDirection: TextDirection.ltr, textAlign: TextAlign.center)..layout(maxWidth: 110);
      final o = Offset((x * e - l.width / 2).clamp(3, s.width - l.width - 3), y * e);
      c.drawRRect(RRect.fromRectAndRadius((o & l.size).inflate(3), const Radius.circular(8)), Paint()..color = const Color(0xE6FFFFFF));
      l.paint(c, o);
    }

    for (final v in a.vecinas) {
      if (v.conocida) nombre(v.nombre, v.x, v.y + 9);
    }
    if (lugar >= 0) nombre(a.lugares[lugar].sitio.nombre, a.lugares[lugar].x, a.lugares[lugar].y + 9);
  }
}

Future<void> _panelMundo(BuildContext context, Aldea a, {int enLugar = -1, int enAldea = -1}) {
  var lugar = enLugar, aldea = enAldea, mision = enAldea >= 0 ? Mision.comerciar : Mision.buscar, viaje = enLugar >= 0 && a.lugares[enLugar].sitio.agua ? Viaje.barco : a.puedeViaje(Viaje.trineo) ? Viaje.trineo : Viaje.pie, voy = false, manda = -1;
  final van = <Persona>{}, ficha = GlobalKey();
  String? dicho;
  return _panel(context, 'El mundo', (x, pinta) {
    void elige(int l, int v) {
      toque();
      lugar = l;
      aldea = v;
      dicho = null;
      mision = v >= 0 ? Mision.comerciar : Mision.buscar;
      final agua = l >= 0 && a.lugares[l].sitio.agua;
      viaje = agua ? Viaje.barco : a.puedeViaje(Viaje.trineo) ? Viaje.trineo : Viaje.pie;
      van.removeWhere((p) => !a.disponibles.contains(p));
      pinta();
      // Se elija donde se elija, la ficha queda a la vista.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ficha.currentContext case final c? when c.mounted) unawaited(Scrollable.ensureVisible(c, alignment: .3, duration: const Duration(milliseconds: 250)));
      });
    }

    final v = aldea >= 0 ? a.vecinas[aldea] : null, l = lugar >= 0 ? a.lugares[lugar] : null, gente = van.toList(), pega = a.pega(lugar, viaje, gente, vas: voy), quedan = a.suplentes(gente).take(4).toList(), n = gente.length + (voy ? 1 : 0), dias = a.diasIda(lugar) * 2;
    if (!quedan.any((p) => p.id == manda)) manda = quedan.firstOrNull?.id ?? -1;
    return [
      if (dicho != null) _dicho(dicho!),
      LayoutBuilder(
        builder: (_, z) => GestureDetector(
          key: const ValueKey('mundo'),
          onTapUp: (d) {
            final e = z.maxWidth / mundoAncho, p = Punto(d.localPosition.dx / e, d.localPosition.dy / e);
            final todos = [for (final (i, l) in a.lugares.indexed) (Punto(l.x, l.y).a(p), i, -1), for (final (i, v) in a.vecinas.indexed) if (v.conocida && !v.caida) (Punto(v.x, v.y).a(p), -1, i)]..sort((a, b) => a.$1.compareTo(b.$1));
            if (todos.first.$1 < 16) elige(todos.first.$2, todos.first.$3);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(aspectRatio: mundoAncho / mundoAlto, child: CustomPaint(painter: _MundoPintor(a, lugar, aldea))),
          ),
        ),
      ),
      for (final e in a.expediciones)
        _caja([
          Text('${e.gente.isEmpty && e.caidos.isEmpty ? 'Nadie' : [...e.gente, ...e.caidos].map((p) => p.nombre).join(', ')}, ${e.viaje.nombre.toLowerCase()}', style: ax(Letra.boton)),
          Text('${e.aldea >= 0 ? 'A ${a.vecinas[e.aldea].nombre}' : a.lugares[e.lugar].sitio.nombre}. ${a.dia < e.vuelve ? 'Vuelven el día ${a.cuando(e.vuelve)}.' : 'Tendrían que haber vuelto ya.'}', style: ax(Letra.texto, color: a.dia < e.vuelve ? pizarra : rojoA)),
        ], viva: true),
      if (v == null && l == null) ...[
        const SizedBox(height: 10),
        Text('Elige un sitio en el mapa o aquí debajo. Quien sale no trabaja, no vota y puede no volver.', style: ax(Letra.texto)),
      ] else
        _caja([
          Row(key: ficha, children: [
            Expanded(child: Text(v?.nombre ?? l!.sitio.nombre, key: const ValueKey('elegido'), style: ax(Letra.titulo, color: _naranja))),
            if (v != null) Container(width: 24, height: 16, decoration: BoxDecoration(color: banderas[v.gobierno], borderRadius: BorderRadius.circular(5))),
          ]),
          if (v != null) ...[
            Text('${v.gobierno.o.nombre}. Unas ${v.gente.round()} personas. Habla por ellas ${v.lider}. ${v.riqueza > 60 ? 'Viven bien.' : v.riqueza < 28 ? 'Pasan hambre.' : 'Van tirando.'}', style: ax(Letra.texto)),
            Text('${_trato(v.trato)}.${v.aliada ? ' Tenéis una alianza.' : ''}', style: ax(Letra.texto, color: v.trato < -12 ? rojoA : tintaA)),
            _barra((v.trato + 100) / 200, color: banderas[v.gobierno]!),
            Text('Les sobra ${a.falta(v.vende)} y les falta ${a.falta(v.compra)}.', style: ax(Letra.texto)),
            const SizedBox(height: 8),
            _voy(voy, a.enPie, (x) {
              voy = x;
              if (mision == Mision.saquear || v.aliada) mision = Mision.comerciar;
              pinta();
            }),
            for (final m in Mision.values)
              if (m != Mision.buscar && !(voy && m == Mision.saquear) && !(m == Mision.alianza && v.aliada && !voy))
                Padding(padding: const EdgeInsets.only(bottom: 6), child: Boton(!voy ? m.nombre : m == Mision.comerciar ? 'Llevar género' : 'Ir de visita', () {
                  toque();
                  mision = m;
                  pinta();
                }, key: ValueKey('mision_${m.name}'), fuerte: mision == m, sub: !voy ? m.texto : m == Mision.comerciar ? 'Lo que les falta, para cambiarlo allí cara a cara' : 'Con las manos vacías: a hablar y a conocer a su gente')),
          ] else ...[
            Text('${l!.sitio.texto}.', style: ax(Letra.texto)),
            Text(l.queda < .3 ? 'Ya casi no queda nada que llevarse.' : 'Puede haber: ${l.sitio.botin.keys.map((k) => a.falta(k)).join(' y ')}.', style: ax(Letra.texto)),
          ],
          if (l != null) ...[
            const SizedBox(height: 8),
            _voy(voy, a.enPie, (x) {
              voy = x;
              pinta();
            }),
          ],
          const SizedBox(height: 6),
          Text(voy ? 'Cómo vais' : 'Cómo van', style: ax(Letra.boton)),
          const SizedBox(height: 4),
          for (final t in Viaje.values)
            if (l != null && l.sitio.agua ? t == Viaje.barco : t != Viaje.barco)
              Padding(padding: const EdgeInsets.only(bottom: 6), child: Boton(t.nombre, a.puedeViaje(t, agua: t == Viaje.barco) ? () {
                toque();
                viaje = t;
                pinta();
              } : null, key: ValueKey('viaje_${t.name}'), fuerte: viaje == t, sub: a.enViaje(t) != null ? 'Está fuera' : t == Viaje.barco && !a.puedeViaje(t, agua: true) ? 'Hace falta descubrir las redes, que traen un bote' : 'Cada persona carga ${t.carga.round()}')),
          Text(voy ? 'Quién va contigo: ${van.length} de 5' : 'Quién va: ${van.length} de 6', style: ax(Letra.boton)),
          for (final p in a.disponibles)
            Semantics(
              selected: van.contains(p),
              button: true,
              child: InkWell(
                key: ValueKey('va${p.id}'),
                onTap: () {
                  toque();
                  if (!van.remove(p) && van.length < (voy ? 5 : 6)) van.add(p);
                  pinta();
                },
                child: Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: van.contains(p) ? _hoja(Tono.crema) : null,
                  child: Row(children: [
                    _sello(p, 38, papel2),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${p.nombre}, ${_oficio(p)}', style: ax(Letra.texto)),
                        if (a.quiereIr(p)) Text(p.rasgos.map((r) => r.nombre).join(', '), style: ax(Letra.nota, color: pizarra)) else Text('No quiere ir', style: ax(Letra.nota, color: rojoA)),
                      ]),
                    ),
                    Container(width: 28, height: 28, alignment: Alignment.center, decoration: _hoja(van.contains(p) ? salvia : Colors.white, borde: van.contains(p) ? null : Tono.linea), child: van.contains(p) ? const Icono('i_hecho', 20) : null),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 10),
          if (voy) ...[
            Text('Quién se queda al mando', style: ax(Letra.boton)),
            Text('Decidirá a su manera. Elige a alguien de fiar.', style: ax(Letra.texto)),
            for (final p in quedan)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Boton(p.nombre, () {
                  toque();
                  manda = p.id;
                  pinta();
                }, key: ValueKey('manda${p.id}'), fuerte: manda == p.id, sub: '${a.lazo(p).nombre}. Carácter: ${p.rasgos.map((r) => r.nombre.toLowerCase()).join(' y ')}', dibujo: _sello(p, 38)),
              ),
            const SizedBox(height: 10),
          ],
          if (n > 0) Text('Son $dias días y ${a.provisiones(n, lugar).round()} raciones. ${voy ? 'Lo que pase allí depende de ti' : 'Peligro: ${mision == Mision.saquear ? 'depende de cuántos sean' : _peligro(a.riesgo(lugar, gente))}'}.', style: ax(Letra.texto)),
          const SizedBox(height: 6),
          Boton(voy ? 'Salir' : 'Que salgan', pega == null ? () {
            a.manda(lugar, aldea, mision, viaje, gente, vas: voy, suplente: manda);
            if (voy) return Navigator.pop(x);
            dicho = a.cronica.last.$2;
            van.clear();
            lugar = aldea = -1;
            toque();
            pinta();
          } : null, key: const ValueKey('sale'), sub: pega),
        ], viva: true),
      const SizedBox(height: 14),
      Text('Otras aldeas', style: ax(Letra.titulo, color: _naranja)),
      for (final (i, v) in a.vecinas.indexed)
        InkWell(
          key: ValueKey('vecina$i'),
          onTap: v.conocida && !v.caida ? () => elige(-1, i) : null,
          child: _fila(!v.conocida ? 'm_nose' : v.caida ? 'm_caida' : 'm_aldea', v.conocida ? v.nombre : 'Hay humo de chimeneas', !v.conocida ? 'Todavía no sabéis quiénes son' : v.caida ? 'Ya no queda nadie' : '${v.gobierno.o.nombre}. ${_trato(v.trato)}'),
        ),
      const SizedBox(height: 14),
      Text('Sitios', style: ax(Letra.titulo, color: _naranja)),
      for (final (i, l) in a.lugares.indexed)
        InkWell(key: ValueKey('lugar$i'), onTap: () => elige(i, -1), child: _fila('m_${l.sitio.name}', l.sitio.nombre, l.queda < .3 ? 'Casi vacío' : '${l.sitio.texto}. ${l.sitio.dias == 1 ? 'Un día' : '${l.sitio.dias} días'} de ida')),
    ];
  }, icono: 'i_mundo', color: salvia);
}

/// Mandar gente o ponerte tú las botas.
Widget _voy(bool voy, bool puedes, void Function(bool) f) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        for (final (k, t, x) in [('mandas', 'Mandar gente', false), ('voy', 'Ir en persona', true)])
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: x ? 6 : 0),
              child: Tecla(
                key: ValueKey(k),
                elegida: voy == x,
                color: voy == x ? salvia : Colors.white,
                relleno: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                alTocar: x && !puedes
                    ? null
                    : () {
                        toque();
                        f(x);
                      },
                child: Center(heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: ax(Letra.boton)))),
              ),
            ),
          ),
      ]),
    );

Widget _fila(String dibujo, String t, String s) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        _lamina(Icono(dibujo, 48), lado: 58, fondo: papel2),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: ax(Letra.boton)), Text(s, style: ax(Letra.texto, color: pizarra))])),
      ]),
    );

/// Las cuatro puertas, y qué máquina guarda cada una.
Widget _maquinas(Aldea a, VoidCallback pinta) => _Pliego('maquinas', 'Máquinas en las puertas', !Maquina.values.any(a.conoce) ? 'Todavía no sabéis hacerlas' : a.maquinas.values.isEmpty ? 'Ninguna montada' : '${a.maquinas.length} de ${a.puestos.length} montadas', dibujo: const Icono('i_oficio', 28), [
      Text('Cada máquina la maneja alguien de Guardia. ${a.artilleros == 0 ? 'Ahora no hay nadie que pueda.' : 'Ahora podéis manejar ${min(a.artilleros, a.puestos.length)}.'}', style: ax(Letra.texto)),
      if (!Maquina.values.any(a.conoce)) Text('Todavía no sabéis hacer ninguna. Investigad en Defensa: hachas, troncos dobles, ballestas o pólvora.', key: const ValueKey('sin_maquinas'), style: ax(Letra.texto, color: pizarra)),
      if (Maquina.values.any(a.conoce))
        for (var k = 0; k < a.puestos.length; k++)
          _caja([
            Row(children: [
              Expanded(child: Text('Puerta ${const ['norte', 'sur', 'oeste', 'este'][k]}: ${a.maquinas[k]?.nombre.toLowerCase() ?? 'nada'}', style: ax(Letra.boton))),
              if (a.maquinas[k] != null) const Icono('i_oficio', 34),
            ]),
            for (final m in Maquina.values)
              if (a.conoce(m) && a.maquinas[k] != m)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Boton('Montar ${m.nombre.toLowerCase()}', a.puedeMontar(m, k) ? () {
                    toque('martillo');
                    a.monta(m, k);
                    pinta();
                  } : null, key: ValueKey('monta_${m.name}$k'), fuerte: false, sub: '${m.texto}. ${m.madera} de madera${m.hierro > 0 ? ' y ${m.hierro} de hierro' : ''}'),
                ),
          ]),
    ]);
