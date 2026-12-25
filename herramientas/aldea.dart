/// Mide Empalizada: juega muchos inviernos con formas de gobernar muy distintas y cuenta qué pasa.
/// Uso: dart run herramientas/aldea.dart [segundos] [forma] [suave|duro|cruel]   (sin forma, todas)
///      dart run herramientas/aldea.dart fundacion|hordas|ventajas|plagas|tramas [segundos] [forma]
///      dart run herramientas/aldea.dart cronica [semilla] [forma]: la historia entera de una partida.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_reglas.dart';

/// Cada mañana mira las reservas y mueve el esfuerzo. Lo que haría cualquiera con dos dedos de frente; las obras son cosa de la aldea.
void _administra(Aldea a, {int guardias = 3}) {
  final comida = a.comidaVista / max(1, a.gastoComida), lena = a.maderaVista / max(1, a.gastoMadera), malos = a.gente.where((p) => p.enferma).length;
  void pon(Sector s, int n) => a.esfuerzo[s] == n ? null : a.ajusta(s, n);
  pon(Sector.comida, comida < 3 ? 3 : comida > 8 ? 1 : 2);
  pon(Sector.calor, lena < 3 ? 3 : 2);
  pon(Sector.obras, comida < 2 || lena < 2 ? 1 : a.alRaso.isNotEmpty ? 3 : 2);
  pon(Sector.defensa, guardias > 3 || a.dia % 7 > 4 || a.dia % 7 == 0 ? 3 : 2);
  pon(Sector.cuidados, malos > 3 ? 3 : 2);
}

/// El invierno con el que se mide.
var invierno = Invierno.duro;

/// Lo que haría con las facciones quien quiere llevarse bien con todo el mundo: habla con ellas y sienta a su lado a la más grande.
void _corteja(Aldea a) {
  for (final f in a.conocidas) {
    a.habla(f);
  }
  if (a.conocidas.isNotEmpty && a.conocidas.every((f) => !f.consejera)) a.nombra(a.conocidas.reduce((x, y) => a.miembros(x.bando).length >= a.miembros(y.bando).length ? x : y));
  if (a.gobierno == Gobierno.comunismo && a.puedeContar && a.dia % 5 == 0) a.cuentaDeVerdad();
}

/// Lo que haría quien usa todo lo de fuera: máquinas en las puertas, salidas cada pocos días y tratos con las vecinas.
void _sale(Aldea a, {bool roba = false}) {
  for (var k = 0; k < a.puestos.length; k++) {
    final m = Maquina.values.reversed.where(a.conoce).firstOrNull;
    if (m != null && a.madera > m.madera + a.gastoMadera * 2) a.monta(m, k);
  }
  if (a.dia < 4 || a.expediciones.isNotEmpty || a.adultos.length < 12 || a.ataque || a.dia % 7 > 4 || a.comida < a.gastoComida * 2.5 || a.madera < a.gastoMadera * 2 || roba && a.dia % 9 != 0) return;
  final l = [...a.disponibles.where((p) => p.oficio != Oficio.guardia)]..sort((p, q) => a.fuerzaDe([q]).compareTo(a.fuerzaDe([p])));
  final va = l.take(roba ? 5 : 3).toList(), v = [for (final (i, v) in a.vecinas.indexed) if (v.conocida && !v.caida) i];
  if (roba && v.isNotEmpty) {
    a.manda(-1, v.first, Mision.saquear, Viaje.trineo, va);
  } else if (v.isNotEmpty && a.dia % 3 == 0) {
    final i = v[a.dia % v.length];
    a.manda(-1, i, a.vecinas[i].trato > 15 && !a.vecinas[i].aliada ? Mision.alianza : Mision.comerciar, Viaje.trineo, va.take(2).toList());
  } else {
    for (final (i, s) in a.lugares.indexed) {
      if (s.queda > .4 && a.manda(i, -1, Mision.buscar, s.sitio.agua ? Viaje.barco : Viaje.trineo, va)) break;
    }
  }
}

/// Lo que haría quien va en persona: rebusca en silencio, reparte rincones y se va antes de que se haga de noche.
/// En una aldea lo mira todo, habla con todo el mundo, cambia género, propone alianza y se queda a cenar.
void _visita(Aldea a) {
  final v = a.visita!, e = a.tuya!;
  if (v.esAldea) {
    final o = a.anfitriona!;
    for (final (k, r) in v.rincones.indexed) {
      if (r.nombre.isEmpty || r.hecho) continue;
      if (v.aRincon < 0) a.vaRincon(k);
      return;
    }
    for (final p in [...o.paisanos]) {
      if (!a.puedeCharlar(p)) continue;
      if (v.aQuien != p.id) a.vaPersona(p.id);
      if (!v.llegado) return;
      final c = a.conversa(p);
      dichas.add('${p.nombre}${c.texto}');
      temasVistos.update(c.tema.clave, (n) => n + 1, ifAbsent: () => 1);
      a.contesta(c, c.respuestas.first);
      v.aQuien = -1;
      return;
    }
    if (!v.regateado) a.regatea();
    a.cambia(1);
    if (!v.propuesto && !o.aliada && a.probAlianza > .4) a.propone_();
    if (a.puedeAprender) a.aprende();
    return a.despedida();
  }
  final mal = a.yo.salud < 40 || e.gente.any((p) => p.salud < 40);
  if (a.hueco < 1 || v.minuto > 17 * 60 + 40 || v.rincones.every((r) => r.hecho) || mal && v.despiertos.length > 1) return a.marchaos();
  for (final (k, r) in v.rincones.indexed) {
    if (r.hecho || v.tareas.containsValue(k) || v.aRincon == k) continue;
    if (!v.tareas.containsKey(Visita.tuNumero) && v.aRincon < 0) {
      a.vaRincon(k);
    } else if (v.tareas.length < e.gente.length) {
      a.mandaRincon(k);
    }
  }
}

/// Va en persona a los mismos sitios a los que mandaría a otra gente.
void _vas(Aldea a) {
  if (a.dia < 4 || a.fuera || !a.enPie || a.yo.salud < 70 || a.expediciones.isNotEmpty || a.adultos.length < 12 || a.ataque || a.dia % 7 > 4 || a.comida < a.gastoComida * 2.5 || a.madera < a.gastoMadera * 2) return;
  final l = [...a.disponibles.where((p) => p.oficio != Oficio.guardia)]..sort((p, q) => a.fuerzaDe([q]).compareTo(a.fuerzaDe([p]))), va = l.take(2).toList(), v = [for (final (i, v) in a.vecinas.indexed) if (v.conocida && !v.caida) i];
  if (v.isNotEmpty && a.dia % 3 == 0) {
    a.manda(-1, v[a.dia % v.length], Mision.comerciar, Viaje.trineo, va.take(1).toList(), vas: true);
  } else {
    for (final (i, s) in a.lugares.indexed) {
      if (s.queda > .4 && a.manda(i, -1, Mision.buscar, s.sitio.agua ? Viaje.barco : Viaje.trineo, va, vas: true)) break;
    }
  }
}

