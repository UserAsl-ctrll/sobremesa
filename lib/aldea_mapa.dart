/// El mundo de Empalizada: nieve casi vacía, vista desde muy lejos, con sus casas, su muro y su gente a lo suyo.
///
/// Todo va a tres tintas. El color es para lo vivo: gente, animales, fuego y luces.
/// Aquí solo se coloca, se ordena y se ilumina. El suelo está en `aldea_maqueta`; las casas y el muro, en `aldea_edificios`;
/// la gente, en `aldea_dibujos`, y los gestos de cada oficio, en `aldea_escena`.
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'aldea_dibujos.dart';
import 'aldea_maqueta.dart';
import 'aldea_reglas.dart';
import 'aldea_valle.dart';

export 'aldea_dibujos.dart';
export 'aldea_maqueta.dart' show Maquetas, Parajes, altoDe, desdeIso, iso;
export 'aldea_valle.dart' show aValle, casaValle, valleAlto, valleAncho, valleSobra, deValle, sitiosValle, subeValle, vecesValle, vecinasValle;

part 'aldea_escena.dart';
part 'aldea_gracias.dart';
part 'aldea_lejos.dart';
part 'aldea_sitio.dart';

/// Lo que se ve: la aldea y desde dónde se mira.
class Mundo extends ChangeNotifier {
  Mundo(this.a, this.semilla, {this.lejos = false});
  final Aldea a;
  final int semilla;

  /// Para la portada: el valle, sin nadie a quien seguir.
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

  /// Tu número en `antes`.
  static const tu = -2;
  void avisa() => notifyListeners();

  void avanza() {
    antes = {for (final p in a.gente) p.id: p.sitio, for (final x in a.zombis) x.id: x.sitio, for (final b in a.bichos) b.id: b.sitio, tu: a.yo.sitio};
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

  /// Lo más lejos que se puede mirar: el valle llena la pantalla.
  static double _minima(Size s) => max(s.width / valleAncho, s.height / valleAlto) / vecesValle;

  /// Puntos de pantalla por píxel lógico. Lo dice la pantalla que lo enseña.
  double finura = 1;

  /// La escala de siempre: la aldea entera y lo que la rodea. Se ajusta a puntos enteros, para que ningún píxel salga más gordo que otro.
  double justa(Size s) => max(1, (min(s.width, s.height * .8) / 350 * finura).round()) / finura;

  /// La del valle: casi todo a la vista, la aldea pequeña en medio, y cada píxel, puntos enteros.
  double delValle(Size s) => max(_minima(s), max(1, (min(s.width, s.height * .8) / 250 * finura).round()) / finura / vecesValle);
  bool get enValle => escala < cortaValle;
  void encuadra(Size s) {
    if (escala == 0) escala = delValle(s);
    escala = escala.clamp(_minima(s), 9);
    final a = s.width / escala / 2, h = s.height / escala / 2;
    // De lejos, los bordes son los del valle; de cerca, los de la aldea. Entre medias, se pasa de unos a otros.
    final t = ((escala - .6) / .4).clamp(0.0, 1.0), p = deValle(const Offset(0, -valleSobra * 1.0)), u = deValle(Offset(valleAncho * 1.0, valleAlto + valleSobra * 1.0));
    double dentro(double x, double de, double al) => de > al ? (de + al) / 2 : x.clamp(de, al);
    final w = max(0.0, 480 - a), sobra = 70 / escala, abajo_ = margen / escala;
    final valle_ = Offset(dentro(vista.dx, p.dx + a, u.dx - a), dentro(vista.dy, p.dy + h, u.dy - h + abajo_)), aldea_ = Offset(vista.dx.clamp(-w, w), h * 2 > 590 ? 222 + abajo_ / 2 : vista.dy.clamp(h - 74 - sobra, 500 - h + sobra + abajo_));
    vista = Offset.lerp(valle_, aldea_, t)!;
  }

  /// Lo que hay en un punto del valle, si se mira de lejos.
  Toque? enElValle(Offset toque) => _tocaValle(this, aValle(toque), max(9.0, 26 / escala / vecesValle));

  /// Cuántas curiosidades han salido ya.
  int get cuantasGracias => _aLaVista(this).length;

  /// La curiosidad que hay en un punto, por su número. Si no hay, -1.
  int graciaEn(Offset toque) {
    var r = -1, m = max(16.0, 26 / escala);
    for (final (k, _, p) in _aLaVista(this)) {
      final d = (iso(p, 6) - toque).distance;
      if (d < m) {
        m = d;
        r = k;
      }
    }
    return r;
  }

  /// Dónde está la curiosidad `k`, en píxeles de dibujo.
  Offset centroDe(int k) => iso(_aLaVista(this)[k].$3);

  /// Hacia dónde de la pantalla queda la curiosidad `k`, contado desde la aldea.
  String rumboDe(int k) {
    final o = centroDe(k) - iso(centro);
    return o.dx.abs() > o.dy.abs() * 1.6 ? (o.dx < 0 ? 'a la izquierda' : 'a la derecha') : o.dy < 0 ? 'arriba' : 'abajo';
  }

  Offset alDibujo(Offset o, Size s) => vista + (o - s.center(Offset.zero)) / escala;
  Persona? enPunto(Offset toque) {
    Persona? r;
    var m = max(9.0, 24 / escala);
    for (final p in a.gente) {
      // Se toca el cuerpo, que queda por encima de los pies.
      final d = (iso(donde(p.id, p.sitio), 6) - toque).distance;
      if (d < m) {
        m = d;
        r = p;
      }
    }
    return r;
  }

  /// El animal de casa, o que se deja ganar, que hay en un punto.
  Bicho? bichoEn(Offset toque) {
    for (final b in a.bichos) {
      if (b.especie.deCasa && (iso(donde(b.id, b.sitio), 3) - toque).distance < max(7.0, 20 / escala)) return b;
    }
    return null;
  }
}

/// Desde este acercamiento empiezan a irse los tejados. Medio punto después, las casas se ven enteras por dentro.
const cerca = 2.0;

/// Donde atracan los barcos.
const muelle = Punto(6.4, 42.6);

/// Los sitios de la ruina: qué, dónde.
const _ruinas = [(0, 44.4, 4.4), (1, 51.8, 11.6), (2, 45.4, 13.2), (3, 49.4, 5.6), (4, 42.2, 9.4)];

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
    final a = m.a, e = m.escala, vista = Rect.fromCenter(center: m.vista, width: s.width / e, height: s.height / e), amplia = vista.inflate(90), verde = a.verde;
    // De lejos se suaviza; de cerca, píxel puro.
    final q = Paint()
      ..isAntiAlias = false
      ..filterQuality = e * m.finura < 1 ? FilterQuality.medium : FilterQuality.none;
    c.save();
    c.clipRect(Offset.zero & s);
    c.drawRect(Offset.zero & s, Paint()..color = verde ? pradoMapa : papelMapa);
    c.translate(s.width / 2, s.height / 2);
    c.scale(e);
    c.translate(-m.vista.dx, -m.vista.dy);
    // De lejos, otro dibujo. Al cruzar de uno a otro, se funden.
    if (e < cortaValle - .08) {
      _lejos(c, s, vista);
      c.restore();
      _rotulos(c, s);
      return _cae(c, s);
    }
    _motas(c, vista, q, verde);
    c.drawImage(Maquetas.isla(m.semilla, verde: verde, radio: a.radio), -Maquetas.pieIsla, q);
    c.drawImage(Maquetas.caminos(a, m.semilla, verde), -Maquetas.pieIsla, q);

