/// Un plato de más: seis casos en la misma casa. Sin interfaz.
///
/// Nadie comparte fila ni columna. Las pistas dicen dónde estaba cada cual. Si las cuentas no salen,
/// hay que cambiar algo que se daba por hecho: eso es un [Giro].
library;

const lado = 6;
int casilla(String s) => int.parse(s[0]) * lado + int.parse(s[1]);
bool vecinas(int a, int b) => (a ~/ lado - b ~/ lado).abs() + (a % lado - b % lado).abs() == 1;

/// Dato lógico de una pista: `[tipo, quién, qué]`. «cuerpo» es la víctima, sea quien sea.
typedef Dato = List<Object?>;

/// Página de la historia: quién habla (o «nota», o nadie) y qué dice.
typedef Linea = (String quien, String texto);
List<Linea> _lineas(Object? j) => [for (final l in (j ?? const []) as List) ((l as List)[0] as String, l[1] as String)];
List<Dato> _datos(Object? j) => [for (final d in j! as List) (d as List).cast<Object?>()];

class Objeto {
  Objeto(Map<String, dynamic> j) : que = j['que'] as String, en = casilla(j['en'] as String), texto = j['t'] as String, nota = j['nota'] as String?, cierra = j['cierra'] as String?, planos = j['planos'] == true, datos = _datos(j['p']);
  final String que, texto;
  final int en;

  /// Nota a máquina que se encuentra con el objeto.
  final String? nota;

  /// Objeto que hay que registrar antes para tener la llave.
  final String? cierra;
  final bool planos;
  final List<Dato> datos;
}

class Dicho {
  Dicho(this.de, Map<String, dynamic> j) : texto = j['t'] as String, datos = _datos(j['p']);
  final String de, texto;
  final List<Dato> datos;
}

enum TipoGiro { miente, misma, hueco, victima }

class Giro {
  Giro(Map<String, dynamic> j, List<Dicho> dichos)
      : tipo = TipoGiro.values.byName(j['tipo'] as String),
        dicho = j['dicho'] as int?,
        luego = j['luego'] == null ? null : Dicho(dichos[j['dicho'] as int].de, j['luego'] as Map<String, dynamic>),
        a = (j['a'] ?? j['es']) as String?,
        b = j['b'] as String?,
        en = j['en'] == null ? null : casilla(j['en'] as String),
        pista = j['pista'] as String,
        cuenta = _lineas(j['cuenta']);
  final TipoGiro tipo;
  final int? dicho, en;
  final Dicho? luego;
  final String? a, b;
  final String pista;
  final List<Linea> cuenta;
}

class Pregunta {
  Pregunta(List<dynamic> j) : texto = j[0] as String, deGente = j[1] == 'gente', opciones = (j[2] as List).cast<String>(), buena = j[3] as int;
  final String texto;
  final bool deGente;
  final List<String> opciones;
  final int buena;
}

class CasoPlato {
  CasoPlato(Map<String, dynamic> j)
      : ano = j['ano'] as int,
        titulo = j['titulo'] as String,
        color = 0xFF000000 | int.parse(j['color'] as String, radix: 16),
        victima = j['victima'] as String,
        gente = (j['gente'] as List).cast<String>(),
        intro = _lineas(j['intro']),
        cosas = [for (final o in j['cosas'] as List) Objeto(o as Map<String, dynamic>)],
        dichos = [for (final d in j['dichos'] as List) Dicho((d as Map<String, dynamic>)['de'] as String, d)],
        sitios = {for (final e in (j['sitios'] as Map<String, dynamic>).entries) e.key: casilla(e.value as String)},
        preguntas = [for (final p in j['preguntas'] as List) Pregunta(p as List)],
        fin = _lineas(j['final']),
        decision = j['decision'] == null ? null : (texto: (j['decision'] as Map)['t'] as String, opciones: [for (final o in (j['decision'] as Map)['opciones'] as List) ((o as List)[0] as String, _lineas(o[1]))]) {
    giros = [for (final g in j['giros'] as List) Giro(g as Map<String, dynamic>, dichos)];
  }
  final int ano, color;
  final String titulo, victima;
  final List<String> gente;
  final List<Linea> intro, fin;
  final List<Objeto> cosas;
  final List<Dicho> dichos;
  late final List<Giro> giros;
  final Map<String, int> sitios;
  final List<Pregunta> preguntas;
  final ({String texto, List<(String, List<Linea>)> opciones})? decision;

