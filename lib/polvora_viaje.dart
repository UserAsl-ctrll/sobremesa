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
  Saldo(this.gana, this.heridos, this.muertos, this.monedas);
  final bool gana;
  final List<Pistolero> heridos, muertos;
  final int monedas;
}

/// Lo que vende Tuerca.
typedef Genero = (String que, int precio, Object cosa);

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
      ..traidora = j['traidora'] == null ? null : Pistolero.deJson(j['traidora'] as List);
  }
  Map<String, dynamic> aJson() => {
        'version': 1, 'semilla': semilla, 'banda': [for (final x in banda) x.aJson()], 'caidos': [for (final x in caidos) x.aJson()], 'cartuchos': [for (final x in cartuchos) x.index],
        'cap': cap, 'paso': paso, 'elegida': elegida, 'monedas': monedas, 'ids': _ids, 'tino': tino, 'intentos': intentos, 'derrotas': derrotas, 'combates': combates, //
        'marcas': [...marcas], 'regalo': regalo, 'premio': premio, 'final': final_, 'traidora': traidora?.aJson(),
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
    final usados = {for (final p in [...banda, ...caidos]) p.nombre}, libres = [for (final n in _nombres) if (!usados.contains(n)) n];
    final p = Pistolero(++_ids, f, nombre ?? (libres.isEmpty ? 'Nadie' : libres[(semilla + _ids * 7) % libres.length]), 0, [...rasgos]);
    banda.add(p);
    return p;
  }

  // ---------------------------------------------------------------- Partes del juego

  /// Las que se han visto hasta la parada `en`, incluida la suya.
  int partesHasta(int c, int s) {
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

  static int valor(Iterable<Pistolero> l) => l.fold(0, (n, p) => n + p.f.valor + 2 * p.rasgos.length);

  /// El rival de esta parada: los de la historia y, si tu banda ha crecido, refuerzos hasta igualar la pelea.
  Combate combate(Parada p) {
    final z = _z(1), e = [for (final f in p.rival) Pistolero(0, f, '')], c = capitulo;
    if (traidora case final b? when p.nombre == 'La Viuda') e.add(Pistolero(0, b.f, b.nombre, b.bajas, [...b.rasgos]));
    // Cada derrota quita un poco de peso al otro lado.
    final estrena = cap == 0 && paso < 3, meta = estrena ? 0 : valor(banda) * (c.fuerza + .05 * max(0, tino - 4) + (p.dura ? .15 : 0) + (p.tipo == Tipo.jefe ? .05 : 0) - .12 * min(3, intentos)), tope = p.alto == 5 ? 7 : 9;
    while (e.length < tope) {
      final falta = meta - valor(e), l = [for (final f in const [_p, _c, _a, _t]) if (f.valor <= falta && (f != _p || e.where((x) => x.f == _p).length < 5)) f];
      if (l.isEmpty) break;
      e.add(Pistolero(0, l[z.nextInt(l.length)], ''));
    }
    // Y si la banda está en las últimas, sobra gente enfrente.
    while (!estrena && e.length > 2 && valor(e) > meta * 1.25) {
      final i = e.indexWhere((x) => x.f == _p);
      if (i < 0 || e.length <= 3) break;
      e.removeAt(i);
    }
    return Combate(p.nombre, e, frase: p.frase, cartuchos: intentos > 1 ? const [] : p.cartuchos, barriles: p.barriles, alto: p.alto, lugar: c.lugar, partes: partes, terreno: p.terreno, ley: p.ley, tino: tino, jefe: p.tipo == Tipo.jefe, tren: p.tren);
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
    return Partida.suelta(combate(p), banda, cartuchos, semilla: _z(2).nextInt(1 << 30));
  }

  /// Apunta cómo ha ido. La partida puede venir de estar guardada, así que las bajas se copian por número.
  Saldo acaba(Partida p) {
    final gana = p.arena.ganador == 0, vivas = {for (final c in [...p.arena.tab, ...p.arena.reservas[0]]) if (esPieza(c) && bandoDe(c) == 0) idDe(c)};
    combates++;
    if (!gana) {
      intentos++;
      derrotas++;
      tino = max(0, tino - 1.6);
      return Saldo(false, [], [], 0);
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
    tino = min(min(10, .6 + hecho * .65), tino + .1 + 1.5 * (1 - (heridos.length + muertos.length) / antes) - .3 * min(2, intentos));
    intentos = 0;
    final jefe = parada!.tipo == Tipo.jefe, m = (jefe ? 6 : 3) + (parada!.dura ? 3 : 0) + (cartuchos.contains(Cartucho.botin) ? p.arena.bajas[0] ~/ 2 : 0);
    monedas += m;
    premio = jefe ? 2 : 1;
    return Saldo(true, heridos, muertos, m);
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
        _ => Partida.sirve(c, [for (final p in banda) p.f]),
      };

  void cobra({Cartucho? cartucho, bool gente = false}) {
    if (cartucho != null) {
      cartuchos.add(cartucho);
    } else if (gente && banda.length < maxBanda) {
      recluta(prisionero);
    } else {
      monedas += 3;
    }
    premio = 0;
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
    if (++paso < capitulo.pasos.length) return;
    paso = 0;
    cap++;
    // Capítulo nuevo, heridas cerradas.
    _cura(this);
  }
}
