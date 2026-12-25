part of 'aldea_reglas.dart';

/// La película del invierno: lo que se apunta mientras juegas, cómo se monta y el código del valle.
///
/// - `Rollo` guarda poco: qué cambia en las casas y en el muro, quién está y desde cuándo, y las tomas (lo que de verdad pasó).
/// - `montaje` elige las mejores tomas y reparte los segundos.
/// - `Plato` es un doble de la aldea que se coloca como estaba en cada momento. El mapa lo pinta igual que la partida.
///
/// Una toma nueva es un valor en `Toma`, una llamada a `_rueda` donde pase y, si quiere su propio encuadre, un caso en `Plato._donde`.
/// Nada de esto toca el azar ni las reglas: una partida sale igual se mire o no.
enum Toma {
  casa(20), horda(8), boda(9), nace(8), muere(6), marcha(8), caso(9), jefe(8), mando(8), anos(9), villa(6), muro(5), juntos(4), supera(5); //

  const Toma(this.peso);

  /// Cuánto merece salir. Repetir la misma clase baja tres por vez.
  final double peso;
}

/// Algo que pasó. `dato` depende de la clase: la parcela de la casa, cuántos venían, qué tumba o a cuánta gente le dolió.
class Recorte {
  const Recorte(this.hora, this.que, this.texto, this.quien, this.dato);

  /// Cuándo, en horas desde que empezó la partida. Todo lo de este archivo se apunta así: el primer día pasan demasiadas cosas para contarlo por días.
  final int hora, dato;
  double get dia => hora / 24;
  final Toma que;
  final String texto;
  final List<int> quien;
  List<Object> aJson() => [hora, que.name, texto, quien, dato];
  static Recorte? de(List<dynamic> j) => switch (Toma.values.asNameMap()[j[1]]) { final q? => Recorte(j[0] as int, q, j[2] as String, (j[3] as List).cast<int>(), j[4] as int), _ => null };
}

/// Alguien que vive o vivió aquí: lo justo para volver a dibujarle.
class Vecino {
  Vecino(this.id, this.nombre, this.edad, this.oficio, this.desde, [this.hasta = 0, this.muerto = false]);
  final int id, desde;
  final String nombre;
  double edad;
  Oficio? oficio;

  /// Cuándo dejó de estar; 0, sigue aquí.
  int hasta;
  bool muerto;
  bool estaba(double dia) => desde / 24 <= dia && (hasta == 0 || hasta / 24 > dia);
  late final Persona figura = Persona(id, nombre, edad, plaza)..oficio = oficio;
  List<Object> aJson() => [id, nombre, edad.round(), oficio?.index ?? -1, desde, hasta, muerto ? 1 : 0];
  static Vecino de(List<dynamic> j) => Vecino(j[0] as int, j[1] as String, (j[2] as num).toDouble(), (j[3] as int) < 0 ? null : Oficio.values[j[3] as int], j[4] as int, j[5] as int, j[6] == 1);
}

class Rollo {
  Rollo(this.desde);

  /// Desde cuándo hay algo apuntado. En una partida de antes de la 0.36, desde que se abrió.
  final int desde;

  /// Cambios de una casa: (hora, parcela, edificio, nivel). Con edificio -1, ya no está.
  List<(int, int, int, int)> obras = [];

  /// Cambios del muro: (hora, radio, cuánto hay levantado). De 0 a 4, cuartos de empalizada; hasta 8, de la doble; hasta 12, de piedra.
  List<(int, int, int)> muros = [];
  List<Vecino> gente = [];
  List<Recorte> tomas = [];
  Vecino? vecino(int id) => gente.where((v) => v.id == id).firstOrNull;
  bool tiene(Toma t) => tomas.any((x) => x.que == t);

