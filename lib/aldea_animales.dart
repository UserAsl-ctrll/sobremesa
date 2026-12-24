part of 'aldea_reglas.dart';

/// Los animales. `manso`: de casa desde el principio, o cuánto cuesta ganárselo. `paso`: lo que anda en diez minutos.
enum Especie {
  perro('Perro', 'Avisa antes de un ataque, y hace compañía', 1.8),
  gallina('Gallina', 'Huevos cada día, si alguien la cuida', .8),
  cabra('Cabra', 'Leche cada día. Se come casi todo', 1),
  ciervo('Ciervo', 'De la manada sale la carne. Si se acaba, se acaba', 2),
  conejo('Conejo', 'Va a lo suyo', 1.8),
  lobo('Lobo', 'Baja a la aldea cuando en el bosque no queda qué comer', 2),
  cuervo('Cuervo', 'Donde se juntan, hay muertos cerca', 3);

  const Especie(this.nombre, this.texto, this.paso);
  final String nombre, texto;
  final double paso;
  bool get deCasa => index < 3;
}

const nombresPerro = ['Tizón', 'Miga', 'Trasto', 'Nuez', 'Bruma', 'Chispa', 'Pan', 'Lana', 'Garbanzo', 'Ceniza'];

class Bicho {
  Bicho(this.id, this.especie, this.sitio, {this.manso = 0, this.dueno = -1, this.nombre = ''});
  final int id;
  final Especie especie;
  String nombre;
  Punto sitio;

  /// De 0, huye, a 100, se queda contigo. Con 60 ya vive en la aldea.
  double manso;

  /// Quién lo cuida: una persona, tú (-2) o nadie (-1).
  int dueno;

  /// Hasta qué día guarda una tumba, y cuál.
  int guarda = 0, tumba = -1;

  // Lo de este momento.
  Punto? destino;
  bool asustado = false;
  bool get vive => manso >= 60;
  List<Object> aJson() => [id, especie.index, sitio.x, sitio.y, manso, dueno, nombre, guarda, tumba, if (destino case final d?) ...[d.x, d.y]];
  static Bicho de(List<dynamic> j) => Bicho(j[0] as int, Especie.values[j[1] as int], Punto((j[2] as num).toDouble(), (j[3] as num).toDouble()), manso: (j[4] as num).toDouble(), dueno: j[5] as int, nombre: j[6] as String)
    ..guarda = j[7] as int
    ..tumba = j[8] as int
    ..destino = j.length > 10 ? Punto((j[9] as num).toDouble(), (j[10] as num).toDouble()) : null;
}

extension Animales on Aldea {
  Iterable<Bicho> deEspecie(Especie e) => bichos.where((b) => b.especie == e);

  /// Los que viven con vosotros.
  int enCasa(Especie e) => bichos.where((b) => b.especie == e && b.vive).length;
  Bicho? perroDe(int id) => bichos.where((b) => b.especie == Especie.perro && b.dueno == id).firstOrNull;
  Bicho? bicho(int id) => bichos.where((b) => b.id == id).firstOrNull;

  /// El corral, al lado de la puerta del sur: el centro y lo que mide a cada lado.
  static const corral = Punto(29.75, 36), corralX = .7, corralY = 1.45;
  Punto _enCorral() => Punto(corral.x + (z.nextDouble() * 2 - 1) * (corralX - .15), corral.y + (z.nextDouble() * 1.5 - .5) * (corralY - .2));

  void _creaBichos() {
    // Con vosotros llegan tres gallinas y el perro de alguien menor.
    for (var k = 0; k < 3; k++) {
      bichos.add(Bicho(_ids++, Especie.gallina, _enCorral(), manso: 100));
    }
    final l = [for (final p in gente) if (p.edad >= 6 && p.edad < 14) p];
    bichos.add(Bicho(_ids++, Especie.perro, _cerca(centro, 3), manso: 100, dueno: (l.isEmpty ? gente.first : l.first).id, nombre: _uno(nombresPerro)));
    // Y fuera hay uno sin nadie, y dos cabras que se han escapado.
    bichos
      ..add(Bicho(_ids++, Especie.perro, _claro(_monte(1.1, 16)), nombre: _uno([for (final n in nombresPerro) if (n != bichos.last.nombre) n])))
      ..add(Bicho(_ids++, Especie.cabra, _claro(_monte(2.2, 17))))
      ..add(Bicho(_ids++, Especie.cabra, _claro(_monte(2.3, 18))));
    _manadas();
  }

  /// Los del bosque salen de lo que queda de caza. Con poca, bajan los lobos.
  void _manadas() {
    final pide = {Especie.ciervo: (caza * 9).round(), Especie.conejo: 4, Especie.lobo: diaInv < 5 ? 0 : ((.62 - caza) * 9).ceil().clamp(0, 4), Especie.cuervo: 3};
    for (final MapEntry(key: e, value: n) in pide.entries) {
      final l = deEspecie(e).toList();
      for (var k = l.length; k < n; k++) {
        bichos.add(Bicho(_ids++, e, _claro(_monte(z.nextDouble() * 4, 21))));
      }
      for (var k = n; k < l.length; k++) {
        bichos.remove(l[k]);
      }
    }
  }

