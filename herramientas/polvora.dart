/// Mide el equilibrio de Pólvora jugando miles de partidas contra sí misma.
/// Uso: dart run herramientas/polvora.dart asalto|cartas|piezas|duelo|grande|racha|locas|duos|despistes|misiones|elige|tropas|profundidad|azar|palanca|tiempo|arsenal|ordago|rencor|centauro [segundos] [semilla]
library;

import 'dart:io';
import 'dart:math';

import 'package:sobremesa/polvora_centauro_reglas.dart';
import 'package:sobremesa/polvora_misiones_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart';

/// Quien juega «como una persona» en las medidas.
const persona = Cabeza('persona', 2, 2500, .5);

/// Tres maneras de jugar de verdad: quien empieza ve lo que tiene delante y se despista; quien juega bien, casi nunca.
const gente = [('Quien empieza', Cabeza('', 1, 250, 1.6, .3)), ('Quien ha jugado', Cabeza('', 2, 1200, 1.0, .12)), ('Quien juega bien', Cabeza('', 3, 6000, .4, .03))];

int juega(Arena a, Cabeza c0, Cabeza c1, Random z) {
  var n = 0;
  while (a.ganador == null) {
    a = a.juega(piensa(a, a.turno == 0 ? c0 : c1, z));
    if (++n > 600) throw 'no acaba';
  }
  return a.ganador!;
}

