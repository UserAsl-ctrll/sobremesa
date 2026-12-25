part of 'aldea_mapa.dart';

/// Lo que hace cada cual, gesto a gesto. Para un oficio nuevo basta un caso en `_gestoDe`.

/// Un momento de alguien: la postura y lo que pasa alrededor.
class Gesto {
  Gesto(this.pose, {this.golpe = 0, this.mira, this.util, this.arma, this.detras, this.delante});
  final Pose pose;

  /// De 0, con el brazo en alto, a 1, ha caído.
  final double golpe;

  /// Hacia dónde mira, desde donde está.
  final Offset? mira;
  final bool? util;
  final Arma? arma;

  /// Lo que se pinta antes y después de la persona. Recibe dónde está.
  final void Function(Canvas c, Offset o)? detras, delante;
}

/// Astillas, chispas o esquirlas que saltan desde un punto. `t` va de 0 a 1.
void _saltan(Canvas c, Offset o, double t, List<Color> k, {int n = 6, double fuerza = .8}) {
  if (t < 0) return;
  for (var i = 0; i < n; i++) {
    final p = o + Offset.fromDirection(i * 6.28 / n + i % 3 * .4, t * fuerza * (.6 + i % 3 * .25));
    c
      ..punto(p, .075 * (1 - t * .6), tinta.withValues(alpha: .7 * (1 - t)))
      ..punto(p, .05 * (1 - t * .6), k[i % k.length].withValues(alpha: 1 - t));
  }
}

/// Una nube de polvo.
void _polvareda(Canvas c, Offset o, double reloj, {double r = .7, double alfa = 1}) {
  for (var k = 0; k < 7; k++) {
    final t = (reloj * 1.5 + k / 7) % 1;
    _soplo.pon(c, o + Offset.fromDirection(k * .9, r * (.3 + t * .8)), esc: r * (.7 - t * .3), alfa: (.8 * (1 - t) * alfa).clamp(0, 1), filtro: tinte(k.isEven ? Colors.white : const Color(0xFFD8CBB8)));
  }
}

/// Una bocanada blanda: humo, polvo y vaho salen todos de aquí.
Estampa get _soplo => Estampa('soplo', const Rect.fromLTRB(-1, -1, 1, 1), 40, (c) {
      for (final (x, y, r) in const [(0.0, 0.0, .9), (-.3, .2, .55), (.3, .15, .5), (.05, -.35, .5)]) {
        c.drawCircle(Offset(x, y), r, Paint()..shader = ui.Gradient.radial(Offset(x, y), r, const [Color(0xB3FFFFFF), Color(0x66FFFFFF), Color(0x00FFFFFF)], const [0, .5, 1]));
      }
    });

/// El fuego, desde arriba: lenguas que se mueven, chispas que se van con el viento y el resplandor. Con `fuerza` 0, brasas.
void llamas(Canvas c, Offset o, double fuerza, double reloj) {
  if (fuerza <= 0) {
    for (var k = 0; k < 5; k++) {
      c.punto(o + Offset.fromDirection(k * 1.3, .22), .05, const Color(0xFFB4532E).withValues(alpha: .5 + .4 * sin(reloj * 2 + k)));
    }
    return;
  }
  c.drawCircle(o, 1.5, Paint()..blendMode = BlendMode.plus..shader = ui.Gradient.radial(o, 1.5, [brasa.withValues(alpha: .38), const Color(0x00E8823A)]));
  // Lenguas blandas, de fuera a dentro, sin borde: la tinta la ponen las piedras del corro.
  for (final (n, (r, k)) in const [(.46, Color(0xE6C8321E)), (.37, Color(0xFFF07F2E)), (.26, Color(0xFFFFC94A)), (.14, Color(0xFFFFF3C4))].indexed) {
    final p = blanda([
      for (var i = 0; i < 12; i++) o + Offset(.03, -.05) * n.toDouble() + Offset.fromDirection(i * pi / 6 + sin(reloj * 1.3 + n) * .25, r * fuerza * (i.isEven ? 1.25 + .3 * sin(reloj * 9 + i * 2.3 + n) : .6 + .1 * sin(reloj * 7 + i))),
    ]);
    c.drawPath(p, Paint()
      ..color = k
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .035));
  }
  for (var k = 0; k < 6; k++) {
    final t = (reloj * .6 + k * .19) % 1;
    c.punto(o + Offset(sin(k * 9.0) * .3 + t * 1.1 + sin(t * 7 + k) * .1, cos(k * 5.0) * .3 - t * 1.3), .045 * (1 - t * .5), const Color(0xFFFFC94A).withValues(alpha: 1 - t));
  }
}

