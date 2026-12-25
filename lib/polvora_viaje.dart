/// La aventura de Pólvora: una banda, un camino y una historia. Sin interfaz.
///
/// Cada combate estrena una sola cosa. Quien cae se lleva una cicatriz; a la segunda sin curar, no vuelve.
/// Perder no acaba la aventura: se repite el combate, y la app afloja hasta que le coges el punto.
library;

import 'dart:math';

import 'polvora_reglas.dart';

part 'polvora_cuento.dart';

/// Lo que ha dejado un combate.
class Saldo {
  Saldo(this.gana, this.heridos, this.muertos, this.monedas, {this.apuesta, this.vuelve});

  /// Si se ha ganado la apuesta. Nada, si no la había.
  final bool? apuesta;

  /// Qué ha sido de quien había vuelto.
  final String? vuelve;
  final bool gana;
  final List<Pistolero> heridos, muertos;
  final int monedas;
}

/// Lo que vende Tuerca.
typedef Genero = (String que, int precio, Object cosa);

/// Alguien que se fue de vuestro lado, y cómo: a quien dejasteis ir a casa vuelve a ayudar; a quien hicisteis pagar, a vengarse.
class Cuenta {
  Cuenta(this.quien, this.amiga, this.desde, this.donde);
  Cuenta.deJson(List<dynamic> j) : this(Pistolero.deJson(j[0] as List), j[1] as bool, j[2] as int, j[3] as String);
  List<Object> aJson() => [quien.aJson(), amiga, desde, donde];
  final Pistolero quien;
  final bool amiga;

  /// Cuántos combates llevabais entonces, y dónde fue.
  final int desde;
  final String donde;
}

class Viaje {
  Viaje({int? semilla}) : semilla = semilla ?? Random().nextInt(1 << 30) {
    for (final (f, n) in banda0) {
      recluta(f, nombre: n);
    }
  }
  Viaje._(this.semilla);
  factory Viaje.deJson(Map<String, dynamic> j) {
    if (j['version'] != 1) throw const FormatException('aventura de otra versión');
    List<Pistolero> l(String k) => [for (final x in j[k] as List) Pistolero.deJson(x as List)];
    return Viaje._(j['semilla'] as int)
      ..banda = l('banda')
      ..caidos = l('caidos')
      ..cartuchos = [for (final x in j['cartuchos'] as List) Cartucho.values[x as int]]
      ..cap = j['cap'] as int
      ..paso = j['paso'] as int
      ..elegida = j['elegida'] as int
      ..monedas = j['monedas'] as int
      .._ids = j['ids'] as int
      ..tino = (j['tino'] as num).toDouble()
      ..intentos = j['intentos'] as int
      ..derrotas = j['derrotas'] as int
      ..combates = j['combates'] as int
      ..marcas = {for (final x in j['marcas'] as List) x as String}
      ..regalo = j['regalo'] as int?
      ..premio = j['premio'] as int
      ..final_ = j['final'] as int
      ..traidora = j['traidora'] == null ? null : Pistolero.deJson(j['traidora'] as List)
      ..vuelta = j['vuelta'] as int? ?? 0
      ..apuesta = j['apuesta'] as bool? ?? false
      ..cronica = [for (final x in j['cronica'] as List? ?? const []) x as String]
      ..cuentas = [for (final x in j['cuentas'] as List? ?? const []) Cuenta.deJson(x as List)];
  }
  Map<String, dynamic> aJson() => {
        'version': 1, 'semilla': semilla, 'banda': [for (final x in banda) x.aJson()], 'caidos': [for (final x in caidos) x.aJson()], 'cartuchos': [for (final x in cartuchos) x.index],
        'cap': cap, 'paso': paso, 'elegida': elegida, 'monedas': monedas, 'ids': _ids, 'tino': tino, 'intentos': intentos, 'derrotas': derrotas, 'combates': combates, //
        'marcas': [...marcas], 'regalo': regalo, 'premio': premio, 'final': final_, 'traidora': traidora?.aJson(), 'vuelta': vuelta, 'apuesta': apuesta, 'cronica': cronica, 'cuentas': [for (final x in cuentas) x.aJson()],
      };

  final int semilla;
  List<Pistolero> banda = [], caidos = [];
  List<Cartucho> cartuchos = [];
  int cap = 0, paso = 0, monedas = 0, _ids = 0, intentos = 0, derrotas = 0, combates = 0;