void main(List<String> x) {
  final seg = x.length > 1 ? int.parse(x[1]) : 40, z = Random(x.length > 2 ? int.parse(x[2]) : 1), reloj = Stopwatch()..start();
  bool queda(double parte) => reloj.elapsedMilliseconds < seg * 1000 * parte;
  switch (x.first) {
    case 'asalto':
      // El tercer número elige una sola dificultad.
      final solo = x.length > 3 ? int.parse(x[3]) : -1;
      for (var nivel = max(0, solo); nivel < (solo < 0 ? 4 : solo + 1); nivel++) {
        final llega = List.filled(9, 0), gana = List.filled(9, 0);
        var n = 0, turnos = 0, poderes = 0;
        final retos = {for (final r in Reto.values) r: [0, 0]};
        while (queda(solo < 0 ? (nivel + 1) / 4 : 1)) {
          n++;
          final p = Partida.asalto(nivel: nivel, semilla: z.nextInt(1 << 30));
          while (p.fase != Fase.fin) {
            p.listo();
            llega[p.ronda]++;
            while (p.arena.ganador == null) {
              final m = piensa(p.arena, p.arena.turno == 0 ? persona : p.cabeza, z);
              if (esPoder(m)) poderes++;
              p.aplica(m);
              turnos++;
            }
            if (p.arena.ganador == 0) {
              gana[p.ronda]++;
              retos[p.reto]![0]++;
              if (p.marcas.cumple(p.reto!)) retos[p.reto]![1]++;
            }
            p.cierra();
            if (p.fase == Fase.tienda) {
              p.compraSola(z);
              p.sigue();
            }
          }
        }
        if (n > 0) stdout.writeln('${dificultades[nivel]}: $n asaltos, completos ${(100 * gana[8] / n).round()} %, turnos por asalto ${turnos ~/ n}. Por tablero: ${[for (var i = 0; i < 9; i++) llega[i] == 0 ? '-' : '${(100 * gana[i] / llega[i]).round()}'].join(' ')}. Poderes por tablero ${(poderes / llega.reduce((a, b) => a + b)).toStringAsFixed(1)}. Retos: ${[for (final MapEntry(key: r, value: v) in retos.entries) '${r.name} ${v[0] == 0 ? '-' : (100 * v[1] / v[0]).round()}'].join(', ')}');
      }
    case 'rencor':
      // Lo que cambia que el móvil le tenga ganas a una pieza: cuántas veces la caza y cuánto gana. Quien juega tiene el nivel del móvil.
      final tino = x.length > 3 ? double.parse(x[3]) : 4.0;
      for (final (i, f) in const [Ficha.dama, Ficha.torre, Ficha.caballo].indexed) {
        for (final con in [false, true]) {
          var n = 0, caen = 0, gana = 0, turnos = 0, encima = 0;
          final z = Random(x.length > 2 ? int.parse(x[2]) : 7);
          while (queda((i * 2 + (con ? 2 : 1)) / 6)) {
            final p = Partida.grande(personas: 1, tino: tino, semilla: z.nextInt(1 << 30), partes: Batalla.values[n % 5].partes(99))..rencor = con ? f : null;
            int hay(Arena a) => a.tab.where((c) => esPieza(c) && bandoDe(c) == 0 && fichaDe(c) == f).length;
            final habia = hay(p.arena);
            while (p.arena.ganador == null) {
              final a = p.arena, m = piensa(a, a.turno == 0 ? Cabeza.grande(tino) : p.cabeza, z);
              if (a.turno == 1 && a.tab.any((c) => esPieza(c) && bandoDe(c) == 0 && fichaDe(c) == f)) {
                turnos++;
                if (acosa(a, m, f) > 0) encima++;
              }
              p.aplica(m);
            }
            n++;
            caen += (habia - hay(p.arena)) * 100 ~/ habia;
            if (p.arena.ganador == 1) gana++;
          }
          stdout.writeln('${f.name}, ${con ? 'con' : 'sin'} rencor: va a por ella en ${100 * encima ~/ turnos} de cada 100 turnos, caza el ${caen ~/ n} %, gana el ${100 * gana ~/ n} % de $n');
        }
      }
    case 'grande':
      // El tablero de ocho por ocho contra tres maneras de jugar. El tercer número elige una; el cuarto, cuántas cosas hay a la vez. Sin él, o con un guion, cada partida con su batalla. El quinto fija el nivel.
      final quien = x.length > 3 ? int.parse(x[3]) : 0, partes = Parte.grande(x.length > 4 ? int.tryParse(x[4]) ?? 99 : 99), fijo = x.length > 5 ? double.parse(x[5]) : null;
      final g = List.filled(25, 0), n = List.filled(25, 0), niveles = List.filled(25, 0.0);
      final leyes = <String, List<int>>{};
      var turnos = 0, partidas = 0, muros = 0, tarde = 0, tope = 0;
      while (queda(1)) {
        var tino = fijo ?? 1.0;
        for (var k = 0; k < (fijo == null ? 25 : 1) && queda(1); k++) {
          final p = Partida.grande(personas: 1, tino: tino, semilla: z.nextInt(1 << 30), partes: x.length > 4 && x[4] != '-' ? partes : Batalla.values[partidas % 5].partes(99));
          while (p.arena.ganador == null) {
            final a = p.arena, r = Stopwatch()..start(), m = piensa(a, a.turno == 0 ? gente[quien].$2 : p.cabeza, z);
            if (a.turno == 1) tope = max(tope, r.elapsedMilliseconds);
            if (esMuro(m)) muros++;
            p.aplica(m);
            turnos++;
          }
          final bien = p.arena.ganador == 0;
          partidas++;
          (leyes[p.destino.ley?.name ?? 'ninguna'] ??= []).add(p.arena.hechas);
          if (p.arena.hechas >= p.arena.doce) tarde++;
          n[k]++;
          niveles[k] += tino;
          if (bien) g[k]++;
          tino = Partida.ajusta(tino, bien, p.arena.hechas);
        }
      }
      stdout.writeln('${gente[quien].$1}: $partidas partidas, gana ${(100 * g.fold(0, (a, b) => a + b) / partidas).round()} %, ${turnos ~/ partidas} jugadas, barreras ${(muros / partidas).toStringAsFixed(1)}, tras las doce ${(100 * tarde / partidas).round()} %, piensa como mucho $tope ms');
      if (leyes.length > 1) stdout.writeln('  jugadas por ley: ${[for (final MapEntry(:key, :value) in leyes.entries) '$key ${value.reduce((a, b) => a + b) ~/ value.length}'].join(', ')}');
      if (fijo == null) stdout.writeln('  por partida: ${[for (var k = 0; k < 25; k++) if (n[k] > 0) '${(100 * g[k] / n[k]).round()}'].join(' ')}\n  nivel: ${[for (var k = 0; k < 25; k++) if (n[k] > 0) (niveles[k] / n[k]).toStringAsFixed(1)].join(' ')}');
    case 'centauro':
      // Una persona a solas, con las ideas eligiendo a ciegas, y con las ideas mirando. Pregunta cuando ve lío, hasta que se le acaban.
      // El tercer número es lo bien que juega el rival (0 a 12); el cuarto, quién juega; el quinto, cuántas preguntas tiene. Con un sexto se salta lo de a ciegas.
      final tino = x.length > 3 ? double.parse(x[3]) : 5.0, ojos = gente[x.length > 4 ? int.parse(x[4]) : 0], tope = x.length > 5 ? int.parse(x[5]) : consultas, g = [0, 0, 0], n = [0, 0, 0], b = Balance();
      var turnos = 0, pide = 0;
      for (var k = 0; queda(1); k++) {
        final modo = x.length > 6 ? k % 2 * 2 : k % 3, p = Partida.grande(personas: 1, tino: tino, semilla: z.nextInt(1 << 30), partes: partesCentauro);
        var quedan = modo == 0 ? 0 : tope;
        while (p.arena.ganador == null && p.arena.hechas < 400) {
          final a = p.arena;
          final lio = a.jaque(0) || a.colgadas(0).isNotEmpty || a.jugadas.any((m) => m.$1 >= 0 && m.$1 < poder && esPieza(a.tab[m.$2]));
          if (a.turno == 0 && modo > 0) turnos++;
          if (a.turno == 1 || quedan == 0 || !lio) {
            p.aplica(piensa(a, a.turno == 1 ? p.cabeza : ojos.$2, z));
            continue;
          }
          quedan--;
          pide++;
          final c = Consulta(a, tino);
          var m = c.ideas[z.nextInt(c.ideas.length)].jugada;
          if (modo == 2 && z.nextDouble() >= ojos.$2.despiste) {
            // Ve cómo queda el tablero tras cada idea y su respuesta, con los ojos y el margen de error de siempre.
            double mira(Idea i) {
              var y = (a.copia()..ciega = true).juega(i.jugada);
              if (i.contesta case final r? when y.ganador == null) y = y.juega(r);
              if (y.ganador case final w?) return w == 0 ? 999 : -999;
              return (y.turno == 0 ? 1 : -1) * valora(y, Cabeza('', ojos.$2.hondo, ojos.$2.nodos, 9999), z).first.$1 + z.nextDouble() * ojos.$2.descuido;
            }

            final ve = {for (final i in c.ideas) i.jugada: mira(i)};
            m = ([...c.ideas]..sort((i, j) => (ve[j.jugada] ?? -99).compareTo(ve[i.jugada] ?? -99))).first.jugada;
          }
          if (modo == 2) b.apunta(c, m, pidio: true);
          p.aplica(m);
        }
        n[modo]++;
        if (p.arena.ganador == 0) g[modo]++;
      }
      stdout.writeln('${ojos.$1} contra nivel ${1 + tino.round()}, $tope preguntas: ${[for (var i = 0; i < 3; i++) '${const ['a solas', 'a ciegas', 'mirando'][i]} ${g[i]}/${n[i]}'].join(', ')}. Acierta ${b.conIdeasBien} de ${b.conIdeas} turnos clave. Por partida: ${turnos ~/ max(1, n[1] + n[2])} turnos, ${pide ~/ max(1, n[1] + n[2])} preguntas');
    case 'arsenal':
      // Las cartas de guerra: cuántas se usan, qué material mueven en los dos turnos siguientes y cuánto gana quien las usa contra quien no.
      final nivel = x.length > 3 ? double.parse(x[3]) : 5.0, usos = List.filled(6, 0), mueve = List.filled(6, 0.0);
      var turnos = 0, partidas = 0, con = 0, tope = 0;
      int material(Arena a, int b) => [for (final c in a.tab) if (esPieza(c) && tipoDe(c) != 6) (bandoDe(c) == b ? 1 : -1) * fichaDe(c).valor].fold(0, (x, y) => x + y);
      while (queda(1)) {
        final p = Partida.grande(personas: 1, tino: nivel, semilla: z.nextInt(1 << 30), partes: Parte.grande(99)), usa = partidas % 2;
        final deuda = <(int, int, int, int)>[];
        while (p.arena.ganador == null) {
          if (p.fase == Fase.subasta) {
            p.pujas = [for (final b in [0, 1]) b == usa ? min(p.fondos[b], 3) : 0];
            p.adjudica();
          }
          final a = p.arena, r = Stopwatch()..start();
          final m = a.turno == usa ? piensa(a, p.cabeza, z) : piensa(a.copia()
            ..monedas = [0, 0]
            ..mano = [[], []], p.cabeza, z);
          tope = max(tope, r.elapsedMilliseconds);
          if (esGuerra(m)) {
            usos[m.$1 - guerra]++;
            deuda.add((m.$1 - guerra, a.turno, material(a, a.turno), a.hechas + 3));
          }
          p.aplica(m);
          turnos++;
          for (final d in [...deuda]) {
            if (p.arena.hechas < d.$4 && p.arena.ganador == null) continue;
            mueve[d.$1] += material(p.arena, d.$2) - d.$3;
            deuda.remove(d);
          }
        }
        partidas++;
        if (p.arena.ganador == usa) con++;
      }
      stdout.writeln('$partidas partidas, ${turnos ~/ partidas} jugadas; quien usa cartas gana ${(100 * con / partidas).round()} %; piensa como mucho $tope ms');
      for (final q in Ataque.values) {
        stdout.writeln('  ${q.nombre}: ${(usos[q.index] / partidas).toStringAsFixed(1)} por partida, ${(mueve[q.index] / max(1, usos[q.index])).toStringAsFixed(1)} de material (cuesta ${q.precio})');
      }
    case 'ordago':
      // Cuántas veces canta la app y si va ganando entonces; qué contesta según cómo le va, y cuánto suman los golpes con cuenta.
      final canta = [0, 0], contesta = {for (final k in const ['va muy mal', 'va mal', 'igualada', 'va bien']) k: [0, 0]}, golpes = <int>[];
      var n = 0, jugadas = 0;
      while (queda(1)) {
        final p = Partida.grande(personas: 1, tino: 5, semilla: z.nextInt(1 << 30));
        n++;
        var cantado = false;
        while (p.arena.ganador == null) {
          final yo = p.arena.turno;
          if (!cantado && p.cantaApp) {
            cantado = true;
            canta[ventaja(p.arena) > 0 ? 0 : 1]++;
          }
          if (p.puedeCantar(0) && p.arena.hechas % 10 == 0) {
            final v = -ventaja(p.arena), l = contesta[v < -8 ? 'va muy mal' : v < -2.5 ? 'va mal' : v < 2.5 ? 'igualada' : 'va bien']!;
            l[p.aceptaApp ? 0 : 1]++;
          }
          final ev = <Evento>[], a = p.aplica(piensa(p.arena, yo == 0 ? gente[1].$2 : p.cabeza, z), ev), l = cuentaGolpe(ev, yo, a.ganador);
          jugadas++;
          if (l.length > 1) golpes.add(l.fold(0, (x, y) => x + y));
        }
      }
      golpes.sort();
      stdout.writeln('$n partidas. La app canta en ${(100 * (canta[0] + canta[1]) / n).round()} %, y de farol en ${(100 * canta[1] / n).round()} %');
      contesta.forEach((k, l) => stdout.writeln('Si $k, acepta ${(100 * l[0] / max(1, l[0] + l[1])).round()} % de ${l[0] + l[1]}'));
      stdout.writeln('Golpes con cuenta por partida: ${(golpes.length / n).toStringAsFixed(1)} en ${jugadas ~/ n} jugadas. Suman ${[for (final q in const [.25, .5, .75, .9, .98]) golpes[(golpes.length * q).floor()]].join(', ')} y el mayor ${golpes.last}');
    case 'racha':
      // Tandas de 25 partidas contra el móvil: con cada victoria, un trato; al perder, fuera todos. El tercer número elige quién juega; con un 0 de cuarto, el móvil no recibe nada.
      final quien = x.length > 3 ? int.parse(x[3]) : 0, recibe = x.length < 5 || x[4] != '0';
      final n = List.filled(8, 0), g = List.filled(8, 0), rachas = <int>[];
      var tras = 0, trasGana = 0, nivel = 0.0, jugadas = 0, todas = 0;
      while (queda(1)) {
        var tino = 1.0, lleva = <Cartucho>[], suyas = <Cartucho>[], seguidas = 0, caida = false;
        for (var k = 0; k < 25 && queda(1); k++) {
          final p = Partida.grande(personas: 1, tino: tino, semilla: z.nextInt(1 << 30), cartas: [lleva, suyas], tropas: [for (final _ in [0, 1]) Tropa.values[z.nextInt(Tropa.values.length)]]);
          while (p.arena.ganador == null) {
            p.aplica(piensa(p.arena, p.arena.turno == 0 ? gente[quien].$2 : p.cabeza, z));
          }
          final bien = p.arena.ganador == 0, i = min(7, seguidas);
          n[i]++;
          todas++;
          nivel += tino;
          jugadas += p.arena.hechas;
          if (bien) g[i]++;
          if (caida) {
            tras++;
            if (bien) trasGana++;
          }
          caida = !bien && seguidas > 1;
          tino = Partida.ajusta(tino, bien, p.arena.hechas);
          if (bien) {
            seguidas++;
            if (lleva.length < maxCartuchos) {
              final x = tratos(z, lleva, suyas, p.partes).first;
              lleva = [...lleva, x.tuya];
              if (recibe) suyas = [...suyas, x.suya];
            }
          } else {
            if (seguidas > 0) rachas.add(seguidas);
            seguidas = 0;
            lleva = [];
            suyas = [];
          }
        }
      }
      rachas.sort();
      stdout.writeln('${gente[quien].$1}: $todas partidas, gana ${(100 * g.reduce((a, b) => a + b) / todas).round()} %, ${jugadas ~/ todas} jugadas, nivel medio ${(nivel / todas).toStringAsFixed(1)}. Con 0, 1, 2… seguidas: ${[for (var i = 0; i < 8; i++) n[i] == 0 ? '-' : '${(100 * g[i] / n[i]).round()}'].join(' ')}. Tras perder una racha gana ${tras == 0 ? '-' : (100 * trasGana / tras).round()} % de $tras. Racha mediana ${rachas.isEmpty ? '-' : rachas[rachas.length ~/ 2]}, la mayor ${rachas.isEmpty ? '-' : rachas.last}');
    case 'despistes':
      // Cuántas jugadas del móvil regalan cinco puntos o más, por nivel, y con qué nivel acaba ganando quien empieza.
      for (final (k, tino) in const [0.0, 1.0, 2.0, 4.0].indexed) {
        var n = 0, g = 0, hechas = 0, malas = 0;
        while (queda((k + 1) / 4)) {
          final p = Partida.grande(personas: 1, tino: tino, semilla: z.nextInt(1 << 30));
          while (p.arena.ganador == null) {
            final a = p.arena, m = piensa(a, a.turno == 0 ? gente[0].$2 : p.cabeza, z);
            if (a.turno == 1 && a.hechas % 6 < 2) {
              final l = valora(a, const Cabeza('', 2, 3000, 99), z), v = l.where((x) => x.$2 == m).firstOrNull;
              if (v != null) {
                hechas++;
                if (min(20.0, l.first.$1) - v.$1 >= 5) malas++;
              }
            }
            p.aplica(m);
          }
          n++;
          if (p.arena.ganador == 0) g++;
        }
        stdout.writeln('nivel $tino: quien empieza gana ${(100 * g / n).round()} % de $n; el móvil regala ${(100 * malas / max(1, hechas)).toStringAsFixed(1)} % de $hechas');
      }
    case 'duos':
      // Las dos cartas de una pareja contra otras dos cualquiera, entre iguales.
      final parte = x.length > 3 ? int.parse(x[3]) : 0, entre = x.length > 4 ? int.parse(x[4]) : 1, mias = [for (final (i, d) in Duo.values.indexed) if (i % entre == parte) d];
      const c0 = Cabeza('', 2, 700, .8, .1);
      for (final (k, d) in mias.indexed) {
        var n = 0, g = 0;
        while (queda((k + 1) / mias.length)) {
          final b = n % 2, otras = ([...Cartucho.locas]..shuffle(z)).where((c) => c != d.a && c != d.b).take(2).toList(), p = Partida.grande(personas: 1, semilla: z.nextInt(1 << 30), cartas: [if (b == 0) [d.a, d.b] else otras, if (b == 1) [d.a, d.b] else otras]);
          p.arena.turno = n ~/ 2 % 2;
          if (juega(p.arena, c0, c0, z) == b) g++;
          n++;
        }
        stdout.writeln('${d.nombre.padRight(22)} gana ${(100 * g / n).round()} % de $n');
      }
    case 'locas':
      // Una carta contra ninguna, en el tablero grande y entre iguales. El tercer y el cuarto número reparten las cartas entre procesos.
      final parte = x.length > 3 ? int.parse(x[3]) : 0, entre = x.length > 4 ? int.parse(x[4]) : 1, mias = [for (final (i, c) in Cartucho.locas.indexed) if (i % entre == parte) c];
      const c0 = Cabeza('', 2, 700, .8, .1);
      for (final (k, c) in mias.indexed) {
        var n = 0, g = 0;
        while (queda((k + 1) / mias.length)) {
          final b = n % 2, p = Partida.grande(personas: 1, semilla: z.nextInt(1 << 30), cartas: [if (b == 0) [c] else [], if (b == 1) [c] else []]);
          p.arena.turno = n ~/ 2 % 2;
          if (juega(p.arena, c0, c0, z) == b) g++;
          n++;
        }
        stdout.writeln('${c.nombre.padRight(22)} gana ${(100 * g / n).round()} % de $n');
      }
    case 'elige':
      // Busca el tablero de cada nivel de una misión (tercer número) para que alguien que ha jugado gane del 90 % al 45 %, y sobre todo cumpliéndola.
      final q = Mision.values[int.parse(x[3])], l = <int>[], nota = <String>[];
      for (var k = 0; k < nivelesMision; k++) {
        final quiero = .92 - k * .05;
        var mejor = 9.0, cual = 0, era = '';
        for (var c = 0; queda((k + 1) / nivelesMision); c++) {
          var g = 0, m = 0, n = 0;
          for (; n < 40 && (n < 12 || (g / n - quiero).abs() < .22); n++) {
            final p = mision(q, k, semilla: c);
            while (p.arena.ganador == null) {
              p.aplica(piensa(p.arena, p.arena.turno == 0 ? gente[1].$2 : p.cabeza, z));
            }
            if (p.arena.ganador != 0) continue;
            g++;
            if (p.arena.cuantas(1) > 0) m++;
          }
          if (n < 40) continue;
          final d = (g / n - quiero).abs() + (m < g * .5 ? .3 : 0);
          if (d < mejor) (mejor, cual, era) = (d, c, '${100 * g ~/ n}/${100 * m ~/ max(1, g)}');
        }
        l.add(cual);
        nota.add(era);
      }
      stdout.writeln('${q.nombre}: $l gana/por la misión: $nota');
    case 'tropas':
      // Todos los ejércitos del tablero grande entre sí, con la misma cabeza y a medias quién empieza. El tercer y el cuarto número reparten los cruces entre procesos.
      final parte = x.length > 3 ? int.parse(x[3]) : 0, entre = x.length > 4 ? int.parse(x[4]) : 1;
      final cruces = [for (final a in Tropa.values) for (final b in Tropa.values) if (a.index < b.index) (a, b)], mios = [for (final (i, c) in cruces.indexed) if (i % entre == parte) c];
      const c0 = Cabeza('', 2, 700, .8, .1);
      for (final (k, (a, b)) in mios.indexed) {
        var n = 0, g = 0;
        while (queda((k + 1) / mios.length)) {
          final gira = n.isOdd, p = Partida.grande(personas: 1, semilla: z.nextInt(1 << 30), tropas: gira ? [b, a] : [a, b]);
          p.arena.turno = n ~/ 2 % 2;
          if (juega(p.arena, c0, c0, z) == (gira ? 1 : 0)) g++;
          n++;
        }
        stdout.writeln('${a.nombre} gana ${(100 * g / n).round()} % a ${b.nombre} ($n)');
      }
    case 'misiones':
      // Cada nivel de cada misión, unas cuantas veces. El tercer número elige quién juega; el cuarto, qué misión.
      final quien = x.length > 3 ? int.parse(x[3]) : 0, cuales = x.length > 4 ? [Mision.values[int.parse(x[4])]] : Mision.values;
      for (final (i, q) in cuales.indexed) {
        final l = <String>[], como = <String, int>{};
        for (var k = 0; k < nivelesMision; k++) {
          var n = 0, g = 0, t = 0;
          while (queda((i * nivelesMision + k + 1) / (cuales.length * nivelesMision))) {
            final p = mision(q, k);
            while (p.arena.ganador == null) {
              p.aplica(piensa(p.arena, p.arena.turno == 0 ? gente[quien].$2 : p.cabeza, z));
            }
            n++;
            t += p.arena.hechas;
            if (p.arena.ganador == 0) g++;
            final a = p.arena, c = '${a.ganador == 0 ? 'gana' : 'pierde'} por ${a.cuantas(a.ganador == 0 ? 1 : 0) == 0 ? 'limpiar' : a.ganador == 0 ? 'la misión' : a.plazo <= 0 ? 'tiempo' : 'el rey'}';
            como.update(c, (n) => n + 1, ifAbsent: () => 1);
          }
          l.add('${(100 * g / n).round()} (${t ~/ n}j)');
        }
        stdout.writeln('${gente[quien].$1}, ${q.nombre}: ${l.join(' ')}. $como');
      }
    case 'tiempo':
      // Lo que tarda cada nivel en pensar, en posiciones de mitad de ronda.
      for (final (k, c) in cabezas.indexed) {
        final t = <int>[];
        while (queda((k + 1) / 4)) {
          var a = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [0, 0], 1, z, destino: destinoAl(z));
          for (var i = 0; i < 16 && a.ganador == null; i++) {
            a = a.juega(piensa(a, cabezas[0], z));
          }
          for (var i = 0; i < 6 && a.ganador == null; i++) {
            final r = Stopwatch()..start(), m = piensa(a, c, z);
            t.add(r.elapsedMicroseconds);
            a = a.juega(m);
          }
        }
        t.sort();
        stdout.writeln('${c.nombre.padRight(10)} mediana ${(t[t.length ~/ 2] / 1000).toStringAsFixed(1)} ms, lo peor de cada 20 ${(t[t.length * 19 ~/ 20] / 1000).toStringAsFixed(1)} ms');
      }
    case 'cartas':
      // Mismo ejército para los dos; uno lleva el cartucho. 50 % sería inútil.
      for (final c in Cartucho.values) {
        var n = 0, g = 0;
        while (queda((c.index + 1) / Cartucho.values.length)) {
          final e = [Ficha.peon, Ficha.peon, Ficha.peon, Ficha.caballo, Ficha.alfil, Ficha.torre, if (c.para.contains(Ficha.dama)) Ficha.dama, if (c.para.contains(Ficha.rey)) Ficha.rey], b = n % 2;
          final r = c == Cartucho.paracaidas || n % 4 > 1 ? [Ficha.caballo] : <Ficha>[];
          final a = monta(5, 6, [anonimos(e), anonimos(e)], [anonimos(r), anonimos(r)], [b == 0 ? c.bit : 0, b == 1 ? c.bit : 0], z.nextInt(3), z, empieza: n ~/ 2 % 2, destino: destinoAl(z));
          if (juega(a, persona, persona, z) == b) g++;
          n++;
        }
        stdout.writeln('${c.nombre.padRight(20)} gana ${(100 * g / n).round()} % de $n');
      }
    case 'piezas':
      // Con el mismo grupo de base, qué gana a qué: ninguna pieza debería mandar sola.
      const c = Ficha.caballo, a = Ficha.alfil, t = Ficha.torre, d = Ficha.dama, p = Ficha.peon, r = Ficha.rey;
      const pares = [([d], [c, a]), ([d], [t, c]), ([d], [c, c]), ([d], [t, a]), ([t], [c]), ([t], [a]), ([c], [a]), ([r], [c])];
      for (final (k, (x1, x2)) in pares.indexed) {
        var n = 0, g = 0;
        while (queda((k + 1) / pares.length)) {
          final b = n % 2, e1 = anonimos([p, p, p, c, a, ...x1]), e2 = anonimos([p, p, p, c, a, ...x2]);
          if (juega(monta(5, 6, b == 0 ? [e1, e2] : [e2, e1], [[], []], [0, 0], z.nextInt(3), z, empieza: n ~/ 2 % 2, destino: destinoAl(z)), persona, persona, z) == b) g++;
          n++;
        }
        stdout.writeln('${x1.map((f) => f.nombre).join('+')} contra ${x2.map((f) => f.nombre).join('+')}: ${(100 * g / n).round()} % de $n');
      }
    case 'profundidad':
      // Cuánto hay que decidir en una ronda de duelo, y cuánto pesa cada decisión.
      var n = 0, turnos = 0, posibles = 0, dilemas = 0, primero = 0, lejos = 0, remonta = 0, vuelcos = 0, larga = 0, almas = 0, poderes = 0, mejorados = 0, rachas = 0, tardias = 0;
      final hechas = [for (final _ in Receta.values) 0], ganan = [for (final _ in Receta.values) 0];
      while (queda(1)) {
        final e = n % 2;
        var a = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [0, 0], 1, z, empieza: e, tren: n % 3 == 0, destino: destinoAl(z));
        final va = <double>[], forjas = <(int, int)>[];
        while (a.ganador == null) {
          final v = valora(a, const Cabeza('mide', 2, 2500, 1), z), buenas = [for (final x in v) if (x.$1 >= v.first.$1 - 1) x.$2];
          turnos++;
          posibles += a.jugadas.length;
          // Un dilema: dos jugadas casi igual de buenas, con piezas distintas.
          if ({for (final m in buenas) m.$1}.length > 1) dilemas++;
          final s = ventaja(a);
          va.add(a.turno == 0 ? s : -s);
          final m = v.first.$1 >= 900 ? v.first.$2 : ([...buenas]..shuffle(z)).first, ev = <Evento>[];
          if (esForja(m)) forjas.add((a.turno, m.$1 - forja));
          if (esPoder(m)) {
            poderes++;
            if (almaDe(a.tab[m.$1 - poder]) != null) mejorados++;
          }
          a = a.juega(m, ev);
          almas += ev.where((e) => e.$1 == Suceso.alma).length;
          rachas += ev.where((e) => e.$1 == Suceso.racha && e.$4 == 3).length;
        }
        for (final (b, x) in forjas) {
          hechas[x]++;
          if (a.ganador == b) ganan[x]++;
        }
        if (va.length > a.cota) throw 'se pasa de la cota';
        if (va.length > Arena.medianoche) tardias++;
        n++;
        larga = max(larga, va.length);
        if (a.ganador == e) primero++;
        final m = va[va.length ~/ 2];
        if (m.abs() >= 3) {
          lejos++;
          if ((m > 0) != (a.ganador == 0)) remonta++;
        }
        var antes = 0;
        for (final x in va) {
          if (x.abs() < 1.5) continue;
          if (antes != 0 && x.sign != antes) vuelcos++;
          antes = x.sign.toInt();
        }
      }
      stdout.writeln('$n rondas, ${(turnos / n).toStringAsFixed(1)} jugadas por ronda, la más larga $larga. Posibles por turno ${(posibles / turnos).toStringAsFixed(1)}; dilemas ${(100 * dilemas / turnos).round()} %; gana quien empieza ${(100 * primero / n).round()} %; remonta ${(100 * remonta / max(1, lejos)).round()} % de $lejos; vuelcos por ronda ${(vuelcos / n).toStringAsFixed(2)}');
      String por(int x) => (x / n).toStringAsFixed(2);
      final f = hechas.fold(0, (x, y) => x + y);
      stdout.writeln('Por ronda: almas ${por(almas)}, poderes ${por(poderes)} (${(100 * mejorados / max(1, poderes)).round()} % con alma), rachas de tres ${por(rachas)}, forjas ${por(f)}. Pasan de medianoche ${(100 * tardias / n).round()} %');
      for (final x in Receta.values) {
        stdout.writeln('  ${x.nombre.padRight(34)} ${(100 * hechas[x.index] / max(1, f)).toStringAsFixed(1)} % de las forjas, gana ${(100 * ganan[x.index] / max(1, hechas[x.index])).round()} %');
      }
    case 'palanca':
      // Si vale la pena pagar por tirar: dos rivales iguales, y uno no lo hace nunca.
      var n = 0, gana = 0;
      while (queda(1)) {
        final p = Partida.duelo(personas: 2, semilla: z.nextInt(1 << 30))..listo()..listo(), sin = n % 2;
        while (p.arena.ganador == null) {
          var m = piensa(p.arena, persona, z);
          if (esTirada(m) && p.arena.turno == sin) m = valora(p.arena, persona, z).firstWhere((x) => !esTirada(x.$2), orElse: () => (0, m)).$2;
          p.aplica(m);
        }
        n++;
        if (p.arena.ganador != sin) gana++;
      }
      stdout.writeln('Quien puede pagar por tirar gana ${(100 * gana / n).round()} % de $n rondas');
    case 'azar':
      // Cuánto manda la suerte. Con dos rivales iguales, qué pasa con cada ley y con quien más tira de la máquina.
      final por = {for (final l in Ley.values) l: [0, 0, 0]}, sale = {for (final f in Suerte.values) f: [0, 0]}, armas = {for (final f in Arma.values) f: [0, 0]};
      final finales = <int>{}, salidas = <String>{};
      var n = 0, tiradas = 0, pagadas = 0, cosas = 0, crecen = 0, empujan = 0, conMas = 0, deMas = 0, caminos = 0.0;
      while (queda(1)) {
        final p = Partida.duelo(personas: 2, semilla: z.nextInt(1 << 30))..listo()..listo();
        final e = p.arena.turno, suyas = [0, 0], tiros = <(int, Suerte)>[];
        final cogen = <(int, Arma)>[];
        salidas.add('${p.arena.tab}${p.arena.cosas}${p.arena.ley}${p.arena.caidas}');
        var t = 0;
        while (p.arena.ganador == null) {
          final m = piensa(p.arena, persona, z), ev = <Evento>[];
          if (esTirada(m)) pagadas++;
          p.aplica(m, ev);
          t++;
          for (final (s, _, _, c) in ev) {
            if (s == Suceso.maquina) {
              tiradas++;
              suyas[c >> 9 & 1]++;
              tiros.add((c >> 9 & 1, Suerte.values[c & 7]));
            }
            if (s == Suceso.armado) cogen.add((bandoDe(c), armaDe(c)!));
            if (s == Suceso.aparece) cosas++;
            if (s == Suceso.crece) crecen++;
            if (s == Suceso.empuja) empujan++;
          }
        }
        final g = p.arena.ganador!, l = por[p.arena.ley]!;
        n++;
        l[0]++;
        l[1] += g == e ? 1 : 0;
        l[2] += t;
        finales.add(p.huella);
        caminos += p.caminos;
        for (final (b, f) in tiros) {
          sale[f]![0]++;
          if (b == g) sale[f]![1]++;
        }
        for (final (b, f) in cogen) {
          armas[f]![0]++;
          if (b == g) armas[f]![1]++;
        }
        if (suyas[0] != suyas[1]) {
          deMas++;
          if ((suyas[0] > suyas[1] ? 0 : 1) == g) conMas++;
        }
      }
      String de(int a, int b) => '${(100 * a / max(1, b)).round()} %';
      stdout.writeln('$n primeras rondas. Salidas distintas ${salidas.length}, partidas distintas ${finales.length}. Caminos por ronda: 10^${(caminos / n).round()}');
      stdout.writeln('Por ronda: caen ${(cosas / n).toStringAsFixed(1)} cosas, ${(tiradas / n).toStringAsFixed(1)} tiradas (${de(pagadas, tiradas)} pagadas), ${(crecen / n).toStringAsFixed(1)} forzudos, ${(empujan / n).toStringAsFixed(1)} empujones. Quien más tira de la máquina gana ${de(conMas, deMas)}');
      for (final MapEntry(key: k, value: v) in por.entries) {
        stdout.writeln('  ${k.nombre.padRight(20)} ${v[0]} rondas, gana quien empieza ${de(v[1], v[0])}, ${v[2] ~/ max(1, v[0])} jugadas');
      }
      stdout.writeln('Gana quien saca: ${[for (final MapEntry(key: k, value: v) in sale.entries) '${k.nombre} ${de(v[1], v[0])}'].join(', ')}');
      stdout.writeln('Gana quien coge: ${[for (final MapEntry(key: k, value: v) in armas.entries) '${k.nombre} ${de(v[1], v[0])}'].join(', ')}');
    case 'duelo':
      var n = 0, primero = 0, turnos = 0;
      final veces = <int, int>{};
      while (queda(.6)) {
        final p = Partida.duelo(personas: 2, semilla: z.nextInt(1 << 30));
        while (p.fase != Fase.fin) {
          p.listo();
          p.listo();
          final e = p.arena.turno;
          while (p.arena.ganador == null) {
            p.aplica(piensa(p.arena, persona, z));
            turnos++;
          }
          n++;
          if (p.arena.ganador == e) primero++;
          p.cierra();
          if (p.fase == Fase.subasta) {
            p.puja(z.nextInt(p.dinero + 1));
            p.puja(z.nextInt(p.dinero + 1));
            p.adjudica();
          }
          while (p.fase == Fase.tienda) {
            p.compraSola(z);
            p.sigue();
          }
        }
        veces.update(p.victorias[0] + p.victorias[1], (v) => v + 1, ifAbsent: () => 1);
      }
      stdout.writeln('Quien empieza gana ${(100 * primero / n).round()} % de $n rondas; ${turnos ~/ n} turnos por ronda; rondas por duelo $veces');
      for (var k = 0; k < 3; k++) {
        var g = 0, m = 0;
        while (queda(.6 + .4 * (k + 1) / 3)) {
          final b = m % 2, a = monta(5, 6, [anonimos(salidaDuelo), anonimos(salidaDuelo)], [[], []], [0, 0], 1, z, empieza: m ~/ 2 % 2, destino: destinoAl(z));
          if (juega(a, cabezas[b == 0 ? k + 1 : k], cabezas[b == 1 ? k + 1 : k], z) == b) g++;
          m++;
        }
        stdout.writeln('${cabezas[k + 1].nombre} gana a ${cabezas[k].nombre} ${m == 0 ? '-' : (100 * g / m).round()} % de $m');
      }
  }
}