/// Humo de una chimenea, que se va hacia el nordeste.
void _humo(Canvas c, Offset o, double reloj) {
  for (var n = 0; n < 5; n++) {
    final t = (reloj * .16 + n / 5) % 1;
    _soplo.pon(c, o + Offset(t * 1.7 + sin(t * 6 + n) * .12, -t * 1.5), esc: .25 + t * .6, alfa: .75 * (1 - t) * min(1, t * 6));
  }
}

/// El aro que llevas tú, de oro, y quien tienes elegido, blanco.
void _anillo(Canvas c, Offset o, double reloj, {Color k = const Color(0xFFFFC94A), double r = .56, double? lleva}) {
  final z = r + sin(reloj * 4) * .03;
  c
    ..drawCircle(o + const Offset(0, .05), z, raya(tinta, .14))
    ..drawCircle(o + const Offset(0, .05), z, raya(k, .08));
  // Lo que lleva hecho de su tarea, en naranja.
  if (lleva != null) c.drawArc(Rect.fromCircle(center: o + const Offset(0, .05), radius: z), -pi / 2, 2 * pi * lleva, false, raya(brasa, .1));
}

/// Una pancarta, o una antorcha si la cosa ha ido a más.
void _pancarta(Canvas c, Offset o, bool antorcha, double reloj) {
  final a = o + const Offset(.3, .02), b = o + Offset(.42 + sin(reloj * 5) * .05, -.95);
  c
    ..drawLine(a, b, raya(tinta, .11))
    ..drawLine(a, b, raya(maderaClara, .06));
  if (antorcha) {
    c
      ..drawCircle(b, .2 + .03 * sin(reloj * 11), Paint()..color = const Color(0xFFF07F2E))
      ..drawCircle(b, .11, Paint()..color = const Color(0xFFFFE58A));
    return;
  }
  c.en(b, () {
    c
      ..bulto(cuadro(-.34, -.24, .68, .4, .03), Colors.white, grueso: .03, borde: .045)
      ..linea(-.2, -.11, .2, -.11, rojoA, .06)
      ..linea(-.2, .03, .08, .03, rojoA, .06);
  }, giro: sin(reloj * 5) * .12);
}

/// Cada cuántos segundos da un golpe cada oficio, y tú cuando ayudas.
const compas = {Oficio.lenador: 1.5, Oficio.cantero: 1.7, Oficio.constructor: 1.1, Oficio.herrero: 1.3, Oficio.carnicero: 1.5, Oficio.inventor: 2.1}, tuCompas = 1.4;
double _vuelta(int id, double cada, double reloj) => reloj / cada + id * .37;

/// A ratos se suelta el martillo y se empuja lo que no encaja.
bool _empuja(int id, double reloj) => (reloj / 5 + id * .4).floor() % 3 == 0;

/// Los golpes que han caído desde `antes`, cada uno con su oficio y su sitio, para que se oigan justo cuando se ven.
Iterable<(Oficio, Offset)> golpesDesde(Mundo m, double antes) sync* {
  bool cae(int id, double cada) => (_vuelta(id, cada, m.reloj) - .52).floor() > (_vuelta(id, cada, antes) - .52).floor();
  final y = m.a.yo, con = y.ayuda ? m.a.persona(y.con)?.oficio : null;
  if (compas.containsKey(con) && cae(1, tuCompas)) yield (con!, deP(y.sitio));
  for (final p in m.a.gente) {
    final cada = compas[p.oficio];
    if (cada == null || p.hace != Hace.trabaja || p.lleva.isNotEmpty || p.destino != null && p.sitio.a(p.destino!) > .2 || !cae(p.id, cada)) continue;
    if (p.oficio == Oficio.constructor && _empuja(p.id, m.reloj)) continue;
    yield (p.oficio!, m.sitioDe(p));
  }
}

