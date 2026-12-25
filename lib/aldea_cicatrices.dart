part of 'aldea_reglas.dart';

/// Lo que deja marca. Un mal día abre una herida; si nadie va a su lado en dos días, queda cicatriz.
///
/// Quien la tiene evita aquello y se le da peor. Si vuelve y le sale bien, la supera, y desde entonces se le da mejor que antes.
/// Todo entra por `recuerda`: para una cicatriz nueva basta una línea en `Marca` (y su dibujo en `aldea_retrato`).
enum Marca {
  hielo('Le teme al hielo', 'Conoce el hielo', 'v_copo', 'No entra en calor. Dice que todavía lo oye crujir.', 'La pesca', //
      [Oficio.pescador], ['redes', 'cubo'], {'Cayó al agua helada': 1}, []),
  altura('No sube a ningún sitio', 'Anda por los tejados', 'i_obra', 'Se agarra a la mesa hasta para sentarse.', 'Construir', //
      [Oficio.constructor], ['tejado', 'tronco'], {'Se cayó de un tejado': 1, 'Se machacó la mano': .7}, []),
  fuego('Se aparta del fuego', 'Ya no se quema', 'v_fuego', 'Se mira las manos vendadas y no dice nada.', 'La fragua', //
      [Oficio.herrero], ['chispa', 'cubo'], {'Se quemó las manos': 1, 'Salió con heridas en una explosión': .8}, []),
  colmillo('Oye dientes por la noche', 'Les sostiene la mirada', 'b_lobo', 'Se despierta gritando. No deja apagar la vela.', 'La guardia y la caza', //
      [Oficio.guardia, Oficio.cazador], ['ronda', 'cepo'], {'Le mordió un lobo': 1, 'Salió con heridas por un lobo': .8, 'Salió con heridas defendiendo': .08, 'Salió con heridas en el ataque': .12, 'Le salvaste la vida': .5}, ['Defendió el muro']),
  bosque('No pisa el bosque', 'El bosque no le pierde', 'i_mundo', 'No para de mirar hacia los árboles.', 'El bosque', //
      [Oficio.explorador, Oficio.lenador], ['luz', 'trineo'], {'Se perdió en el bosque': 1, 'Le asaltaron en el bosque': 1, 'Salió con heridas en el bosque': .7, 'Salió con heridas en las ruinas': .7, 'Salió con heridas de una expedición': .7, 'Dejasteis a gente atrás': .5}, ['La expedición volvió entera']),
  hambre('Esconde pan bajo la cama', 'Reparte lo que tiene', 'i_comida', 'Cuenta las migas y se guarda la mitad.', 'La cocina', //
      [Oficio.hogar], ['gotera'], {'Se fue a dormir sin cenar': .12}, ['Le diste de tu propia comida', 'La fiesta']),
  silla('Pone un plato de más', 'Lleva su recuerdo', 'i_tumba', 'Hay una silla vacía en su mesa. No la quiere quitar.', 'Curar', //
      [Oficio.sanador], ['cama', 'herida'], {'Perdió a': .5}, ['Dejó marchar a', 'Nació', 'Se casó', 'Empezó a vivir']),
  fiebre('No aguanta la enfermería', 'Sabe cuidar', 'fiebre', 'La fiebre pasó. Lo de pasarla a solas, no.', 'Curar', //
      [Oficio.sanador], ['cama', 'herida'], {'Pasó la fiebre a solas': .5}, []),
  celda('No soporta las puertas cerradas', 'Defiende a quien encierran', 'cadena', 'Duerme con la puerta abierta. Con el frío que hace.', 'La guardia', //
      [Oficio.guardia], ['ronda'], {'Le encerraste': .8, 'Un guardia le golpeó': .8, 'La guardia cargó': .2}, ['Le pediste perdón', 'Le dejaste elegir']),
  soledad('No espera nada de nadie', 'No deja a nadie a solas', 'i_luna', 'Come de cara a la pared.', 'Enseñar', //
      [Oficio.educador], ['cama', 'herida', 'sombra'], {'Pasaste un mal día y no vino nadie': .8, 'Le dijo que no': .3, 'Le señalaste por algo': .7}, ['Hicisteis las paces', 'Hizo las paces']);

