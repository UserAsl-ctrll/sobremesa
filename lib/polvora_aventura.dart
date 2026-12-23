part of 'polvora.dart';

// La aventura: el mapa, lo que se cuenta, lo que se elige y los combates. Las reglas están en `polvora_viaje.dart`.

/// Quién es cada cual, para dibujarlo. Lo que lleva puesto está en `adornos`.
const _reparto = <String, (Ficha, int)>{
  'Ramona': (Ficha.torre, 0), 'Curro': (Ficha.peon, 0), 'Pipo': (Ficha.peon, 0), 'Lola': (Ficha.caballo, 0), 'Fermín': (Ficha.alfil, 0), 'Rosario': (Ficha.torre, 0), 'Bala': (Ficha.alfil, 0), 'Tuerca': (Ficha.rey, 0), //
  'Los Mellizos': (Ficha.caballo, 1), 'La Tuerta': (Ficha.alfil, 1), 'El Tren': (Ficha.torre, 1), 'La Viuda': (Ficha.dama, 1), 'Los Dos Reyes': (Ficha.rey, 1),
};

class _Personaje extends StatelessWidget {
  const _Personaje(this.pieza, this.nombre, this.lado);
  _Personaje.de(String quien, double lado) : this(codigo(_reparto[quien]!.$2, _reparto[quien]!.$1), quien, lado);
  _Personaje.pieza(Pistolero x, double lado) : this(x.codigoDe(0), x.nombre, lado);
  final int pieza;
  final String nombre;
  final double lado;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: RawImage(image: Estampas.pieza(aspectoDe(pieza), nombre: nombre), width: lado, height: lado, fit: BoxFit.contain, filterQuality: FilterQuality.none));
}

/// Una jugada de muestra para cada cosa nueva: se ve antes de leerla.
Proeza? _muestra(Parte x) {
  final (List<String> filas, int de, int a) = switch (x) {
    Parte.barriles => (const ['.pp.', '.*p.', '....', '.T..'], 13, 5),
    Parte.suelo => (const ['p..P', '....', '....', '...T'], 15, 11),
    Parte.cosas => (const ['.p..', '....', '.P..', '....'], 9, 5),
    Parte.armas => (const ['.p..', '..p.', '....', '.T..'], 13, 1),
    Parte.almas => (const ['c...', '....', '....', 'T..p'], 12, 0),
    Parte.poderes => (const ['.p.p', '.p..', '.p..', '.T..'], poder + 13, 1),
    Parte.forja => (const ['..p.', '....', '....', 'P...'], forja + Receta.values.indexWhere((r) => r.crea == Ficha.caballo), 13),
    Parte.maquina => (const ['.p..', '....', '....', '.C..'], 13, 4),
    _ => (const <String>[], 0, 0),
  };
  if (filas.isEmpty) return null;
  final a0 = Arena.dibujada(filas, partes: 1 << x.index, mecha: x == Parte.suelo ? 1 : Arena.mechaLarga, carga: x == Parte.poderes ? Arena.cargaLlena : 0, m0: x == Parte.forja ? const [Resto.hueso, Resto.polvora, Resto.hueso] : const [], cosas: [if (x == Parte.cosas) cosaEn(5, Cosa.manzana), if (x == Parte.maquina) cosaEn(4, Cosa.ficha)]);
  if (x == Parte.armas) a0.tab[13] = conArma(a0.tab[13], Arma.bazuca);
  return a0.jugadas.contains((de, a)) ? Proeza(a0, (de, a), 0, '') : null;
}

const _dibujoParte = {Parte.barriles: 'barril', Parte.suelo: 'pozo', Parte.cosas: 'manzana', Parte.armas: 'bazuca', Parte.almas: 'relicario', Parte.poderes: 'bala', Parte.forja: 'yunque', Parte.maquina: 'ficha', Parte.leyes: 'redondo', Parte.gracia: 'navaja'};

class AventuraPantalla extends StatefulWidget {
  const AventuraPantalla({super.key, required this.memoria});
  final Memoria memoria;
  static const clave = 'polvora_viaje', combate = 'polvora_viaje_c';

  /// La aventura guardada, si se entiende.
  static Viaje? guardada(Memoria m) {
    if (m.aMedias(clave) case final s?) {
      try {
        return Viaje.deJson(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        m
          ..guarda(clave, null)
          ..guarda(combate, null);
      }
    }
    return null;
  }

  @override
  State<AventuraPantalla> createState() => _AventuraPantallaState();
}

class _AventuraPantallaState extends State<AventuraPantalla> {
  Memoria get m => widget.memoria;
  late Viaje v = AventuraPantalla.guardada(m) ?? Viaje();
  Saldo? _saldo;

  /// Lo que se está contando, y qué viene después.
  (String, List<Linea>, String, VoidCallback)? _cuenta;
  bool _presentado = false;

  @override
  void initState() {
    super.initState();
    if (!v.marcas.contains('prologo')) {
      _cuenta = ('La Caja', prologo, 'Salir de aquí', () => v.marcas.add('prologo'));
    }
    _guarda();
  }

  void _guarda() => m.guarda(AventuraPantalla.clave, jsonEncode(v.aJson()));
  void _haz(VoidCallback f, [String s = 'paso']) {
    toque(s);
    setState(() {
      f();
      _guarda();
    });
  }