  /// Cruce de la fila y la columna que sobran.
  int get cruce {
    int libre(int Function(int) f) => [for (var i = 0; i < lado; i++) if (!sitios.values.any((x) => f(x) == i)) i].single;
    return libre((x) => x ~/ lado) * lado + libre((x) => x % lado);
  }
}

class Plato {
  Plato.deJson(Map<String, dynamic> j)
      : casa = (j['casa'] as List).cast<String>().join(),
        salas = (j['salas'] as Map<String, dynamic>).cast<String, String>(),
        nombreCosa = (j['cosas'] as Map<String, dynamic>).cast<String, String>(),
        gente = {for (final e in (j['gente'] as Map<String, dynamic>).entries) e.key: (nombre: (e.value as List)[0] as String, quien: (e.value as List)[1] as String)},
        casos = [for (final c in j['casos'] as List) CasoPlato(c as Map<String, dynamic>)];
  final String casa;
  final Map<String, String> salas, nombreCosa;
  final Map<String, ({String nombre, String quien})> gente;
  final List<CasoPlato> casos;
}

/// Lo que se da por cierto en un momento del caso, con los primeros [giros] ya descubiertos.
class Estado {
  Estado(this.plato, this.caso, this.giros) {
    final hechos = caso.giros.take(giros);
    for (final g in hechos) {
      switch (g.tipo) {
        case TipoGiro.miente:
          dichos[g.dicho!] = g.luego!;
        case TipoGiro.misma:
          gente.remove(g.b);
          alias[g.b!] = g.a!;
        case TipoGiro.hueco:
          huecos.add(g.en!);
        case TipoGiro.victima:
          muerto = g.a!;
      }
    }
  }
  final Plato plato;
  final CasoPlato caso;
  final int giros;
  late final dichos = [...caso.dichos];
  late final gente = [...caso.gente, caso.victima];
  late String muerto = caso.victima;
  final alias = <String, String>{};
  final huecos = <int>{};
  late final _cosas = {for (final o in caso.cosas) o.que: o.en};

  Giro? get pendiente => giros < caso.giros.length ? caso.giros[giros] : null;
  String quien(Object? q) => q == 'cuerpo' ? muerto : alias[q] ?? q! as String;
  bool muro(int x) => plato.casa[x] == '#';
  bool libre(int x) => !_cosas.containsValue(x) && (!muro(x) || huecos.contains(x));

  /// Habitación de una casilla. Cada hueco del muro es una habitación aparte.
  String sala(int x) => muro(x) ? '#$x' : plato.casa[x];

  List<Dato> get datos => [for (final o in caso.cosas) ...o.datos, for (final d in dichos) ...d.datos];

  /// Personas de las que habla un dato. Vacío si habla de una habitación entera.
  List<String> implicados(Dato d) => switch (d[0]) { 'vacia' || 'cuantos' => const [], 'misma' || 'distinta' || 'oeste' || 'norte' => [quien(d[1]), quien(d[2])], _ => [quien(d[1])] };