extension _Escena on MapaPintor {
  /// Un golpe cada `cada` segundos: dónde está el brazo y cuánto hace que ha caído, de 0 a 1 (o -1 si aún no).
  (double, double) _golpe(int id, double cada) {
    final t = _vuelta(id, cada, m.reloj) % 1;
    return t < .42 ? (0, -1) : t < .52 ? ((t - .42) * 10, -1) : (max(0.0, 1 - max(0.0, t - .74) * 4), (t - .52) / .48);
  }

  Gesto _gestoDe(Persona p, Offset o, bool fuera, Set<int> golpeados) {
    final a = m.a, reloj = m.reloj, dir = p.id.isEven, lado_ = Offset(dir ? 1 : -1, .15);
    Offset hacia(Punto x) => deP(x) - o;
    // Dos que se han enganchado se dan de puñetazos, por turnos.
    if (p.globo == 'rayo' && p.globoHasta > a.paso) {
      final otra = a.gente.where((q) => q != p && q.globo == 'rayo' && q.globoHasta > a.paso && q.sitio.a(p.sitio) < 3).firstOrNull;
      if (otra != null) return Gesto(Pose.puno, golpe: _golpe(p.id < otra.id ? 0 : 1, .7).$1, mira: hacia(otra.sitio));
    }
    switch (p.hace) {
      case Hace.pelea:
        // Con qué pega cada cual lo dicen sus tiros. La llama se pinta en `_efectos`, por encima del muro.
        final tiro = a.disparos.where((d) => d.$1.a(p.sitio) < .3).lastOrNull, hace = tiro == null ? 9.0 : a.paso + m.parte - tiro.$4;
        final arma = m.armados[p.id] = tiro?.$3 ?? m.armados[p.id] ?? a.mejorArma, lejos = arma == Arma.mosquete || arma == Arma.ballesta || arma == Arma.arco;
        return Gesto(Pose.golpea, golpe: lejos ? hace.clamp(0, 1) : _golpe(p.id, .8).$1, arma: arma, mira: tiro != null ? hacia(tiro.$2) : a.zombis.isEmpty ? o - const Offset(28, 28) : hacia(a.zombis.reduce((x, y) => x.sitio.a(p.sitio) < y.sitio.a(p.sitio) ? x : y).sitio));
      case Hace.fuego when p.menor && a.hora < 20:
        // Bolas de nieve por la plaza. En verde, una pelota.
        final t = (reloj * .55 + p.id * .31) % 1;
        return Gesto(Pose.lanza, golpe: t < .1 ? t * 10 : max(0, 1 - (t - .1) * 2), mira: lado_, delante: (c, o) {
          if (t > .07 && t < .4) c.bulto(redondo(o + lado_ * (.3 + t * 5), .09 + sin(t / .4 * pi) * .05), a.verde ? rojoA : Colors.white, grueso: .02, borde: .03);
        });
      case Hace.fuego:
        final f = hacia(centro);
        if (p.globo == 'fiesta' && p.globoHasta > a.paso || f.distance > 5.5) return Gesto(Pose.pie, mira: f);
        return Gesto(Pose.sentada, mira: f, detras: (c, o) => c.en(o - f / max(.1, f.distance) * .1, () => c.pieza('banco', Offset.zero), giro: f.direction));
      case Hace.almuerzo:
        // Un cuenco que humea. En la barca, sin salir de ella.
        final f = hacia(centro), cerca = f.distance < 5.5, barca = !cerca && p.oficio == Oficio.pescador && a.sabe(Invento.barca), d = cerca ? f / max(.1, f.distance) : const Offset(0, 1);
        return Gesto(Pose.sentada, mira: d, detras: (c, o) => barca ? c.cosa('barco1', o) : c.en(o - d * .1, () => c.pieza('banco', Offset.zero), giro: d.direction), delante: (c, o) {
          final q = o + d * .36, t = (reloj * .4 + p.id * .3) % 1;
          c
            ..bulto(redondo(q, .13), maderaClara, grueso: .02, borde: .035)
            ..drawCircle(q, .08, Paint()..color = const Color(0xFFD98A3D));
          _soplo.pon(c, q + Offset(t * .15, -t * .45), esc: .1 + t * .14, alfa: .7 * (1 - t));
        });
      case Hace.charla || Hace.busca:
        return Gesto(Pose.pie, mira: hacia(a.yo.sitio));
      case Hace.boda:
        return Gesto(Pose.pie, mira: Offset.fromDirection(reloj * 1.5 + p.id));
      case Hace.duelo:
        return Gesto(Pose.pie, mira: a.tumbas.isEmpty ? null : hacia(a.tumbas.last));
      case Hace.corrillo:
        final otra = a.gente.where((q) => q != p && q.hace == Hace.corrillo).firstOrNull;
        return Gesto(Pose.pie, mira: otra == null ? null : hacia(otra.sitio));
      case Hace.escuela:
        return Gesto(Pose.sentada, mira: const Offset(0, -1));
      case Hace.trabaja:
        break;
      default:
        return Gesto(Pose.pie);
    }
    switch (p.oficio!) {
      case Oficio.lenador:
        final (g, t) = _golpe(p.id, compas[p.oficio]!);
        final (x, y, _) = p.arbol >= 0 ? a.terreno.bosque[p.arbol] : (p.sitio.x + 1, p.sitio.y, 0);
        final d = Offset(x, y) - o;
        if (p.arbol >= 0) golpeados.add(p.arbol);
        return Gesto(Pose.golpea, golpe: g, util: true, mira: d, delante: (c, o) => _saltan(c, o + d / max(.1, d.distance) * .75, t, const [Color(0xFFF0C98A), Color(0xFFC08A57)]));
      case Oficio.cantero:
        final (g, t) = _golpe(p.id, compas[p.oficio]!);
        final d = hacia(a.terreno.cantera);
        return Gesto(Pose.golpea, golpe: g, util: true, mira: d, delante: (c, o) => _saltan(c, o + d / max(.1, d.distance) * .8, t, const [Colors.white, Color(0xFFFFD27A), humo], fuerza: 1));
      case Oficio.constructor when p.lleva.isEmpty:
        final (g, t) = _golpe(p.id, compas[p.oficio]!);
        final empuja = _empuja(p.id, reloj);
        final obra = a.casas.where((h) => h.enObra && h.sitio.a(p.sitio) < 3.2).firstOrNull, d = obra == null ? o - const Offset(28, 28) : hacia(obra.sitio);
        // Primero hay que limpiar el solar, a paladas.
        if (obra != null && !obra.hecha && obra.avance < Casa.limpiar) {
          final u = d / max(.1, d.distance), nieve_ = m.nevada;
          return Gesto(Pose.golpea, golpe: g, mira: d, delante: (c, o) {
            final q = o + u * (.35 + .2 * g), punta = q + u * .55;
            c
              ..linea(q.dx, q.dy, punta.dx, punta.dy, maderaClara, .07)
              ..bulto(redondo(punta + u * .1, .15, .12), const Color(0xFF9FB0BC), grueso: .02, borde: .04);
            _saltan(c, punta, t, nieve_ ? const [Colors.white, Color(0xFFDCE8F2)] : const [Color(0xFF8A6A4A), Color(0xFFB08A60)], n: 7, fuerza: 1.2);
          });
        }
        // A ratos suelta el martillo y empuja lo que no encaja.
        if (empuja) return Gesto(Pose.empuja, golpe: (sin(reloj * 3 + p.id) + 1) / 2, mira: d);
        return Gesto(Pose.golpea, golpe: g, util: true, mira: d, delante: (c, o) => _saltan(c, o + d / max(.1, d.distance) * .7, t, const [Color(0xFFFFD27A), Color(0xFFF0C98A)], n: 4, fuerza: .5));
      case Oficio.herrero:
        final (g, t) = _golpe(p.id, compas[p.oficio]!);
        return Gesto(Pose.golpea, golpe: g, util: true, mira: const Offset(1, 0), detras: a.hay(Edificio.taller) ? null : (c, o) => c.cosa('yunque', o + const Offset(.8, .05)), delante: (c, o) => _saltan(c, o + const Offset(.75, 0), t, const [Colors.white, Color(0xFFFFD27A), brasa], n: 8));
      case Oficio.pescador:
        // Lanza, espera, y a veces pica.
        final t = (reloj * .07 + p.id * .29) % 1, d0 = a.sabe(Invento.barca) ? Offset(dir ? 2 : -2, 1) : hacia(a.terreno.vuelve(const Punto(6.25, 49))), d = d0 / max(.1, d0.distance) * 2.6, pica = t > .82, sube = t > .9 ? (t - .9) / .1 : 0.0;
        return Gesto(pica ? Pose.tira : Pose.pie, golpe: (sin(reloj * 9) + 1) / 2, util: true, mira: d, detras: a.sabe(Invento.barca) ? (c, o) => c.cosa('barco1', o, giro: d.direction) : null, delante: (c, o) {
          final f = o + d + Offset(0, sin(reloj * (pica ? 14 : 2) + p.id) * (pica ? .08 : .03)), punta = o + d / 2.6 * .95, cae = Offset.lerp(f, punta, sube)!, onda = (reloj * (pica ? 3 : .5) + p.id * .2) % 1;
          c.drawLine(punta, cae, raya(const Color(0xCCF1F3F5), .025));
          if (sube > 0) {
            c.bulto(redondo(cae, .24, .1), const Color(0xFF8FB9CC), grueso: .04, borde: .035);
          } else {
            c
              ..drawCircle(f, .1 + onda * .45, raya(Colors.white.withValues(alpha: .7 * (1 - onda)), .04))
              ..bulto(redondo(cae, .09), rojoA, grueso: .02, borde: .03);
          }
        });
      case Oficio.cazador:
        // Acecha, apunta y suelta. El ciervo a veces se entera.
        final t = (reloj * .09 + p.id * .23) % 1, d = Offset(dir ? 2.9 : -2.9, dir ? -.4 : .6), pone = t > .35;
        return Gesto(pone ? Pose.golpea : Pose.agachada, golpe: t < .72 ? 0 : 1, util: pone, mira: d, detras: (c, o) {
          final huye = t > .8 ? (t - .8) * 5 : 0.0;
          if (huye < .95) bicho(c, o + d * (1 + huye * 1.6), Especie.ciervo, 0, giro: d.direction + (huye > 0 ? 0 : .8), anda: huye > 0 ? reloj * 20 : null);
        }, delante: (c, o) {
          if (t < .72 || t > .8) return;
          final f = Offset.lerp(o, o + d, (t - .72) / .08)!, u = d / d.distance * .4;
          c
            ..drawLine(f, f + u, raya(tinta, .08))
            ..drawLine(f, f + u, raya(maderaClara, .04));
        });
      case Oficio.explorador:
        return Gesto(Pose.agachada, mira: lado_, delante: (c, o) => _saltan(c, o + lado_ * .5, (reloj * 1.4 + p.id * .3) % 1, const [humo, Color(0xFFC9C4BC)], n: 5, fuerza: .5));
      case Oficio.carnicero:
        final (g, t) = _golpe(p.id, compas[p.oficio]!);
        return Gesto(Pose.golpea, golpe: g, util: true, mira: const Offset(1, 0), detras: (c, o) => c.cosa('tajo', o + const Offset(.85, 0)), delante: (c, o) => _saltan(c, o + const Offset(.8, 0), t, const [rojoA, Color(0xFFE38BA5)], n: 4, fuerza: .4));
      case Oficio.inventor:
        final (g, t) = _golpe(p.id, compas[p.oficio]!);
        return Gesto(Pose.golpea, golpe: g, util: true, mira: const Offset(1, 0), detras: a.hay(Edificio.taller) ? null : (c, o) => c.cosa('mesa', o + const Offset(.95, 0)), delante: (c, o) => _saltan(c, o + const Offset(.9, 0), t, const [Color(0xFF8FC0DE), Colors.white, Color(0xFFFFD27A)], n: 8, fuerza: 1));
      case Oficio.sanador:
        return Gesto(Pose.agachada, mira: const Offset(-1, 0));
      case Oficio.educador:
        return Gesto(Pose.golpea, golpe: (reloj * .7).floor().isEven ? 1 : .3, util: true, mira: const Offset(1, 0), detras: a.hay(Edificio.escuela) ? null : (c, o) => c.cosa('encerado', o + const Offset(.9, 0)));
      case Oficio.hogar:
        return Gesto(Pose.agachada, mira: hacia(const Punto(28, 30.4)));
      default:
        // De guardia: de espaldas a casa.
        return Gesto(Pose.pie, util: p.oficio != Oficio.guardia, arma: p.oficio == Oficio.guardia ? a.mejorArma : null, mira: o - const Offset(28, 28));
    }
  }