  /// Qué parada se ha elegido en este paso, o -1.
  int elegida = -1;

  /// Lo bien que juega la app. Nadie lo elige: sale de cómo te va.
  double tino = 0;
  Set<String> marcas = {};

  /// Quien va a aprender algo sin haber subido de nivel.
  int? regalo;

  /// Premio por recoger: 0 nada, 1 el de un combate, 2 el de un jefe.
  int premio = 0;

  /// El final elegido, o -1.
  int final_ = -1;

  /// Bala, si se ha ido con los otros.
  Pistolero? traidora;

  /// Cuántas veces se ha acabado ya. En las siguientes vueltas está todo abierto desde el principio y cada combate trae su ley.
  int vuelta = 0;

  /// Si os habéis jugado monedas en este combate.
  bool apuesta = false;
  static const pone = 3, cobra3 = 9;

  /// Quienes volverán.
  List<Cuenta> cuentas = [];

  /// Lo que se cuenta de vosotros.
  List<String> cronica = [];
  void _cuenta(String t) => cronica.add(t);

  /// Una de varias maneras de decirlo, sin repetir la anterior.
  String _vario(List<String> l) => l[(semilla + cronica.length) % l.length];

  /// Otra vuelta, más dura. Ramona se acuerda de todo lo que aprendió.
  factory Viaje.otra(Viaje v, {int? semilla}) {
    final n = Viaje(semilla: semilla)
      ..vuelta = v.vuelta + 1
      ..tino = v.tino * .7;
    final antes = v.banda.firstWhere((p) => p.nombre == 'Ramona');
    n.banda.first
      ..rasgos.addAll(antes.rasgos)
      ..bajas = antes.bajas;
    return n;
  }

  static const maxBanda = 8, cicatrices = 2;
  static const _subidas = [2, 5, 9];
  Capitulo get capitulo => capitulos[min(cap, capitulos.length - 1)];
  bool get acabado => cap >= capitulos.length;
  List<Parada> get opciones => [for (final p in capitulo.pasos[paso]) if (p.si?.call(this) ?? true) p];
  Parada? get parada => acabado || elegida < 0 ? null : opciones[elegida];
  Random _z(int n) => Random(semilla + cap * 1009 + paso * 101 + intentos * 13 + n);

  /// Cuántos combates llevas hechos, de cuántos.
  static final total = [for (final c in capitulos) c.pasos.length].fold(0, (a, b) => a + b);
  int get hecho => [for (final c in capitulos.take(cap)) c.pasos.length].fold(0, (a, b) => a + b) + (acabado ? 0 : paso);

  /// `nombre` si sigue en la banda; si no, «Alguien».
  String quien(String nombre) => vive(nombre) ? nombre : 'Alguien';
  bool vive(String nombre) => banda.any((p) => p.nombre == nombre);

  /// Lo que se dice, sin las líneas de quien ya no está. Quien no es de los tuyos habla siempre.
  static const _tuyos = ['Ramona', 'Curro', 'Pipo', 'Bala', 'Lola', 'Fermín', 'Rosario'];
  List<Linea> habla(List<Linea> l, {Parada? en}) {
    final presenta = en?.tipo == Tipo.encuentro;
    return [for (final x in l) if (!_tuyos.contains(x.$1) || vive(x.$1) || presenta && !const ['Ramona', 'Curro', 'Pipo'].contains(x.$1) && !caidos.any((p) => p.nombre == x.$1)) x];
  }

  static const _nombres = ['Paca', 'Chato', 'Nube', 'Greta', 'Moro', 'Candela', 'Zurdo', 'Pepa', 'Trueno', 'Berta', 'Canijo', 'Lince', 'Manuela', 'Chispa', 'Tomasa', 'Cuervo', 'Bigotes', 'Carmela', 'Mudo', 'Jacinta', 'Grillo', 'Olvido', 'Sable'];
  Pistolero recluta(Ficha f, {String? nombre, List<Rasgo> rasgos = const []}) {
    final usados = {for (final p in [...banda, ...caidos, for (final x in cuentas) x.quien]) p.nombre}, libres = [for (final n in _nombres) if (!usados.contains(n)) n];
    final p = Pistolero(++_ids, f, nombre ?? (libres.isEmpty ? 'Nadie' : libres[(semilla + _ids * 7) % libres.length]), 0, [...rasgos]);
    banda.add(p);
    return p;
  }