  void _elige(int i) => _haz(() {
        v.elegida = i;
        _presentado = false;
      }, 'palanca');

  Future<void> _pelea() async {
    toque('palanca');
    Partida? p;
    if (m.aMedias(AventuraPantalla.combate) case final s?) {
      try {
        p = Partida.deJson(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        m.guarda(AventuraPantalla.combate, null);
      }
    }
    if (p?.combate?.nombre != v.parada!.nombre) p = null;
    final q = p ?? v.partida(v.parada!);
    final fin = await Navigator.push<Partida>(context, MaterialPageRoute(builder: (_) => PolvoraJuego(partida: q, memoria: m, clave: AventuraPantalla.combate)));
    Sonido.musica('musica');
    if (fin == null || !mounted) return;
    setState(() {
      _saldo = v.acaba(fin);
      _guarda();
    });
    toque(_saldo!.gana ? 'ganas' : 'mala');
  }

  /// Se cierra la parada y se vuelve al mapa.
  void _sigue() {
    v.sigue();
    _presentado = false;
  }

  void _trasSaldo() => _haz(() {
        final s = _saldo!, p = v.parada!;
        _saldo = null;
        if (s.gana && p.despues.isNotEmpty) _cuenta = (p.nombre, v.habla(p.despues), 'Seguir', () {});
      });

  void _cobra({Cartucho? c, bool gente = false, bool libre = false}) => _haz(() {
        v.cobra(cartucho: c, gente: gente, libre: libre);
        _sigue();
      }, 'moneda8');

  void _otraVuelta() => _haz(() {
        v = Viaje.otra(v);
        _saldo = null;
        _cuenta = ('La Caja', prologo, 'Salir de aquí', () => v.marcas.add('prologo'));
        m.guarda(AventuraPantalla.combate, null);
      }, 'palanca');

  @override
  Widget build(BuildContext context) {
    final c = v.capitulo, p = v.parada;
    final Widget cuerpo;
    if (_cuenta case (final t, final l, final boton, final despues)?) {
      cuerpo = _Dialogo(key: ValueKey('$t${l.length}$boton'), lugar: c.lugar, banda: v.banda, lineas: l, boton: boton, alAcabar: () => _haz(() {
        _cuenta = null;
        despues();
      }));
    } else if (_saldo case final s?) {
      cuerpo = _Resultado(s, p!.nombre, v, _trasSaldo);
    } else if (v.sube case final x?) {
      cuerpo = _Sube(x, v.opcionesDe(x), (r) => _haz(() => v.aprende(x, r), 'crece'));
    } else if (v.premio > 0) {
      cuerpo = _Premio(v, _cobra);
    } else if (v.acabado) {
      cuerpo = v.final_ < 0
          ? _Elige('El trono está vacío', 'Trescientas partidas para llegar hasta aquí. ¿Y ahora?', [for (final (i, f) in finales.indexed) if (i < 2 || _hallados(m).length >= _paraMapa) (f.$1, f.$2, () => _haz(() {
              v.final_ = i;
              _cuenta = (f.$1, v.habla(f.$3), 'Fin', () {});
            }, 'campana'))])
          : _Epilogo(v, _otraVuelta);
    } else if (p == null) {
      cuerpo = _Mapa(v, _elige);
    } else if (!_presentado) {
      cuerpo = _Dialogo(key: ValueKey(p.nombre), lugar: c.lugar, banda: v.banda, lineas: v.habla(p.lineas, en: p), boton: 'Seguir', alAcabar: () => _haz(() => _presentado = true));
    } else if (p.pelea) {
      cuerpo = _Antes(p, v, m.aMedias(AventuraPantalla.combate) != null, _pelea, () => _haz(() => v.apuesta = !v.apuesta, 'moneda8'));
    } else if (p.tipo == Tipo.tienda) {
      cuerpo = _Trastienda(v, (g) => _haz(() => _cuenta = ('La trastienda', [('', v.compra(g))], 'Seguir', () {}), 'moneda8'), () => _haz(_sigue));
    } else {
      cuerpo = _Elige(p.nombre, '', [for (final o in p.opciones) (o.t, o.sub, () => _haz(() {
        final t = o.hace(v);
        _sigue();
        _cuenta = (p.nombre, [('', t)], 'Seguir', () {});
      }, 'palanca'))]);
    }
    return _Marco(
      titulo: v.acabado ? 'Fin' : '${v.vuelta > 0 ? 'Vuelta ${v.vuelta + 1}' : 'Capítulo ${v.cap + 1}'} · ${c.nombre}',
      lugar: c.lugar,
      partes: v.partes,
      extra: Semantics(label: '${v.monedas} monedas', excludeSemantics: true, child: Row(children: [const Estampa('moneda', 24), Text('${v.monedas}', style: px(18, color: oro))])),
      child: cuerpo,
    );
  }
}

/// Una pantalla con algo que se desplaza y los botones siempre abajo.
class _Hoja extends StatelessWidget {
  const _Hoja({required this.hijos, required this.botones});
  final List<Widget> hijos, botones;
  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(child: LayoutBuilder(builder: (_, k) => SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 12), child: ConstrainedBox(constraints: BoxConstraints(minHeight: max(0, k.maxHeight - 18)), child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: hijos))))),
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, b) in botones.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 8), child: b)])),
      ]);
}

