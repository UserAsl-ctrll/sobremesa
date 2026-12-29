/// La portada: una rueda con los juegos. Se gira con el dedo, el del centro se enciende y debajo está el botón para entrar.
///
/// Para añadir un juego basta una línea en `_mundos`: su nombre, su letra, su color, su escena y lo que se cuenta de él.
/// Para dormir o despertar uno, `despiertos`.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'cencellada.dart';
import 'dique.dart';
import 'gravilla.dart';
import 'memoria.dart';
import 'polvora.dart';
import 'polvora_traje.dart' show Dibujo, Telon, tx;
import 'sonido.dart';

/// Un juego en la rueda. `color` es el de su aro y su botón; `letra`, el de lo que va escrito encima.
typedef _Mundo = ({String clave, String nombre, TextStyle rotulo, Color color, Color letra, Widget escena, Widget Function(Memoria) abre, String Function(Memoria) cuenta});

const _negro = Color(0xFF1B1B1F), _gris = Color(0xFF66666E), _fondo = Color(0xFFF4F3F1);

/// Los juegos que salen en la app. Los demás están dormidos: su código y sus pruebas siguen aquí, y lo guardado en el móvil no se toca.
/// Despertar uno es poner aquí su clave y quitar la almohadilla de su carpeta en `pubspec.yaml`. Con uno solo, la app se abre en él, sin portada.
const despiertos = {'polvora', 'gravilla'};

/// Lo primero que se ve.
Widget inicio(Memoria m) => despiertos.length > 1 ? Portada(m) : _mundos.firstWhere((w) => w.clave == despiertos.single).abre(m);

final _mundos = <_Mundo>[
  (
    clave: 'polvora',
    nombre: 'Pólvora',
    rotulo: tx(32, color: _negro),
    color: const Color(0xFF4B45B8),
    letra: Colors.white,
    escena: const _Duelo(),
    abre: (m) => PolvoraPantalla(memoria: m),
    cuenta: (m) => m.numero('polvora_grandes', 0) == 0 ? 'Ajedrez a cuchillo' : 'Vas por el nivel ${nivelDe(tinoDe(m))}',
  ),
  (
    clave: 'gravilla',
    nombre: 'Gravilla',
    rotulo: const TextStyle(fontFamily: 'Handjet', fontSize: 34, height: 1.05, fontStyle: FontStyle.italic, fontWeight: FontWeight.w800, color: _negro),
    color: const Color(0xFFE8D84A),
    letra: _negro,
    escena: Image.asset('assets/portada/gravilla.webp', fit: BoxFit.cover, filterQuality: FilterQuality.none),
    abre: (m) => GravillaPantalla(memoria: m),
    cuenta: (m) => m.aMedias('gravilla_copa') ?? 'Coches pequeños, mucho polvo',
  ),
  (
    clave: 'dique',
    nombre: 'Verdant Covenant',
    rotulo: const TextStyle(fontSize: 21, height: 1.12, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: _negro),
    color: const Color(0xFFF2A900),
    letra: _negro,
    escena: Image.asset('assets/portada/dique.webp', fit: BoxFit.cover, filterQuality: FilterQuality.medium),
    abre: (m) => DiquePantalla(memoria: m),
    cuenta: (m) => m.aMedias('dique') != null ? 'Tu ciudad te espera' : 'Levanta una ciudad del polvo',
  ),
  (
    clave: 'cencellada',
    nombre: 'Cencellada',
    rotulo: const TextStyle(fontFamily: 'Overpass', fontSize: 25, height: 1.1, letterSpacing: -.4, color: _negro),
    color: const Color(0xFFC4412F),
    letra: Colors.white,
    escena: Image.asset('assets/portada/cencellada.webp', fit: BoxFit.cover, filterQuality: FilterQuality.none),
    abre: (m) => CencelladaPantalla(memoria: m),
    cuenta: (m) => m.aMedias('cencellada') != null ? 'Día ${m.numero('cencellada_dia', 1)}. El motor sigue templado' : 'Repartes cajas en la niebla, sin GPS',
  ),
];

class Portada extends StatefulWidget {
  const Portada(this.memoria, {super.key, this.juegos = despiertos});
  final Memoria memoria;
  final Set<String> juegos;
  @override
  State<Portada> createState() => _PortadaState();
}

class _PortadaState extends State<Portada> with SingleTickerProviderStateMixin {
  Memoria get m => widget.memoria;
  late final _rayos = [for (final w in _mundos) if (widget.juegos.contains(w.clave)) w];

  /// Por dónde va la rueda: en cada número entero hay un juego en el centro. Con tres o más no tiene tope; con dos sí,
  /// porque el mismo juego saldría a la vez por arriba y por abajo.
  late final AnimationController _giro = AnimationController.unbounded(vsync: this, value: max(0, _rayos.indexWhere((w) => w.clave == m.aMedias('portada'))).toDouble());
  late int _aqui = _giro.value.round();
  bool _puesta = false;