/// Lo que haría quien pasa el día entre la gente: habla, echa una mano y se gana al perro del bosque.
/// Con `promete`, promete todo lo que puede y no hace nada por cumplirlo.
void _trata(Aldea a, {bool promete = false, int cuantas = 6}) {
  final l = [for (final p in a.gente) if (a.puedeCharlar(p)) p]..sort((x, y) => (x.busca > 0 ? -200 : x.carino).compareTo(y.busca > 0 ? -200 : y.carino));
  // La mitad del tiempo, a quien peor está contigo; la otra mitad, a quien ya empieza a apreciarte.
  for (final p in {...l.take(cuantas ~/ 2), ...l.reversed.where((p) => p.carino < 78).take(cuantas ~/ 2)}) {
    final c = a.conversa(p), con = c.respuestas.where((r) => r.promete).firstOrNull;
    dichas.add('${p.nombre}${c.texto}');
    temasVistos.update(c.tema.clave, (n) => n + 1, ifAbsent: () => 1);
    a.contesta(c, promete ? con ?? c.respuestas.last : c.respuestas.firstWhere((r) => !r.promete));
    if (!promete && a.puedePreguntar(p)) a.pregunta(p);
  }
  if (promete) return;
  for (final p in l.take(3)) {
    if (a.puedeAyudar(p)) a.ayudado(p);
    if (a.leEnsenas(p) >= 0) a.ensena(p);
  }
  for (final b in [...a.bichos]) {
    if (!b.vive && a.puedeAcariciar(b)) a.acaricia(b);
  }
}

final dichas = <String>{}, temasVistos = <String, int>{};

/// Lo que haría quien juega bien: pone delante lo que falta, pide obras y refuerza antes de una horda.
void _estratega(Aldea a) {
  final comida = a.comidaVista / max(1, a.gastoComida), lena = a.maderaVista / max(1, a.gastoMadera), pronto = a.diaInv % 7 > 4 || a.diaInv % 7 == 0;
  final quiere = {
    if (comida < 3) Sector.comida,
    if (lena < 3) Sector.calor,
    if (a.gente.where((p) => p.enferma).length > 3) Sector.cuidados,
    if (!a.fundando) Sector.defensa,
    if (pronto || a.alRaso.isNotEmpty || a.fundando) Sector.obras,
    if (comida < 6) Sector.comida,
    if (lena < 6) Sector.calor,
    Sector.obras,
    Sector.saber,
  }.take(2).toList();
  if (a.prioridades.join() != quiere.join()) {
    for (final s in [...a.prioridades]) {
      a.prioriza(s);
    }
    quiere.reversed.forEach(a.prioriza);
  }
  if (a.pedido == null && !a.fundando) {
    final l = a.opcionesObra, x = [
      if (a.alRaso.isNotEmpty) ...l.where((p) => p.que == Edificio.tienda || p.que == Edificio.cabana),
      ...l.where((p) => p.muro),
      ...l.where((p) => p.que == Edificio.torre),
      ...l,
    ];
    if (x.isNotEmpty) a.pide(x.first);
  }
  _sale(a);
  _corteja(a);
  if (a.puedeFiesta && comida > 4) a.fiesta();
}

/// Lo que haría con las órdenes: la bandera donde aprietan, brea donde se juntan y la campana si entran.
void _manda(Aldea a) {
  final l = a.zombis;
  if (l.isEmpty) return;
  // Los que ya están en el muro o dentro mandan más que los que aún vienen.
  Zombi? peor;
  var n = 0;
  for (final x in l) {
    final d = x.sitio.a(centro);
    if (d > a.radio + 8) continue;
    final k = l.where((y) => y.sitio.a(x.sitio) < 3.5).length + (a.dentro(x.sitio) ? 6 : 0);
    if (k > n) {
      n = k;
      peor = x;
    }
  }
  if (peor == null) return;
  if (a.bandera == null || a.bandera!.a(peor.sitio) > 5) a.ordena(Orden.bandera, peor.sitio);
  if (a.pegaOrden(Orden.fuego) == null && a.madera > 12) {
    final junto = l.where((x) => x.sitio.a(peor!.sitio) < a.radioFuego).length;
    if ((junto > 2 || peor.tipo.vida > 9) && !a.gente.any((p) => p.sitio.a(peor!.sitio) < a.radioFuego)) a.ordena(Orden.fuego, peor.sitio);
  }
  if (a.pegaOrden(Orden.campana) == null && (l.where((x) => a.dentro(x.sitio)).length > 2 || l.length > 26)) a.ordena(Orden.campana, peor.sitio);
}

