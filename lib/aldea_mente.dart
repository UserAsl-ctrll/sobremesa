part of 'aldea_reglas.dart';

/// Cómo cambia cada persona con lo que vive, y cómo las leyes acaban siendo costumbre.
///
/// La regla: nadie cambia sin motivo. Todo lo que mueve a alguien entra por `recuerda`, así que
/// para que algo nuevo deje huella basta con añadir una línea a `_huellas`.

/// Lo que deja un recuerdo en quien lo vive: hacia qué carácter empuja y qué le hace valorar más o menos.
class Huella {
  const Huella(this.empieza, this.rasgo, this.fuerza, [this.libertad = 0, this.igualdad = 0, this.orden = 0]);

  /// Cómo empieza el texto del recuerdo.
  final String empieza;
  final Rasgo rasgo;
  final double fuerza, libertad, igualdad, orden;
}

const _huellas = [
  // Lo que duele.
  Huella('Perdió a', Rasgo.grunon, .5, 0, .01, .015),
  Huella('Mandaste matar', Rasgo.rebelde, .6, .05, 0, -.03),
  Huella('Echaste a', Rasgo.rencoroso, .45, .03, 0, -.02),
  Huella('Le encerraste', Rasgo.rebelde, .55, .05, 0, -.03),
  Huella('Encerraste a', Rasgo.rencoroso, .2, .02),
  Huella('La guardia cargó', Rasgo.rebelde, .6, .06, 0, -.05),
  Huella('Un guardia le golpeó', Rasgo.rebelde, .7, .06, 0, -.05),
  Huella('Le obligaste a trabajar', Rasgo.rebelde, .5, .05, .02, -.03),
  Huella('Le obligaste cuando', Rasgo.rebelde, .6, .05, 0, -.03),
  Huella('Le mandaste a', Rasgo.rebelde, .3, .03, 0, -.01),
  Huella('Obligaste a', Rasgo.rencoroso, .2, .02),
  Huella('No cumpliste', Rasgo.rebelde, .3, .01),
  Huella('Rompiste tu promesa', Rasgo.rebelde, .22),
  Huella('Le negaste cambiar', Rasgo.vago, .35, .01),
  Huella('Se fue a dormir sin cenar', Rasgo.envidioso, .28, 0, .02),
  Huella('Salió con heridas', Rasgo.miedoso, .4, -.01, 0, .025),
  Huella('La guerra dentro', Rasgo.miedoso, .45, -.02, 0, .04),
  Huella('Pasó la fiebre a solas', Rasgo.grunon, .3),
  Huella('Discutió con', Rasgo.grunon, .14),
  Huella('Diste la razón a', Rasgo.rencoroso, .35),
  Huella('Te buscó y no le hiciste caso', Rasgo.grunon, .15),
  Huella('Le dijo que no', Rasgo.grunon, .5),
  // Lo que cura.
  Huella('Le salvaste la vida', Rasgo.leal, .95, 0, 0, .02),
  Huella('Cumpliste', Rasgo.leal, .35, 0, 0, .01),
  Huella('Le escuchaste cuando', Rasgo.leal, .5, .02),
  Huella('Le dejaste elegir', Rasgo.leal, .5, .02),
  Huella('Le preguntaste', Rasgo.leal, .25, .01),
  Huella('Le explicaste', Rasgo.leal, .25, 0, 0, .01),
  Huella('Hicisteis las paces', Rasgo.leal, .4),
  Huella('Te quedaste cuando', Rasgo.leal, .3),
  Huella('Le diste de tu propia comida', Rasgo.generoso, .5, 0, .03),
  Huella('Le diste tu manta', Rasgo.generoso, .5, 0, .03),
  Huella('Le abriste la puerta', Rasgo.generoso, .5, 0, .04, -.01),
  Huella('Le perdonaste', Rasgo.generoso, .45, .02, .01, -.02),
  Huella('Le pillaste y no le castigaste', Rasgo.leal, .8, .02, 0, -.02),
  Huella('La fiesta', Rasgo.alegre, .15),
  Huella('Se casó', Rasgo.alegre, .5),
  Huella('La boda de', Rasgo.alegre, .15),
  Huella('Nació', Rasgo.alegre, .5, -.01, 0, .02),
  Huella('Empezó a vivir', Rasgo.alegre, .35),
  Huella('Hizo las paces', Rasgo.alegre, .35),
  Huella('Enseñó lo que sabe', Rasgo.generoso, .85, 0, .03),
  Huella('Dejó marchar', Rasgo.alegre, .4),
  // Lo que enseña.
  Huella('Defendió el muro', Rasgo.valiente, .42, 0, 0, .012),
  Huella('Descubrió', Rasgo.curioso, .6, .02),
  Huella('Escribió', Rasgo.curioso, .9, .02),
  Huella('Le enseñaste', Rasgo.curioso, .3),
  Huella('Trabajaste a su lado', Rasgo.trabajador, .25),
  Huella('Le diste el trabajo', Rasgo.trabajador, .4),
  Huella('Domina su oficio', Rasgo.trabajador, .8),
  Huella('Protestó y le hiciste caso', Rasgo.leal, .3, .02),
];

