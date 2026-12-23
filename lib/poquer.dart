/// Póker: la mesa y las pantallas para sentarse. Las reglas están en poquer_reglas.dart y la conexión en poquer_red.dart.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show InternetAddress;
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'diseno.dart' show golpe, toque;
import 'memoria.dart';
import 'poquer_red.dart';
import 'poquer_reglas.dart';
import 'red.dart';
import 'sonido.dart';

// ---------------------------------------------------------------- Diseño

const _panel = Color(0xFF242328), _papel = Color(0xFFFBFBFB), _coral = Color(0xFFFA5548), _negro = Color(0xFF1D1D1F), _gris = Color(0xFF98989F), _limon = Color(0xFFF2F25E);

TextStyle _l(double t, {Color c = Colors.white, FontWeight p = FontWeight.w400}) => TextStyle(fontFamily: 'Inter', fontSize: t, height: 1.2, color: c, fontWeight: p, letterSpacing: t < 20 ? .2 : 0, fontFeatures: const [FontFeature.tabularFigures()], decoration: TextDecoration.none);

Widget _cara(int n, double lado) => Image.asset('assets/caras/$n.webp', width: lado, height: lado, excludeFromSemantics: true, gaplessPlayback: true);
Widget _gesto(int n, double lado) => Image.asset('assets/caras/g$n.webp', width: lado, height: lado, excludeFromSemantics: true);
const _gestos = ['Risa', 'Aplomo', 'Duda', 'Susto', 'Llanto', 'Payaso', 'Aplauso', 'Fuego'];

const _formas = [
  'M21.0084 5.16227C18.1675 5.67067 15.9969 9.06675 15.9969 9.06675C15.9969 9.06675 13.8162 5.67067 10.9854 5.16227C3.97328 3.91162 1.08242 10.1547 2.25277 14.8015C3.98329 21.6648 12.3058 27.8164 15.0866 29.7178C15.6367 30.0941 16.357 30.0941 16.9171 29.7178C19.708 27.8164 28.0304 21.6648 29.7509 14.8015C30.9113 10.1547 28.0204 3.91162 21.0084 5.16227Z',
  'M28.6185 14.9654L18.9002 3.34952C17.3896 1.55016 14.6101 1.55016 13.0995 3.34952L3.38128 14.9654C0.168729 18.804 2.91803 24.6219 7.94331 24.6219C10.2696 24.6219 12.3845 23.2624 13.3513 21.1632L13.9958 19.7537V22.9225C13.9958 25.0218 12.3039 26.7212 10.1991 26.7612H10.1186C9.22229 26.7612 8.48711 27.4909 8.48711 28.3806C8.48711 29.2703 9.22229 30 10.1186 30H21.8912C22.7875 30 23.5227 29.2703 23.5227 28.3806C23.5227 27.4909 22.7875 26.7612 21.8912 26.7612H21.8107C19.7059 26.7212 18.014 25.0218 18.014 22.9225V19.7537L18.6585 21.1632C19.6152 23.2724 21.7301 24.6219 24.0665 24.6219C29.0817 24.6219 31.831 18.804 28.6185 14.9654Z',
  'M14.3784 2.77202L4.52279 14.5547C3.82574 15.3841 3.82574 16.6134 4.52279 17.4528L14.3784 29.2355C15.2303 30.2548 16.7697 30.2548 17.6216 29.2355L27.4772 17.4528C28.1743 16.6234 28.1743 15.3941 27.4772 14.5547L17.6216 2.77202C16.7697 1.74266 15.2303 1.74266 14.3784 2.77202Z',
  'M23.6195 23.4264C27.0671 23.2563 29.8619 20.4848 29.9945 17.1029C30.1475 13.3309 27.0773 10.2292 23.2727 10.2292H23.2625C22.8851 10.2292 22.6097 9.90902 22.6607 9.54883C22.7219 9.1386 22.7423 8.71835 22.7219 8.27811C22.5485 4.87625 19.723 2.13477 16.255 2.0047C12.4198 1.86462 9.26794 4.87626 9.26794 8.59829C9.26794 8.91847 9.28834 9.23866 9.33934 9.54883C9.39034 9.90902 9.09454 10.2092 8.73754 10.2092H8.72734C4.92271 10.2092 1.85248 13.3109 2.00548 17.0829C2.13808 20.4748 4.93291 23.2363 8.38053 23.4064C10.3798 23.5064 12.2056 22.746 13.501 21.4653C13.6744 21.2952 13.96 21.4153 13.96 21.6454V22.9061C13.96 25.0072 12.2464 26.7182 10.1043 26.7582H10.0737C9.16594 26.7582 8.38053 27.4586 8.36013 28.3491C8.33973 29.2596 9.09454 30 10.0125 30H21.9569C22.6709 30 23.3237 29.5598 23.5277 28.8994C23.8847 27.7788 23.0381 26.7582 21.9569 26.7582H21.8753C19.7434 26.7182 18.0196 25.0072 18.0196 22.9061V21.6454C18.0196 21.4053 18.3154 21.2952 18.4786 21.4653C19.8046 22.7661 21.6202 23.5265 23.6195 23.4264Z',
];
bool _esRojo(int c) => c % 4 == 0 || c % 4 == 2;
Widget _palo(int p, double lado) {
  final (a, b) = _esRojo(p) ? ('#FF6A5E', '#F54A40') : ('#4A494F', '#29282C');
  return SvgPicture.string('<svg viewBox="0 0 32 32" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="$a"/><stop offset="1" stop-color="$b"/></linearGradient></defs><path d="${_formas[p]}" fill="url(#g)"/></svg>', width: lado, height: lado, excludeFromSemantics: true);
}

String _leeCarta(int c) => '${const {'J': 'Jota', 'Q': 'Reina', 'K': 'Rey', 'A': 'As'}[valores[c ~/ 4]] ?? valores[c ~/ 4]} de ${nombresPalo[c % 4]}';

/// Una carta. `carta` negativa es el reverso. Las medidas salen del ancho.
class Naipe extends StatelessWidget {
  const Naipe(this.carta, {super.key, required this.ancho, required this.alto, this.sombra = false, this.apagada = false, this.abanico = false});
  final int carta;
  final double ancho, alto;

  /// En abanico solo asoma el borde izquierdo: el valor y el palo se pegan a él.
  final bool sombra, apagada, abanico;

  @override
  Widget build(BuildContext context) {
    final mano = ancho > 90, estrecha = abanico && !mano, mini = ancho < 40, r = mano ? 23.0 : ancho * .22, izq = mano ? 20.0 : ancho * (estrecha ? .09 : .2), lado = mano ? 26.5 : ancho * .29;
    return Semantics(
      label: carta < 0 ? 'Carta tapada' : _leeCarta(carta),
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: ancho,
        height: alto,
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(r), color: apagada ? const Color(0xA6000000) : const Color(0x00000000)),
        decoration: BoxDecoration(color: _papel, borderRadius: BorderRadius.circular(r), boxShadow: [if (sombra) BoxShadow(color: const Color(0x38000000), blurRadius: mano ? 24 : (mini ? 6 : 14), offset: Offset(mano ? -4 : -2, 0))]),
        child: carta < 0
            ? Padding(padding: EdgeInsets.all(ancho * .11), child: const CustomPaint(painter: _Rayas()))
            : Stack(children: [
                Positioned(left: izq - 1, top: mano ? 16 : alto * .1, child: Text(valores[carta ~/ 4], textScaler: TextScaler.noScaling, style: _l(mano ? 40 : ancho * .45, c: _esRojo(carta) ? _coral : _negro).copyWith(letterSpacing: carta ~/ 4 == 8 ? -ancho * .035 : 0))),
                Positioned(left: izq - 2, bottom: mano ? 19 : alto * .145, child: _palo(carta % 4, lado)),
              ]),
      ),
    );
  }
}