  @override
  void initState() {
    super.initState();
    _giro.addListener(() {
      final k = _tope(_giro.value.round());
      if (k == _aqui) return;
      setState(() => _aqui = k);
      HapticFeedback.selectionClick();
      Sonido.toca('paso');
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_puesta) return;
    _puesta = true;
    // Entra girando un poco: así se ve que es una rueda.
    if (!MediaQuery.disableAnimationsOf(context)) {
      final v = _giro.value;
      _aqui = v.round();
      _giro.value = v - .42;
      _va(v);
    }
  }

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  late final _sinFin = _rayos.length > 2;
  int _tope(int k) => _sinFin ? k : k.clamp(0, _rayos.length - 1);

  _Mundo _en(int k) => _rayos[k % _rayos.length];

  void _va(double a, [double impulso = 0]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _giro.value = a;
      return;
    }
    unawaited(_giro.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 130, damping: 19), _giro.value, a, impulso, snapToEnd: true)));
  }

  Future<void> _entra(int k) async {
    toque();
    _va(k.toDouble());
    m.guarda('portada', _en(k).clave);
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _en(k).abre(m)));
    // Al volver cambia lo que se cuenta de él.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final w = _en(_aqui);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Scaffold(
          backgroundColor: _fondo,
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            color: Color.alphaBlend(w.color.withValues(alpha: .07), _fondo),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 8, 0),
                      child: Row(children: [
                        const Expanded(child: Text('Sobremesa', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: _negro))),
                        IconButton(
                          key: const ValueKey('sonido'),
                          tooltip: Sonido.activo ? 'Apagar el sonido' : 'Encender el sonido',
                          onPressed: () => setState(m.cambiaSonido),
                          icon: Icon(Sonido.activo ? Icons.volume_up_rounded : Icons.volume_off_rounded, size: 26, color: _negro),
                        ),
                      ]),
                    ),
                    Expanded(child: LayoutBuilder(builder: (_, z) => _rueda(z.biggest))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(w.cuenta(m), key: const ValueKey('cuenta'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.3, color: _gris, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 12),
                        _boton(w),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _boton(_Mundo w) => Semantics(
        button: true,
        label: '${m.aMedias(w.clave) != null ? 'Seguir' : 'Jugar'} a ${w.nombre}',
        excludeSemantics: true,
        onTap: () => _entra(_aqui),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          height: 60,
          decoration: BoxDecoration(color: w.color, borderRadius: BorderRadius.circular(30)),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const ValueKey('jugar'),
              borderRadius: BorderRadius.circular(30),
              onTap: () => _entra(_aqui),
              child: Center(child: Text(m.aMedias(w.clave) != null ? 'Seguir' : 'Jugar', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: w.letra))),
            ),
          ),
        ),
      );

  /// El eje queda fuera, a la derecha. Cada juego es un radio: su escena y su nombre giran con él y se apagan al alejarse.
  Widget _rueda(Size s) {
    final paso = min(s.height * .33, 190.0), alto = paso * .64, ancho = min(alto * 1.24, s.width * .325), radio = s.width * 1.3, llanta = Offset(s.width * .875 + radio, s.height / 2), brazo = radio + s.width * .235, giro = paso / brazo;
    return GestureDetector(
      key: const ValueKey('rueda'),
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _giro.stop(),
      onVerticalDragUpdate: (d) {
        final v = _giro.value - d.delta.dy / paso;
        _giro.value = _sinFin ? v : v.clamp(-.4, _rayos.length - .6);
      },
      onVerticalDragEnd: (d) {
        final v = -d.velocity.pixelsPerSecond.dy / paso;
        _va(_tope((_giro.value + v * .16).round().clamp(_giro.value.round() - 3, _giro.value.round() + 3)).toDouble(), v);
      },
      onVerticalDragCancel: () => _va(_aqui.toDouble()),
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _giro,
          builder: (_, _) {
            final v = _giro.value;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _LlantaPintor(llanta, radio, giro, v, _en(_aqui).color)))),
              for (var k = _aqui - 2; k <= _aqui + 2; k++)
                if (k == _tope(k)) _radio(k, (v - k) * giro, 1 - min(1, (v - k).abs()), (v - k).abs(), llanta, brazo, Size(ancho, alto), s),
            ]);
          },
        ),
      ),
    );
  }

  Widget _radio(int k, double g, double luz, double lejos, Offset eje, double brazo, Size t, Size s) {
    final w = _en(k), o = eje - Offset.fromDirection(g, brazo), cerca = (k - _aqui).abs() < 2, talla = .84 + .26 * Curves.easeOut.transform(luz), hueco = eje.dx - brazo - t.width * .56 - 22;
    final fila = Opacity(
      opacity: lejos <= 1 ? 1 - .42 * lejos : max(0, .58 * (1.9 - lejos) / .9),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: hueco,
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: luz * .85), borderRadius: BorderRadius.circular(24), border: Border.all(color: _negro.withValues(alpha: luz * .16), width: 1.5)),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(w.nombre.replaceFirst(' ', '\n'), maxLines: 2, textAlign: TextAlign.center, style: w.rotulo)),
            ),
          ),
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: t.width * 1.12,
          child: Transform.scale(
            scale: talla,
            child: Container(
              width: t.width,
              height: t.height,
              padding: EdgeInsets.all(3 + 2 * luz),
              decoration: BoxDecoration(
                color: Color.lerp(const Color(0xFFE4E3E1), w.color, luz),
                borderRadius: BorderRadius.circular(t.height * .42),
                boxShadow: [BoxShadow(color: w.color.withValues(alpha: .34 * luz), blurRadius: 24, offset: const Offset(0, 8))],
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(t.height * .42 - 4), child: RepaintBoundary(child: w.escena)),
            ),
          ),
        ),
      ]),
    );
    final largo = hueco + 14 + t.width * 1.12;
    return Positioned(
      left: o.dx + t.width * .56 - largo,
      top: o.dy - t.height * .6,
      width: largo,
      height: t.height * 1.2,
      child: IgnorePointer(
        ignoring: !cerca,
        child: Transform.rotate(
          angle: g,
          alignment: Alignment(1 - t.width * 1.12 / largo, 0),
          child: cerca
              ? Semantics(
                  button: true,
                  label: '${w.nombre}. ${w.cuenta(m)}',
                  excludeSemantics: true,
                  onTap: () => _entra(k),
                  child: GestureDetector(key: ValueKey(w.clave), behavior: HitTestBehavior.opaque, onTap: () => k == _aqui ? _entra(k) : _va(k.toDouble()), child: fila),
                )
              : ExcludeSemantics(child: fila),
        ),
      ),
    );
  }
}