Widget _titular(String t, [Color c = oro]) => Text(t, textAlign: TextAlign.center, style: px(30, color: c));

/// Lo que se cuenta: quien habla, en grande, y una frase cada vez. Se toca en cualquier sitio para seguir.
class _Dialogo extends StatefulWidget {
  const _Dialogo({super.key, required this.lugar, required this.banda, required this.lineas, required this.boton, required this.alAcabar});
  final int lugar;
  final List<Pistolero> banda;
  final List<Linea> lineas;
  final String boton;
  final VoidCallback alAcabar;
  @override
  State<_Dialogo> createState() => _DialogoState();
}

class _DialogoState extends State<_Dialogo> {
  int n = 0;
  @override
  Widget build(BuildContext context) {
    if (widget.lineas.isEmpty) return _Hoja(hijos: const [], botones: [BotonPixel(widget.boton, widget.alAcabar, key: const ValueKey('sigue'))]);
    final (quien, t) = widget.lineas[n];
    final ultima = n == widget.lineas.length - 1, malo = _reparto[quien]?.$2 == 1;
    void sigue() {
      if (ultima) return widget.alAcabar();
      toque('paso');
      setState(() => n++);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: sigue,
      child: Column(children: [
        Expanded(
          child: Stack(fit: StackFit.expand, children: [
            Align(alignment: Alignment.topCenter, child: SizedBox(height: 150, child: Galeria(lugar: widget.lugar, quieta: PolvoraJuego.quieto))),
            // Cuando nadie habla, la banda escucha.
            if (quien.isEmpty)
              Align(
                alignment: Alignment.bottomCenter,
                child: FittedBox(fit: BoxFit.scaleDown, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [for (final x in widget.banda) _Personaje.pieza(x, x.f == Ficha.peon ? 76 : 92)])),
              ),
            if (quien.isNotEmpty)
              Align(
                alignment: Alignment(malo ? .5 : -.5, 1),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('$quien$n'),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  builder: (_, k, w) => Transform.translate(offset: Offset((malo ? 60 : -60) * (1 - k), 0), child: Opacity(opacity: k.clamp(0, 1), child: w)),
                  child: FittedBox(fit: BoxFit.scaleDown, child: _Personaje.de(quien, 230)),
                ),
              ),
          ]),
        ),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 132),
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(color: noche, border: Border.all(color: quien.isEmpty ? borde : (malo ? sangre : oro), width: 3)),
          child: Semantics(
            liveRegion: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (quien.isNotEmpty) Text(quien, style: px(18, color: malo ? sangre : oro)),
              Text(t, style: px(22, color: quien.isEmpty ? cian : hueso)),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(children: [
            Expanded(child: Row(children: [for (var i = 0; i < widget.lineas.length; i++) Container(width: 10, height: 10, margin: const EdgeInsets.only(right: 6), color: i <= n ? oro : borde)])),
            SizedBox(width: 170, child: BotonPixel(ultima ? widget.boton : 'Sigue', sigue, key: const ValueKey('sigue'))),
          ]),
        ),
      ]),
    );
  }
}

const _dibujoTipo = {Tipo.pelea: 'navaja', Tipo.jefe: 'calavera', Tipo.encuentro: 'reclutas', Tipo.hoguera: 'piromano', Tipo.tienda: 'moneda'};
const _nombreTipo = {Tipo.pelea: 'Combate', Tipo.jefe: 'Jefe', Tipo.encuentro: 'Encuentro', Tipo.hoguera: 'Hoguera', Tipo.tienda: 'Tienda'};