class _Rayas extends CustomPainter {
  const _Rayas();
  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    final paso = s.width / 4.05, p = Paint()
      ..color = _negro
      ..strokeWidth = max(1, s.width * .033);
    for (var x = paso * .7; x < s.width + s.height; x += paso) {
      c.drawLine(Offset(x, 0), Offset(x - s.height, s.height), p);
    }
  }

  @override
  bool shouldRepaint(_Rayas _) => false;
}

class _Tecla extends StatelessWidget {
  const _Tecla(this.t, this.alTocar, {super.key, this.icono, this.alto = 46, this.clara = false});
  final String t;
  final IconData? icono;
  final VoidCallback? alTocar;
  final double alto;
  final bool clara;
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: alTocar == null ? .38 : 1,
        child: Semantics(
          button: true,
          enabled: alTocar != null,
          label: t,
          excludeSemantics: true,
          onTap: alTocar,
          child: Material(
            color: clara ? _papel : _panel,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: alTocar,
              child: Container(
                constraints: BoxConstraints(minHeight: alto),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: icono != null ? Icon(icono, size: 17, color: Colors.white) : FittedBox(fit: BoxFit.scaleDown, child: Text(t, maxLines: 1, style: _l(15, p: FontWeight.w500, c: clara ? _negro : Colors.white))),
              ),
            ),
          ),
        ),
      );
}

class _Numero extends StatelessWidget {
  const _Numero(this.n, this.estilo);
  final int n;
  final TextStyle estilo;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(end: n.toDouble()), duration: const Duration(milliseconds: 420), curve: Curves.easeOut, builder: (_, v, _) => Text('${v.round()}', maxLines: 1, style: estilo));
}

// ---------------------------------------------------------------- La mesa

/// La mesa tal y como la ve un asiento. Solo pinta lo que hay en la vista y avisa de lo que se toca.
class Tapete extends StatefulWidget {
  const Tapete({super.key, required this.v, required this.juega, required this.otraMano, required this.alVolver, required this.alMas, required this.alGesto, required this.cambia, required this.alTipo, this.gestos = const {}, this.aviso, this.ayuda = false});
  final Vista v;
  final void Function(String que, int n) juega;
  final void Function(List<int> cartas) cambia;
  final VoidCallback otraMano, alVolver, alMas, alGesto, alTipo;

  /// Gesto que enseña ahora cada asiento.
  final Map<int, int> gestos;
  final String? aviso;
  final bool ayuda;
  @override
  State<Tapete> createState() => _TapeteState();
}

class _TapeteState extends State<Tapete> {
  int? _sube;
  bool _abierto = false, _tirar = false;
  double _dy = 0;

  /// Las cartas elegidas para tirar.
  final _tira = <int>{};
  String? _nota;

  Vista get v => widget.v;
  Sitio get yo => v.sitios[v.yo];
  bool get mio => v.turno == v.yo;

  @override
  void didUpdateWidget(Tapete a) {
    super.didUpdateWidget(a);
    if (a.v.paso != v.paso) {
      _sube = null;
      _abierto = _tirar = false;
      _dy = 0;
      _tira.clear();
      _nota = null;
    }
  }

  int get _hasta => v.subida.isEmpty ? 0 : (_sube ?? v.subida[0]).clamp(v.subida[0], v.subida[1]);

  void _marca(int c) => setState(() {
        if (_tira.remove(c)) return;
        // Con una sola que tirar, tocar otra cambia de idea.
        if (v.tipo.tira.$2 == 1) _tira.clear();
        _tira.length < v.tipo.tira.$2 ? _tira.add(c) : _nota = 'Como mucho, ${v.tipo.tira.$2}';
      });

  void _noVa() {
    if (v.cambio) return setState(() => _dy = 0);
    if (!mio) return setState(() => _dy = 0);
    if (v.debe == 0) {
      return setState(() {
        _dy = 0;
        _tirar = false;
        _nota = 'Puedes pasar sin pagar nada';
      });
    }
    widget.juega('fuera', 0);
  }