  List<Object> aJson() => [
        desde, [for (final (d, p, q, n) in obras) ...[d, p, q, n]], [for (final (d, r, n) in muros) ...[d, r, n]], [for (final v in gente) v.aJson()], [for (final t in tomas) t.aJson()], //
      ];
  static Rollo? de(Object? j) {
    if (j is! List) return null;
    final o = (j[1] as List).cast<int>(), m = (j[2] as List).cast<int>();
    return Rollo(j[0] as int)
      ..obras = [for (var k = 0; k < o.length; k += 4) (o[k], o[k + 1], o[k + 2], o[k + 3])]
      ..muros = [for (var k = 0; k < m.length; k += 3) (m[k], m[k + 1], m[k + 2])]
      ..gente = [for (final v in j[3] as List) Vecino.de(v as List)]
      ..tomas = [for (final t in j[4] as List) ?Recorte.de(t as List)];
  }
}

/// El primer día, que es cuando se levanta casi todo, pasa seis veces más despacio.
double _lento(double d) => d < 2 ? d * 6 : d + 10;
double _deLento(double x) => x < 12 ? x / 6 : x - 10;

/// Un trozo de película: de un segundo a otro, de un día a otro. Con `escena`, el tiempo se para en ella.
class Corte {
  const Corte(this.de, this.al, this.dia0, this.dia1, [this.escena]);
  final double de, al, dia0, dia1;
  final Recorte? escena;
}

extension Rodaje on Aldea {
  /// Horas desde que empezó la partida. Un día son 24, y el primero es el uno: así, `horas / 24` es el día con su parte.
  int get horas => (paso + 8 * pasosPorHora) ~/ pasosPorHora + 24;

  /// Una vez por hora: qué ha cambiado desde la última.
  void _anota() {
    final r = rollo;
    final ya = <int, (int, int)>{for (final (_, p, q, n) in r.obras) p: (q, n)}, hay = {for (final c in casas) if (c.hecha) c.parcela: (c.que.index, c.nivel)};
    for (final e in hay.entries) {
      if (ya[e.key] != e.value) r.obras.add((horas, e.key, e.value.$1, e.value.$2));
    }
    for (final e in ya.entries) {
      if (e.value.$1 >= 0 && !hay.containsKey(e.key)) r.obras.add((horas, e.key, -1, 0));
    }
    if (muro.isNotEmpty) {
      var n = 0;
      for (var k = 1; k < 4; k++) {
        n += muro.where((t) => t.nivel >= k && (k > 1 || t.vida > 0)).length * 4 ~/ muro.length;
      }
      // Un muro roto se arregla: solo cuenta lo que crece.
      if (r.muros.isEmpty || r.muros.last.$2 != radio || r.muros.last.$3 < n) r.muros.add((horas, radio, n));
    }
    final estan = <int>{};
    for (final p in todos) {
      if (perdidos.any((g) => g.gente.contains(p))) continue;
      estan.add(p.id);
      final v = r.vecino(p.id);
      if (v == null) {
        r.gente.add(Vecino(p.id, p.nombre, p.edad, p.oficio, horas));
      } else {
        v
          ..edad = p.edad
          ..oficio = p.oficio
          ..hasta = 0;
      }
    }
    for (final v in r.gente) {
      if (v.hasta == 0 && !estan.contains(v.id)) v.hasta = horas;
    }
  }

  void _rueda(Toma que, String texto, {List<Persona> quien = const [], int dato = 0}) {
    // Quien aparece en una toma tiene que estar en la lista, aunque haya nacido o se haya ido en esta misma hora.
    for (final p in quien) {
      if (rollo.vecino(p.id) == null) rollo.gente.add(Vecino(p.id, p.nombre, p.edad, p.oficio, horas));
    }
    rollo.tomas.add(Recorte(horas, que, texto, [for (final p in quien) p.id], dato));
    if (rollo.tomas.length > 200) rollo.tomas.removeAt(rollo.tomas.indexWhere((t) => t.que == Toma.muere || t.que == Toma.horda || t.que == Toma.juntos).clamp(1, 199));
  }

  /// ¿Hay película? Hacen falta tres días y algo que contar.
  bool get hayPelicula => horas - rollo.desde >= 72 && rollo.tomas.isNotEmpty;