/// El camino del capítulo, con la banda en su sitio. Lo que falta se intuye, pero no se cuenta.
class _Mapa extends StatelessWidget {
  const _Mapa(this.v, this.alElegir);
  final Viaje v;
  final void Function(int) alElegir;
  @override
  Widget build(BuildContext context) {
    final c = v.capitulo, l = v.opciones;
    return Column(children: [
      SizedBox(height: MediaQuery.sizeOf(context).height < 640 ? 70 : 120, width: double.infinity, child: Galeria(lugar: c.lugar, quieta: PolvoraJuego.quieto)),
      Expanded(
        child: LayoutBuilder(builder: (_, k) {
          final alto = max(k.maxHeight, c.pasos.length * 64.0 + 30);
          return SingleChildScrollView(
            reverse: true,
            child: SizedBox(
              height: alto,
              width: k.maxWidth,
              child: CustomPaint(painter: _Senda(v), child: Semantics(label: 'Camino: vas por el paso ${v.paso + 1} de ${c.pasos.length}')),
            ),
          );
        }),
      ),
      _Tropa(v),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (l.length > 1) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('El camino se parte. Solo podéis ir por un lado.', textAlign: TextAlign.center, style: px(16, color: cian))),
          Row(children: [
            for (final (i, p) in l.indexed)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                  child: Semantics(
                    button: true,
                    label: '${_nombreTipo[p.tipo]}: ${p.nombre}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: ValueKey('parada$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => alElegir(i),
                      child: _Caja(
                        borde: p.tipo == Tipo.jefe ? sangre : oro,
                        margen: 8,
                        child: Row(children: [
                          Estampa(_dibujoTipo[p.tipo]!, 34),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_nombreTipo[p.tipo]!, style: px(14, color: p.tipo == Tipo.jefe ? sangre : cian)),
                              FittedBox(fit: BoxFit.scaleDown, child: Text(p.nombre, style: px(19, color: oro))),
                              if (l.length > 1) FittedBox(fit: BoxFit.scaleDown, child: Text(p.dura ? 'Más duro. Paga más' : const {Tipo.hoguera: 'Curar o entrenar', Tipo.tienda: 'Gastar monedas', Tipo.encuentro: 'Alguien nuevo'}[p.tipo] ?? '', style: px(14))),
                            ]),
                          ),
                          if (l.length == 1) Text('Vamos', style: px(20)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    ]);
  }
}

class _Senda extends CustomPainter {
  _Senda(this.v);
  final Viaje v;
  @override
  void paint(Canvas c, Size z) {
    final l = lugares[v.capitulo.lugar], q = Paint()..isAntiAlias = false, n = v.capitulo.pasos.length, alto = (z.height - 30) / n;
    // De abajo arriba, haciendo eses.
    Offset en(num i) => Offset(z.width * (.5 + .27 * sin(i * 1.9 + v.cap)), z.height - 15 - alto * (i + .5));
    for (var i = 0; i < n - 1; i++) {
      final a = en(i), b = en(i + 1), pasos = ((b - a).distance / 13).floor();
      for (var k = 1; k < pasos; k++) {
        final o = Offset.lerp(a, b, k / pasos)!;
        c.drawRect(Rect.fromCenter(center: o, width: 7, height: 5), q..color = i < v.paso ? oro : l.losa2.withValues(alpha: .55));
      }
    }
    for (var i = 0; i < n; i++) {
      final o = en(i), hecho = i < v.paso, aqui = i == v.paso, jefe = v.capitulo.pasos[i].first.tipo == Tipo.jefe, lado = aqui ? 50.0 : (jefe ? 46.0 : 38.0), r = Rect.fromCenter(center: o, width: lado, height: lado);
      c.drawRect(r.inflate(4).shift(const Offset(0, 4)), q..color = noche.withValues(alpha: .6));
      c.drawRect(r.inflate(4), q..color = noche);
      c.drawRect(r.inflate(1), q..color = hecho ? oro : (aqui ? hueso : (jefe ? sangre : l.losa2)));
      c.drawRect(r.deflate(3), q..color = hecho ? const Color(0xFFDDA24A) : l.canto);
      final que = v.capitulo.pasos[i];
      if (hecho) {
        for (final (x, y) in const [(-6.0, 0.0), (-3.0, 3.0), (0.0, 0.0), (3.0, -3.0), (6.0, -6.0)]) {
          c.drawRect(Rect.fromCenter(center: o + Offset(x, y), width: 5, height: 5), q..color = noche);
        }
      } else if (aqui) {
        Estampas.pon(c, Estampas.pieza(codigo(0, Ficha.torre), nombre: 'Ramona'), Rect.fromCenter(center: o - const Offset(0, 14), width: 62, height: 72));
      } else {
        Estampas.pon(c, Estampas.de(que.length > 1 ? 'botas' : _dibujoTipo[que.first.tipo]!), r.deflate(7));
      }
    }
  }

  @override
  bool shouldRepaint(_Senda o) => true;
}

/// La banda en una tira. Se toca a alguien y se lee quién es.
class _Tropa extends StatelessWidget {
  const _Tropa(this.v);
  final Viaje v;
  @override
  Widget build(BuildContext context) => Container(
        height: 78,
        color: noche.withValues(alpha: .6),
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          children: [
            for (final x in v.banda)
              Semantics(
                button: true,
                label: '${x.nombre}, ${x.f.nombre.toLowerCase()}',
                excludeSemantics: true,
                child: GestureDetector(
                  key: ValueKey('ficha${x.id}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _hoja(context, x.nombre, [_Ficha(x)]),
                  child: SizedBox(
                    width: 62,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Stack(clipBehavior: Clip.none, children: [
                        _Personaje.pieza(x, 48),
                        if (x.cicatriz > 0) const Positioned(right: -4, top: 0, child: _Tirita(18)),
                        if (x.rasgos.isNotEmpty) Positioned(left: -4, top: 0, child: Column(children: [for (final _ in x.rasgos) Container(width: 9, height: 4, margin: const EdgeInsets.only(bottom: 2), color: oro)])),
                      ]),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(x.nombre, style: px(14))),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Una herida que aún no ha cerrado.
class _Tirita extends StatelessWidget {
  const _Tirita(this.lado);
  final double lado;
  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -.6,
        child: Container(width: lado, height: lado * .5, decoration: BoxDecoration(color: const Color(0xFFFFB98A), border: Border.all(color: noche, width: 2)), alignment: Alignment.center, child: Container(width: lado * .25, height: lado * .2, color: sangre)),
      );
}

class _Ficha extends StatelessWidget {
  const _Ficha(this.x);
  final Pistolero x;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _Personaje.pieza(x, 96),
            const SizedBox(width: 14),
            Expanded(child: Text('${x.f.nombre}, nivel ${x.rasgos.length + 1}\n${x.bajas == 0 ? 'Sin bajas todavía' : _cuantas(x.bajas)}', style: px(20))),
          ]),
          for (final g in x.rasgos) Padding(padding: const EdgeInsets.only(top: 10), child: Text.rich(TextSpan(children: [TextSpan(text: '${g.nombre}. ', style: px(18, color: oro)), TextSpan(text: '${g.texto}.', style: px(17))]))),
          if (x.cicatriz > 0) Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [const _Tirita(30), const SizedBox(width: 10), Expanded(child: Text(x.nombre == 'Ramona' ? 'Tiene una cicatriz, pero esta torre no se cae.' : 'Tiene una cicatriz. Si vuelve a caer sin curarse, no vuelve.', style: px(17, color: cian)))])),
        ]),
      );
}

