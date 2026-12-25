/// El botón «Ahora»: siempre hay una frase que dice qué pasa y un botón que lo arregla.
///
/// Los pasos van de más a menos urgentes, y se enseña el primero que toque. Añadir uno es añadir una función a `_pasos`.
/// Un robot que solo pulsa este botón llega a la primavera: lo mide `herramientas/aldea.dart` con la forma «solo el botón».
library;

import 'aldea_reglas.dart';

class Paso {
  const Paso(this.id, this.icono, this.texto, this.boton, this.haz, {this.urge = false, this.quien = -1, this.lugar = -1, this.sitio, this.obra});
  final String id, icono, texto, boton;

  /// Lo que hace el botón. Devuelve lo que se cuenta después. Sin nada, la pantalla lleva a hablar con `quien`.
  final String Function(Aldea)? haz;
  final bool urge;

  /// Dónde mirar mientras se decide: alguien, o un sitio del valle.
  final int quien, lugar;

  /// O un punto de la aldea o del bosque: quienes se han perdido.
  final Punto? sitio;

  /// Si es algo que construir, qué. La pantalla deja elegir dónde; sin pantalla, lo hace `haz`.
  final Proyecto? obra;
}

extension Guia on Aldea {
  /// Lo que toca ahora, o nada si todo va bien.
  Paso? get ahora {
    if (fuera || final_ != null || gente.isEmpty || asuntos.isNotEmpty || ataque || guerra) return null;
    for (final f in _pasos) {
      final p = f(this);
      if (p != null && (marcas['luego_${p.id}'] ?? 0) <= dia) return p;
    }
    return null;
  }

  /// Hace lo que dice el paso, y no lo repite hasta mañana.
  String hazPaso(Paso p) {
    luego(p);
    return p.haz?.call(this) ?? '';
  }

  void luego(Paso p) => marcas['luego_${p.id}'] = dia + (const {'explora': 2, 'faccion': 2, 'obra': 2}[p.id] ?? 1);

  /// Cuando no hay nada que hacer, qué se espera.
  String get esperando {
    if (guerra) return 'Hay pelea dentro de la aldea';
    if (ataque) return 'Os atacan. La guardia pelea';
    if (hordaCerca != null) return 'La horda llega de noche, por el $hordaLado';
    if (fundando) return 'Se levanta la aldea. Lo siguiente: ${_minus(hitos.where((h) => !h.hecho).firstOrNull?.nombre ?? 'descansar')}'.replaceAll('  ', ' ');
    if (prueba case final x? when diaInv < 3) return '${x.nombre}. ${x.consejo}';
    final n = 7 - diaInv % 7;
    if (primavera) return 'Es primavera. La aldea es vuestra';
    return finInvierno + 1 - diaInv <= 5 ? 'Todo va bien. Quedan ${finInvierno + 1 - diaInv} días para la primavera' : 'Todo va bien. ${n == 1 ? 'Mañana viene' : 'Faltan $n días para'} la horda';
  }

  /// La respuesta más prudente a un asunto, para quien no sepa cuál elegir.
  int prudente(Asunto s) => (prudenteDe(s) ?? switch (s.tipo) {
        'forasteros' => comida > gastoComida * 2.5 ? 1 : 2,
        'mordida' => medicina >= 2 ? 0 : 1,
        'robo' || 'protesta' || 'trama' || 'huelga' => 1,
        'visita' => comida > gastoComida * 3 ? 0 : 1,
        'tributo' => comida > gastoComida * 4 ? 0 : 2,
        'socorro' => comida > gastoComida * 3 ? 0 : 2,
        'exige' => s.opciones.first.$1 == 'Aceptar' ? 0 : 1,
        'trueque' => comida > gastoComida * 2.5 ? 0 : 2,
        'camino_noche' || 'camino_puerta' || 'puerta_culpa' => 1,
        'puerta_juicio' => senalado < 0 ? s.opciones.length - 1 : senalado,
        _ => 0,
      }).clamp(0, s.opciones.length - 1);
}

