part of 'aldea_reglas.dart';

/// La historia de cada partida: una de cuatro, en seis capítulos, con un giro en el cuarto y varios finales.
///
/// Todo está en `_historias`: qué se cuenta, qué se puede decidir y qué cambia de verdad en la aldea. Entre capítulos hay un encargo; si
/// se cumple, el siguiente llega antes. Las decisiones dejan `pistas`, y los capítulos de después las miran.
///
/// En los textos, `{a}` y `{b}` son dos minions de la partida, `{q}` quien protagoniza un encuentro suelto, `{v}` una aldea vecina,
/// `{jefe}` quien manda en ella, y `{varios}` lo que sale del bosque.
///
/// Pistas con efecto fijo: `menos`, tanto por ciento que se quita a la próxima horda; `siempre`, a todas; `tunel`, `seco` y `lleno`.
enum Trama {
  radio('La voz de la radio'),
  intocable('A quien no muerden'),
  anterior('Quien mandaba antes'),
  lago('El lago se vacía');

  const Trama(this.nombre);
  final String nombre;
}

/// Una respuesta: qué se dice, qué se sabe que pasará, qué pasa y cómo quedará en el diario.
class Decision {
  const Decision(this.texto, this.sub, this.haz, [this.diario = '']);
  final String texto, sub, diario;
  final String Function(Aldea a) haz;
}

/// Algo pequeño y claro que perseguir hasta el capítulo siguiente. `avance`, de 0 a 1.
class Encargo {
  const Encargo(this.titulo, this.texto, this.avance);
  final String titulo, texto;
  final double Function(Aldea a) avance;
}

/// Un capítulo, o un encuentro suelto. `prudente` es la respuesta que daría quien no quiere sustos.
class Capitulo {
  const Capitulo(this.titulo, this.texto, this.decisiones, {this.encargo, this.prudente = 0, this.si});
  final String titulo;
  final String Function(Aldea a) texto;
  final List<Decision> decisiones;
  final Encargo? encargo;
  final int prudente;

  /// Solo para los sueltos: cuándo puede salir.
  final bool Function(Aldea a)? si;
}

/// Días como mucho entre un capítulo y el siguiente, y como poco.
const _cadaCapitulo = 5, _minCapitulo = 3;

extension Tramas on Aldea {
  List<Capitulo> get capitulos => _historias[trama]!;
  bool get tramaAcabada => capitulo >= capitulos.length;

  /// Lo que hay que conseguir antes del próximo capítulo. Nada, si no ha empezado o si ya está.
  Encargo? get encargo => capitulo == 0 || tramaAcabada || pistas['hecho'] == capitulo ? null : capitulos[capitulo - 1].encargo;

  /// Lo que persigues ahora mismo: fundar, aguantar esta noche, el encargo de la historia o la próxima horda.
  ({String titulo, String texto, double? avance})? get objetivo {
    if (final_ != null) return null;
    if (fundando) {
      final h = hitos.firstWhere((h) => !h.hecho, orElse: () => hitos.last);
      return (titulo: h.nombre, texto: h.texto, avance: h.avance);
    }
    if (ataque && !guerra) return (titulo: 'Aguantar hasta que caiga el último', texto: 'Junta a la guardia con la bandera y corta el paso con fuego', avance: null);
    if (hordaCerca case final x?) return (titulo: 'Horda esta noche, por el $hordaLado', texto: 'Refuerza ese lado y clava allí la bandera', avance: x);
    if (pesquisa) return (titulo: '¿Quién abrió la puerta?', texto: citada ? 'Esta noche, junto al fuego, hay que decir un nombre' : 'Solo miente quien la abrió. Toca para ver el cuaderno', avance: caso!.pistas.where((p) => p.sabida).length / caso!.pistas.length);
    if (encargo case final e?) return (titulo: _cuento(e.titulo), texto: _cuento(e.texto), avance: e.avance(this).clamp(0, 1));
    if (verde) return null;
    final cada = prueba == Prueba.hordas ? 5 : 7, n = cada - diaInv % cada;
    if (diaInv + n > finInvierno) return (titulo: 'La primavera, en ${finInvierno + 1 - diaInv} días', texto: 'No vienen más hordas. Solo queda llegar', avance: diaInv / (finInvierno + 1));
    return (titulo: n == cada ? 'La horda llega hoy' : n == 1 ? 'La horda llega mañana' : 'La horda llega en $n días', texto: 'Hasta entonces: muro sin huecos, gente en la guardia y leña', avance: 1 - n / cada);
  }

  /// La respuesta tranquila a un capítulo o a un suelto. Nada, si el asunto no es de estos.
  int? prudenteDe(Asunto s) => s.tipo.startsWith('trama_') && !tramaAcabada ? capitulos[capitulo].prudente : s.tipo.startsWith('suelto_') ? _sueltos[s.tipo.substring(7)]?.prudente : null;

  // ---------------------------------------------------------------- Cómo avanza

  /// Cada hora se mira si el encargo ya está. Entonces, lo siguiente llega antes.
  void _miraEncargo() {
    final e = encargo;
    if (e == null || fuera || e.avance(this) < 1) return;
    pistas['hecho'] = capitulo;
    pistas.update('cumplidos', (n) => n + 1, ifAbsent: () => 1);
    marcas['trama'] = min(marcas['trama'] ?? 0, max(dia + 1, (marcas['trama_desde'] ?? 0) + _minCapitulo));
    cuenta('Hecho: ${_min(_cuento(e.titulo))}.', gordo: true);
    _todos('Os propusisteis algo y salió', animo: 3, apoyo: 2);
  }

  void _cuentaTrama() {
    if (asuntos.isNotEmpty || fuera || ataque || tramaAcabada || dia < (marcas['trama'] ?? 5) || adultos.length < 2) return;
    // Si quien llevaba la historia ya no está, alguien la recoge.
    final antes = pistas['a'], a = _prota('a');
    _prota('b');
    final c = capitulos[capitulo], recoge = antes != null && antes != a.id ? '${a.nombre} sigue con lo que otra persona empezó. ' : '';
    asuntos.add(Asunto('trama_${trama.name}_${capitulo + 1}', _cuento(c.titulo), '$recoge${_cuento(c.texto(this))}', [for (final d in c.decisiones) (_cuento(d.texto), _cuento(d.sub))], quien: a.id));
  }

  String _respondeTrama(int i) {
    if (tramaAcabada) return '';
    final d = capitulos[capitulo].decisiones[i];
    // El nombre se guarda antes: puede que quien protagoniza ya no esté al acabar.
    final diario_ = _cuento(d.diario), t = _cuento(d.haz(this));
    diario.add(diario_);
    capitulo++;
    pistas['hordas0'] = pistas['hordas'] ?? 0;
    marcas
      ..['trama_desde'] = dia
      ..['trama'] = dia + _cadaCapitulo;
    if (tramaAcabada) anales.add((ciclo, diario_));
    return t;
  }

  /// Otro invierno, otra historia; pero solo si la de antes se acabó.
  void _otraTrama() {
    if (!tramaAcabada) return;
    trama = Trama.values[(trama.index + 1) % Trama.values.length];
    capitulo = 0;
    pistas = {'sueltos': 0, for (final e in pistas.entries) if (e.key.startsWith('s_')) e.key: e.value};
  }