/// Antes de pelear: quién espera y, si estrena algo, verlo en marcha.
class _Antes extends StatelessWidget {
  const _Antes(this.p, this.v, this.empezado, this.alPelear, this.alApostar);
  final Parada p;
  final Viaje v;
  final bool empezado;
  final VoidCallback alPelear, alApostar;
  @override
  Widget build(BuildContext context) {
    final x = v.vuelta > 0 ? null : p.nueva, m = x == null || v.intentos > 0 ? null : _muestra(x), c = v.combate(p);
    return _Hoja(hijos: [
      if (x != null && v.intentos == 0) ...[
        Text('NUEVO', textAlign: TextAlign.center, style: px(18, color: cian)),
        _titular(x.nombre),
        const SizedBox(height: 8),
        if (m != null) _Repeticion(m, (_) => '', repite: true, alto: v.visita != null || v.encargo != null ? 160 : 250) else Center(child: Estampa(_dibujoParte[x]!, 110)),
        const SizedBox(height: 8),
        Text('${p.ley != null ? '${p.ley!.nombre}. ${p.ley!.texto}' : x.texto}.', textAlign: TextAlign.center, style: px(20)),
      ] else ...[
        _titular(p.nombre, p.tipo == Tipo.jefe ? sangre : oro),
        const SizedBox(height: 6),
        if (v.hecho == 0) Text('Deja al rival sin nadie en pie. Se come como en el ajedrez, pero a cuchillo.', textAlign: TextAlign.center, style: px(20)) else Text('«${p.frase}»', textAlign: TextAlign.center, style: px(20)),
      ],
      if (v.vuelta > 0 && c.ley != null) Padding(padding: const EdgeInsets.only(top: 10), child: _Caja(borde: cian, child: Row(children: [Estampa(c.ley!.name, 40), const SizedBox(width: 10), Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: '${c.ley!.nombre}. ', style: px(18, color: cian)), TextSpan(text: '${c.ley!.texto}.', style: px(17))])))]))),
      const SizedBox(height: 16),
      _Bandos(c.ejercito, v.banda),
      if (v.visita case final q?)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: _Caja(
            borde: q.amiga ? oro : sangre,
            child: Row(children: [
              Estampa(q.quien.f.name, 48, bando: q.amiga ? 0 : 1),
              const SizedBox(width: 10),
              Expanded(child: Text(q.amiga ? '${q.quien.nombre} viene a echar una mano. En «${q.donde}» le dejasteis volver a casa.' : '${q.quien.nombre} ha vuelto, y con chaleco. En «${q.donde}» le hicisteis pagar.', style: px(18))),
            ]),
          ),
        ),
      if (v.hecho > 0) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Cómo juegan: ${v.talante(c).toLowerCase()}.', textAlign: TextAlign.center, style: px(17, color: cian))),
      if (v.encargo case final r? when !empezado)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            button: true,
            selected: v.apuesta,
            child: GestureDetector(
              key: const ValueKey('apuesta'),
              behavior: HitTestBehavior.opaque,
              onTap: v.monedas >= Viaje.pone ? alApostar : null,
              child: _Caja(
                borde: v.apuesta ? oro : borde,
                child: Row(children: [
                  Estampa(v.apuesta ? 'moneda' : 'ficha', 44),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(v.apuesta ? 'Apuesta hecha' : 'Tuerca apuesta a que no', style: px(18, color: v.apuesta ? oro : hueso)),
                      Text('${r.texto}. ${v.monedas < Viaje.pone ? 'Hacen falta ${Viaje.pone} monedas.' : 'Pones ${Viaje.pone} y te llevas ${Viaje.cobra3}.'}', style: px(16)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      if (v.intentos > 0) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Ya os conocéis: esta vez vienen con menos fuerza.', textAlign: TextAlign.center, style: px(17, color: cian))),
    ], botones: [BotonPixel(empezado ? 'Seguir el combate' : '¡A por ellos!', alPelear, key: const ValueKey('pelea'), alto: 58, letra: 24)]);
  }
}

/// Los de enfrente y los tuyos, cara a cara.
class _Bandos extends StatelessWidget {
  const _Bandos(this.ellos, this.yo);
  final List<Pistolero> ellos, yo;
  @override
  Widget build(BuildContext context) => _Caja(
        child: Column(children: [
          Wrap(alignment: WrapAlignment.center, children: [for (final x in ellos) _Personaje(aspectoDe(x.codigoDe(1)), x.nombre, 38)]),
          Text('contra', style: px(16, color: gris)),
          Wrap(alignment: WrapAlignment.center, children: [for (final x in yo) _Personaje.pieza(x, 38)]),
        ]),
      );
}

class _Resultado extends StatelessWidget {
  const _Resultado(this.s, this.donde, this.v, this.sigue);
  final Saldo s;
  final String donde;
  final Viaje v;
  final VoidCallback sigue;
  @override
  Widget build(BuildContext context) {
    Widget gente(String t, List<Pistolero> l, Color c, [bool lapida = false]) => l.isEmpty
        ? const SizedBox()
        : Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(children: [
              Text(t, textAlign: TextAlign.center, style: px(18, color: c)),
              const SizedBox(height: 6),
              Wrap(alignment: WrapAlignment.center, spacing: 12, children: [for (final x in l) Column(children: [lapida ? const Estampa('lapida', 60) : _Personaje.pieza(x, 60), Text(x.nombre, style: px(17))])]),
            ]),
          );
    if (!s.gana) {
      return _Hoja(hijos: [
        const Center(child: Estampa('lapida', 110)),
        const SizedBox(height: 10),
        _titular('Esta vez no', sangre),
        const SizedBox(height: 8),
        if (s.apuesta == false) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('Y Tuerca se queda con vuestras ${Viaje.pone} monedas.', textAlign: TextAlign.center, style: px(18, color: cian))),
        Text('Os arrastráis fuera, os curáis y volvéis. Nadie se ha quedado por el camino, y ellos también están más cansados.', textAlign: TextAlign.center, style: px(19)),
      ], botones: [BotonPixel('Volver a intentarlo', sigue, key: const ValueKey('sigue'), alto: 58, letra: 22)]);
    }
    return _Hoja(hijos: [
      _titular('¡Ganado!'),
      Text(donde, textAlign: TextAlign.center, style: px(19, color: cian)),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Estampa('moneda', 40), Text(' +${s.monedas}', style: px(28, color: oro))]),
      if (s.heridos.isEmpty && s.muertos.isEmpty) ...[const SizedBox(height: 14), Wrap(alignment: WrapAlignment.center, children: [for (final x in v.banda) _Personaje.pieza(x, 60)])],
      if (s.heridos.isEmpty && s.muertos.isEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Text('Sin un rasguño. Os van a tener miedo.', textAlign: TextAlign.center, style: px(19))),
      if (s.apuesta case final b?) Padding(padding: const EdgeInsets.only(top: 12), child: Text(b ? 'Tuerca paga la apuesta: +${Viaje.cobra3 - Viaje.pone} monedas.' : 'Tuerca se queda con vuestras ${Viaje.pone} monedas.', textAlign: TextAlign.center, style: px(19, color: b ? oro : cian))),
      if (s.vuelve case final t?) Padding(padding: const EdgeInsets.only(top: 12), child: Text(t, textAlign: TextAlign.center, style: px(19))),
      gente('Se llevan una cicatriz', s.heridos, cian),
      gente('No vuelven', s.muertos, sangre, true),
      if (s.heridos.any((x) => x.nombre != 'Ramona')) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Una cicatriz se cura en una hoguera, con vendas o al acabar el capítulo. Con otra caída antes, no hay vuelta.', textAlign: TextAlign.center, style: px(16))),
    ], botones: [BotonPixel('Seguir', sigue, key: const ValueKey('sigue'), alto: 58, letra: 22)]);
  }
}