String _cuanto(double x) => x < 1 ? 'menos de un día' : x < 2 ? 'un día' : '${x.floor()} días';

String _minus(String t) => t[0].toLowerCase() + t.substring(1);

/// Pone un sector por delante. Si ya estaba, y corre prisa, lo pone el primero.
Paso? _antes(Aldea a, Sector s, String icono, String texto, String boton, String luego, {bool urge = false}) => (urge ? a.prioridades.firstOrNull == s : a.prioridades.contains(s))
    ? null
    : Paso('sube_${s.name}', icono, texto, boton, (a) {
        if (a.prioridades.contains(s)) a.prioriza(s);
        a.prioriza(s);
        return luego;
      }, urge: urge);

final List<Paso? Function(Aldea)> _pasos = [
  // La fundación: encender el fuego, buscar a quien falta y decir qué se levanta.
  (a) {
    if (a.perdidos.where((g) => g.quien >= 0).length > 1) return null;
    final l = [for (final g in a.perdidos) if (a.puedeBuscar(g)) g];
    if (l.isEmpty) return null;
    final g = l.reduce((x, y) => x.sitio.a(centro) < y.sitio.a(centro) ? x : y);
    return Paso('buscar_${g.id}', 'chisme', '«${g.grito}», se oye en el bosque', 'Mandar a buscar', (a) {
      final p = a.busca(g);
      return p == null ? 'Ahora no puede ir nadie.' : '${p.nombre} sale a buscar.';
    }, sitio: g.sitio);
  },
  (a) {
    if (!a.fundando || a.pedido != null || !a.hay(Edificio.hoguera)) return null;
    final p = a.opcionesObra.firstOrNull;
    return p == null
        ? null
        : Paso('funda_${p.clave}_${a.casas.length}', 'i_obra', '${p.por}. ${p.efecto}', 'Primero: ${_minus(p.nombre)}', (a) {
            a.pide(p, ya: false);
            return 'Vale. Primero, ${_minus(p.nombre)}.';
          }, obra: p);
  },
  (a) => a.puedeBarricada
      ? Paso('barricada', 'i_calavera', 'Una horda viene por el ${a.hordaLado}. Llega esta noche', 'Reforzar el ${a.hordaLado}', (a) {
          a.barricada();
          return 'Estacas al ${a.hordaLado}. Esta noche el muro sufrirá la mitad.';
        }, urge: true)
      : null,
  // Quién abrió la puerta: mirar, preguntar y reunir a la gente.
  (a) {
    final c = a.caso;
    if (c == null || !a.pesquisa) return null;
    if (c.fase == Pesquisa.mirar) {
      return Paso('caso_mirar', 'i_puerta', 'Alguien abrió la puerta del ${lados[c.puerta]} desde dentro', 'Mirar la puerta', (a) {
        a.miraPuerta();
        return 'Hay dos pistas en la puerta. Están en el cuaderno.';
      }, sitio: a.puertaDel(c.puerta));
    }
    final p = [for (final x in a.porOir) ?a.persona(x.de)].where((p) => a.debeHablar(p) && a.puedeCharlar(p)).firstOrNull;
    if (p != null) return Paso('caso_${p.id}', 'i_libro', c.quienes.contains(p.id) ? '¿Dónde estaba ${p.nombre} cuando se abrió la puerta?' : '${p.nombre} vio algo aquella noche', 'Preguntar a ${p.nombre}', null, quien: p.id);
    return a.citada
        ? null
        : Paso('caso_reunir', 'i_luna', 'Ya has oído a todo el mundo. Falta decir un nombre', 'Reunir a la gente esta noche', (a) {
            a.reune();
            return 'Se corre la voz: esta noche, todo el mundo al fuego.';
          });
  },
  (a) {
    final d = a.comidaVista / (a.gastoComida < 1 ? 1 : a.gastoComida);
    return d < 3 ? _antes(a, Sector.comida, 'i_comida', 'Queda comida para ${_cuanto(d)}', 'Más minions a por comida', 'Salen más minions a cazar y a pescar.', urge: d < 2) : null;
  },
  (a) {
    final d = a.maderaVista / (a.gastoMadera < 1 ? 1 : a.gastoMadera);
    return d < 3 ? _antes(a, Sector.calor, 'i_lena', 'Queda leña para ${_cuanto(d)}', 'Más minions a por leña', 'Más hachas al bosque.', urge: d < 2) : null;
  },
  (a) {
    final n = a.gente.where((p) => p.enferma).length;
    return n > 2 ? _antes(a, Sector.cuidados, 'i_medicina', '$n minions tienen fiebre', 'Más minions a cuidar', 'Más manos en la enfermería.', urge: n > 4) : null;
  },
  (a) => !a.fundando && (a.cuantos(Oficio.guardia) < 4 || a.diaInv % 7 > 4 || a.diaInv % 7 == 0)
      ? _antes(a, Sector.defensa, 'v_escudo', a.diaInv % 7 > 4 ? 'Pronto viene una horda' : 'Hay poca guardia en el muro', 'Más guardia', 'Más minions al muro.')
      : null,
  (a) => !a.fundando && a.alRaso.isNotEmpty && a.comidaVista > a.gastoComida * 2 && a.maderaVista > a.gastoMadera * 2
      ? _antes(a, Sector.obras, 'i_obra', a.alRaso.length == 1 ? 'Un minion duerme al raso' : '${a.alRaso.length} minions duermen al raso', 'Construir más', 'Más manos a la obra.')
      : null,
  // Qué se levanta ahora: lo más sensato que se pueda pagar.
  (a) {
    if (a.fundando || a.pedido != null || a.comidaVista < a.gastoComida * 2 || a.maderaVista < a.gastoMadera * 2) return null;
    final p = a.opcionesObra.where(a.alcanza).firstOrNull;
    return p == null || a.casas.any((c) => !c.hecha)
        ? null
        : Paso('obra', 'i_obra', '${p.nombre}: ${_minus(p.efecto)}', 'Levantarlo', (a) {
            a.pide(p, ya: false);
            return 'Pedido. ${p.por}.';
          }, obra: p);
  },
  // Quien te busca.
  (a) {
    final p = a.gente.where((p) => p.busca > a.paso && a.puedeCharlar(p)).firstOrNull;
    return p == null ? null : Paso('busca', 'chisme', '${p.nombre} quiere hablar contigo', 'Hablar con ${p.nombre}', null, quien: p.id);
  },
  // Quien sabe que le obligas, antes de que se plante.
  (a) {
    final l = a.gente.where((p) => p.yugo >= 50 && a.puedeCharlar(p) && a.temaDe(p) == 'obligada').toList();
    if (l.isEmpty) return null;
    final p = l.reduce((x, y) => x.yugo > y.yugo ? x : y);
    return Paso('obligada', 'cadena', '${p.nombre} sabe que le obligas, y le pesa', 'Hablar con ${p.nombre}', null, quien: p.id);
  },
  // Lo que se aprende: alabar lo bueno, corregir lo malo.
  (a) {
    final l = a.gente.where((p) => a.puedeEducar(p)).toList(), mal = l.where((p) => p.seso!.idea!.mala).firstOrNull, p = mal ?? l.where((p) => p.seso!.idea!.buena).firstOrNull;
    if (p == null) return null;
    final x = p.seso!.idea!;
    return Paso('educa', mal == null ? 'bien' : 'mal', '${p.nombre} ${x.hace}', mal == null ? 'Bien hecho' : 'Así no', (a) => a.educa(p, bien: mal == null), quien: p.id);
  },
  // Buscar fuera lo que falta.
  (a) {
    final l = a.equipo;
    if (a.fundando || a.expediciones.isNotEmpty || a.adultos.length < 12 || a.diaInv % 7 > 4 || a.comida < a.gastoComida * 2.5 || a.madera < a.gastoMadera * 2 || l.length < 3) return null;
    for (final (i, s) in a.lugares.indexed) {
      if (s.queda > .4 && a.pega(i, s.sitio.agua ? Viaje.barco : Viaje.trineo, l) == null) {
        return Paso('explora', 'trineo', '${s.sitio.nombre}: puede haber cosas útiles', 'Mandar a 3 minions', (a) {
          a.manda(i, -1, Mision.buscar, s.sitio.agua ? Viaje.barco : Viaje.trineo, l);
          return '${l.map((p) => p.nombre).join(', ')} salen hacia ${s.sitio.nombre}. Vuelven en ${a.diasIda(i) * 2} días.';
        }, lugar: i);
      }
    }
    return null;
  },
  (a) {
    for (var k = 0; k < a.puestos.length; k++) {
      final m = Maquina.values.reversed.where(a.conoce).firstOrNull;
      if (m == null || a.madera < m.madera + a.gastoMadera * 3 || !a.puedeMontar(m, k) || a.maquinas.containsKey(k)) continue;
      return Paso('maquina', 'i_obra', 'Hay madera para montar una defensa en la puerta', 'Montar: ${m.nombre.toLowerCase()}', (a) {
        a.monta(m, k);
        return '${m.nombre} en la puerta. La guardia sabrá usarla.';
      });
    }
    return null;
  },
  (a) {
    final f = a.conocidas.where((f) => a.puedeHablar(f) && f.trato < 25).firstOrNull;
    return f == null
        ? null
        : Paso('faccion', 'i_gente', '${f.bando.nombre} quiere que se cuente con su gente', 'Escuchar', (a) {
            a.habla(f);
            return 'Has escuchado a ${f.bando.nombre}. Se van con mejor cara.';
          }, quien: f.lider);
  },
  (a) => a.puedeFiesta && a.comida > a.gastoComida * 4 && a.animo < 72
      ? Paso('fiesta', 'fiesta', 'Hay comida de sobra y hace falta alegría', 'Hacer una fiesta', (a) {
          a.fiesta();
          return 'Esta noche hay fiesta junto al fuego.';
        })
      : null,
  // Volver a lo normal cuando sobra.
  (a) {
    for (final (s, d, n) in [(Sector.comida, a.comidaVista / (a.gastoComida < 1 ? 1 : a.gastoComida), 'comida'), (Sector.calor, a.maderaVista / (a.gastoMadera < 1 ? 1 : a.gastoMadera), 'leña')]) {
      if (a.prioridades.contains(s) && d > 7) {
        return Paso('baja_${s.name}', 'i_idea', 'Ya sobra $n: hay para ${_cuanto(d)}', 'Volver a lo normal', (a) {
          a.prioriza(s);
          return 'La gente vuelve a sus otras faenas.';
        });
      }
    }
    return null;
  },
  // Quien lleva días sin parar pide aire. Solo si no hay nada peor encima.
  (a) {
    for (final s in a.prioridades) {
      if (a.prisa(s) < 5 || a.enSector(s).isEmpty || a.hordaCerca != null) continue;
      if (s == Sector.comida && a.comidaVista < a.gastoComida * 3 || s == Sector.calor && a.maderaVista < a.gastoMadera * 3) continue;
      return Paso('respiro_${s.name}', 'cadena', 'En ${s.nombre.toLowerCase()} llevan ${a.prisa(s)} días sin parar. Rinden menos y se quejan', 'Que tomen aire', (a) {
        a.prioriza(s);
        return 'Lo agradecen. La gente se reparte como siempre.';
      });
    }
    return null;
  },
  // Una vez por semana, para quien no llegue al final: ver lo que se ha hecho.
  (a) => a.diaInv > 7 && a.diaInv < finInvierno && a.diaInv % 7 == 1 && a.hora >= 8 && a.hora < 12 && a.hayPelicula
      ? Paso('semana', 'i_libro', 'Una semana más en pie. ¿La recordamos?', 'Ver la semana', (_) => 'Así ha ido la semana.')
      : null,
];