  /// Las tomas de esos días que mejor los cuentan, en orden. Se cogen de una en una; repetir clase baja puntos.
  List<Recorte> mejores(double desde, double hasta, int cuantas) {
    final l = [for (final t in rollo.tomas) if (t.dia >= desde && t.dia <= hasta) t], r = <Recorte>[];
    // La muerte de una horda ya se cuenta con la horda.
    double vale(Recorte t) => t.que.peso - (t.que == Toma.muere && r.any((x) => x.que == Toma.horda && t.hora >= x.hora && t.hora < x.hora + 24) ? 5 : 0) + (t.que == Toma.horda ? min(6, t.dato / 6) : t.que == Toma.muere ? min(3, t.dato * .5) : 0) - 3 * r.where((x) => x.que == t.que).length;
    while (r.length < cuantas && l.isNotEmpty) {
      final t = l.reduce((a, b) => vale(b) > vale(a) ? b : a);
      if (vale(t) <= 0) break;
      l.remove(t);
      r.add(t);
    }
    return r..sort((a, b) => a.hora != b.hora ? a.hora - b.hora : rollo.tomas.indexOf(a) - rollo.tomas.indexOf(b));
  }

  /// Lo que se lee debajo de una toma. De una horda se dice también a quién se llevó.
  String pie(Recorte t) {
    if (t.que != Toma.horda) return t.texto;
    final caen = {for (final m in rollo.tomas) if (m.que == Toma.muere && m.hora >= t.hora && m.hora < t.hora + 24) for (final id in m.quien) rollo.vecino(id)?.nombre ?? ''}.toList();
    return caen.isEmpty ? '${t.texto} El muro aguanta.' : caen.length < 3 ? '${t.texto} ${caen.length == 1 ? 'Cae' : 'Caen'} ${caen.join(' y ')}.' : '${t.texto} Caen ${caen.length} de los vuestros.';
  }

  /// La película de unos días. La larga dura veinte segundos y la de la semana, ocho.
  List<Corte> montaje({int? de, bool corta = false}) {
    _anota();
    final d0 = max(rollo.desde / 24, (de ?? inicio + 1) * 1.0), d1 = max(d0, horas / 24), l = mejores(d0, d1, corta ? 2 : 6);
    final total = corta ? 8.0 : 20.0, abre = corta ? .8 : 1.8, cierra = corta ? 2.0 : 3.2, para = corta ? 1.6 : 1.5, saltos = l.length + 1, fijo = corta ? .4 : .45, resto = total - abre - cierra - para * l.length - fijo * saltos;
    final r = [Corte(0, abre, d0, d0)];
    void sigue(double dura, double al, [Recorte? e]) => r.add(Corte(r.last.al, r.last.al + dura, r.last.dia1, al, e));
    // Más días por medio, más rato. Ningún salto se queda en nada.
    double salto(double de, double al) => fijo + resto * (d1 == d0 ? 1 / saltos : (_lento(al) - _lento(de)) / (_lento(d1) - _lento(d0)));
    for (final t in l) {
      final d = max(r.last.dia1, t.dia);
      sigue(salto(r.last.dia1, d), d);
      sigue(para, d, t);
    }
    sigue(salto(r.last.dia1, d1), d1);
    return r..add(Corte(r.last.al, total, d1, d1));
  }

  /// Lo que esta persona no olvida de ti: lo que más le pesó de lo que hiciste, para bien o para mal.
  Recuerdo? deTi(Persona p) {
    Recuerdo? r;
    for (final x in p.recuerdos) {
      if (x.apoyo.abs() >= 4 && _tuyo.hasMatch(x.texto) && (r == null || x.apoyo.abs() > r.apoyo.abs())) r = x;
    }
    return r;
  }

  /// Hasta tres personas que se acuerdan de algo distinto, primero lo que más pesa.
  List<(Persona, String)> quienesRecuerdan([int n = 3]) {
    final l = [for (final p in gente) if (deTi(p) case final r?) (p, r)]..sort((a, b) => b.$2.apoyo.abs().compareTo(a.$2.apoyo.abs())), r = <(Persona, String)>[];
    for (final (p, x) in l) {
      if (r.length < n && r.every((y) => y.$2 != _min(x.texto))) r.add((p, _min(x.texto)));
    }
    return r;
  }