  // ---------------------------------------------------------------- Partes del juego

  /// Las que se han visto hasta la parada `en`, incluida la suya.
  int partesHasta(int c, int s) {
    if (vuelta > 0) return Parte.todas;
    final l = <Parte>[Parte.gracia];
    for (final (i, x) in capitulos.indexed) {
      for (final (n, o) in x.pasos.indexed) {
        if (i > c || i == c && n > s) return Parte.junta(l);
        l.addAll([for (final p in o) ?p.nueva]);
      }
    }
    return Parte.junta(l);
  }

  int get partes => partesHasta(cap, paso);
  bool visto(Parte p) => partes & 1 << p.index != 0;

  // ---------------------------------------------------------------- Combates

  /// Quien vuelve en esta parada, para bien o para mal. De una en una, y nunca antes de dos combates.
  Cuenta? get visita {
    final p = parada;
    if (p == null || !p.pelea) return null;
    return cuentas.where((x) => hecho - x.desde >= 2).firstOrNull;
  }

  /// La ley de un combate: la suya o, desde la segunda vuelta, una distinta cada vez.
  Ley? leyDe(Parada p) => p.ley ?? (vuelta == 0 ? null : Ley.values[(semilla + hecho * 5 + vuelta) % Ley.values.length]);

  /// Lo que Tuerca apuesta a que no hacéis. Siempre algo que se puede hacer aquí.
  Reto? get encargo {
    final p = parada;
    if (p == null || !p.pelea || hecho < 4) return null;
    final l = [Reto.rapido, Reto.doblete, if (p.barriles > 0) Reto.barril, Reto.peon, Reto.intacta];
    return l[(semilla + hecho * 3) % l.length];
  }

  /// Cómo de bien juegan los de enfrente, de 0 a 5. Se dice antes de empezar.
  static const talantes = ['Se despistan a menudo', 'Se despistan de vez en cuando', 'Ven dos jugadas', 'Ven tres jugadas', 'Ven cuatro jugadas', 'Ven cinco jugadas. No perdonan'];
  String talante(Combate c) => talantes[(c.tino.clamp(0, 12) / 2).round().clamp(0, 5)];

  static int valor(Iterable<Pistolero> l) => l.fold(0, (n, p) => n + p.f.valor + 2 * p.rasgos.length);

  /// El rival de esta parada: los de la historia y, si tu banda ha crecido, refuerzos hasta igualar la pelea.
  Combate combate(Parada p) {
    final z = _z(1), e = [for (final f in p.rival) Pistolero(0, f, '')], c = capitulo;
    if (traidora case final b? when p.nombre == 'La Viuda') e.add(Pistolero(900, b.f, b.nombre, b.bajas, [...b.rasgos]));
    if (visita case final x? when !x.amiga) e.add(Pistolero(901, x.quien.f, x.quien.nombre, 0, [Rasgo.duro]));
    // Con algo que se estrena, la app también va con cuidado.
    final estrena = vuelta == 0 && cap == 0 && paso < 3, nuevo = p.nueva != null && vuelta == 0 && tino < 6, sabe = max(0, tino - 4);
    // Cada derrota quita un poco de peso al otro lado, y a quien gana siempre le ponen más.
    final meta = estrena ? 0 : valor(banda) * (c.fuerza + .13 * sabe + (hecho < 4 ? -.12 * min(1, vuelta) : .04 * vuelta) + (p.dura ? (cap == 0 ? -.1 : .15) : 0) + (p.tipo == Tipo.jefe ? .06 * (tino - 6).clamp(-3, 1) : 0) - (nuevo ? .08 : 0) - .12 * min(3, intentos)) + cartuchos.length * .3 * sabe, tope = p.alto == 5 ? 7 : 9;
    while (e.length < tope) {
      final falta = meta - valor(e), l = [for (final f in const [_p, _c, _a, _t]) if (f.valor <= falta && (f != _p || e.where((x) => x.f == _p).length < 5)) f];
      if (l.isEmpty) break;
      e.add(Pistolero(0, l[z.nextInt(l.length)], ''));
    }
    // Sin más sitio, los de enfrente también saben cosas.
    if (sabe > 0) {
      for (final x in [...e]..shuffle(z)) {
        if (valor(e) + 2 > meta) break;
        final l = [Rasgo.duro, if (visto(Parte.cosas)) Rasgo.fuerte, if (visto(Parte.armas)) Rasgo.tirador, if (visto(Parte.almas) && x.f != _d) x.f == _c ? Rasgo.muro : Rasgo.jinete];
        final r = l[z.nextInt(l.length)];
        if (!x.rasgos.contains(r)) x.rasgos.add(r);
      }
    }
    // Y si la banda está en las últimas, sobra gente enfrente.
    while (!estrena && e.length > 2 && valor(e) > meta * (tino < 6 ? 1 : 1.25)) {
      final i = e.indexWhere((x) => x.f == _p);
      // Los jefes no pierden a sus figuras: son lo que les hace ser quienes son.
      if (i < 0 || e.length <= 3) break;
      e.removeAt(i);
    }
    return Combate(p.nombre, e, frase: p.frase, cartuchos: intentos > 1 ? const [] : p.cartuchos, barriles: p.barriles, alto: p.alto, lugar: c.lugar, partes: partes, terreno: p.terreno, ley: leyDe(p), tino: max(0, tino - (nuevo ? 1.2 : p.tipo == Tipo.jefe && tino < 5 ? .6 : 0)), jefe: p.tipo == Tipo.jefe, tren: p.tren);
  }

