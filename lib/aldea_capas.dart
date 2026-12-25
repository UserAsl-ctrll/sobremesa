part of 'aldea_mapa.dart';

/// Las capas del mapa que no son gente: sitios, trastos, muro, disparos, niebla, noche y letreros.

/// Lo que hay en cada sitio del valle: pieza, y dónde, desde su centro.
const _piezas = <Sitio, List<(String, double, double)>>{
  Sitio.barrio: [('piso', -4.6, -3.6), ('casa', 4.4, -4.2), ('vieja2', 4.8, 1.2), ('vieja5', 3.2, 5.6), ('vieja0', -8.9, -3.8), ('tiendita', -4.8, 3.8), ('coche', .3, 1.5), ('garaje', 0, -5.6), ('cuerda0', .2, 4.4), ('cuerda1', -8.6, 3.2)],
  Sitio.granja: [('granero', -4, -2.6), ('silo', -.4, -4.2), ('casita', 4.6, -1.6), ('tractor', -1, 2.4), ('gallinas', -5, 3.6), ('pozo', 2, 3.4)],
  Sitio.hospital: [('hospital', 0, -2.6), ('farmacia', -5.2, 2.4), ('ambulancia', 1.4, 2.6), ('contenedor', 5.6, 1.6), ('tiendas', -.8, 5.6)],
  Sitio.biblioteca: [('biblioteca', 0, -2.8), ('estatua', 0, 2), ('quiosco', -4.6, 1.8), ('autobus', 5, 2.6)],
  Sitio.cuartel: [('barracon', -3.4, -3), ('barracon', 3.2, -3.4), ('torreta', -5.6, 2.6), ('camion', 1.8, 1.4), ('contenedor', -1.6, 4.6)],
  Sitio.isla: [('iglu', -1.8, -.6), ('cueva', 2, -1), ('focas', .6, 2)],
  Sitio.faro: [('faro', 0, -1.4), ('varada', 3.4, 1.6), ('secadero', -3.4, 1.4)],
};

/// Las casas de otra aldea, alrededor de su plaza.
const _barrioVecino = <(String, double, double)>[('casa2', -4.4, -3.4), ('casa1', 4.4, -3.8), ('almacen', 4.6, 3.4), ('casa1', -4.6, 3.8), ('casa0', .2, -5.6), ('casa0', .4, 5.4)];

/// El lago y lo que asoma de las ruinas junto a casa.
const _ruinasDeCasa = <(String, double, double)>[('vieja1', 44.4, 4.4), ('vieja4', 48.8, 6.4), ('vieja3', 52.2, 11.4), ('pozo', 48.2, 10.2), ('cuerda0', 46.2, 8.6), ('cuerda2', 50.2, 13.8), ('coche', 45.4, 12.4), ('caravana', 53, 5), ('contenedor', 41.4, 9.4)];

// ---------------------------------------------------------------- Las curiosidades

/// Las que han salido: su número, ella y dónde está.
List<(int, Gracia, Punto)> _aLaVista(Mundo m) => [
      for (final (k, g) in gracias.indexed)
        if (m.lejos || m.a.dia > k) (k, g, g.sitio != null ? m.a.terreno.vuelve(g.sitio!(m.a)) : _claro(m.valle, k)),
    ];
final _claros = <Terreno, List<Punto>>{};

/// Un claro del bosque para la curiosidad `k`: sin árboles, agua ni camino encima, y fuera del muro más grande. Siempre el mismo.
Punto _claro(Valle v, int k) => (_claros[v.t] ??= () {
      final r = <Punto>[], t = v.t, lejosDe = [(t.ruinas, 9.0), (t.cantera, 5.0), (t.vuelve(const Punto(47, 47)), 5.5), (t.vuelve(const Punto(11.5, 51.2)), 4.0)];
      for (var n = 0; n < gracias.length; n++) {
        var mejor = const Punto(28, 46), nota = -1e9;
        for (var i = 0; i < 260; i++) {
          final g = (n * .618 + i * .0131) * 2 * pi, d = 17 + i * 7 % 23 * .6, p = Punto(28 + cos(g) * d, 28 + sin(g) * d);
          if (p.x < 3 || p.y < 3 || p.x > 53 || p.y > 53 || (p.x - 28).abs() < 16.5 && (p.y - 28).abs() < 16.5) continue;
          if (v.agua(p.x, p.y) > -.35 || v.roca(p.x, p.y) > -.5 || v.lejosDeCamino(p.x, p.y) < 2.4 || lejosDe.any((q) => p.a(q.$1) < q.$2) || (p.x - 28).abs() < 3.4 || (p.y - 28).abs() < 3) continue;
          if (r.any((q) => q.a(p) < 6)) continue;
          // Cuantos menos árboles lo tapen, mejor.
          var malo = 0.0;
          for (final (x, y, talla) in t.bosque) {
            if (talla < 0) continue;
            final w = Punto(x, y).a(p);
            if (w < 3) malo += w < 1.7 ? 5 : 1;
          }
          final gana_ = -malo * 3 - i * .01;
          if (gana_ > nota) {
            nota = gana_;
            mejor = p;
          }
        }
        r.add(mejor);
      }
      return r;
    }())[k];

// ---------------------------------------------------------------- Quien viene y va

/// Por dónde va una expedición, y si va o vuelve.
(Offset, Offset) viajeEn(Mundo m, Expedicion x) {
  final a = m.a, s = x.aldea >= 0 ? m.valle.sendaVecina(x.aldea) : m.valle.senda(a.lugares[x.lugar].sitio), ahora = a.dia + (a.hora + m.parte / 6) / 24, ida = x.llega + 8 / 24, vuelta = x.vuelve + 8 / 24, sale = x.sale + 8 / 24, va = ahora < ida;
  final t = (va ? (ahora - sale) / max(.1, ida - sale) : 1 - (ahora - ida) / max(.1, vuelta - ida)).clamp(.0, 1.0);
  final desde = s.indexWhere((o) => (o - const Offset(28, 28)).distance > a.radio + 2), i = desde + (s.length - 1 - desde) * t, k = i.floor().clamp(0, s.length - 2), d = s[k + 1] - s[k];
  return (Offset.lerp(s[k], s[k + 1], i - k)!, va ? d : -d);
}