  const Marca(this.nombre, this.fuerte, this.icono, this.texto, this.cosa, this.evita, this.apuros, this.causas, this.cura);

  /// Cómo se llama mientras duele, y cuando ya la ha superado.
  final String nombre, fuerte;

  /// `texto`: lo que se le ve con la herida abierta. `cosa`: lo que evita, dicho en claro.
  final String icono, texto, cosa;
  final List<Oficio> evita;

  /// Los apuros en los que pesa. Si va y le sale bien, la supera.
  final List<String> apuros;

  /// Cómo empieza el recuerdo que la abre, y cuántas veces de cada una; y los que la curan.
  final Map<String, double> causas;
  final List<String> cura;
}

class Cicatriz {
  Cicatriz(this.que, this.dia, this.por, [this.vencida = -1, this.dias = 0]);
  final Marca que;
  final int dia;

  /// El recuerdo que la abrió.
  final String por;

  /// Qué día la superó (-1, todavía duele) y cuántos lleva haciendo justo lo que le daba miedo.
  int vencida, dias;
  bool get duele => vencida < 0;
  String get nombre => duele ? que.nombre : que.fuerte;
  List<Object> aJson() => [que.name, dia, por, vencida, dias];
  static Cicatriz? de(List<dynamic> j) => switch (Marca.values.asNameMap()[j[0]]) { final m? => Cicatriz(m, j[1] as int, j[2] as String, j[3] as int, j[4] as int), _ => null };
}

/// La herida abierta es un apuro como los demás: se manda a alguien a su lado.
final _apuroHerida = Apuro('roto', 'Algo no va bien', '',
    horas: 9, oficio: Oficio.sanador, anima: Rasgo.generoso, frena: Rasgo.grunon, //
    dice: (a, q) => q?.herida == null ? 'Ya parece mejor.' : '${q!.herida!.que.texto} Si nadie va, le quedará para siempre.',
    otro: (a) => a._herido,
    donde: (a, q) => q == null ? null : a.camaDe(q),
    bien: (a, p, q) {
      a._acompana(p, q!);
      return 'se queda con ${q.nombre} hasta que se hace de noche. Mañana dolerá menos.';
    },
    mal: (a, p, q) {
      a._trato(p, q!, -8);
      a._cicatriza(q);
      return 'le dice a ${q.nombre} que ya se le pasará. No se le pasa.';
    },
    nada: (a, q) {
      a._cicatriza(q!);
      return 'Nadie fue a ver a ${q.nombre}. Eso también se queda dentro.';
    });

extension Cicatrices on Aldea {
  static const maxMarcas = 3;

  /// Sale de la persona y del día, no del azar de la partida: la misma aldea sigue siendo la misma.
  bool _leToca(Persona p, int k, double n) => ((semilla * 31 + p.id * 977 + dia * 131 + k * 53) * 2654435761 >> 9 & 1023) / 1023 < n;

  Cicatriz? _suya(Persona p, Marca m) => p.marcas.where((c) => c.que == m).firstOrNull;
  bool teme(Persona p, Oficio? o) => p.marcas.any((c) => c.duele && c.que.evita.contains(o));
  bool domina(Persona p, Oficio? o) => p.marcas.any((c) => !c.duele && c.que.evita.contains(o));

  /// Lo que pesa al elegir trabajo, al trabajar y al ir a un apuro.
  double _querencia(Persona p, Oficio o) => p.marcas.isEmpty ? 0 : teme(p, o) ? -.6 : domina(p, o) ? .25 : 0;
  double _pulso(Persona p) => p.marcas.isEmpty ? 1 : teme(p, p.oficio) ? .8 : domina(p, p.oficio) ? 1.1 : 1;
  double _temple(Persona p, String apuro) => p.marcas.fold(0, (n, c) => !c.que.apuros.contains(apuro) ? n : n + (c.duele ? -.3 : .22));
  Cicatriz? pesaEn(Persona p, String apuro) => p.marcas.where((c) => c.duele && c.que.apuros.contains(apuro)).firstOrNull;

