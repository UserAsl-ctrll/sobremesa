part of 'aldea_reglas.dart';

/// Lo que alguien espera de algo, y las veces que lo ha comprobado. Con esto se aprende todo:
/// cómo pescar mejor, y también si quien gobierna cumple lo que dice.
class Creencia {
  Creencia([this.media = 1, this.n = 0]);
  double media;
  int n;

  /// Lo último pesa más: si el mundo cambia, se nota en unos días.
  void prueba(double x) {
    n++;
    media += (x - media) / min(n, 9);
  }

  /// Lo que cuenta otra persona vale menos que verlo, y tanto como te fíes de ella.
  void oye(Creencia otra, double fe) {
    if (otra.n == 0) return;
    media += (otra.media - media) * fe.clamp(0, .8);
    n = max(n, min(otra.n, 3));
  }

  List<num> aJson() => [(media * 100).round() / 100, n];
  static Creencia de(List<dynamic> j) => Creencia((j[0] as num).toDouble(), j[1] as int);
}

/// Las formas de hacer cada trabajo. En cada aldea funciona mejor una, y nadie sabe cuál.
const maneras = <Oficio, List<String>>{
  Oficio.pescador: ['junto a las rocas', 'donde el agua es más honda', 'al romper el día', 'con tripas de cebo'],
  Oficio.cazador: ['siguiendo el rastro', 'con el viento en contra', 'esperando en el paso del cerro', 'con trampas de rama'],
  Oficio.lenador: ['por los árboles viejos', 'cortando a favor de la veta', 'primero las ramas y luego el tronco', 'en pareja, con cuerda'],
  Oficio.cantero: ['por las grietas de hielo', 'con cuñas de madera mojada', 'desde lo alto del corte', 'calentando la piedra'],
  Oficio.explorador: ['sótano por sótano', 'por los tejados', 'mirando detrás de las paredes', 'donde hay huellas'],
};
const _valen = [.62, .82, 1.02, 1.42];

extension Aprende on Aldea {
  /// Lo que rinde de verdad cada manera. Sale de la semilla, y con el frío fuerte cambian la pesca y la caza.
  double valeManera(Oficio o, int k) {
    final cambio = (o == Oficio.pescador || o == Oficio.cazador) && diaInv > 21 ? 1 : 0;
    return (_secretos[(semilla, o.index, cambio)] ??= ([..._valen]..shuffle(Random(semilla * 131 + o.index * 17 + cambio * 7))))[k];
  }

  static final _secretos = <(int, int, int), List<double>>{};

  int _clave(Oficio o, int k) => o.index * 4 + k;
  Creencia creencia(Persona p, Oficio o, int k) => p.maneras[_clave(o, k)] ??= Creencia();

  /// La que mejor le ha ido, si ha probado al menos dos veces. Sin saberlo, -1.
  int mejorManera(Persona p, Oficio o) {
    var r = -1;
    for (var k = 0; k < 4; k++) {
      final c = p.maneras[_clave(o, k)];
      if (c == null || c.n < 2) continue;
      if (r < 0 || c.media > creencia(p, o, r).media) r = k;
    }
    return r;
  }

  /// Lo que va a hacer ahora: casi siempre lo que le funciona, y a veces algo nuevo.
  void _eligeManera(Persona p) {
    final o = p.oficio;
    if (o == null || !maneras.containsKey(o)) {
      p.manera = -1;
      return;
    }
    final nuevas = [for (var k = 0; k < 4; k++) if ((p.maneras[_clave(o, k)]?.n ?? 0) == 0) k];
    final probado = [for (var k = 0; k < 4; k++) p.maneras[_clave(o, k)]?.n ?? 0].fold(0, (a, b) => a + b);
    // Mientras no conoce el oficio, prueba. Cuando ya sabe, solo de vez en cuando.
    final ganas = (p.es(Rasgo.curioso) ? .8 : p.es(Rasgo.vago) ? .3 : .55) * (probado < 9 ? 1 : .15);
    if (aprendiendo && _pasa(ganas)) {
      p.manera = nuevas.isNotEmpty ? _uno(nuevas) : z.nextInt(4);
    } else {
      final m = mejorManera(p, o);
      p.manera = m >= 0 ? m : p.maneras.containsKey(_clave(o, max(0, p.manera))) && p.manera >= 0 ? p.manera : z.nextInt(4);
    }
  }

