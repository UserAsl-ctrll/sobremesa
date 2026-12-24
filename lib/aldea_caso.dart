part of 'aldea_reglas.dart';

/// «Alguien abrió la puerta»: una noche de ataque, alguien descorre el cerrojo desde dentro. Hay que averiguar quién.
///
/// Es de verdad: esa noche, quien fue anda hasta la puerta y la abre, y quien esté mirando el mapa lo puede ver. Por la mañana quedan
/// cuatro bajo sospecha, dos pistas en la puerta y lo que cada cual cuenta. La regla es una sola: **solo miente quien abrió**.
///
/// Cada pista guarda en `cabe` bajo qué culpables podría haberse dicho, un bit por persona. Cruzarlas todas deja a una sola, y
/// `_urde` tira los casos que no lo consiguen y los que se resuelven en la misma puerta. Una clase nueva de pista es un texto y su `cabe`.
enum Pesquisa { va, abierta, noche, mirar, preguntar, error }

/// Por qué abrió. Sale de lo que esa persona ha vivido.
enum Motivo { rencor, bando, miedo, compasion }

class Pista {
  Pista(this.tipo, this.de, this.sobre, this.cabe, this.texto, [this.sabida = false]);

  /// `huella`, `sombra`, `vio`, `con`, `acusa` o `solo`.
  final String tipo, texto;

  /// Quién lo dice (-1, está en la puerta), de quién habla (-1, de nadie) y a quién podría señalar.
  final int de, sobre, cabe;
  bool sabida;
  List<dynamic> aJson() => [tipo, de, sobre, cabe, texto, sabida ? 1 : 0];
  static Pista de_(List<dynamic> l) => Pista(l[0] as String, l[1] as int, l[2] as int, l[3] as int, l[4] as String, l[5] == 1);
}

class Caso {
  Caso(this.culpa, this.motivo, this.puerta);

  /// Quién fue, por qué y por qué lado (el orden de `lados`).
  final int culpa, puerta;
  final Motivo motivo;
  Pesquisa fase = Pesquisa.va;

  /// Hasta qué paso está abierta, y hasta qué día se espera a que digas algo.
  int cierra = 0, hasta = 0;

  /// Los cuatro nombres bajo sospecha, por id, y cómo es cada cual: un bit por rasgo de `senas`.
  List<int> quienes = [], senas = [];
  List<Pista> pistas = [];

  /// Quienes peleaban en ese momento: esa gente no pudo ser.
  Set<int> peleaban = {};

  /// A quienes has tachado, y a quién se señaló sin razón.
  Set<int> tachados = {};
  int inocente = -1;

  /// Cómo se llama cada cual, por si alguien falta cuando se sepa la verdad.
  Map<int, String> nombres = {};

  /// Por dónde van las pisadas. No se guarda: se calcula la primera vez que se pintan.
  List<Punto>? _rastro;

  int get indice => quienes.indexOf(culpa);
  Iterable<int> get quedan => quienes.where((x) => !tachados.contains(x));

  /// Lo que dejan en pie unas pistas, un bit por persona.
  static int cruza(Iterable<Pista> l) => l.fold(15, (n, p) => n & p.cabe);

  Map<String, dynamic> aJson() => {'c': culpa, 'm': motivo.name, 'p': puerta, 'f': fase.name, 'h': [cierra, hasta, inocente], 'q': quienes, 's': senas, 'pi': [for (final p in pistas) p.aJson()], 't': [...tachados], 'l': [...peleaban], 'n': [for (final n in nombres.entries) [n.key, n.value]]};
  static Caso? de(Object? j) => j is! Map
      ? null
      : (Caso(j['c'] as int, Motivo.values.byName(j['m'] as String), j['p'] as int)
        ..fase = Pesquisa.values.byName(j['f'] as String)
        ..cierra = j['h'][0] as int
        ..hasta = j['h'][1] as int
        ..inocente = j['h'][2] as int
        ..quienes = (j['q'] as List).cast<int>().toList()
        ..senas = (j['s'] as List).cast<int>().toList()
        ..pistas = [for (final p in j['pi'] as List) Pista.de_(p as List)]
        ..tachados = (j['t'] as List).cast<int>().toSet()
        ..peleaban = (j['l'] as List).cast<int>().toSet()
        ..nombres = {for (final n in j['n'] as List) n[0] as int: n[1] as String});
}

