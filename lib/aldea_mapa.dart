/// El mundo de Empalizada visto desde arriba: nieve, pinos negros, casas con luz dentro y gente que va a lo suyo.
///
/// Casi todo en blanco, negro y azul gris. El color se guarda para lo que importa: el fuego, los interiores,
/// la ropa de cada oficio, la fiebre (verde) y la sangre (roja).
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_dibujos.dart';
import 'aldea_reglas.dart';

export 'aldea_dibujos.dart';

/// Lo que se ve: la aldea y desde dónde se mira.
class Mundo extends ChangeNotifier {
  Mundo(this.a, this.semilla);
  final Aldea a;
  final int semilla;

  /// Dónde estaba cada cual antes del último paso, para que ande sin saltos.
  Map<int, Punto> antes = {};
  double parte = 1, reloj = 0;

  /// Centro de la vista, en casillas, y píxeles de pantalla por píxel de dibujo.
  Punto mira = centro;
  double escala = 0;

  /// Casillas que se puede bajar de más, cuando una tarjeta tapa la parte de abajo.
  double margen = 0;
  int elegida = -1;
  void avisa() => notifyListeners();

  void avanza() {
    antes = {for (final p in a.gente) p.id: p.sitio, for (final x in a.zombis) x.id: x.sitio};
    a.tic();
  }

  Punto donde(int id, Punto s) {
    final b = antes[id];
    if (b == null || b.a(s) > 4) return s;
    return Punto(b.x + (s.x - b.x) * parte, b.y + (s.y - b.y) * parte);
  }

  double minima(Size s) => s.shortestSide / ancho;
  void encuadra(Size s) {
    if (escala == 0) escala = max(minima(s), s.shortestSide / (24.5 * pz));
    escala = escala.clamp(minima(s), 6);
    final w = min(lado / 2, s.width / escala / pz / 2), h = min(lado / 2, s.height / escala / pz / 2);
    mira = Punto(mira.x.clamp(w, lado - w), mira.y.clamp(h, lado - h + margen));
  }

  /// De la pantalla al mapa.
  Punto alMapa(Offset o, Size s) => Punto(mira.x + (o.dx - s.width / 2) / escala / pz, mira.y + (o.dy - s.height / 2) / escala / pz);
  Persona? enPunto(Punto toque) {
    // Se toca el cuerpo, que queda por encima de los pies.
    final q = Punto(toque.x, toque.y + .7);
    Persona? r;
    for (final p in a.gente) {
      final d = donde(p.id, p.sitio).a(q);
      if (d < max(1.3, 22 / escala / pz) && (r == null || d < donde(r.id, r.sitio).a(q))) r = p;
    }
    return r;
  }
}

/// Desde este acercamiento se ven las casas por dentro.
const cerca = 2.7;

class MapaPintor extends CustomPainter {
  MapaPintor(this.m, {this.quieto = false}) : super(repaint: m);
  final Mundo m;