  /// La frase del final, según cómo haya acabado.
  String get desenlace => retirada ? 'Dejas la silla por tu propio pie.' : final_ != null ? final_! : verde ? 'Se rompe el hielo. ${gente.length == 1 ? 'Queda una persona' : 'Sois ${gente.length}'}, y tú.' : 'Día $diaInv. ${gente.length == 1 ? 'Queda una persona' : 'Sois ${gente.length}'}, y tú.';

  /// El código de este valle, o nada si es de una partida tan vieja que hoy saldría distinto.
  String? get codigo => semilla >= 0 && semilla < 1 << 30 && terreno.giro == Terreno.giroDe(semilla) ? codigoDe(semilla, invierno) : null;
}

/// Lo que se recuerda en segunda persona es cosa tuya: «Saliste a buscarle», «Le encerraste».
final _tuyo = RegExp(r'^(?!.*(\beste\b|\btriste\b)).*[a-záéí]+ste\b');

// ---------------------------------------------------------------- El código del valle

/// Sin 0, 1, I ni O, que se confunden al copiarlos a mano.
const _letras = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

/// La semilla, el invierno y tres bits para notar que se ha escrito mal: siete letras, «K7M-4QXB».
String codigoDe(int semilla, Invierno v) {
  final n = (semilla * 4 + v.index) * 8 + (semilla * 4 + v.index) % 7;
  final t = [for (var k = 6; k >= 0; k--) _letras[n >> (k * 5) & 31]].join();
  return '${t.substring(0, 3)}-${t.substring(3)}';
}

/// Lo que dice un código, con guiones o sin ellos y en minúsculas también. Nada, si no existe.
(int, Invierno)? valleDe(String t) {
  final s = t.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  if (s.length != 7 || s.split('').any((x) => !_letras.contains(x))) return null;
  final n = s.split('').fold(0, (n, x) => n * 32 + _letras.indexOf(x)), v = n ~/ 8;
  if (n % 8 != v % 7 || v % 4 >= Invierno.values.length) return null;
  return (v ~/ 4, Invierno.values[v % 4]);
}

// ---------------------------------------------------------------- El plató

/// Un doble de la aldea, solo para mirarla: `pon` la deja como estaba en ese segundo de la película.
class Plato {
  Plato(this.de, this.cortes) : a = Aldea.deJson(jsonDecode(jsonEncode(de.aJson())) as Map<String, dynamic>) {
    a
      ..asuntos.clear()
      ..zombis.clear()
      ..perdidos = []
      ..expediciones = []
      ..facciones = []
      ..promesas = []
      ..bichos = [for (final b in a.bichos) if (b.vive) b]
      ..maquinas = {}
      ..ausencia = null
      ..visita = null
      ..caso = null
      ..bandera = null
      ..bandera2 = null
      ..fuegos = []
      ..guerra = false
      ..marcas.clear()
      ..comida = 60
      ..madera = 60
      ..yo = (Yo()..color = de.yo.color);
    _talados = {...a.talados};
    _bichos = a.bichos;
  }
  final Aldea de, a;
  final List<Corte> cortes;
  late final Map<int, int> _talados;
  late final List<Bicho> _bichos;

  /// Las tumbas de antes de que se empezara a apuntar.
  late final int _viejas = max(0, de.tumbas.length - r.gente.where((v) => v.muerto).length);
  Rollo get r => de.rollo;
  double get dura => cortes.last.al;

  /// Dónde estaba cada cual un momento antes, para que el mapa sepa quién anda. Tú vas con -2.
  final antes = <int, Punto>{};

  /// Cuál es el trozo de ese segundo.
  int cual(double t) => max(0, cortes.lastIndexWhere((c) => c.de <= t));
  double diaEn(double t) {
    final c = cortes[cual(t)], de = _lento(c.dia0);
    return _deLento(de + (_lento(c.dia1) - de) * ((t - c.de) / max(.01, c.al - c.de)).clamp(0, 1));
  }