  /// Lo llama `recuerda`, siempre.
  void _marca(Persona p, String t) {
    if (!pensando || p.edad < 5) return;
    for (final c in [...p.marcas]) {
      if (c.duele && dia > c.dia + 3 && c.que.cura.any(t.startsWith)) _supera(p, c);
    }
    if (p.herida != null || p.marcas.length >= maxMarcas || marcas['herida'] == dia || p.marcas.any((c) => dia < c.dia + 8)) return;
    for (final m in Marca.values) {
      for (final e in m.causas.entries) {
        if (!t.startsWith(e.key) || _suya(p, m) != null) continue;
        if (!_leToca(p, m.index, m == Marca.silla && p.recuerdos.last.animo > -20 ? 0 : e.value)) return;
        marcas['herida'] = dia;
        p.herida = Cicatriz(m, dia, t);
        _globo(p, 'roto', 8);
        return;
      }
    }
  }

  /// La de más días. Quien está en una celda o fuera no recibe visitas.
  Persona? get _herido {
    final l = [for (final p in gente) if (p.herida != null && p.preso == 0 && !p.rebelde) p];
    return l.isEmpty ? null : l.reduce((a, b) => a.herida!.dia <= b.herida!.dia ? a : b);
  }

  /// Duelo: las dos mañanas siguientes no trabaja.
  bool deLuto(Persona p) => p.herida?.que == Marca.silla && hora < 13;

  /// Alguien ha estado a su lado: no deja marca, y se crea un lazo.
  void _acompana(Persona p, Persona q) {
    q.herida = null;
    _trato(p, q, 22);
    recuerda(q, '${p.nombre} vino cuando peor estabas', apoyo: 4, animo: 8, con: p.id);
    _globo(q, 'bien', 5);
  }

  void _cicatriza(Persona p) {
    final h = p.herida;
    if (h == null) return;
    p
      ..herida = null
      ..marcas.add(Cicatriz(h.que, dia, h.por));
    _alVivir(p, 'Le quedó una cicatriz: ${_min(h.que.nombre)}');
    cuenta('A ${p.nombre} le queda una cicatriz: ${_min(h.que.nombre)}.', gordo: true);
    if (!p.fijo && teme(p, p.oficio)) p.oficio = null;
  }

  void _supera(Persona p, Cicatriz c) {
    c.vencida = dia;
    p.animo = min(100, p.animo + 12);
    _alVivir(p, 'Superó lo del día ${cuando(c.dia)}: ${_min(c.que.fuerte)}');
    _rueda(Toma.supera, '${p.nombre} ya no tiene miedo. ${c.que.fuerte}.', quien: [p]);
    cuenta('${p.nombre} ha superado su cicatriz. Ahora ${_min(c.que.fuerte)}.', gordo: true);
    _globo(p, 'fiesta', 5);
  }

  /// Ha vuelto a lo que le daba miedo, y ha salido bien.
  void _vuelve(Persona p, String apuro) {
    if (pesaEn(p, apuro) case final c?) _supera(p, c);
  }

  /// De noche: lo que lleva dos días abierto se cierra, bien o mal, y quien insiste acaba perdiendo el miedo.
  void _cierran() {
    if (!pensando) return;
    for (final p in [...gente]) {
      if (p.herida case final h? when dia >= h.dia + 2 && !pendientes.any((x) => x.clave == 'herida' && x.otro == p.id)) {
        // Sin que mandes a nadie, a veces va quien más le quiere.
        final l = [for (final q in gente) if (q != p && !q.menor && !q.enferma && q.preso == 0 && q.herida == null && (q.id == p.pareja || q.con(p.id) > 55)) q];
        if (l.isNotEmpty && _leToca(p, 77, .45)) {
          final q = l.firstWhere((q) => q.id == p.pareja, orElse: () => l.first);
          _acompana(q, p);
          cuenta('${q.nombre} se queda dos noches al lado de ${p.nombre}. No le queda marca.');
        } else {
          _cicatriza(p);
        }
      }
      for (final c in p.marcas) {
        if (c.duele && c.que.evita.contains(p.oficio) && ++c.dias >= 10 && p.animo > 50) _supera(p, c);
      }
    }
  }
}