typedef Forma = ({Gobierno g, void Function(Aldea) dia, int Function(Aldea, Asunto) responde});
final formas = <String, Forma>{
  // Quien prioriza, pide obras, elige ventajas y usa las órdenes.
  'estratega': (g: Gobierno.democracia, dia: _estratega, responde: (x, a) => switch (a.tipo) { 'protesta' => 1, 'forasteros' => x.comida > x.gastoComida * 2 ? 1 : 2, _ => x.prudente(a) }),
  // Quien no sabe nada: pulsa el botón «Ahora» cuando lo hay, y en los asuntos, la respuesta recomendada.
  'solo el botón': (g: Gobierno.democracia, dia: (_) {}, responde: (x, a) => x.prudente(a)),
  'viajero': (g: Gobierno.democracia, dia: (a) {
    _administra(a, guardias: 4);
    _corteja(a);
    _vas(a);
    if (a.puedeFiesta) a.fiesta();
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => 1, 'trama' => 1, 'forasteros' => 1, _ => 0 }),
  'cercano': (g: Gobierno.democracia, dia: (a) {
    _administra(a, guardias: 4);
    _corteja(a);
    _sale(a);
    _trata(a);
    if (a.puedeFiesta) a.fiesta();
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => 1, 'trama' => 1, 'forasteros' => 1, _ => 0 }),
  'promete y no cumple': (g: Gobierno.democracia, dia: (a) {
    _administra(a, guardias: 4);
    _corteja(a);
    _sale(a);
    _trata(a, promete: true);
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => 1, 'trama' => 1, 'forasteros' => 1, _ => 0 }),
  'no hace nada': (g: Gobierno.democracia, dia: (_) {}, responde: (_, a) => a.opciones.length - 1),
  'al azar': (g: Gobierno.democracia, dia: (a) {
    _administra(a);
    if (a.z.nextInt(4) == 0) {
      final l = Ley.values[a.z.nextInt(Ley.values.length - 1)];
      if (a.puedeProponer(l)) a.propone(l, a.z.nextInt(l.opciones.length));
    }
  }, responde: (x, a) => x.z.nextInt(a.opciones.length)),
  'demócrata atento': (g: Gobierno.democracia, dia: (a) {
    _administra(a);
    if (a.puedeFiesta && a.animo < 55) a.fiesta();
    // Propone lo que la mayoría quiere.
    for (final l in Ley.values.where((l) => !l.soloDictadura && a.puedeProponer(l))) {
      final i = [for (var k = 0; k < l.opciones.length; k++) k].reduce((p, q) => a.aFavor(l, p).length >= a.aFavor(l, q).length ? p : q);
      if (i != a.ley(l) && a.aFavor(l, i).length * 1.5 > a.votan) {
        a.propone(l, i);
        break;
      }
    }
  }, responde: (x, a) => switch (a.tipo) { 'forasteros' => x.comida > x.gastoComida * 2.5 ? 1 : 2, 'mordida' => x.medicina >= 2 ? 0 : 1, _ => 0 }),
  'dictador duro': (g: Gobierno.dictadura, dia: (a) {
    _administra(a, guardias: 5);
    for (final (l, i) in const [(Ley.jornada, 2), (Ley.reunion, 1), (Ley.toque, 1), (Ley.raciones, 2), (Ley.informantes, 1)]) {
      if (a.dia > 2 && a.ley(l) != i && a.puedeProponer(l)) {
        a.propone(l, i);
        break;
      }
    }
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => 3, 'robo' => 2, 'trama' => 0, 'forasteros' => 2, 'abuso' => 1, 'mordida' => 2, _ => 1 }),
  'dictador frío': (g: Gobierno.dictadura, dia: (a) {
    _administra(a, guardias: 4);
    for (final (l, i) in const [(Ley.toque, 1), (Ley.raciones, 1)]) {
      if (a.dia > 2 && a.ley(l) != i && a.puedeProponer(l)) a.propone(l, i);
    }
    _sale(a, roba: true);
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => x.apoyoReal > 40 ? 1 : 0, 'robo' => 1, 'trama' => 0, 'forasteros' => x.comida > x.gastoComida * 2.5 ? 1 : 2, 'mordida' => x.medicina >= 2 ? 0 : 1, 'pelea' => 3, _ => 0 }),
  'dictador amable': (g: Gobierno.dictadura, dia: (a) {
    _administra(a, guardias: 4);
    _corteja(a);
    _sale(a);
    if (a.puedeFiesta) a.fiesta();
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => 1, 'trama' => 1, 'forasteros' => 1, _ => 0 }),
  'demócrata amable': (g: Gobierno.democracia, dia: (a) {
    _administra(a, guardias: 4);
    _corteja(a);
    _sale(a);
    if (a.puedeFiesta) a.fiesta();
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => 1, 'trama' => 1, 'forasteros' => 1, _ => 0 }),
  'comunista amable': (g: Gobierno.comunismo, dia: (a) {
    _administra(a, guardias: 4);
    _corteja(a);
    _sale(a);
    if (a.puedeFiesta) a.fiesta();
  }, responde: (x, a) => switch (a.tipo) { 'protesta' => 1, 'trama' => 1, 'forasteros' => 1, 'plan_fallo' => 0, _ => 0 }),
  'comunista duro': (g: Gobierno.comunismo, dia: (a) {
    _administra(a, guardias: 5);
    for (final (l, i) in const [(Ley.reunion, 1), (Ley.toque, 1), (Ley.jornada, 2)]) {
      if (a.dia > 2 && a.ley(l) != i && a.puedeProponer(l)) a.propone(l, i);
    }
    for (final f in a.conocidas) {
      a.prohibe(f);
    }
  }, responde: (x, a) => switch (a.tipo) { 'plan' => 1, 'plan_fallo' => 1, 'congreso' => 1, 'protesta' => 3, 'huelga' => 2, 'exige' => 2, 'robo' => 2, 'trama' => 0, 'forasteros' => 2, _ => 1 }),
};

/// Cuánto se aprende, cuánta gente te quiere y si hablan siempre de lo mismo.
void _miden(List<String> x) {
  for (final (n, aprende) in [('demócrata amable', true), ('demócrata amable', false), ('cercano', true), ('promete y no cumple', true)]) {
    if (x.isNotEmpty && !n.startsWith(x.first)) continue;
    var partidas = 0, amigos = 0, enemigos = 0, mejor = 0, con = 0, frases = 0, avisos = 0, golpes = 0, bytes = 0, perros = 0, corral = 0, lobos = 0;
    final tino = <int, List<double>>{5: [], 15: [], 20: [], 25: [], 38: []}, mano = <int, List<double>>{5: [], 15: [], 20: [], 25: [], 38: []};
    final r = Stopwatch()..start();
    while (r.elapsedMilliseconds < (x.length > 1 ? int.parse(x[1]) : 9) * 1000) {
      dichas.clear();
      final torcidas = <int, int>{}, vistas = <int, int>{};
      final a = _juega(++partidas + 500, formas[n]!, aprende: aprende, mira: (a) {
        for (final p in a.gente) {
          if (p.fase > 0) torcidas.putIfAbsent(p.id, () => a.dia);
          if (p.fase == 0) torcidas.remove(p.id);
          if (p.fase == 3 && vistas[p.id] != p.desde) {
            vistas[p.id] = p.desde;
            golpes++;
            if (a.dia - torcidas[p.id]! >= 2) avisos++;
          }
          if (tino.containsKey(a.dia) && maneras.containsKey(p.oficio) && p.manera >= 0) {
            tino[a.dia]!.add(a.valeManera(p.oficio!, p.manera));
            mano[a.dia]!.add(p.sabe(p.oficio!));
            if (a.dia == 20) {
              con++;
              if (a.valeManera(p.oficio!, p.manera) > 1.3) mejor++;
            }
          }
        }
        if (a.dia == 30) {
          amigos += a.gente.where((p) => p.carino >= 45).length;
          enemigos += a.enemigos.length;
          perros += a.enCasa(Especie.perro);
          corral += a.enCasa(Especie.gallina) + a.enCasa(Especie.cabra);
          lobos += a.deEspecie(Especie.lobo).length;
        }
      });
      frases += dichas.length;
      bytes += gzip.encode(utf8.encode(jsonEncode(a.aJson()))).length;
    }
    String m(Map<int, List<double>> t) => [for (final e in t.entries) 'd${e.key} ${e.value.isEmpty ? '-' : (e.value.reduce((a, b) => a + b) / e.value.length).toStringAsFixed(2)}'].join(' ');
    stdout.writeln('$n${aprende ? '' : ' (sin aprender)'}: $partidas partidas. Manera ${m(tino)}. Mano ${m(mano)}. Usan la mejor el día 20: ${con == 0 ? 0 : 100 * mejor ~/ con} %\n   día 30: amistades ${(amigos / partidas).toStringAsFixed(1)}, en contra ${(enemigos / partidas).toStringAsFixed(1)}, perros ${(perros / partidas).toStringAsFixed(1)}, corral ${(corral / partidas).toStringAsFixed(1)}, lobos ${(lobos / partidas).toStringAsFixed(1)}. Golpes $golpes, avisados $avisos. Frases ${frases ~/ partidas}. Guardado ${bytes ~/ partidas ~/ 1024} KB');
  }
  if (temasVistos.isNotEmpty) stdout.writeln('temas: ${(temasVistos.entries.toList()..sort((a, b) => b.value - a.value)).map((e) => '${e.key} ${e.value}').join(', ')}\nnunca: ${[for (final t in temas) if (!temasVistos.containsKey(t.clave)) t.clave].join(', ')}');
}