  String get _estado {
    if (widget.aviso != null) return widget.aviso!;
    if (_nota != null) return _nota!;
    if (mio && v.cambio) return v.tipo.conMesa ? 'Toca la carta que tiras' : 'Toca las que quieras cambiar, hasta ${v.tipo.tira.$2}';
    final s = v.sitios, ganan = [for (final (i, x) in s.indexed) if (x.gana > 0) i];
    if (v.fin && ganan.isNotEmpty) {
      if (ganan.length > 1) return 'Se reparten ${v.bote}: ${ganan.map((i) => i == v.yo ? 'tú' : s[i].nombre).join(' y ')}';
      final g = ganan.first, con = s[g].mano.isEmpty ? '' : ' con ${s[g].mano.toLowerCase()}';
      return g == v.yo ? 'Ganas ${s[g].gana}$con' : '${s[g].nombre} gana ${s[g].gana}$con';
    }
    if (mio && widget.ayuda && v.debe > 0) return 'Desliza tus cartas hacia arriba para no ir';
    if (v.ultimo case (final i, final q, final n)? when i != v.yo) {
      final x = s[i].nombre;
      return switch (q) { 'fuera' => '$x no va', 'pasa' => '$x pasa', 'tira' => '$x tira una carta', 'cambia' => n == 0 ? '$x no cambia ninguna' : '$x cambia $n', 'sube' => '$x sube a $n', 'todo' => '$x va con todo', _ => '$x iguala $n' };
    }
    if (v.mixta && v.ultimo == null && (v.mano - 1) % Mesa.manosPorNivel == 0) return 'Ahora, ${v.tipo.nombre}: ${v.tipo.lema.toLowerCase()}';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final s = v.sitios, n = s.length, otros = [for (var k = 1; k < n; k++) (v.yo + k) % n];
    return MediaQuery.withNoTextScaling(
      child: ColoredBox(
        color: Colors.black,
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(builder: (context, k) {
            // Se dibuja sobre 390 puntos de ancho y se escala entero: así es igual en todos los móviles.
            final alto = (390 * k.maxHeight / k.maxWidth).clamp(610.0, 797.0);
            return Center(
              child: FittedBox(
                child: SizedBox(
                  width: 390,
                  height: alto,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(30, 0, 30, alto > 700 ? 62 : 26),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Column(children: [
                        SizedBox(
                          height: 60,
                          child: Row(children: [
                            Transform.translate(offset: const Offset(-13, 0), child: IconButton(key: const ValueKey('volver'), tooltip: 'Volver', onPressed: widget.alVolver, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 23))),
                            Expanded(
                              child: Center(
                                child: TextButton(key: const ValueKey('tipo'), onPressed: widget.alTipo, child: Text(v.mixta ? 'Mixta · ${v.tipo.nombre}' : v.tipo.nombre, maxLines: 1, style: _l(13.5, c: _gris))),
                              ),
                            ),
                            Transform.translate(offset: const Offset(13, 0), child: IconButton(key: const ValueKey('mas'), tooltip: 'Más', onPressed: widget.alMas, icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 23))),
                          ]),
                        ),
                        SizedBox(height: alto > 700 ? 20 : 4),
                        SizedBox(height: 162, child: OverflowBox(maxWidth: 346, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final i in otros) Expanded(child: _otro(i, s[i]))]))),
                        const Spacer(),
                        v.tipo.conMesa ? _comunes() : SizedBox(height: 95, child: _yo(ancho: true)),
                        const SizedBox(height: 9),
                        SizedBox(
                          height: 34,
                          child: Row(children: [
                            Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: Align(key: ValueKey(_estado), alignment: Alignment.centerLeft, child: Text(_estado, key: const ValueKey('estado'), maxLines: 2, style: _l(13.5, c: v.fin && yo.gana > 0 ? _limon : _gris))))),
                            const SizedBox(width: 12),
                            Semantics(label: 'Bote ${v.bote}', excludeSemantics: true, child: _Numero(v.bote, _l(23.5))),
                          ]),
                        ),
                        const Spacer(),
                        _teclas(),
                        const SizedBox(height: 19),
                        SizedBox(height: 137, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_mano(), if (v.tipo.conMesa) _yo()])),
                      ]),
                      Positioned(left: -10, right: -10, bottom: 137 + 19 + 46 + 6, child: _cuanto()),
                    ]),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _otro(int i, Sitio x) {
    final turno = v.turno == i, gana = x.gana > 0, sin = x.fichas == 0 && !x.juega;
    return Semantics(
      container: true,
      label: [x.nombre, if (sin) 'sin fichas' else '${x.fichas} fichas', if (x.apuesta > 0) 'apuesta ${x.apuesta}', if (x.fuera) 'no va', if (v.boton == i) 'reparte', if (turno) 'le toca'].join(', '),
      child: ExcludeSemantics(
        excluding: !x.ensena,
        child: Column(children: [
          SizedBox(
            width: 58,
            height: 54,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              if (turno) Positioned.fill(child: _Plazo(v.plazo, key: ValueKey('plazo${v.paso}'))),
              AnimatedOpacity(duration: const Duration(milliseconds: 250), opacity: x.fuera || sin || x.ausente ? .32 : 1, child: _cara(x.cara, 45)),
              if (v.boton == i) const Positioned(right: 2, bottom: -1, child: _Reparte()),
              if (widget.gestos[i] case final g?) Positioned(top: -14, child: _Salta(key: ValueKey('g$i$g'), child: _gesto(g, 44))),
            ]),
          ),
          const SizedBox(height: 9),
          Text(x.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: _l(11, c: turno ? Colors.white : _gris, p: turno ? FontWeight.w600 : FontWeight.w400)),
          const SizedBox(height: 1),
          sin ? Text('Fuera', style: _l(13.5, c: _gris)) : _Numero(x.fichas, _l(14, c: gana ? _limon : Colors.white)),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: OverflowBox(
              maxHeight: 60,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .9), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)), child: w)),
                child: x.ensena
                    ? Column(key: const ValueKey('cartas'), children: [
                        SizedBox(width: x.cartas.length > 2 ? 66 : 45, height: 34, child: Stack(children: [for (final (k, c) in x.cartas.indexed) Positioned(left: k * (x.cartas.length > 2 ? 42 / (x.cartas.length - 1) : 21.0), child: Naipe(c, ancho: 24, alto: 34, abanico: x.cartas.length > 2, sombra: k > 0, apagada: v.fin && v.brillan.isNotEmpty && !v.brillan.contains(c)))])),
                        const SizedBox(height: 3),
                        SizedBox(width: 62, height: 14, child: FittedBox(fit: BoxFit.scaleDown, child: Text(x.mano, style: _l(10.5, c: gana ? _limon : _gris)))),
                      ])
                    : x.apuesta > 0
                        ? _Apuesta(x.apuesta, key: ValueKey(x.apuesta))
                        : const SizedBox(key: ValueKey('nada')),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _comunes() => SizedBox(
        height: 95,
        child: Stack(children: [
          for (var i = 0; i < 5; i++)
            Positioned(
              left: i * 65.25,
              child: _Vuelta(
                clave: i < v.comunes.length ? v.comunes[i] : -1,
                espera: i < 3 ? i * 110 : 0,
                child: (c) => Naipe(c, ancho: 69, alto: 95, sombra: i > 0, apagada: v.fin && v.brillan.isNotEmpty && !v.brillan.contains(c)),
              ),
            ),
        ]),
      );

  Widget _teclas() {
    if (v.fin) {
      return Row(children: [Expanded(child: _Tecla(v.listo ? 'Esperando a la mesa…' : 'Siguiente mano', v.listo ? null : widget.otraMano, key: const ValueKey('siguiente')))]);
    }
    if (mio && v.cambio) {
      final n = _tira.length;
      return Row(children: [Expanded(child: _Tecla(v.tipo.conMesa ? 'Tirar' : (n == 0 ? 'No cambiar' : 'Cambiar $n'), n < v.tipo.tira.$1 ? null : () => widget.cambia([..._tira]), key: const ValueKey('cambia')))]);
    }
    final hay = mio && v.subida.isNotEmpty, todo = hay && _hasta == yo.apuesta + yo.fichas;
    return Row(children: [
      Expanded(child: _Tecla(!mio ? 'Igualar' : v.debe == 0 ? 'Pasar' : v.debe >= yo.fichas ? 'Todo ${v.debe}' : 'Igualar ${v.debe}', mio ? () => widget.juega('sigue', 0) : null, key: const ValueKey('sigue'))),
      const SizedBox(width: 10),
      Expanded(child: _Tecla(!hay ? 'Subir' : todo ? 'Todo $_hasta' : 'Subir $_hasta', hay ? () => widget.juega('sube', _hasta) : null, key: const ValueKey('sube'))),
      const SizedBox(width: 10),
      SizedBox(width: 47, child: _Tecla(_abierto ? 'Cerrar' : 'Cuánto subir', mio ? () => setState(() => _abierto = !_abierto) : null, key: const ValueKey('cuanto'), icono: _abierto ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded)),
    ]);
  }

  /// Lo que sale con la flecha: cuánto subir, y no ir.
  Widget _cuanto() {
    if (!mio || !_abierto || v.cambio) return const SizedBox.shrink();
    final l = v.subida, bolsa = v.bote + v.sitios.fold(0, (n, x) => n + x.apuesta) + v.debe;
    int redondea(num x) => (x / 5).round() * 5;
    Widget pastilla(String t, String k, VoidCallback f) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: _Tecla(t, f, key: ValueKey(k), alto: 40)));
    void pon(num x) => setState(() => _sube = redondea(x).clamp(l[0], l[1]));
    return _Salta(
      child: Container(
        color: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (l.isNotEmpty && l[1] > l[0])
            SliderTheme(
              data: const SliderThemeData(trackHeight: 5, activeTrackColor: Colors.white, inactiveTrackColor: _panel, thumbColor: Colors.white, overlayColor: Color(0x22FFFFFF)),
              child: Slider(key: const ValueKey('barra'), value: _hasta.toDouble(), min: l[0].toDouble(), max: l[1].toDouble(), semanticFormatterCallback: (x) => '${x.round()} fichas', onChanged: (x) => setState(() => _sube = x >= l[1] - 2 ? l[1] : redondea(x))),
            ),
          Row(children: [
            pastilla('No voy', 'novoy', _noVa),
            if (l.isNotEmpty) ...[
              pastilla('½ bote', 'medio', () => pon(v.maxima + bolsa / 2)),
              pastilla('Bote', 'bote', () => pon(v.maxima + bolsa)),
              pastilla(l[1] == yo.apuesta + yo.fichas ? 'Todo' : 'Máximo', 'todo', () => setState(() => _sube = l[1])),
            ],
          ]),
        ]),
      ),
    );
  }

  /// Tus cartas. Cinco ocupan todo el ancho; tres o cuatro van en abanico, para que quepas tú al lado.
  Widget _mano() {
    final c = yo.cartas, n = c.length;
    if (c.isEmpty) return SizedBox(width: 176, child: Align(alignment: Alignment.centerLeft, child: Text('Te has quedado sin fichas. Puedes mirar.', style: _l(13.5, c: _gris))));
    final (ancho, paso, alto) = switch (n) { <= 2 => (100.0, 76.0, 137.0), 3 => (88.0, 50.0, 126.0), 4 => (80.0, 36.0, 116.0), _ => (86.0, 61.0, 122.0) };
    final elige = mio && v.cambio;
    return GestureDetector(
      key: const ValueKey('mano'),
      behavior: HitTestBehavior.opaque,
      onTap: mio && !elige ? () => setState(() => _tirar = !_tirar) : null,
      onVerticalDragUpdate: mio && !elige ? (d) => setState(() => _dy = min(0, _dy + d.delta.dy)) : null,
      onVerticalDragEnd: mio && !elige ? (d) => _dy < -55 || (d.primaryVelocity ?? 0) < -700 ? _noVa() : setState(() => _dy = 0) : null,
      child: AnimatedContainer(
        duration: Duration(milliseconds: _dy == 0 ? 220 : 0),
        transform: Matrix4.translationValues(0, _dy, 0),
        width: ancho + paso * (n - 1),
        child: Stack(clipBehavior: Clip.none, children: [
          for (final (k, x) in c.indexed)
            AnimatedPositioned(
              key: ValueKey('hueco$k'),
              duration: const Duration(milliseconds: 160),
              left: k * paso,
              top: 137 - alto - (_tira.contains(x) ? 14 : 0),
              child: _Reparto(
                key: ValueKey('$x-${v.mano}'),
                espera: k * (n > 2 ? 70 : 130),
                child: Semantics(
                  button: elige,
                  selected: elige && _tira.contains(x),
                  child: GestureDetector(
                    key: ValueKey('carta$k'),
                    onTap: elige ? () => _marca(x) : null,
                    child: Naipe(x, ancho: ancho, alto: alto, abanico: n > 2, sombra: k > 0, apagada: yo.fuera || _tira.contains(x) || v.fin && v.brillan.isNotEmpty && yo.ensena && !v.brillan.contains(x)),
                  ),
                ),
              ),
            ),
          if (_tirar) Positioned.fill(child: Center(child: SizedBox(width: 116, child: _Salta(child: _Tecla('No voy', _noVa, key: const ValueKey('tirar'))))))
        ]),
      ),
    );
  }

  /// Tu sitio. Tumbado, ocupa el hueco de las cartas de la mesa cuando no las hay.
  Widget _yo({bool ancho = false}) {
    final mano = v.tipo.nombreDe(yo.cartas, v.comunes), cara = _cara(yo.cara, 46), plazo = mio && v.plazo > 0;
    final fichas = _Numero(yo.fichas, _l(ancho ? 24 : 20, c: yo.gana > 0 ? _limon : Colors.white));
    return Semantics(
      button: true,
      label: 'Tú, ${yo.fichas} fichas. $mano. Enviar un gesto',
      excludeSemantics: true,
      onTap: widget.alGesto,
      child: Material(
        color: _panel,
        borderRadius: BorderRadius.circular(23),
        child: InkWell(
          key: const ValueKey('yo'),
          borderRadius: BorderRadius.circular(23),
          onTap: widget.alGesto,
          child: SizedBox(
            width: ancho ? 330 : 132,
            height: ancho ? 95 : 137,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: ancho
                ? [
                    Positioned(left: 22, top: 24, child: cara),
                    if (plazo) Positioned(left: 17, top: 19, child: SizedBox(width: 56, height: 56, child: _Plazo(v.plazo, key: ValueKey('plazo${v.paso}')))),
                    if (v.boton == v.yo) const Positioned(left: 55, top: 54, child: _Reparte()),
                    Positioned(left: 90, right: 70, top: 22, child: Text(yo.fuera ? 'No vas' : mano, maxLines: 1, style: _l(14, c: _gris))),
                    Positioned(left: 90, top: 43, child: fichas),
                    if (yo.apuesta > 0) Positioned(right: 20, top: 37, child: _Apuesta(yo.apuesta, fondo: Colors.black)),
                    if (widget.gestos[v.yo] case final g?) Positioned(left: 15, top: -24, child: _Salta(key: ValueKey('yo$g'), child: _gesto(g, 60))),
                  ]
                : [
                    Positioned(top: 15, left: 6, right: 6, child: SizedBox(height: 17, child: FittedBox(fit: BoxFit.scaleDown, child: Text(yo.fuera ? 'No vas' : mano, style: _l(12, c: _gris))))),
                    Positioned(top: 39, child: cara),
                    if (plazo) Positioned(top: 34, child: SizedBox(width: 56, height: 56, child: _Plazo(v.plazo, key: ValueKey('plazo${v.paso}')))),
                    if (v.boton == v.yo) const Positioned(top: 69, left: 77, child: _Reparte()),
                    Positioned(bottom: 16, child: fichas),
                    if (yo.apuesta > 0) Positioned(right: 9, bottom: 17, child: _Apuesta(yo.apuesta, fondo: Colors.black)),
                    if (widget.gestos[v.yo] case final g?) Positioned(top: -22, child: _Salta(key: ValueKey('yo$g'), child: _gesto(g, 60))),
                  ]),
          ),
        ),
      ),
    );
  }
}