/// Dónde está la horda que viene. Sale del borde del valle a mediodía y llega al muro de noche.
Offset hordaEn(Aldea a, double x) => const Offset(28, 28) + Offset.fromDirection(a.hordaRumbo) * (58 - (54 - a.radio) * x);

/// Dos brasas donde tiene los ojos.
void ojosDe(Canvas c, Offset o, double giro, double e) {
  for (final s in const [-1.0, 1.0]) {
    final p = o + (Offset.fromDirection(giro) * .15 + Offset.fromDirection(giro + pi / 2) * (.085 * s)) * e;
    c
      ..drawCircle(p, .12 * e, Paint()..color = const Color(0x55FF4B4B))
      ..drawCircle(p, .05 * e, Paint()..color = const Color(0xFFFF6B5B));
  }
}

extension _Capas on MapaPintor {
  void _lugares(Canvas c, Rect vista, bool nevado) {
    final a = m.a, v = m.valle;
    void pon(String que, Offset o) => ponLugar(c, que, o, nevado);
    for (final (k, l) in a.lugares.indexed) {
      final o = m.lugarEn(k);
      if (!vista.inflate(12).contains(o)) continue;
      for (final (que, x, y) in _piezas[l.sitio]!) {
        pon(que, o + Offset(x, y));
      }
    }
    for (final (k, x) in a.vecinas.indexed) {
      final o = v.vecina(k);
      if (!vista.inflate(12).contains(o)) continue;
      if (x.caida) {
        for (final (i, (_, dx, dy)) in _barrioVecino.indexed) {
          if (i < 4) pon('vieja$i', o + Offset(dx, dy));
        }
        continue;
      }
      void valla(Canvas c, {required bool sombra}) {
        for (var i = 0; i < 40; i++) {
          final g = i * pi / 20, h = (i + 1) * pi / 20;
          // Una entrada abajo.
          if ((g - pi / 2).abs() < .28) continue;
          trozoDeMuro(c, Offset(cos(g), sin(g)) * 8, Offset(cos(h), sin(h)) * 8, 1, 1, i, nevado, sombra: sombra);
        }
      }

      const marco = Rect.fromLTRB(-9.5, -9.5, 9.5, 9.5);
      Estampa('vallaS', marco, 12, (c) => valla(c, sombra: true)).pon(c, o, alfa: .62);
      Estampa('valla$nevado', marco, 40, (c) => valla(c, sombra: false)).pon(c, o);
      pon('plaza_${x.gobierno.name}', o);
      for (final (que, dx, dy) in _barrioVecino) {
        pon(que, o + Offset(dx, dy));
      }
      if (!quieto) {
        _humo(c, o + const Offset(-4, -4), m.reloj + k);
        _humo(c, o + const Offset(4.6, -4.4), m.reloj + k * 2.3);
      }
      _bandera(c, o + const Offset(1.7, 7.9), banderas[x.gobierno]!, m.reloj + k);
    }
    for (final (que, x, y) in _ruinasDeCasa) {
      final o = deP(a.terreno.vuelve(Punto(x, y)));
      if (vista.inflate(4).contains(o)) pon(que, o);
    }
  }

  void _bandera(Canvas c, Offset o, Color k, double t) {
    c.sombrea(redondo(o, .1), 1.4);
    final p = Path()..moveTo(o.dx, o.dy - .3);
    for (var i = 0; i <= 8; i++) {
      p.lineTo(o.dx + i * .16, o.dy - .3 + sin(t * 4 - i * .8) * .07 * i / 4);
    }
    for (var i = 8; i >= 0; i--) {
      p.lineTo(o.dx + i * .16, o.dy + .42 + sin(t * 4 - i * .8) * .07 * i / 4);
    }
    c
      ..bulto(p..close(), k, grueso: .06, borde: .06)
      ..bulto(redondo(o, .13), const Color(0xFFFFC94A), grueso: .03, borde: .045);
  }

  /// La hierba y las piedras que se arriman a las paredes. Por delante de la puerta no crece nada.
  void _alrededor(Canvas c, Casa h, Tiempo t) {
    if (h.que == Edificio.hoguera) return;
    final (a, b) = planta(h.que, max(1, h.nivel));
    _matas(c, a, b, h.parcela * 31, t);
  }

  void _matas(Canvas c, double a, double b, int sal, Tiempo t) {
    for (var k = 0; k < 24; k++) {
      final z = sal + k, u = azarDe(z, 1) * 2 - 1, d = azarDe(z, 2) * .3;
      final p = switch (k % 4) { 0 => Offset(-a - d, u * b), 1 => Offset(u * a, -b - d), 2 => Offset(a + d, u * b), _ => Offset((.55 + .45 * u.abs()) * (u < 0 ? -a : a), b + d) };
      k % 6 == 4 ? c.pieza(piedra(z, t.nevado), p, esc: .16 + .12 * azarDe(z, 3), giro: z * 1.0) : c.pieza(mata(z, t), p, esc: .4 + .36 * azarDe(z, 4));
    }
  }