  void _animales() {
    final fuera = [for (final p in gente) if (!dentro(p.sitio)) p.sitio, if (!dentro(yo.sitio)) yo.sitio];
    for (final b in bichos) {
      final e = b.especie, s = b.sitio;
      if (e == Especie.perro && b.vive) {
        final d = b.guarda >= dia && b.tumba >= 0 && b.tumba < tumbas.length ? Punto(tumbas[b.tumba].x + .7, tumbas[b.tumba].y + .5) : b.dueno == -2 ? yo.sitio : persona(b.dueno)?.sitio ?? centro;
        // Va detrás de quien quiere, sin pisarle.
        if (s.a(d) > 1.5) b.sitio = _camina(s, d, e.paso);
        continue;
      }
      if (b.vive) {
        // En el corral. De noche, quietas.
        if (noche) continue;
        if (b.destino == null || s.a(b.destino!) < .3) b.destino = _pasa(.12) ? _enCorral() : null;
        if (b.destino case final d?) b.sitio = s.a(corral) > 3 ? _camina(s, d, e.paso) : s.hacia(d, .35);
        continue;
      }
      // Los del bosque.
      b.asustado = false;
      final cerca = fuera.isEmpty ? null : fuera.reduce((p, q) => p.a(s) < q.a(s) ? p : q), miedo = switch (e) { Especie.ciervo => 4.2, Especie.conejo => 3.0, Especie.cuervo => 2.0, Especie.lobo => 0.0, _ => 2.6 - b.manso / 25 };
      if (cerca != null && cerca.a(s) < miedo) {
        b
          ..asustado = true
          ..destino = _enBosque(Punto(2 * s.x - cerca.x, 2 * s.y - cerca.y));
      } else if (b.destino == null || s.a(b.destino!) < .5) {
        b.destino = _pasa(.1) ? _enBosque(_cerca(e == Especie.ciervo ? _manada : s, e == Especie.ciervo ? 3 : 6)) : null;
      }
      if (b.destino case final d?) {
        final n = s.hacia(d, e.paso * (b.asustado ? .9 : .3));
        if (e != Especie.cuervo && dentro(n)) {
          // Con el muro delante, rodea por la esquina más cercana a donde va.
          final x = s.x - 28, y = s.y - 28, otra = (x * (d.y - 28) - y * (d.x - 28)).sign * .9, g = atan2(y, x) + (otra == 0 ? .9 : otra);
          b.destino = _enBosque(Punto(28 + cos(g) * radio * 1.6, 28 + sin(g) * radio * 1.6));
        } else {
          terreno.lago(n.x, n.y) < 1 && e != Especie.cuervo ? b.destino = null : b.sitio = n;
        }
      }
      if (e == Especie.lobo && paso % 3 == 0) _acecha(b);
    }
  }

  /// La manada se mueve a otro claro cada día.
  Punto get _manada => _claro(_monte(dia * 1.31 + semilla, 20));
  Punto _enBosque(Punto p) {
    // El muro es un cuadrado: lo que cuenta es lo lejos que se está del lado más cercano.
    final q = Punto(p.x.clamp(2, 54), p.y.clamp(2, 54)), x = q.x - 28, y = q.y - 28, d = max(x.abs(), y.abs()), f = (radio + 4.5) / max(d, .5);
    return d > radio + 3 ? q : Punto(28 + x * f, 28 + (d < .5 ? radio + 4.5 : y * f));
  }

  void _acecha(Bicho b) {
    // Va a por quien está fuera sin compañía. Un perro o dos personas juntas lo ahuyentan.
    final l = [for (final p in gente) if (!dentro(p.sitio) && p.sitio.a(b.sitio) < 7) p];
    if (l.isEmpty) return;
    final p = l.first, junto = gente.where((q) => q != p && q.sitio.a(p.sitio) < 3).length + (yo.sitio.a(p.sitio) < 3 ? 1 : 0) + (perroDe(p.id) == null ? 0 : 2);
    if (junto > 0) {
      b.destino = _enBosque(Punto(2 * b.sitio.x - p.sitio.x, 2 * b.sitio.y - p.sitio.y));
      return;
    }
    b.destino = p.sitio;
    if (b.sitio.a(p.sitio) < 1.6 && _pasa(.12) && _toca('mordisco', 2)) {
      cuenta('Un lobo ataca a ${p.nombre} en el bosque. Queda poca caza y tienen hambre.', gordo: true);
      _hiere(p, 20, 'por un lobo');
      b.destino = _enBosque(_cerca(b.sitio, 12));
    }
  }

  // ---------------------------------------------------------------- Cada día