  // ---------------------------------------------------------------- Con qué se escriben

  /// Quien protagoniza. Si falta, se elige a otra persona y se recuerda.
  Persona _prota(String k) {
    final ya = todos.where((p) => p.id == pistas[k]).firstOrNull;
    if (ya != null) return ya;
    final l = [for (final p in adultos) if (p.preso == 0 && p.mordida < 0 && p.id != pistas['a'] && p.id != pistas['b']) p], p = l.isEmpty ? adultos.first : _uno(l);
    pistas[k] = p.id;
    return p;
  }

  String _cuento(String t) {
    if (!t.contains('{')) return t;
    String n(String k) => todos.where((p) => p.id == pistas[k]).firstOrNull?.nombre ?? 'alguien';
    final v = vecinas[(pistas['v'] ?? 0) % vecinas.length];
    return t.replaceAll('{a}', n('a')).replaceAll('{b}', n('b')).replaceAll('{q}', n('q')).replaceAll('{v}', v.nombre).replaceAll('{jefe}', v.lider).replaceAll('{varios}', plaga.varios).replaceAll('{uno}', plaga.uno);
  }

  int _pista(String k) => pistas[k] ?? 0;
  void _apunta(String k, [int n = 1]) => pistas.update(k, (x) => x + n, ifAbsent: () => n);
  void _todos(String t, {double apoyo = 0, double animo = 0, double miedo = 0, bool Function(Persona)? salvo}) {
    for (final p in gente) {
      if (salvo?.call(p) ?? false) continue;
      if (apoyo != 0 || animo != 0) recuerda(p, t, apoyo: apoyo, animo: animo);
      p.miedo = (p.miedo + miedo).clamp(0, 100);
    }
  }

  void _siente(String k, String t, {double apoyo = 0, double animo = 0, double salud = 0, double miedo = 0}) {
    final p = _prota(k);
    recuerda(p, t, apoyo: apoyo, animo: animo);
    p
      ..salud = (p.salud + salud).clamp(5, 100)
      ..miedo = (p.miedo + miedo).clamp(0, 100);
    _globo(p, apoyo + animo + salud >= 0 ? 'bien' : 'mal', 5);
  }

  /// Gasta algo, si lo hay.
  bool _paga(String k, double n) {
    if (_tengo(k) < n) return false;
    _pon(k, -n);
    return true;
  }

  /// Llega gente nueva. Devuelve cuánta ha cabido.
  int _llegan(int n, String t) {
    var k = 0;
    for (; k < n && todos.length < maxGente; k++) {
      final p = _nace(18.0 + z.nextInt(34), donde: Punto(27.0 + k, muroB + 2.0))..apoyo = 66;
      recuerda(p, t, apoyo: 14, animo: 8);
      for (final q in gente) {
        if (q != p) _trato(p, q, 6);
      }
    }
    _reparteCamas();
    return k;
  }

  /// Se va por su propio pie, y sin rencor.
  void _marcha(Persona p, String t) {
    gente.remove(p);
    _rueda(Toma.marcha, '${p.nombre} se va por su propio pie.', quien: [p]);
    _quedaSolo(p);
    for (final q in todos) {
      if (q.pareja == p.id) q.pareja = -1;
      if (q.con(p.id) > 30) recuerda(q, t, animo: -9, apoyo: 1);
      q.trato.remove(p.id);
    }
    _reparteCamas();
    _quedaAlguien();
  }

  /// De 0 a 1, según haya pasado una horda desde el último capítulo.
  double get _otraHorda => _pista('hordas') > _pista('hordas0') ? 1 : ((diaInv % 7) / 8);
  double get _muroSano => muro.fold(0.0, (n, t) => n + t.vida) / muro.length;
}

final _aguantar = Encargo('Aguantar una horda más', 'Que siga todo en pie a la mañana siguiente', (a) => a._otraHorda);