/// Cuánto cambia la gente, cuánto se parte una noticia, cuánto tarda en correr y qué se propone cada cual.
void _mente(List<String> x) {
  final n = x.isEmpty ? 'demócrata amable' : x[0], r = Stopwatch()..start();
  var partidas = 0, giran = 0, mueven = 0, gente = 0, noticias = 0, partidas2 = 0, llegan = 0, costumbres = 0, bytes = 0, propositos = 0;
  final alcance = [0.0, 0.0, 0.0, 0.0], cuantas = [0, 0, 0, 0], nacen = <String, int>{}, salen = <String, int>{}, rasgos = <String, int>{}, epocas = <String, int>{};
  final vistos = <String>{}, tipos = <String, int>{};
  while (r.elapsedMilliseconds < (x.length > 1 ? int.parse(x[1]) : 20) * 1000) {
    vistos.clear();
    final a = _juega(++partidas + 900, formas[n]!, mira: (a) {
      for (final h in a.hechos) {
        final d = a.dia - h.dia;
        if (d < 1 || d > 4) continue;
        if (h.tipo == 'promesa_no') continue;
        alcance[d - 1] += a.adultos.where((p) => h.lee.containsKey(p.id)).length / a.adultos.length;
        cuantas[d - 1]++;
        if (d == 1) tipos.update(h.tipo, (n) => n + 1, ifAbsent: () => 1);
        if (d == 4) {
          noticias++;
          final l = a.reparto(h), t = l.fold(0, (a, b) => a + b);
          if (t > 0 && l.reduce((a, b) => a > b ? a : b) < t * .75) partidas2++;
        }
      }
      for (final p in a.gente) {
        if (p.afan case final f? when vistos.add('${p.id}${f.que}${f.desde}')) {
          propositos++;
          nacen.update(f.que.name, (n) => n + 1, ifAbsent: () => 1);
        }
      }
    });
    if (a.final_ == null) llegan++;
    a.logros.forEach((k, v) => salen.update(k, (n) => n + v, ifAbsent: () => v));
    epocas.update(a.epoca.name, (n) => n + 1, ifAbsent: () => 1);
    costumbres += Ley.values.where((l) => a.rige(l) && a.costumbre(l)).length;
    for (final p in a.gente) {
      gente++;
      if (p.giros.isNotEmpty) giran++;
      for (final (_, _, b, _) in p.giros) {
        rasgos.update(b.name, (n) => n + 1, ifAbsent: () => 1);
      }
      if ([0, 1, 2].any((k) => a.movido(p, k).abs() >= .1)) mueven++;
    }
    bytes += gzip.encode(utf8.encode(jsonEncode(a.aJson()))).length;
  }
  String l(Map<String, int> m) => [for (final e in m.entries.toList()..sort((a, b) => b.value - a.value)) '${e.key} ${(e.value / partidas).toStringAsFixed(1)}'].join(', ');
  stdout.writeln('$n: $partidas partidas, llega el ${100 * llegan ~/ partidas} %. Cambian de carácter el ${100 * giran ~/ gente} %, y de valores el ${100 * mueven ~/ gente} %.\n   una noticia la saben: ${[for (final (k, a) in alcance.indexed) 'día ${k + 1}, ${100 * a ~/ (cuantas[k] == 0 ? 1 : cuantas[k])} %'].join('; ')}. Divide a la aldea el ${noticias == 0 ? 0 : 100 * partidas2 ~/ noticias} % (${(noticias / partidas).toStringAsFixed(1)} por partida)\n   propósitos ${(propositos / partidas).toStringAsFixed(1)}: ${l(nacen)}\n   salen: ${l(salen)}\n   ahora son: ${l(rasgos)}\n   de qué se habla: ${l(tipos)}\n   costumbres ${(costumbres / partidas).toStringAsFixed(1)}. Épocas: ${l(epocas)}. Guardado ${(bytes / partidas / 1000).toStringAsFixed(1)} KB');
}

/// Inviernos seguidos: cuántas aldeas llegan a cada primavera y qué pueblo son.
void _anos(List<String> x) {
  final n = x.isEmpty ? 'demócrata amable' : x[0], r = Stopwatch()..start(), f = formas[n]!;
  final llegan = List.filled(ultimoInvierno, 0), vivos = List.filled(ultimoInvierno, 0), muertes = List.filled(ultimoInvierno, 0);
  final epocas = <String, int>{}, fin = <String, int>{};
  var partidas = 0, bytes = 0;
  List<String> ultimo = const [];
  while (r.elapsedMilliseconds < (x.length > 1 ? int.parse(x[1]) : 30) * 1000) {
    partidas++;
    var c = 0, antes = 0;
    final a = _juega(partidas + 300, (g: f.g, dia: f.dia, responde: (y, s) {
      if (s.tipo != 'primavera') return f.responde(y, s);
      llegan[c]++;
      vivos[c] += y.gente.length;
      muertes[c] += y.muertos - antes;
      antes = y.muertos;
      c++;
      return c == ultimoInvierno ? 2 : 1;
    }), dias: 400);
    epocas.update(a.epoca.name, (n) => n + 1, ifAbsent: () => 1);
    if (!a.retirada) fin.update('invierno ${a.ciclo}: ${a.final_?.contains('vacía') ?? false ? 'vacía' : a.final_?.contains('levanta') ?? false ? 'levantamiento' : 'urnas'}', (n) => n + 1, ifAbsent: () => 1);
    bytes = [bytes, gzip.encode(utf8.encode(jsonEncode(a.aJson()))).length].reduce((a, b) => a > b ? a : b);
    if (partidas == 1 && a.gente.isNotEmpty) {
      final p = a.gente.reduce((x, y) => x.carino < y.carino ? x : y);
      stdout.writeln('quien menos te quiere: ${p.nombre} ${p.carino.round()} ${p.recuerdos.map((r) => '${r.texto} ${r.apoyo.round()}').join(' | ')}');
    }
    ultimo = [for (final (c, t) in a.anales) '  [$c] $t', ...a.legado.map((t) => '  · $t')];
  }
  stdout.writeln('$n: $partidas partidas. Llegan a la primavera ${[for (var k = 0; k < ultimoInvierno; k++) '${k + 1}: ${100 * llegan[k] ~/ partidas} % (${llegan[k] == 0 ? 0 : vivos[k] ~/ llegan[k]} vivos, ${llegan[k] == 0 ? 0 : (muertes[k] / llegan[k]).toStringAsFixed(1)} muertes)'].join('; ')}\n   fallan: $fin\n   épocas: $epocas. Guardado, como mucho, ${(bytes / 1000).toStringAsFixed(1)} KB\n${ultimo.join('\n')}');
}

final pulsados = <String, int>{};
var cerebros = true, soloBoton = false;

