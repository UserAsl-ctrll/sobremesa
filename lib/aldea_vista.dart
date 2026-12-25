part of 'aldea.dart';

/// Lo que hay encima del mapa mientras se mira la aldea: la franja del día, cuatro medidores y, solo cuando hace falta, un aviso.
/// El mapa es el mando: lo demás sale al tocar algo y se va al soltarlo.

// ---------------------------------------------------------------- La franja del día

/// El color del cielo a cada hora: noche, amanecer, día, atardecer y otra vez noche.
const _cielo = [(0.0, Color(0xFF27305A)), (5.5, Color(0xFF3C4478)), (7.0, Color(0xFFE59A7A)), (9.0, Color(0xFFBFDCEB)), (16.0, Color(0xFFC9DDE4)), (18.5, Color(0xFFF08A4A)), (20.5, Color(0xFF5A3F78)), (22.0, Color(0xFF27305A)), (24.0, Color(0xFF27305A))];
Color _colorDe(double h) {
  final k = _cielo.indexWhere((x) => x.$1 >= h).clamp(1, _cielo.length - 1);
  final (a, p) = _cielo[k - 1];
  final (b, q) = _cielo[k];
  return Color.lerp(p, q, ((h - a) / (b - a)).clamp(0, 1))!;
}

/// El día entero en una línea: por dónde va el sol y qué toca ahora.
class _Franja extends StatelessWidget {
  const _Franja(this.a);
  final Aldea a;
  @override
  Widget build(BuildContext context) {
    final h = a.hora, k = _colorDe(h), claro = k.computeLuminance() > .32, sol = h >= 6 && h < 20, t = sol ? (h - 6) / 14 : ((h + 4) % 24) / 10;
    final letra = ax(Letra.boton, color: claro ? tintaA : Colors.white).copyWith(shadows: [for (final o in const [Offset(1, 1), Offset(-1, -1), Offset(1, -1), Offset(-1, 1)]) Shadow(color: (claro ? Colors.white : tintaA).withValues(alpha: .55), offset: o, blurRadius: 2)]);
    return Semantics(
      label: '${a.ciclo > 1 ? 'Invierno ${a.ciclo}, día' : 'Día'} ${a.diaInv}, las ${h.floor()}',
      excludeSemantics: true,
      child: Container(
        key: const ValueKey('franja'),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: [_colorDe((h - 1.6).clamp(0, 24)), k, _colorDe((h + 1.6).clamp(0, 24))]),
          border: Border.all(color: tintaA, width: 2.5),
        ),
        child: Row(children: [
          Flexible(flex: 3, child: FittedBox(fit: BoxFit.scaleDown, child: Text('${a.ciclo > 1 ? '${a.ciclo}.º, ' : ''}día ${a.diaInv}'.replaceFirst('día', a.ciclo > 1 ? 'día' : 'Día'), style: letra))),
          const SizedBox(width: 8),
          // El camino del sol, y de noche el de la luna.
          Expanded(
            flex: 4,
            child: Stack(alignment: Alignment.center, children: [
              Container(height: 3, decoration: BoxDecoration(color: (claro ? tintaA : Colors.white).withValues(alpha: .35), borderRadius: BorderRadius.circular(2))),
              Align(alignment: Alignment(t.clamp(0, 1) * 2 - 1, 0), child: Icono(sol ? 'i_sol' : 'i_luna', 24)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Los medidores

/// Una necesidad de la aldea. Se ve lo llena que está, sin cifras. Al tocarla se sabe el resto y se puede poner por delante.
class _Medida {
  const _Medida(this.sector, this.icono, this.nombre, this.lleno, this.dice, this.explica);
  final Sector sector;
  final String icono, nombre;

  /// De 0 a 1. Por debajo de un cuarto, avisa.
  final double lleno;
  final String dice, explica;
  bool get mal => lleno < .26;
}

String _durante(double x) => x < .5 ? 'para unas horas' : x < 1 ? 'para menos de un día' : x < 2 ? 'para un día' : 'para ${x.floor()} días';

/// Las cuatro, de izquierda a derecha. Fuego, comida, techo y confianza: con eso se vive o se muere.
List<_Medida> _medidas(Aldea a) {
  final m = a.maderaVista / max(1, a.gastoMadera), d = a.comidaVista / max(1, a.gastoComida), sin = a.alRaso.length, n = max(1, a.gente.length);
  int en(Sector s) => a.enSector(s).length;
  String van(Sector s, String uno, String varios) => en(s) == 0 ? 'Ahora nadie se ocupa' : en(s) == 1 ? uno : '${en(s)} $varios';
  return [
    _Medida(Sector.calor, 'v_fuego', 'Fuego', (m / 8).clamp(0, 1), m <= 0 ? 'No queda leña' : 'Leña ${_durante(m)}', '${van(Sector.calor, 'Una persona sale', 'personas salen')} a talar. Toca el bosque para decir dónde.'),
    _Medida(Sector.comida, 'i_comida', 'Comida', (d / 8).clamp(0, 1), d <= 0 ? 'No queda comida' : 'Comida ${_durante(d)}', '${van(Sector.comida, 'Una persona caza', 'personas cazan')} y pesca${en(Sector.comida) > 1 ? 'n' : ''} para el resto.'),
    _Medida(Sector.obras, 'i_cama', 'Techo', a.gente.isEmpty ? 1 : 1 - sin / n, sin == 0 ? 'Todo el mundo tiene cama' : sin == 1 ? 'Una persona duerme al raso' : '$sin personas duermen al raso', '${van(Sector.obras, 'Una persona construye', 'personas construyen')}. Toca un solar libre para elegir qué y dónde.'),
    _Medida(Sector.cuidados, a.callan ? 'chisme' : a.apoyo >= 58 ? 'bien' : a.apoyo >= 40 ? 'cadena' : 'rayo', 'Confianza', a.apoyo / 100, a.callan ? 'Nadie te dice lo que piensa' : a.apoyo >= 70 ? 'Confían en ti' : a.apoyo >= 50 ? 'Confían en ti, de momento' : a.apoyo >= 35 ? 'Empiezan a dudar de ti' : 'Casi nadie te quiere al mando', '${van(Sector.cuidados, 'Una persona cuida', 'personas cuidan')} del resto. Toca a la gente y habla con ella.'),
  ];
}

class _Medidor extends StatelessWidget {
  const _Medidor(this.m, this.primero, this.elegido, this.alTocar);
  final _Medida m;
  final bool primero, elegido;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '${m.nombre}. ${m.dice}${primero ? '. Va primero' : ''}',
        child: GestureDetector(
          key: ValueKey('mide_${m.sector.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          child: SizedBox.square(
            dimension: 48,
            child: CustomPaint(
              painter: _AroPintor(m.lleno, m.mal, elegido),
              child: Stack(clipBehavior: Clip.none, children: [
                Center(child: Icono(m.icono, 24)),
                if (primero) const Positioned(right: -1, bottom: -1, child: _Flecha()),
              ]),
            ),
          ),
        ),
      );
}

/// Lo que va primero lleva una flecha hacia arriba.
class _Flecha extends StatelessWidget {
  const _Flecha();
  @override
  Widget build(BuildContext context) => Container(width: 18, height: 18, decoration: BoxDecoration(color: salvia, shape: BoxShape.circle, border: Border.all(color: tintaA, width: 2)), child: const Icon(Icons.keyboard_arrow_up_rounded, size: 14, color: tintaA));
}

/// Un disco oscuro con un aro que se vacía.
class _AroPintor extends CustomPainter {
  const _AroPintor(this.lleno, this.mal, this.elegido);
  final double lleno;
  final bool mal, elegido;
  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), r = s.shortestSide / 2 - 4, k = mal ? Tono.punto : lleno < .5 ? const Color(0xFFFFB23E) : const Color(0xFF8FCB7A);
    Paint p(Color q, double w) => Paint()
      ..color = q
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    c
      ..drawCircle(o, r + 2, Paint()..color = elegido ? const Color(0xFFFFFFFF) : mal ? const Color(0xF2FFC2AE) : const Color(0xF0F3E2BD))
      ..drawCircle(o, r, p(tintaA, 7))
      ..drawCircle(o, r, p(const Color(0xFF7A675B), 4));
    if (lleno > .01) c.drawArc(Rect.fromCircle(center: o, radius: r), -pi / 2, 2 * pi * lleno.clamp(0, 1), false, p(k, 4));
  }

  @override
  bool shouldRepaint(_AroPintor x) => x.lleno != lleno || x.mal != mal || x.elegido != elegido;
}

/// Lo que se cuenta al tocar un medidor, y la única decisión: que vaya primero.
Widget _barraMedida(Aldea a, _Medida m, {required VoidCallback alPoner, required VoidCallback alCuentas, required VoidCallback alCerrar}) {
  final va = a.prioridades.contains(m.sector);
  return _BarraDe('medida', m.dice, Icono(m.icono, 40), [
    Text(m.explica, style: ax(Letra.texto)),
    if (a.prisa(m.sector) > 4) Text(va ? 'Llevan ${a.prisa(m.sector)} días sin parar: rinden menos y te lo tienen en cuenta.' : 'Aún arrastran el cansancio de ir los primeros.', style: ax(Letra.texto, color: rojoA)),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: _granTecla('va_primero', va ? 'Que vaya como siempre' : 'Que vaya primero', alPoner, fuerte: !va)),
      const SizedBox(width: 8),
      _granTecla('cuentas', 'Cuentas', alCuentas, fuerte: false),
    ]),
  ], alCerrar);
}

// ---------------------------------------------------------------- El aviso

/// Algo que se puede hacer, en una línea. No tapa ni para nada: quien quiera lo toca.
class _Aviso extends StatelessWidget {
  const _Aviso(this.p, this.alTocar);
  final Paso p;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => _Entra(
        key: ValueKey('aviso_${p.id}'),
        child: Semantics(
          button: true,
          child: GestureDetector(
            key: const ValueKey('aviso'),
            onTap: alTocar,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              decoration: BoxDecoration(color: const Color(0xEBFAEFD2), borderRadius: BorderRadius.circular(24), border: Border.all(color: tintaA, width: 2.5)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icono(p.icono, 28),
                const SizedBox(width: 8),
                Flexible(child: Text(p.texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: ax(Letra.nota))),
                const Icon(Icons.chevron_right_rounded, size: 22, color: tintaA),
              ]),
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------- Construir y talar, sobre el mapa

/// Qué se levanta en el solar que has tocado. Al elegir, se ve sobre la nieve antes de decidir.
class _BarraSolar extends StatelessWidget {
  const _BarraSolar(this.a, this.solar, this.que, {required this.alElegir, required this.alPedir, required this.alCerrar});
  final Aldea a;
  final int solar;
  final Edificio? que;
  final void Function(Edificio) alElegir;
  final void Function(Proyecto) alPedir;
  final VoidCallback alCerrar;
  @override
  Widget build(BuildContext context) {
    final vistos = <Edificio>{}, l = [for (final p in a.proyectos) if (p.que != null && vistos.add(p.que!)) p], x = l.where((p) => p.que == que).firstOrNull, obra = a.casas.where((c) => c.enObra).firstOrNull;
    return _BarraDe('solar', x?.nombre ?? '¿Qué va aquí?', x == null ? const Icono('i_obra', 40) : _planoDe(x.que!, 1, 56), [
      if (l.isEmpty)
        Text('Ahora mismo no hace falta ningún edificio nuevo. Toca uno de los que tenéis para que crezca.', style: ax(Letra.texto))
      else
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: l.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, k) => Tecla(
              key: ValueKey('solar_${l[k].que!.name}'),
              elegida: l[k].que == que,
              color: l[k].que == que ? salvia : Tono.tabla,
              relleno: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              alTocar: () => alElegir(l[k].que!),
              child: SizedBox(width: 76, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icono(_iconoDe(l[k].que!, 1), 52), const SizedBox(height: 4), FittedBox(fit: BoxFit.scaleDown, child: Text(l[k].nombre, style: ax(Letra.nota)))])),
            ),
          ),
        ),
      if (x != null) ...[
        const SizedBox(height: 10),
        Text('${x.efecto}. ${a.porSitio(x.que!, solar)}.', style: ax(Letra.texto)),
        const SizedBox(height: 4),
        Text(
          a.alcanza(x)
              ? '${_cuesta(x)} ${Casa(x.que!, 0, x.obra).viajes} viajes al almacén.${obra == null ? '' : ' Empezará al acabar: ${(obra.futuro ?? obra.que).nombre.toLowerCase()}.'}'
              : a.loQueFalta(x),
          style: ax(Letra.texto, color: a.alcanza(x) ? pizarra : rojoA),
        ),
        const SizedBox(height: 10),
        _granTecla('levanta', a.alcanza(x) ? 'Levantar aquí' : 'Guardar el sitio', () => alPedir(x)),
      ],
    ], alCerrar);
  }
}