/// La llanta de la rueda, con sus marcas, y la aguja que señala el juego del centro.
class _LlantaPintor extends CustomPainter {
  const _LlantaPintor(this.eje, this.radio, this.giro, this.v, this.color);
  final Offset eje;
  final double radio, giro, v;
  final Color color;
  @override
  bool shouldRepaint(_LlantaPintor o) => o.v != v || o.color != color || o.eje != eje || o.radio != radio;
  @override
  void paint(Canvas c, Size s) {
    final raya = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    double viso(double y) => (1 - ((y - s.height / 2).abs() / (s.height * .56))).clamp(0, 1).toDouble();
    // A trozos, para que se desvanezca hacia los bordes y deje sitio a la aguja.
    final q = Rect.fromCircle(center: eje, radius: radio), medio = 17 / radio;
    for (final lado in const [-1.0, 1.0]) {
      for (var k = 0; k < 26; k++) {
        final a = medio + k * .022, y = eje.dy + lado * sin(a + .011) * radio;
        c.drawArc(q, pi - lado * a, -lado * .0225, false, raya..color = _negro.withValues(alpha: .34 * viso(y)));
      }
    }
    // Ocho marcas de juego a juego: al girar se ven pasar.
    for (var k = ((v - 2) * 8).floor(); k <= (v + 2) * 8; k++) {
      final a = (v - k / 8) * giro, gorda = k % 8 == 0;
      if (a.abs() < medio * 1.15) continue;
      final d = Offset.fromDirection(a, -1), y = (eje + d * radio).dy;
      c.drawLine(eje + d * (radio - 7), eje + d * (radio - (gorda ? 20 : 13)), raya..color = _negro.withValues(alpha: (gorda ? .4 : .18) * viso(y)));
    }
    final x = eje.dx - radio, y = eje.dy;
    c.drawPath(
        Path()
          ..moveTo(x - 13, y)
          ..lineTo(x - 3, y - 9)
          ..arcToPoint(Offset(x + 1, y - 10), radius: const Radius.circular(4))
          ..lineTo(x + 26, y - 10)
          ..arcToPoint(Offset(x + 26, y + 10), radius: const Radius.circular(10))
          ..lineTo(x + 1, y + 10)
          ..arcToPoint(Offset(x - 3, y + 9), radius: const Radius.circular(4))
          ..close(),
        Paint()..color = const Color(0xFF3A3B42));
  }
}

/// La dama y el rey, cara a cara en la noche.
class _Duelo extends StatelessWidget {
  const _Duelo();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, z) => CustomPaint(
          painter: const Telon(0, velas: false),
          child: Stack(alignment: Alignment.bottomCenter, children: [
            Positioned(bottom: z.maxHeight * .1, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Dibujo('dama', z.maxHeight * .62), Dibujo('rey', z.maxHeight * .7, bando: 1)])),
          ]),
        ),
      );
}