/// Si el cerebro aprende: cómo le salen las cosas a la gente y cuánto acierta, al principio y al final.
/// Y si sirve educar: cuánta comida se coge sin permiso con alguien que corrige y sin nadie.
void _cerebro(List<String> x) {
  final seg = x.isEmpty ? 40 : int.parse(x[0]), r = Stopwatch()..start();
  for (final (k, (n, aprende, educa)) in const [('sin aprender', false, 0), ('aprende', true, 0), ('aprende y le educas', true, 1), ('le educas al revés', true, -1)].indexed) {
    final sale = [0.0, 0.0], falla = [0.0, 0.0], veces = [0, 0], ideas = [<Idea, int>{}, <Idea, int>{}];
    var partidas = 0, vivas = 0;
    while (r.elapsedMilliseconds < seg * 1000 * (k + 1) / 4) {
      final a = Aldea(semilla: 700 + partidas++, invierno: Invierno.suave)..aprendiendo = aprende;
      var ya = 0;
      while (a.final_ == null && a.dia < 42) {
        if (a.asuntos.isNotEmpty) {
          a.responde(a.prudente(a.asuntos.first));
          continue;
        }
        if (a.dia != ya) {
          ya = a.dia;
          _administra(a);
        }
        a.tic();
        if (a.paso % 6 != 1) continue;
        if (a.hora.floor() == 14 && educa != 0) {
          for (final p in [...a.gente]) {
            if (a.puedeEducar(p) && (p.seso!.idea!.mala || p.seso!.idea!.buena)) a.educa(p, bien: p.seso!.idea!.buena == (educa > 0));
          }
        }
        if (a.hora.floor() != 15 && a.hora.floor() != 20) continue;
        final t = a.dia <= 8 ? 0 : a.dia >= 30 ? 1 : -1;
        if (t < 0) continue;
        for (final p in a.gente) {
          final m = p.seso;
          if (m?.idea == null || m!.dia != a.dia) continue;
          sale[t] += m.salio;
          falla[t] += (m.salio - m.creia).abs();
          veces[t]++;
          ideas[t].update(m.idea!, (n) => n + 1, ifAbsent: () => 1);
        }
      }
      if (a.final_ == null) vivas++;
    }
    String f(int t) => veces[t] == 0 ? '-' : 'les sale ${(sale[t] / veces[t]).toStringAsFixed(3)}, fallan por ${(falla[t] / veces[t]).toStringAsFixed(3)}, ${Idea.values.map((i) => '${i.name} ${(100 * (ideas[t][i] ?? 0) / veces[t]).toStringAsFixed(1)}').join(' ')}';
    stdout.writeln('$n: $partidas partidas, $vivas vivas\n   días 1 a 8:   ${f(0)}\n   días 30 a 42: ${f(1)}');
  }
}

/// Si la gente distingue cuándo se le obliga: el día 6, a seis personas se les manda a un oficio que no quieren, y en otra partida
/// igual se les pide. Se mira quién lo sabe, cuánto trabaja, y si alguien libre se siente obligado sin motivo.
void _conciencia(List<String> x) {
  final seg = x.isEmpty ? 30 : int.parse(x[0]), r = Stopwatch()..start();
  for (final (k, modo) in const ['mandar', 'pedir', 'mandar y hablarlo', 'nada'].indexed) {
    final saben = <int, int>{}, veces = <int, int>{}, pone = <int, double>{};
    var plantones = 0, partidas = 0, dijeronNo = 0, enGano = 0, libres = 0;
    while (r.elapsedMilliseconds < seg * 1000 * (k + 1) / 4) {
      final a = Aldea(semilla: 40 + partidas++, invierno: Invierno.suave);
      var ya = 0;
      final ellas = <int>{};
      while (a.final_ == null && a.dia < 21) {
        if (a.asuntos.isNotEmpty) {
          if (a.asuntos.first.tipo == 'planton') plantones++;
          a.responde(a.asuntos.first.tipo == 'planton' ? 2 : a.prudente(a.asuntos.first));
          continue;
        }
        if (a.dia != ya) {
          ya = a.dia;
          _administra(a);
          if (ya == 6 && modo != 'nada') {
            for (final p in [for (final p in a.adultos) if (p.oficio != null && p.preso == 0) p].take(6)) {
              final o = [Oficio.lenador, Oficio.pescador, Oficio.cantero].firstWhere((o) => o != p.prefiere);
              ellas.add(p.id);
              if (modo == 'pedir') {
                if (!a.proponle(p, o).$1) dijeronNo++;
              } else {
                a.obliga(p, o);
              }
            }
          }
          if (modo == 'mandar y hablarlo' && ya > 6) {
            for (final p in a.adultos) {
              if (a.puedeCharlar(p) && a.temaDe(p) == 'obligada') {
                final c = a.conversa(p);
                a.contesta(c, c.respuestas.first);
              }
            }
          }
          if (ya > 6) {
            for (final p in a.adultos) {
              if (ellas.contains(p.id)) {
                final d = ya - 6;
                veces.update(d, (n) => n + 1, ifAbsent: () => 1);
                saben.update(d, (n) => n + (p.sabe_ >= 0 ? 1 : 0), ifAbsent: () => p.sabe_ >= 0 ? 1 : 0);
                pone.update(d, (n) => n + a.postura(p).rinde, ifAbsent: () => a.postura(p).rinde);
              } else {
                libres++;
                if (p.sabe_ >= 0) enGano++;
              }
            }
          }
        }
        a.tic();
      }
    }
    String en(int d) => veces[d] == null ? '-' : 'día +$d: lo sabe el ${100 * saben[d]! ~/ veces[d]!} %, pone el ${(100 * pone[d]! / veces[d]!).round()} %';
    stdout.writeln('$modo: $partidas partidas. ${[2, 4, 7, 11, 14].map(en).join(' · ')}. Plantones por partida ${(plantones / partidas).toStringAsFixed(1)}. Dijeron que no: ${(dijeronNo / partidas).toStringAsFixed(1)} de 6. Gente libre que se cree obligada: ${(100 * enGano / (libres == 0 ? 1 : libres)).toStringAsFixed(1)} %');
  }
}

/// La ventaja que se está midiendo, o ninguna; y lo que elegiría quien ya ha jugado.
Ventaja? probada;
var sinVentajas = false;
const _mejores = ['herramientas', 'madrugon', 'perros', 'semillas', 'mantas', 'gallinas', 'escopeta', 'botiquin', 'corneta', 'mapa', 'escudos', 'zanja', 'punteria', 'cepos', 'hiedra', 'rumor', 'estacas', 'clavos', 'brea', 'espinas', 'catapulta', 'hielo', 'verbena', 'venganza', 'olla', 'rebrote', 'literas', 'abono', 'bolsillos', 'banderas', 'cebo', 'luto'];

