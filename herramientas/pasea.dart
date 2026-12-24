/// Un paseo por el mapa de Empalizada, sin juego: para ver en un móvil de verdad si el valle se pinta con fluidez.
///
/// `SOBREMESA_PRUEBA=1 flutter build apk --release --target-platform android-arm64 -t herramientas/pasea.dart`
library;

import 'dart:ui';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_reglas.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(backgroundColor: Color(0xFF14202A), body: Paseo())));
}

class Paseo extends StatefulWidget {
  const Paseo({super.key});
  @override
  State<Paseo> createState() => _PaseoState();
}

class _PaseoState extends State<Paseo> with SingleTickerProviderStateMixin {
  static const _dias = [('Otoño', 2, 11.0), ('Nieve', 16, 11.0), ('Noche', 16, 22.0)];
  int _semilla = 3, _cual = 0;
  Mundo? _m;
  double _escala = 1;
  Duration _antes = Duration.zero;
  late final Ticker _reloj = createTicker(_late);
  final _tiempos = <double>[];
  String _medida = '';

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_mide);
    _empieza();
    _reloj.start();
  }

  void _mide(List<FrameTiming> l) {
    for (final t in l) {
      _tiempos.add((t.buildDuration.inMicroseconds + t.rasterDuration.inMicroseconds) / 1000);
    }
    if (_tiempos.length < 90) return;
    final o = [..._tiempos]..sort();
    setState(() => _medida = 'Normal ${o[o.length ~/ 2].toStringAsFixed(1)} ms · Peor ${o[(o.length * .98).floor()].toStringAsFixed(0)} ms');
    _tiempos.clear();
  }

  void _empieza() {
    final a = Aldea(semilla: _semilla);
    final (_, dia, hora) = _dias[_cual];
    while (a.dia < dia || a.hora < hora) {
      a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
      if (a.final_ != null) break;
    }
    final m = Mundo(a, _semilla), v = _m;
    if (v != null) {
      m
        ..vista = v.vista
        ..escala = v.escala;
    }
    v?.dispose();
    _m = m;
  }

  void _late(Duration t) {
    final m = _m!, dt = ((t - _antes).inMicroseconds / 1e6).clamp(0.0, .1);
    _antes = t;
    m
      ..reloj += dt
      ..parte += dt * 1.4;
    if (m.parte >= 1) {
      m.a.asuntos.isNotEmpty ? m.a.responde(0) : m.avanza();
      m.parte = 0;
    }
    m.avisa();
  }

  @override
  Widget build(BuildContext context) {
    final m = _m!..finura = MediaQuery.devicePixelRatioOf(context);
    Widget boton(String t, void Function() f, {bool puesto = false}) => FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(64, 48), padding: const EdgeInsets.symmetric(horizontal: 14), backgroundColor: puesto ? const Color(0xFFE0A83E) : const Color(0xE6243442), foregroundColor: puesto ? const Color(0xFF22222E) : Colors.white), onPressed: () => setState(f), child: Text(t, style: const TextStyle(fontSize: 16)));
    return Stack(fit: StackFit.expand, children: [
      GestureDetector(
        onScaleStart: (_) => _escala = m.escala,
        onScaleUpdate: (d) {
          m
            ..arrastra(d.focalPointDelta)
            ..escala = _escala * d.scale
            ..avisa();
        },
        child: CustomPaint(painter: MapaPintor(m), size: Size.infinite),
      ),
      SafeArea(
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(margin: const EdgeInsets.all(12), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), decoration: BoxDecoration(color: const Color(0xE6243442), borderRadius: BorderRadius.circular(12)), child: Text(_medida.isEmpty ? 'Arrastra y pellizca para pasear' : _medida, style: const TextStyle(color: Colors.white, fontSize: 16))),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
              for (final (i, d) in _dias.indexed) boton(d.$1, () { _cual = i; _empieza(); }, puesto: i == _cual),
              boton('Otro valle', () { _semilla++; _empieza(); }),
              boton('Lejos', () => m.escala = m.delValle(context.size!)),
              boton('Cerca', () => m.escala = 34),
            ]),
          ),
        ]),
      ),
    ]);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_mide);
    _reloj.dispose();
    _m?.dispose();
    super.dispose();
  }
}