class _Reparte extends StatelessWidget {
  const _Reparte();
  @override
  Widget build(BuildContext context) => Container(width: 20, height: 20, alignment: Alignment.center, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 1.5)), child: Text('D', style: _l(10, c: Colors.black, p: FontWeight.w600).copyWith(letterSpacing: 0)));
}

class _Apuesta extends StatelessWidget {
  const _Apuesta(this.n, {super.key, this.fondo = _panel});
  final int n;
  final Color fondo;
  @override
  Widget build(BuildContext context) => Container(height: 21, constraints: const BoxConstraints(minWidth: 21), padding: EdgeInsets.symmetric(horizontal: n > 99 ? 6 : 3), decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(11)), child: Center(widthFactor: 1, child: Text('$n', style: _l(10.5, c: _limon, p: FontWeight.w600).copyWith(letterSpacing: 0))));
}

/// El aro de quien piensa. Con prisa, se va vaciando.
class _Plazo extends StatelessWidget {
  const _Plazo(this.segundos, {super.key});
  final int segundos;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 1, end: segundos > 0 ? 0 : 1), duration: Duration(seconds: segundos), builder: (_, x, _) => CustomPaint(painter: _Aro(x)));
}

class _Aro extends CustomPainter {
  const _Aro(this.x);
  final double x;
  @override
  void paint(Canvas c, Size s) => c.drawArc(Rect.fromCenter(center: s.center(Offset.zero), width: 57, height: 57), -pi / 2, 2 * pi * x, false, Paint()
    ..color = x < .25 ? _coral : _limon
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2);
  @override
  bool shouldRepaint(_Aro a) => a.x != x;
}

