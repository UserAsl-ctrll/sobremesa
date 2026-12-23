import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/poquer_reglas.dart';

/// «Ac» = as de corazones. Palos: c corazones, p picas, d diamantes, t tréboles.
List<int> cartas(String s) => [for (final x in s.split(' ')) valores.indexOf(x.substring(0, x.length - 1)) * 4 + 'cpdt'.indexOf(x[x.length - 1])];

/// Otra forma de puntuar, lenta y escrita aparte: prueba las 21 combinaciones de cinco.
List<int> lenta(List<int> siete) {
  List<int> cinco(List<int> l) {
    final v = [for (final c in l) c ~/ 4]..sort((a, b) => b - a), n = <int, int>{};
    for (final x in v) {
      n[x] = (n[x] ?? 0) + 1;
    }
    final g = n.entries.toList()..sort((a, b) => a.value != b.value ? b.value - a.value : b.key - a.key), forma = g.map((e) => e.value).join(), color = l.every((c) => c % 4 == l.first % 4);
    var alta = -1;
    if (n.length == 5 && v.first - v.last == 4) alta = v.first;
    if (v.join(',') == '12,3,2,1,0') alta = 3;
    final t = color && alta == 12 ? 9 : color && alta >= 0 ? 8 : forma == '41' ? 7 : forma == '32' ? 6 : color ? 5 : alta >= 0 ? 4 : forma == '311' ? 3 : forma == '221' ? 2 : forma == '2111' ? 1 : 0;
    return [t, ...(alta >= 0 ? [alta] : g.map((e) => e.key))];
  }

  var mejor = <int>[-1];
  for (var a = 0; a < 7; a++) {
    for (var b = a + 1; b < 7; b++) {
      final x = cinco([for (var i = 0; i < 7; i++) if (i != a && i != b) siete[i]]);
      if (compara(x, mejor) > 0) mejor = x;
    }
  }
  return mejor;
}

int compara(List<int> a, List<int> b) {
  for (var i = 0; i < min(a.length, b.length); i++) {
    if (a[i] != b[i]) return (a[i] - b[i]).sign;
  }
  return 0;
}

/// Mesa con las cartas puestas a mano: primero las de cada asiento y después las comunes.
Mesa amanada(List<int> fichas, List<String> manosDe, String comunes, {int boton = 0, Tipo tipo = Tipo.texas}) {
  final m = Mesa([for (final (i, f) in fichas.indexed) Jugador('J$i', i, fichas: f)], Random(1), elegido: tipo)..boton = (boton - 1) % fichas.length;
  final orden = [for (final h in manosDe) ...cartas(h), if (comunes.isNotEmpty) ...cartas(comunes)];
  m.reparte(baraja: [for (var c = 0; c < 52; c++) if (!orden.contains(c)) c, ...orden.reversed]);
  return m;
}

void corre(Mesa m) {
  while (m.calle != Calle.fin) {
    m.cerrada ? m.avanza() : (m.cambio ? m.cambia(m.jugadores[m.turno].cartas.take(m.tipo.tira.$1).toList()) : m.sigue());
  }
}