    void img(ui.Image i, Offset en, Offset pie, [double alfa = 1]) {
      if (!amplia.contains(en)) return;
      if (alfa < 1) q.color = Colors.white.withValues(alpha: alfa);
      c.drawImage(i, (en - pie).roundedToPixel, q);
      if (alfa < 1) q.color = Colors.white;
    }

    // Un dibujo suelto, con los pies en el punto.
    void pon(ui.Image i, Offset en) => img(i, en, Offset(i.width / 2, i.height.toDouble()));
    Offset alto(Punto p) => iso(p, relieve(p.x, p.y));

    // ---- Las sombras: todas juntas en una capa, para que no se sumen, y girando con el sol.
    final (sx, sy, fuerza) = sol(a.hora);
    final tinta = verde ? const Color(0xFF5F8A34) : const Color(0xFFB2C4CF), filtro = ColorFilter.mode(tinta, BlendMode.srcIn), sombras = <void Function()>[], deNoche = a.hora >= 20.5 || a.hora < 5.5, lisa = Paint()..color = tinta;

    /// La silueta de un dibujo, tumbada en el suelo.
    void tumba(ui.Image i, Offset en, Offset pie, [double? x, double? y]) {
      if (!amplia.contains(en)) return;
      sombras.add(() => c
        ..save()
        ..translate(en.dx, en.dy)
        ..transform(Float64List.fromList([1, 0, 0, 0, -(x ?? sx), -(y ?? sy), 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]))
        ..drawImage(i, -pie, Paint()..colorFilter = filtro..isAntiAlias = false)
        ..restore());
    }

    void pisa(Offset o, double w) => sombras.add(() => c.drawOval(Rect.fromCenter(center: o + const Offset(1, 0), width: w, height: w * .42), lisa));

    /// La de un edificio: su planta, arrastrada tanto como mide de alto.
    void bloque(Punto p, double r, double largo) {
      final o = iso(p);
      if (amplia.contains(o)) sombras.add(() => _arrastra(c, [for (final (x, y) in [(-r, r), (r, r), (r, -r), (-r, -r)]) o + iso(Punto(x, y))], Offset(sx, sy) * largo * .8, lisa));
    }