  /// La escena que toca explicar: la de ahora, o la que se acaba de ver mientras se sale de ella.
  Recorte? pieEn(double t) {
    final k = cual(t), c = cortes[k];
    return c.escena ?? (k > 0 && k < cortes.length - 1 && t - c.de < min(.5, (c.al - c.de) * .5) ? cortes[k - 1].escena : null);
  }

  /// Dónde pasa cada cosa, cuántas casillas de ancho se ven y a qué hora.
  (Punto, double, double) _donde(int k) {
    final todo = _radio(cortes[k].dia1) * 2 + 6.0, e = cortes[k].escena;
    if (e == null) return k == 0 ? (centro, 15, 9.5) : (centro, todo, 11);
    return switch (e.que) {
      Toma.supera => (centro, 12, 11),
      Toma.casa => (parcelas[e.dato.clamp(0, parcelas.length - 1)], 13, 11),
      Toma.muere => (_tumba(e), 13, 16.5),
      Toma.marcha => (Punto(28, 28 + _radio(e.dia) + 1.5), 14, 7.2),
      Toma.horda || Toma.jefe => (centro, todo + 5, 21.6),
      Toma.villa || Toma.muro || Toma.anos => (centro, todo, 11),
      Toma.boda => (plaza, 12, 17.6),
      Toma.caso => (plaza, 12, 20),
      _ => (plaza, 13, 11),
    };
  }

  Punto _tumba(Recorte e) => a.terreno.tumba(max(0, e.dato ~/ 100 - 1));
  int _radio(double dia) => r.muros.lastWhere((m) => m.$1 <= dia * 24 + .01, orElse: () => (0, 11, 0)).$2;

  /// La cámara y la hora de ese segundo. Entre dos escenas se aleja a mirar la aldea entera y vuelve a bajar.
  (Punto, double, double) camara(double t) {
    final k = cual(t), c = cortes[k];
    if (c.escena != null || k == 0 || k == cortes.length - 1) {
      // Quieta del todo parece una foto: se acerca un poco.
      final (p, w, h) = _donde(k);
      final va = ((t - c.de) / (c.al - c.de)).clamp(0.0, 1.0);
      return (p, w * (k == cortes.length - 1 ? 1 + .06 * va : 1 - .05 * va), h);
    }
    final (p, w, h) = _donde(k - 1);
    final (q, v, i) = _donde(min(k + 1, cortes.length - 1));
    final x = ((t - c.de) / (c.al - c.de)).clamp(0.0, 1.0), s = x * x * (3 - 2 * x);
    final ancho = w * .95 + (v - w * .95) * s, sube = max(0.0, _radio(c.dia1) * 2 + 4 - max(w, v)) * sin(pi * x);
    return (Punto(p.x + (q.x - p.x) * s, p.y + (q.y - p.y) * s), ancho + sube, h + (i - h) * s);
  }

  /// Deja la aldea como estaba en el segundo `t`.
  void pon(double t) {
    final k = cual(t), c = cortes[k], d = diaEn(t), ya = d * 24 + .01, dia = d.floor(), e = c.escena, va = ((t - c.de) / max(.01, c.al - c.de)).clamp(0.0, 1.0), hora = camara(t).$3;
    a
      ..paso = (dia - 1) * pasosPorDia + (hora * pasosPorHora).round() - 8 * pasosPorHora
      ..primavera = a.verde;
    // La casa de la toma se acaba delante de la cámara.
    final estrena = e?.que == Toma.casa && va < .3 ? e!.dato : -1;
    final hay = <int, (int, int, int)>{};
    for (final (x, p, q, n) in r.obras) {
      if (x > ya) break;
      hay[p] = (x, q, n);
    }
    a.casas = [
      for (final x in hay.entries)
        if (x.value.$2 >= 0) Casa(Edificio.values[x.value.$2], x.key, x.key == estrena ? 4 : 0, x.key == estrena ? 0 : x.value.$3)..total = 10,
    ];
    // Lo que se está levantando para mañana ya tiene su andamio.
    for (final (x, p, q, n) in r.obras) {
      if (x > ya && x - ya <= (d < 2 ? 2 : 26) && q >= 0 && n == 1 && !hay.containsKey(p)) a.casas.add(Casa(Edificio.values[q], p, 4, 0)..total = 10);
    }
    _levanta(d);
    a
      ..bichos = d < 1.7 ? [] : _bichos
      ..talados = {for (final x in _talados.entries) if (x.value > 9999 || x.value <= dia) x.key: x.value}
      ..tumbas = [for (var n = 0; n < _viejas + r.gente.where((v) => v.muerto && v.hasta <= ya).length; n++) a.terreno.tumba(n)];
    _coloca(t);
    a.zombis = e?.que == Toma.horda || e?.que == Toma.jefe ? _horda(e!, va) : [];
  }