void main() {
  test('reconoce las diez manos por su nombre', () {
    for (final (s, n) in [('Ac Kd 9p 7t 5c 3d 2p', 0), ('Jc Jt 2c 5p 8d', 1), ('Ac Ad 9p 9t 5c 5d 2p', 2), ('7c 7d 7p 9t 5c Kd 2p', 3), ('Ac 2d 3p 4t 5c 9d 9p', 4), ('Ac 9c 7c 4c 2c Ad Ap', 5), ('7c 7d 7p 9t 9c 9d 2p', 6), ('7c 7d 7p 7t 9c 9d 9p', 7), ('Ac 2c 3c 4c 5c Kc Kd', 8), ('10p Jp Qp Kp Ap Ac Ad', 9)]) {
      expect(nombreDeMano(cartas(s)), manos[n], reason: s);
      expect(mejorCinco(cartas(s)).length, 5);
      expect(tipoDeMano(fuerza(mejorCinco(cartas(s)))), n);
    }
  });
  test('ordena igual que otra implementación en 40.000 parejas de manos', () {
    final z = Random(9);
    for (var n = 0; n < 40000; n++) {
      final s = <int>{};
      while (s.length < 9) {
        s.add(z.nextInt(52));
      }
      final b = s.toList();
      final x = [...b.take(5), b[5], b[6]], y = [...b.take(5), b[7], b[8]];
      expect((fuerza(x) - fuerza(y)).sign, compara(lenta(x), lenta(y)), reason: '$x $y');
    }
  });
  test('mano a mano: el botón pone la pequeña, habla primero y la grande puede subir', () {
    final m = amanada([250, 250], ['Jc Jt', 'Ac 2d'], '3p 4t 8c 9d Kp');
    expect([m.boton, m.turno, m.jugadores[0].apuesta, m.jugadores[1].apuesta], [0, 0, 5, 10]);
    m.sigue();
    expect([m.turno, m.debe(1), m.subida(1)], [1, 0, (20, 250)]);
    m.sigue();
    expect([m.cerrada, m.bote], [true, 0]);
    m.avanza();
    expect([m.calle, m.bote, m.turno, m.comunes.length], [Calle.flop, 20, 1, 3]);
    corre(m);
    expect([m.jugadores[0].fichas, m.jugadores[1].fichas], [260, 240]);
  });
  test('como en la captura: con cinco rivales te toca hablar después de las ciegas', () {
    final m = amanada([250, 250, 250, 250, 250, 250], ['Jt Jc', '2p 3p', '4p 5t', '6p 7p', '8t 9p', 'Kp Qt'], '2c 5p 8d Ac Ad', boton: 3), v = m.vista(0);
    expect([v['turno'], v['debe'], v['subida'], v['bote']], [0, 10, [20, 250], 0]);
    expect([for (final j in v['jugadores'] as List) (j as Map)['fichas']], [250, 250, 250, 250, 245, 240]);
  });
  test('botes separados: nadie gana más de lo que arriesgó y lo no igualado vuelve', () {
    final m = amanada([50, 120, 300], ['Ac Ap', 'Kc Kp', '2c 7d'], '3p 4t 8c 9d Jp');
    while (m.turno >= 0) {
      m.sube(1000);
    }
    corre(m);
    expect([for (final j in m.jugadores) j.fichas], [150, 140, 180]);
    expect(m.ganan, {0: 150, 1: 140});
  });
  test('un empate se reparte y la ficha suelta va a la izquierda del botón', () {
    final m = amanada([250, 250, 250], ['Ac Kd', 'Ap Kt', '2c 7d'], '3p 4t 8c 9d Jp', boton: 2);
    m.sigue();
    m.noVa();
    corre(m);
    expect(m.total, 25);
    expect(m.calle, Calle.fin);
    final n = amanada([250, 250, 250], ['Ac Kd', '2c 7d', 'Ap Kt'], '3p 4t 8c 9d Jp');
    n.sigue();
    n.noVa();
    corre(n);
    expect(n.ganan, {0: 12, 2: 13});
  });
  test('una subida corta con todo no deja volver a subir a quien ya habló', () {
    final m = amanada([250, 250, 45], ['Ac Kd', 'Ap Kt', '2c 7d'], '3p 4t 8c 9d Jp');
    m.sube(40);
    m.sigue();
    m.sube(1000);
    expect([m.maxima, m.turno, m.debe(0), m.subida(0)], [45, 0, 5, null]);
  });
  test('si todos se tiran se gana sin enseñar, y el farol queda apuntado', () {
    final m = amanada([250, 250], ['2c 7d', 'Ap Kt'], '3p 4t 8c 9d Jp');
    m.sigue();
    m.sigue();
    m.avanza();
    m.sube(20);
    m.sube(60);
    m.noVa();
    expect([m.ganan, m.farol, m.descubierta], [{0: 60}, (0, 60), false]);
    expect((m.vista(1)['jugadores'] as List)[0]['cartas'], isEmpty);
  });
  test('baraja corta: sin cartas bajas, el color gana al full y A-6-7-8-9 es escalera', () {
    int f(String s) => fuerza(cartas(s), corta: true);
    expect(f('Ac Jc 9c 8c 6c'), greaterThan(f('Kc Kd Kp Qt Qc')));
    expect(fuerza(cartas('Ac Jc 9c 8c 6c')), lessThan(fuerza(cartas('Kc Kd Kp Qt Qc'))));
    expect([tipoDeMano(f('Ac 6d 7p 8t 9c Kd Kp')), tipoDeMano(f('Ac 6c 7c 8c 9c')), tipoDeMano(f('Ac Kc Qc Jc 10c'))], [4, 8, 9]);
    expect(f('6d 7p 8t 9c 10d'), greaterThan(f('Ac 6d 7p 8t 9c')));
    expect(Tipo.corta.nombreDe(cartas('Ac Jc'), cartas('9c 8c 6c')), 'Color');
    expect(Tipo.corta.nombreDe(cartas('Kc Kd'), cartas('Kp Qt Qc')), 'Full');
    expect(Tipo.corta.mejores(cartas('Ac Jc'), cartas('9c 8c 6c Ad Ap')), unorderedEquals(cartas('Ac Jc 9c 8c 6c')));
    final m = Mesa([for (var i = 0; i < 6; i++) Jugador('$i', i)], Random(3), elegido: Tipo.corta);
    for (var n = 0; n < 40; n++) {
      m.reparte();
      corre(m);
      expect([...m.comunes, for (final x in m.jugadores) ...x.cartas].every((c) => c >= 16), isTrue);
      if (m.acabada) break;
    }
  });
  test('Omaha: cuentan justo dos de las tuyas y tres de la mesa', () {
    String n(String a, String b) => Tipo.omaha.nombreDe(cartas(a), cartas(b));
    expect(n('Ac Ad Ap At', 'Kc 9d 7p 4t 2c'), 'Pareja');
    expect(n('Ac 9d 7p 4t', 'Kc 9c 5c 2c Jd'), 'Pareja', reason: 'con un solo corazón no hay color');
    expect(n('Ac 3c 7p 4t', 'Kc 9c 5c Jd Qd'), 'Color');
    expect(n('Ac 3c 7p 4t', 'Kd Kp Kt Kc 9d'), 'Trío', reason: 'el póker de la mesa no es tuyo');
    expect(n('Kc Kd 7p 4t', '9d 2p 3t'), 'Pareja');
    expect(Tipo.omaha.nombreDe(cartas('Kc Kd 7p 4t'), []), 'Pareja');
    expect(Tipo.omaha.mejores(cartas('Ac 3c 7p 4t'), cartas('Kc 9c 5c Jd Qd')), unorderedEquals(cartas('Ac 3c Kc 9c 5c')));
  });
  test('en Omaha se sube como mucho el bote', () {
    final m = amanada([250, 250], ['Ac 3c 7p 4t', 'Kc Kd 8p 9t'], '2d 5p 6d Jd Qd', tipo: Tipo.omaha);
    expect(m.subida(0), (20, 30), reason: 'iguala 5, hay 20 y sube 20');
    m.sube(1000);
    expect(m.maxima, 30);
    expect(m.subida(1), (50, 90));
  });
  test('cinco cartas: se cambian hasta tres, y nadie enseña antes de cambiar', () {
    final m = amanada([100, 250], ['Ac Ad 9p 5t 2c', 'Kc Kd 8p 4t 3c'], 'Ap 9c 7d', tipo: Tipo.cinco);
    expect([m.jugadores[0].cartas.length, m.comunes], [5, isEmpty]);
    m.sube(1000);
    m.sigue();
    m.avanza();
    expect([m.cambio, m.descubierta, m.turno, m.subida(1), m.vista(0)['cambio']], [true, false, 1, null, true]);
    expect(m.valeCambio(cartas('8p 4t 3c Kc')), isFalse);
    expect(m.valeCambio(cartas('Ac')), isFalse, reason: 'no es suya');
    expect(m.valeCambio(cartas('8p 8p')), isFalse);
    m.cambia(cartas('Kc Kd 8p 4t'));
    expect(m.turno, 1, reason: 'de más no hace nada');
    m.cambia(cartas('8p 4t 3c'));
    expect([m.jugadores[1].cartas, m.turno], [cartas('Kc Kd Ap 9c 7d'), 0]);
    m.cambia([]);
    expect([m.cambio, m.cerrada], [false, true]);
    corre(m);
    expect([m.descubierta, m.jugadores[0].fichas, m.jugadores[1].fichas], [true, 200, 150]);
    expect((m.vista(1)['jugadores'] as List)[0]['mano'], 'Pareja');
    expect(m.vista(1)['brillan'], hasLength(5));
  });
  test('piña loca: tras las tres primeras se tira una, y solo una', () {
    final m = amanada([250, 250], ['Ac Ad 9p', 'Kc Kd 8p'], '3p 4t 8c 9d Jp', tipo: Tipo.pina);
    m.sigue();
    m.sigue();
    m.avanza();
    expect([m.calle, m.cambio, m.comunes.length], [Calle.flop, false, 3]);
    m.sigue();
    m.sigue();
    m.avanza();
    expect([m.cambio, m.valeCambio([]), m.valeCambio(cartas('Kc Kd'))], [true, false, false]);
    m.cambia(cartas('8p'));
    m.cambia(cartas('9p'));
    m.avanza();
    expect([m.calle, m.comunes.length, m.jugadores[0].cartas], [Calle.turn, 4, cartas('Ac Ad')]);
    corre(m);
    expect(m.ganan, {0: 20});
  });
  test('la mixta recorre los cinco tipos, uno por nivel de ciegas', () {
    final m = Mesa([Jugador('a', 0, fichas: 100000), Jugador('b', 1, fichas: 100000)], Random(2), elegido: Tipo.mixta), vistos = <Tipo>[];
    for (var n = 0; n < 48; n++) {
      m.reparte();
      if (n % m.ritmo.manosPorNivel == 0) vistos.add(m.tipo);
      expect(m.tipo, vistos.last);
      expect(m.jugadores[0].cartas.length, m.tipo.cartas);
      corre(m);
    }
    expect(vistos, [Tipo.texas, Tipo.cinco, Tipo.omaha, Tipo.corta, Tipo.pina, Tipo.texas]);
  });
  test('la vista de un asiento no lleva nunca cartas ajenas tapadas', () {
    final z = Random(4);
    for (var n = 0; n < 300; n++) {
      final m = Mesa([for (var i = 0; i < 4; i++) Jugador('$i', i)], z, elegido: Tipo.values[n % 5])..reparte();
      while (m.calle != Calle.fin) {
        for (var yo = 0; yo < 4; yo++) {
          final v = jsonDecode(jsonEncode(m.vista(yo))) as Map<String, dynamic>;
          expect(v.toString().contains('baraja'), isFalse);
          for (final (i, j) in (v['jugadores'] as List).indexed) {
            if (i != yo && !m.jugadores[i].ensena) expect(j['cartas'], isEmpty);
          }
        }
        m.cerrada ? m.avanza() : juegaApp(m, z);
      }
    }
  });
  test('en mil partidas al azar no se pierde ni se inventa una ficha, y siempre acaban', () {
    final z = Random(2);
    for (var n = 0; n < 1000; n++) {
      final k = 2 + z.nextInt(5);
      var m = Mesa([for (var i = 0; i < k; i++) Jugador('$i', i, fichas: 20 + z.nextInt(300))], z, elegido: Tipo.values[n % 6]);
      final hay = m.jugadores.fold(0, (s, x) => s + x.fichas);
      while (!m.acabada) {
        m.reparte();
        expect(m.mano, lessThan(2000));
        var pasos = 0;
        while (m.calle != Calle.fin) {
          expect(++pasos, lessThan(400));
          if (m.cerrada) {
            m.avanza();
          } else {
            expect(m.jugadores[m.turno].dentro && (m.cambio || m.jugadores[m.turno].fichas > 0), isTrue);
            if (m.cambio) {
              final x = m.jugadores[m.turno].cartas;
              m.cambia(x.take(m.tipo.tira.$1 + z.nextInt(m.tipo.tira.$2 - m.tipo.tira.$1 + 1)).toList());
              continue;
            }
            [m.sigue, m.sigue, m.noVa, () => m.sube(z.nextInt(400))][z.nextInt(4)]();
          }
          if (m.calle != Calle.fin) expect(m.jugadores.fold(0, (s, x) => s + x.fichas) + m.total, hay);
        }
        expect(m.jugadores.fold(0, (s, x) => s + x.fichas), hay);
        expect({...m.comunes, for (final x in m.jugadores) ...x.cartas}.length, m.comunes.length + m.jugadores.fold<int>(0, (s, x) => s + x.cartas.length), reason: 'ninguna carta sale dos veces');
        if (n % 7 == 0) m = Mesa.deJson(jsonDecode(jsonEncode(m.aJson())) as Map<String, dynamic>, z);
      }
      expect({...m.clasificacion}.length, k);
    }
  });
}