/// Alguien sube de nivel: dos caminos.
class _Sube extends StatelessWidget {
  const _Sube(this.x, this.l, this.elige);
  final Pistolero x;
  final List<Rasgo> l;
  final void Function(Rasgo) elige;
  @override
  Widget build(BuildContext context) => _Elige('¡${x.nombre} sube de nivel!', '${x.f.nombre}, ${x.bajas == 0 ? 'con muchas ganas' : _cuantas(x.bajas)}. ¿Qué aprende?', [for (final r in l) (r.nombre, r.texto, () => elige(r))], cara: _Personaje.pieza(x, 130));
}

/// Una pregunta con sus respuestas. Se sabe lo que pasa antes de elegir.
class _Elige extends StatelessWidget {
  const _Elige(this.t, this.sub, this.l, {this.cara});
  final String t, sub;
  final Widget? cara;
  final List<(String, String, VoidCallback)> l;
  @override
  Widget build(BuildContext context) => _Hoja(hijos: [
        if (cara case final w?) Center(child: w),
        _titular(t),
        if (sub.isNotEmpty) Text(sub, textAlign: TextAlign.center, style: px(19)),
        const SizedBox(height: 14),
        for (final (i, (a, b, f)) in l.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Semantics(
              button: true,
              child: GestureDetector(
                key: ValueKey('opcion$i'),
                behavior: HitTestBehavior.opaque,
                onTap: f,
                child: _Caja(borde: oro, margen: 14, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a, style: px(24, color: oro)), Text(b, style: px(18))])),
              ),
            ),
          ),
      ], botones: const []);
}