  /// Tu figura, y el sitio al que vas.
  void _tu(Canvas c, Aldea a, {required Offset o, required void Function(double, void Function()) suma, required double dt, required double talla}) {
    final y = a.yo, viene = m.antes[Mundo.tu], d = viene == null ? Offset.zero : deP(y.sitio) - deP(viene), va = d.distance > .03, con = y.con < 0 ? null : a.persona(y.con), pinta = Pinta.tuya(y.color);
    if (a.fuera) return;
    if (!a.enPie) {
      // Fuera de combate: en el suelo, hasta que te despiertas.
      suma(o.dy, () => tumbado(c, o, pinta, giro: -.6, esc: talla));
      return;
    }
    final ayuda = y.ayuda && !va ? con?.oficio : null, golpea = const {Oficio.lenador, Oficio.cantero, Oficio.constructor, Oficio.herrero, Oficio.carnicero}.contains(ayuda);
    final (g, _) = _golpe(1, tuCompas);
    final pie = m.zancada(Mundo.tu, o, dt);
    final mira = va ? d : con != null ? deP(m.donde(con.id, con.sitio)) - o : const Offset(.2, 1), giro = m._gira(Mundo.tu, mira.direction, dt);
    if (y.destino case final p? when con == null) {
      final t = m.reloj % 1;
      suma(-1, () => c
        ..drawCircle(deP(p), .2 + t * .4, raya(tinta.withValues(alpha: .6 * (1 - t)), .13))
        ..drawCircle(deP(p), .2 + t * .4, raya(const Color(0xFFFFC94A).withValues(alpha: 1 - t), .07)));
    }
    suma(o.dy + .01, () {
      _anillo(c, o, m.reloj, r: .56 * talla);
      minion(c, o, pinta, giro: giro, anda: va ? pie : null, corre: a.ataque, pose: golpea ? Pose.golpea : ayuda != null ? Pose.agachada : Pose.pie, golpe: g, util: ayuda, esc: talla);
    });
  }

