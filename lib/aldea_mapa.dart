/// El mundo de Empalizada: una isla en maqueta que flota, con sus casas, su muro y su gente a lo suyo.
///
/// Aquí solo se coloca y se ordena. Los edificios y el suelo están en `aldea_maqueta`, y la gente, en `aldea_dibujos`.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_dibujos.dart';
import 'aldea_maqueta.dart';
import 'aldea_reglas.dart';

export 'aldea_dibujos.dart';
export 'aldea_maqueta.dart' show Maquetas;

/// Lo que se ve: la aldea y desde dónde se mira.
class Mundo extends ChangeNotifier {
  Mundo(this.a, this.semilla, {this.lejos = false});
  final Aldea a;
  final int semilla;

  /// Empieza enseñando la isla entera, para la portada.
  final bool lejos;

  /// Dónde estaba cada cual antes del último paso, para que ande sin saltos.
  Map<int, Punto> antes = {};
  double parte = 1, reloj = 0;

  /// Centro de la vista, en píxeles de dibujo, y píxeles de pantalla por píxel de dibujo.
  Offset vista = iso(const Punto(28, 28));
  double escala = 0;

  /// Lo que se puede bajar de más, en píxeles de pantalla, cuando una tarjeta tapa la parte de abajo.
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

  /// Lleva la vista a un sitio, que queda `sube` píxeles de pantalla por encima del centro.
  void mira(Punto p, {double sube = 0}) => vista = iso(p) + Offset(0, escala > 0 ? sube / escala : 0);
  void arrastra(Offset d) => vista -= d / escala;
  void encuadra(Size s) {
    final minima = min(s.width / 940, s.height / 620);
    if (escala == 0) escala = lejos ? minima : max(minima, min(s.width, s.height * .8) / 232);
    escala = escala.clamp(minima, 6);
    final w = max(0.0, 480 - s.width / escala / 2), h = s.height / escala / 2, sobra = 70 / escala;
    vista = Offset(vista.dx.clamp(-w, w), h * 2 > 560 ? 236 + (margen > 0 ? margen / escala / 2 : 0) : vista.dy.clamp(h - 40 - sobra, 500 - h + sobra + margen / escala));
  }

  Offset alDibujo(Offset o, Size s) => vista + (o - s.center(Offset.zero)) / escala;
  Persona? enPunto(Offset toque) {
    Persona? r;
    var m = max(13.0, 24 / escala);
    for (final p in a.gente) {
      // Se toca el cuerpo, que queda por encima de los pies.
      final d = (iso(donde(p.id, p.sitio), 9) - toque).distance;
      if (d < m) {
        m = d;
        r = p;
      }
    }
    return r;
  }
}

/// Desde este acercamiento se ven las casas por dentro.
const cerca = 2.4;

/// Los sitios de la ruina: qué, dónde.
const _ruinas = [(0, 44.4, 4.4), (1, 51.8, 11.6), (2, 45.4, 13.2), (3, 49.4, 5.6)];

class MapaPintor extends CustomPainter {
  MapaPintor(this.m, {this.quieto = false}) : super(repaint: m);
  final Mundo m;

  /// Sin nieve que cae, para quien pide menos movimiento.
  final bool quieto;

