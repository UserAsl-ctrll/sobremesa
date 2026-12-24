part of 'aldea_reglas.dart';

/// El cerebro de cada persona: pequeño, dentro del móvil y sin internet.
///
/// Dos veces al día, cada cual decide qué hace con su rato. Tiene siete ideas y siente diez cosas. A cada pareja de idea y
/// sensación le da un peso: suman lo que espera sacar de esa idea ahora mismo, y elige la que más promete, con algo de capricho.
/// Al acabar mira cómo le ha ido de verdad y corrige los pesos (regresión en línea). También aprende de lo que le dices tú y de
/// lo que ve hacer a quien aprecia. Al nacer, o al llegar, los pesos salen de su carácter o de sus padres.
///
/// Para añadir una idea: una línea en `Idea`, sus pesos en `_instinto`, dónde se hace en `_haceIdea` y lo que da en `_vive`.
enum Idea {
  seguir('Seguir trabajando', 'sigue trabajando'),
  charla('Estar con gente', 'busca compañía'),
  siesta('Descansar', 'se echa un rato'),
  pica('Coger comida sin permiso', 'coge comida sin permiso'),
  faena('Echar horas de más', 'echa horas de más'),
  ronda('Vigilar el muro', 'da una vuelta al muro'),
  cuida('Acompañar a quien está mal', 'acompaña a quien está mal');

  const Idea(this.nombre, this.hace);
  final String nombre, hace;

  /// Lo que casi cualquiera llamaría portarse bien, o mal.
  bool get buena => this == faena || this == ronda || this == cuida;
  bool get mala => this == pica;
}

/// Lo que se siente, de 0 a 1, y cómo se cuenta.
const sentidos = ['es su costumbre', 'tiene hambre', 'le pesa el cansancio', 'lleva mucho tiempo a solas', 'tiene miedo', 'falta comida en el almacén', 'alguien que quiere está mal', 'te aprecia', 'el muro está tocado', 'sabe que le obligas'];

/// Lo que hay en la cabeza de alguien. `w` tiene un peso por cada idea y sensación.
class Seso {
  Seso(this.w);
  final List<double> w;

  /// Cansancio y soledad, de 0 a 100.
  double cansa = 0, sola = 20;

  /// Lo que hace ahora, o lo último que hizo, con lo que sentía al decidirlo. Hasta qué paso dura y qué día fue.
  Idea? idea;
  int hasta = 0, dia = -1, corregida = -1;
  List<double> sintio = const [], antes = const [];

  /// Lo bueno o malo que le ha pasado mientras tanto.
  double premio = 0;

  /// Cómo le salió la última. No se guarda: es para medir.
  double salio = 0, creia = 0;

  double espera(Idea i, List<double> x) {
    var s = 0.0;
    for (var k = 0; k < x.length; k++) {
      s += w[i.index * sentidos.length + k] * x[k];
    }
    return s;
  }

  /// Acerca lo que esperaba a lo que ha sido.
  void aprende(Idea i, List<double> x, double r, double ritmo) {
    final e = r - espera(i, x), n = x.fold(.5, (a, b) => a + b * b);
    for (var k = 0; k < x.length; k++) {
      final j = i.index * sentidos.length + k;
      w[j] = (w[j] + ritmo * e * x[k] / n).clamp(-2.5, 2.5);
    }
  }

  /// Un byte por peso, y detrás los de lo que sentía: 82 en total.
  List<dynamic> aJson() => [
        base64Encode([for (final x in w) (x * 25).round() + 128, cansa.round(), sola.round(), if (idea != null) for (final x in sintio) (x * 10).round()]),
        if (idea != null) ...[idea!.index, dia, corregida],
      ];
  static Seso? de(dynamic j) {
    if (j is! List) return null;
    var b = base64Decode(j[0] as String).toList();
    // Hasta la 0.27 se sentían nueve cosas: la décima empieza en cero.
    if (b.length == 65 || b.length == 74) {
      b = [for (var i = 0; i < 7; i++) ...[...b.sublist(i * 9, i * 9 + 9), 128], ...b.sublist(63), if (b.length == 74) 0];
    }
    final n = Idea.values.length * sentidos.length, s = Seso([for (final x in b.take(n)) (x - 128) / 25])
      ..cansa = b[n] * 1.0
      ..sola = b[n + 1] * 1.0;
    if (j.length > 1) {
      s
        ..idea = Idea.values[j[1] as int]
        ..dia = j[2] as int
        ..corregida = j[3] as int
        ..sintio = [for (final x in b.skip(n + 2)) x / 10];
    }
    return s;
  }
}