/// Lo que valora cada cual, en el orden en que se guarda.
const ejes = ['la libertad', 'la igualdad', 'el orden'];

extension Mente on Aldea {
  static double _eje(Persona p, int k) => k == 0 ? p.libertad : k == 1 ? p.igualdad : p.orden;
  double eje(Persona p, int k) => _eje(p, k);
  void _ponEje(Persona p, int k, double x) {
    final v = x.clamp(0.0, 1.0);
    k == 0 ? p.libertad = v : k == 1 ? p.igualdad = v : p.orden = v;
  }

  /// Durante el día las cosas dejan poso. Hasta la noche no cambian a nadie.
  void _huella(Persona p, String t, double cuanto) {
    if (!pensando) return;
    for (final h in _huellas) {
      if (!t.startsWith(h.empieza)) continue;
      final n = (cuanto / 12).clamp(.6, 1.5);
      _empuja(p, t, h.libertad * n, h.igualdad * n, h.orden * n);
      _tuerce(p, h.rasgo, h.fuerza * n, t);
      return;
    }
  }

  void _empuja(Persona p, String por, double libertad, double igualdad, double orden) {
    // A quien es menor le marca el doble; a quien es mayor, la mitad.
    final n = p.menor ? 2.0 : p.mayor ? .5 : 1.0;
    for (final (k, x) in [libertad, igualdad, orden].indexed) {
      if (x == 0) continue;
      p.poso[k] += x * n;
      if (x.abs() >= .01) p.porque[k] = por;
    }
  }

  void _tuerce(Persona p, Rasgo r, double n, String por) {
    final (antes, _) = p.nervio[r] ?? (0.0, '');
    p.nervio[r] = (antes + n, por);
    // Lo contrario pierde fuerza.
    final c = Rasgo.values[r.index ^ 1];
    if (p.nervio[c] case (final x, final t)) p.nervio[c] = (max(0, x - n * .6), t);
  }

  /// De noche, con todo el mundo durmiendo, lo vivido se asienta.
  void _sedimenta() {
    if (!pensando) return;
    for (final p in gente) {
      _costumbreEn(p);
      for (var k = 0; k < 3; k++) {
        final x = p.poso[k].clamp(-.05, .05);
        if (x == 0) continue;
        _ponEje(p, k, _eje(p, k) + x);
        p.poso[k] = (p.poso[k] - x).abs() < .002 ? 0 : p.poso[k] - x;
      }
      if (p.menor && p.edad < 5) continue;
      // La vida diaria también tuerce, aunque no pase nada.
      if (p.oficio != null && ley(Ley.jornada) == 2) _tuerce(p, Rasgo.vago, .06, 'Trece horas al día');
      if (p.oficio != null && p.oficio == p.prefiere) _tuerce(p, Rasgo.trabajador, .03, 'Hace lo que le gusta');
      if (p.miedo > 60) _tuerce(p, Rasgo.miedoso, .07, 'Demasiadas noches con miedo');
      if (p.animo > 86) _tuerce(p, Rasgo.alegre, .03, 'Días buenos, uno detrás de otro');
      if (p.animo < 32) _tuerce(p, Rasgo.grunon, .07, 'Demasiados días malos');
      if (p.hambre > 40 && ley(Ley.raciones) > 0) _tuerce(p, Rasgo.envidioso, .1, 'Pasar hambre viendo comer');
      _gira(p);
      p.nervio.updateAll((_, x) => (x.$1 * .94, x.$2));
      p.nervio.removeWhere((_, x) => x.$1 < .03);
    }
    _arraiga();
  }