/// Un trozo de bosque: cuánto queda y si se tala ahí.
Widget _barraBosque(Aldea a, Punto s, {required VoidCallback alTalar, required VoidCallback alCerrar}) {
  final n = a.arbolesEn(s), ya = a.tala != null && a.tala!.a(s) < .5, lejos = s.a(centro), hachas = a.cuantos(Oficio.lenador);
  return _BarraDe('bosque', n == 1 ? 'Un árbol en pie' : '$n árboles en pie', const Icono('i_lena', 40), [
    Text(
      '${lejos < 17 ? 'Cerca de casa: cada viaje es corto' : lejos < 22 ? 'A media distancia' : 'Lejos: cada viaje se lleva media mañana'}. ${hachas == 0 ? 'Nadie tala ahora. Pon el fuego por delante.' : hachas == 1 ? 'Irá quien tala, en cuanto suelte lo que lleva.' : 'Irán quienes talan: $hachas.'}',
      style: ax(Letra.texto),
    ),
    const SizedBox(height: 10),
    _granTecla('tala', ya ? 'Dejar de talar aquí' : 'Talar aquí primero', alTalar, fuerte: !ya),
  ], alCerrar);
}

/// Tú, cuando te has buscado: el siguiente toque en el suelo es un paseo.
Widget _barraTuya(Aldea a, {required VoidCallback alCerrar}) => _BarraDe('tuya', 'Aquí estás', const CustomPaint(size: Size.square(40), painter: _CoronaPintor()), [
      Text(!a.enPie ? 'Todavía no te tienes en pie.' : 'Toca el suelo y vas. Toca a alguien y te acercas a hablar. Mientras tanto, la aldea sigue sola.', style: ax(Letra.texto)),
    ], alCerrar);

/// La misma corona que llevas en el mapa.
class _CoronaPintor extends CustomPainter {
  const _CoronaPintor();
  @override
  void paint(Canvas c, Size s) {
    final l = s.width, p = Path();
    for (final (k, (x, y)) in const [(.14, .78), (.08, .3), (.32, .52), (.5, .16), (.68, .52), (.92, .3), (.86, .78)].indexed) {
      k == 0 ? p.moveTo(x * l, y * l) : p.lineTo(x * l, y * l);
    }
    p.close();
    c
      ..drawPath(p, Paint()..color = const Color(0xFFFFC94A))
      ..drawPath(
          p,
          Paint()
            ..color = tintaA
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = l * .085);
  }

  @override
  bool shouldRepaint(_CoronaPintor o) => false;
}