/// Cómo es alguien, por lo que se puede comprobar: qué se lee en su ficha, qué deja en la puerta y qué se ve de lejos. Primero, si no; luego, si sí.
const _senas = [
  (
    ('Trabaja dentro', 'Trabaja fuera'),
    ('En el cerrojo no hay ni resina ni barro. Quien trabaja fuera del muro los lleva siempre en las manos', 'Barro del bosque en el cerrojo. Dentro del muro no hay de ese'),
    ('Iba en zapatillas. Quien trabaja en el bosque duerme con las botas puestas', 'Llevaba botas de monte, de las de trabajar fuera del muro'),
  ),
  (
    ('Vive al sur', 'Vive al norte'),
    ('Las huellas van y vuelven a las casas del sur', 'Las huellas van y vuelven a las casas del norte'),
    ('Venía de las casas del sur, eso seguro', 'Venía de las casas del norte, eso seguro'),
  ),
  (
    ('Menos de 40', '40 o más'),
    ('Pisadas largas y sin un resbalón. Esas piernas no llegan a los 40', 'Pisadas cortas, buscando dónde agarrarse. De 40 años para arriba'),
    ('Corría como quien no ha cumplido los 40', 'Andaba con cuidado, como a partir de los 40'),
  ),
  (
    ('Pelo oscuro', 'Pelo claro'),
    ('Un pelo oscuro enganchado en la madera', 'Un pelo claro enganchado en la madera'),
    ('Le dio la luna un momento. Tenía el pelo oscuro', 'Le dio la luna un momento. Tenía el pelo claro'),
  ),
];

/// El color del pelo: castaño oscuro, castaño, castaño claro, rubio, negro, pelirrojo y canoso. Lo miran las fichas, las caras y las pistas.
int peloDe(Persona p) => p.mayor ? 6 : p.id * 5 % 7 % 6;

const _diasCaso = 2, _primerCaso = 9, _entreCasos = 16;

extension Casos on Aldea {
  Persona? _de(int id) => todos.where((p) => p.id == id).firstOrNull;

  /// Por dónde se abre, y el trozo de muro que es esa puerta.
  Punto puertaDel(int l) => switch (l) { 0 => Punto(muroB * 1.0, 28), 1 => Punto(28, muroB * 1.0), 2 => Punto(muroA * 1.0, 28), _ => Punto(28, muroA * 1.0) };
  Punto? get puertaAbierta => switch (caso) { final c? when c.fase == Pesquisa.abierta => puertaDel(c.puerta), _ => null };
  String get _lado => lados[caso?.puerta ?? 0];

  int senasDe(Persona p) => (const {Oficio.lenador, Oficio.cazador, Oficio.pescador, Oficio.explorador, Oficio.cantero}.contains(p.oficio) ? 1 : 0) | (camaDe(p).y < 28 ? 2 : 0) | (p.edad >= 40 ? 4 : 0) | (const {2, 3, 5, 6}.contains(peloDe(p)) ? 8 : 0);

  /// Lo que se lee de alguien bajo sospecha.
  List<String> senasEscritas(int id) {
    final c = caso!, n = c.senas[c.quienes.indexOf(id)];
    return [for (final (k, (t, _, _)) in _senas.indexed) n >> k & 1 == 1 ? t.$2 : t.$1];
  }

  // ---------------------------------------------------------------- La noche

  /// Al llegar un ataque: ¿se abrirá la puerta esta noche? Como mucho, un par de veces por invierno.
  void _tienta() {
    if (caso != null || fundando || fuera || guerra || zombis.isEmpty || diaInv < _primerCaso || diaInv > finInvierno - 3 || dia < (marcas['caso'] ?? 0) || zombis.any((x) => x.tipo == Muerto.jefe)) return;
    final l = [for (final p in adultos) if (p.oficio != Oficio.guardia && !p.es(Rasgo.valiente) && p.preso == 0 && !p.enferma && p.mordida < 0 && p.salud > 50 && p.regresa <= paso) p];
    if (l.length < 6) return;
    final pesos = [for (final p in l) _ganas(p).$1];
    var n = z.nextDouble() * pesos.fold(0.0, (a, b) => a + b), k = 0;
    while (k < l.length - 1 && (n -= pesos[k]) > 0) {
      k++;
    }
    final a = (marcas['flanco'] ?? 0) / 100, lado = ((a / (pi / 2)).round() % 4 + 4) % 4;
    caso = Caso(l[k].id, _ganas(l[k]).$2, lado)..nombres = {l[k].id: l[k].nombre};
    l[k].destino = null;
  }