  /// Lo que hay por el suelo, sin gente: el muelle, la carga, el corral y los rincones que salen cuando hay quien los use.
  void _trastos(Canvas c, Aldea a, bool nevado, bool Function(Offset) ve, bool lejos) {
    if (m.semilla != a.semilla) return;
    final reloj = m.reloj, v = m.valle;
    {
      // El muelle entra en el agua por donde hay más.
      final o = v.muelle;
      if (ve(o)) {
        var g = 0.0, mas = -9.0;
        for (var k = 0; k < 24; k++) {
          final p = o + Offset.fromDirection(k * pi / 12, 3.2), h = v.agua(p.dx, p.dy);
          if (h > mas) {
            mas = h;
            g = k * pi / 12;
          }
        }
        final d = Offset.fromDirection(g), l = Offset(-d.dy, d.dx);
        c.cosa('muelle', o - d * .6, giro: g - pi / 2, nevada: nevado);
        // La flota crece con lo que sabéis: balsa, bote y velero.
        final barco = a.sabe(Invento.barca) ? 2 : a.sabe(Invento.redes) ? 1 : 0, mece = Offset(sin(reloj * .7), cos(reloj * .9)) * .05;
        if (a.enViaje(Viaje.barco) == null && (barco == 2 || a.cuantos(Oficio.pescador) > 0)) {
          c.cosa('barco$barco', o + d * (barco == 2 ? 2.6 : 2.2) + l * (barco == 2 ? 2.6 : 1.8) + mece, giro: g, esc: barco == 2 ? .8 : 1);
        }
      }
    }
    for (final (k, t) in a.tumbas.indexed) {
      if (ve(deP(t))) c.cosa('tumba${k % 5}', deP(t), nevada: nevado);
    }
    for (final (k, p) in a.estacas.indexed) {
      c.cosa('estacas${k % 4}', deP(p), giro: (deP(p) - const Offset(28, 28)).direction, nevada: nevado);
    }
    // Lo que hay guardado, a la vista de todo el mundo.
    for (final (n, cuanto, p) in [('madera', a.madera / 22, const Offset(30.1, 23.9)), ('piedra', a.piedra / 16, const Offset(26, 23.9)), ('comida', a.comida / 26, const Offset(34, 28.6))]) {
      if (cuanto < .15) continue;
      final k = cuanto.ceil().clamp(1, 5);
      c.cosa('pila_$n$k', p, nevada: nevado);
    }
    if (a.enCasa(Especie.gallina) + a.enCasa(Especie.cabra) > 0) {
      c.cosa('corral', const Offset(29.75, 36), nevada: nevado);
    }
    if (a.gente.any((p) => p.edad > 3 && p.edad < 14)) {
      final va = !quieto && a.gente.any((p) => p.menor && p.hace == Hace.fuego) ? sin(reloj * 2.4) * .4 : 0.0;
      c.en(const Offset(26.2, 35.7), () {
        c
          ..cosa('columpio', Offset.zero, nevada: nevado)
          ..linea(-.28, 0, -.28, va, const Color(0xFFF1E8D2), .035)
          ..linea(.28, 0, .28, va, const Color(0xFFF1E8D2), .035)
          ..cosa('asiento', Offset(0, va));
      });
    }
    if (a.cuantos(Oficio.hogar) > 0) {
      if (!a.ventisca) c.cosa('tendedero', const Offset(22, 30.4));
      c.cosa('caldero', const Offset(28, 30.4));
      if (!quieto && !lejos && a.hora > 7 && a.hora < 21) {
        for (var n = 0; n < 3; n++) {
          final t = (reloj * .4 + n / 3) % 1;
          c.drawCircle(Offset(28 + sin(t * 7 + n) * .08 + t * .4, 30.3 - t * .7), .08 + t * .14, Paint()..color = Colors.white.withValues(alpha: .55 * (1 - t)));
        }
      }
    }
    if (!a.verde && a.diaInv > 5) c.cosa('muneco', const Offset(31.9, 34.3));
    if (a.enViaje(Viaje.trineo) == null && a.muro.isNotEmpty) c.cosa(nevado ? 'trineo' : 'carro0', Offset(31.8, a.muroB + 2.3), giro: .3);
  }

  // ---------------------------------------------------------------- El muro