class _Salta extends StatelessWidget {
  const _Salta({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 260), curve: Curves.easeOutBack, builder: (_, x, w) => Opacity(opacity: x.clamp(0, 1), child: Transform.scale(scale: .7 + .3 * x, child: w)), child: child);
}

/// Una carta que llega deslizándose desde el centro de la mesa.
class _Reparto extends StatelessWidget {
  const _Reparto({super.key, required this.espera, required this.child});
  final int espera;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final total = 340 + espera;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: total), curve: Interval(espera / total, 1, curve: Curves.easeOutCubic), builder: (_, x, w) => Opacity(opacity: min(1, x * 3), child: Transform.translate(offset: Offset(50 * (1 - x), -260 * (1 - x)), child: Transform.rotate(angle: .5 * (1 - x), child: w))), child: child);
  }
}

/// Da la vuelta a la carta cuando cambia.
class _Vuelta extends StatefulWidget {
  const _Vuelta({required this.clave, required this.espera, required this.child});
  final int clave, espera;
  final Widget Function(int) child;
  @override
  State<_Vuelta> createState() => _VueltaState();
}

class _VueltaState extends State<_Vuelta> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, value: 1);
  late int _antes = widget.clave;

  @override
  void didUpdateWidget(_Vuelta a) {
    super.didUpdateWidget(a);
    if (a.clave == widget.clave) return;
    _antes = a.clave;
    _a.duration = Duration(milliseconds: 380 + widget.espera);
    _a.forward(from: 0);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        builder: (_, _) {
          final total = 380 + widget.espera, x = Interval(widget.espera / total, 1, curve: Curves.easeInOut).transform(_a.value);
          return Transform(alignment: Alignment.center, transform: Matrix4.identity()
            ..setEntry(3, 2, .0012)
            ..rotateY(x < .5 ? x * pi : (x - 1) * pi), child: widget.child(x < .5 ? _antes : widget.clave));
        },
      );
}

// ---------------------------------------------------------------- La partida

/// Une una silla (propia o de otro móvil) con la sala, la mesa y el final.
class Partida extends StatefulWidget {
  const Partida({super.key, required this.silla, required this.memoria, this.codigo});
  final Silla silla;
  final Memoria memoria;
  final String? codigo;
  @override
  State<Partida> createState() => _PartidaState();
}

class _PartidaState extends State<Partida> {
  final _g = <int, int>{};
  final _relojes = <Timer>[];
  late final StreamSubscription<(int, int)> _oye;
  Vista? _antes;
  bool _puntuada = false, _sale = false;

  Silla get s => widget.silla;
  bool get _solo => s is Anfitrion && !(s as Anfitrion).deRed;

  @override
  void initState() {
    super.initState();
    s.addListener(_cambia);
    _antes = s.vista;
    _oye = s.gestos.listen((x) {
      if (!mounted) return;
      setState(() => _g[x.$1] = x.$2);
      Sonido.toca('nota3');
      _relojes.add(Timer(const Duration(milliseconds: 2200), () => mounted ? setState(() => _g.remove(x.$1)) : null));
    });
    // La pantalla no se apaga en mitad de una mano.
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
  }

  @override
  void dispose() {
    for (final t in _relojes) {
      t.cancel();
    }
    _oye.cancel();
    s.removeListener(_cambia);
    s.dispose();
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    super.dispose();
  }

  void _cambia() {
    if (!mounted) return;
    final v = s.vista, a = _antes;
    _antes = v;
    if (v == null) _puntuada = false;
    if (v != null && v.paso != a?.paso) {
      if (a == null || v.mano != a.mano) {
        Sonido.toca('carta');
      } else if (v.comunes.length > a.comunes.length) {
        Sonido.toca('papel');
      } else if (v.fin && !a.fin) {
        v.sitios[v.yo].gana > 0 ? golpe('premio8') : Sonido.toca('clinc');
      } else if (v.ultimo case (_, final q, _)?) {
        Sonido.toca(switch (q) { 'fuera' => 'baja', 'pasa' => 'paso', 'tira' || 'cambia' => 'carta', _ => 'clinc' });
      }
      if (v.turno == v.yo && !v.fin) unawaited(HapticFeedback.mediumImpact());
      if (v.acabada && !_puntuada) {
        _puntuada = true;
        widget.memoria.ponNumero('poquer_jugadas', widget.memoria.numero('poquer_jugadas', 0) + 1);
        if (v.puestos.first == v.yo) widget.memoria.ponNumero('poquer_ganadas', widget.memoria.numero('poquer_ganadas', 0) + 1);
        final (i, n) = (v.mayorBote[0], v.mayorBote[1]);
        if (i == v.yo && n > widget.memoria.numero('poquer_bote', 0)) widget.memoria.ponNumero('poquer_bote', n);
      }
    }
    setState(() {});
  }

  void _juega(String que, int n) {
    toque(que == 'fuera' ? 'baja' : 'clinc');
    if (que == 'fuera') widget.memoria.ponNumero('poquer_tiradas', widget.memoria.numero('poquer_tiradas', 0) + 1);
    s.juega(que, n);
  }

  void _cambiaCartas(List<int> l) {
    toque('carta');
    s.cambia(l);
  }