  /// Lo que le empuja a abrir, y cuánto.
  (double, Motivo) _ganas(Persona p) {
    final m = _espina(p), f = facciones.where((f) => f.bando == p.bando).firstOrNull;
    if (m != null) return (1 - m.apoyo / 6 + p.yugo / 30 + p.fase, Motivo.rencor);
    if (f != null && f.trato < 0) return (1.5 - f.trato / 40, Motivo.bando);
    return p.es(Rasgo.miedoso) || p.miedo > 60 ? (1, Motivo.miedo) : (p.es(Rasgo.generoso) || p.es(Rasgo.alegre) ? 1.2 : .6, Motivo.compasion);
  }

  /// Lo peor que recuerda de ti.
  Recuerdo? _espina(Persona p) {
    final l = [for (final r in p.recuerdos) if (r.apoyo <= -6 && r.queda(dia, p.es(Rasgo.rencoroso)) > .3) r];
    return l.isEmpty ? null : l.reduce((a, b) => a.apoyo < b.apoyo ? a : b);
  }

  /// Paso a paso: anda hasta el cerrojo, lo descorre y se vuelve. Alguien la cierra.
  void _cerrojo() {
    final c = caso!, p = persona(c.culpa), s = puertaDel(c.puerta);
    if (c.fase == Pesquisa.va) {
      if (p == null || !ataque || p.salud < 20) {
        caso = null;
      } else if (p.sitio.a(s) < 2.2) {
        c
          ..fase = Pesquisa.abierta
          ..cierra = paso + 8;
        c.peleaban = {for (final q in todos) if (q != p && (q.hace == Hace.pelea || q.hace == Hace.rescate)) q.id};
        p.destino = null;
        cuenta('¡La puerta del $_lado está abierta! Entran por ella.', gordo: true);
      }
      return;
    }
    final q = gente.where((q) => q.id != c.culpa && q.hace == Hace.pelea && q.sitio.a(s) < 2.6).firstOrNull;
    if (q != null && paso > c.cierra - 6 && !zombis.any((x) => x.sitio.a(s) < 1.8)) {
      cuenta('${q.nombre} cierra la puerta con el hombro.', gordo: true);
    } else if (ataque && paso < c.cierra) {
      return;
    }
    c.fase = Pesquisa.noche;
  }

  /// Hacia dónde anda esa noche. Nada, si no es quien va a abrir.
  Punto? _aLaPuerta(Persona p) => switch (caso) { final c? when c.fase == Pesquisa.va && c.culpa == p.id => puertaDel(c.puerta).hacia(centro, 1.2), _ => null };

  /// De la puerta hacia dentro, por donde se puede andar.
  List<Punto> get rastro => caso!._rastro ??= [
        for (var (p, k) = (puertaDel(caso!.puerta), 0); k < 14; p = _camina(p, plaza, .6), k++) p,
      ];

  // ---------------------------------------------------------------- La mañana

  void _casoHora(int h) {
    final c = caso;
    if (c == null || c.fase.index < Pesquisa.noche.index || ataque || guerra || fuera) return;
    if (c.fase == Pesquisa.noche) {
      if (h < 7 || h > 20 || asuntos.isNotEmpty) return;
      final p = _de(c.culpa);
      if (p == null) return _seSabe('Aparece sin vida junto al cerrojo, con la mano helada en la madera. Fue quien abrió.');
      if (!_urde(c)) return _cierraCaso();
      asuntos.add(Asunto('puerta', 'Alguien abrió la puerta', 'La puerta del $_lado no está rota. El cerrojo se descorrió anoche desde dentro, con los de fuera ya encima. Hay cuatro personas que pudieron hacerlo.', const [
        ('Averiguar quién fue', 'Hay dos pistas en la puerta. Tendrás dos días'),
        ('Dejarlo correr', 'Nadie pagará. Y nadie dormirá igual'),
      ]));
      return;
    }
    if (c.fase == Pesquisa.error) {
      if (h == 9 && dia >= c.hasta && asuntos.isEmpty) _laVerdad();
      return;
    }
    if (_de(c.culpa) == null) return _seSabe('Entre sus cosas aparece el trapo con el que envolvió el cerrojo. Fue quien abrió.');
    // Lo que iba a contar quien ya no está se sabe por los demás.
    for (final p in c.pistas) {
      if (p.de >= 0 && _de(p.de) == null) p.sabida = true;
    }
    if ((dia > c.hasta || dia == c.hasta && h >= 21) && h > 6 && asuntos.isEmpty) _juicio();
  }