    // ---- Todo lo que tiene altura se pinta por orden de profundidad: `x + y` es lo cerca que está.
    final cosas = <(double, void Function())>[], arboles = bosqueDe(m.semilla), mios = m.semilla == a.semilla, golpeados = <int, double>{};
    for (final p in a.estacas) {
      cosas.add((p.x + p.y, () => pon(_cromo('estacas', _estacas), alto(p))));
    }
    for (final p in a.gente) {
      if (mios && p.hace == Hace.trabaja && p.oficio == Oficio.lenador && p.arbol >= 0 && p.destino != null && p.sitio.a(p.destino!) < .3) {
        final (_, t) = _golpe(p, 1.1);
        golpeados[p.arbol] = t < 0 ? 0 : sin(t * 30) * 1.6 * (1 - t);
      }
    }
    for (final (k, (x, y, t)) in arboles.indexed) {
      if (t < 0) continue;
      final o = alto(Punto(x, y)), dia = mios ? a.talados[k] : null;
      if (!amplia.contains(o)) continue;
      if (dia != null) {
        if (dia > 9999) continue;
        final cae = a.caidas.where((z) => z.$1 == k).firstOrNull, va = cae == null ? 9.0 : (a.paso + m.parte - cae.$2) / 2.4;
        cosas.add((x + y, () {
          pon(Dibujos.tinta(a.dia - dia > 20 ? 'brote' : 'tocon'), o + const Offset(0, 2));
          if (va < 1) {
            // Cae despacio, luego de golpe.
            c
              ..save()
              ..translate(o.dx, o.dy - 3)
              ..rotate(va * va * va * 1.5);
            img(Maquetas.arbol(t, verde, k % 3), Offset.zero, Maquetas.pieArbol);
            c.restore();
          } else if (a.dia - dia < 2) {
            pon(Dibujos.tinta('tronco'), o + const Offset(15, 5));
          }
          if (va >= 1 && va < 2.4) {
            for (var n = 0; n < 9; n++) {
              c.drawRect(Rect.fromCenter(center: o + Offset(6 + n * 3 + (va - 1) * (n - 4) * 3, -2 - (va - 1) * (6 + n % 3 * 5)), width: 4, height: 4), Paint()..color = Colors.white.withValues(alpha: .8 * (2.4 - va) / 1.4));
            }
          }
        }));
        continue;
      }
      final i = t == 9 ? Dibujos.tinta('piedra') : Maquetas.arbol(t, verde, k % 3), pie = t == 9 ? Offset(i.width / 2, i.height - 2) : Maquetas.pieArbol;
      tumba(i, o, pie);
      cosas.add((x + y, () => img(i, o + Offset(golpeados[k] ?? 0, 0), pie)));
    }
    for (final (n, x, y) in _ruinas) {
      final o = iso(Punto(x, y));
      if (!amplia.inflate(60).contains(o)) continue;
      bloque(Punto(x, y), n > 2 ? .8 : 2, const [66.0, 44.0, 14.0, 9.0, 14.0][n]);
      cosas.add((x + y, () => c.drawImage(Maquetas.ruina(n, !verde), o - Maquetas.pieRuina, q)));
    }
    for (final b in a.bichos) {
      if (!mios && !b.vive) continue;
      final s = m.donde(b.id, b.sitio), o = iso(s, b.vive ? 0 : relieve(s.x, s.y)), viene = m.antes[b.id], d = viene == null ? Offset.zero : iso(b.sitio) - iso(viene), va = d.distance > .6;
      // De noche los de casa duermen; quietos, mueven la cabeza de vez en cuando.
      final f = va ? (m.reloj * 7 + b.id).floor() % 2 : b.vive && a.noche ? 0 : (m.reloj * .7 + b.id * .37) % 1 > .8 ? 1 : 0, izq = va ? d.dx < 0 : (b.id * 7 + (m.reloj * .1).floor()) % 3 == 0;
      final i = Gente.animal(b.especie, b.id, paso: f, izquierda: izq), vuela = b.especie == Especie.cuervo && va ? 14.0 : 0.0;
      pisa(o, i.width * .55);
      cosas.add((s.x + s.y, () => pon(i, o - Offset(0, vuela - 1))));
    }
    {
      final o = iso(muelle);
      cosas.add((muelle.x + muelle.y - 1.6, () => img(Maquetas.muelle(), o, Maquetas.pieMuelle)));
    }
    // La flota crece con lo que sabéis: balsa, bote y velero.
    final barco = a.sabe(Invento.barca) ? 2 : a.sabe(Invento.redes) ? 1 : 0;
    if (a.enViaje(Viaje.barco) == null && (barco == 2 || a.cuantos(Oficio.pescador) > 0)) {
      final o = iso(barco == 2 ? const Punto(4.2, 50.5) : barco == 0 ? const Punto(9.5, 47) : const Punto(6.5, 48)) + Offset(barco == 2 ? sin(m.reloj * .12) * 9 : 0, sin(m.reloj * 1.3) * .8);
      cosas.add((40, () {
        c.drawOval(Rect.fromCenter(center: o + const Offset(0, -1), width: 34, height: 8), Paint()..color = papelMapa);
        pon(Dibujos.tinta('barco$barco'), o);
      }));
    }
    void suelta(String n, Punto p) {
      // El muñeco conserva su nariz.
      final i = n == 'muneco' ? Dibujos.de(n) : Dibujos.tinta(n), o = iso(p);
      tumba(i, o, Offset(i.width / 2, i.height - 1));
      cosas.add((p.x + p.y, () => pon(i, o)));
    }

    for (final t in a.tumbas) {
      suelta('tumba', t);
    }
    // Rincones que salen cuando hay quien los use.
    if (a.enCasa(Especie.gallina) + a.enCasa(Especie.cabra) > 0) {
      const k = Animales.corral, pie = Offset(40, 30);
      final o = iso(k);
      suelta('gallinero', Punto(k.x + .1, k.y - Animales.corralY + .3));
      cosas
        ..add((k.x + k.y - 2.3, () => img(Maquetas.cerca(false), o, pie)))
        ..add((k.x + k.y + 2, () => img(Maquetas.cerca(true), o, pie)));
    }
    if (a.gente.any((p) => p.edad > 3 && p.edad < 14)) suelta(!quieto && a.gente.any((p) => p.menor && p.hace == Hace.fuego) && sin(m.reloj * 2.4) > 0 ? 'columpio1' : 'columpio0', const Punto(26.4, 35.6));
    if (a.cuantos(Oficio.hogar) > 0 && !a.ventisca) suelta('tendedero', const Punto(22, 30.4));
    if (!verde && a.dia > 2) suelta('muneco', const Punto(31.9, 34.3));
    if (a.cuantos(Oficio.hogar) > 0) {
      suelta('caldero', const Punto(28, 30.4));
      if (!quieto && a.hora > 7 && a.hora < 21) {
        cosas.add((58.5, () {
          for (var n = 0; n < 3; n++) {
            final t = (m.reloj * .5 + n / 3) % 1;
            c.drawRect(Rect.fromCenter(center: iso(const Punto(28, 30.4), 9) + Offset(sin(t * 7 + n) * 2, -t * 13), width: 2 + t * 2, height: 2 + t * 2), Paint()..color = Colors.white.withValues(alpha: .6 * (1 - t)));
          }
        }));
      }
    }
    // Lo que hay guardado, a la vista de todo el mundo.
    for (final (n, cuanto, p) in [('madera', a.madera / 22, const Punto(34.1, 24.7)), ('piedra', a.piedra / 16, const Punto(34.1, 26.6)), ('comida', a.comida / 26, const Punto(30, 25.6))]) {
      if (cuanto < .15) continue;
      final i = Maquetas.pila(n, cuanto.ceil().clamp(1, 4)), o = iso(p);
      bloque(p, .5, 8);
      cosas.add((p.x + p.y, () => img(i, o, const Offset(20, 32))));
    }