  Future<void> _volver() async {
    // En solitario se guarda sola; con más gente, marcharse les afecta.
    if (!_solo && s.cerrada == null && !(s.vista?.acabada ?? false) && s.sala.length > 1) {
      final si = await _hoja<bool>(context, [
        Text(s is Anfitrion ? '¿Cerrar la mesa?' : '¿Levantarte de la mesa?', style: _l(20, p: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(s is Anfitrion ? 'La mesa está en tu móvil: si sales, se acaba para todos.' : 'La app seguirá jugando con tus fichas.', style: _l(15, c: _gris)),
        const SizedBox(height: 20),
        _Tecla('Seguir jugando', () => Navigator.pop(context, false), alto: 52, clara: true),
        const SizedBox(height: 10),
        _Tecla(s is Anfitrion ? 'Cerrar la mesa' : 'Levantarme', () => Navigator.pop(context, true), key: const ValueKey('irse'), alto: 52),
      ]);
      if (si != true) return;
    }
    if (!mounted) return;
    setState(() => _sale = true);
    Navigator.pop(context);
  }

  Future<void> _mas() => _hoja<void>(context, [
        _Tecla('Cómo va y qué gana a qué', () {
          Navigator.pop(context);
          ensenaManos(context, s.vista?.tipo ?? s.tipo);
        }, key: const ValueKey('manos'), alto: 52),
        const SizedBox(height: 10),
        _Tecla(Sonido.activo ? 'Apagar el sonido' : 'Encender el sonido', () {
          widget.memoria.cambiaSonido();
          Navigator.pop(context);
        }, alto: 52),
        if (s.vista case final v?) Padding(padding: const EdgeInsets.only(top: 18), child: Text('Mano ${v.mano}. Ciegas ${v.ciegas[0]} y ${v.ciegas[1]}: suben cada ${Mesa.manosPorNivel} manos.', textAlign: TextAlign.center, style: _l(14, c: _gris))),
      ]);

  Future<void> _elige() => _hoja<void>(context, [
        Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 14, children: [
          for (final (i, t) in _gestos.indexed)
            Semantics(
              button: true,
              label: t,
              child: InkResponse(
                key: ValueKey('gesto$i'),
                onTap: () {
                  Navigator.pop(context);
                  s.gesto(i);
                },
                child: _gesto(i, 62),
              ),
            ),
        ]),
      ]);

  @override
  Widget build(BuildContext context) {
    final v = s.vista;
    return PopScope(
      canPop: _sale,
      onPopInvokedWithResult: (hecho, _) => hecho ? null : _volver(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: s.cerrada != null
            ? _Hueco(titulo: '', alVolver: _volver, hijos: [const Spacer(), Text(s.cerrada!, textAlign: TextAlign.center, style: _l(18)), const Spacer(), _Tecla('Volver', _volver, key: const ValueKey('fuera'), alto: 52, clara: true)])
            : v == null
                ? _sala()
                : v.acabada
                    ? _final(v)
                    : Tapete(v: v, juega: _juega, otraMano: s.otraMano, cambia: _cambiaCartas, alTipo: () => ensenaManos(context, v.tipo), alVolver: _volver, alMas: _mas, alGesto: _elige, gestos: _g, aviso: s.reconecta ? 'Se ha cortado. Volviendo a entrar…' : null, ayuda: widget.memoria.numero('poquer_tiradas', 0) < 2),
      ),
    );
  }

  Widget _sala() {
    final a = s is Anfitrion ? s as Anfitrion : null, g = s.sala;
    return _Hueco(titulo: a != null ? 'Tu mesa' : 'En la mesa', alVolver: _volver, hijos: [
      if (widget.codigo case final c?) ...[
        const SizedBox(height: 8),
        Text('Código', style: _l(13, c: _gris)),
        FittedBox(fit: BoxFit.scaleDown, child: Text(c.split('').join(' '), key: const ValueKey('codigo'), semanticsLabel: c.split('').join(' '), style: _l(46, p: FontWeight.w500))),
        const SizedBox(height: 6),
        Text('En los otros móviles: Póker, «Unirme». Tenéis que estar en la misma wifi o en la zona wifi de uno de vosotros.', textAlign: TextAlign.center, style: _l(14, c: _gris)),
        const SizedBox(height: 26),
      ],
      if (a != null)
        _Tipos(elegido: s.tipo, alElegir: a.elige)
      else if (g.isNotEmpty)
        TextButton(key: const ValueKey('tipo'), onPressed: () => ensenaManos(context, s.tipo), child: Text('Se juega a ${s.tipo.nombre}', style: _l(16))),
      const SizedBox(height: 20),
      if (s.reconecta || g.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(g.isEmpty ? 'Entrando…' : 'Se ha cortado. Volviendo a entrar…', style: _l(15, c: _gris))),
      Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 16, children: [
        for (var i = 0; i < (a != null ? asientos : g.length); i++)
          Semantics(
            button: a != null && (i >= g.length || g[i]['app'] == true),
            label: i < g.length ? '${g[i]['nombre']}${g[i]['app'] == true ? ', juega la app${a != null ? '. Quitar' : ''}' : ''}' : 'Sitio libre. Poner a la app',
            excludeSemantics: true,
            child: GestureDetector(
              key: ValueKey('sitio$i'),
              onTap: a == null ? null : () {
                toque();
                i < g.length ? a.quitaApp(i) : a.ponApp();
              },
              child: Container(
                width: 98,
                height: 112,
                decoration: BoxDecoration(color: i < g.length ? _panel : const Color(0xFF131316), borderRadius: BorderRadius.circular(22)),
                child: i < g.length
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [_cara(g[i]['cara'] as int, 48), const SizedBox(height: 6), Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: FittedBox(child: Text('${g[i]['nombre']}', style: _l(14)))), Text(g[i]['app'] == true ? 'la app' : '', style: _l(11, c: _gris))])
                    : Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_rounded, color: _gris, size: 26), Text('la app', style: _l(12, c: _gris))]),
              ),
            ),
          ),
      ]),
      const Spacer(),
      const SizedBox(height: 20),
      if (a != null)
        _Tecla(g.length < 2 ? 'Esperando gente…' : 'Empezar', g.length < 2 ? null : a.empieza, key: const ValueKey('empezar'), alto: 54, clara: true)
      else
        Text('Empieza cuando quiera quien abrió la mesa.', textAlign: TextAlign.center, style: _l(14, c: _gris)),
    ]);
  }

  Widget _final(Vista v) {
    final p = v.puestos, l = v.sitios, mio = p.indexOf(v.yo) + 1, a = s is Anfitrion ? s as Anfitrion : null;
    String quien(int i) => i == v.yo ? 'tú' : l[i].nombre;
    return _Hueco(titulo: '', alVolver: _volver, hijos: [
      _cara(l[p.first].cara, 104),
      const SizedBox(height: 14),
      Text(mio == 1 ? 'Te lo has llevado todo' : (v.sitios[p.first].fichas == l.fold(0, (n, x) => n + x.fichas) ? '${l[p.first].nombre} se lo lleva todo' : 'Te has quedado sin fichas'), textAlign: TextAlign.center, style: _l(24, p: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(mio == 1 ? 'En ${v.mano} manos' : 'Has quedado en el puesto $mio de ${p.length}', style: _l(15, c: _gris)),
      const SizedBox(height: 22),
      for (final (k, i) in p.indexed)
        Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(color: i == v.yo ? _panel : const Color(0xFF131316), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [SizedBox(width: 24, child: Text('${k + 1}', style: _l(15, c: _gris))), _cara(l[i].cara, 34), const SizedBox(width: 12), Expanded(child: Text(l[i].nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: _l(16))), Text('${l[i].fichas}', style: _l(16, c: k == 0 ? _limon : _gris))]),
        ),
      const SizedBox(height: 14),
      if (v.mayorBote[0] >= 0) _dato('Mayor bote', '${v.mayorBote[1]}, ${quien(v.mayorBote[0])}'),
      if (v.farol.isNotEmpty) _dato('Mejor farol', '${v.farol[1]} con carta alta, ${quien(v.farol[0])}'),
      const Spacer(),
      const SizedBox(height: 18),
      if (a != null)
        _Tecla(a.deRed ? 'Otra partida' : 'Revancha', a.revancha, key: const ValueKey('revancha'), alto: 54, clara: true)
      else
        Text('Quien abrió la mesa puede empezar otra.', textAlign: TextAlign.center, style: _l(14, c: _gris)),
    ]);
  }

  Widget _dato(String a, String b) => Padding(padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4), child: Row(children: [Text(a, style: _l(14, c: _gris)), const SizedBox(width: 12), Expanded(child: Text(b, textAlign: TextAlign.right, style: _l(14)))]));
}

