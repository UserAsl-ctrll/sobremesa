/// Mide si lo que pasa en el tablero tiene sentido: de qué muere cada pieza, cuántas caen sin que se pudiera ver venir y cuánto juega el móvil al ajedrez.
///
/// Se para a los 45 segundos y cuenta lo que haya visto.
///
/// dart run herramientas/sentido.dart 11 12         # nivel (0 a 12) y partidas
/// dart run herramientas/sentido.dart 11 12 suerte  # lo mismo, sin suerte; o el nombre de una batalla, o «todo» a la vez
/// dart run herramientas/sentido.dart 6 12 animas amigo  # entre dos personas; con «corto», una ronda en el tablero pequeño
/// dart run herramientas/sentido.dart 6 12 animas contra  # el pequeño contra el móvil; o «asalto», un tablero de cada
import 'dart:math';

import 'package:sobremesa/polvora_reglas.dart';

void main(List<String> x) {
  final tino = double.parse(x.elementAtOrNull(0) ?? '11'), cuantas = int.parse(x.elementAtOrNull(1) ?? '12'), que = x.elementAtOrNull(2) ?? '', contra = x.contains('contra'), asalto = x.contains('asalto'), corto = x.contains('corto'), amigo = corto || x.contains('amigo'), antes = x.contains('antes');
  final de = <String, int>{}, como = <String, int>{};
  var mias = 0, avisos = 0, turnos = 0, muertes = 0, ciegas = 0, dobles = 0, caidas2 = 0, sucesos = 0, solas = 0, largo = 0, turnosRaros = 0;
  final gana = [0, 0], reloj = Stopwatch()..start();
  var hechas = 0;
  for (var s = 0; s < cuantas && reloj.elapsed.inSeconds < 45; s++) {
    hechas++;
    final aviso = amigo && !antes ? Parte.junta(const [Parte.aviso]) : 0;
    final p = asalto
        ? ((Partida.asalto(nivel: 2, semilla: 100 + s)
            ..ronda = s % 9
            ..prepara())
          ..listo())
        : contra ? (Partida.duelo(personas: 1, nivel: 2, semilla: 100 + s, partes: que == 'todo' ? Parte.todas : Batalla.values.byName(que).partesCorta)..listo()) : corto ? (Partida.duelo(personas: 2, semilla: 100 + s, partes: aviso | (que == 'todo' ? Parte.todas : Batalla.values.byName(que).partesCorta))..listo()..listo()) : Partida.grande(personas: amigo ? 2 : 1, tino: tino, semilla: 100 + s, partes: aviso | switch (que) { 'suerte' => Parte.sinSuerte, 'todo' => Parte.grande(99), '' => Batalla.values[s % 5].partes(99), _ => Batalla.values.byName(que).partes(99) }), z = Random(s);
    for (var n = 0; n < 180 && p.arena.ganador == null && reloj.elapsed.inSeconds < 45; n++) {
      final a = p.arena, yo = a.turno;
      if (a.salida[yo].isNotEmpty) {
        p.arena = a.juega((escoge + a.salida[yo][z.nextInt(a.salida[yo].length)], 0));
        continue;
      }
      final suya = a.copia()..preparaPoder(yo);
      // El móvil no sabe esperar a un poder con aviso: entre dos, lo suelta una de cada dos veces que puede.
      final m = amigo && suya.apunta >= 0 && a.apunta != suya.apunta && z.nextBool() ? (poder + suya.quienApunta, suya.blanco) : piensa(a, contra || asalto ? cabezas[2] : Cabeza.grande(tino, yo == 0 || amigo ? null : Estilo.values[s % 3]), z), ev = <Evento>[], b = a.juega(m, ev);
      final tipo = m == pasar ? 'pasar' : esMuro(m) ? 'barrera' : esPoder(m) ? 'poder' : esForja(m) ? 'forja' : esTirada(m) ? 'máquina' : esGuerra(m) ? 'carta de guerra' : esEscoge(m) ? 'elige' : m.$1 < 0 ? 'refuerzo' : 'pieza';
      como[tipo] = (como[tipo] ?? 0) + 1;
      // Lo que el jugador contrario veía en peligro antes de esta jugada.
      final vistas = {...a.amenazadas(1 - yo), ...a.deRebote(1 - yo)}, grietas = a.hayMecha ? a.agrietadas.toSet() : const <int>{};
      if (yo == 1 || amigo) avisos += vistas.length;
      var van = 0;
      final directa = tipo == 'pieza' && esPieza(a.tab[m.$2]) ? m.$2 : -1;
      var causa = tipo == 'pieza' ? (m.$1 >= 0 && armaDe(a.tab[m.$1]) != null ? 'arma' : 'cuchillo') : tipo;
      for (final (q, i, _, c) in ev) {
        switch (q) {
          case Suceso.poder: causa = 'poder';
          case Suceso.bombardea: causa = 'bomba aérea';
          case Suceso.mina: causa = 'mina';
          case Suceso.tren: causa = 'tren';
          case Suceso.explota: causa = 'explosión';
          case Suceso.maquina: causa = 'máquina';
          case Suceso.muere || Suceso.cae:
            if (!esPieza(c)) break;
            muertes++;
            van++;
            if (bandoDe(c) != yo && (yo == 1 || amigo)) mias++;
            final k = q == Suceso.cae ? 'suelo' : causa;
            de[k] = (de[k] ?? 0) + 1;
            if (bandoDe(c) != yo && (yo == 1 || amigo) && i != directa && !vistas.contains(i) && !(q == Suceso.cae && grietas.contains(i))) ciegas++;
          case _:
        }
      }
      if (van > 1) caidas2++;
      final propios = ev.where((e) => const {Suceso.aparece, Suceso.barrera, Suceso.bombardea, Suceso.cae, Suceso.medianoche, Suceso.tren, Suceso.maquina, Suceso.mina}.contains(e.$1)).length;
      if (propios > 0 && !esMuro(m) && !esGuerra(m)) solas++;
      if (ev.length > 6) turnosRaros++;
      sucesos += ev.length;
      if (b.turno == yo && b.ganador == null) dobles++;
      turnos++;
      if (!amigo && !antes && yo == 1 && b.turno == 0) b.preparaPoder(1);
      if (antes && !amigo) b.apunta = -1;
      p.arena = b;
    }
    largo += p.arena.hechas;
    if (p.arena.ganador case final g?) gana[g]++;
  }
  String pc(int v, int t) => '${(100 * v / max(1, t)).round()} %';
  String lista(Map<String, int> l, int t) => ([...l.entries]..sort((a, b) => b.value - a.value)).map((e) => '${e.key} ${pc(e.value, t)}').join(', ');
  print('${que.isEmpty ? '' : '$que. '}Nivel $tino, $hechas partidas, ${(largo / hechas).round()} jugadas de media. Gana quien empieza ${gana[0]}, el otro ${gana[1]}.');
  print('Qué se hace en un turno: ${lista(como, turnos)}');
  print('De qué se muere: ${lista(de, muertes)}');
  print('${amigo ? 'Caen' : 'A quien juega contra el móvil le caen'} sin aviso: ${pc(ciegas, mias)} de las piezas. Avisos por turno: ${((amigo ? 1 : 2) * avisos / turnos).toStringAsFixed(1)}');
  print('Turnos con dos bajas o más: ${pc(caidas2, turnos)}. Turnos dobles: ${pc(dobles, turnos)}. Con más de seis sucesos: ${pc(turnosRaros, turnos)}');
  print('Turnos en que pasa algo que nadie ha jugado: ${pc(solas, turnos)}. Sucesos por turno: ${(sucesos / turnos).toStringAsFixed(1)}');
}