  int _firmaMuro = -1;
  void _levanta(double d) {
    final (_, radio, n) = r.muros.lastWhere((m) => m.$1 <= d * 24 + .01, orElse: () => (0, 11, 0));
    if (_firmaMuro == radio * 100 + n) return;
    _firmaMuro = radio * 100 + n;
    a
      ..radio = radio
      ..muro = a._anillo(radio);
    // Se cierra dando la vuelta, desde la puerta del sur.
    final l = [...a.muro]..sort((x, y) => _vuelta(x.sitio).compareTo(_vuelta(y.sitio)));
    for (final (k, t) in l.indexed) {
      final parte = (k + .5) / l.length * 4;
      t
        ..vida = parte < n ? 1 : 0
        ..nivel = parte < n - 8 ? 3 : parte < n - 4 ? 2 : 1;
    }
  }

  static double _vuelta(Punto p) => (atan2(p.y - 28, p.x - 28) - pi / 2) % (2 * pi);

  /// Por dónde anda alguien cuando nadie le mira: arriba y abajo por la calle que le toca, sin cruzar ninguna casa.
  Punto _paseo(int n, double t) {
    final x = const [26.0, 30.0, 22.0, 34.0][n % 4] + (n * .37 % 1 - .5) * .7, alto = n % 3 == 0 ? 8.0 : 5.0, s = (t * .5 + n * .618) % 2;
    return Punto(x, 29 - alto * .7 + alto * 1.5 * (s < 1 ? s : 2 - s));
  }

  /// Dónde está quien va el número `n` durante la toma `k`; nada, si sigue a lo suyo.
  Punto? _enEscena(int k, int n, int id, double va) {
    final e = cortes[k].escena;
    if (e == null) return n < 7 && k == 0 ? _corro(centro, n, 7, 2.6) : null;
    final (p, _, _) = _donde(k);
    final suyo = e.quien.indexOf(id);
    switch (e.que) {
      case Toma.casa:
        return n < 6 ? Punto(p.x + (n - 2.5) * 1.05, p.y + 2.2 + (n % 2) * .7) : null;
      case Toma.horda || Toma.jefe:
        final g = _rumbo(e) + (n - 5) * .16, d = _radio(e.dia) - 1.6;
        return n < 11 ? Punto(28 + cos(g) * d, 28 + sin(g) * d) : _corro(centro, n - 11, 18, 2.8);
      case Toma.marcha:
        return suyo == 0 ? Punto(28 + sin(va * 3) * .3, p.y - 3 + va * 8) : n < 6 ? Punto(26.4 + n * .7, p.y - 3.4 - (n % 2) * .5) : null;
      case Toma.villa || Toma.muro || Toma.anos:
        return null;
      default:
        return suyo >= 0 ? Punto(p.x + (suyo - (e.quien.length - 1) / 2) * .95, p.y) : n < 18 ? _corro(p, n, 18, e.que == Toma.muere ? 2 : 2.7) : null;
    }
  }

  static Punto _corro(Punto p, int n, int de, double d) => Punto(p.x + cos(n * 2 * pi / de + .4) * d, p.y + sin(n * 2 * pi / de + .4) * d * .9);