    // ---- Las casas. De cerca se les va el tejado; también, si buscas a alguien que está dentro.
    final buscada = a.persona(m.elegida)?.sitio, sinTejado = ((e - cerca) / .5).clamp(0.0, 1.0), cerradas = <Casa>{};
    bool en(Casa h, Punto p) => (h.sitio.x - p.x).abs() < 1.5 && (h.sitio.y - p.y).abs() < 1.5;
    for (final h in a.casas) {
      final o = iso(h.sitio), k = h.sitio.x + h.sitio.y;
      if (h.que == Edificio.hoguera) {
        cosas.add((k, () => _fuego(c, o + const Offset(0, 3), a.madera <= 0)));
        continue;
      }
      final nivel = max(1, h.nivel), abre = !h.hecha || h.que == Edificio.torre ? 0.0 : buscada != null && en(h, buscada) ? 1.0 : sinTejado;
      if (h.hecha && abre < .5) cerradas.add(h);
      if (abre > 0) cosas.add((k - 3.4, () => img(Maquetas.interior(h.que, nivel), o, Maquetas.pie)));
      final avance = h.hecha ? 1.0 : h.avance, mide = altoDe(h.que, nivel) * max(.15, avance);
      bloque(h.sitio, h.que == Edificio.torre || h.que == Edificio.tienda ? .85 : 1.45, mide * (1 - abre * .7));
      cosas.add((k, () {
        if (abre < 1) img(Maquetas.edificio(h.que, nivel: nivel, parte: h.hecha ? 4 : (avance * 4).floor().clamp(0, 3), nevado: !verde, tono: h.parcela), o, Maquetas.pie, 1 - abre);
        if (h.enObra) img(Maquetas.andamio(altoDe(h.futuro ?? h.que, h.futuro == null ? h.nivel + 1 : 1) * (h.hecha ? .55 + .45 * h.avance : max(.2, h.avance))), o, Maquetas.pie);
        final humo_ = _humos[h.que];
        if (h.hecha && humo_ != null && a.madera > 0 && !quieto && abre < .5) {
          final b = humo_[nivel - 1];
          for (var n = 0; n < 5; n++) {
            final t = (m.reloj * .24 + n / 5 + h.parcela * .17) % 1, r = 3 + t * 6;
            c.drawRect(Rect.fromCenter(center: (o + b + Offset(t * 13 + sin(t * 6) * 2, -t * 30)).roundedToPixel, width: r, height: r), Paint()..color = (n.isEven ? Colors.white : nieve2).withValues(alpha: .8 * (1 - t)));
          }
        }
      }));
    }

    // ---- El muro, su pasarela, los torreones y las puertas.
    final mA = a.muroA, mB = a.muroB;
    for (final t in a.muro) {
      final x = t.sitio.x, y = t.sitio.y, alLargo = y == mA || y == mB, puerta = x == 28 || y == 28, esquina = (x == mA || x == mB) && alLargo, o = iso(t.sitio), k = x + y;
      if (!amplia.contains(o)) continue;
      if (puerta) {
        final i = Maquetas.puerta(alLargo, t.nivel, !verde);
        tumba(i, o, Maquetas.piePuerta);
        cosas.add((k + .6, () => img(i, o, Maquetas.piePuerta)));
        continue;
      }
      // Al lado de la puerta queda el hueco.
      if (((x - 28).abs() == 1 || (y - 28).abs() == 1) && !t.roto) continue;
      final n = t.roto ? 0 : t.vida < .5 ? 1 : 2;
      if (esquina && t.nivel > 1 && n == 2) {
        bloque(t.sitio, .7, 40);
        cosas.add((k + .3, () => img(Maquetas.esquina(t.nivel, !verde), o, Maquetas.pieEsquina)));
        continue;
      }
      bloque(t.sitio, .52, const [3.0, 10.0, 20.0][n] + t.nivel * 3);
      cosas.add((k, () => img(Maquetas.muro(alLargo, t.nivel, n, !verde), o, Maquetas.pieMuro)));
      if (t.nivel > 1 && n > 0 && !esquina && (x - 28).abs() > 2 && (y - 28).abs() > 2) {
        final lado_ = y == mA ? 0 : x == mB ? 1 : y == mB ? 2 : 3;
        cosas.add((k + (lado_ == 1 || lado_ == 2 ? -1.7 : .2), () => img(Maquetas.pasarela(lado_, t.nivel), o, Maquetas.piePasarela)));
      }
    }
    // El muro nuevo, estaca a estaca.
    if (a.ensanche > 0) {
      final hasta = 1 - a.ensanche / 60;
      for (var k = 14.0; k <= 42; k++) {
        for (final p in [Punto(k, 14), Punto(42, k), Punto(56 - k, 42), Punto(14, 56 - k)]) {
          if ((p.x - 28).abs() < 2 || (p.y - 28).abs() < 2) continue;
          final g = (atan2(p.y - 28, p.x - 28) / (2 * pi) + 1) % 1;
          if (g < hasta) cosas.add((p.x + p.y, () => img(Maquetas.muro(p.y == 14 || p.y == 42, 1, hasta - g > .1 ? 2 : 1, !verde), iso(p), Maquetas.pieMuro)));
        }
      }
    }
    // El trineo de carga, y la máquina que guarda cada puerta.
    if (a.enViaje(Viaje.trineo) == null) suelta('trineo', Punto(31.5, mB + 2.5));
    for (final h in a.maquinas.entries) {
      final p = a.puestos[h.key], tira = a.tiros.any((t) => t.$1 == p && a.paso - t.$4 < 1), i = Dibujos.tinta('maquina${h.value.index}');
      tumba(i, iso(p), Offset(i.width / 2, i.height - 1));
      cosas.add((p.x + p.y, () => pon(i, iso(p) + Offset(tira ? 1 : 0, tira ? 1 : 0))));
    }