extension Cerebro on Aldea {
  /// Con lo que se llega al mundo, según el carácter.
  List<double> _instinto(Persona p) {
    double r(Rasgo x, double n) => p.es(x) ? n : 0;
    return [
      //   costumbre, hambre, cansancio, soledad, miedo, escasez, enfermos, cariño, muro, le obligas
      ...[.52 + r(Rasgo.vago, -.16) + r(Rasgo.trabajador, .12) + r(Rasgo.rebelde, -.06), -.1, -.2, 0, 0, .1, -.1, .12, 0, -.3],
      ...[.16 + r(Rasgo.alegre, .12) + r(Rasgo.grunon, -.1), 0, 0, .5, .1, 0, 0, 0, 0, .15],
      ...[.02 + r(Rasgo.vago, .22), 0, .5, -.1, 0, 0, 0, 0, 0, .2],
      ...[-.1 + r(Rasgo.envidioso, .32) + r(Rasgo.rebelde, .22) + r(Rasgo.generoso, -.2) + r(Rasgo.leal, -.15), .85, 0, 0, 0, .1, 0, -.25, 0, .15 + r(Rasgo.rebelde, .15)],
      ...[.14 + r(Rasgo.trabajador, .3) + r(Rasgo.vago, -.25) + r(Rasgo.leal, .12), 0, -.35, 0, 0, .3, 0, .25, 0, -.4],
      ...[.08 + r(Rasgo.valiente, .28) + r(Rasgo.curioso, .16), 0, -.2, 0, .25, 0, 0, .1, .4, -.2],
      ...[-.05 + r(Rasgo.generoso, .25) + r(Rasgo.rencoroso, -.08), 0, -.1, .1, 0, 0, .65, 0, 0, 0],
    ];
  }

  /// La cabeza de alguien. Quien nace aquí, y crece, se parece a sus padres.
  Seso sesoDe(Persona p) => p.seso ??= () {
        final w = _instinto(p), casa = [for (final id in p.padres) ?persona(id)?.seso];
        for (var k = 0; k < w.length && casa.isNotEmpty; k++) {
          w[k] = w[k] * .4 + casa.fold(0.0, (a, m) => a + m.w[k]) / casa.length * .6;
        }
        return Seso(w);
      }();

  Persona? _aQuienCuidar(Persona p) {
    Persona? r;
    for (final q in gente) {
      if (q != p && (q.enferma || q.salud < 45 || q.animo < 25) && p.con(q.id) > 5 && (r == null || p.con(q.id) > p.con(r.id))) r = q;
    }
    return r;
  }

  List<double> siente(Persona p) {
    final m = sesoDe(p);
    return [
      1, min(1, p.hambre / 60), m.cansa / 100, m.sola / 100, min(1, p.miedo / 70), (1 - comida / max(1, gastoComida * 3)).clamp(0, 1), //
      _aQuienCuidar(p) == null ? 0 : 1, max(0, p.carino) / 100, (1 - muro.fold(0.0, (a, t) => a + t.vida) / max(1, muro.length)).clamp(0, 1), p.yugo / 100,
    ];
  }

  /// Quién puede pararse a pensar en qué hace ahora.
  bool _libre(Persona p) => !p.menor && p.preso == 0 && !p.enferma && p.salud >= 35 && p.mordida < 0 && !p.rebelde && p.huelga < dia && p.busca == 0;

  /// Las que valen ahora mismo: a media jornada se puede seguir; por la tarde, echar horas.
  Iterable<Idea> _ideas(Persona p, bool jornada) => Idea.values.where((i) => switch (i) {
        Idea.seguir => jornada,
        Idea.faena => !jornada && p.oficio != null && p.oficio != Oficio.guardia,
        Idea.pica => comida > 4,
        Idea.cuida => _aQuienCuidar(p) != null,
        Idea.ronda => !jornada,
        _ => true,
      });

  void _piensan(bool jornada) {
    if (!cerebros || ataque || guerra || ventisca) return;
    for (final p in gente) {
      if (!_libre(p) || (jornada ? p.oficio == Oficio.guardia || p.hace != Hace.trabaja && p.hace != Hace.entrega : p.hace == Hace.trabaja || p.hace == Hace.duerme)) continue;
      final m = sesoDe(p), x = siente(p);
      Idea? mejor;
      var n = -9.0;
      for (final i in _ideas(p, jornada)) {
        final v = m.espera(i, x) + z.nextDouble() * .22;
        if (v > n) {
          n = v;
          mejor = i;
        }
      }
      m
        ..idea = mejor
        ..sintio = x
        ..antes = [p.hambre, m.cansa, m.sola, p.miedo]
        ..premio = 0
        ..dia = dia
        ..hasta = paso + 2 * pasosPorHora;
      p.destino = null;
    }
  }