  @override
  bool shouldRepaint(MapaPintor o) => o.m != m;
  @override
  void paint(Canvas c, Size s) {
    m.encuadra(s);
    final a = m.a, e = m.escala, vista = Rect.fromCenter(center: m.vista, width: s.width / e, height: s.height / e), amplia = vista.inflate(70), verde = a.dia > finInvierno;
    // De lejos se suaviza; de cerca, píxel puro.
    final q = Paint()
      ..isAntiAlias = false
      ..filterQuality = e < 1.05 ? FilterQuality.medium : FilterQuality.none;
    c.save();
    c.clipRect(Offset.zero & s);
    _cielo(c, s, a, verde);
    c.translate(s.width / 2, s.height / 2);
    c.scale(e);
    c.translate(-m.vista.dx, -m.vista.dy);
    c.drawImage(Maquetas.isla(m.semilla, verde: verde), -Maquetas.pieIsla, q);

    void img(ui.Image i, Offset en, Offset pie) {
      if (amplia.contains(en)) c.drawImage(i, Offset((en.dx - pie.dx).roundToDouble(), (en.dy - pie.dy).roundToDouble()), q);
    }

    // Un dibujo suelto, con los pies en el punto.
    void pon(ui.Image i, Offset en) => img(i, en, Offset(i.width / 2, i.height.toDouble()));
    final sombra = Paint()..color = verde ? const Color(0x4A2E5A3C) : const Color(0x55587A98);
    void pisa(Offset o, double w) => c.drawOval(Rect.fromCenter(center: o + const Offset(2, 0), width: w, height: w * .4), sombra);

    /// La sombra de algo cuadrado, tumbada hacia la derecha.
    void tumbada(Punto p, double r, double largo) {
      final o = iso(p), d = Offset(largo, largo * .22), f = iso(Punto(r, r)), k = iso(Punto(r, -r)), t = iso(Punto(-r, -r)), i = iso(Punto(-r, r));
      c.drawPath(Path()..addPolygon([o + i, o + f, o + f + d, o + k + d, o + t + d, o + t], true), sombra);
    }

    // Todo lo que tiene altura se pinta por orden de profundidad: `x + y` es lo cerca que está.
    final cosas = <(double, void Function())>[];
    for (final (x, y, t) in Maquetas.bosque(m.semilla)) {
      final o = iso(Punto(x, y));
      if (amplia.contains(o)) cosas.add((x + y, () => t == 9 ? pon(Dibujos.de('piedra'), o + const Offset(0, 2)) : img(Maquetas.arbol(t, verde), o, Maquetas.pieArbol)));
    }
    for (final (n, x, y) in _ruinas) {
      cosas.add((x + y, () {
        tumbada(Punto(x, y), n == 3 ? .8 : 2, const [34.0, 24.0, 10.0, 4.0][n]);
        final o = iso(Punto(x, y));
        if (amplia.inflate(60).contains(o)) c.drawImage(Maquetas.ruina(n, !verde), o - Maquetas.pieRuina, q);
      }));
    }
    for (final (x, y) in const [(9.0, 12.0), (47.5, 34.0), (12.0, 30.0)]) {
      cosas.add((x + y, () => pon(Dibujos.de('ciervo'), iso(Punto(x, y)))));
    }
    // La flota crece con lo que sabéis: balsa, bote y velero.
    final barco = a.sabe(Invento.barca) ? 2 : a.sabe(Invento.redes) ? 1 : 0;
    if (a.enViaje(Viaje.barco) == null && (barco == 2 || a.cuantos(Oficio.pescador) > 0)) {
      final o = iso(barco == 0 ? const Punto(9.5, 46) : const Punto(6.5, 47)) + Offset(barco == 2 ? sin(m.reloj * .12) * 12 : 0, sin(m.reloj * 1.3) * .8);
      cosas.add((40, () {
        c.drawOval(Rect.fromCenter(center: o + const Offset(0, -1), width: 34, height: 8), Paint()..color = const Color(0x66C8EEF2));
        pon(Dibujos.de('barco$barco'), o);
      }));
    }
    for (final t in a.tumbas) {
      cosas.add((t.x + t.y, () {
        pisa(iso(t), 12);
        pon(Dibujos.de('tumba'), iso(t));
      }));
    }

    final dentro = e >= cerca, tapadas = <Punto>[];
    for (final h in a.casas) {
      final o = iso(h.sitio), k = h.sitio.x + h.sitio.y;
      if (h.que == Edificio.hoguera) {
        cosas.add((k, () => _fuego(c, o + const Offset(0, 3), a.madera <= 0)));
        continue;
      }
      // De cerca se levanta el tejado y se ve quién hay dentro.
      if (h.hecha && dentro && h.que != Edificio.tienda && h.que != Edificio.torre) {
        cosas.add((k - 3.4, () => img(Maquetas.interior(h.que), o, Maquetas.pie)));
        continue;
      }
      if (h.hecha) tapadas.add(h.sitio);
      cosas.add((k, () {
        tumbada(h.sitio, h.que == Edificio.torre || h.que == Edificio.tienda ? .8 : 1.45, h.que == Edificio.torre ? 30 : 13);
        img(Maquetas.edificio(h.que, parte: h.hecha ? 4 : ((1 - h.falta / h.que.obra) * 4).floor().clamp(0, 3), nevado: !verde), o, Maquetas.pie);
        if (h.hecha && (h.que == Edificio.cabana || h.que == Edificio.taller) && a.madera > 0 && !quieto) {
          final b = h.que == Edificio.taller ? const Offset(-1, -44) : const Offset(12, -31);
          for (var n = 0; n < 4; n++) {
            final t = (m.reloj * .3 + n / 4 + h.parcela * .17) % 1, r = 3 + t * 5;
            c.drawRect(Rect.fromCenter(center: o + b + Offset(t * 9 + sin(t * 6) * 2, -t * 24), width: r, height: r), Paint()..color = (n.isEven ? Colors.white : nieve2).withValues(alpha: .8 * (1 - t)));
          }
        }
      }));
    }
    for (final t in a.muro) {
      final alLargo = t.sitio.y == muroA || t.sitio.y == muroB, puerta = t.sitio.x == 28 || t.sitio.y == 28, o = iso(t.sitio);
      if (!amplia.contains(o)) continue;
      if (puerta) {
        cosas.add((t.sitio.x + t.sitio.y + .6, () => img(Maquetas.puerta(alLargo), o, const Offset(22, 42))));
        if (t.roto) continue;
        continue;
      }
      cosas.add((t.sitio.x + t.sitio.y, () {
        if (!t.roto) c.drawRect(Rect.fromLTWH(o.dx - 3, o.dy - 1, 16, 3), sombra);
        img(Maquetas.muro(alLargo, t.roto ? 0 : t.vida < .5 ? 1 : 2, !verde), o, Maquetas.pieMuro);
      }));
    }
    // El trineo de carga, y la máquina que guarda cada puerta.
    if (a.enViaje(Viaje.trineo) == null) cosas.add((73, () => pon(Dibujos.de('trineo'), iso(const Punto(31.5, 41.5)))));
    for (final h in a.maquinas.entries) {
      final p = puestos[h.key], tira = a.tiros.any((t) => t.$1 == p && a.paso - t.$4 < 1);
      cosas.add((p.x + p.y, () {
        pisa(iso(p), 22);
        pon(Dibujos.de('maquina${h.value.index}'), iso(p) + Offset(tira ? 1 : 0, tira ? 1 : 0));
      }));
    }

    final anda = (m.reloj * 6).floor(), conocidas = {for (final f in a.conocidas) f.bando};
    for (final p in a.gente) {
      final s = m.donde(p.id, p.sitio), o = iso(s);
      if (!amplia.contains(o)) continue;
      final va = p.destino != null && p.sitio.a(p.destino!) > .2, d = p.destino ?? p.sitio;
      // Bajo techo no se ve a nadie, salvo que se mire de cerca o se busque.
      if (p.id != m.elegida && tapadas.any((h) => (h.x - s.x).abs() < 1.4 && (h.y - s.y).abs() < 1.4)) continue;
      cosas.add((s.x + s.y, () {
        if (p.id == m.elegida) c.drawOval(Rect.fromCenter(center: o, width: 22, height: 10), Paint()..color = brasa..style = PaintingStyle.stroke..strokeWidth = 1.5);
        final cama = !va && (p.hace == Hace.duerme || p.hace == Hace.cama), pelea = p.hace == Hace.pelea, faena = p.hace == Hace.trabaja && !va;
        if (!cama) pisa(o, 13);
        final bota = p.hace == Hace.fuego && p.globo == 'fiesta' && (anda + p.id).isEven ? 2.0 : 0.0;
        final protesta = p.rebelde || p.huelga >= a.dia && p.hace == Hace.protesta;
        // Mira hacia donde va, en pantalla. Quieto junto al fuego, hacia el fuego.
        final rumbo = va ? iso(d) - iso(p.sitio) : p.hace == Hace.fuego ? iso(centro) - iso(p.sitio) : Offset(p.id.isEven ? 1 : -1, 0);
        pon(
          Dibujos.persona(
            p,
            paso: va ? 1 + (anda + p.id) % 2 : 0,
            cama: cama,
            izquierda: rumbo.dx < 0,
            espaldas: va && rumbo.dy < -rumbo.dx.abs() * .3 - 1,
            arma: !cama && !protesta && (p.oficio == Oficio.guardia || pelea) ? a.mejorArma : null,
            util: p.hace == Hace.trabaja,
            golpe: (faena || pelea && !va) && (m.reloj * 2.4 + p.id * .7).floor().isEven,
            panuelo: p.bando != null && conocidas.contains(p.bando) ? Color(p.bando!.color) : null,
          ),
          o + Offset(0, cama ? 0 : 2 - bota),
        );
        if (protesta && !cama) pon(Dibujos.de(a.guerra ? 'antorcha' : 'pancarta'), o + const Offset(6, -11));
      }));
    }
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio), o = iso(s);
      cosas.add((s.x + s.y, () {
        pisa(o, x.tipo == Muerto.bruto ? 20 : 13);
        pon(Dibujos.zombi((m.reloj * (x.tipo == Muerto.corredor ? 5 : 2.5) + x.id).floor() % 2, x.tipo, x.id, o.dx > 0), o + const Offset(0, 2));
      }));
    }
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }

    for (final (de, al, arma, cuando) in a.disparos) {
      if (cuando < a.paso - 1) continue;
      final f = iso(de, 9), g = iso(al, 8);
      c.drawLine(arma == Arma.mosquete ? f : Offset.lerp(f, g, .55)!, g, Paint()..color = arma == Arma.mosquete ? brasa : tintaA..strokeWidth = 1);
      c.drawRect(Rect.fromCenter(center: g, width: 3, height: 3), Paint()..color = rojoA);
    }
    // Las máquinas: el proyectil en el aire y el golpe donde cae.
    for (final (de, al, que, cuando) in a.tiros) {
      final t = (a.paso + m.parte - cuando).clamp(0.0, 3.0), f = iso(de, 12), g = iso(al);
      if (t < 1) {
        final p = Offset.lerp(f, g, t)! - Offset(0, que == Maquina.catapulta ? sin(t * pi) * 40 : 0), w = que == Maquina.escorpion ? 3.0 : 6.0;
        if (que != Maquina.escorpion) pisa(Offset.lerp(iso(de), g, t)!, 8);
        c.drawRect(Rect.fromCenter(center: p, width: w, height: w), Paint()..color = tintaA);
        if (que == Maquina.canon) c.drawCircle(f, 9 * (1 - t), Paint()..color = brasa.withValues(alpha: .9));
      } else {
        final r = que == Maquina.escorpion ? 7.0 : que.radio * 10;
        for (var k = 0; k < 14; k++) {
          final b = k * .9, d = r * (t - .7) * (.5 + k % 3 * .3);
          c.drawRect(Rect.fromCenter(center: g + Offset(cos(b) * d, sin(b) * d * .5 - 4 - k % 4 * 2), width: 7 - t * 1.6, height: 7 - t * 1.6), Paint()..color = (que == Maquina.canon ? (k.isEven ? brasa : humo) : k.isEven ? humo : Colors.white).withValues(alpha: (3 - t) / 2));
        }
      }
    }
    _noche(c, a, amplia);
    // Los ojos de los muertos se ven aunque no haya luz.
    for (final x in a.zombis) {
      if (x.tipo == Muerto.saqueador) continue;
      final o = iso(m.donde(x.id, x.sitio)), i = o.dx > 0, grande = x.tipo == Muerto.bruto;
      for (final d in grande ? const [-3.0, 1.0] : x.tipo == Muerto.corredor ? const [1.0, 3.0] : const [0.0, 2.0]) {
        final r = Rect.fromLTWH((o.dx + (i ? -d - 1 : d)).roundToDouble(), (o.dy + (grande ? -13 : -11)).roundToDouble(), 1, 1);
        c
          ..drawRect(r.inflate(1), Paint()..color = const Color(0x66FF4B4B))
          ..drawRect(r, Paint()..color = const Color(0xFFFF6B5B));
      }
      if (e < 1.2) c.drawCircle(o, 4 / e, Paint()..color = rojoA);
    }
    // Los bocadillos, por encima de la noche: se tienen que leer siempre.
    if (e > 1.2) {
      for (final p in a.gente) {
        final g = p.enferma ? 'fiebre' : p.globoHasta > a.paso ? p.globo : p.mordida >= 0 ? 'sangre' : '';
        if (g.isEmpty) continue;
        final o = iso(m.donde(p.id, p.sitio)) + const Offset(8, -19);
        if (!amplia.contains(o)) continue;
        c
          ..drawRect(Rect.fromLTWH(o.dx - 5, o.dy - 11, 9, 13), Paint()..color = tintaA)
          ..drawRect(Rect.fromLTWH(o.dx - 6, o.dy - 10, 11, 11), Paint()..color = tintaA)
          ..drawRect(Rect.fromLTWH(o.dx - 5, o.dy - 10, 9, 11), Paint()..color = Colors.white)
          ..drawRect(Rect.fromLTWH(o.dx - 5, o.dy + 2, 2, 2), Paint()..color = tintaA)
          ..drawImage(Dibujos.de(g), Offset(o.dx - 4, o.dy - 8), q);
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

  /// El vacío en el que flota la isla, que cambia con la hora, y unas nubes por debajo.
  void _cielo(Canvas c, Size s, Aldea a, bool verde) {
    final h = a.hora, dia = verde ? const Color(0xFF8DBBA0) : const Color(0xFFA9C4C9), tarde = const Color(0xFFF2AC84), noche = const Color(0xFF31405F);
    final k = h >= 21 || h < 5 ? noche : h >= 19 ? Color.lerp(tarde, noche, (h - 19) / 2)! : h >= 17 ? Color.lerp(dia, tarde, (h - 17) / 2)! : h < 7 ? Color.lerp(noche, tarde, (h - 5) / 2)! : h < 9 ? Color.lerp(tarde, dia, (h - 7) / 2)! : dia;
    final q = Paint()..filterQuality = FilterQuality.none;
    c.drawRect(Offset.zero & s, Paint()..color = k);
    for (var n = 0; n < 5; n++) {
      final i = Maquetas.nube(n % 2), w = 64.0 * (2 + n % 2), x = (n * 173 + m.reloj * (3 + n) - m.vista.dx * m.escala * .12) % (s.width + w * 2) - w, y = s.height * (.12 + .19 * n) - (m.vista.dy - 236) * m.escala * .12;
      c.drawImageRect(i, const Rect.fromLTWH(0, 0, 64, 22), Rect.fromLTWH(x, y, w, w * 22 / 64), q..color = Colors.white.withValues(alpha: .55));
    }
    q.color = Colors.white;
    final t = Maquetas.trama(), r = min(s.width * .42, 200.0);
    for (final (x, y) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
      c
        ..save()
        ..translate(x * s.width, y * s.height)
        ..scale(x == 0 ? 1 : -1, y == 0 ? 1 : -1)
        ..drawImageRect(t, const Rect.fromLTWH(0, 0, 64, 64), Rect.fromLTWH(0, 0, r, r), q)
        ..restore();
    }
  }

  /// La hoguera: un corro de piedras, leña y llamas que se mueven.
  void _fuego(Canvas c, Offset o, bool apagado) {
    final q = Paint()..isAntiAlias = false;
    void px(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH((o.dx + x).roundToDouble(), (o.dy + y).roundToDouble(), w, h), q..color = k);
    void piedra(int k) {
      final g = k * pi / 5, x = cos(g) * 11, y = sin(g) * 5.5;
      px(x - 3, y - 4, 6, 5, tintaA);
      px(x - 2, y - 3, 4, 3, const Color(0xFF8D94A6));
      px(x - 2, y - 3, 3, 1, Colors.white);
    }

    for (var k = 5; k < 10; k++) {
      piedra(k);
    }
    px(-9, -3, 18, 5, const Color(0xFF3A2430));
    px(-8, -4, 15, 2, const Color(0xFF94623F));
    px(-5, -2, 13, 2, const Color(0xFF6B4632));
    if (!apagado) {
      final f = (m.reloj * 7).floor();
      for (final (alto, ancho, k) in const [(20.0, 8.0, rojoA), (17.0, 6.5, brasa), (12.0, 4.5, Color(0xFFFFD27A)), (6.0, 2.5, Colors.white)]) {
        for (var j = 0.0; j < alto; j++) {
          final t = j / alto, w = ancho * sqrt(1 - t) * (.75 + .25 * sin(t * 5 + f * 1.7)), x = sin(t * 4 + f * 2.1) * t * 3;
          if (w > .6) px(x - w, -3 - j, w * 2, 1, k);
        }
      }
      for (var k = 0; k < 4; k++) {
        final t = (m.reloj * .7 + k * .27) % 1;
        px(sin(k * 9 + t * 5) * 7, -16 - t * 26, 1, 2, brasa.withValues(alpha: 1 - t));
      }
    }
    for (var k = 0; k < 5; k++) {
      piedra(k);
    }
  }

  /// De noche solo se ve lo que alumbra el fuego.
  void _noche(Canvas c, Aldea a, Rect vista) {
    final h = a.hora, n = h >= 21 || h < 5 ? 1.0 : h >= 18 ? (h - 18) / 3 : h < 8 ? (8 - h) / 3 : 0.0;
    if (n <= 0) return;
    c.saveLayer(vista, Paint());
    c.drawRect(vista, Paint()..color = const Color(0xFF131C40).withValues(alpha: .68 * n));
    void luz(Offset o, double r, double f) => c
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(1, .68)
      ..drawCircle(Offset.zero, r, Paint()..blendMode = BlendMode.dstOut..shader = ui.Gradient.radial(Offset.zero, r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .6), Colors.transparent], const [0, .45, 1]))
      ..restore();
    if (a.madera > 0) {
      luz(iso(const Punto(28, 27), 8), 118 + 3 * sin(m.reloj * 7), .95);
      for (final x in a.casas) {
        if (x.hecha && x.que != Edificio.hoguera) luz(iso(x.sitio, x.que == Edificio.torre ? 38 : 8), x.que == Edificio.torre ? 62 : 34, .75);
      }
    }
    for (final p in const [Punto(28, 17), Punto(28, 39), Punto(17, 28), Punto(39, 28)]) {
      luz(iso(p, 14), 36, .7);
    }
    c.restore();
    if (a.madera > 0) {
      final o = iso(const Punto(28, 27.3), 6);
      c.drawCircle(o, 96, Paint()..blendMode = BlendMode.softLight..shader = ui.Gradient.radial(o, 96, [brasa.withValues(alpha: .9 * n), Colors.transparent]));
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