    // ---- La gente.
    final anda = m.reloj * 8, conocidas = {for (final f in a.conocidas) f.bando}, duermen = <(Offset, int)>[], alturas = <int, double>{}, roncan = <Casa>{};
    for (final p in a.gente) {
      final s = m.donde(p.id, p.sitio), suelo = iso(s);
      if (!amplia.contains(suelo)) continue;
      final va = p.destino != null && p.sitio.a(p.destino!) > .2, cama = !va && (p.hace == Hace.duerme || p.hace == Hace.cama), casa = a.casas.where((h) => h.hecha && h.que != Edificio.hoguera && en(h, s)).firstOrNull;
      // Bajo techo no se ve a nadie, salvo que se mire de cerca o se busque.
      if (casa != null && cerradas.contains(casa) && p.id != m.elegida) {
        if (cama && p.hace == Hace.duerme) roncan.add(casa);
        continue;
      }
      // La guardia ronda por lo alto del muro, si tiene por dónde.
      final sube = p.oficio == Oficio.guardia || p.hace == Hace.pelea ? _alturaMuro(a, s) : 0.0, o = suelo - Offset(0, sube);
      alturas[p.id] = sube;
      if (cama) {
        final z = casa == null || casa.que == Edificio.tienda ? 0 : p.hace == Hace.duerme && p.plaza > 5 ? 12 : 2, raso = casa == null, t = o - Offset(0, z.toDouble());
        if (p.hace == Hace.duerme && (raso || p.plaza % 3 == 0)) duermen.add((t + Offset(raso && p.id.isOdd ? 4 : -4, -7), p.id));
        cosas.add((s.x + s.y + z * .01, () {
          if (p.id == m.elegida) _anillo(c, t);
          img(Maquetas.durmiente(p, sin(m.reloj * 1.5 + p.id) > 0 ? 1 : 0, saco: raso, espejo: raso && p.id.isOdd), t, const Offset(14, 13));
        }));
        continue;
      }
      final protesta = p.rebelde || p.huelga >= a.dia && p.hace == Hace.protesta, d = p.destino ?? p.sitio;
      final g = va || protesta ? null : _gestoDe(c, p, s, casa == null, pon);
      // Mira hacia donde va, en pantalla. Quieto, hacia lo que hace.
      // Al pasar tú, quien te aprecia te mira y quien no te puede ver te da la espalda.
      final tuya = !va && g?.pose != Pose.golpea && p.hace != Hace.trabaja && s.a(a.yo.sitio) < 3.2 ? iso(m.donde(Mundo.tu, a.yo.sitio)) - suelo : Offset.zero;
      final rumbo = va ? iso(d) - iso(p.sitio) : tuya != Offset.zero ? (p.fase > 0 ? -tuya : tuya) : g?.mira != null ? iso(g!.mira!) - suelo : Offset(p.id.isEven ? 1 : -1, 0);
      final bota = p.globo == 'fiesta' && p.globoHasta > a.paso && (anda * .6 + p.id).floor().isEven ? 2.0 : g?.sube ?? 0;
      final lleva = p.lleva == 'tabla' ? 'tabla' : p.carga < 1 || !va && p.hace == Hace.trabaja ? '' : p.lleva == 'comida' ? (p.oficio == Oficio.pescador ? 'pescado' : 'ciervo') : p.lleva;
      final i = Gente.persona(
        p,
        paso: va ? 1 + (anda + p.id).floor() % 4 : 0,
        pose: g?.pose ?? Pose.pie,
        fase: g?.fase ?? 0,
        izquierda: rumbo.dx < 0,
        cara: caraDe(p),
        espaldas: rumbo.dy < -rumbo.dx.abs() * .3 - 1 && (va || tuya != Offset.zero || g?.pose == Pose.sentada || p.hace == Hace.boda || p.hace == Hace.duelo),
        arma: protesta ? null : g?.arma ?? (va && p.oficio == Oficio.guardia ? a.mejorArma : null),
        util: g?.util ?? va && p.hace == Hace.trabaja && lleva.isEmpty,
        lleva: g?.pose == Pose.golpea ? '' : lleva,
        panuelo: p.bando != null && conocidas.contains(p.bando) ? Color(p.bando!.color) : null,
      );
      if (sube == 0) {
        pisa(o, 8);
        final f = s.a(centro);
        if (deNoche && f < 9 && f > 1 && a.madera > 0) {
          // De noche, la sombra huye del fuego.
          final w = (suelo - iso(centro)) / (suelo - iso(centro)).distance;
          tumba(i, o, Gente.pie, w.dx * 1.2, w.dy.abs() < .2 ? .2 : w.dy);
        } else {
          tumba(i, o, Gente.pie);
        }
      }
      cosas.add((s.x + s.y, () {
        if (p.id == m.elegida) _anillo(c, o);
        g?.detras?.call(o);
        img(i, o + Offset(0, 1 - bota), Gente.pie);
        g?.delante?.call(o);
        if (protesta) pon(Dibujos.de(a.guerra ? 'antorcha' : 'pancarta'), o + const Offset(4, -8));
        // Una pelea levanta polvo.
        if (p.globo == 'rayo' && p.globoHasta > a.paso && !quieto) {
          for (var k = 0; k < 6; k++) {
            final t = (m.reloj * 1.8 + k / 6) % 1, x = k * 1.05;
            c.drawRect(Rect.fromCenter(center: o + Offset(cos(x) * (4 + t * 6), sin(x) * 2 - 3 - t * 5), width: 5 - t * 3, height: 5 - t * 3), Paint()..color = (k.isEven ? Colors.white : const Color(0xFFD8CBB8)).withValues(alpha: .9 * (1 - t)));
          }
        }
      }));
    }
    _tu(c, a, suma: (k, f) => cosas.add((k, f)), img: img, sombra: (i, o) {
      pisa(o, 8);
      tumba(i, o, Gente.pie);
    });
    for (final x in a.zombis) {
      final s = m.donde(x.id, x.sitio), o = iso(s), i = Gente.zombi((m.reloj * (x.tipo == Muerto.corredor ? 5 : 2.5) + x.id).floor() % 2, x.tipo, x.id, o.dx > 0);
      pisa(o, x.tipo == Muerto.bruto ? 13 : 8);
      tumba(i, o, Offset(i.width / 2, i.height - 2));
      cosas.add((s.x + s.y, () => pon(i, o + const Offset(0, 2))));
    }
    // ---- Las curiosidades.
    final brillan = <void Function()>[];
    for (final (_, g, p) in _aLaVista(m)) {
      final o = iso(p);
      if (!amplia.contains(o)) continue;
      if (_hojaDe(g) case final h?) c.drawImage(h, (o - Offset(h.width / 2, h.height / 2)).roundedToPixel, q);
      for (final (i, d) in g.figuras(m.reloj, a, iso(m.donde(Mundo.tu, a.yo.sitio)) - o)) {
        final arbol = i.width == Maquetas.pieArbol.dx * 2 + 1, pie = arbol ? Maquetas.pieArbol : Offset(i.width / 2, i.height - 1), alto_ = d.dy < -9 ? 0.0 : 1.0;
        if (alto_ > 0) tumba(i, o + d, pie);
        void f() => img(i, o + d, pie);
        cosas.add((p.x + p.y + d.dy / 4, f));
        if (g.brilla) brillan.add(f);
      }
    }
    c.saveLayer(amplia, Paint()..color = Colors.black.withValues(alpha: fuerza));
    for (final f in sombras) {
      f();
    }
    c.restore();
    cosas.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, f) in cosas) {
      f();
    }

    for (final (de, al, arma, cuando) in a.disparos) {
      if (cuando < a.paso - 1) continue;
      final f = iso(de, 6 + _alturaMuro(a, de)), g = iso(al, 6);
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
    _noche(c, a, amplia, cerradas);
    if (deNoche) {
      for (final f in brillan) {
        f();
      }
    }
    // Quien duerme, se nota: en su cama, al raso o por encima del tejado.
    if (e > 1.1 && !quieto) {
      for (final (o, id) in duermen) {
        _zetas(c, o, id, q);
      }
      for (final h in roncan) {
        _zetas(c, iso(h.sitio, altoDe(h.que, h.nivel) + 2), h.parcela, q);
      }
    }
    // Los ojos de los muertos se ven aunque no haya luz.
    for (final x in a.zombis) {
      if (x.tipo == Muerto.saqueador) continue;
      final o = iso(m.donde(x.id, x.sitio)), i = o.dx > 0, grande = x.tipo == Muerto.bruto;
      for (final d in grande ? const [-2.0, 1.0] : x.tipo == Muerto.corredor ? const [1.0, 3.0] : const [0.0, 2.0]) {
        final r = Rect.fromLTWH((o.dx + (i ? -d - 1 : d)).roundToDouble(), (o.dy + (grande ? -9 : -6)).roundToDouble(), 1, 1);
        c
          ..drawRect(r.inflate(1), Paint()..color = const Color(0x66FF4B4B))
          ..drawRect(r, Paint()..color = const Color(0xFFFF6B5B));
      }
      if (e < 1.2) c.drawCircle(o, 4 / e, Paint()..color = rojoA);
    }
    _lazos(c, a, q);
    // Los bocadillos, por encima de la noche: se tienen que leer siempre.
    {
      // De lejos, solo quien te busca, a un tamaño que se lea.
      final gordo = max(1.0, 1.7 / e), hueco = e < 1.3 ? 46.0 : 24.0;
      // Donde hay mucha gente junta, solo algunos: que se vea quién habla. Quien te busca, siempre.
      final puestos = <Offset>[];
      for (final p in [...a.gente.where((p) => p.busca > 0), ...a.gente.where((p) => p.busca == 0)]) {
        final g = p.busca > 0 ? 'aviso' : p.enferma ? 'fiebre' : p.globoHasta > a.paso ? p.globo : p.mordida >= 0 ? 'sangre' : p.hace == Hace.afan && p.afan != null && p.id % 2 == a.paso ~/ 40 % 2 ? p.afan!.que.icono : p.hace == Hace.corrillo ? 'chisme' : p.hace == Hace.duelo && p.id % 3 == 0 ? 'llanto' : p.hace == Hace.pasea && p.id < p.pareja ? 'amor' : p.hace == Hace.boda && p.id % 4 == 0 ? 'musica' : '';
        if (g.isEmpty || e < 1.3 && p.busca == 0) continue;
        final o = iso(m.donde(p.id, p.sitio), alturas[p.id] ?? 0) + const Offset(7, -14);
        if (!amplia.contains(o) || puestos.any((x) => (x.dx - o.dx).abs() < hueco && (x.dy - o.dy).abs() < hueco * .7)) continue;
        puestos.add(o);
        c
          ..save()
          ..translate(o.dx, o.dy)
          ..scale(gordo)
          ..translate(-o.dx, -o.dy)
          ..drawRect(Rect.fromLTWH(o.dx - 5, o.dy - 11, 9, 13), Paint()..color = tintaA)
          ..drawRect(Rect.fromLTWH(o.dx - 6, o.dy - 10, 11, 11), Paint()..color = tintaA)
          ..drawRect(Rect.fromLTWH(o.dx - 5, o.dy - 10, 9, 11), Paint()..color = Colors.white)
          ..drawRect(Rect.fromLTWH(o.dx - 5, o.dy + 2, 2, 2), Paint()..color = tintaA)
          ..drawImage(Dibujos.de(g), Offset(o.dx - 4, o.dy - 8), q)
          ..restore();
      }
    }
    if (e < cortaValle + .08) {
      c.saveLayer(vista, Paint()..color = Colors.black.withValues(alpha: (cortaValle + .08 - e) / .16));
      _lejos(c, s, vista);
      c.restore();
    }
    c.restore();
    _cae(c, s);
  }

  /// Lo que cae del cielo, por delante de todo.
  void _cae(Canvas c, Size s) {
    final a = m.a;
    if (a.ventisca) c.drawRect(Offset.zero & s, Paint()..color = Colors.white.withValues(alpha: .28));
    if (!quieto) {
      final f = Paint()..color = (a.ventisca ? sombraNieve : sombraMapa).withValues(alpha: .7), n = a.verde ? 0 : a.ventisca ? 190 : 22, viento = a.ventisca ? 240.0 : 9.0, cae = a.ventisca ? 2.5 : 1.0;
      for (var k = 0; k < n; k++) {
        final v = 22 + k % 5 * 9, x = (k * 97.3 + m.reloj * viento + sin(m.reloj + k) * 8) % s.width, y = (k * 53.7 + m.reloj * v * cae) % s.height;
        c.drawRect(Rect.fromLTWH(x, y, a.ventisca ? 9.0 + k % 9 : 2.0 + k % 2, 2.0 + k % 2), f);
      }
    }
  }

  void _fuego(Canvas c, Offset o, bool apagado) => _llamas(c, o, apagado, m.reloj);

  /// Lo alto que está quien pisa la pasarela. En el suelo, 0.
  double _alturaMuro(Aldea a, Punto p) {
    if (!a.dentro(p)) return 0;
    final d = [p.y - a.muroA, a.muroB - p.x, a.muroB - p.y, p.x - a.muroA], n = d.reduce(min), lado_ = d[2] < n + .1 ? 2 : d[1] < n + .1 ? 1 : d.indexOf(n);
    if (n < .2 || n > 1.7) return 0;
    final x = lado_ == 1 ? a.muroB : lado_ == 3 ? a.muroA : p.x.round(), y = lado_ == 0 ? a.muroA : lado_ == 2 ? a.muroB : p.y.round();
    if ((x - 28).abs() < 3 || (y - 28).abs() < 3) return 0;
    final t = a.muro.where((t) => t.sitio.x == x && t.sitio.y == y).firstOrNull;
    if (t == null || t.vida < .5) return 0;
    // Sin pasarela, quien defiende los lados de delante se sube a un cajón: si no, el muro lo tapa.
    return t.nivel > 1 ? altoPasarela.toDouble() : lado_ == 1 || lado_ == 2 ? 9 : 0;
  }

  /// La hora dorada tiñe, y de noche solo se ve lo que alumbra algo: el fuego, los faroles y las ventanas.
  void _noche(Canvas c, Aldea a, Rect vista, Set<Casa> cerradas) {
    final h = a.hora, n = h >= 21 || h < 5 ? 1.0 : h >= 18 ? (h - 18) / 3 : h < 8 ? (8 - h) / 3 : 0.0, dorada = max(0.0, 1 - (h - 17).abs() / 1.6) + max(0.0, 1 - (h - 8.6).abs() / 1.2);
    if (dorada > 0) {
      c.drawRect(vista, Paint()..blendMode = BlendMode.multiply..color = Color.lerp(Colors.white, const Color(0xFFFFEEDF), dorada.clamp(0, 1))!);
    }
    if (n <= 0) return;
    // En qué casas hay luz: donde alguien vive y aún no duerme, o donde se cuida a alguien. Al dormir queda el rescoldo.
    double lumbre(Casa x) {
      if (!x.hecha || a.madera <= 0 || x.que == Edificio.hoguera) return 0;
      if (x.que == Edificio.torre || x.que == Edificio.enfermeria && a.gente.any((p) => p.hace == Hace.cama)) return .9;
      if (x.camas == 0) return h < 21 && h > 6 ? .8 : .12;
      final l = a.gente.where((p) => p.hogar == x.parcela);
      return l.isEmpty ? 0 : l.every((p) => p.hace == Hace.duerme) ? .4 : .95;
    }

    c.saveLayer(vista, Paint());
    c.drawRect(vista, Paint()..color = const Color(0xFF1B2A52).withValues(alpha: .8 * n));
    void luz(Offset o, double r, double f) => c
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(1, .68)
      ..drawCircle(Offset.zero, r, Paint()..blendMode = BlendMode.dstOut..shader = ui.Gradient.radial(Offset.zero, r, [Colors.black.withValues(alpha: f), Colors.black.withValues(alpha: f * .6), Colors.transparent], const [0, .45, 1]))
      ..restore();
    if (a.madera > 0) luz(iso(const Punto(28, 27), 8), 118 + 3 * sin(m.reloj * 7), .95);
    for (final x in a.casas) {
      final k = lumbre(x);
      if (k <= 0) continue;
      // Abierta, se ve entera por dentro; cerrada, solo el cerco de las ventanas.
      cerradas.contains(x) ? luz(iso(x.sitio, x.que == Edificio.torre ? altoDe(x.que, x.nivel) * .7 : 10), x.que == Edificio.torre ? 62 : 38, .7 * k) : luz(iso(x.sitio, 6), 34, .85);
    }
    for (final p in [Punto(28, a.muroA * 1.0), a.puertaSur, Punto(a.muroA * 1.0, 28), Punto(a.muroB * 1.0, 28)]) {
      luz(iso(p, 14), 36, .7);
    }
    for (final p in a.gente) {
      if (p.oficio == Oficio.guardia && p.hace == Hace.trabaja) luz(iso(m.donde(p.id, p.sitio), 8 + _alturaMuro(a, p.sitio)), 24, .65);
    }
    c.restore();
    // Las ventanas, por encima de la noche.
    for (final x in cerradas) {
      final k = lumbre(x) * n;
      if (k <= 0) continue;
      final o = iso(x.sitio);
      c.drawImage(Maquetas.luces(x.que, nivel: x.nivel, nevado: !a.verde, tono: x.parcela), (o - Maquetas.pie).roundedToPixel, Paint()..filterQuality = FilterQuality.none..color = Colors.white.withValues(alpha: k));
      final w = o - Offset(0, altoDe(x.que, x.nivel) * .4);
      c.drawCircle(w, 30, Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.radial(w, 30, [brasa.withValues(alpha: .22 * k), Colors.transparent]));
    }
    if (a.madera > 0) {
      final o = iso(const Punto(28, 27.3), 6);
      c.drawCircle(o, 96, Paint()..blendMode = BlendMode.softLight..shader = ui.Gradient.radial(o, 96, [brasa.withValues(alpha: .9 * n), Colors.transparent]));
    }
  }
}

