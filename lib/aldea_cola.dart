part of 'aldea_reglas.dart';

/// La mesa de obras: qué se puede levantar, en qué orden y con cuántas manos.
///
/// La cola manda. Se trabaja siempre en lo primero que se pueda: si pones algo delante de una obra a medias, esa espera con su material al lado.
/// Si la cola se queda vacía, la aldea elige por su cuenta y lo apunta en la cola como suyo.
class Turno {
  Turno(this.clave, {this.solar = -1, this.tajo = libre, this.suyo = false});

  /// La de `Proyecto`: 'nueva_cabana', 'crece_4', 'muro' o 'ensanche'.
  final String clave;

  /// En qué solar se quiere (-1, donde mejor venga) y en qué parcela se está haciendo ya (`libre`, sin empezar).
  int solar, tajo;

  /// Lo ha elegido la aldea, no tú.
  final bool suyo;
  static const libre = -1, ancho = 999, alMuro = -3;
  bool get empezada => tajo != libre;
  List<Object> aJson() => [clave, solar, tajo, suyo ? 1 : 0];
  static Turno de(List<dynamic> j) => Turno(j[0] as String, solar: j[1] as int, tajo: j[2] as int, suyo: j[3] == 1);
}

/// Cuánta gente se vuelca en construir: nombre, cuánto tira y qué se pierde a cambio.
const manosObra = [
  ('Pocas', .45, 'Las obras van despacio. Hay más gente para lo demás.'),
  ('Las justas', 1.0, 'Un poco de todo.'),
  ('Muchas', 5.0, 'Se levanta mucho antes. Hay menos gente con la comida y la leña.'),
];

extension Cola on Aldea {
  static const maximo = 8;

  /// Lo primero que has pedido tú y no está acabado.
  Turno? get _mio => cola.where((e) => !e.suyo).firstOrNull;
  String? get pedido => _mio?.clave;
  int get solar => cola.where((e) => !e.empezada && e.solar >= 0).firstOrNull?.solar ?? -1;

  /// Todo lo que existe, haga falta o no. Si todavía no se puede, por qué.
  List<(Proyecto, String?)> get catalogo {
    final l = <(Proyecto, String?)>[], urge = {for (final p in proyectos.reversed) p.clave: p}, sitio = solares.isNotEmpty;
    void pon(Proyecto p, [String? pega]) => l.add((urge[p.clave] ?? p, fundando && !urge.containsKey(p.clave) ? 'Primero hay que fundar la aldea' : pega));
    for (final e in Edificio.values) {
      final varios = e == Edificio.tienda || e == Edificio.cabana;
      if (e == Edificio.hoguera || !varios && casas.any((c) => c.que == e)) continue;
      final (m, p, o) = e.cuesta(1);
      pon(
        Proyecto(e.nombre, 0, e.texto, m, p, o, que: e),
        !sitio ? 'No queda sitio. Ensancha el muro' : e == Edificio.huerto && !sabe(Invento.invernadero) && !tiene(Ventaja.semillas) ? 'Hay que inventar el invernadero' : null,
      );
    }
    final tope = !sabe(Invento.sierra) ? 1 : sabe(Invento.mortero) ? 3 : 2;
    for (final c in casas) {
      if (!c.hecha || c.enObra || c.que == Edificio.hoguera) continue;
      final tienda = c.que == Edificio.tienda;
      if (!tienda && c.nivel > c.que.crece.length) continue;
      final (m, p, o) = tienda ? Edificio.cabana.cuesta(1) : c.que.cuesta(c.nivel + 1);
      pon(Proyecto(tienda ? 'Cabaña' : c.que.nombreEn(c.nivel + 1), 0, tienda ? 'Aquí ya nadie quiere vivir en una tienda' : c.que.texto, m, p, o, casa: c), tienda || c.nivel < tope ? null : c.nivel == 1 ? 'Hay que inventar la serrería' : 'Hay que inventar el mortero');
    }
    if (urge['muro'] case final p?) {
      l.add((p, null));
    } else if (!fundando && muroPosible < 3) {
      l.add((Proyecto(muroPosible == 1 ? 'Doblar la empalizada' : 'Muralla de piedra', 0, 'Aguanta el doble de golpes', 0, 0, 0, muro: true), muroPosible == 1 ? 'Hay que inventar los troncos dobles' : 'Hay que inventar el mortero'));
    }
    if (radio == 11 && ensanche <= 0) pon(Proyecto('Muro más ancho', 0, 'Deja sitio para más casas', 60, 0, 60));
    return l;
  }

  Proyecto? proyectoDe(String clave) => catalogo.where((x) => x.$1.clave == clave && x.$2 == null).firstOrNull?.$1;

  /// ¿Cabe otra vez en la cola? Tiendas y cabañas, mientras haya solar. Lo demás, una vez.
  bool cabe(Proyecto p) {
    if (cola.length >= maximo) return false;
    final ya = cola.where((e) => e.clave == p.clave && !e.empezada).length;
    return ya == 0 && !cola.any((e) => e.clave == p.clave && p.que == null) || (p.que == Edificio.tienda || p.que == Edificio.cabana) && ya < solaresLibres.length;
  }