  void _seSabe(String t) {
    final n = _nombreDe(caso!.culpa);
    cuenta('$n: ${_min(t)}', gordo: true);
    _cierraCaso();
  }

  void _cierraCaso() {
    caso = null;
    marcas['caso'] = dia + _entreCasos;
  }

  /// Teje el caso: tres personas más, dos huellas, lo que dice cada cual y dos testigos. Vale si solo encaja una, si no basta con la puerta
  /// y si hay pocos atajos.
  bool _urde(Caso c) {
    final yo = _de(c.culpa)!, resto = [for (final p in adultos) if (p.id != c.culpa && p.preso == 0 && !c.peleaban.contains(p.id) && p.oficio != Oficio.guardia) p];
    if (resto.length < 3 || !gente.contains(yo)) return false;
    for (var vez = 0; vez < 600; vez++) {
      resto.shuffle(z);
      final l = [yo, ...resto.take(3)]..shuffle(z);
      final i = l.indexOf(yo), s = [for (final p in l) senasDe(p)], fue = 1 << i;
      // Lo que comparte con quien fue: vale si deja a alguien fuera y a alguien más dentro.
      int mascara(int k) => [for (var j = 0; j < 4; j++) s[j] >> k & 1 == s[i] >> k & 1 ? 1 << j : 0].fold(0, (a, b) => a | b);
      final ks = [for (var k = 0; k < 4; k++) if (mascara(k) != fue && mascara(k) != 15) k]..shuffle(z);
      if (ks.length < 2) continue;
      String sena(int k, bool lejos) => switch (lejos ? _senas[k].$3 : _senas[k].$2) { (final no, final si) => s[i] >> k & 1 == 1 ? si : no };
      final r = [for (final k in ks.take(2)) Pista('huella', -1, -1, mascara(k), sena(k, false))], dicho = <int>{};
      void dice(int j, String t, int x) {
        dicho.add(j);
        r.add(_declara(l[j], t, x < 0 ? null : l[x], j, x, r));
      }

      final otros = [for (var j = 0; j < 4; j++) if (j != i) j]..shuffle(z);
      // Quien miente acusa a alguien o dice que dormía. Si dormía, alguien más tiene que haber dormido sin que nadie le viera.
      final acusa = _pasa(.6);
      acusa ? dice(i, 'acusa', otros.first) : dice(i, 'solo', -1);
      if (_pasa(.3)) {
        dice(otros[0], 'con', otros[1]);
        dice(otros[1], 'con', otros[0]);
      }
      for (final j in otros) {
        if (dicho.contains(j)) continue;
        final d = z.nextDouble();
        d < .2 ? dice(j, 'acusa', i) : d < .55 ? dice(j, 'vio', otros.lastWhere((x) => x != j)) : dice(j, 'solo', -1);
      }
      if (!acusa && r.where((p) => p.tipo == 'solo').length < 2) continue;
      final testigos = [for (final p in adultos) if (p.oficio == Oficio.guardia) p, ...resto.skip(3)];
      if (testigos.isNotEmpty && ks.length > 2) r.add(Pista('sombra', testigos.first.id, -1, mascara(ks[2]), '«Vi una sombra junto al muro. ${sena(ks[2], true)}.»'));
      if (testigos.length > 1) {
        final x = otros[z.nextInt(3)];
        r.add(_declara(testigos[1], 'vio', l[x], -1, x, r));
      }
      if (Caso.cruza(r) != fue || Caso.cruza(r.take(2)) == fue || {for (final p in r) p.texto}.length < r.length || vez < 500 && _atajos(r) > 2) continue;
      c
        ..quienes = [for (final p in l) p.id]
        ..senas = s
        ..pistas = r
        ..nombres = {for (final p in [...l, for (final x in r) if (x.de >= 0) _de(x.de)!]) p.id: p.nombre};
      return true;
    }
    return false;
  }

