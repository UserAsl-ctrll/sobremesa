part of 'aldea_reglas.dart';

/// Irte tú de expedición: quién manda mientras tanto, las noches en el camino y la vuelta a casa.
/// Lo que pasa al llegar está en `aldea_visita`; la gente de las otras aldeas, en `aldea_ajena`.

/// Mientras no estás. `hecho` es lo que se ha decidido sin ti: (día, qué).
class Ausencia {
  Ausencia(this.suplente, this.desde);
  int suplente;
  final int desde;
  List<(int, String)> hecho = [];
  Map<String, dynamic> aJson() => {'s': suplente, 'd': desde, 'h': [for (final (d, t) in hecho) [d, t]]};
  static Ausencia de(Map<String, dynamic> j) => Ausencia(j['s'] as int, j['d'] as int)..hecho = [for (final x in (j['h'] as List).cast<List<dynamic>>()) (x[0] as int, x[1] as String)];
}

/// Esto lo contestas tú aunque estés lejos: o es cosa del viaje, o es demasiado gordo.
const _soloTuyo = {'primavera', 'eleccion', 'congreso', 'fogata', 'recelo', 'despedida', 'vuelta'};

extension Salida on Aldea {
  bool get fuera => ausencia != null;
  Expedicion? get tuya => expediciones.where((e) => e.vas).firstOrNull;

  /// Quien puede quedarse al mando, de quien más te aprecia a quien menos.
  List<Persona> suplentes(Iterable<Persona> van) => [for (final p in adultos) if (!van.contains(p) && p.preso == 0 && !p.rebelde && p.edad > 17) p]..sort((a, b) => (b.carino + b.carisma * 20).compareTo(a.carino + a.carisma * 20));

  /// Alguien, esté donde esté: en casa, de viaje, contigo o en la aldea que visitas.
  Persona? quienSea(int id) => persona(id) ?? aqui(id) ?? [for (final e in expediciones) ...[...e.gente, ...e.caidos]].where((p) => p.id == id).firstOrNull;

  void _teVas(int suplente) {
    deja();
    yo.sitio = Punto(28.5, muroB - 1.6);
    for (final p in gente) {
      p.busca = 0;
    }
    ausencia = Ausencia(suplente, dia);
    if (persona(suplente) case final s?) {
      recuerda(s, 'Le dejaste al mando', apoyo: 7, animo: 4);
      _carino(s, 5);
    }
  }

  /// Quien manda ahora en casa. Si le pasa algo, alguien coge el sitio.
  Persona? get alMando {
    final a = ausencia;
    if (a == null) return null;
    final s = persona(a.suplente);
    if (s != null && s.preso == 0 && !s.rebelde) return s;
    final otra = suplentes(const []).firstOrNull;
    if (otra != null) {
      a
        ..suplente = otra.id
        ..hecho.add((dia, '${otra.nombre} se puso al mando'));
      cuenta('${otra.nombre} se pone al mando mientras no estás.', gordo: true);
    }
    return otra;
  }

  /// Lo que haría esa persona. No es lo que harías tú: decide según es.
  int _decideSola(Asunto a, Persona s) {
    final dura = s.orden > .6 || s.es(Rasgo.rencoroso) || s.es(Rasgo.grunon), buena = s.igualdad > .55 || s.es(Rasgo.generoso), n = a.opciones.length - 1;
    final i = switch (a.tipo) {
      'mordida' => medicina >= 2 ? 0 : dura ? 2 : 1,
      'forasteros' => comida < gastoComida * 2 ? 2 : buena ? 0 : 1,
      'protesta' || 'trama' => dura ? 0 : 1,
      'tributo' => s.es(Rasgo.miedoso) ? 0 : s.es(Rasgo.valiente) ? 2 : 1,
      'socorro' => comida > gastoComida * 3 ? 0 : 2,
      'trueque' || 'visita' || 'plan_fallo' => 0,
      'plan' => 1,
      _ => a.tipo.startsWith('camino_') ? (s.es(Rasgo.miedoso) ? n : 0) : dura ? min(2, n) : 0,
    };
    return i.clamp(0, n);
  }