  /// Los solares que nadie se ha pedido todavía.
  List<int> get solaresLibres => [for (final k in solares) if (!cola.any((e) => !e.empezada && e.solar == k)) k];

  /// Dónde conviene: las camas, junto al fuego; la torre, junto al muro; y lo demás, cerca del almacén.
  int mejorSolar(Edificio e) {
    double pega(int k) => switch (e) { Edificio.tienda || Edificio.cabana => parcelas[k].a(centro), Edificio.torre => -parcelas[k].a(centro), _ => parcelas[k].a(despensa) };
    final l = solaresLibres.isEmpty ? solares : solaresLibres;
    return l.isEmpty ? -1 : l.reduce((a, b) => pega(b) < pega(a) - .01 ? b : a);
  }

  /// Al final de la cola.
  void encola(Proyecto p, {int en = -1}) {
    if (!cabe(p)) return;
    cola.add(Turno(p.clave, solar: p.que != null && solares.contains(en) ? en : -1));
    _cambia();
  }

  /// Lo primero de todo, aunque haya algo a medias. Con `ya: false`, en cuanto se acabe lo que está a medias.
  void pide(Proyecto p, {int en = -1, bool ya = true}) {
    cola.removeWhere((e) => e.clave == p.clave && !e.empezada);
    cola.insert(ya ? 0 : cola.lastIndexWhere((e) => e.empezada) + 1, Turno(p.clave, solar: p.que != null && solares.contains(en) ? en : -1));
    if (cola.length > maximo) cola.removeAt(cola.lastIndexWhere((e) => !e.empezada));
    _cambia();
  }

  void mueve(int de, int a) {
    if (de < 0 || de >= cola.length) return;
    cola.insert(a.clamp(0, cola.length - 1), cola.removeAt(de));
    _cambia();
  }

  /// Quitar algo de la cola. Lo que ya tiene material puesto no se quita: se deja para el final.
  void quita(int k) {
    if (k < 0 || k >= cola.length) return;
    cola[k].empezada && cola[k].tajo != Turno.alMuro ? cola.add(cola.removeAt(k)) : cola.removeAt(k);
    _cambia();
  }

  /// Vuelven a elegir ellos.
  void sinPedido() {
    cola.removeWhere((e) => !e.suyo && (!e.empezada || e.tajo == Turno.alMuro));
    _cambia();
  }

  void ponManos(int n) {
    brio = n.clamp(0, manosObra.length - 1);
    organiza();
  }

  void _cambia() {
    _turno();
    for (final q in _albaniles) {
      q
        ..pieza = -1
        ..destino = null;
    }
  }

  /// En qué se trabaja ahora: lo primero de la cola que se pueda. No empieza nada, solo dice qué toca empezar.
  Turno? _turno() {
    // Lo que está a medias y nadie apuntó: partidas de antes, o una casa que se ha venido abajo.
    for (final c in casas) {
      if (c.enObra && !cola.any((e) => e.tajo == c.parcela)) cola.add(Turno(c.hecha ? 'crece_${c.parcela}' : 'nueva_${c.que.name}', tajo: c.parcela, suyo: true));
    }
    if (ensanche > 0 && !cola.any((e) => e.tajo == Turno.ancho)) cola.add(Turno('ensanche', tajo: Turno.ancho, suyo: true));
    cola.removeWhere((e) => e.empezada && e.tajo != Turno.alMuro && (e.tajo == Turno.ancho ? ensanche <= 0 : !casas.any((c) => c.parcela == e.tajo && c.enObra)));
    final hay = {for (final (p, pega) in catalogo) if (pega == null) p.clave: p};
    cola.removeWhere((e) => (!e.empezada || e.tajo == Turno.alMuro) && !hay.containsKey(e.clave));
    for (final e in cola) {
      if (e.tajo == Turno.alMuro) e.tajo = Turno.libre;
    }
    final medias = cola.where((e) => e.empezada).firstOrNull;
    for (final e in cola) {
      if (e.empezada) {
        tajo = e.tajo;
        return null;
      }
      if (e.clave == 'muro') {
        tajo = e.tajo = Turno.alMuro;
        return null;
      }
      if (_alcanza(hay[e.clave]!)) {
        tajo = medias?.tajo ?? Turno.libre;
        return e;
      }
      // Lo primero no se puede pagar. Se guarda para ello, y mientras tanto se sigue con lo que ya tiene el material puesto.
      if (medias == null) break;
    }
    tajo = medias?.tajo ?? Turno.libre;
    return null;
  }

  /// Cuántos días de trabajo son, con la gente que construye hoy. `null` si no construye nadie.
  double? diasDeObra(double falta) {
    final n = _albaniles.fold(0.0, (n, p) => n + rinde(p));
    return n < .05 ? null : falta / (n * alDia);
  }

  /// Lo que levanta una persona en un día, viajes incluidos. Medido con `herramientas/aldea.dart obras`.
  static const alDia = 10.5;

  /// Tramos de muro que faltan por reforzar.
  int get tramosFlojos => fundando ? muro.where((t) => t.vida < .95).length : muro.where((t) => t.nivel < muroPosible).length;
}