  /// ¿Es cierto el dato? Null si todavía falta alguien por colocar.
  bool? cumple(Dato d, Map<String, int> s) {
    int? en(int i) => s[quien(d[i])];
    bool? dos(bool Function(int, int) f) => en(1) == null || en(2) == null ? null : f(en(1)!, en(2)!);
    bool? uno(bool Function(int) f) => en(1) == null ? null : f(en(1)!);
    final todos = s.length == gente.length;
    // Contar vale antes de tiempo solo si ya hay gente de más.
    bool? cuenta(String r, int n) {
      final k = s.values.where((x) => sala(x) == r).length;
      return k > n ? false : (todos ? k == n : null);
    }

    return switch (d[0]) {
      'en' => uno((x) => sala(x) == d[2]),
      'junto' => uno((x) => vecinas(x, _cosas[d[2]]!)),
      'misma' => dos((x, y) => sala(x) == sala(y)),
      'distinta' => dos((x, y) => sala(x) != sala(y)),
      'oeste' => dos((x, y) => x % lado < y % lado),
      'norte' => dos((x, y) => x ~/ lado < y ~/ lado),
      'vacia' => cuenta(d[1]! as String, 0),
      'cuantos' => cuenta(d[1]! as String, d[2]! as int),
      'solo' => uno((x) => true) == null ? null : cuenta(sala(en(1)!), 1),
      _ => throw ArgumentError('Dato desconocido: $d'),
    };
  }

  /// Casillas posibles de cada persona según [ps], tachando como se haría a lápiz.
  /// Si alguien se queda sin sitio, las cuentas no salen.
  Map<String, Set<int>> tacha(List<Dato> ps, [Map<String, int> fijos = const {}]) {
    final d = {for (final q in gente) q: fijos[q] != null ? {fijos[q]!} : {for (var x = 0; x < lado * lado; x++) if (libre(x)) x}};
    var cambia = true;
    while (cambia) {
      cambia = false;
      void deja(String q, bool Function(int) f) {
        final n = d[q]!.length;
        d[q]!.retainWhere(f);
        cambia |= d[q]!.length < n;
      }

      for (final p in ps) {
        final g = implicados(p);
        if (g.length == 1) deja(g[0], (x) => cumple(p, {g[0]: x}) ?? true);
        if (g.length == 2) {
          bool vale(int x, int y) => (g[0] == g[1] || x ~/ lado != y ~/ lado && x % lado != y % lado) && cumple(p, {g[0]: x, g[1]: y})!;
          deja(g[0], (x) => g[0] == g[1] ? vale(x, x) : d[g[1]]!.any((y) => vale(x, y)));
          deja(g[1], (y) => g[0] == g[1] ? vale(y, y) : d[g[0]]!.any((x) => vale(x, y)));
        }
        if (p[0] == 'vacia' || p[0] == 'cuantos') {
          final r = p[1]! as String, n = p[0] == 'vacia' ? 0 : p[2]! as int;
          final dentro = [for (final q in gente) if (d[q]!.every((x) => sala(x) == r)) q], quiza = [for (final q in gente) if (d[q]!.any((x) => sala(x) == r)) q];
          if (dentro.length > n || quiza.length < n) return {for (final q in gente) q: {}};
          if (dentro.length == n) {
            for (final q in quiza) {
              if (!dentro.contains(q)) deja(q, (x) => sala(x) != r);
            }
          } else if (quiza.length == n) {
            for (final q in quiza) {
              deja(q, (x) => sala(x) == r);
            }
          }
        }
        if (p[0] == 'solo') {
          final rs = {for (final x in d[g[0]]!) sala(x)};
          if (rs.length == 1) {
            for (final q in gente) {
              if (q != g[0]) deja(q, (x) => sala(x) != rs.single);
            }
          }
        }
      }
      for (final q in gente) {
        for (final f in [(int x) => x ~/ lado, (int x) => x % lado]) {
          final l = {for (final x in d[q]!) f(x)};
          if (l.length == 1) {
            for (final o in gente) {
              if (o != q) deja(o, (x) => f(x) != l.single);
            }
          }
        }
      }
      if (d.values.any((s) => s.isEmpty)) break;
    }
    return d;
  }