  /// El sitio de alguien en el segundo `t`. Antes de una escena va hacia ella, y después vuelve a lo suyo.
  Punto _sitio(int n, int id, double t) {
    final k = cual(t), c = cortes[k], va = ((t - c.de) / max(.01, c.al - c.de)).clamp(0.0, 1.0), suelto = _paseo(n, t);
    if (c.escena != null || k == 0) return _enEscena(k, n, id, va) ?? suelto;
    final viene = _enEscena(k - 1, n, id, 1) ?? suelto, toca = k + 1 < cortes.length ? _enEscena(k + 1, n, id, 0) ?? suelto : suelto;
    Punto entre(Punto p, Punto q, double x) => Punto(p.x + (q.x - p.x) * x, p.y + (q.y - p.y) * x);
    return va < .4 ? entre(viene, suelto, va / .4) : va > .6 ? entre(suelto, toca, (va - .6) / .4) : suelto;
  }

  void _coloca(double t) {
    final k = cual(t), c = cortes[k], d = diaEn(t), e = c.escena, gente = <Persona>[];
    antes.clear();
    var n = 0;
    for (final v in r.gente) {
      // Quien se va hoy sale en su última toma; quien muere, ya no.
      if (!v.estaba(d + .0005) && !(e != null && e.que != Toma.muere && e.quien.contains(v.id))) continue;
      final p = v.figura, i = n++;
      antes[v.id] = _sitio(i, v.id, max(0, t - .12));
      final cara = e == null ? '' : switch (e.que) { Toma.boda => e.quien.contains(v.id) ? 'amor' : 'fiesta', Toma.nace => e.quien.contains(v.id) ? 'amor' : '', Toma.muere => i % 3 == 0 ? 'llanto' : '', Toma.juntos || Toma.villa || Toma.anos => i % 3 == 0 ? 'fiesta' : '', _ => '' };
      p
        ..sitio = _sitio(i, v.id, t)
        ..destino = _sitio(i, v.id, t + .35)
        ..hace = e?.que == Toma.horda && i < 11 ? Hace.pelea : Hace.ronda
        ..globo = cara
        ..globoHasta = cara.isEmpty ? 0 : a.paso + 99;
      gente.add(p);
    }
    a.gente = gente;
    // Tú también sales: junto al fuego, o al lado de lo que pasa.
    Punto tu(int k) => switch (cortes[k].escena?.que) { null || Toma.villa || Toma.muro || Toma.anos || Toma.horda || Toma.jefe => const Punto(28, 31.4), Toma.casa => _donde(k).$1.mas(-3.6, 2.2), Toma.marcha => _donde(k).$1.mas(-1.8, -3), _ => _donde(k).$1.mas(0, 1.5) };
    Punto mio(double t) {
      final k = cual(t), c = cortes[k], va = ((t - c.de) / max(.01, c.al - c.de)).clamp(0.0, 1.0);
      if (c.escena != null || k == 0 || k == cortes.length - 1) return tu(k);
      final p = tu(k - 1), q = tu(min(k + 1, cortes.length - 1));
      return Punto(p.x + (q.x - p.x) * va, p.y + (q.y - p.y) * va);
    }

    a.yo.sitio = mio(t);
    antes[-2] = mio(max(0, t - .12));
  }

  double _rumbo(Recorte e) => (e.hora ~/ 24 * 2.39 + a.semilla % 7) % (2 * pi);

  /// Vienen del bosque hasta el muro, y ahí se quedan.
  List<Zombi> _horda(Recorte e, double va) {
    final g = _rumbo(e), muro = _radio(e.dia) + 1.6, n = min(e.que == Toma.jefe ? 9 : max(6, e.dato), 44);
    return [
      for (var k = 0; k < n; k++)
        () {
          final b = g + ((k * .618 % 1) - .5) * 1.5, lejos = 7 + k % 7 * 1.1;
          Punto en(double x) => Punto(28 + cos(b) * (muro + k % 3 * .7 + lejos * max(0, 1 - x * 1.7)), 28 + sin(b) * (muro + k % 3 * .7 + lejos * max(0, 1 - x * 1.7)));
          antes[-10 - k] = en(max(0, va - .08));
          return Zombi(-10 - k, en(va), 3, e.que == Toma.jefe && k == 0 ? Muerto.jefe : Muerto.normal);
        }(),
    ];
  }
}