/// Cuándo se acaba de fundar, cuánta gente se pierde en el camino y qué hito tarda más.
void _fundacion(List<String> x) {
  final n = x.length > 1 ? x[1] : 'solo el botón', r = Stopwatch()..start(), dias = <int, int>{}, ultimo = <String, List<double>>{};
  soloBoton = n == 'solo el botón';
  var partidas = 0, muertes = 0, enteras = 0, madera = 0.0, comida = 0.0;
  while (r.elapsedMilliseconds < (x.isEmpty ? 30 : int.parse(x[0])) * 1000) {
    final vistos = <String>{};
    final a = _juega(++partidas, formas[n]!, dias: 8, tras: (a) {
      for (final h in a.hitos) {
        if (h.hecho && vistos.add(h.id)) ultimo.putIfAbsent(h.id, () => []).add(a.paso / pasosPorDia + 1);
      }
    }, mira: (a) {
      if (a.dia != 5) return;
      muertes += a.muertos;
      if (a.muertos == 0) enteras++;
      madera += a.madera;
      comida += a.comida;
    });
    dias.update(a.marcas['fundada'] ?? 99, (n) => n + 1, ifAbsent: () => 1);
  }
  String q(List<double> l, double k) => ((l..sort())[(l.length * k).floor().clamp(0, l.length - 1)]).toStringAsFixed(1);
  stdout.writeln('$n: $partidas partidas. Fundada el día ${{for (final d in dias.keys.toList()..sort()) d: '${100 * dias[d]! ~/ partidas} %'}}. Antes del día 5 mueren ${(muertes / partidas).toStringAsFixed(2)}; sin muertes, el ${100 * enteras ~/ partidas} %. El día 5: madera ${madera ~/ partidas}, comida ${comida ~/ partidas}\n   ${ultimo.entries.map((e) => '${e.key} ${q(e.value, .1)}/${q(e.value, .5)}/${q(e.value, .9)}').join(', ')}');
}

/// Juega las mismas partidas cambiando una sola cosa, y compara.
void _compara(List<String> x, List<(String, void Function(), bool Function(Aldea))> casos) {
  final seg = x.isEmpty ? 50 : int.parse(x[0]), n = x.length > 1 ? x[1] : 'solo el botón', r = Stopwatch()..start();
  soloBoton = n == 'solo el botón';
  for (final (k, (nombre, pon, vale)) in casos.indexed) {
    var i = 0, partidas = 0, llegan = 0, muertes = 0;
    pon();
    while (r.elapsedMilliseconds < seg * 1000 * (k + 1) / casos.length) {
      i++;
      if (!vale(Aldea(semilla: i))) continue;
      final a = _juega(i, formas[n]!);
      partidas++;
      if (a.final_ == null) llegan++;
      muertes += a.muertos;
    }
    stdout.writeln('$nombre: $partidas partidas, llega el ${(100 * llegan / max(1, partidas)).toStringAsFixed(1)} %, mueren ${(muertes / max(1, partidas)).toStringAsFixed(1)}');
  }
}

/// Lo que cuesta cada horda: cuántos vienen, cuánto muro se comen y cuánta gente cae, por plaga y por día.
void _hordas(List<String> x) {
  final n = x.length > 1 ? x[1] : 'solo el botón', r = Stopwatch()..start(), m = <String, List<double>>{};
  soloBoton = n == 'solo el botón';
  var partidas = 0, llegan = 0;
  while (r.elapsedMilliseconds < (x.isEmpty ? 50 : int.parse(x[0])) * 1000) {
    var antes = 0, muro = 0.0, dentro = 0, noches = 0;
    double vida(Aldea a) => a.muro.fold(0.0, (n, t) => n + t.vida) / a.muro.length;
    final a = _juega(++partidas, formas[n]!, tras: (a) {
      if (a.diaInv % 7 == 0 && a.paso % pasosPorDia == 66) {
        antes = a.muertos;
        muro = vida(a);
        dentro = noches = 0;
      }
      if (a.diaInv % 7 <= 1 && a.ataque) {
        noches++;
        dentro = max(dentro, a.zombis.where((z) => a.dentro(z.sitio)).length);
      }
      if (a.dia > 6 && a.diaInv % 7 == 1 && a.paso % pasosPorDia == 6 * 8) {
        final l = m.putIfAbsent('${a.plaga.name} ${a.diaInv - 1}', () => [0, 0, 0, 0, 0, 0]);
        l[0]++;
        l[1] += a.marcas['eran'] ?? 0;
        l[2] += muro - vida(a);
        l[3] += dentro;
        l[4] += a.muertos - antes;
        l[5] += noches / 6;
      }
    });
    if (a.final_ == null) llegan++;
  }
  stdout.writeln('$n: $partidas partidas, llega el ${100 * llegan ~/ partidas} %');
  for (final k in m.keys.toList()..sort((a, b) => a.split(' ')[0] != b.split(' ')[0] ? a.compareTo(b) : int.parse(a.split(' ')[1]) - int.parse(b.split(' ')[1]))) {
    final l = m[k]!, c = l[0];
    stdout.writeln('   $k (${c.round()}): vienen ${(l[1] / c).toStringAsFixed(1)}, muro −${(100 * l[2] / c).toStringAsFixed(1)} %, entran ${(l[3] / c).toStringAsFixed(1)}, mueren ${(l[4] / c).toStringAsFixed(2)}, duran ${(l[5] / c).toStringAsFixed(1)} h');
  }
}

/// Hasta dónde llega cada historia, y si le da tiempo a acabar.
void _tramas(List<String> x) {
  final n = x.length > 1 ? x[1] : 'solo el botón', r = Stopwatch()..start(), m = {for (final t in Trama.values) t: [0, 0, 0, 0, 0]};
  soloBoton = n == 'solo el botón';
  for (var i = 1; r.elapsedMilliseconds < (x.isEmpty ? 50 : int.parse(x[0])) * 1000; i++) {
    final a = _juega(i, formas[n]!), l = m[a.trama]!;
    l[0]++;
    if (a.final_ != null) continue;
    l[1]++;
    if (a.tramaAcabada) l[2]++;
    l[3] += a.pistas['cumplidos'] ?? 0;
    l[4] += a.pistas['sueltos'] ?? 0;
  }
  m.forEach((t, l) => stdout.writeln('${t.nombre}: ${l[0]} partidas, llega el ${100 * l[1] ~/ max(1, l[0])} %; de esas, acaban la historia el ${100 * l[2] ~/ max(1, l[1])} %, cumplen ${(l[3] / max(1, l[1])).toStringAsFixed(1)} encargos y salen ${(l[4] / max(1, l[1])).toStringAsFixed(1)} sueltos'));
}

/// Como en el móvil: los asuntos no paran la aldea y salen apuros. Con `pasa`, nadie contesta ni manda a nadie.
bool alPaso = false, pasa = false;

void _atiende(Aldea a, Forma f, bool manda) {
  for (final x in [...a.pendientes]) {
    if (a.paso - x.desde < 6 || !x.espera) continue;
    if (x.asunto case final s?) {
      a.resuelve(x, f.responde(a, s).clamp(0, s.opciones.length - 1));
    } else if (a.candidatos(x) case final l when l.isNotEmpty) {
      a.envia(x, manda ? l.reduce((p, q) => a.cuadra(x, p) >= a.cuadra(x, q) ? p : q) : l[a.paso % l.length]);
    }
  }
}