/// Pantalla negra con volver arriba y contenido que, si no cabe, se desplaza.
class _Hueco extends StatelessWidget {
  const _Hueco({required this.titulo, required this.alVolver, required this.hijos});
  final String titulo;
  final VoidCallback alVolver;
  final List<Widget> hijos;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Row(children: [IconButton(key: const ValueKey('volver'), tooltip: 'Volver', onPressed: alVolver, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 23)), Expanded(child: Text(titulo, textAlign: TextAlign.center, style: _l(17, p: FontWeight.w600))), const SizedBox(width: 48)]),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, k) => SingleChildScrollView(
                    child: ConstrainedBox(constraints: BoxConstraints(minHeight: k.maxHeight), child: IntrinsicHeight(child: Padding(padding: const EdgeInsets.fromLTRB(30, 8, 30, 24), child: Column(children: hijos)))),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

Future<T?> _hoja<T>(BuildContext context, List<Widget> hijos) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF131316),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (_) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(26, 28, 26, 24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: hijos))),
    );

/// Los seis tipos, en dos columnas, y debajo de qué va el elegido.
class _Tipos extends StatelessWidget {
  const _Tipos({required this.elegido, required this.alElegir});
  final Tipo elegido;
  final void Function(Tipo) alElegir;
  @override
  Widget build(BuildContext context) {
    Widget uno(Tipo t) {
      final si = t == elegido;
      return Expanded(
        child: Semantics(
          button: true,
          selected: si,
          label: '${t.nombre}. ${t.lema}',
          excludeSemantics: true,
          child: GestureDetector(
            key: ValueKey('tipo_${t.name}'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              toque();
              alElegir(t);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(color: si ? _panel : const Color(0xFF131316), borderRadius: BorderRadius.circular(18), border: Border.all(color: si ? _limon : const Color(0xFF131316), width: 1.5)),
              child: Row(children: [
                SizedBox(width: 38, height: 30, child: _Muestra(t)),
                const SizedBox(width: 7),
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(t.nombre, maxLines: 1, style: _l(15, c: si ? Colors.white : _gris, p: si ? FontWeight.w600 : FontWeight.w400)))),
              ]),
            ),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < Tipo.values.length; i += 2) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [uno(Tipo.values[i]), const SizedBox(width: 8), uno(Tipo.values[i + 1])])),
      TextButton(key: const ValueKey('como_va'), onPressed: () => ensenaManos(context, elegido), child: Column(children: [Text(elegido.lema, textAlign: TextAlign.center, style: _l(14)), const SizedBox(height: 2), Text('Ver cómo va', style: _l(13, c: _gris))])),
    ]);
  }
}

/// Tantas cartitas como te dan en cada tipo.
class _Muestra extends StatelessWidget {
  const _Muestra(this.t);
  final Tipo t;
  @override
  Widget build(BuildContext context) {
    final l = switch (t) { Tipo.texas => const [48, 45], Tipo.cinco => const [32, 37, 40, 47, 48], Tipo.omaha => const [48, 49, 44, 45], Tipo.corta => const [16, 21], Tipo.pina => const [36, 41, 44], Tipo.mixta => const [48, -1] };
    return Stack(children: [for (final (k, c) in l.indexed) Positioned(left: k * 16 / (l.length - 1), child: Naipe(c, ancho: 21, alto: 30, abanico: true, sombra: k > 0))]);
  }
}

/// De qué va un tipo y las diez manos, de más a menos.
Future<void> ensenaManos(BuildContext context, [Tipo tipo = Tipo.texas]) => _hoja<void>(context, [
      Text(tipo.nombre, style: _l(21, p: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(tipo.texto, style: _l(15)),
      const SizedBox(height: 18),
      Text('Qué gana a qué', style: _l(17, p: FontWeight.w600)),
      const SizedBox(height: 2),
      Text('Arriba, la que gana a todas.', style: _l(14, c: _gris)),
      const SizedBox(height: 10),
      for (final (t, c) in [
        ('Escalera real', [49, 45, 41, 37, 33]),
        ('Escalera de color', [32, 28, 24, 20, 16]),
        ('Póker', [36, 37, 38, 39, 21]),
        if (tipo == Tipo.corta) ('Color', [50, 38, 26, 22, 18]),
        ('Full', [44, 45, 46, 20, 21]),
        if (tipo != Tipo.corta) ('Color', [50, 38, 26, 14, 2]),
        ('Escalera', [32, 29, 26, 23, 17]),
        ('Trío', [24, 25, 26, 45, 19]),
        ('Dobles parejas', [40, 41, 16, 17, 27]),
        ('Pareja', [36, 39, 29, 22, 19]),
        ('Carta alta', [48, 37, 26, 23, 16]),
      ])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [Expanded(child: Text(t, style: _l(15))), for (final x in c) Padding(padding: const EdgeInsets.only(left: 3), child: Naipe(x, ancho: 27, alto: 38))]),
        ),
      const SizedBox(height: 14),
      _Tecla('Entendido', () => Navigator.pop(context), key: const ValueKey('entendido'), alto: 52, clara: true),
    ]);

// ---------------------------------------------------------------- Sentarse

class PoquerPantalla extends StatefulWidget {
  const PoquerPantalla({super.key, required this.memoria, this.azar});
  final Memoria memoria;
  final Random? azar;
  @override
  State<PoquerPantalla> createState() => _PoquerPantallaState();
}

class _PoquerPantallaState extends State<PoquerPantalla> {
  Memoria get m => widget.memoria;
  late final _nombre = TextEditingController(text: Yo.nombreEn(m));
  late Tipo _tipo = Tipo.values[m.numero('poquer_tipo', 0).clamp(0, Tipo.values.length - 1)];
  late int _c = m.numero('poquer_cara', 0), _rivales = m.numero('poquer_rivales', 5).clamp(1, 5);
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Yo get _yo => Yo.de(m, _nombre.text);