  /// Con cuántas parejas de pistas ya se sabría todo.
  int _atajos(List<Pista> l) => [for (final (k, a) in l.indexed) for (final b in l.skip(k + 1)) if (const {1, 2, 4, 8}.contains(a.cabe & b.cabe)) a].length;

  /// Lo que cuenta alguien. `j` es su sitio entre los cuatro (-1, no está) y `x`, el de quien habla.
  /// `ya` es lo que han contado los demás, para no repetir la misma frase ni desmentir sin querer.
  Pista _declara(Persona p, String t, Persona? q, int j, int x, List<Pista> ya) {
    final n = q?.nombre ?? '', junto = q != null && p.hogar >= 0 && p.hogar == q.hogar, acompanada = ya.any((y) => y.tipo == 'con' && y.de == q?.id);
    String una(List<String> l) {
      final libres = [for (final x in l) if (ya.every((y) => y.texto != x)) x];
      return _uno(libres.isEmpty ? l : libres);
    }

    return Pista(t, p.id, q?.id ?? -1, switch (t) { 'solo' => 15, 'acusa' => 1 << j | 1 << x, _ => 15 & ~(1 << x) }, switch (t) {
      'acusa' => junto ? '«Dormimos en la misma casa. Me despertó la campana, y la cama de $n estaba vacía.»' : una(['«Me asomé a la ventana. Desde allí se ve la cama de $n. Estaba vacía.»', '«Llamé a $n desde la puerta de mi casa. En su cama no había nadie.»']),
      'con' => una(['«Estuve con $n todo el rato, debajo de una mesa. No nos soltamos.»', '«Con $n. Atrancamos la ventana y no nos movimos de allí.»']),
      'vio' when acompanada => una(['«Pregunta a otra persona. $n estaba en su casa, y no a solas: se oían dos voces.»', '«Vi a $n por la ventana. Estaba dentro, y había alguien más.»']),
      'vio' => junto ? '«Duermo a su lado. $n no se movió de la cama en toda la noche.»' : una(['«Yo no sé quién fue. Pero $n no: estaba en su cama cuando se oyó el cerrojo.»', '«$n estaba en su cama, con la manta por encima de la cabeza. Lo vi desde mi ventana.»']),
      _ => una(['«En mi cama, con los ojos cerrados. No me vio nadie, no.»', '«Donde todo el mundo: en casa, rezando para que aguantara el muro.»', '«Contando los golpes. Llegué a doscientos. No, no había nadie conmigo.»', '«Debajo de la cama. ¿Que quién me vio? Ojalá nadie.»', '«Durmiendo. Ya sé que nadie se lo cree.»']),
    });
  }

  // ---------------------------------------------------------------- Preguntar

  /// A quién deja en pie lo que ya sabes: una sola persona, o nadie todavía.
  int get senalado => switch (Caso.cruza([for (final p in caso?.pistas ?? const <Pista>[]) if (p.sabida) p])) { 1 => 0, 2 => 1, 4 => 2, 8 => 3, _ => -1 };

  bool get pesquisa => caso?.fase == Pesquisa.mirar || caso?.fase == Pesquisa.preguntar;

  /// Lo que falta por oír, y si esta persona tiene algo que contar de aquella noche.
  Iterable<Pista> get porOir => caso?.fase == Pesquisa.preguntar ? caso!.pistas.where((p) => !p.sabida && p.de >= 0) : const [];
  bool debeHablar(Persona p) => p.charlado['puerta'] != dia && porOir.any((x) => x.de == p.id);

  /// Has llegado a la puerta: se ven las dos huellas.
  void miraPuerta() {
    final c = caso!..fase = Pesquisa.preguntar;
    for (final p in c.pistas) {
      if (p.de < 0) p.sabida = true;
    }
  }

  /// Por qué se calla un testigo, o nada si habla. Quienes están bajo sospecha siempre contestan.
  String? calla(Persona p) {
    final c = caso;
    if (c == null || c.quienes.contains(p.id)) return null;
    return p.con(c.culpa) > 45
        ? '«No me preguntes por eso. Por favor.» Mira al suelo.'
        : p.miedo > 60
            ? '«Yo no vi nada. Y si lo hubiera visto, tampoco.»'
            : p.carino < -8
                ? '«¿Ahora vienes a preguntarme? Haber venido antes.»'
                : null;
  }

