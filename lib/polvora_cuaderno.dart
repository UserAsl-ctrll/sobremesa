/// El cuaderno de pruebas: qué hace la gente de verdad con el juego. Se queda en este móvil y solo sale si alguien lo copia.
///
/// Responde a cuatro preguntas: cuánto se tarda en empezar, dónde cuesta, dónde se deja de jugar y si se vuelve otro día.
library;

import 'dart:convert';

import 'memoria.dart';

class Cuaderno {
  Cuaderno(this.m) {
    if (m.aMedias(clave) case final s?) {
      try {
        _lee(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        m.guarda(clave, null);
      }
    }
  }
  static const clave = 'polvora_cuaderno';
  final Memoria m;

  /// Cuándo se abrió por primera vez, en milisegundos, y cuántos segundos pasaron hasta mover la primera pieza.
  int inicio = 0, primera = -1;
  int sesiones = 0, dias = 0, _dia = 0;

  /// De cada combate: empezados, ganados, perdidos, dejados a medias, segundos y veces que se ha deshecho o repasado.
  final combates = <String, List<int>>{};

  /// Lo último que pasó antes de cerrar el juego, y cuántas veces.
  final cierres = <String, int>{};
  String _ultimo = '';

  void _lee(Map<String, dynamic> j) {
    inicio = j['i'] as int;
    primera = j['p'] as int;
    sesiones = j['s'] as int;
    dias = j['d'] as int;
    _dia = j['h'] as int;
    _ultimo = j['u'] as String;
    (j['c'] as Map<String, dynamic>).forEach((k, v) => combates[k] = (v as List).cast<int>().toList());
    (j['f'] as Map<String, dynamic>).forEach((k, v) => cierres[k] = v as int);
  }

  void _guarda() => m.guarda(clave, jsonEncode({'i': inicio, 'p': primera, 's': sesiones, 'd': dias, 'h': _dia, 'u': _ultimo, 'c': combates, 'f': cierres}));

  /// Se abre el juego.
  void abre(DateTime t) {
    final dia = DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/ 86400000;
    if (inicio == 0) inicio = t.millisecondsSinceEpoch;
    if (_ultimo.isNotEmpty) cierres.update(_ultimo, (n) => n + 1, ifAbsent: () => 1);
    _ultimo = '';
    sesiones++;
    if (dia != _dia) dias++;
    _dia = dia;
    _guarda();
  }

  /// La primera pieza que se mueve en la vida.
  void mueve(DateTime t) {
    if (primera >= 0 || inicio == 0) return;
    primera = (t.millisecondsSinceEpoch - inicio) ~/ 1000;
    _guarda();
  }

  List<int> _de(String n) => combates.putIfAbsent(n, () => List.filled(6, 0));
  void empieza(String n) {
    _de(n)[0]++;
    _ultimo = 'a medias en $n';
    _guarda();
  }

  /// `gana` es nada si se deja a medias.
  void acaba(String n, bool? gana, Duration cuanto) {
    final l = _de(n);
    l[gana == null ? 3 : (gana ? 1 : 2)]++;
    l[4] += cuanto.inSeconds;
    _ultimo = gana == null ? 'a medias en $n' : (gana ? 'tras ganar en $n' : 'tras perder en $n');
    _guarda();
  }

  void vuelveAtras(String n) {
    _de(n)[5]++;
    _guarda();
  }

  void borra() {
    m.guarda(clave, null);
    inicio = sesiones = dias = _dia = 0;
    primera = -1;
    _ultimo = '';
    combates.clear();
    cierres.clear();
  }

  static String _tiempo(int s) => s < 60 ? '$s s' : '${s ~/ 60} min ${s % 60} s';

  /// Las respuestas, en frases que se entienden sin explicación.
  List<String> get resumen {
    if (sesiones == 0) return const ['Todavía no hay nada apuntado.'];
    final jugados = [for (final e in combates.entries) if (e.value[1] + e.value[2] + e.value[3] > 0) e];
    final duros = [for (final e in jugados) if (e.value[2] > 0) e]..sort((x, y) => y.value[2] - x.value[2]);
    final fines = cierres.entries.toList()..sort((x, y) => y.value - x.value);
    final hechos = jugados.fold(0, (n, e) => n + e.value[1] + e.value[2]), segundos = jugados.fold(0, (n, e) => n + e.value[4]);
    return [
      if (primera >= 0) 'Tardó ${_tiempo(primera)} en mover la primera pieza.' else 'Aún no ha movido ninguna pieza.',
      'Ha abierto el juego ${sesiones == 1 ? 'una vez' : '$sesiones veces'}, en ${dias == 1 ? 'un solo día' : '$dias días distintos'}.',
      if (hechos > 0) 'Ha acabado $hechos ${hechos == 1 ? 'combate' : 'combates'}, de ${_tiempo(segundos ~/ hechos)} de media.',
      if (duros.isNotEmpty) 'Donde más ha perdido: ${[for (final e in duros.take(3)) '${e.key} (${e.value[2]})'].join(', ')}.',
      if (fines.isNotEmpty) 'Donde ha dejado de jugar: ${[for (final e in fines.take(3)) '${e.key} (${e.value})'].join(', ')}.',
    ];
  }

  /// Todo, para pegarlo en un mensaje.
  String get informe => [
        'Pólvora, cuaderno de pruebas',
        ...resumen,
        '',
        'Combate: empezados, ganados, perdidos, a medias, tiempo, vueltas atrás',
        for (final MapEntry(key: n, value: l) in combates.entries) '$n: ${l[0]}, ${l[1]}, ${l[2]}, ${l[3]}, ${_tiempo(l[4])}, ${l[5]}',
      ].join('\n');
}