  /// Colocaciones que cumplen todos los datos, hasta [tope].
  List<Map<String, int>> soluciones(List<Dato> ps, {int tope = 2}) {
    final d = tacha(ps), r = <Map<String, int>>[], orden = [...gente]..sort((a, b) => d[a]!.length - d[b]!.length);
    if (d.values.any((s) => s.isEmpty)) return r;
    void busca(Map<String, int> s) {
      if (r.length >= tope) return;
      if (s.length == orden.length) return r.add({...s});
      final q = orden[s.length];
      for (final x in d[q]!) {
        if (s.values.any((y) => x ~/ lado == y ~/ lado || x % lado == y % lado)) continue;
        s[q] = x;
        if (!ps.any((p) => cumple(p, s) == false)) busca(s);
        s.remove(q);
      }
    }

    busca({});
    return r;
  }

  /// ¿Son incompatibles lo que dice un testigo y una prueba?
  bool desmiente(Objeto o, Dicho t) => o.datos.isNotEmpty && soluciones([...o.datos, ...t.datos], tope: 1).isEmpty;

  /// Siguiente persona que se puede colocar razonando y la primera pista, en orden, que hace falta para ella.
  ({String quien, int en, Dato? pista})? paso(Map<String, int> puestos) {
    final ps = datos, bien = {for (final e in puestos.entries) if (e.value == caso.sitios[e.key]) e.key: e.value};
    ({String quien, int en, Dato? pista})? mejor;
    var menos = 1 << 30;
    for (final q in gente) {
      if (bien.containsKey(q)) continue;
      // Quita pistas mientras siga saliendo: quedan las imprescindibles.
      var usa = [...ps];
      bool sale(List<Dato> l) => tacha(l, bien)[q]!.length == 1;
      if (!sale(usa)) continue;
      for (final p in ps) {
        final sin = [for (final o in usa) if (!identical(o, p)) o];
        if (sale(sin)) usa = sin;
      }
      if (usa.length < menos) {
        menos = usa.length;
        mejor = (quien: q, en: caso.sitios[q]!, pista: usa.where((p) => implicados(p).contains(q)).firstOrNull ?? usa.firstOrNull);
      }
    }
    return mejor;
  }

  String nombre(Object? q) => q == 'cuerpo' ? 'el cuerpo' : plato.gente[quien(q)]!.nombre;
  static const _numero = ['nadie', 'una persona', 'dos personas', 'tres personas'];

  /// El dato, dicho sin adornos.
  String texto(Dato d) {
    String cosa(Object? o) => plato.nombreCosa[o]!.replaceFirst(RegExp('^el '), 'del ').replaceFirst(RegExp('^la '), 'de la ');
    String sala(Object? r) => plato.salas[r]!;
    // «Tú» lleva el verbo en segunda persona.
    final v = d[1] == 'tu' ? 'estabas' : 'estaba';
    final t = switch (d[0]) {
      'en' => '${nombre(d[1])} $v en ${sala(d[2])}',
      'junto' => '${nombre(d[1])} $v al lado ${cosa(d[2])}',
      'misma' => '${nombre(d[1])} y ${nombre(d[2])} estaban en la misma habitación',
      'distinta' => '${nombre(d[1])} y ${nombre(d[2])} no estaban en la misma habitación',
      'oeste' => '${nombre(d[1])} $v más a la izquierda que ${nombre(d[2])}',
      'norte' => '${nombre(d[1])} $v más arriba que ${nombre(d[2])}',
      'vacia' => 'No había nadie en ${sala(d[1])}',
      'cuantos' => 'En ${sala(d[1])} solo hubo ${_numero[d[2]! as int]}',
      'solo' => '${nombre(d[1])} $v a solas en su habitación',
      _ => '',
    };
    return t[0].toUpperCase() + t.substring(1).replaceAll('que Tú', 'que tú').replaceAll('y Tú', 'y tú');
  }
}
