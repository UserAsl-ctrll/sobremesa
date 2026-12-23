/// Lo que se ve de una mesa de póker desde un asiento. Es lo que viaja entre móviles y lo único que conocen las pantallas.
library;

import 'poquer_casa.dart';
import 'poquer_reglas.dart';

/// Lo que ve un asiento durante la partida. Lo prepara `Mesa.vista`.
extension type Vista(Map<String, dynamic> j) {
  int get yo => j['yo'] as int;

  /// El tipo de esta mano, si va rotando y si ahora se tiran cartas en vez de apostar.
  Tipo get tipo => Tipo.values[j['tipo'] as int? ?? 0];
  bool get mixta => j['mixta'] as bool? ?? false;
  bool get cambio => j['cambio'] as bool? ?? false;
  bool get cambiado => j['cambiado'] as bool? ?? false;

  /// Las ciegas acaban de subir, y cada cuántas manos suben.
  bool get estrena => j['estrena'] as bool? ?? false;
  int get suben => j['suben'] as int? ?? 8;

  /// Un solo móvil para todo el mundo.
  bool get corro => j['corro'] as bool? ?? false;

  /// Lo que cumple quien ha quedado en último lugar: quién y qué. Vacío si no se juega nada.
  (int, String)? get prenda => j['prenda'] == null ? null : ((j['prenda'] as List)[0] as int, (j['prenda'] as List)[1] as String);
  List<Sitio> get sitios => [for (final x in j['jugadores'] as List) Sitio(x as Map<String, dynamic>)];
  List<int> get comunes => (j['comunes'] as List).cast<int>();
  List<int> get brillan => (j['brillan'] as List).cast<int>();
  List<int> get subida => (j['subida'] as List).cast<int>();
  List<int> get ciegas => (j['ciegas'] as List).cast<int>();
  List<int> get puestos => (j['puestos'] as List).cast<int>();
  List<int> get mayorBote => (j['mayorBote'] as List).cast<int>();
  List<int> get farol => (j['farol'] as List).cast<int>();
  int get bote => j['bote'] as int;
  int get boton => j['boton'] as int;
  int get turno => j['turno'] as int;
  int get debe => j['debe'] as int;
  int get maxima => j['maxima'] as int;
  int get mano => j['mano'] as int;
  int get paso => j['paso'] as int;
  int get plazo => j['plazo'] as int;
  bool get fin => j['fin'] as bool;
  bool get acabada => j['acabada'] as bool;
  bool get listo => j['listo'] as bool;

  /// Última jugada: (asiento, qué, fichas).
  (int, String, int)? get ultimo => j['ultimo'] == null ? null : ((j['ultimo'] as List)[0] as int, (j['ultimo'] as List)[1] as String, (j['ultimo'] as List)[2] as int);
}

extension type Sitio(Map<String, dynamic> j) {
  String get nombre => j['nombre'] as String;
  String get mano => j['mano'] as String;
  int get cara => j['cara'] as int;
  int get fichas => j['fichas'] as int;
  int get apuesta => j['apuesta'] as int;
  int get gana => j['gana'] as int;
  bool get fuera => j['fuera'] as bool;
  bool get juega => j['juega'] as bool;
  bool get ensena => j['ensena'] as bool;
  bool get ausente => j['ausente'] as bool? ?? false;
  bool get app => j['app'] as bool? ?? false;
  Ayuda get ayuda => Ayuda.values[j['ayuda'] as int? ?? 0];
  List<int> get cartas => (j['cartas'] as List).cast<int>();
}