  /// Sin nieve que cae, para quien pide menos movimiento.
  final bool quieto;
  static final _q = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  bool shouldRepaint(MapaPintor o) => o.m != m;
  @override
  void paint(Canvas c, Size s) {
    m.encuadra(s);
    final a = m.a, e = m.escala, vista = Rect.fromCenter(center: Offset(m.mira.x * pz, m.mira.y * pz), width: s.width / e + 40, height: s.height / e + 60);
    c.save();
    c.clipRect(Offset.zero & s);
    final verde = a.dia > finInvierno, nubes = m.reloj;
    c.drawRect(Offset.zero & s, Paint()..color = verde ? const Color(0xFF9DBB5C) : nieve);
    c.translate(s.width / 2, s.height / 2);
    c.scale(e);
    c.translate(-m.mira.x * pz, -m.mira.y * pz);
    c.drawImage(Dibujos.terreno(m.semilla, verde: verde), Offset.zero, _q);
    void pon(ui.Image i, double x, double y) {
      if (vista.contains(Offset(x, y))) c.drawImage(i, Offset((x - i.width / 2).roundToDouble(), (y - i.height).roundToDouble()), _q);
    }

    // La flota crece con lo que sabéis: balsa, bote y velero.
    final barco = a.sabe(Invento.barca) ? 2 : a.sabe(Invento.redes) ? 1 : 0, vaiven = sin(nubes * 1.3) * .8;
    if (barco == 2 || a.cuantos(Oficio.pescador) > 0) {
      final x = (barco == 0 ? 11.2 : 8.5) * pz + (barco == 2 ? sin(nubes * .12) * 22 : 0), y = (barco == 0 ? 47.5 : 49) * pz + vaiven;
      c.drawRect(Rect.fromLTWH(x - 14, y - 2, 28, 3), Paint()..color = const Color(0x553B7391));
      pon(Dibujos.de('barco$barco'), x, y);
    }
    for (final t in a.tumbas) {
      pon(Dibujos.de('tumba'), t.x * pz, t.y * pz);
    }
    // El suelo pisado de dentro.
    c.drawRect(const Rect.fromLTRB(muroA * pz, muroA * pz, muroB * pz, muroB * pz), Paint()..color = const Color(0x33A08C78));
    for (final r in const [Rect.fromLTRB(26.9 * pz, muroA * pz, 28.9 * pz, muroB * pz), Rect.fromLTRB(muroA * pz, 27.2 * pz, muroB * pz, 29 * pz)]) {
      c.drawRect(r, Paint()..color = const Color(0x24A07850));
    }

    // Todo lo que tiene altura se pinta por orden de profundidad.
    final cosas = <(double, void Function())>[];
    for (final h in a.casas) {
      final x = h.sitio.x * pz, y = h.sitio.y * pz;
      if (h.que == Edificio.hoguera) {
        final frio = a.madera <= 0;
        cosas.add((y, () => pon(Dibujos.de(frio ? 'brasas' : 'fuego${(m.reloj * 6).floor() % 2}'), x, y + 8)));
        continue;
      }
      // De cerca se levanta el tejado y se ve quién hay dentro.
      final dentro = h.hecha && e >= cerca && h.que != Edificio.tienda && h.que != Edificio.torre;
      final i = dentro ? Dibujos.interior(h.que) : Dibujos.edificio(h.que, parte: h.hecha ? 4 : ((1 - h.falta / h.que.obra) * 4).floor().clamp(0, 3)), b = y + 11;
      cosas.add((dentro ? b - i.height : b, () {
        for (var k = 0; k < 7; k++) {
          c.drawRect(Rect.fromLTWH(x - i.width / 2 - 1 - k, b - 8 + k * 1.0, i.width - 1, 2), Paint()..color = const Color(0x3A3D5A78));
        }
        pon(i, x, b);
        if (h.hecha && (h.que == Edificio.cabana || h.que == Edificio.taller) && a.madera > 0 && !quieto) {
          for (var k = 0; k < 3; k++) {
            final t = (m.reloj * .35 + k / 3 + h.parcela * .17) % 1;
            c.drawRect(Rect.fromLTWH(x + (h.que == Edificio.taller ? -12 : 9) + sin(t * 5) * 2, b - i.height - t * 16, 2 + t * 3, 2 + t * 3), Paint()..color = humo.withValues(alpha: .7 * (1 - t)));
          }
        }
      }));
    }
    for (final t in a.muro) {
      final x = t.sitio.x * pz, y = t.sitio.y * pz, puerta = t.sitio.x == 28 || t.sitio.y == 28;
      cosas.add((y + 4, () => pon(Dibujos.de(puerta && !t.roto ? 'jamba' : t.roto ? 'poste2' : t.vida < .5 ? 'poste1' : 'poste'), x, y + 5)));
    }
    // El trineo de carga, y la máquina de la época en cada puerta.
    cosas.add((41.5 * pz, () => pon(Dibujos.de('trineo'), 31.5 * pz, 41.5 * pz)));
    final maquina = a.sabe(Invento.polvora) ? 2 : a.sabe(Invento.ballestas) ? 1 : a.sabe(Invento.hachas) || a.sabe(Invento.murallas) ? 0 : -1;
    if (maquina >= 0) {
      for (final (x, y) in const [(30.2, 19.6), (30.2, 37.4)]) {
        cosas.add((y * pz, () => pon(Dibujos.de('maquina$maquina'), x * pz, y * pz)));
      }
    }
    final anda = (m.reloj * 6).floor(), conocidas = {for (final f in a.conocidas) f.bando};
    for (final p in a.gente) {
      final s = m.donde(p.id, p.sitio), x = s.x * pz, y = s.y * pz + 4, va = p.destino != null && p.sitio.a(p.destino!) > .2, q = p.destino ?? p.sitio;
      cosas.add((y, () {
        if (p.id == m.elegida) c.drawOval(Rect.fromCenter(center: Offset(x, y - 1), width: 19, height: 8), Paint()..color = brasa..style = PaintingStyle.stroke..strokeWidth = 1.5);
        final cama = !va && (p.hace == Hace.duerme || p.hace == Hace.cama), pelea = p.hace == Hace.pelea, faena = p.hace == Hace.trabaja && !va;
        if (!cama) c.drawOval(Rect.fromCenter(center: Offset(x - 2, y - .5), width: 13, height: 4), Paint()..color = const Color(0x503D5A78));
        final bota = p.hace == Hace.fuego && p.globo == 'fiesta' && (anda + p.id).isEven ? 2.0 : 0.0;
        final protesta = p.rebelde || p.huelga >= a.dia && p.hace == Hace.protesta;
        // Mira hacia donde va. Quieto junto al fuego, hacia el fuego.
        final dx = va ? q.x - p.sitio.x : p.hace == Hace.fuego ? centro.x - p.sitio.x : (p.id.isEven ? 1.0 : -1.0), arriba = va && p.sitio.y - q.y > (dx.abs() + .3) * 1.4;
        pon(
          Dibujos.persona(
            p,
            paso: va ? 1 + (anda + p.id) % 2 : 0,
            cama: cama,
            izquierda: dx < 0,
            espaldas: arriba,
            arma: !cama && !protesta && (p.oficio == Oficio.guardia || pelea) ? a.mejorArma : null,
            util: p.hace == Hace.trabaja,
            golpe: (faena || pelea && !va) && (nubes * 2.4 + p.id * .7).floor().isEven,
            panuelo: p.bando != null && conocidas.contains(p.bando) ? Color(p.bando!.color) : null,
          ),
          x,
          y - bota + (cama ? 0 : 1),
        );
        if (protesta && !cama) pon(Dibujos.de(a.guerra ? 'antorcha' : 'pancarta'), x + 6, y - 12);
      }));
    }
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio);
      cosas.add((s.y * pz + 4, () {
        c.drawOval(Rect.fromCenter(center: Offset(s.x * pz - 2, s.y * pz + 3.5), width: x.tipo == Muerto.bruto ? 20 : 13, height: 4), Paint()..color = const Color(0x503D5A78));
        pon(Dibujos.zombi((m.reloj * (x.tipo == Muerto.corredor ? 5 : 2.5) + x.id).floor() % 2, x.tipo, x.id, s.x > centro.x), s.x * pz, s.y * pz + 5);
      }));
    }
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }
    for (final (de, al, arma, cuando) in a.disparos) {
      if (cuando < a.paso - 1) continue;
      final f = Offset(de.x * pz, de.y * pz - 2), g = Offset(al.x * pz, al.y * pz - 2);
      c.drawLine(arma == Arma.mosquete ? f : Offset.lerp(f, g, .55)!, g, Paint()..color = arma == Arma.mosquete ? brasa : tintaA..strokeWidth = 1);
      c.drawRect(Rect.fromCenter(center: g, width: 3, height: 3), Paint()..color = rojoA);
    }
    _noche(c, a, vista);
    // Los ojos de los muertos se ven aunque no haya luz.
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio), i = s.x > centro.x, grande = x.tipo == Muerto.bruto;
      for (final d in grande ? const [-3.0, 1.0] : x.tipo == Muerto.corredor ? const [1.0, 3.0] : const [0.0, 2.0]) {
        c.drawRect(Rect.fromLTWH((s.x * pz + (i ? -d - 1 : d)).roundToDouble(), (s.y * pz + (grande ? -10 : -8)).roundToDouble(), 1, 1), Paint()..color = const Color(0xFFFF4B4B));
      }
      if (e < 1.2) c.drawCircle(Offset(s.x * pz, s.y * pz), 4 / e, Paint()..color = rojoA);
    }
    // Los bocadillos, por encima de la noche: se tienen que leer siempre.
    if (e > 1.2) {
      for (final p in a.gente) {
        final g = p.enferma ? 'fiebre' : p.globoHasta > a.paso ? p.globo : p.mordida >= 0 ? 'sangre' : '';
        if (g.isEmpty) continue;
        final s = m.donde(p.id, p.sitio), x = s.x * pz + 9, y = s.y * pz - 15;
        if (!vista.contains(Offset(x, y))) continue;
        c.drawRect(Rect.fromLTWH(x - 6, y - 10, 11, 11), Paint()..color = tintaA);
        c.drawRect(Rect.fromLTWH(x - 5, y - 9, 9, 9), Paint()..color = Colors.white);
        c.drawImage(Dibujos.de(g), Offset(x - 4, y - 8), _q);
      }
    }
    c.restore();
    if (a.ventisca) c.drawRect(Offset.zero & s, Paint()..color = Colors.white.withValues(alpha: .28));
    if (!quieto) {
      final f = Paint()..color = (a.ventisca ? sombraNieve : Colors.white).withValues(alpha: .85), n = a.dia > finInvierno ? 0 : a.ventisca ? 190 : 46, viento = a.ventisca ? 240.0 : 9.0, cae = a.ventisca ? 2.5 : 1.0;
      for (var k = 0; k < n; k++) {
        final v = 22 + k % 5 * 9, x = (k * 97.3 + m.reloj * viento + sin(m.reloj + k) * 8) % s.width, y = (k * 53.7 + m.reloj * v * cae) % s.height;
        c.drawRect(Rect.fromLTWH(x, y, a.ventisca ? 9.0 + k % 9 : 2.0 + k % 2, 2.0 + k % 2), f);
      }
    }
  }

  /// De noche solo se ve lo que alumbra el fuego.
  void _noche(Canvas c, Aldea a, Rect vista) {
    final h = a.hora, n = h >= 21 || h < 5 ? 1.0 : h >= 18 ? (h - 18) / 3 : h < 8 ? (8 - h) / 3 : 0.0;
    if (n <= 0) return;
    c.saveLayer(vista, Paint());
    c.drawRect(vista, Paint()..color = const Color(0xFF111A3C).withValues(alpha: .74 * n));
    void luz(double x, double y, double r, double f) => c.drawCircle(Offset(x, y), r, Paint()..blendMode = BlendMode.dstOut..shader = ui.Gradient.radial(Offset(x, y), r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .6), Colors.transparent], const [0, .45, 1]));
    if (a.madera > 0) {
      luz(28 * pz, 27 * pz, 78 + 2 * sin(m.reloj * 7), .95);
      for (final x in a.casas) {
        if (x.hecha && x.que != Edificio.hoguera) luz(x.sitio.x * pz, x.sitio.y * pz, x.que == Edificio.torre ? 44 : 26, .7);
      }
    }
    for (final p in const [Punto(28, 17), Punto(28, 39), Punto(17, 28), Punto(39, 28)]) {
      luz(p.x * pz, p.y * pz, 24, .6);
    }
    c.restore();
    if (a.madera > 0) {
      c.drawCircle(const Offset(28 * pz, 27.5 * pz), 60, Paint()..blendMode = BlendMode.softLight..shader = ui.Gradient.radial(const Offset(28 * pz, 27.5 * pz), 60, [brasa.withValues(alpha: .8 * n), Colors.transparent]));
    }
  }
}

/// Una persona suelta, para las listas y las fichas.
class Retrato extends StatelessWidget {
  const Retrato(this.p, this.tam, {super.key});
  final Persona p;
  final double tam;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(tam), painter: _RetratoPintor(Dibujos.persona(p)));
}

/// Solo el busto, sin el margen que la imagen guarda para las herramientas.
class _RetratoPintor extends CustomPainter {
  _RetratoPintor(this.i);
  final ui.Image i;
  @override
  void paint(Canvas c, Size s) => c.drawImageRect(i, const Rect.fromLTWH(4, 7, 19, 19), Offset.zero & s, Paint()..filterQuality = FilterQuality.none);
  @override
  bool shouldRepaint(_RetratoPintor o) => o.i != i;
}