final _historias = <Trama, List<Capitulo>>{
  // ---------------------------------------------------------------- La voz de la radio
  Trama.radio: [
    Capitulo('Una radio sin pilas', (_) => '{a} ha sacado una radio de la nieve. No tiene pilas, ni antena, ni ganas de funcionar. A las tres de la mañana ha dado el tiempo: «Viento del norte. Meted la leña dentro». Era tu voz.', [
      Decision('Escucharla cada noche', 'Se aprende algo de cada parte', (a) {
        a
          ..saber += 7
          .._apunta('escucha');
        return 'Os turnáis para velarla. Acierta más que el cielo.';
      }, 'Una radio sin pilas hablaba con tu voz, y decidiste escucharla.'),
      Decision('Contárselo a toda la aldea', 'Se fiarán más de ti, y dormirán peor', (a) {
        a
          .._todos('Le contaste a la aldea lo de la radio', apoyo: 5, miedo: 8)
          .._apunta('verdad');
        return 'Nadie dice nada un buen rato. Luego alguien pregunta si pone música.';
      }, 'Una radio sin pilas hablaba con tu voz, y lo contaste.'),
      Decision('Enterrarla otra vez', 'Hoy se duerme mejor', (a) {
        a._todos('Enterraste aquella radio', animo: 4, miedo: -5);
        return 'La entierras hondo. A la mañana siguiente está en tu mesa, con tierra en los botones.';
      }, 'Enterraste una radio que hablaba con tu voz. Volvió sola.'),
    ], encargo: Encargo('Un mástil para la radio', 'Tened 80 de madera en el almacén', (a) => a.maderaVista / 80)),
    Capitulo('El parte de las tres', (_) => 'Esta noche no ha dado el tiempo. Ha dicho: «La próxima viene coja. Esperadla en el sitio justo, y no abráis a quien llame llorando». Luego ha tosido. Tú toses igual.', [
      Decision('Hacerle caso', 'La próxima horda trae un 30 % menos', (a) {
        a
          .._apunta('menos', 30)
          .._apunta('escucha');
        return 'Movéis tres troncos adonde dijo. De madrugada alguien llama llorando, y nadie abre.';
      }, 'Hiciste caso a la voz, y la horda llegó coja.'),
      Decision('Preguntarle quién es', 'Se aprende mucho. Puede no gustarte', (a) {
        a
          ..saber += 12
          .._apunta('verdad')
          .._siente('a', 'Oyó contestar a la radio', miedo: 12, animo: -2);
        return '«Quien queda», contesta la radio. Y se apaga.';
      }, 'Le preguntaste a la voz quién era. «Quien queda», dijo.'),
      Decision('Taparla con una manta', 'Todo el mundo descansa', (a) {
        a._todos('Una noche entera sin sustos', animo: 5, miedo: -6);
        return 'Sigue hablando debajo, pero suena a vecino.';
      }, 'Tapaste la radio con una manta. Siguió hablando debajo.'),
    ], encargo: Encargo('Esperarlos con los ojos abiertos', 'Que haya cinco minions en la guardia', (a) => a.cuantos(Oficio.guardia) / 5)),
    Capitulo('La lista', (_) => 'La radio ha leído nombres, despacio, como quien pasa lista en clase. Solo eran tres. Dos no los conoce nadie. El tercero es {b}.', [
      Decision('Decírselo a {b}', 'Tiene derecho. Aprenderá a defenderse, y no dormirá', (a) {
        final b = a._prota('b');
        b.mana[Oficio.guardia] = min(1.8, b.sabe(Oficio.guardia) + .5);
        a
          .._siente('b', 'Le dijiste la verdad cuando era difícil', apoyo: 14, animo: -4, miedo: 22)
          .._apunta('verdad');
        return '«Pues que me pille ocupado con otra cosa.» {b} pide un arma y que alguien le enseñe.';
      }, 'La radio leyó el nombre de {b} en una lista, y se lo dijiste.'),
      Decision('Esconder a {b} cuatro días', 'No trabajará, y nadie podrá tocarle', (a) {
        a._prota('b')
          ..preso = 4
          ..destino = null;
        a
          .._siente('b', 'Le escondiste sin decirle por qué', apoyo: -5)
          .._apunta('secreto');
        return '{b} pregunta qué ha hecho. Le dices que nada. Es lo peor que le podías decir.';
      }, 'La radio leyó el nombre de {b}, y le escondiste sin decir por qué.'),
      Decision('Callártelo', 'Nadie se asusta. Cargas tú con ello', (a) {
        a._apunta('secreto');
        return 'Desde hoy cuentas a {b} dos veces en cada recuento.';
      }, 'La radio leyó el nombre de {b}, y te lo callaste.'),
    ], encargo: Encargo('Que no pase lo de la lista', 'Que {b} siga aquí dentro de cuatro días', (a) => a.todos.any((p) => p.id == a.pistas['b']) ? (a.dia - (a.marcas['trama_desde'] ?? a.dia)) / 4 : 0)),
    Capitulo('A las tres de la mañana', (a) => '{a} se ha quedado en vela para pillar a quien emite. Te ha seguido por la nieve hasta el almacén. Allí, de pie, con los ojos cerrados y otra radio en la mano, estabas tú. Hablabas en sueños. ${a._pista('escucha') > 1 ? 'Todo lo que la voz acertó' : 'Todo lo que la voz decía'} lo habías visto tú de día, y no habías querido mirarlo.', [
      Decision('Contarlo, con la cara roja', 'Se van a reír. Y se fiarán más de ti', (a) {
        a
          .._todos('Contaste que la voz de la radio eras tú', apoyo: 7, animo: 6, miedo: -10)
          .._apunta('verdad');
        for (final p in a.gente) {
          p.palabra.oye(Creencia(1, 1), .3);
        }
        return 'Se ríen hasta las gallinas. Luego alguien pregunta: «¿Y mañana qué tiempo hace?».';
      }, 'La voz eras tú, hablando en sueños. Lo contaste, y se rieron contigo.'),
      Decision('Seguir emitiendo', 'Todas las hordas traen un 12 % menos. Solo lo sabréis {a} y tú', (a) {
        a
          .._apunta('siempre', 12)
          .._apunta('secreto')
          .._siente('a', 'Guarda un secreto contigo', apoyo: 10, animo: 3);
        return '{a} te pone una bufanda por las noches, para que no se te enfríe la garganta.';
      }, 'La voz eras tú, hablando en sueños. {a} guardó el secreto y seguiste emitiendo.'),
      Decision('Que {a} te ate a la cama', 'Dormirás de un tirón. Se acabaron los avisos', (a) {
        a
          ..yo.salud = 100
          .._siente('a', 'Confiaste en sus nudos', apoyo: 8)
          .._todos('Dejaste de pasearte por las noches', animo: 3);
        return 'Los nudos son excelentes. El desayuno se retrasa una hora.';
      }, 'La voz eras tú, hablando en sueños. Pediste que te ataran a la cama.'),
    ], prudente: 1, encargo: Encargo('Un sitio alto para la voz', 'Levantad la torre, o juntad 70 de madera', (a) => a.hay(Edificio.torre) ? 1 : a.maderaVista / 70)),
    Capitulo('Lo que dijiste anoche', (_) => '{a} lo ha apuntado todo, hasta la tos: «La última viene entera. El muro, no. Y hay más gente escuchando». Subrayado dos veces: gente.', [
      Decision('Reforzar el muro hoy mismo', 'Cuesta 30 de madera. Queda como nuevo, y quince tramos, dobles', (a) {
        if (!a._paga('madera', 30)) {
          a._apunta('menos', 10);
          return 'No hay madera para tanto. Ponéis lo que hay y rezáis lo que falta.';
        }
        var n = 15;
        for (final t in a.muro) {
          t.vida = 1;
          if (t.nivel == 1 && n-- > 0) t.nivel = 2;
        }
        return 'Trabajáis hasta de noche. El muro cruje menos que tú.';
      }, 'Dijiste en sueños que el muro no aguantaría, y lo reforzasteis.'),
      Decision('Contestar a quien escucha', 'Llegarán dos minions. Y la próxima horda, con un 15 % más', (a) {
        final n = a._llegan(2, 'Te oyó por la radio y echó a andar');
        a
          .._apunta('menos', -15)
          .._apunta('oyen');
        return n == 0 ? 'Contestan, pero no tenéis sitio. Se quedan donde están.' : 'Al amanecer hay ${n == 1 ? 'alguien' : 'dos personas'} en la puerta con una radio igual.';
      }, 'Contestaste a quien escuchaba tu radio.'),
      Decision('Quemar las notas', 'Menos miedo para todo el mundo', (a) {
        a._todos('Quemaste las notas delante del fuego', animo: 5, miedo: -20);
        return '{a} las quema de una en una. La de la tos se la guarda.';
      }, 'Quemaste lo que decías en sueños, por no asustar a nadie.'),
    ], encargo: _aguantar),
    Capitulo('Fuera de emisión', (a) => 'Son las tres. La aldea entera está despierta alrededor de la radio. Por primera vez te toca hablar con los ojos abiertos. ${a._pista('verdad') > 1 ? 'Nadie se ríe. Te han guardado el sitio más cerca del fuego.' : 'Alguien pregunta por qué hay dos radios. {a} mira al suelo.'}', [
      Decision('Dar el parte para quien lo oiga', 'Vendrán quienes puedan andar', (a) {
        final n = a._llegan(a._pista('verdad') > 1 ? 4 : 2, 'Oyó tu parte de las tres');
        a._todos('Diste el parte con los ojos abiertos', apoyo: 7, animo: 5);
        return n == 0 ? 'No cabe nadie más, así que les das el tiempo y buenas noches.' : '«Hace frío. Hay sopa. Es por aquí.» ${n == 1 ? 'Llega una persona' : 'Llegan $n personas'} antes de que se apague.';
      }, 'Diste el parte con los ojos abiertos: «Hace frío. Hay sopa. Es por aquí».'),
      Decision('Darle el micrófono a {a}', 'Todas las hordas, un 15 % menos. Y la voz de la aldea ya no será la tuya', (a) {
        a
          .._apunta('siempre', 15)
          .._siente('a', 'Le diste la voz de la aldea', apoyo: 20, animo: 14)
          .._todos('Las noches tienen otra voz', animo: 6);
        return '{a} carraspea. «Buenas noches a quien quede.» Lo hace mejor que tú, y despierta a menos gente.';
      }, 'Le diste el micrófono a {a}. Desde entonces duermes del tirón.'),
      Decision('Apagarla', 'Silencio. Sube el ánimo y se va el miedo', (a) {
        a._todos('La noche que apagasteis la radio', animo: 14, miedo: -35);
        return 'Clic. Se oye el lago, el viento, a alguien que ronca. Todo cosas de aquí.';
      }, 'Apagaste la radio. Se oyó el lago, y nadie echó nada de menos.'),
    ]),
  ],
  // ---------------------------------------------------------------- A quien no muerden
  Trama.intocable: [
    Capitulo('Con permiso', (_) => 'Anoche {uno} se cruzó con {a} al otro lado del muro. Se paró, olió y se apartó para dejarle pasar. Con educación, dice {a}. Luego siguió intentando comerse la puerta.', [
      Decision('Guardar el secreto', 'Lo sabréis dos. {a} te lo agradece', (a) {
        a
          .._apunta('secreto')
          .._siente('a', 'Le guardaste el secreto', apoyo: 14, animo: 4);
        return '«Mejor así», dice {a}. «Que luego me piden favores.»';
      }, 'Supiste que a {a} no le muerden, y lo guardaste.'),
      Decision('Probarlo, con cuerda', 'Se aprende mucho. A {a} no le hará gracia', (a) {
        a
          ..saber += 12
          .._apunta('prueba')
          .._siente('a', 'Le usaste de cebo, con cuerda', apoyo: -10, miedo: 14);
        return 'Funciona. Tres veces. A la cuarta, {a} dice que la cuerda te la ates tú.';
      }, 'Ataste a {a} a una cuerda para ver si le mordían. No le mordieron.'),
      Decision('Que lo sepa todo el mundo', 'Sube el ánimo. {a} no volverá a cenar a solas', (a) {
        a
          .._apunta('verdad')
          .._todos('Se supo lo de aquella noche en el muro', animo: 5, apoyo: 2)
          .._siente('a', 'Le miran como si brillara', animo: -4);
        return 'Media aldea quiere tocarle el hombro. Da suerte, dicen. Desde hoy.';
      }, 'Contaste que a {a} no le muerden. Desde entonces, le tocan el hombro.'),
    ], encargo: Encargo('Mirar bien a {a}', 'Juntad 8 medicinas, por si acaso', (a) => a.medicina / 8)),
    Capitulo('Como patos', (_) => '{a} salió anoche a por leña y le seguían nueve, en fila. Si {a} se paraba, se paraban. Cuando estornudó, se asustaron.', [
      Decision('Que se los lleve lejos', 'La próxima horda trae un 35 % menos. {a} volverá con frío y heridas', (a) {
        a
          .._apunta('menos', 35)
          .._apunta('uso')
          .._siente('a', 'Se llevó a nueve de paseo por el bosque', salud: -30, animo: -3, apoyo: -2);
        return '{a} vuelve al amanecer, sin guantes. «Los he dejado contando árboles.»';
      }, '{a} se llevó a los que le seguían a contar árboles.'),
      Decision('Quitarles lo que lleven', '7 de hierro. {a} se arriesga un poco', (a) {
        a
          ..hierro += 7
          .._apunta('uso')
          .._siente('a', 'Les vació los bolsillos en fila', salud: -14, animo: 2);
        return 'Hebillas, llaves, un reloj parado. Ninguno protesta. Uno da las gracias, o eructa.';
      }, '{a} les vació los bolsillos, uno por uno y en fila.'),
      Decision('Que no salga más de noche', 'Nadie corre peligro', (a) {
        a._siente('a', 'Le prohibiste salir de noche por su bien', apoyo: 3, animo: -2);
        a._todos('Cuidaste de {a}'.replaceAll('{a}', a._prota('a').nombre), apoyo: 3);
        return 'Los nueve esperan junto a la puerta hasta que sale el sol. Luego se van, arrastrando los pies.';
      }, 'No dejaste que {a} volviera a salir de noche.'),
    ], prudente: 2, encargo: Encargo('Que {a} coja fuerzas', 'Con salud de sobra y una cama', (a) {
      final p = a.gente.where((p) => p.id == a.pistas['a']).firstOrNull;
      return p == null ? 0 : (p.salud / 95).clamp(0, 1) * (p.techo ? 1 : .6);
    })),
    Capitulo('Un préstamo', (a) {
      a.pistas['v'] = max(0, a.vecinas.indexWhere((v) => !v.caida));
      a.vecinas[a.pistas['v']!].conocida = true;
      return '{jefe}, de {v}, se ha enterado. Trae un trineo con 40 raciones y 6 medicinas, y un lazo. Solo pide a {a}, en préstamo, hasta que pase lo peor. Ha dicho «en préstamo» tres veces.';
    }, [
      Decision('Negarte', 'La aldea lo agradece. Puede que vengan a por {a}', (a) {
        final v = a.vecinas[a.pistas['v']!];
        v.trato = max(-100, v.trato - 30);
        a
          .._todos('No vendiste a nadie', apoyo: 7, animo: 3)
          .._siente('a', 'No le vendiste', apoyo: 16, animo: 8);
        if (!v.caida && a._pasa(.4)) {
          a.marcas['asalto_de'] = a.pistas['v']!;
          return '{jefe} recoge el lazo despacio. Esta noche habrá que vigilar.';
        }
        return '{jefe} recoge el lazo. «Era de regalo», dice, y se lo lleva.';
      }, 'Te ofrecieron un trineo lleno por {a}. Dijiste que no.'),
      Decision('Aceptar', '40 raciones y 6 medicinas. {a} estará fuera semanas, y nadie lo olvidará', (a) {
        final p = a._prota('a');
        a
          ..comida += 40
          ..medicina += 6
          .._apunta('vendido');
        a.vecinas[a.pistas['v']!].trato = min(100, a.vecinas[a.pistas['v']!].trato + 30);
        recuerdaVenta(Persona q) => a.recuerda(q, 'Prestaste a ${p.nombre} por un trineo de comida', apoyo: q.con(p.id) > 40 ? -18 : -5, animo: -4);
        a.adultos.where((q) => q != p).toList().forEach(recuerdaVenta);
        a.recuerda(p, 'Le prestaste como si fuera una pala', apoyo: -22, animo: -12);
        if (a.gente.remove(p)) a.expediciones.add(Expedicion(-1, a.pistas['v']!, Mision.alianza, Viaje.pie, a.dia, a.dia, max(a.dia + 2, a.inicio + 37), [p])..llegado = true);
        return '{a} se sube al trineo sin mirar atrás. El lazo se lo pone {jefe}.';
      }, 'Prestaste a {a} por 40 raciones y 6 medicinas.'),
      Decision('Que decida {a}', 'Si te aprecia, se queda. Si no, se va', (a) {
        final p = a._prota('a');
        a._apunta('verdad');
        if (p.apoyo > 42) {
          a
            .._siente('a', 'Le dejaste elegir delante de todo el mundo', apoyo: 15, animo: 8)
            .._todos('Dejaste que {a} decidiera'.replaceAll('{a}', p.nombre), apoyo: 5);
          return '{a} mira el trineo, te mira a ti y se come una de las raciones. «Me quedo. Esto, de recuerdo.»';
        }
        a
          ..comida += 20
          .._marcha(p, 'Vio marchar a ${p.nombre} en un trineo');
        return 'Se va. Deja la mitad del trineo en la puerta, para que no se diga.';
      }, 'Dejaste que {a} decidiera entre un trineo lleno y vosotros.'),
    ], encargo: Encargo('Que nadie se lo piense dos veces', 'Cinco minions en la guardia', (a) => a.cuantos(Oficio.guardia) / 5)),
    Capitulo('Por qué no le muerden', (a) => '${a._pista('vendido') > 0 ? 'Llega una carta de {a}, sin sello.' : '{a} te ha llevado al muro a medianoche.'} ${a.plaga == Plaga.bichos ? '«El grande nació en mi sótano. Cabía en una caja de zapatos. Le daba migas con leche.» Y luego: «No me muerden porque me conocen». Los ha criado {a}. A todos.' : '«Quien lleva el gorro torcido me vendía el pan. Quien cojea daba clase de música.» Y luego: «No me muerden porque me conocen». La horda es su pueblo. Lleva meses siguiendo a {a}, y {a} lleva meses andando delante.'}', [
      Decision('Que les hable', 'Todas las hordas traen un 15 % menos. A {a} le pesará', (a) {
        a
          .._apunta('siempre', 15)
          .._apunta('habla')
          .._siente('a', 'Les habló desde el muro, uno por uno', animo: -9, apoyo: 5);
        return 'Les habla dos horas, por sus nombres. Al irse, uno saluda con la mano. Le falta, pero saluda.';
      }, '{a} sabía por qué no le mordían: eran los suyos. Les habló desde el muro.'),
      Decision('Contárselo a la aldea', 'Habrá miedo, y habrá quien lo entienda', (a) {
        a._apunta('verdad');
        for (final p in a.adultos) {
          a.recuerda(p, 'Supo quiénes son los de fuera', apoyo: p.es(Rasgo.miedoso) || p.es(Rasgo.rencoroso) ? -5 : 5, animo: -2);
        }
        a.saber += 8;
        return 'Esa noche la guardia apunta igual. Pero pide perdón antes.';
      }, '{a} sabía por qué no le mordían: eran los suyos. Lo contaste.'),
      Decision('Hacer como que no lo sabes', 'Nadie sufre. Nadie, menos {a}', (a) {
        a
          .._apunta('secreto')
          .._siente('a', 'Te lo contó y cambiaste de tema', apoyo: -9, animo: -7);
        return 'Hablas del tiempo. {a} también. Hace frío, coincidís.';
      }, '{a} te contó que los de fuera eran los suyos, y cambiaste de tema.'),
    ], encargo: Encargo('Una despedida como se debe', 'Tened 60 raciones en el almacén', (a) => a.comidaVista / 60)),
    Capitulo('Esperan sentados', (_) => 'Hay treinta {varios} en la nieve, al otro lado. No atacan. Miran hacia la ventana de {a}. Llevan así desde ayer, y han dejado sitio en medio.', [
      Decision('Darles de cenar', 'Cuesta 20 raciones. Todas las hordas, un 12 % menos', (a) {
        if (!a._paga('comida', 20)) {
          a._apunta('menos', 10);
          return 'No hay veinte raciones. Les sacáis sopa aguada, y no se quejan.';
        }
        a
          .._apunta('siempre', 12)
          .._siente('a', 'Diste de cenar a los suyos', apoyo: 16, animo: 8);
        return 'Comen despacio y dejan los cuencos apilados. Alguien les enseñó modales.';
      }, 'Diste de cenar a quienes esperaban sentados en la nieve.'),
      Decision('Salir, sin armas', 'La próxima horda, un 45 % menos. Volverás con heridas', (a) {
        a.yo.salud = max(20, a.yo.salud - 35);
        a
          .._apunta('menos', 45)
          .._siente('a', 'Saliste a su lado, sin armas', apoyo: 22, animo: 10);
        return 'Te sientas en el hueco. Huelen a tierra. Uno te pone la mano en el hombro, y casi sales de allí con el brazo entero.';
      }, 'Saliste sin armas a sentarte con {a} y con los suyos.'),
      Decision('Prenderles fuego', 'Cuesta 10 de madera. La próxima horda, casi nada. {a} lo verá', (a) {
        a._paga('madera', 10);
        a
          ..bajas += 20
          .._apunta('menos', 60)
          .._apunta('cruel')
          .._todos('El fuego de aquella noche', miedo: -10, animo: -4)
          .._siente('a', 'Quemaste a los suyos mientras miraba', apoyo: -45, animo: -30);
        return 'No corren. Eso es lo peor. {a} se queda en la ventana hasta el final.';
      }, 'Prendiste fuego a quienes esperaban sentados. {a} lo vio todo.'),
    ], encargo: _aguantar),
    Capitulo('Alguien delante', (a) {
      // Quien estaba en préstamo vuelve hoy.
      for (final e in [...a.expediciones]) {
        if (e.aldea == a.pistas['v'] && e.gente.length == 1 && e.gente.first.id == a.pistas['a']) a._regresa(e);
      }
      return '${a._pista('vendido') > 0 ? '{a} ha vuelto de {v} a pie, con todos detrás. ' : ''}{a} dice que hay un sitio, cruzando el hielo, donde nadie volverá a encontrarlos. Que le siguen. Que alguien tiene que ir delante. ${a._pista('cruel') > 0 ? 'No te lo pide. Te lo dice.' : 'Te lo dice mientras te plancha el abrigo, para no mirarte.'}';
    }, [
      Decision('Ir a medias', 'Tú, {a} y la mitad de ellos. Todas las hordas, un 22 % menos', (a) {
        a.yo.salud = max(25, a.yo.salud - 30);
        a
          .._apunta('siempre', 22)
          .._siente('a', 'Fuiste a su lado hasta la mitad del hielo', apoyo: 22, animo: 14, salud: -20)
          .._todos('Volvisteis los dos', animo: 6, apoyo: 5);
        return 'A mitad del hielo, {a} les señala el camino. Los de delante siguen. Uno se vuelve y levanta el gorro. Volvéis a casa sin hablar, y es de los mejores paseos de tu vida.';
      }, 'Cruzaste medio lago helado con {a}. Los suyos siguieron solos.'),
      Decision('Dejar que vaya', 'No volverá. Casi ninguna horda, tampoco', (a) {
        final p = a._prota('a');
        a
          .._apunta('siempre', 45)
          .._marcha(p, '${p.nombre} se fue cruzando el hielo')
          .._todos('${p.nombre} se los llevó lejos', apoyo: 4, animo: -4, miedo: -20);
        return 'Se va de madrugada, con su gorro y tu bufanda. Detrás, en fila, todo su pueblo. Como patos.';
      }, '{a} cruzó el hielo con los suyos detrás, en fila. Como patos.'),
      Decision('Que se quede', 'Es de los vuestros, y sabrá defenderos como nadie', (a) {
        final p = a._prota('a');
        p.mana[Oficio.guardia] = 1.8;
        a
          .._siente('a', 'Le pediste que se quedara', apoyo: 18, animo: 16)
          .._todos('${p.nombre} se quedó', animo: 9, apoyo: 6);
        return '«¿Aquí?», pregunta. «Aquí.» Deshace el petate y cuelga la bufanda en su clavo. Fuera, alguien aúlla sin mucha fe.';
      }, 'Le pediste a {a} que se quedara, y colgó la bufanda en su clavo.'),
    ]),
  ],
  // ---------------------------------------------------------------- Quien mandaba antes
  Trama.anterior: [
    Capitulo('Página uno', (_) => 'Cavando el hoyo de un poste, {a} ha encontrado una silla enterrada. Debajo había un cuaderno: «Normas de la aldea. Uno: no fiarse de quien venga después». Aquí mandaba alguien antes que tú.', [
      Decision('Leerlo a solas', 'Se aprende mucho', (a) {
        a
          ..saber += 11
          .._apunta('secreto');
        return 'Buena letra, malas ideas. Salvo tres, que apuntas como si fueran tuyas.';
      }, 'Encontraste el cuaderno de quien mandaba antes, y lo leíste a solas.'),
      Decision('Leerlo en voz alta', 'Se aprende algo y se fían de ti. Algo de miedo', (a) {
        a
          ..saber += 5
          .._apunta('verdad')
          .._todos('Leíste el cuaderno delante del fuego', apoyo: 5, animo: 2, miedo: 5);
        return 'La norma doce prohíbe silbar. Desde esa noche, silba todo el mundo.';
      }, 'Encontraste el cuaderno de quien mandaba antes, y lo leíste en voz alta.'),
      Decision('Encender el fuego con él', 'Sube el ánimo. Lo que dijera, ya no lo dice', (a) {
        a
          ..madera += 3
          .._apunta('quemado')
          .._todos('El cuaderno ardió de maravilla', animo: 5);
        return 'Arde de maravilla. En el humo parece que alguien se aclara la garganta.';
      }, 'Encontraste el cuaderno de quien mandaba antes, y lo echaste al fuego.'),
    ], encargo: Encargo('Ver qué más hay debajo', 'Sacad 12 de piedra', (a) => a.piedra / 12)),
    Capitulo('Tres golpes y uno', (a) => 'Anoche algo se paró delante de la puerta y llamó: tres golpes y uno. ${a._pista('quemado') > 0 ? 'Quizá el cuaderno lo explicaba. Ya no lo sabréis.' : 'Es la contraseña de la página nueve.'} Entre {varios} hay alguien con gorra, y la lleva muy bien puesta.', [
      Decision('Contestar: tres y uno', 'La próxima horda, un 25 % menos: sabréis por dónde viene', (a) {
        a
          .._apunta('menos', 25)
          .._apunta('habla');
        return 'Silencio. Luego, un golpe suelto. En la página nueve pone que eso significa «vale».';
      }, 'Alguien llamó a la puerta, tres golpes y uno, y contestaste igual.'),
      Decision('Contestar con una piedra', 'La gente se crece. Quien lleva la gorra, también', (a) {
        a
          .._apunta('enfado')
          .._apunta('menos', -10)
          .._todos('Le diste a la gorra a la primera', animo: 7, apoyo: 4, miedo: -8);
        return 'Le vuelas la gorra. La recoge, la sacude y se la vuelve a poner. Eso da más miedo que un grito.';
      }, 'Alguien llamó a la puerta, y le volaste la gorra de una pedrada.'),
      Decision('Hacer como que no hay nadie', 'Nada cambia', (a) {
        a._todos('Aguantasteis la risa a oscuras', animo: 2);
        return 'Apagáis las luces. Diecinueve personas aguantando la respiración hacen bastante ruido.';
      }, 'Alguien llamó a la puerta, y os hicisteis los ausentes.'),
    ], encargo: Encargo('Que el muro no tenga ni una grieta', 'El muro, al 90 %', (a) => a._muroSano / .9)),
    Capitulo('Se sabe el muro de memoria', (_) => 'Van siempre al tramo más flojo. Alguien se lo cuenta. {a} ha seguido las huellas: cada noche, {b} deja un plato de sopa al otro lado. «Me enseñó a leer», dice {b}. «No iba a dejar que cenara frío.»', [
      Decision('Perdonar a {b}', 'Te lo agradecerá. Quien valora el orden, no', (a) {
        a
          .._apunta('perdon')
          .._siente('b', 'Entendiste lo de la sopa', apoyo: 22, animo: 8)
          .._opinan((p) => p.orden > .62, 'Perdonaste lo de la sopa', -4);
        return '«¿Puedo seguir?», pregunta {b}. Le dices que con menos sal.';
      }, '{b} daba de cenar a quien mandaba antes, y lo perdonaste.'),
      Decision('Cambiar la receta', 'Cuesta 8 de madera. {b} dirá un tramo falso: la próxima horda, un 40 % menos', (a) {
        a._paga('madera', 8);
        a
          .._apunta('menos', 40)
          .._apunta('engano')
          .._siente('b', 'Le hiciste mentir a quien le enseñó a leer', apoyo: -9, animo: -8);
        return '{b} escribe la nota con buena letra. Es la letra que le enseñaron.';
      }, 'Hiciste que {b} mintiera a quien mandaba antes.'),
      Decision('Encerrar a {b}', 'Tres días. La próxima horda, un 15 % menos', (a) {
        a._apunta('menos', 15);
        a._encierra(a._prota('b'));
        return 'Se acabó la sopa. Esa noche, al otro lado del muro, alguien espera con una cuchara.';
      }, '{b} daba de cenar a quien mandaba antes, y lo encerraste.'),
    ], encargo: Encargo('Que no falten ojos', 'Cinco minions en la guardia', (a) => a.cuantos(Oficio.guardia) / 5)),
    Capitulo('El acta', (a) => '${a._pista('quemado') > 0 ? 'Del cuaderno se salvó una hoja.' : 'La última página del cuaderno no es una norma.'} Es un acta. Quien mandaba no perdió la aldea: le echaron, en enero, por catorce votos a tres. Por dar mantas «a quien no las había ganado». Entre las firmas hay una que conoces: {a}. Por eso sabía dónde cavar.', [
      Decision('Preguntarle a solas', 'Te contará lo que sabe', (a) {
        a
          ..saber += 7
          .._apunta('secreto')
          .._siente('a', 'Te contó lo de aquella votación', apoyo: 14, animo: 5);
        return '«Voté que sí. Levanté esta mano. Llevo todo el invierno trabajando con la otra.»';
      }, '{a} votó para echar a quien mandaba antes. Te lo contó a solas.'),
      Decision('Preguntarle delante de todo el mundo', 'La aldea lo agradece. {a}, no', (a) {
        a
          .._apunta('verdad')
          .._todos('En la plaza se habló de aquella votación', apoyo: 6)
          .._siente('a', 'Le sacaste los colores en la plaza', apoyo: -16, animo: -14);
        return '{a} lo cuenta entero, sin adornos. Cuando acaba, alguien le pone una manta.';
      }, '{a} votó para echar a quien mandaba antes. Lo contó en la plaza.'),
      Decision('Arrancar la hoja', 'No lo sabrá nadie más', (a) {
        a
          .._apunta('secreto', 2)
          .._siente('a', 'Vio que faltaba la hoja, y no dijiste nada', apoyo: 9);
        return 'Te la comes. Era la única manera segura. Sabe a enero.';
      }, 'Leíste el acta en la que echaron a quien mandaba antes, y te la comiste.'),
    ], encargo: Encargo('Que aquí no falte una manta', 'Que nadie duerma al raso', (a) => a.gente.isEmpty ? 0 : 1 - a.alRaso.length / a.gente.length)),
    Capitulo('Una silla en la nieve', (_) => 'Ha dejado su silla delante de la puerta y se ha sentado enfrente, en el suelo. Detrás esperan {varios}, en silencio. Parece que pide turno.', [
      Decision('Sacarle una manta', 'Cuesta 10 raciones y 6 de madera, en especias y leña. Todas las hordas, un 12 % menos', (a) {
        a
          .._paga('comida', 10)
          .._paga('madera', 6)
          .._apunta('siempre', 12)
          .._apunta('manta')
          .._opinan((p) => p.igualdad > .5, 'Le sacaste una manta a quien no se la había ganado', 7);
        return 'La mira un rato largo. Se la echa por los hombros. Luego la dobla, y la deja en la silla.';
      }, 'Le sacaste una manta a quien echaron por dar mantas.'),
      Decision('Sentarte', 'Si antes le trataste bien, irá bien. Si no, dolerá', (a) {
        if (a._pista('habla') + a._pista('perdon') > a._pista('enfado') + a._pista('engano')) {
          a
            .._apunta('siempre', 20)
            .._apunta('hablado');
          return 'No habla. Saca dos cuencos. Coméis sopa fría, y a la tercera cucharada te pasa la sal.';
        }
        a.yo.salud = max(15, a.yo.salud - 50);
        a._apunta('menos', 20);
        return 'Se levanta, te coge de la solapa y te sienta en la nieve. La silla es suya. Mensaje entendido.';
      }, 'Te sentaste en la silla de quien mandaba antes.'),
      Decision('Poner una trampa bajo la silla', 'Cuesta 14 de madera. La próxima horda, un 50 % menos', (a) {
        if (!a._paga('madera', 14)) return 'No hay madera ni para la trampa. La silla sigue ahí.';
        a
          .._apunta('menos', 50)
          .._apunta('enfado')
          .._todos('La silla saltó por los aires', miedo: -8, animo: 3);
        return 'Salta por los aires, con la silla y con ocho de los suyos. La gorra cae de pie.';
      }, 'Pusiste una trampa bajo la silla de quien mandaba antes.'),
    ], encargo: _aguantar),
    Capitulo('Se vota otra vez', (a) => 'Hay asamblea. Un solo punto: qué hacer con quien mandaba antes. Está en la puerta, con la gorra en la mano. {a} levanta la mano antes de que acabes de leer. ${a._pista('manta') > 0 ? 'Alguien ha sacado la manta doblada y la ha puesto en la mesa.' : 'Es la misma mano de la otra vez.'}', [
      Decision('Votar que vuelva', 'Todas las hordas, un 35 % menos: se quedan sin cabeza', (a) {
        a
          .._apunta('siempre', 35)
          .._todos('Votasteis que volviera', animo: 9, apoyo: 6, miedo: -15);
        a.tumbas.add(a.terreno.tumba(a.tumbas.length));
        return 'Catorce a tres, pero al revés. Entra, se sienta junto al fuego y deja de respirar lo poco que respiraba. Con cara de haber ganado.';
      }, 'Votasteis que volviera. Entró, se sentó junto al fuego y por fin descansó.'),
      Decision('Pedirle la gorra', 'Todas las hordas, un 28 % menos. Y te mirarán de otra manera', (a) {
        a
          .._apunta('siempre', 28)
          .._todos('Te pusiste la gorra', miedo: 18, apoyo: -4);
        return 'Te la da. Te la pones. Fuera, todos se cuadran. Dentro, también. No sabes si alegrarte.';
      }, 'Te pusiste la gorra de quien mandaba antes. Te queda un poco grande.'),
      Decision('Votar que no, otra vez', 'La aldea cierra filas. Volverán con más ganas', (a) {
        a
          ..hierro += 6
          .._apunta('siempre', -12)
          .._todos('Dijisteis que no, juntos', animo: 6, apoyo: 9);
        return 'Asiente, como si ya lo supiera. Se pone la gorra. «Hasta enero», parece que dice.';
      }, 'Votasteis que no, por segunda vez. «Hasta enero», pareció que decía.'),
    ]),
  ],
  // ---------------------------------------------------------------- El lago se vacía
  Trama.lago: [
    Capitulo('Un palmo menos', (_) => '{a} clava cada mañana un palo en la orilla del lago. Cada mañana hay que clavarlo un palmo más adentro. El lago se vacía, y nadie ha visto por dónde.', [
      Decision('Medirlo bien', 'Se aprende mucho', (a) {
        a.saber += 11;
        return 'Un palmo exacto cada noche, a la misma hora. Los desagües no tienen reloj.';
      }, 'El lago bajaba un palmo cada noche, y lo mediste.'),
      Decision('Pescar lo que quede, ya', '28 raciones hoy', (a) {
        a
          ..comida += 28
          .._apunta('prisa');
        return 'Sacáis peces, dos botas y una placa que pone «Calle del Lago».';
      }, 'El lago bajaba un palmo cada noche, y pescaste lo que quedaba.'),
      Decision('No contarlo', 'Nadie se preocupa. De momento', (a) {
        a
          .._apunta('secreto')
          .._siente('a', 'Le pediste que no dijera nada del lago', apoyo: -3);
        return '{a} sigue moviendo el palo, ahora de noche y de puntillas.';
      }, 'El lago bajaba un palmo cada noche, y te lo callaste.'),
    ], encargo: Encargo('Comida, por si falla la pesca', 'Tened comida para cuatro días', (a) => a.comidaVista / max(1, a.gastoComida * 4))),
    Capitulo('Una farola', (_) => 'En mitad del lago ha asomado una farola. Debajo hay una calle, con su acera y su buzón. La farola está encendida.', [
      Decision('Abrir el buzón', 'Sube el ánimo y se aprende algo', (a) {
        a
          ..saber += 5
          .._apunta('carta')
          .._todos('La carta del buzón del lago', animo: 6);
        return 'Hay una carta «a quien ande por arriba»: «Rogamos bajen el volumen. Gracias».';
      }, 'Abriste un buzón en el fondo del lago. Pedían que bajarais el volumen.'),
      Decision('Mandar a {a} a la calle', '8 de hierro. Puede haber un resbalón', (a) {
        final mal = a._pasa(.35);
        a
          ..hierro += 8
          .._siente('a', 'Paseó por una calle debajo del lago', animo: 5, salud: mal ? -35 : 0);
        return mal ? '{a} vuelve con chatarra y con un tobillo del revés. El paso de cebra resbala.' : '{a} vuelve con chatarra y un folleto de una zapatería.';
      }, '{a} paseó por una calle debajo del lago.'),
      Decision('Prohibir acercarse', 'Quien valora el orden lo agradece', (a) {
        a
          .._opinan((p) => p.orden > .5, 'Prohibiste acercarse al lago', 5)
          .._opinan((p) => p.libertad > .6, 'Prohibiste acercarse al lago', -4);
        return 'Pones un cartel. Esa noche alguien le añade: «Salvo peces».';
      }, 'Apareció una farola encendida en el fondo del lago, y prohibiste acercarse.'),
    ], encargo: Encargo('Una escalera larga', 'Tened 50 de madera en el almacén', (a) => a.maderaVista / 50)),
    Capitulo('Toc, toc', (_) => '{b} jura que por la noche llaman desde abajo. Ha pegado la oreja al hielo y ha llamado también. Le han contestado, y con más ritmo.', [
      Decision('Contestar cada noche', 'Sube el ánimo. También el miedo', (a) {
        a
          .._apunta('amigos')
          .._todos('Las noches de llamar al hielo', animo: 5, miedo: 4);
        return 'A la tercera noche ya es una canción. {b} lleva la percusión.';
      }, '{b} oyó llamar debajo del hielo, y contestasteis.'),
      Decision('Doblar la guardia en la orilla', 'Menos miedo', (a) {
        a._todos('Hay guardia en la orilla', miedo: -12, apoyo: 2);
        return 'La guardia no ve nada. Pero mueve el pie, y con ritmo.';
      }, '{b} oyó llamar debajo del hielo, y pusiste guardia en la orilla.'),
      Decision('Picar hasta encontrarlos', '14 de piedra. El ruido atrae: la próxima horda, un 15 % más', (a) {
        a
          ..piedra += 14
          .._apunta('amigos', -1)
          .._apunta('menos', -15);
        return 'Picáis dos días. Abajo dejan de llamar. Eso es peor.';
      }, '{b} oyó llamar debajo del hielo, y fuiste a por los picos.'),
    ], encargo: Encargo('No hacer el ridículo si suben', 'Que nadie duerma al raso', (a) => a.gente.isEmpty ? 0 : 1 - a.alRaso.length / a.gente.length)),
    Capitulo('Quien vive abajo', (_) => 'Se ha abierto una tapa en la acera. Han salido dos personas con casco y una sartén, por si acaso. Viven en la mina de debajo desde hace once inviernos, y sacan el agua del lago porque se les cae encima. Llevan meses defendiéndose de los pasos de arriba. De vosotros. El ruido que hacen para espantaros es lo que atrae a {varios}.', [
      Decision('Invitarles a cenar', 'Cuesta 15 raciones. Harán menos ruido: todas las hordas, un 18 % menos', (a) {
        if (!a._paga('comida', 15)) {
          a._apunta('siempre', 8);
          return 'No hay quince raciones. Compartís lo que hay, y la sartén resulta útil.';
        }
        a
          .._apunta('siempre', 18)
          .._apunta('amigos', 2)
          .._todos('Cenasteis con quien vive debajo del lago', animo: 6, apoyo: 3);
        return 'Traen setas y un postre que nadie identifica. Queda claro que nadie era el monstruo de nadie.';
      }, 'Debajo del lago vivía gente que os tenía miedo. Les invitaste a cenar.'),
      Decision('Pedir cuentas', '12 de hierro por las molestias', (a) {
        a
          ..hierro += 12
          .._apunta('amigos', -1);
        return 'Pagan en hierro, sin discutir. Antes de bajar, uno dice: «Pues ustedes tampoco andan de puntillas».';
      }, 'Debajo del lago vivía gente que os tenía miedo. Les pediste cuentas.'),
      Decision('Clavar la tapa', 'Cuesta 10 de madera. Se acaba el ruido, y la charla', (a) {
        a._paga('madera', 10);
        a
          .._apunta('siempre', 8)
          .._apunta('amigos', -3)
          .._opinan((p) => p.igualdad > .5, 'Clavaste la tapa con gente debajo', -9);
        return 'Doce clavos. Al otro lado, nadie golpea. Se oye freír algo.';
      }, 'Debajo del lago vivía gente que os tenía miedo. Clavaste la tapa.'),
    ], encargo: Encargo('Tener algo que ofrecer', 'Juntad 55 raciones', (a) => a.comidaVista / 55)),
    Capitulo('Un trato en la escalera', (a) => 'Su mina se inunda y vuestro muro no es eterno. ${a._pista('amigos') > 0 ? 'Suben con planos, bizcocho y buena letra.' : 'Suben con planos y sin bizcocho.'} Proponen un túnel entre las dos casas: para esconder a quien no pelea cuando venga una horda.', [
      Decision('Cavar el túnel', 'Cuesta 20 de madera. Quien huye corre la tercera parte de peligro', (a) {
        if (!a._paga('madera', 20)) return 'No hay madera para apuntalarlo. Queda en un agujero con ambición.';
        a
          .._apunta('tunel')
          .._apunta('amigos')
          .._todos('El túnel', miedo: -12, apoyo: 4);
        return 'Os encontráis a mitad de camino, pala contra pala. Alguien hace la broma de pedir el pasaporte.';
      }, 'Cavasteis un túnel hasta la casa de abajo.'),
      Decision('Prestarles hierro para las bombas', 'Cuesta 6 de hierro. Os enseñan lo que saben', (a) {
        if (!a._paga('hierro', 6)) return 'No hay hierro que prestar. Lo entienden, y se llevan los planos.';
        a
          ..saber += 18
          .._apunta('amigos', 2);
        return 'A cambio, una tarde entera de lecciones. Lo de los tres pisos lo hacían ya sus abuelas.';
      }, 'Prestaste hierro para que no se ahogara la casa de abajo.'),
      Decision('Cada cual en su casa', 'Ni gastos ni líos', (a) {
        a._apunta('amigos', -1);
        return 'Enrollan los planos. «Pues nada, vecinos.» La palabra suena rara, y se queda flotando.';
      }, 'La casa de abajo te propuso un túnel, y dijiste que cada cual en la suya.'),
    ], encargo: _aguantar),
    Capitulo('Dos palancas', (a) => 'Quien manda abajo te enseña dos palancas. Una cierra el desagüe: el lago vuelve, y su casa se pierde. La otra lo abre del todo: se salvan, y os quedáis sin lago. «Nosotros no nos ponemos de acuerdo», dice. ${a._pista('amigos') > 1 ? '«Hemos votado que decidas tú. Quince a dos.»' : '«Y ya que está usted aquí.»'}', [
      Decision('Que suban, y cerrar', 'Vuelve el lago y llegan minions con casco. Más, si les trataste bien', (a) {
        final n = a._llegan(a._pista('amigos') > 1 ? 4 : 2, 'Subiste a su gente antes de cerrar el agua');
        a._todos('Subieron con cascos y sartenes', animo: 5, apoyo: 5);
        return n == 0 ? 'No cabe nadie más. Montan un campamento en la orilla, y saludan cada mañana.' : 'Suben $n con cascos, sartenes y una farola. La farola se queda en la plaza.';
      }, 'Subió la gente de abajo y el lago volvió. Trajeron la farola.'),
      Decision('Abrirlo del todo', '14 de hierro y todas las hordas, un 28 % menos. La pesca rendirá la mitad', (a) {
        a
          ..hierro += 14
          .._apunta('siempre', 28)
          .._apunta('seco')
          .._todos('Os quedasteis sin lago para que hubiera vecinos', apoyo: 3, animo: 2);
        return 'El lago se va con un ruido de bañera. Queda una calle con farolas, y por la noche hay luz en las ventanas.';
      }, 'Te quedaste sin lago. A cambio, de noche hay luz en las ventanas de abajo.'),
      Decision('Cerrar sin avisar', 'Lago lleno: la pesca rinde un 70 % más. Y un silencio', (a) {
        a
          .._apunta('lleno')
          .._todos('El lago volvió en una noche', animo: -8)
          .._opinan((p) => p.igualdad > .45, 'Cerraste el agua sin avisar a nadie', -12);
        return 'El agua sube en una noche. La farola tarda un poco más en apagarse.';
      }, 'Cerraste el desagüe sin avisar. La farola tardó un poco en apagarse.'),
    ]),
  ],
};