  Pista? _suya(Persona p) => caso?.pistas.where((x) => x.de == p.id).firstOrNull;
  String _loDice(Persona p) {
    final x = _suya(p);
    x?.sabida = true;
    return x?.texto ?? '«No sé nada.»';
  }

  /// A quién miraría esta persona. Es manía, no pista.
  String _sospecha(Persona p) {
    final l = [for (final id in caso!.quienes) if (id != p.id) ?_de(id)];
    if (l.isEmpty) return '«No lo sé.»';
    final q = l.reduce((a, b) => p.con(a.id) < p.con(b.id) ? a : b), n = p.con(q.id);
    return n < -15 ? '«${q.nombre}. No nos podemos ni ver, así que tampoco me hagas mucho caso.»' : n > 25 ? '«De nadie. Les tengo cariño, y no me gusta esto.»' : '«Si tengo que decir a alguien… ${q.nombre}. Pero es por decir.»';
  }

  /// Tachar a alguien, o quitarle la raya. Siempre queda una persona por lo menos.
  void tacha(int id) {
    final t = caso!.tachados;
    if (!t.remove(id) && caso!.quedan.length > 1) t.add(id);
  }

  // ---------------------------------------------------------------- Señalar

  /// Por qué no pudo ser cada una de las otras tres: la pista que no encaja.
  List<(int, String)> descartes() {
    final c = caso!;
    return [
      for (final (j, id) in c.quienes.indexed)
        if (id != c.culpa)
          if (c.pistas.where((p) => p.cabe >> j & 1 == 0).toList()..sort((a, b) => ((a.sabida ? 0 : 2) + (a.tipo == 'acusa' ? 1 : 0)) - ((b.sabida ? 0 : 2) + (b.tipo == 'acusa' ? 1 : 0))) case [final p, ...]) (id, _explica(p, id)),
    ];
  }

  String _explica(Pista p, int id) {
    final de = _nombreDe(p.de), n = _nombreDe(id), sobre = _nombreDe(p.sobre);
    return switch (p.tipo) {
      'huella' => 'No encaja con la puerta: «${p.texto}»',
      'sombra' => 'No es la sombra que vio $de',
      'acusa' => p.sobre == id ? '$de miente' : '$de y $sobre se contradicen, así que una de esas dos personas abrió',
      _ => '$de vio a $n lejos de la puerta',
    };
  }

  String _nombreDe(int id) => caso?.nombres[id] ?? _de(id)?.nombre ?? 'Alguien';

  /// Esta noche todo el mundo se junta alrededor del fuego y espera un nombre.
  void reune() => caso!.hasta = dia;
  bool get citada => pesquisa && caso!.hasta <= dia;

  /// Los cuatro nombres, por orden, y al final callarse.
  void _juicio() => asuntos.add(Asunto('puerta_juicio', '¿Quién abrió la puerta?', 'Está todo el mundo alrededor del fuego. Nadie habla. Te miran a ti.', [
        for (final id in caso!.quienes) (_nombreDe(id), 'Señalar'),
        const ('No decir ningún nombre', 'Lo dirán los demás'),
      ]));

