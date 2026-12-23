/// La partida de Empalizada, comprimida: unos 25 KB en vez de 100. `gzip` ya viene con Dart.
library;

import 'dart:convert';
import 'dart:io';

import 'aldea_reglas.dart';
import 'memoria.dart';

const _marca = 'gz:';

String empaqueta(Map<String, dynamic> j) => _marca + base64.encode(gzip.encode(utf8.encode(jsonEncode(j))));

/// Abre lo comprimido y también lo de antes de la 0.20, que iba sin comprimir.
Map<String, dynamic> abre(String s) => jsonDecode(s.startsWith(_marca) ? utf8.decode(gzip.decode(base64.decode(s.substring(_marca.length)))) : s) as Map<String, dynamic>;

/// La partida guardada y la semilla de su mapa. Si no se entiende, se borra.
(Aldea, int)? aldeaGuardada(Memoria m) {
  final s = m.aMedias('aldea');
  if (s == null) return null;
  try {
    final j = abre(s);
    return (Aldea.deJson(j), j['mapa'] as int);
  } catch (_) {
    m.guarda('aldea', null);
    return null;
  }
}

void guardaAldea(Memoria m, Aldea a, int semilla) => m.guarda('aldea', a.final_ == null ? empaqueta({...a.aJson(), 'mapa': semilla}) : null);