  double _tino(Persona p) => p.manera < 0 || p.oficio == null || !maneras.containsKey(p.oficio) ? 1 : valeManera(p.oficio!, p.manera);

  /// Dos veces al día, cada cual ve cómo le ha ido y saca sus cuentas.
  void _saca() {
    for (final p in gente) {
      final o = p.oficio;
      if (aprendiendo && o != null && p.hace == Hace.trabaja && p.manera >= 0 && maneras.containsKey(o)) {
        final c = creencia(p, o, p.manera), x = _tino(p) + (z.nextDouble() - .5) * .5;
        // Si lo que siempre funcionaba deja de funcionar, vuelve a probar.
        if (c.n > 3 && c.media - x > .45) {
          for (var k = 0; k < 4; k++) {
            creencia(p, o, k).n = min(creencia(p, o, k).n, 1);
          }
          c.media = x;
        }
        c.prueba(x);
        final m = mejorManera(p, o);
        if (m >= 0 && m != p.truco && creencia(p, o, m).media > 1.15 && creencia(p, o, m).n > 2) {
          p.truco = m;
          _globo(p, 'idea', 3);
        }
      }
      _eligeManera(p);
    }
  }

  /// Junto al fuego se cuentan lo que saben. A quien se aprecia se le escucha más.
  void _cuentaTrucos(Persona a, Persona b, double trato) {
    // Con el saber en secreto, solo se le cuenta a quien se quiere de verdad.
    if (!aprendiendo || trato < const [5, -30, 45][ley(Ley.ensenanza)]) return;
    for (final (x, y) in [(a, b), (b, a)]) {
      final o = y.oficio;
      if (o == null || !maneras.containsKey(o)) continue;
      final m = mejorManera(x, o);
      if (m >= 0) creencia(y, o, m).oye(creencia(x, o, m), .25 + trato / 160);
    }
  }

  /// De quién aprende alguien ahora mismo: la mejor persona de su oficio con la que se lleva bien.
  Persona? maestroDe(Persona p) {
    if (p.oficio == null) return null;
    final l = [for (final q in gente) if (q != p && q.oficio == p.oficio && q.sabe(p.oficio!) > p.sabe(p.oficio!) + .12 && p.con(q.id) > -15) q];
    return l.isEmpty ? null : l.reduce((a, b) => a.sabe(p.oficio!) > b.sabe(p.oficio!) ? a : b);
  }

  void _practica(Persona p) {
    if (!aprendiendo) return;
    final o = p.oficio!, m = p.maestro < 0 ? null : persona(p.maestro);
    final techo = m == null ? 0.0 : m.sabe(o);
    p.mana[o] = min(1.8, p.sabe(o) + .00034 * (p.es(Rasgo.curioso) ? 1.6 : 1) * (techo > p.sabe(o) ? const [3, 4.5, 1.5][ley(Ley.ensenanza)] : 1));
  }

  /// Si con alguien se va lo que nadie más sabía, se dice.
  void _hereda(Persona p) {
    for (final o in maneras.keys) {
      final m = mejorManera(p, o);
      if (m < 0 || creencia(p, o, m).media < 1.2 || creencia(p, o, m).n < 5) continue;
      if (gente.any((q) => mejorManera(q, o) == m)) continue;
      cuenta('Con ${p.nombre} se pierde lo que sabía de ${o.nombre.toLowerCase()}. No se lo había enseñado a nadie.', gordo: true);
      return;
    }
  }

  /// Lo que sabe alguien de su oficio, dicho en claro.
  List<String> loQueSabe(Persona p) {
    final r = <String>[];
    for (final o in maneras.keys) {
      final l = [for (var k = 0; k < 4; k++) if ((p.maneras[_clave(o, k)]?.n ?? 0) > 1) k];
      if (l.isEmpty) continue;
      final m = mejorManera(p, o), c = creencia(p, o, m), otras = [for (final k in l) if (k != m) creencia(p, o, k).media];
      final medio = otras.isEmpty ? 1.0 : otras.reduce((a, b) => a + b) / otras.length, v = ((c.media / max(.3, medio) - 1) * 100).round();
      r.add('${o.nombre}: ha probado ${l.length == 1 ? 'una manera' : '${l.length} maneras'}. ${v > 8 ? 'Le va mejor ${maneras[o]![m]}: saca un $v % más' : 'Por ahora hace el trabajo ${maneras[o]![m]}'}.');
    }
    return r;
  }
}