  Future<void> _abre(Silla s, [String? codigo]) async {
    toque();
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Partida(silla: s, memoria: m, codigo: codigo)));
    if (mounted) setState(() => _error = null);
  }

  void _guarda(String? x) => m.guarda('poquer', x);
  void _elige(Tipo t) {
    m.ponNumero('poquer_tipo', t.index);
    setState(() => _tipo = t);
  }

  void _solo() => _abre(Anfitrion(_yo, rivales: _rivales, tipo: _tipo, azar: widget.azar, alGuardar: _guarda)..empieza());
  void _sigue() {
    try {
      _abre(Anfitrion.sigue(_yo, jsonDecode(m.aMedias('poquer')!) as Mensaje, alGuardar: _guarda));
    } catch (_) {
      _guarda(null);
      setState(() => _error = 'Esa partida no se puede recuperar.');
    }
  }

  bool _conNombre() {
    if (_nombre.text.trim().isNotEmpty) return true;
    setState(() => _error = 'Escribe tu nombre para que sepan quién eres.');
    return false;
  }

  Future<void> _mesa() async {
    if (!_conNombre()) return;
    final r = await redes();
    if (!mounted) return;
    if (r.isEmpty) return setState(() => _error = 'No estás en ninguna wifi. Conéctate a una o comparte la de tu móvil.');
    final a = Anfitrion(_yo, tipo: _tipo);
    try {
      await a.abre();
    } catch (_) {
      a.dispose();
      if (mounted) setState(() => _error = 'No se ha podido abrir la mesa. Prueba otra vez en unos segundos.');
      return;
    }
    if (!mounted) return a.dispose();
    await _abre(a, codigoDe(r.first));
  }

  Future<void> _une() async {
    if (!_conNombre()) return;
    final a = await Navigator.push<InternetAddress>(context, MaterialPageRoute(builder: (_) => const Buscar()));
    if (a != null && mounted) await _abre(Invitado(_yo, a));
  }

  Future<void> _eligeCara() async {
    final i = await _hoja<int>(context, [
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 12, children: [
        for (var i = 0; i < cuantasCaras; i++) Semantics(button: true, label: 'Cara ${i + 1}', child: InkResponse(key: ValueKey('cara$i'), onTap: () => Navigator.pop(context, i), child: _cara(i, 62))),
      ]),
    ]);
    if (i == null || !mounted) return;
    m.ponNumero('poquer_cara', i);
    setState(() => _c = i);
  }

  @override
  Widget build(BuildContext context) {
    final van = m.numero('poquer_jugadas', 0);
    return Scaffold(
      backgroundColor: Colors.black,
      body: _Hueco(titulo: 'Póker', alVolver: () => Navigator.pop(context), hijos: [
        const Spacer(),
        Semantics(button: true, label: 'Cambiar de cara', child: InkResponse(key: const ValueKey('cara'), onTap: _eligeCara, child: _cara(_c, 76))),
        const SizedBox(height: 4),
        SizedBox(
          width: 220,
          child: TextField(
            key: const ValueKey('nombre'),
            controller: _nombre,
            textAlign: TextAlign.center,
            maxLength: 12,
            textCapitalization: TextCapitalization.words,
            cursorColor: Colors.white,
            style: _l(24, p: FontWeight.w500),
            decoration: InputDecoration(hintText: 'Tu nombre', hintStyle: _l(24, c: const Color(0xFF6E6E75), p: FontWeight.w500), counterText: '', border: InputBorder.none),
            onChanged: (_) => _error == null ? null : setState(() => _error = null),
            onEditingComplete: () {
              m.guarda('poquer_nombre', _nombre.text.trim());
              FocusScope.of(context).unfocus();
            },
          ),
        ),
        Text(van == 0 ? 'Toca la cara para cambiarla' : '${m.numero('poquer_ganadas', 0)} ganadas de $van · Mayor bote ${m.numero('poquer_bote', 0)}', textAlign: TextAlign.center, style: _l(13, c: _gris)),
        const Spacer(),
        if (_error case final e?) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(e, textAlign: TextAlign.center, style: _l(14, c: _limon))),
        const SizedBox(height: 16),
        _Tipos(elegido: _tipo, alElegir: _elige),
        const SizedBox(height: 14),
        Align(alignment: Alignment.centerLeft, child: Text('A solas, sin internet', style: _l(16, p: FontWeight.w600))),
        Row(children: [
          Expanded(child: Text('Rivales de la app', style: _l(13, c: _gris))),
          for (var i = 1; i <= 5; i++)
            Semantics(
              button: true,
              selected: i == _rivales,
              label: '$i',
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('rivales$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  m.ponNumero('poquer_rivales', i);
                  setState(() => _rivales = i);
                },
                child: Container(width: 28, height: 40, alignment: Alignment.center, child: Text('$i', textScaler: TextScaler.noScaling, style: _l(16, c: i == _rivales ? _limon : const Color(0xFF85858C), p: i == _rivales ? FontWeight.w600 : FontWeight.w400))),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        if (m.aMedias('poquer') != null) ...[_Tecla('Seguir la partida', _sigue, key: const ValueKey('seguir'), alto: 58, clara: true), const SizedBox(height: 10)],
        _Tecla(m.aMedias('poquer') != null ? 'Partida nueva' : 'Jugar ahora', _solo, key: const ValueKey('solo'), alto: 58, clara: m.aMedias('poquer') == null),
        const SizedBox(height: 24),
        Align(alignment: Alignment.centerLeft, child: Text('Con amigos, cada persona con su móvil', style: _l(16, p: FontWeight.w600))),
        const SizedBox(height: 10),
        Row(children: [Expanded(child: _Tecla('Abrir mesa', _mesa, key: const ValueKey('abrir'), alto: 54)), const SizedBox(width: 10), Expanded(child: _Tecla('Unirme', _une, key: const ValueKey('unirme'), alto: 54))]),
        const SizedBox(height: 18),
        Text('Las fichas son de mentira.', style: _l(12, c: const Color(0xFF85858C))),
      ]),
    );
  }
}

/// Busca mesas abiertas en la wifi. Si no aparece, se entra con el código.
class Buscar extends StatefulWidget {
  const Buscar({super.key, this.con = _mesas, this.mias = redes});
  static Future<List<Hallada>> _mesas() => busca(puerto);
  final Future<List<Hallada>> Function() con;
  final Future<List<InternetAddress>> Function() mias;
  @override
  State<Buscar> createState() => _BuscarState();
}

class _BuscarState extends State<Buscar> {
  late final _r = Rastreador(con: widget.con, mias: widget.mias)..addListener(() => setState(() {}));

  @override
  void dispose() {
    _r.dispose();
    super.dispose();
  }

  Future<void> _codigo(String c) async {
    final a = await _r.codigo(c);
    if (a != null && mounted) Navigator.pop(context, a);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: _Hueco(titulo: 'Unirme', alVolver: () => Navigator.pop(context), hijos: [
          const SizedBox(height: 24),
          for (final h in _r.hay)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: _panel,
                borderRadius: BorderRadius.circular(22),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('mesa_${h.nombre}'),
                  onTap: () => Navigator.pop(context, h.donde),
                  child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [_cara(h.cara, 48), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('La mesa de ${h.nombre}', style: _l(17, p: FontWeight.w500)), Text(h.empezada ? 'Ya han empezado' : '${h.cuantos} de $asientos en la mesa', style: _l(13, c: _gris))])), const Icon(Icons.arrow_forward_rounded, color: Colors.white)])),
                ),
              ),
            ),
          if (_r.hay.isEmpty) ...[
            if (!_r.sinRed) const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)),
            const SizedBox(height: 18),
            Text(_r.sinRed ? 'No estás en ninguna wifi. Conéctate a la misma que tus amigos, o a la que comparta uno de ellos desde su móvil.' : 'Buscando mesas en esta wifi…', textAlign: TextAlign.center, style: _l(15, c: _gris)),
          ],
          const Spacer(),
          const SizedBox(height: 30),
          Text('¿No aparece? Escribe el código de su pantalla', textAlign: TextAlign.center, style: _l(14, c: _gris)),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('escribe'),
            textAlign: TextAlign.center,
            maxLength: 4,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            cursorColor: Colors.white,
            style: _l(30, p: FontWeight.w500).copyWith(letterSpacing: 10),
            decoration: InputDecoration(counterText: '', filled: true, fillColor: _panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
            onChanged: _codigo,
          ),
          if (_r.error case final e?) Padding(padding: const EdgeInsets.only(top: 12), child: Text(e, textAlign: TextAlign.center, style: _l(14, c: _limon))),
          const SizedBox(height: 40),
        ]),
      );
}