  /// El muro se pinta en dos veces: primero lo que echa en el suelo, con las demás sombras, y luego los troncos.
  void _muro(Canvas c, Aldea a, bool nevado, bool Function(Offset) ve, {bool sombra = false}) {
    if (a.muro.isEmpty && a.ensanche <= 0) return;
    final mA = a.muroA * 1.0, mB = a.muroB * 1.0, r = a.radio;
    void trozo(Punto p, int nivel, double vida, int r, String quien) {
      final o = ondula(p, r), lo = 28.0 - r, hi = 28.0 + r;
      final v = (vida * 5).ceil().clamp(0, 5);
      Estampa('muro$quien$r.${p.x}.${p.y}.$nivel.$v.$nevado$sombra', sombra ? const Rect.fromLTRB(-1.9, -1, 1.1, 1.9) : const Rect.fromLTRB(-1.15, -1.15, 1.15, 1.15), sombra ? 20 : 64, (c) {
        final z = (p.x * 7 + p.y * 13).round();
        void tramo(Punto de, Punto al) => trozoDeMuro(c, ondula(de, r) - o, ondula(al, r) - o, nivel, v / 5, z, nevado, sombra: sombra);
        // Siempre en el sentido del reloj: así se sabe cuál es el lado de fuera.
        final arriba = p.y == lo, abajo = p.y == hi, izq = p.x == lo, der = p.x == hi;
        if (arriba) {
          if (!izq) tramo(Punto(p.x - .5, p.y), p);
          if (!der) tramo(p, Punto(p.x + .5, p.y));
        }
        if (der) {
          if (!arriba) tramo(Punto(p.x, p.y - .5), p);
          if (!abajo) tramo(p, Punto(p.x, p.y + .5));
        }
        if (abajo) {
          if (!der) tramo(Punto(p.x + .5, p.y), p);
          if (!izq) tramo(p, Punto(p.x - .5, p.y));
        }
        if (izq) {
          if (!abajo) tramo(Punto(p.x, p.y + .5), p);
          if (!arriba) tramo(p, Punto(p.x, p.y - .5));
        }
      }).pon(c, o);
    }

    final h = a.hora, abierta = a.ataque || a.noche ? 0.0 : min(1.0, min((h - 6) * 2, (20 - h) * 2)).clamp(0.0, 1.0);
    for (final t in a.muro) {
      final x = t.sitio.x, y = t.sitio.y, medio = x == 28 || y == 28;
      if (!ve(deP(t.sitio))) continue;
      if (medio && !t.roto) {
        final giro = y == mA ? 0.0 : y == mB ? pi : x == mB ? pi / 2 : -pi / 2;
        // La que alguien abrió se queda de par en par hasta que vas a mirarla.
        final suya = a.caso?.fase.index ?? 0;
        if (!sombra) puerta(c, ondula(t.sitio, r), giro, suya > Pesquisa.va.index && suya <= Pesquisa.mirar.index && a.puertaDel(a.caso!.puerta).a(t.sitio) < .1 ? 1 : abierta, nevado);
        continue;
      }
      // Al lado de la puerta queda el hueco.
      if (((x - 28).abs() == 1 || (y - 28).abs() == 1) && (x == mA || x == mB || y == mA || y == mB) && !t.roto) continue;
      trozo(t.sitio, t.nivel, t.vida, r, '');
    }
    // El muro nuevo, estaca a estaca.
    if (a.ensanche > 0) {
      final hasta = 1 - a.ensanche / 60;
      for (var k = 14.0; k <= 42; k++) {
        for (final p in [Punto(k, 14), if (k > 14 && k < 42) Punto(42, k), Punto(k, 42), if (k > 14 && k < 42) Punto(14, k)]) {
          if ((p.x - 28).abs() < 2 || (p.y - 28).abs() < 2) continue;
          if ((atan2(p.y - 28, p.x - 28) / (2 * pi) + 1) % 1 < hasta) trozo(p, 1, 1, 14, 'n');
        }
      }
    }
    if (sombra) return;
    if (a.pesquisa || (a.caso?.quienes.isNotEmpty ?? false) && a.caso!.fase == Pesquisa.noche) _pasos(c, a, nevado);
    // La máquina que guarda cada puerta.
    for (final h in a.maquinas.entries) {
      final p = a.puestos[h.key], o = deP(p), tiro = a.tiros.where((t) => t.$1 == p).lastOrNull, t = tiro == null ? 9.0 : a.paso + m.parte - tiro.$4, al = tiro != null && t < 6 ? deP(tiro.$2) - o : o - const Offset(28, 28);
      maquina(c, h.value, o, m._gira(-100 - h.key, al.direction, .05), t < 1 ? t : 0);
    }
  }

  /// Las pisadas de quien abrió la puerta: van y vuelven, y se pierden donde la nieve ya está pisada.
  void _pasos(Canvas c, Aldea a, bool nevado) {
    final l = [for (final p in a.rastro) deP(p)], camino = <Offset>[];
    for (final (k, o) in l.indexed) {
      if (k > 0 && (o - l[k - 1]).distance < .1) break;
      camino.add(o);
    }
    if (camino.length < 2) return;
    // Van por un lado y vuelven por el otro.
    List<Offset> al(double lado) => [for (final (k, o) in camino.indexed) o + Offset.fromDirection((camino[min(k + 1, camino.length - 1)] - camino[max(0, k - 1)]).direction + pi / 2, lado)];
    pintaHuellas(c, [...camina(Pisa.bota, al(.34), esc: 1.25), ...camina(Pisa.bota, al(-.34).reversed.toList(), esc: 1.25, rastro: 1)], nevado, (_) => 1.0);
  }

  // ---------------------------------------------------------------- Lo que vuela y lo que estalla

  /// Lo que has mandado: la bandera donde acude quien pelea, la brea ardiendo y las estacas.
  void _mando(Canvas c, Aldea a, double reloj, double talla) {
    for (final (s, hasta) in a.fuegos) {
      final o = deP(s), r = a.radioFuego, queda = ((hasta - a.paso - m.parte) / 3).clamp(0.0, 1.0);
      c.drawCircle(o, r, Paint()..shader = ui.Gradient.radial(o, r, const [Color(0xAA1A1412), Color(0x881A1412), Color(0x001A1412)], const [0, .7, 1]));
      for (var k = 0; k < (r * 5).round(); k++) {
        llamas(c, o + Offset.fromDirection(k * 2.4, r * .82 * sqrt((k + .5) / (r * 5))), (.7 + .3 * azarDe(k, 3)) * queda, reloj + k * .37);
      }
    }
    for (final (k, b) in [a.bandera, a.bandera2].indexed) {
      if (b == null) continue;
      _bandera(c, deP(b), k == 0 ? const Color(0xFFE5484D) : const Color(0xFF4E8CC4), reloj);
      c.drawCircle(deP(b), .9 + .12 * sin(reloj * 4), raya(Colors.white.withValues(alpha: .7), .06));
    }
  }