  void _suple() {
    while (final_ == null && fuera && asuntos.isNotEmpty && !_soloTuyo.contains(asuntos.first.tipo) && !asuntos.first.tipo.startsWith('sitio_') && !asuntos.first.tipo.startsWith('ajena_')) {
      final s = alMando;
      if (s == null) return;
      final a = asuntos.first, i = _decideSola(a, s);
      ausencia!.hecho.add((dia, '${a.titulo}: «${a.opciones[i].$1}»'));
      responde(i);
    }
  }

  // ---------------------------------------------------------------- Noches en el camino

  List<Persona> get _corroDelCamino => ([...?tuya?.gente]..sort((a, b) => a.carino != b.carino ? a.carino.compareTo(b.carino) : a.id.compareTo(b.id))).take(3).toList();

  void _fogata() {
    final l = _corroDelCamino;
    // Una noche sí y otra no: contarlo todo cansa.
    if (l.isEmpty || asuntos.isNotEmpty || (dia - tuya!.sale).isOdd) return;
    asuntos.add(Asunto('fogata', 'Noche en el camino', '${const ['Un fuego pequeño y nieve hasta donde llega la luz.', 'Habéis encontrado un cobertizo con media pared. Es un lujo.', 'Se oye algo a lo lejos. Mejor hablar bajito.'][(dia + semilla) % 3]} ¿Con quién te sientas?', [
      for (final p in l) (p.nombre, lazo(p).nombre),
      ('Hacer la primera guardia', 'Quienes van contigo descansan mejor'),
    ], quien: l.first.id));
  }

  static const _junto = {
    Rasgo.valiente: '«La primera noche fuera también tuve miedo. No se lo digas a nadie.»', Rasgo.miedoso: '«Si oyes algo, me despiertas. Si no oyes nada, también.»', Rasgo.generoso: '«Toma mi manta. No tengo frío.» Tiembla.', //
    Rasgo.envidioso: '«En tu puesto yo lo haría igual. O mejor. Bueno, igual.»', Rasgo.trabajador: 'Remienda tus guantes mientras habla. No sabe estar sin hacer nada.', Rasgo.vago: '«¿Ves? Esto sí es vida. Tumbarse y mirar arriba.»', //
    Rasgo.leal: '«Allí donde vayas, avisa. Que me calzo.»', Rasgo.rebelde: '«Aquí fuera no manda nadie. Se respira distinto.»', Rasgo.rencoroso: '«Te voy a contar algo que no olvido.» Y resulta que es bueno.', //
    Rasgo.alegre: 'Canta bajito una canción malísima. Os la sabéis de memoria antes de dormir.', Rasgo.grunon: '«Menuda idea, venir.» Te guarda el trozo de pan más grande.', Rasgo.curioso: 'Os pasáis una hora poniendo nombre a las estrellas. Una se llama Sopa.',
  };

  String _pasaNoche(int i) {
    final l = _corroDelCamino;
    if (i >= l.length) {
      for (final p in l) {
        p.salud = min(100, p.salud + 14);
        _carino(p, 4);
        recuerda(p, 'Hiciste su guardia para que durmiera', apoyo: 4, animo: 3);
      }
      return 'No pasa nada en toda la noche. Amanece rosa, y solo lo ves tú.';
    }
    final p = l[i];
    _carino(p, 13);
    recuerda(p, 'Hablasteis hasta tarde junto al fuego, lejos de casa', apoyo: 5, animo: 6);
    return '${p.nombre}. ${_junto[p.rasgos.isEmpty ? Rasgo.leal : p.rasgos[(dia + p.id) % p.rasgos.length]]}';
  }

  // ---------------------------------------------------------------- La vuelta