  /// La corona que flota sobre ti: se ve de noche y por encima de los tejados.
  void _corona(Canvas c, Offset o, double talla) {
    c.en(o + Offset(0, (-.82 + sin(m.reloj * 3.4) * .05) * talla), () => c.bulto(Path()..addPolygon(const [Offset(-.26, .14), Offset(-.31, -.17), Offset(-.13, -.02), Offset(0, -.24), Offset(.13, -.02), Offset(.31, -.17), Offset(.26, .14)], true), const Color(0xFFFFC94A), grueso: .04, borde: .06), sx: talla);
  }

  /// Los lazos de quien tienes elegido: rosa, su pareja; naranja, su familia; verde, a quien quiere; roja y a trozos, a quien no soporta.
  void _lazos(Canvas c, Aldea a) {
    final p = a.persona(m.elegida);
    if (p == null || m.escala < cortaValle) return;
    final o = m.sitioDe(p), l = [for (final x in a.gente) if (x != p) (x, p.con(x.id))]..sort((x, y) => y.$2.abs().compareTo(x.$2.abs()));
    var n = 0;
    for (final (x, t) in l) {
      final pareja = p.pareja == x.id, familia = p.padres.contains(x.id) || x.padres.contains(p.id);
      if (!pareja && !familia && (t.abs() < 28 || n++ > 5)) continue;
      final (k, icono) = pareja ? (const Color(0xFFF08FB4), 'amor') : t < -28 ? (alarma, 'roto') : familia ? (const Color(0xFFFFB04A), 'i_gente') : (const Color(0xFF7FD08F), 'bien');
      final z = m.sitioDe(x), d = z - o, v = (o + z) / 2 + Offset(d.dy, -d.dx) * .16;
      Offset en(double u) => Offset.lerp(Offset.lerp(o, v, u), Offset.lerp(v, z, u), u)!;
      final largo = max(3, (d.distance / .3).round());
      for (var j = 1; j < largo; j++) {
        // A trozos si no se soportan: se distingue también sin color.
        if (t < -28 && !pareja && j % 3 == 0) continue;
        c
          ..drawCircle(en(j / largo), .1, Paint()..color = tinta.withValues(alpha: .8))
          ..drawCircle(en(j / largo), .06, Paint()..color = k);
      }
      _chapa(c, en(.5), icono, max(.3, 11 / m.escala));
    }
  }