  void _corral() {
    final cuidan = cuantos(Oficio.hogar) + cuantos(Oficio.carnicero) > 0 ? 1.0 : .5, g = enCasa(Especie.gallina), c = enCasa(Especie.cabra), x = (g * .32 + c * .9) * cuidan;
    if (x > 0) {
      comida += x;
      _entra('comida', x);
    }
    if (g > 1 && g < 9 && _pasa(.05 * g * cuidan)) {
      bichos.add(Bicho(_ids++, Especie.gallina, _enCorral(), manso: 100));
      cuenta('Ha salido un pollito en el corral.');
    }
    if (c > 1 && c < 5 && _pasa(.05)) {
      bichos.add(Bicho(_ids++, Especie.cabra, _enCorral(), manso: 100));
      cuenta('Ha nacido un cabrito.', gordo: true);
    }
    // Un perro sin nadie elige a quien más cariño reparte.
    for (final b in deEspecie(Especie.perro)) {
      if (!b.vive || b.dueno == -2 || persona(b.dueno) != null || b.guarda >= dia || todos.any((p) => p.id == b.dueno)) continue;
      final l = [for (final p in gente) if (p.edad > 5 && perroDe(p.id) == null) p];
      if (l.isEmpty) continue;
      final p = l.reduce((x, y) => x.trato.values.fold(0.0, (n, t) => n + t) > y.trato.values.fold(0.0, (n, t) => n + t) ? x : y);
      b.dueno = p.id;
      recuerda(p, '${b.nombre} eligió vivir a su lado', animo: 10);
      cuenta('${b.nombre} ha elegido a ${p.nombre}.');
    }
    _manadas();
  }

  /// De noche, los lobos prueban con el corral. Los perros, y un muro mejor, los paran.
  void _lobosDeNoche() {
    final l = deEspecie(Especie.lobo).length, g = [for (final b in bichos) if (b.vive && b.especie != Especie.perro) b];
    if (l == 0 || g.isEmpty || !_pasa(.16 * l) || !_toca('lobos', 3)) return;
    if (enCasa(Especie.perro) > 0 && _pasa(.65)) return cuenta('Los perros han echado a los lobos de madrugada.');
    if (muro.every((t) => t.nivel > 1 && t.vida > .3) && _pasa(.8)) return cuenta('Los lobos han rondado el muro toda la noche.');
    final b = _uno(g);
    bichos.remove(b);
    cuenta('Los lobos se han llevado una ${b.especie.nombre.toLowerCase()}. Tienen hambre: queda poca caza.', gordo: true);
  }

  /// Los perros huelen a los muertos dos horas antes.
  void _ladran() {
    if (enCasa(Especie.perro) == 0 || (marcas['viene'] ?? 0) == 0) return;
    cuenta('Los perros ladran al bosque. Esta noche vienen.', gordo: _horda);
    for (final p in _guardias) {
      p.miedo = max(0, p.miedo - 6);
    }
  }

  void _quedaSolo(Persona p) {
    for (final b in bichos) {
      if (b.dueno != p.id) continue;
      b
        ..guarda = dia + 3
        ..tumba = tumbas.length - 1
        ..dueno = -1;
      cuenta('${b.nombre} no se mueve de la tumba de ${p.nombre}.', gordo: true);
    }
  }

  // ---------------------------------------------------------------- Lo que haces con ellos

  bool puedeAcariciar(Bicho b) => b.especie.deCasa && (marcas['b${b.id}'] ?? 0) <= dia && (b.vive || comida > 3);

  /// Acercarse a uno. A los que no son de casa se les gana con comida y paciencia.
  String acaricia(Bicho b) {
    marcas['b${b.id}'] = dia + 1;
    final n = b.nombre.isEmpty ? 'La ${b.especie.nombre.toLowerCase()}' : b.nombre;
    if (b.vive) {
      if (persona(b.dueno) case final p?) {
        _carino(p, 4);
        recuerda(p, 'Jugaste con ${b.nombre}', animo: 4, apoyo: 1);
        return '$n se tumba panza arriba. ${p.nombre} te ha visto, y sonríe.';
      }
      return b.dueno == -2 ? '$n no se separa de ti.' : '$n se deja hacer.';
    }
    comida -= 1;
    b.manso += 22 + z.nextInt(12);
    if (!b.vive) return b.manso < 35 ? '$n coge la comida y se aparta. Ya no huye tan lejos.' : '$n come de tu mano. Mañana, otra vez.';
    b.manso = 100;
    if (b.especie == Especie.perro) b.dueno = -2;
    cuenta('$n se viene a vivir con vosotros.', gordo: true);
    final quiere = promesas.where((x) => x.que == 'perro').firstOrNull;
    if (b.especie == Especie.perro && quiere != null && persona(quiere.quien) != null) {
      b.dueno = quiere.quien;
      return '$n te sigue hasta la puerta, y allí ve a ${persona(quiere.quien)!.nombre}. Ya tiene con quién quedarse.';
    }
    return '$n te sigue hasta la puerta. Ya no se irá.';
  }
}