  /// Cuando algo empuja demasiado, el carácter cede. Nadie cambia dos veces en ocho días.
  void _gira(Persona p) {
    if (dia < p.giro + 8 || p.nervio.isEmpty) return;
    final e = p.nervio.entries.where((e) => !p.es(e.key)).fold<MapEntry<Rasgo, (double, String)>?>(null, (m, e) => m == null || e.value.$1 > m.value.$1 ? e : m);
    if (e == null) return;
    final contrario = Rasgo.values[e.key.index ^ 1];
    final (n, por) = e.value;
    // Darle la vuelta a un rasgo cuesta menos que ganar uno de la nada.
    if (n < (p.es(contrario) ? 1 : 1.35)) return;
    final sale = p.es(contrario) ? contrario : p.rasgos.reduce((a, b) => (p.nervio[a]?.$1 ?? 0) <= (p.nervio[b]?.$1 ?? 0) ? a : b);
    p
      ..rasgos = [for (final r in p.rasgos) r == sale ? e.key : r]
      ..giro = dia
      ..nervio.remove(e.key);
    p.giros.add((dia, sale, e.key, por));
    if (p.giros.length > 6) p.giros.removeAt(0);
    _alVivir(p, 'Dejó de ser «${sale.nombre}». Desde entonces, «${e.key.nombre}»');
    _globo(p, 'idea', 6);
    cuenta('${p.nombre} ha cambiado. Antes: ${sale.nombre.toLowerCase()}. Ahora: ${e.key.nombre.toLowerCase()}. Por qué: ${_min(por)}.', gordo: true);
  }

  void _alVivir(Persona p, String t) {
    p.vida.add((dia, t));
    if (p.vida.length > 30) p.vida.removeAt(0);
  }

  /// Cuánto se ha movido desde que llegó, eje por eje.
  double movido(Persona p, int k) => _eje(p, k) - p.origen[k];

  /// Lo que ha cambiado en lo que valora, dicho en claro.
  List<String> loQueCambio(Persona p) => [
        for (var k = 0; k < 3; k++)
          if (movido(p, k).abs() >= .06) 'Valora ${movido(p, k) > 0 ? 'más' : 'menos'} ${ejes[k]} que al llegar${p.porque[k].isEmpty ? '' : '. Lo que más pesó: ${_min(p.porque[k])}'}.',
      ];

  // ---------------------------------------------------------------- Costumbres

  double arraigo(Ley l) => arraigos[l] ?? 0;
  bool costumbre(Ley l) => arraigo(l) >= 50;

  /// Una ley que se cumple cada día se vuelve costumbre. Antes, si gusta.
  void _arraiga() {
    if (adultos.isEmpty) return;
    for (final l in Ley.values) {
      if (!rige(l) || l.soloDictadura) continue;
      final antes = arraigo(l), gusta = adultos.where((p) => _ley(p, l, ley(l)) >= -.05).length / adultos.length;
      arraigos[l] = min(100, antes + .5 + 1.5 * gusta);
      if (antes < 50 && arraigo(l) >= 50) {
        cuenta('Nadie recuerda haberlo hecho de otra manera. Ya es costumbre: ${opcion(l).costumbre}.', gordo: _toca('costumbre', 2));
      }
    }
  }

  /// Lo que se hace siempre acaba pareciendo lo normal. En quien crece con ello, mucho más.
  void _costumbreEn(Persona p) {
    final n = p.menor ? .0055 : p.mayor ? .0003 : .0007;
    for (final l in Ley.values) {
      final a = rige(l) ? arraigo(l) : 0;
      if (a < 30) continue;
      final o = opcion(l), f = n * a / 100;
      _ponEje(p, 0, p.libertad + o.libertad * f);
      _ponEje(p, 1, p.igualdad + o.igualdad * f);
      _ponEje(p, 2, p.orden + o.orden * f);
    }
  }

  /// Quitar una costumbre duele, hasta a quien no le gustaba demasiado.
  void _desarraiga(Ley l, int antes) {
    final a = arraigo(l);
    arraigos[l] = 0;
    if (a < 50) return;
    final o = l.opciones[antes];
    for (final p in adultos) {
      if (_ley(p, l, antes) < -.1) continue;
      recuerda(p, 'Acabaste con una costumbre: ${o.costumbre}', apoyo: -a / 100 * (p.mayor ? 9 : 5));
    }
    cuenta('Se acaba una costumbre: ${o.costumbre}. A quien lleva más tiempo le cuesta.', gordo: true);
  }
}