class _Premio extends StatelessWidget {
  const _Premio(this.v, this.cobra);
  final Viaje v;
  final void Function({Cartucho? c, bool gente, bool libre}) cobra;
  @override
  Widget build(BuildContext context) {
    if (v.premio == 2 && v.botin.isNotEmpty) {
      return _Hoja(hijos: [
        _titular('El botín del jefe'),
        Text('Un cartucho cambia las reglas a tu favor para el resto del viaje. Elige uno.', textAlign: TextAlign.center, style: px(18)),
        for (final c in v.botin)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(button: true, child: GestureDetector(key: ValueKey('premio_${c.name}'), behavior: HitTestBehavior.opaque, onTap: () => cobra(c: c), child: _Caja(borde: oro, margen: 12, child: _Linea(c)))),
          ),
      ], botones: const []);
    }
    final f = v.prisionero, cabe = v.banda.length < Viaje.maxBanda;
    return _Elige(cabe ? 'Alguien quiere cambiar de bando' : 'La banda está completa', cabe ? 'Baja el cuchillo y os mira.' : 'No queda sitio para nadie más.', [
      if (cabe) ('Que se venga', '${f.nombre} para la banda', () => cobra(gente: true)),
      ('Que pague y se vaya', v.cuentas.length < 2 ? 'Tres monedas. No se le olvidará' : 'Tres monedas', () => cobra()),
      if (v.cuentas.length < 2) ('Que vuelva a casa', 'Sin pagar nada. Tampoco se le olvidará', () => cobra(libre: true)),
    ], cara: Estampa(cabe ? f.name : 'botin', 120, bando: 1));
  }
}

class _Trastienda extends StatelessWidget {
  const _Trastienda(this.v, this.compra, this.sale);
  final Viaje v;
  final void Function(Genero) compra;
  final VoidCallback sale;
  @override
  Widget build(BuildContext context) => _Hoja(hijos: [
        Center(child: _Personaje.de('Tuerca', 110)),
        _titular('La trastienda'),
        const SizedBox(height: 6),
        for (final (i, g) in v.genero.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _Caja(
              child: Row(children: [
                switch (g.$3) { final Ficha f => Estampa(f.name, 46), final Cartucho c => Estampa(c.name, 40), _ => const _Tirita(40) },
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(g.$1, style: px(20, color: oro)), Text(switch (g.$3) { final Ficha _ => 'Se une a la banda.', final Cartucho c => '${c.texto}.', _ => 'Quitan todas las cicatrices.' }, style: px(15))])),
                SizedBox(width: 84, child: BotonPixel('${g.$2}', g.$2 <= v.monedas ? () => compra(g) : null, key: ValueKey('compra$i'), moneda: true, alto: 48)),
              ]),
            ),
          ),
        if (v.genero.isEmpty) Text('Me has vaciado el local.', textAlign: TextAlign.center, style: px(19)),
      ], botones: [BotonPixel('Seguir camino', sale, key: const ValueKey('sigue'))]);
}

/// Qué fue de cada cual, y vuelta a empezar.
class _Epilogo extends StatelessWidget {
  const _Epilogo(this.v, this.otra);
  final Viaje v;
  final VoidCallback otra;

  /// La aventura entera, para contarla fuera del juego.
  String get historia => [
        'Mi banda en Pólvora: ${[for (final x in v.banda) x.nombre].join(', ')}.',
        ...v.cronica,
        if (v.caidos.isNotEmpty) 'No llegaron: ${[for (final x in v.caidos) x.nombre].join(', ')}.',
        'Al final: ${finales[v.final_].$1.toLowerCase()}. ${v.combates} combates, ${v.derrotas} ${v.derrotas == 1 ? 'derrota' : 'derrotas'}.',
      ].join('\n');
  @override
  Widget build(BuildContext context) => _Hoja(hijos: [
        _titular(finales[v.final_].$1),
        Text('${v.combates} combates, ${v.derrotas == 0 ? 'ninguna derrota' : v.derrotas == 1 ? 'una derrota' : '${v.derrotas} derrotas'}.', textAlign: TextAlign.center, style: px(18, color: cian)),
        const SizedBox(height: 10),
        for (final (i, x) in v.banda.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [_Personaje.pieza(x, 54), const SizedBox(width: 10), Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: '${x.nombre}. ', style: px(18, color: oro)), TextSpan(text: destinos[(i + v.semilla) % destinos.length], style: px(17))])))]),
          ),
        if (v.cronica.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('Lo que se cuenta de vosotros', textAlign: TextAlign.center, style: px(18, color: cian)),
          for (final t in v.cronica) Padding(padding: const EdgeInsets.only(top: 6), child: Text(t, style: px(17))),
          const SizedBox(height: 10),
          _Copiar('Copiar la historia', historia, color: borde),
        ],
        if (v.caidos.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('No llegaron', textAlign: TextAlign.center, style: px(18, color: cian)),
          const SizedBox(height: 6),
          Wrap(alignment: WrapAlignment.center, spacing: 10, children: [for (final x in v.caidos) Column(children: [const Estampa('lapida', 46), Text(x.nombre, style: px(15))])]),
        ],
      ], botones: [BotonPixel('Otra vuelta: todo abierto y una ley por combate', otra, key: const ValueKey('otra_vuelta')), BotonPixel('Salir', () => Navigator.maybePop(context), key: const ValueKey('salir'), color: violeta)]);
}

// ---------------------------------------------------------------- En el menú