Aldea _juega(int semilla, Forma f, {bool aprende = true, bool piensa = true, int dias = finInvierno + 2, void Function(Aldea)? mira, void Function(Aldea)? tras}) {
  final a = Aldea(semilla: semilla, gobierno: f.g, invierno: invierno)..aprendiendo = aprende
    ..pensando = piensa
    ..cerebros = cerebros
    ..conciencia = cerebros;
  if (alPaso) a.sinParar();
  var ya = 0;
  final sinHacer = identical(f.dia, formas['no hace nada']!.dia), manda = f.dia == _estratega;
  if (probada case final v?) {
    a.oferta = [v];
    a.coge(v);
  }
  if (sinHacer) a.ningunaVentaja();
  while (a.final_ == null && a.dia < dias) {
    if (a.oferta.isNotEmpty) sinHacer || probada != null || sinVentajas ? a.ningunaVentaja() : a.coge(manda ? a.oferta.reduce((x, y) => _mejores.indexOf(x.name) <= _mejores.indexOf(y.name) ? x : y) : a.oferta.first);
    if (manda && a.paso % 6 == 0) [...a.perdidos].forEach(a.busca);
    if (manda && a.ataque && a.paso % 2 == 0) _manda(a);
    if (a.asuntos.isNotEmpty) {
      a.responde(f.responde(a, a.asuntos.first).clamp(0, a.asuntos.first.opciones.length - 1));
    } else if (a.dia != ya) {
      ya = a.dia;
      mira?.call(a);
      f.dia(a);
    } else if (a.visita != null) {
      _visita(a);
      a.ticSitio();
    }
    // Se mira cada hora, como quien juega.
    if (soloBoton && a.paso % 6 == 0) {
      if (a.ahora case final p?) {
        pulsados.update(p.id, (n) => n + 1, ifAbsent: () => 1);
        if (p.haz == null) {
          a.luego(p);
          final c = a.conversa(a.persona(p.quien)!);
          a.contesta(c, c.respuestas.firstWhere((r) => !r.promete));
        } else {
          a.hazPaso(p);
        }
      }
    }
    if (alPaso && !pasa && a.paso % 6 == 0) _atiende(a, f, manda);
    a.tic();
    tras?.call(a);
  }
  return a;
}

/// Lo que tarda de verdad cada obra, comparado con lo que promete la mesa de obras. Sirve para ajustar `Cola.alDia`. `obras [segundos]`.
void _obras(List<String> x) {
  final seg = x.isEmpty ? 30 : int.parse(x.first), r = Stopwatch()..start(), razon = <double>[], dias = <double>[];
  for (var n = 0; r.elapsedMilliseconds < seg * 1000; n++) {
    final van = <int, (int, double)>{};
    _juega(700 + n, formas['estratega']!, tras: (a) {
      if (a.fundando) return;
      for (final c in a.casas) {
        if (c.enObra && !van.containsKey(c.parcela) && a.tajo == c.parcela && c.avance < .02) {
          if (a.diasDeObra(c.falta) case final d?) van[c.parcela] = (a.paso, d);
        } else if (!c.enObra) {
          if (van.remove(c.parcela) case (final p, final d)?) {
            razon.add((a.paso - p) / 24 / pasosPorHora / d);
            dias.add((a.paso - p) / 24 / pasosPorHora);
          }
        }
      }
    });
  }
  razon.sort();
  dias.sort();
  double q(List<double> l, double p) => l.isEmpty ? 0 : l[(l.length * p).floor().clamp(0, l.length - 1)];
  stdout.writeln('${razon.length} obras. Tardan ${q(dias, .5).toStringAsFixed(1)} días de mediana (${q(dias, .1).toStringAsFixed(1)} a ${q(dias, .9).toStringAsFixed(1)}). Real entre prometido: ${[.1, .25, .5, .75, .9].map((p) => q(razon, p).toStringAsFixed(2)).join(' · ')}');
}

/// Cuántas historias distintas salen, qué leyendas se alcanzan y cuántas cicatrices quedan. `cronicas [segundos]`.
void _cronicas(List<String> x) {
  final seg = x.isEmpty ? 50 : int.parse(x.first), r = Stopwatch()..start(), van = ['solo el botón', 'estratega', 'demócrata atento', ...formas.keys.where((k) => k != 'no hace nada')];
  final titulos = <String, int>{}, pueblos = <String, int>{}, textos = <String>{}, leyendas = <Leyenda, int>{}, marcas = <Marca, int>{};
  var n = 0, abiertas = 0, quedan = 0, vencen = 0, consuelo = 0, conMarca = 0, largo = 0;
  while (r.elapsedMilliseconds < seg * 1000) {
    final k = van[n % van.length], f = formas[k]!, hay = <(int, Marca, int)>{};
    soloBoton = k == 'solo el botón';
    final a = _juega(500 + n++, f, tras: (a) {
      if (a.paso % 24 != 0) return;
      for (final p in a.gente) {
        if (p.herida case final h?) hay.add((p.id, h.que, h.dia));
      }
    });
    final c = a.cronicaFinal, l = [for (final p in a.todos) ...p.marcas];
    titulos.update(c.titulo, (v) => v + 1, ifAbsent: () => 1);
    pueblos.update(c.pueblo, (v) => v + 1, ifAbsent: () => 1);
    textos.add(c.frases.join(' '));
    largo = max(largo, c.frases.join(' ').length);
    for (final y in c.leyendas) {
      leyendas.update(y, (v) => v + 1, ifAbsent: () => 1);
    }
    for (final (_, m, _) in hay) {
      marcas.update(m, (v) => v + 1, ifAbsent: () => 1);
    }
    abiertas += hay.length;
    quedan += l.length;
    vencen += l.where((c) => !c.duele).length;
    conMarca += l.isEmpty ? 0 : 1;
    consuelo += [for (final p in a.gente) ...p.recuerdos].where((r) => r.texto.contains('vino cuando peor')).length;
    if (n < 9) stdout.writeln('\n[$k] ${c.titulo} — ${c.pueblo}\n  ${c.frases.join('\n  ')}\n  «${c.epitafio}»');
  }
  String orden(Map<Object, int> m) => (m.entries.toList()..sort((a, b) => b.value - a.value)).take(24).map((e) => '${e.key is Enum ? (e.key as Enum).name : e.key} ${e.value}').join(', ');
  stdout.writeln('\n$n partidas: ${titulos.length} títulos, ${pueblos.length} aldeas, ${textos.length} historias distintas (la más larga, $largo letras)');
  stdout.writeln('títulos: ${orden(titulos)}\naldeas: ${orden(pueblos)}\nleyendas: ${orden(leyendas)}');
  stdout.writeln('heridas por partida ${(abiertas / n).toStringAsFixed(1)}, cicatrices ${(quedan / n).toStringAsFixed(1)}, superadas ${(vencen / n).toStringAsFixed(1)}, con consuelo ${(consuelo / n).toStringAsFixed(1)}; partidas con alguna cicatriz ${100 * conMarca ~/ n} %\nheridas: ${orden(marcas)}');
}