  /// El combate de un día: igual para todo el mundo que haya llegado al mismo sitio. La banda es prestada.
  static (Combate, List<Pistolero>) reto(int dia, Viaje v) {
    final z = Random(dia * 7919), cap = min(v.cap, capitulos.length - 1), todo = v.acabado;
    List<Ficha> saca(int puntos) {
      final l = <Ficha>[_p, _p];
      while (l.length < 7) {
        final q = [for (final f in Ficha.values) if (f.valor <= puntos - l.fold(0, (n, x) => n + x.valor)) f];
        if (q.isEmpty) break;
        l.add(q[z.nextInt(q.length)]);
      }
      return l;
    }

    final puntos = 14 + z.nextInt(7), mia = [for (final (i, f) in saca(puntos).indexed) Pistolero(i + 1, f, _nombres[(dia + i * 5) % _nombres.length])];
    for (final x in [...mia]..shuffle(z)) {
      if (x.rasgos.isEmpty && mia.where((y) => y.rasgos.isNotEmpty).length < 2) x.rasgos.add(z.nextBool() ? Rasgo.duro : (x.f == _c ? Rasgo.muro : Rasgo.jinete));
    }
    return (
      Combate('El combate de hoy', [for (final f in saca(puntos)) Pistolero(0, f, '')],
          frase: '', barriles: 1 + z.nextInt(3), lugar: z.nextInt(4), partes: todo ? Parte.todas : v.partesHasta(cap, 0) | 1 << Parte.cosas.index, terreno: Terreno.values[z.nextInt(Terreno.values.length)], ley: todo ? Ley.values[z.nextInt(Ley.values.length)] : null, tino: max(2, v.tino - 1)),
      mia
    );
  }

  int valorRival(Parada p) => valor(combate(p).ejercito);

  Partida partida(Parada p) {
    // Nadie sale a pelear con menos de tres.
    while (banda.length < 3) {
      recluta(_p);
    }
    final v = visita;
    return Partida.suelta(combate(p), [...banda, if (v != null && v.amiga) Pistolero(902, v.quien.f, v.quien.nombre, 0, [...v.quien.rasgos])], cartuchos, semilla: _z(2).nextInt(1 << 30))..reto = apuesta ? encargo : null;
  }