  /// Quien se ha perdido grita desde el bosque, y se ve por encima de los árboles.
  void _gritos(Canvas c, Aldea a, double e, bool Function(Offset) ve) {
    for (final g in a.perdidos) {
      final o = deP(g.sitio), l = 1 / e, sube = quieto ? 0.0 : sin(m.reloj * 3 + g.id) * 2 * l, va = g.quien >= 0;
      if (!ve(o)) continue;
      for (final q in g.gente) {
        minion(c, deP(q.sitio), Pinta.de(q), giro: q.id * 1.7, esc: (13 / (e * .75)).clamp(1.0, 2.1));
      }
      final p = o + Offset(0, -34 * l + sube), w = 19 * l;
      final f = Path()
        ..addOval(Rect.fromCircle(center: p, radius: w))
        ..addPolygon([p + Offset(-7 * l, 14 * l), o + Offset(0, -4 * l), p + Offset(7 * l, 14 * l)], true);
      c
        ..drawPath(f, raya(tinta, 5 * l))
        ..drawPath(f, Paint()..color = va ? const Color(0xFFBFE4D2) : const Color(0xFFFFD98A));
      _icono(c, p, va ? 'i_puerta' : 'chisme', 24 * l);
      if (e > cortaValle) _texto(c, '${g.gente.length}', p + Offset(15 * l, -14 * l), l, talla: 14);
    }
  }

  /// Donde pasa algo que se arregla mandando a alguien: un cerco que late y su dibujo. Con alguien allí, lo que lleva hecho.
  void _apuros(Canvas c, Aldea a, double e, bool Function(Offset) ve) {
    for (final x in a.pendientes) {
      if (x.sitio == null) continue;
      final o = deP(x.sitio!), l = 1 / e, va = x.quien >= 0, late = quieto ? .5 : .5 + .5 * sin(m.reloj * 3.2);
      if (!ve(o)) continue;
      if (!va) c.drawOval(Rect.fromCenter(center: o, width: (54 + 16 * late) * l, height: (40 + 12 * late) * l), raya(const Color(0xFFFFD35C).withValues(alpha: 1 - .5 * late), 4 * l));
      final p = o + Offset(0, -36 * l), w = 19 * l, f = Path()
        ..addOval(Rect.fromCircle(center: p, radius: w))
        ..addPolygon([p + Offset(-7 * l, 14 * l), o + Offset(0, -6 * l), p + Offset(7 * l, 14 * l)], true);
      c
        ..drawPath(f, raya(tinta, 5 * l))
        ..drawPath(f, Paint()..color = va ? const Color(0xFFBFE4D2) : const Color(0xFFFFF3D0));
      _icono(c, p, apuros[x.clave]!.icono, 26 * l);
      final n = va ? x.faena / 5 : (x.hasta - a.paso) / (x.hasta - x.desde);
      c.drawArc(Rect.fromCircle(center: p, radius: w), -pi / 2, 2 * pi * n.clamp(0, 1), false, raya(va ? const Color(0xFF3F9C7A) : n < .3 ? const Color(0xFFF2473C) : const Color(0xFFFFB23E), 4 * l));
    }
  }

  void _efectos(Canvas c, Aldea a, double reloj) {
    for (final (de, al, arma, cuando) in a.disparos) {
      final t = a.paso + m.parte - cuando;
      if (t > 1.2) continue;
      final f = deP(de), g = deP(al), u = (g - f) / max(.1, (g - f).distance);
      if (arma == Arma.mosquete) {
        final q = (1 - t * 1.7).clamp(0.0, 1.0);
        if (q > 0) c.pieza('f_fogonazo', f + u * 1.15, giro: u.direction, esc: .75 + q * .5, alfa: min(1, q * 2));
        c.drawLine(f + u * 1.5, g, raya(const Color(0xFFFFE9A6).withValues(alpha: (.8 * (1 - t)).clamp(0, 1)), .06));
      } else {
        final p = Offset.lerp(f, g, min(1, t * 1.4))!;
        c
          ..drawLine(p - u * .5, p, raya(tinta, .1))
          ..drawLine(p - u * .5, p, raya(maderaClara, .05));
      }
      if (t > .6) _saltan(c, g, ((t - .6) / .6).clamp(0, 1), const [rojoA, Color(0xFF7FA23F), Colors.white], n: 7, fuerza: .7);
    }
    // Las máquinas: el proyectil en el aire y el golpe donde cae.
    for (final (de, al, que, cuando) in a.tiros) {
      final t = (a.paso + m.parte - cuando).clamp(0.0, 3.0).toDouble(), f = deP(de), g = deP(al);
      if (t < 1) {
        final p = Offset.lerp(f, g, t)!, alto = que == Maquina.catapulta ? sin(t * pi) : 0.0;
        if (que == Maquina.escorpion) {
          final u = (g - f) / max(.1, (g - f).distance);
          c
            ..drawLine(p - u * 1.1, p, raya(tinta, .16))
            ..drawLine(p - u * 1.1, p, raya(hierroK, .09));
        } else {
          c
            ..drawCircle(p + Offset(-alto * 1.5, alto * 1.7), .2, Paint()..color = const Color(0x5514182E))
            ..bulto(redondo(p, .2 + alto * .16), que == Maquina.canon ? const Color(0xFF3A3846) : const Color(0xFF8A869C), grueso: .06, borde: .055);
        }
        if (que == Maquina.canon) c.drawCircle(f + (g - f) / max(.1, (g - f).distance) * 1.2, .8 * (1 - t), Paint()..color = const Color(0xFFFFC94A).withValues(alpha: .9));
      } else {
        final r = que.radio * .5 + .4, s = (t - 1) / 2;
        for (var k = 0; k < 12; k++) {
          c.drawCircle(g + Offset.fromDirection(k * .9, r * (.3 + s) * (.6 + k % 3 * .3)), .42 * (1 - s), Paint()..color = (que == Maquina.canon ? (k.isEven ? brasa : humo) : k.isEven ? const Color(0xFFB9A58C) : Colors.white).withValues(alpha: 1 - s));
        }
      }
    }
    for (final e in m.efectos) {
      final t = (reloj - e.nace) / 1.6;
      if (t < 0 || t > 1) continue;
      final o = e.sitio, sale = 1 - pow(1 - t, 3).toDouble();
      switch (e.que) {
        case 'polvo':
          _polvareda(c, o, reloj, r: 1.5 + sale, alfa: 1.2 * (1 - t));
        case 'obra':
          _polvareda(c, o, reloj, r: 1.7 + sale, alfa: 1.2 * (1 - t));
          for (var k = 0; k < 10; k++) {
            final p = o + Offset.fromDirection(k * .628, .6 + sale * 2.6);
            c.bulto(Path()..addPolygon([for (var i = 0; i < 8; i++) p + Offset.fromDirection(i * pi / 4 + t * 3, (i.isEven ? .26 : .1) * (1 - t * .6))], true), k.isEven ? const Color(0xFFFFC94A) : Colors.white, grueso: 0, borde: .04);
          }
        case 'golpe':
          _saltan(c, o, t, [e.color, Colors.white], n: 10, fuerza: 1.3);
        case 'bum':
          for (final (k, r) in const [(Color(0xFFFF7A2E), 2.6), (Color(0xFFFFC94A), 1.8), (Colors.white, .9)]) {
            c.drawCircle(o, r * sale, Paint()..shader = ui.Gradient.radial(o, max(.01, r * sale), [k.withValues(alpha: 1 - t), k.withValues(alpha: 0)], const [.4, 1]));
          }
          _saltan(c, o, t, const [Color(0xFF7FA23F), Color(0xFFFFC94A)], n: 16, fuerza: 2.6);
        case 'onda':
          c.drawCircle(o, .3 + sale * 3, raya(e.color.withValues(alpha: 1 - t), .22 * (1 - t)));
      }
      if (e.texto.isEmpty && e.icono.isEmpty) continue;
      final l = 1 / m.escala, z = o + Offset(0, -.7 - sale * 26 * l), ver = t < .7 ? 1.0 : (1 - t) / .3;
      if (e.icono.isNotEmpty) _icono(c, z - Offset(13 * l, 0), e.icono, 20 * l);
      _texto(c, e.texto, z, l, color: e.color.withValues(alpha: ver), izquierda: e.icono.isNotEmpty);
    }
  }