  /// A qué se traduce una idea mientras dura.
  Hace? _haceIdea(Persona p, double h) {
    final m = p.seso;
    if (m == null || m.hasta <= paso || m.idea == null || h < 8 || h >= 23 || !_libre(p)) return null;
    return switch (m.idea!) { Idea.seguir => null, Idea.charla => Hace.fuego, Idea.siesta => Hace.casa, Idea.pica => Hace.pica, Idea.faena => Hace.trabaja, Idea.ronda => Hace.ronda, Idea.cuida => Hace.cuida };
  }

  /// Cada hora: el cuerpo se cansa y se descansa, y cada idea hace lo suyo.
  void _vive() {
    if (!cerebros) return;
    for (final p in [...gente]) {
      if (p.menor) continue;
      final m = sesoDe(p), i = m.hasta > paso - pasosPorHora ? m.idea : null;
      m
        ..cansa = (m.cansa + switch (p.hace) { Hace.trabaja || Hace.entrega || Hace.pelea => 3.4, Hace.duerme || Hace.cama => -7.0, Hace.casa => -14.0, _ => -1.0 }).clamp(0, 100)
        ..sola = (m.sola + switch (p.hace) { Hace.fuego || Hace.almuerzo || Hace.boda || Hace.charla || Hace.pasea => -10.0, Hace.cuida || Hace.corrillo => -6.0, _ => 1.2 }).clamp(0, 100);
      switch (i) {
        case Idea.pica when p.hace == Hace.pica && comida > 2:
          comida -= 1;
          m.premio += (p.es(Rasgo.envidioso) || p.es(Rasgo.rebelde) ? .3 : p.es(Rasgo.leal) ? -.2 : .1) - (cree(p, Cree.castigan) ? .25 : 0);
          p.hambre = max(0, p.hambre - 14);
          final ve = gente.where((q) => q != p && !q.menor && q.sitio.a(p.sitio) < 5 && q.seso?.idea != Idea.pica).firstOrNull;
          if (ve != null && _pasa(.45)) {
            m.premio -= .9;
            _trato(ve, p, -6);
            _globo(p, 'mal', 5);
            if (_toca('pillan', 3)) cuenta('${ve.nombre} pilla a ${p.nombre} con la mano en el almacén.');
          }
        case Idea.ronda when p.hace == Hace.ronda:
          p.miedo = max(0, p.miedo - 4);
          m.premio += p.es(Rasgo.valiente) || p.es(Rasgo.curioso) ? .22 : .08;
          final t = _reparable;
          if (t != null) {
            t.vida = min(1, t.vida + .06);
            m.premio += .2;
          }
        case Idea.cuida when p.hace == Hace.cuida:
          final q = _aQuienCuidar(p);
          if (q == null || q.sitio.a(p.sitio) > 3) break;
          q
            ..salud = min(100, q.salud + 2)
            ..animo = min(100, q.animo + 2);
          q.seso?.sola = max(0, q.seso!.sola - 15);
          _trato(q, p, 4);
          _globo(q, 'amor', 3);
          m.premio += p.es(Rasgo.generoso) ? .3 : .2;
        case Idea.faena when p.hace == Hace.trabaja:
          m.premio += .16 + (p.es(Rasgo.trabajador) ? .14 : p.es(Rasgo.vago) ? -.14 : 0) + .2 * m.sintio[5];
        case Idea.seguir:
          m.premio += .2 + (p.es(Rasgo.trabajador) ? .05 : p.es(Rasgo.vago) ? -.05 : 0);
        default:
      }
    }
  }

  /// Se acabó el rato: cómo ha ido de verdad, y qué se aprende de ello.
  void _escarmientan() {
    if (!cerebros) return;
    for (final p in gente) {
      final m = p.seso;
      if (m == null || m.idea == null || m.antes.isEmpty) continue;
      final [ham, can, sol, mie] = m.antes;
      final r = ((ham - p.hambre) * .022 + (can - m.cansa) * .008 * (.4 + can / 60) + (sol - m.sola) * .013 * (.4 + sol / 60) + (mie - p.miedo) * .012 + m.premio).clamp(-1.0, 1.0);
      m
        ..salio = r
        ..creia = m.espera(m.idea!, m.sintio);
      if (aprendiendo) m.aprende(m.idea!, m.sintio, r, .3);
      m.antes = const [];
    }
  }