  /// Apunta cómo ha ido. La partida puede venir de estar guardada, así que las bajas se copian por número.
  Saldo acaba(Partida p) {
    final gana = p.arena.ganador == 0, vivas = {for (final c in [...p.arena.tab, ...p.arena.reservas[0]]) if (esPieza(c) && bandoDe(c) == 0) idDe(c)};
    combates++;
    if (!gana) {
      intentos++;
      derrotas++;
      tino = max(0, tino - 1.6);
      if (apuesta) monedas -= pone;
      return Saldo(false, [], [], 0, apuesta: apuesta ? false : null);
    }
    final antes = banda.length, heridos = <Pistolero>[], muertos = <Pistolero>[];
    for (final x in [...banda]) {
      x.bajas = p.ejercitos[0].where((y) => y.id == x.id).firstOrNull?.bajas ?? x.bajas;
      if (vivas.contains(x.id)) continue;
      // Sin Ramona no hay historia: ella siempre vuelve.
      x.cicatriz = x.nombre == 'Ramona' ? 1 : x.cicatriz + 1;
      (x.cicatriz >= cicatrices ? muertos : heridos).add(x);
    }
    banda.removeWhere(muertos.contains);
    caidos.addAll(muertos);
    // Con holgura, la app espabila; por los pelos, se queda como está.
    // Al principio no se le deja correr, para que dé tiempo a aprender.
    tino = min(min(vuelta > 0 ? 12 : 10, .6 + hecho * .75 + vuelta * 4), tino + 2.4 * max(0, .65 - (heridos.length + muertos.length) / antes) - .3 * min(2, intentos));
    intentos = 0;
    final jefe = parada!.tipo == Tipo.jefe, m = (jefe ? 6 : 3) + (parada!.dura ? 3 : 0) + (cartuchos.contains(Cartucho.botin) ? p.arena.bajas[0] ~/ 2 : 0);
    monedas += m;
    premio = jefe ? 2 : 1;
    final donde = parada!.nombre, bien = apuesta ? p.marcas.cumple(encargo!) : null;
    if (bien != null) monedas += bien ? cobra3 - pone : -pone;
    apuesta = false;
    for (final x in muertos) {
      if (x.bajas > 2 || _tuyos.contains(x.nombre)) _cuenta(_vario(['${x.nombre} se quedó en «$donde»', 'En «$donde» os falta una voz: la de ${x.nombre}', 'Nadie quiso irse de «$donde» sin despedirse de ${x.nombre}']) + (x.bajas > 2 ? '. Llevaba ${x.bajas} bajas.' : '.'));
    }
    final v = visita;
    String? vuelve;
    if (v != null) {
      cuentas.remove(v);
      final n = v.quien.nombre;
      if (!v.amiga) {
        monedas += 2;
        vuelve = '$n venía a por vosotros. Llevaba dos monedas encima.';
        _cuenta(_vario(['$n volvió a vengarse en «$donde». No le salió bien.', 'En «$donde» os esperaba $n. Seguía pensando en sus tres monedas.', '$n llevaba días afilando el cuchillo. Os encontró en «$donde».']));
      } else if (vivas.contains(902) && banda.length < maxBanda) {
        recluta(v.quien.f, nombre: n, rasgos: v.quien.rasgos);
        vuelve = '$n se queda. Dice que ya no tiene otra casa.';
        _cuenta('$n volvió a ayudar en «$donde», y se quedó.');
      } else {
        vuelve = vivas.contains(902) ? '$n os da un abrazo y sigue su camino.' : '$n ha caído por ayudaros. Alguien le pone una flor.';
        _cuenta(vivas.contains(902) ? '$n volvió a ayudar en «$donde».' : '$n volvió a ayudar en «$donde», y allí sigue.');
      }
    }
    if (antes > 3 && heridos.isEmpty && muertos.isEmpty && marcas.add('limpia')) _cuenta('La primera vez que salisteis sin un rasguño fue en «$donde».');
    if (vivas.length == 1) _cuenta('En «$donde» quedó en pie una sola persona: ${banda.where((x) => vivas.contains(x.id)).firstOrNull?.nombre ?? 'alguien'}.');
    return Saldo(true, heridos, muertos, m, apuesta: bien, vuelve: vuelve);
  }

  // ---------------------------------------------------------------- Premios

  /// Quien puede aprender algo ahora, si hay alguien.
  Pistolero? get sube {
    if (regalo case final id?) {
      final p = banda.where((p) => p.id == id).firstOrNull;
      if (p != null && opcionesDe(p).isNotEmpty) return p;
    }
    return banda.where((p) => p.rasgos.length < _subidas.where((n) => p.bajas >= n).length && opcionesDe(p).isNotEmpty).firstOrNull;
  }