  /// Dices un nombre junto al fuego. Si has acertado, queda decidir qué hacer; si no, también.
  String senala(int id, {bool aldea = false}) {
    final c = caso!, p = _de(id);
    if (id == c.culpa) {
      _rueda(Toma.caso, aldea ? '${p!.nombre} abrió la puerta. Lo dijo la aldea, no tú.' : '${p!.nombre} abrió la puerta, y lo averiguaste.', quien: [p]);
      final t = _confesion(p);
      if (!aldea) _todos('Averiguaste quién abrió la puerta', apoyo: 6, animo: 3, miedo: -8, salvo: (x) => x.id == id);
      asuntos.add(Asunto('puerta_culpa', '${p.nombre} abrió la puerta', '$t ¿Qué hacemos?', const [
        ('Perdonar', 'Lo recordará siempre. Habrá quien no lo entienda'),
        ('Encerrar tres días', 'Lo que casi todo el mundo espera'),
        ('Echar de la aldea', 'No volverá. Quien le quiera, no te lo perdonará'),
      ], quien: id));
      return '${p.nombre} abrió la puerta del $_lado. Lo admite delante del fuego.';
    }
    c
      ..fase = Pesquisa.error
      ..inocente = id
      ..hasta = dia + 2;
    if (p == null) return 'Ya no está para responder.';
    if (aldea) {
      _encierra(p);
    } else {
      _carino(p, -28);
      recuerda(p, 'Le señalaste por algo que no hizo', apoyo: -18, animo: -14);
      for (final x in adultos) {
        if (x.con(id) > 35) recuerda(x, 'Señalaste a ${p.nombre} sin razón', apoyo: -8, con: id);
      }
    }
    _globo(p, 'llanto', 12);
    asuntos.add(Asunto('puerta_no', 'Un silencio muy largo', '«Yo no he sido.» No grita. Lo repite, mirándote: «Yo no he sido.» Y nadie más dice nada.', [
      if (aldea) ('Volver a casa', '${p.nombre} pasa tres días sin salir') else ...[
        ('Retirarlo', 'Quien abrió se sabrá a salvo. Pero ${p.nombre} te lo agradecerá'),
        ('Mantenerlo y encerrar', 'Tres días para ${p.nombre}. Si te equivocas, no lo olvidará'),
      ],
    ], quien: id));
    return 'Junto al fuego se dice un nombre: ${p.nombre}. No confiesa nada.';
  }

  String _confesion(Persona p) => switch (caso!.motivo) {
        Motivo.rencor => switch (_espina(p)) {
            final r? => '«Quería que una noche tuvieras tú el miedo.» Se acuerda del día ${cuando(r.dia)}: ${_min(r.texto)}.',
            _ => '«Quería que una noche tuvieras tú el miedo.» No dice nada más.',
          },
        Motivo.bando => '«Después de una noche así, nadie te miraría a ti. Mirarían a ${p.bando?.nombre ?? 'otra gente'}.» Lo dice casi con orgullo.',
        Motivo.miedo => '«Quería irme. Solo irme. Abrí, vi lo que había fuera y no supe cerrar.» Le tiemblan las manos.',
        Motivo.compasion => '«Había alguien llamando. Lloraba, te lo juro. Abrí, y no era nadie.» Se tapa la cara.',
      };

  /// No has dicho nada: hablan los demás, y señalan a quien peor les cae.
  String _turba() {
    final c = caso!;
    double cae(int id) => adultos.fold(0.0, (n, p) => n + p.con(id));
    final l = [for (final id in c.quienes) if (_de(id) != null) id];
    if (l.isEmpty) {
      _cierraCaso();
      return '';
    }
    final id = l.reduce((a, b) => cae(a) < cae(b) ? a : b);
    _todos('Había que decir un nombre y te callaste', apoyo: -5, miedo: 4);
    return 'No dices ningún nombre, así que lo dicen los demás. ${senala(id, aldea: true)}';
  }

  void _laVerdad() {
    final c = caso!, p = _de(c.culpa), q = _de(c.inocente);
    if (p == null) return _cierraCaso();
    _rueda(Toma.caso, q == null ? '${p.nombre} abrió la puerta. Se supo tarde.' : 'Se señaló a ${q.nombre}. La puerta la abrió ${p.nombre}.', quien: [?q, p]);
    asuntos.add(Asunto('puerta_verdad', '${p.nombre} no aguanta más', '${_confesion(p)}${q == null ? ' Ya es tarde para pedir perdón.' : ' ${q.nombre} no había hecho nada.${_loQueFallaba()}'}', [
      ('Pedir perdón y perdonar', q == null ? 'Una culpa menos en la aldea' : '${q.nombre} necesita oírlo de ti'),
      ('Pedir perdón y encerrar', 'Tres días para ${p.nombre}'),
      const ('No decir nada', 'Se va a hablar mucho'),
    ], quien: p.id));
  }

  /// La pista que descartaba a quien se señaló.
  String _loQueFallaba() => switch (descartes().where((x) => x.$1 == caso!.inocente).firstOrNull) { final x? => ' Lo decía una pista. ${x.$2}.', _ => '' };