  /// Letra con borde, para que se lea sobre lo que sea. `l` es lo que mide un punto de pantalla en el lienzo.
  void _texto(Canvas c, String t, Offset o, double l, {Color color = Colors.white, double talla = 15, bool izquierda = false}) {
    if (t.isEmpty) return;
    for (final borde in const [true, false]) {
      final p = TextPainter(
          text: TextSpan(
              text: t,
              style: TextStyle(fontFamily: 'Nunito', fontSize: talla, height: 1.15, fontWeight: FontWeight.w900, fontVariations: const [FontVariation.weight(900)], color: borde ? null : color, foreground: borde ? (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 4
                ..strokeJoin = StrokeJoin.round
                ..color = tinta.withValues(alpha: color.a)) : null)),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center)
        ..layout(maxWidth: 150);
      c
        ..save()
        ..translate(o.dx, o.dy)
        ..scale(l);
      p.paint(c, Offset(izquierda ? 0 : -p.width / 2, -p.height / 2));
      c.restore();
      p.dispose();
    }
  }

  // ---------------------------------------------------------------- El valle

  /// Quien va por los caminos, y la horda que se acerca.
  void _viajes(Canvas c, Aldea a, double reloj, double talla) {
    if (m.lejos) return;
    for (final x in a.expediciones) {
      final (o, d) = viajeEn(m, x);
      final u = d / max(.01, d.distance), agua = m.valle.agua(o.dx, o.dy) > 0;
      if (x.viaje == Viaje.barco && agua) c.cosa('barco${a.sabe(Invento.barca) ? 2 : 1}', o, giro: d.direction, esc: talla * (a.sabe(Invento.barca) ? .7 : 1.3));
      for (final (k, p) in x.gente.indexed) {
        minion(c, agua ? o + u * ((.5 - k * .6) * talla) : o - u * (k * 1.1 * talla) + Offset(-u.dy, u.dx) * (k.isEven ? .3 : -.3), Pinta.de(p), giro: d.direction, anda: agua ? null : reloj * 9 + k, esc: talla, sombra: !agua);
      }
    }
    if (a.hordaCerca case final x?) {
      final o = hordaEn(a, x), n = min(18, 5 + a.oleada);
      for (var k = 0; k < n; k++) {
        final p = o + Offset.fromDirection(k * 2.4, .9 * sqrt(k)) * talla * .8;
        criatura(c, p, k % 7 == 3 ? Muerto.bruto : Muerto.normal, a.plaga.index, k, giro: a.hordaRumbo + pi, anda: reloj * 6 + k, esc: talla);
      }
    }
  }

  /// Si ya se sabe lo que hay ahí: lo de cerca de casa, que crece con los días, y adonde ha llegado alguien.
  double _oculto(Aldea a, Offset o) {
    var r = (o - const Offset(28, 28)).distance - (25 + min(a.dia, 40) * .7);
    for (final (k, l) in a.lugares.indexed) {
      if ((a.marcas['visto$k'] ?? 0) > 0 || l.queda < .5) r = min(r, (o - m.lugarEn(k)).distance - 13);
    }
    for (final (k, v) in a.vecinas.indexed) {
      if (v.conocida) r = min(r, (o - m.valle.vecina(k)).distance - 13);
    }
    for (final x in a.expediciones) {
      r = min(r, (o - viajeEn(m, x).$1).distance - 8);
    }
    return (r / 9).clamp(0.0, 1.0);
  }