/// Las motas de la nieve: una hoja que se repite hasta donde llegue la vista. Es lo único que hay en lo vacío.
void _motas(Canvas c, Rect vista, Paint q, bool verde) {
  final i = Maquetas.motas(verde), w = i.width * 1.0;
  for (var y = (vista.top / w).floor() * w; y < vista.bottom; y += w) {
    for (var x = (vista.left / w).floor() * w; x < vista.right; x += w) {
      c.drawImage(i, Offset(x, y), q);
    }
  }
}

/// La sombra de una planta, arrastrada por el suelo.
void _arrastra(Canvas c, List<Offset> planta, Offset d, Paint q) {
  for (final (k, p) in planta.indexed) {
    final n = planta[(k + 1) % planta.length];
    c.drawPath(Path()..addPolygon([p, n, n + d, p + d], true), q);
  }
}

/// Por dónde sale el humo de cada casa, según su nivel.
const _humos = <Edificio, List<Offset>>{
  Edificio.cabana: [Offset(13, -38), Offset(13, -52), Offset(13, -68)],
  Edificio.taller: [Offset(-1, -46), Offset(-1, -58), Offset(6, -66)],
};

/// La hoguera: un corro de piedras, leña y llamas que se mueven.
void _llamas(Canvas c, Offset o, bool apagado, double reloj) {
  final q = Paint()..isAntiAlias = false;
  void px(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH((o.dx + x).roundToDouble(), (o.dy + y).roundToDouble(), w, h), q..color = k);
  void piedra(int k) {
    final g = k * pi / 5, x = cos(g) * 11, y = sin(g) * 5.5;
    px(x - 3, y - 4, 6, 5, tintaA);
    px(x - 2, y - 3, 4, 3, sombraMapa);
    px(x - 2, y - 3, 3, 1, Colors.white);
  }

  for (var k = 5; k < 10; k++) {
    piedra(k);
  }
  px(-9, -3, 18, 5, negroMapa);
  px(-8, -4, 15, 2, sombraMapa);
  px(-5, -2, 13, 2, negroMapa);
  if (!apagado) {
    final f = (reloj * 7).floor();
    for (final (alto, ancho, k) in const [(20.0, 8.0, rojoA), (17.0, 6.5, brasa), (12.0, 4.5, Color(0xFFFFD27A)), (6.0, 2.5, Colors.white)]) {
      for (var j = 0.0; j < alto; j++) {
        final t = j / alto, w = ancho * sqrt(1 - t) * (.75 + .25 * sin(t * 5 + f * 1.7)), x = sin(t * 4 + f * 2.1) * t * 3;
        if (w > .6) px(x - w, -3 - j, w * 2, 1, k);
      }
    }
    for (var k = 0; k < 4; k++) {
      final t = (reloj * .7 + k * .27) % 1;
      px(sin(k * 9 + t * 5) * 7, -16 - t * 26, 1, 2, brasa.withValues(alpha: 1 - t));
    }
  }
  for (var k = 0; k < 5; k++) {
    piedra(k);
  }
}

void _anillo(Canvas c, Offset o) => c.drawOval(
  Rect.fromCenter(center: o, width: 15, height: 7),
  Paint()
    ..color = brasa
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5,
);