  /// Un icono en su chapa redonda.
  void _chapa(Canvas c, Offset o, String icono, double r, {Color fondo = Colors.white}) {
    c
      ..drawCircle(o + Offset(-r * .08, r * .14), r * 1.05, Paint()..color = const Color(0x4014182E))
      ..drawCircle(o, r, Paint()..color = fondo)
      ..drawCircle(o, r, raya(tinta, r * .16));
    _icono(c, o, icono, r * 1.3);
  }

  void _icono(Canvas c, Offset o, String n, double l) {
    if (caritas.containsKey(n)) return carita(c, o, l * .42, n);
    final h = Texturas.icono(const {'i_madera': 'i_lena', 'i_piedra': 'piedra'}[n] ?? n);
    if (h != null) c.drawImageRect(h, Offset.zero & Size(h.width.toDouble(), h.height.toDouble()), Rect.fromCenter(center: o, width: l, height: l), Paint()..filterQuality = FilterQuality.medium);
  }

  /// Zetas que suben. Se pintan por encima de la noche.
  void _zetas(Canvas c, Offset o, int id, double reloj) {
    for (var k = 0; k < 3; k++) {
      final t = (reloj * .3 + k / 3 + id * .17) % 1, l = .11 + t * .13, p = o + Offset(t * .7 + sin(t * 5 + id) * .1, -t * 1.1), z = Path()
        ..moveTo(p.dx - l, p.dy - l)
        ..lineTo(p.dx + l, p.dy - l)
        ..lineTo(p.dx - l, p.dy + l)
        ..lineTo(p.dx + l, p.dy + l);
      c
        ..drawPath(z, raya(tinta.withValues(alpha: sin(t * pi) * .8), .13))
        ..drawPath(z, raya(Colors.white.withValues(alpha: sin(t * pi)), .065));
    }
  }