  /// Nubes bajas sobre lo que nadie ha visto todavía. Se apartan según se explora.
  void _niebla(Canvas c, Aldea a, Rect vista) {
    if (m.lejos) return;
    const paso = 11.0;
    final z = vista.inflate(8), deriva = quieto ? 0.0 : m.reloj * .12;
    for (var j = (z.top / paso).floor(); j * paso < z.bottom; j++) {
      for (var i = (z.left / paso).floor(); i * paso < z.right; i++) {
        final k = azarDe(i, j), o = Offset(i * paso + k * 9 + sin(deriva + k * 9) * 1.6, j * paso + azarDe(j, i) * 9 + cos(deriva * .8 + k * 7) * 1.1), ver = _oculto(a, o);
        if (ver <= .02) continue;
        _nube(((i + j * 3) % 4).abs()).pon(c, o, esc: 1.1 + k * .5, alfa: ver * (.12 + .3 * k));
      }
    }
  }

  /// Un jirón de niebla: motas grandes y blandas, sin borde.
  Estampa _nube(int k) => Estampa('nube$k', const Rect.fromLTRB(-13, -10, 13, 10), 12, (c) {
        for (var i = 0; i < 16; i++) {
          final x = (azarDe(i, k) - .5) * 15, y = (azarDe(k + 5, i) - .5) * 8 + sin(x * .5 + k) * 1.6, r = 1.6 + azarDe(i * 3, k + 5) * 2.6;
          c.drawCircle(Offset(x, y), r, Paint()
            ..color = const Color(0xFFE8EFF4).withValues(alpha: .3 + .3 * azarDe(k, i + 9))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .42));
        }
      });

  // ---------------------------------------------------------------- La luz

  /// La hora dorada tiñe, y de noche solo se ve lo que alumbra algo: el fuego, los faroles y las ventanas.
  void _noche(Canvas c, Aldea a, Rect vista, List<Casa> hechas) {
    final h = a.hora, n = h >= 21 || h < 5 ? 1.0 : h >= 18 ? (h - 18) / 3 : h < 8 ? (8 - h) / 3 : 0.0, dorada = max(0.0, 1 - (h - 17.4).abs() / 1.8) + max(0.0, 1 - (h - 8).abs() / 1.4);
    if (dorada > 0) {
      c.drawRect(vista, Paint()
        ..blendMode = BlendMode.multiply
        ..color = Color.lerp(Colors.white, const Color(0xFFFFDDB8), dorada.clamp(0, 1))!);
    }
    if (n <= 0) return;
    // En qué casas hay luz: donde alguien vive y aún no duerme, o donde se cuida a alguien. Al dormir queda el rescoldo.
    double lumbre(Casa x) {
      if (!x.hecha || a.madera <= 0 || x.que == Edificio.hoguera) return 0;
      if (x.que == Edificio.torre || x.que == Edificio.enfermeria && a.gente.any((p) => p.hace == Hace.cama)) return .9;
      if (x.que == Edificio.calabozo && a.gente.any((p) => p.hace == Hace.encierro)) return .6;
      if (x.camas == 0) return h < 21 && h > 6 ? .8 : .12;
      final l = a.gente.where((p) => p.hogar == x.parcela);
      return l.isEmpty ? 0 : l.every((p) => p.hace == Hace.duerme) ? .4 : .95;
    }

    // La noche multiplica: oscurece sin velar, así las sombras siguen siendo negras. Las luces aclaran esa capa y la templan.
    c
      ..saveLayer(vista, Paint()..blendMode = BlendMode.multiply)
      ..drawRect(vista, Paint()..color = Color.lerp(Colors.white, const Color(0xFF43548F), n)!);
    void luz(Offset o, double r, double f) => c.drawCircle(o, r, Paint()..shader = ui.Gradient.radial(o, r, [const Color(0xFFFFF4E2).withValues(alpha: f), const Color(0xFFFFE0B4).withValues(alpha: f * .62), const Color(0x00C98A5A)], const [0, .45, 1]));
    const casa = Offset(28, 28);
    final arde = a.madera > 0 && a.casas.any((x) => x.que == Edificio.hoguera && x.hecha);
    if (arde) luz(casa, 8.6 + .2 * sin(m.reloj * 7), .95);
    final luces = <(Offset, double)>[];
    for (final x in hechas) {
      final k = lumbre(x), o = deP(x.sitio);
      if (k <= 0) continue;
      luz(o, x.que == Edificio.torre ? 4.4 : 2.9, .95 * k);
      luces.add((o, k));
    }
    if (a.muro.isNotEmpty) {
      for (final p in [Punto(28, a.muroA * 1.0), a.puertaSur, Punto(a.muroA * 1.0, 28), Punto(a.muroB * 1.0, 28)]) {
        luz(deP(p), 2.7, .75);
      }
    }
    for (final p in a.gente) {
      if (p.oficio == Oficio.guardia && p.hace == Hace.trabaja || p.hace == Hace.pelea) luz(deP(m.donde(p.id, p.sitio)), 1.9, .7);
    }
    if (!m.lejos && !a.fuera) luz(deP(m.donde(Mundo.tu, a.yo.sitio)), 2.2, .7);
    if (m.escala < 14) {
      for (final (k, v) in a.vecinas.indexed) {
        if (!v.caida) luz(m.valle.vecina(k), v.conocida ? 9 : 5, .75);
      }
      for (final x in a.expediciones) {
        luz(viajeEn(m, x).$1, 3.6, .85);
      }
      luz(m.valle.sitio(Sitio.faro), 7 + 1.4 * sin(m.reloj * 2), .9);
    }
    c.restore();
    // El calor de la hoguera y el de cada casa.
    void calor(Offset o, double r, double f) => c.drawCircle(o, r, Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.radial(o, r, [brasa.withValues(alpha: f * n), const Color(0x00E8823A)]));
    if (arde) calor(casa, 7, .3);
    for (final (o, k) in luces) {
      calor(o, 2.6, .3 * k);
    }
  }

  /// Los ojos de los muertos se ven aunque no haya luz.
  void _ojos(Canvas c, Aldea a, bool Function(Offset) ve, double talla) {
    for (final x in a.zombis) {
      if (x.tipo == Muerto.saqueador) continue;
      final o = deP(m.donde(x.id, x.sitio)), e = tallaDe(x.tipo) * talla;
      if (!ve(o)) continue;
      ojosDe(c, o, m._giros[x.id] ?? 0, e);
    }
  }

  /// Los bordes de la pantalla, algo más oscuros: la vista se va al centro.
  void _vineta(Canvas c, Size s) => c.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.radial(s.center(Offset.zero), s.longestSide * .62, const [Color(0x0010142A), Color(0x0010142A), Color(0x5210142A)], const [0, .55, 1]));

  // ---------------------------------------------------------------- Lo que va sobre el mapa, en puntos de pantalla

  void _letreros(Canvas c, Size s) {
    if (m.lejos) return;
    final a = m.a, marco = Offset.zero & s, valle_ = m.enValle;
    if (!a.fuera) {
      final o = m.enPantalla(deP(m.donde(Mundo.tu, a.yo.sitio)), s);
      if (a.enPie && marco.contains(o)) {
        c.save();
        c.translate(o.dx, o.dy);
        c.scale(max(m.escala, 13));
        _corona(c, Offset.zero, (13 / (m.escala * .75)).clamp(1.0, 2.1) * m.escala / max(m.escala, 13));
        c.restore();
      }
    }
    if (valle_) {
      void nombre(String t, Offset v, {Color color = Colors.white, double talla = 13.5}) {
        final o = m.enPantalla(v, s);
        if (marco.inflate(20).contains(o)) _texto(c, t, Offset(o.dx.clamp(50, max(50, s.width - 50)), o.dy), 1, color: color, talla: talla);
      }

      for (final (k, l) in a.lugares.indexed) {
        nombre(l.sitio.nombre, m.lugarEn(k) + Offset(0, 7 + 10 / m.escala));
      }
      for (final (k, v) in a.vecinas.indexed) {
        nombre(v.conocida ? v.nombre : 'Humo', m.valle.vecina(k) + Offset(0, 8 + 10 / m.escala), color: v.conocida && v.trato < -30 ? const Color(0xFFFF9C92) : Colors.white);
      }
      nombre(a.ataque ? '¡Os atacan!' : 'Vuestra aldea', Offset(28, 28 + a.radio + 1 + 12 / m.escala), talla: 17, color: a.ataque ? alarma : Colors.white);
    }
    // La horda que viene, o los muertos que no caben en la pantalla: una flecha en el borde dice por dónde.
    final viene = a.hordaCerca;
    final de = viene != null && viene < .97 ? hordaEn(a, viene) : a.zombis.isNotEmpty && a.ataque ? deP(a.zombis.reduce((x, y) => x.sitio.a(centro) < y.sitio.a(centro) ? x : y).sitio) : null;
    if (de == null) return;
    final o = m.enPantalla(de, s), libre = Rect.fromLTRB(26, 158, s.width - 26, s.height - 180);
    if (libre.contains(o) || libre.height < 80) {
      if (viene != null && valle_) _texto(c, 'La horda', o + Offset(0, 14 + 3 * m.escala), 1, color: alarma);
      return;
    }
    final d = o - libre.center, p = Offset(o.dx.clamp(libre.left, libre.right), o.dy.clamp(libre.top, libre.bottom)) - d / d.distance * (3 + 3 * sin(m.reloj * 5)), r = (o - p).direction;
    final f = Path()..addPolygon([for (final (g, n) in const [(0.0, 17.0), (2.4, 17.0), (pi, 6.0), (-2.4, 17.0)]) p + Offset.fromDirection(r + g, n)], true);
    c
      ..drawPath(f, raya(tinta, 6))
      ..drawPath(f, Paint()..color = alarma);
  }

  /// Lo que cae del cielo, por delante de todo: nieve, hojas u, en primavera, pelusas.
  void _cae(Canvas c, Size s, Aldea a, Tiempo t) {
    if (a.ventisca) c.drawRect(Offset.zero & s, Paint()..color = Colors.white.withValues(alpha: .26));
    if (quieto) return;
    final r = m.reloj;
    if (t == Tiempo.otono) {
      for (var k = 0; k < 9; k++) {
        final x = (k * 97.3 + r * (14 + k % 4 * 5)) % (s.width + 40) - 20, y = (k * 153.7 + r * (20 + k % 3 * 8)) % (s.height + 40) - 20;
        c.en(Offset(x, y), () => c.bulto(blanda(const [Offset(-5, 0), Offset(0, -3), Offset(5, 0), Offset(0, 3)]), const [Color(0xFFE07B39), Color(0xFFD8A53C), Color(0xFFC2512F)][k % 3], grueso: 0, borde: 1), giro: r * (1 + k % 3 * .4) + k, sy: .5 + .5 * sin(r * 2 + k).abs());
      }
      return;
    }
    final n = t == Tiempo.primavera ? 8 : a.ventisca ? 170 : 26, viento = a.ventisca ? 240.0 : 11.0, baja = a.ventisca ? 2.5 : 1.0, f = Paint()..color = Colors.white.withValues(alpha: .85);
    for (var k = 0; k < n; k++) {
      final x = (k * 97.3 + r * viento + sin(r + k) * 8) % s.width, y = (k * 53.7 + r * (22 + k % 5 * 9) * baja) % s.height, w = 1.2 + k % 3 * .6;
      a.ventisca ? c.drawLine(Offset(x, y), Offset(x - 9 - k % 9, y - 3), Paint()..color = Colors.white.withValues(alpha: .8)..strokeWidth = w..strokeCap = StrokeCap.round) : c.drawCircle(Offset(x, y), w, f);
    }
  }
}