  void _vuelves(Expedicion e) {
    final a = ausencia, s = alMando, traes = e.carga.values.fold(0.0, (n, x) => n + x);
    ausencia = null;
    yo
      ..sitio = Punto(28.5, muroB - 1.6)
      ..destino = null;
    if (e.malherido) {
      e.malherido = false;
      yo.caido = paso + 10 * pasosPorHora;
      cuenta('Llegas en el trineo, bajo tres mantas. Mañana estarás mejor.', gordo: true);
    }
    if (marcas.remove('lunes') != null) {
      bichos.add(Bicho(_ids++, Especie.perro, yo.sitio, manso: 100, dueno: -2, nombre: 'Lunes'));
    }
    if (marcas.remove('trae_cabra') != null) bichos.add(Bicho(_ids++, Especie.cabra, _enCorral(), manso: 100));
    for (final p in gente) {
      if (e.gente.contains(p)) continue;
      // Quien ha perdido a alguien mira si al menos le has traído.
      final suya = e.lloradas(p);
      if (suya != null) {
        final trae = marcas.containsKey('trae_${suya.id}');
        recuerda(p, trae ? 'Trajiste a ${suya.nombre} a casa' : 'Dejaste a ${suya.nombre} allí', apoyo: trae ? 7 : -9, animo: trae ? 4 : -4);
      } else if (traes > 15 || e.nuevas.isNotEmpty) {
        recuerda(p, 'Saliste en persona a por lo que hacía falta', apoyo: 6, animo: 4);
        if (!p.menor && p.id % 3 == 0) _globo(p, 'bien', 6);
      }
    }
    marcas.removeWhere((k, _) => k.startsWith('trae_'));
    if (a == null) return;
    // Quien no te tragaba ha tenido unos días para hablar mal de ti.
    if (s != null && s.carino < -10) _opinan((p) => p.con(s.id) > 10, '${s.nombre} habló de ti mientras no estabas', -4);
    final n = dia - a.desde, gordas = [for (final (d, t, g) in cronica) if (g && d > a.desde && !t.startsWith('Vuelve') && !t.contains('decide en tu nombre')) t], hecho = [for (final (_, t) in a.hecho) t];
    asuntos.add(Asunto('vuelta', 'Ya estás en casa', [
      s == null ? 'La aldea ha pasado $n ${n == 1 ? 'día' : 'días'} sin nadie al mando.' : '${s.nombre} ha llevado la aldea $n ${n == 1 ? 'día' : 'días'}.',
      hecho.isEmpty ? 'No ha tenido que decidir nada gordo.' : 'Ha decidido sin ti: ${hecho.reversed.take(3).join('; ')}.',
      if (gordas.isNotEmpty) 'Además: ${gordas.reversed.take(3).join(' ')}',
    ].join(' '), [
      if (s != null) ('Dar las gracias a ${s.nombre}', 'Lo ha hecho a su manera, pero lo ha hecho'),
      if (s != null && hecho.isNotEmpty) ('Decir que no estás de acuerdo', 'Quien piense distinto lo agradecerá. ${s.nombre}, no'),
      ('Volver al trabajo', 'Ya hablaréis'),
    ], quien: s?.id ?? -1));
  }

  String _respondeViaje(Asunto a, int i, Persona? p) {
    switch (a.tipo) {
      case 'fogata':
        return _pasaNoche(i);
      case 'vuelta':
        if (p == null || i == a.opciones.length - 1) return 'Cuelgas el abrigo. Todo huele a leña y a sopa.';
        if (i == 0) {
          _carino(p, 9);
          recuerda(p, 'Le diste las gracias por cuidar la aldea', apoyo: 6, animo: 6);
          return '«La próxima vez, avisa con más tiempo.» Pero sonríe.';
        }
        _carino(p, -9);
        recuerda(p, 'Le dejaste al mando y luego le corregiste delante de todos', apoyo: -7);
        _opinan((x) => x != p && (x.orden - p.orden).abs() > .3, 'Corregiste a ${p.nombre}', 4);
        return '«Pues haberte quedado.» Se va sin mirarte.';
      case 'recelo':
        return _enLaPuerta(i);
      case 'despedida':
        return _teDespides(i);
    }
    return a.tipo.startsWith('sitio_') ? _respondeSitio(a, i) : _respondeAjena(a, i);
  }
}