extension on _PolvoraPantallaState {
  Future<void> _aventura() async {
    toque('palanca');
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AventuraPantalla(memoria: m)));
    Sonido.musica('musica');
    _refresca();
  }

  Widget _tarjetaAventura() {
    final v = AventuraPantalla.guardada(m), c = v?.capitulo;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        button: true,
        child: GestureDetector(
          key: const ValueKey('aventura'),
          onTap: _aventura,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: noche2, border: Border.all(color: oro, width: 4)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FittedBox(child: Row(children: [for (final q in const ['Curro', 'Ramona', 'Pipo']) _Personaje.de(q, q == 'Ramona' ? 96 : 76)])),
              const SizedBox(height: 6),
              Text('La aventura de la Caja', textAlign: TextAlign.center, style: px(26, color: oro)),
              Text(v == null ? 'Una banda, una fuga y dos reyes. Se aprende jugando.' : v.acabado ? 'Terminada. ¿Otra vuelta?' : 'Capítulo ${v.cap + 1}, ${c!.nombre}. ${v.banda.length} en la banda.', textAlign: TextAlign.center, style: px(17)),
              if (v != null) ...[
                const SizedBox(height: 8),
                Row(children: [for (var i = 0; i < Viaje.total; i++) Expanded(child: Container(height: 6, margin: const EdgeInsets.only(right: 2), color: i < v.hecho ? oro : borde))]),
              ],
              const SizedBox(height: 10),
              IgnorePointer(child: BotonPixel(v == null ? 'Empezar' : 'Seguir', () {}, alto: 54, letra: 23)),
            ]),
          ),
        ),
      ),
    );
  }

  static int _dia(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  Future<void> _hoy(Viaje v, int dia) async {
    toque('palanca');
    final (c, banda) = Viaje.reto(dia, v);
    final fin = await Navigator.push<Partida>(context, MaterialPageRoute(builder: (_) => PolvoraJuego(partida: Partida.suelta(c, banda, const [], semilla: dia), memoria: m, clave: 'polvora_hoy_c')));
    m.guarda('polvora_hoy_c', null);
    Sonido.musica('musica');
    if (fin?.arena.ganador == 0 && m.numero('polvora_hoy', 0) != dia) {
      m
        ..ponNumero('polvora_seguidos', m.numero('polvora_hoy', 0) == dia - 1 ? m.numero('polvora_seguidos', 0) + 1 : 1)
        ..ponNumero('polvora_hoy', dia);
      v.monedas += 4;
      m.guarda(AventuraPantalla.clave, jsonEncode(v.aJson()));
      Sonido.toca('gordo');
    }
    _refresca();
    if (fin?.arena.ganador != 0 || !mounted) return;
    final d = DateTime.now(), t = fin!.marcas.turnos, n = fin.arena.bajas[1];
    final caidas = n == 0 ? 'sin perder a nadie' : 'con ${_cuantas(n)}';
    await _hoja(context, 'Combate de hoy, ganado', [
      const SizedBox(height: 8),
      Text('En $t turnos y $caidas.', style: px(20)),
      Text('Quien haya llegado a «${v.capitulo.nombre}» tiene hoy este mismo combate.', style: px(17, color: cian)),
      const SizedBox(height: 14),
      _Copiar('Copiar para retar a alguien', 'Pólvora, combate del ${d.day}/${d.month} en ${v.capitulo.nombre}.\nLo he ganado en $t turnos y $caidas.\n${'🟨' * max(0, 7 - n)}${'⬛' * min(7, n)}\n¿Lo haces en menos?', color: cian),
    ]);
  }

  /// Lo descubierto. Aparece con el primer hallazgo.
  Widget _tarjetaAlbum() {
    final n = _hallados(m).length;
    if (n == 0) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        button: true,
        child: GestureDetector(
          key: const ValueKey('album'),
          onTap: () async {
            toque('papel');
            await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AlbumPantalla(memoria: m)));
          },
          child: _Caja(
            borde: violeta,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Hallazgos', style: px(22, color: hueso)), Text('$n de ${Hazana.values.length}. ${[for (final x in papeles) if (x.$1 <= n) x].isEmpty ? 'Hay cosas que nadie cuenta.' : 'Han aparecido papeles.'}', style: px(16))])),
              Estampa(_hallados(m).last.dibujo, 44),
            ]),
          ),
        ),
      ),
    );
  }

  /// Un combate distinto cada día, con una banda prestada. Aparece al salir de la Caja.
  Widget _tarjetaHoy() {
    final v = AventuraPantalla.guardada(m), dia = _dia(DateTime.now());
    if (v == null || v.cap == 0) return const SizedBox();
    final ganado = m.numero('polvora_hoy', 0) == dia, n = m.numero('polvora_hoy', 0) >= dia - 1 ? m.numero('polvora_seguidos', 0) : 0;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        button: true,
        child: GestureDetector(
          key: const ValueKey('hoy'),
          onTap: () => _hoy(v, dia),
          child: _Caja(
            borde: ganado ? oro : cian,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('El combate de hoy', style: px(22, color: cian)), Text(ganado ? 'Ganado. Mañana, otro. ${n == 1 ? 'Llevas un día' : 'Llevas $n días seguidos'}.' : 'Banda prestada y sorpresa. Cuatro monedas para tu aventura.${n > 0 ? ' Llevas $n.' : ''}', style: px(16))])),
              Estampa(ganado ? 'moneda' : 'relampago', 44),
            ]),
          ),
        ),
      ),
    );
  }
}
