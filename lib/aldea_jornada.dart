part of 'aldea_reglas.dart';

/// El día de cada persona: a qué hora se levanta, cuándo para a comer, cuánto dura lo que hace y por dónde lo lleva.
/// Un paso son diez minutos de los suyos. Cuánto tarda en pasar para quien juega lo dice `ritmos`.

/// Pasos por segundo: parado, las tres velocidades y «Dejar pasar el rato». A velocidad 1, un día con su noche dura algo más de dos minutos.
const ritmos = [0.0, .8, 2.0, 5.0, 8.0];

/// Lo que corre con un globo abierto: se puede leer sin prisa y la aldea no se queda quieta.
const despacio = .3;

/// Cuánto más deprisa pasa la noche si no ocurre nada, y un viaje.
const prisaDeNoche = 3.0, prisaDeViaje = 3.0;

/// Lo que se cansa menos quien ha comido: compensa el rato de la comida.
const _repuesto = 1.08;

/// Los ratos libres. Entre ellos no se salta: lo que se empieza dura al menos media hora.
const _ratos = {Hace.fuego, Hace.pasea, Hace.pica, Hace.ronda, Hace.cuida, Hace.corrillo, Hace.casa};

extension Jornada on Aldea {
  /// Cada cual lleva su reloj: hay quien madruga y a quien se le pegan las sábanas. Así no sale todo el mundo a la vez.
  double _suHora(Persona p, double h) => h + (p.id * 7 % 9 - 4) / 8 + (p.es(Rasgo.trabajador) ? .25 : p.es(Rasgo.vago) ? -.25 : 0);

  /// Se come a la misma hora para todo el mundo. Las guardias se quedan en su puesto.
  bool _almuerza(Persona p) => hora >= 13 && hora < 14 && !p.menor && p.oficio != Oficio.guardia && comida > 0;

  /// Junto al fuego si queda cerca. Si no, allí mismo.
  Punto _mantel(Persona p) {
    if (p.sitio.a(centro) > 9) return p.sitio;
    final n = gente.indexOf(p), g = n * 2 * pi / max(10, gente.length), r = n.isEven ? 2.0 : 3.0;
    return Punto(28 + cos(g) * r, 27.6 + sin(g) * r);
  }

  /// Lo que tiene entre manos y, si se puede medir, cuánto lleva: de 0 a 1.
  (String, double?) tarea(Persona p) {
    final o = p.oficio, anda = p.destino != null && p.sitio.a(p.destino!) > 1.5;
    if (yo.ayuda && yo.con == p.id) return ('Trabajáis codo con codo', (1 - (yo.ocupado - paso) / (2 * pasosPorHora)).clamp(0, 1));
    switch (p.hace) {
      case Hace.trabaja when o != null:
        final lleno = p.carga >= cupo(o);
        if (lleno) return ('Lleva la carga al almacén', 1);
        final cuanto = cupo(o) > 1e8 ? null : (p.carga / cupo(o)).clamp(0.0, 1.0);
        if (anda && o != Oficio.guardia) return (p.lleva == 'tabla' ? 'Lleva tablas a la obra' : 'Va al trabajo', cuanto);
        return switch (o) {
          Oficio.lenador => ('Tala y hace leña', cuanto),
          Oficio.cazador => ('Sigue un rastro', cuanto),
          Oficio.pescador => ('Espera a que piquen', cuanto),
          Oficio.cantero => ('Pica piedra', cuanto),
          Oficio.constructor => _obra == null ? ('Repasa el muro', null) : ('En la obra: ${(_obra!.futuro ?? _obra!.que).nombreEn(max(1, _obra!.nivel)).toLowerCase()}', _obra!.avance),
          Oficio.herrero => ('Le da forma al hierro', _forja.clamp(0, 1)),
          Oficio.inventor => ('Le da vueltas a una idea', (saber / costeInvento).clamp(0, 1)),
          Oficio.explorador => ('Rebusca entre las ruinas', null),
          Oficio.sanador => ('Cuida de quien lo necesita', null),
          Oficio.educador => ('Da clase', null),
          Oficio.carnicero => ('Prepara la carne', null),
          Oficio.hogar => ('Cocina para la noche', null),
          Oficio.guardia => ('Hace la ronda', null),
        };
      case Hace.entrega:
        return ('Lleva la carga al almacén', 1);
      case Hace.almuerzo:
        return (anda ? 'Va a comer' : 'Come algo caliente', null);
      case Hace.duerme:
        return (anda ? 'Se va a la cama' : 'Duerme', null);
      case Hace.cama:
        return ('Guarda cama', (p.salud / 100).clamp(0, 1));
      case Hace.fuego:
        return (p.menor && hora < 20 ? 'Juega en la plaza' : anda ? 'Va hacia el fuego' : 'Charla junto al fuego', null);
      case Hace.casa:
        return ('Descansa en casa', null);
      case Hace.escuela:
        return ('Está en clase', null);
      case Hace.pasea:
        return ('Pasea en pareja', null);
      case Hace.pelea:
        return ('Defiende la aldea', null);
      case Hace.huye:
        return ('Busca dónde esconderse', null);
      case Hace.rescate:
        if (_encargo(p) case final x?) return (anda ? 'Va a un recado' : 'Está en ello', anda ? null : x.faena / 5);
        return ('Ha salido a buscar gente', null);
      case Hace.cuida:
        return ('Hace compañía a alguien', null);
      case Hace.ronda:
        return ('Da una vuelta por el muro', null);
      case Hace.boda:
        return ('Está de boda', null);
      case Hace.duelo:
        return ('Se despide de alguien', null);
      case Hace.busca || Hace.charla:
        return ('Quiere hablar contigo', null);
      case Hace.encierro:
        return ('No puede salir', null);
      case Hace.protesta:
        return ('Protesta en la plaza', null);
      // Lo que se hace a escondidas no se cuenta aquí.
      case Hace.pica || Hace.corrillo || Hace.afan || Hace.trabaja:
        return ('Va a lo suyo', null);
    }
  }
}