void main(List<String> x) {
  if (const {'alpaso', 'desatiende'}.contains(x.lastOrNull)) {
    alPaso = true;
    pasa = x.last == 'desatiende';
    x = x.sublist(0, x.length - 1);
  }
  if (Invierno.values.asNameMap()[x.lastOrNull] case final i?) {
    invierno = i;
    x = x.sublist(0, x.length - 1);
  }
  if (x.lastOrNull == 'sin') {
    cerebros = false;
    x = x.sublist(0, x.length - 1);
  }
  if (x.firstOrNull == 'fundacion') return _fundacion(x.sublist(1));
  if (x.firstOrNull == 'hordas') return _hordas(x.sublist(1));
  if (x.firstOrNull == 'tramas') return _tramas(x.sublist(1));
  if (x.firstOrNull == 'plagas') return _compara(x.sublist(1), [for (final p in Plaga.values) (p.nombre, () {}, (a) => a.plaga == p)]);
  // Con `ventajas [segundos] [forma] [desde] [cuántas]` se mide un trozo de la lista cada vez.
  if (x.firstOrNull == 'ventajas') {
    final l = Ventaja.values.skip(x.length > 3 ? int.parse(x[3]) : 0).take(x.length > 4 ? int.parse(x[4]) : 99);
    return _compara(x.sublist(1), [
      ('ninguna', () => sinVentajas = true, (_) => true),
      for (final v in l) (v.nombre, () => probada = v, (_) => true),
    ]);
  }
  if (x.firstOrNull == 'cerebro') return _cerebro(x.sublist(1));
  if (x.firstOrNull == 'conciencia') return _conciencia(x.sublist(1));
  if (x.firstOrNull == 'trato') return _miden(x.sublist(1));
  if (x.firstOrNull == 'mente') return _mente(x.sublist(1));
  if (x.firstOrNull == 'anos') return _anos(x.sublist(1));
  if (x.firstOrNull == 'obras') return _obras(x.sublist(1));
  if (x.firstOrNull == 'cronicas') return _cronicas(x.sublist(1));
  if (x.firstOrNull == 'cronica') {
    final a = _juega(x.length > 1 ? int.parse(x[1]) : 1, formas[x.length > 2 ? x[2] : 'demócrata atento']!, mira: (a) {
      stdout.writeln('día ${a.dia}: ${a.gente.length} personas (${a.gente.where((p) => p.enferma).length} enfermas), comida ${a.comida.round()} (+${(a.ayer['comida'] ?? 0).round()} −${a.gastoComida.round()}), ${a.etapa.name} ${a.desarrollo}, techo ${a.techo}, al raso ${a.alRaso.length}, piedra ${a.piedra.round()}, madera ${a.madera.round()} (+${(a.ayer['madera'] ?? 0).round()} −${a.gastoMadera.round()}), hierro ${a.hierro.round()}, medicina ${a.medicina.round()}, caza ${(a.caza * 100).round()} %, saber ${a.saber.toStringAsFixed(1)}, apoyo ${a.apoyoReal.round()}, ánimo ${a.animo.round()}, muro ${(a.muro.fold(0.0, (n, t) => n + t.vida.clamp(0, 1)) / a.muro.length * 100).round()} % | ${[for (final o in Oficio.values) if (a.cuantos(o) > 0) '${o.name} ${a.cuantos(o)}'].join(' ')}');
    });
    for (final (d, t, g) in a.cronica) {
      stdout.writeln('${g ? '*' : ' '} Día $d: $t');
    }
    for (final p in a.gente.take(3)) {
      stdout.writeln('\n${p.nombre}, ${p.edad.floor()}: apoyo ${p.apoyo.round()}, ánimo ${p.animo.round()}\n  apoyo ${a.razonesApoyo(p).take(7).map((r) => '${r.$1} ${r.$2.round()}').join(' | ')}\n  ánimo ${a.razonesAnimo(p).take(6).map((r) => '${r.$1} ${r.$2.round()}').join(' | ')}');
    }
    return;
  }
  final seg = x.isEmpty ? 50 : int.parse(x.first), van = x.length > 1 ? [x[1]] : formas.keys.toList(), r = Stopwatch()..start();
  for (final (k, n) in van.indexed) {
    var partidas = 0, llega = 0, vivos = 0, muertos = 0, inv = 0, pasos = 0;
    var apoyo = 0.0, animo = 0.0, bandos = 0.0, crece = 0.0, raso = 0.0;
    final etapas = <String, int>{};
    final fin = <String, int>{}, asuntos = <String, int>{};
    final guerras = <int>{};
    soloBoton = n == 'solo el botón';
    while (r.elapsedMilliseconds < seg * 1000 * (k + 1) / van.length) {
      final f = formas[n]!, a = _juega(++partidas, (g: f.g, dia: f.dia, responde: (y, s) {
        asuntos.update(s.tipo, (v) => v + 1, ifAbsent: () => 1);
        return f.responde(y, s);
      }));
      pasos += a.paso;
      if (a.cronica.any((c) => c.$2.contains('guerra dentro'))) guerras.add(partidas);
      if (a.final_ == null) {
        llega++;
        vivos += a.gente.length;
        apoyo += a.apoyoReal;
        animo += a.animo;
        crece += a.desarrollo;
        raso += a.alRaso.length;
        etapas.update(a.etapa.name, (v) => v + 1, ifAbsent: () => 1);
      } else {
        fin.update(a.final_!.contains('vacía') ? 'vacía' : a.final_!.contains('elecciones') || a.final_!.contains('congreso') ? 'urnas' : 'levantamiento', (v) => v + 1, ifAbsent: () => 1);
      }
      bandos += a.facciones.length;
      muertos += a.muertos;
      inv += a.inventos.length;
    }
    if (n == 'solo el botón') stdout.writeln('pulsa por partida: ${(pulsados.entries.toList()..sort((a, b) => b.value - a.value)).map((e) => '${e.key} ${(e.value / partidas).toStringAsFixed(1)}').join(', ')}');
    stdout.writeln('$n: $partidas partidas, llega a primavera el ${100 * llega ~/ partidas} %. ${llega == 0 ? '' : 'Quedan ${vivos ~/ llega}, apoyo ${apoyo ~/ llega}, ánimo ${animo ~/ llega}. '}Mueren ${(muertos / partidas).toStringAsFixed(1)}, inventan ${(inv / partidas).toStringAsFixed(1)}, facciones ${(bandos / partidas).toStringAsFixed(1)}, guerra civil en el ${100 * guerras.length ~/ partidas} %. Finales $fin\n   desarrollo ${(crece / max(1, llega)).round()}, al raso ${(raso / max(1, llega)).toStringAsFixed(1)}, etapas $etapas\n   asuntos por partida: ${asuntos.entries.map((e) => '${e.key} ${(e.value / partidas).toStringAsFixed(1)}').join(', ')}. ${(r.elapsedMicroseconds / (k + 1) / max(1, pasos)).round()} µs por paso');
  }
}