  /// Lo que se le nota a alguien, si es que se le nota algo. Lo que dura (la fiebre, el hambre) asoma a ratos; lo que acaba de pasar, seguido.
  String _seLeNota(Aldea a, Persona p) {
    if (p.busca > 0) return 'aviso';
    if (p.globoHasta > a.paso && caritas.containsKey(p.globo)) return p.globo;
    if (p.hace == Hace.duerme || (a.paso ~/ 9 + p.id) % 4 != 0) return '';
    if (p.enferma) return 'fiebre';
    if (p.mordida >= 0) return 'sangre';
    if (p.hambre > 45) return 'hambre';
    if (a.ataque && p.menor || p.miedo > 80) return 'miedo';
    if (a.madera <= 0 && !a.verde && !p.techo) return 'frio';
    if ((p.seso?.cansa ?? 0) > 88) return 'sueno';
    return switch (p.hace) { Hace.corrillo => 'chisme', Hace.duelo => 'llanto', Hace.pasea when p.id < p.pareja => 'amor', Hace.boda => 'musica', _ => '' };
  }

  /// Las caritas, por encima de la noche. A quien está junto a otra persona a la que le pasa lo mismo le vale la misma, un poco más grande.
  void _globos(Canvas c, Aldea a, double e, bool Function(Offset) ve) {
    if (m.lejos) return;
    // Por encima de la cabeza, que de lejos queda más alta: las figuras crecen al alejarse.
    final r = max(.24, 9.5 / e), talla = (13 / e).clamp(1.0, 2.1), grupos = <(String, Offset, int)>[];
    for (final p in [...a.gente.where((p) => p.busca > 0), if (e > 15) ...a.gente.where((p) => p.busca == 0)]) {
      final g = _seLeNota(a, p);
      if (g.isEmpty) continue;
      final o = m.sitioDe(p) + Offset(r * .95 + .12 * talla, -.72 * talla - r * 1.25);
      if (!ve(o)) continue;
      final k = grupos.indexWhere((x) => x.$1 == g && (x.$2 - o).distance < 3.2);
      if (k >= 0) {
        grupos[k] = (g, grupos[k].$2, grupos[k].$3 + 1);
      } else if (grupos.every((x) => (x.$2 - o).distance > r * 2.6)) {
        grupos.add((g, o, 1));
      }
    }
    for (final (g, o, n) in grupos) {
      carita(c, o, r * (1 + .12 * min(n - 1, 3)), g, reloj: quieto ? 0 : m.reloj, pico: true);
    }
  }
}