  /// Lo que ve hacer a quien aprecia se le pega.
  void _imita(Persona a, Persona b, double trato) {
    if (!cerebros || !aprendiendo || trato < 15 || a.seso == null || a.seso!.dia < dia - 1) return;
    final k = a.seso!.idea!.index * sentidos.length, m = sesoDe(b);
    for (var j = k; j < k + sentidos.length; j++) {
      m.w[j] += (a.seso!.w[j] - m.w[j]) * .07;
    }
  }

  // ---------------------------------------------------------------- Lo que haces tú

  /// Tu voz vale si no la gastas: tres veces al día.
  static const vecesVoz = 3;
  int get vozQueda => vecesVoz - (marcas['voz'] == dia ? marcas['voces'] ?? 0 : 0);

  /// Se le puede decir algo de lo que está haciendo, o de lo que ha hecho hoy.
  bool puedeEducar(Persona p) => cerebros && !fuera && enPie && vozQueda > 0 && p.seso?.idea != null && p.seso!.idea != Idea.seguir && p.seso!.dia == dia && p.seso!.corregida != dia && p.hace != Hace.duerme && !p.rebelde;

  /// «Bien hecho» o «Así no». Lo aprende esa persona y, en menor medida, quien lo ve.
  String educa(Persona p, {required bool bien}) {
    if (!puedeEducar(p)) return '';
    final m = p.seso!, i = m.idea!, r = bien ? 1.0 : -1.0, ven = [for (final q in gente) if (q != p && !q.menor && q.sitio.a(p.sitio) < 8 && q.hace != Hace.duerme && q.carino > -20) q];
    marcas
      ..['voces'] = vecesVoz - vozQueda + 1
      ..['voz'] = dia;
    m
      ..corregida = dia
      ..aprende(i, m.sintio, r, .75);
    for (final q in ven) {
      sesoDe(q).aprende(i, m.sintio, r, .16);
    }
    p.carino = (p.carino + (bien ? 4 : p.es(Rasgo.rencoroso) ? -7 : i.mala ? -2 : -5)).clamp(-100, 100);
    recuerda(p, bien ? 'Le dijiste que lo hacía bien' : 'Le llamaste la atención', animo: bien ? 4 : -3, apoyo: bien ? 1.5 : -1.5);
    _globo(p, bien ? 'bien' : 'mal', 6);
    final t = '${bien ? '«Bien hecho»' : '«Así no»'}. ${p.nombre} lo hará ${bien ? 'más' : 'menos'} a menudo${ven.isEmpty ? '' : ', y ${ven.length == 1 ? 'una persona ha tomado nota' : '${ven.length} personas han tomado nota'}'}.';
    cuenta(t);
    return t;
  }

  /// Por qué hace lo que hace: lo que más ha pesado al decidirlo.
  String porQue(Persona p) {
    final m = p.seso;
    if (m?.idea == null || m!.sintio.isEmpty) return '';
    var k = 0, n = .12;
    for (var j = 1; j < sentidos.length; j++) {
      final x = m.w[m.idea!.index * sentidos.length + j] * m.sintio[j];
      if (x > n) {
        n = x;
        k = j;
      }
    }
    return sentidos[k];
  }

  /// Lo que hace ahora y por qué, en una frase.
  String? piensa(Persona p) {
    final m = p.seso;
    if (!cerebros || m?.idea == null || m!.dia != dia || m.idea == Idea.seguir) return null;
    final ahora = m.hasta > paso;
    return '${ahora ? '${m.idea!.hace[0].toUpperCase()}${m.idea!.hace.substring(1)}' : 'Hoy: ${m.idea!.nombre.toLowerCase()}'}: ${porQue(p)}';
  }

  /// Cuánto le llama cada idea ahora mismo, de más a menos.
  List<(Idea, double)> leLlama(Persona p) {
    final m = sesoDe(p), x = siente(p);
    return [for (final i in Idea.values) (i, m.espera(i, x))]..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// Lo que ha aprendido desde que llegó: las ideas que más han cambiado, y si para bien o para mal.
  List<String> loAprendido(Persona p) {
    final m = p.seso;
    if (m == null) return const [];
    final n = _instinto(p), l = <(double, Idea)>[];
    const x = [1.0, .3, .4, .4, .2, .3, .3, .3, .1, .1];
    for (final i in Idea.values) {
      if (i == Idea.seguir) continue;
      final d = m.espera(i, x) - Seso(n).espera(i, x);
      if (d.abs() > .15) l.add((d, i));
    }
    l.sort((a, b) => b.$1.abs().compareTo(a.$1.abs()));
    return [for (final (d, i) in l.take(3)) d > 0 ? '${i.nombre}: le sale a cuenta' : '${i.nombre}: ya no le compensa'];
  }
}