  /// Lo que pasa con cada respuesta a los asuntos de la puerta.
  String _respondePuerta(Asunto a, int i) {
    final c = caso, p = _de(a.quien);
    if (c == null) return '';
    if (a.tipo == 'puerta') {
      if (i == 1) {
        _todos('No quisiste saber quién abrió la puerta', apoyo: -6, miedo: 9);
        sucede('puerta_deja');
        _cierraCaso();
        return 'Esa noche, más de uno pone una silla contra su puerta.';
      }
      c
        ..fase = Pesquisa.mirar
        ..hasta = dia + _diasCaso;
      return 'Ve a la puerta del ${lados[c.puerta]}. Solo mentirá quien la abrió.';
    }
    if (a.tipo == 'puerta_juicio') return i < c.quienes.length ? senala(c.quienes[i]) : _turba();
    if (a.tipo == 'puerta_no') {
      if (p == null || a.opciones.length < 2) return 'Cada cual se va a su casa sin despedirse.';
      if (i == 0) {
        _carino(p, 12);
        recuerda(p, 'Supiste echarte atrás delante de todo el mundo', apoyo: 9, animo: 5);
        return '${p.nombre} asiente, muy despacio. Entonces, ¿quién fue?';
      }
      _encierra(p);
      return '${p.nombre} pasa tres días sin salir.';
    }
    final q = a.tipo == 'puerta_verdad' ? _de(c.inocente) : null, n = p?.nombre ?? '';
    if (q != null) {
      if (i < 2) {
        _carino(q, 22);
        recuerda(q, 'Le pediste perdón delante de todo el mundo', apoyo: 16, animo: 10);
      } else {
        recuerda(q, 'Ni siquiera le pediste perdón', apoyo: -14, animo: -8);
        sucede('puerta_error', quien: q);
      }
    }
    _cierraCaso();
    if (p == null || a.tipo == 'puerta_verdad' && i == 2) return 'Nadie dice nada en la cena.';
    if (i == 0) {
      _carino(p, 25);
      recuerda(p, 'Le perdonaste lo de la puerta', apoyo: 26, animo: 6);
      sucede('puerta_perdon', quien: p);
      return '$n no sabe dónde mirar. Mañana será quien antes se levante.';
    }
    if (i == 1) {
      _encierra(p);
      sucede('puerta_encierro', quien: p, salvo: (x) => x.con(p.id) > 40);
      return '$n pasa tres días sin salir.';
    }
    _destierra(p, hecho: 'puerta_destierro');
    return '$n sale por la misma puerta que abrió.';
  }
}

/// Lo que se habla con quien sabe algo de aquella noche.
final temaPuerta = Tema('puerta', (a, p) => a.debeHablar(p) ? 3 : 0, (a, p) => [a.calla(p) ?? a._loDice(p)], (a, p) {
  if (a.calla(p) != null) {
    return [
      Respuesta('«Nadie sabrá que has sido tú»', () {
        a._carino(p, p.palabra.media > .5 ? 2 : -3);
        return a._loDice(p);
      }, sub: 'Te lo contará'),
      Respuesta('«Es una orden»', () {
        a._carino(p, -8);
        p.yugo = min(100, p.yugo + 8);
        a.recuerda(p, 'Le obligaste a hablar', apoyo: -7);
        return a._loDice(p);
      }, sub: 'Te lo contará, y no lo olvidará'),
      Respuesta('«Vale. No insisto»', () {
        a._carino(p, 5);
        return '«Gracias.» Mañana podrás volver a preguntar.';
      }, sub: 'Hoy te quedas sin saberlo'),
    ];
  }
  if (!a.caso!.quienes.contains(p.id)) {
    return [
      Respuesta('«Gracias. Me ayuda mucho»', () {
        a._carino(p, 5);
        return '«Ojalá sirva. Y ojalá me equivoque.»';
      }),
      Respuesta('«¿Y por qué no lo has dicho antes?»', () {
        a._carino(p, -4);
        return '«Porque nadie me ha preguntado antes.»';
      }),
    ];
  }
  return [
    Respuesta('«Te creo»', () {
      a._carino(p, 4);
      return p.id == a.caso!.culpa ? '«Gracias.» Se le escapa un suspiro. O tiene frío.' : '«Gracias. Hoy no me ha creído nadie.»';
    }, sub: 'Se agradece. No cambia lo que averigües'),
    Respuesta('«No me cuadra»', () {
      a._carino(p, -6);
      return '«Pues busca mejor.» Se da la vuelta.';
    }),
    Respuesta('«¿Tú de quién sospechas?»', () => a._sospecha(p), sub: 'Es su opinión, no una pista'),
  ];
}, cada: 0);