  /// Dos cosas a elegir, de las que ya se han visto y sirven a esa pieza.
  List<Rasgo> opcionesDe(Pistolero p) {
    if (p.rasgos.length >= 3) return const [];
    final arma = p.rasgos.any((x) => x.pide == Parte.armas), alma = p.rasgos.any((x) => x.alma != null);
    final l = [
      for (final x in Rasgo.values)
        if (!p.rasgos.contains(x) && (x.pide == null || visto(x.pide!)) && !(x.pide == Parte.armas && arma))
          if (x.alma == null || !alma && x.alma != p.f && p.f != _d && !(p.f == _r && x.alma == _p)) x
    ];
    return (l..shuffle(Random(semilla + p.id * 31 + p.rasgos.length))).take(2).toList();
  }

  void aprende(Pistolero p, Rasgo r) {
    p.rasgos.add(r);
    if (regalo == p.id) regalo = null;
  }

  /// Después de un combate, alguien de enfrente quiere cambiar de bando. Después de un jefe, un cartucho.
  Ficha get prisionero {
    final l = [...parada!.rival]..removeWhere((f) => f == _r || f == _d);
    return l[_z(3).nextInt(l.length)];
  }

  List<Cartucho> get botin {
    final l = [for (final c in Cartucho.values) if (!cartuchos.contains(c) && _vale(c)) c]..shuffle(_z(4));
    return l.take(3).toList();
  }

  /// Un cartucho que se entienda con lo visto y que alguien de la banda pueda usar.
  bool _vale(Cartucho c) => switch (c) {
        Cartucho.coleccionista || Cartucho.yunque => visto(Parte.forja),
        Cartucho.frio => visto(Parte.forja) || visto(Parte.poderes),
        Cartucho.relicario => visto(Parte.almas),
        Cartucho.paracaidas || Cartucho.piromano => false,
        _ when c.pide != null && !visto(c.pide!) => false,
        _ => Partida.sirve(c, [for (final p in banda) p.f]),
      };

  /// Con `libre`, se va a casa sin pagar: volverá para ayudar. Si paga, volverá para vengarse.
  void cobra({Cartucho? cartucho, bool gente = false, bool libre = false}) {
    if (cartucho != null) {
      cartuchos.add(cartucho);
    } else if (gente && banda.length < maxBanda) {
      recluta(prisionero);
    } else {
      if (!libre) monedas += 3;
      // Con dos cuentas pendientes basta: así cada una se recuerda.
      if (premio == 1 && cuentas.length < 2) cuentas.add(Cuenta(Pistolero(0, prisionero, _libre(), 0, [if (libre) Rasgo.duro]), libre, hecho, parada!.nombre));
    }
    premio = 0;
  }

  String _libre() {
    final usados = {for (final p in [...banda, ...caidos, for (final x in cuentas) x.quien]) p.nombre}, l = [for (final n in _nombres) if (!usados.contains(n) && !cronica.any((t) => t.contains(n))) n];
    return l.isEmpty ? 'Nadie' : l[(semilla + hecho * 11 + combates) % l.length];
  }

  /// Lo que hay en la tienda, siempre lo mismo mientras no te vayas.
  List<Genero> get genero {
    final z = _z(5), l = [_p, _c, _a, _t], f = l[1 + z.nextInt(3)], c = botin.firstOrNull;
    return [
      if (!marcas.contains('t0$cap$paso') && banda.length < maxBanda) ('Peón', 2, _p),
      if (!marcas.contains('t1$cap$paso') && banda.length < maxBanda) (f.nombre, 2 + f.valor, f),
      if (!marcas.contains('t2$cap$paso') && c != null) (c.nombre, 6, c),
      if (banda.any((p) => p.cicatriz > 0)) ('Vendas', 2, 'cura'),
    ];
  }

  String compra(Genero g) {
    monedas -= g.$2;
    switch (g.$3) {
      case final Ficha f:
        marcas.add('${f == _p ? 't0' : 't1'}$cap$paso');
        return '${recluta(f).nombre} se une a la banda.';
      case final Cartucho c:
        marcas.add('t2$cap$paso');
        cartuchos.add(c);
        return '${c.nombre}. ${c.texto}.';
      case _:
        _cura(this);
        return 'Nadie lleva ya cicatrices.';
    }
  }

  void sigue() {
    elegida = -1;
    apuesta = false;
    if (++paso < capitulo.pasos.length) return;
    paso = 0;
    cap++;
    // Capítulo nuevo, heridas cerradas.
    _cura(this);
  }
}
