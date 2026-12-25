part of 'aldea_reglas.dart';

/// La crónica: lo que queda escrito de una partida cuando llega la primavera o se acaba.
///
/// Son tres frases, y ninguna está escrita para una partida concreta: lo peor que pasó (`_golpeMayor`), cómo erais (`_pueblo`) y qué fue
/// de tres personas (`_destinos`). Cierra un epitafio, según cómo acabó. Todo sale de lo que ha ocurrido de verdad.
/// Añadir una variante es añadir una línea a su lista. Las que piden algo raro son `Leyenda`.
enum Causa { primavera, retirada, urnas, congreso, levantamiento, vacia }

/// Finales que hay que buscarse. Se guardan para siempre, y los que faltan enseñan solo una pista.
enum Leyenda {
  todos('No falta nadie', 'Llega a primavera sin enterrar a nadie', 'corazon'),
  brasa('La última brasa', 'Que quede una sola persona, y que el fuego siga', 'v_vela'),
  cunas('Más cunas que tumbas', 'Que nazca más gente de la que muere, y al menos dos', 'v_brote'),
  abierta('La puerta abierta', 'Termina siendo más de cuarenta', 'i_puerta'),
  blanda('Sin levantar la mano', 'Llega a primavera sin encerrar, echar ni matar a nadie, habiendo tenido motivos', 'i_apoyo'),
  doradas('Cicatrices de oro', 'Que cuatro personas superen su cicatriz', 'fiesta'),
  piedra('La muralla', 'Llega a primavera con el muro entero de piedra', 'v_escudo'),
  silla('Devolver la silla', 'Manda a solas, devuelve el voto y llega a primavera', 'i_ley'),
  largo('Tres inviernos', 'Aguanta hasta el tercer invierno', 'i_luna'),
  hijos('Los de aquí', 'Que la mitad de la aldea haya nacido dentro', 'i_gente'),
  silencio('El Silencio', 'Que casi la mitad acabe rezando al fuego', 'v_fuego'),
  unvoto('Por un voto', 'Gana unas elecciones por un voto y llega a primavera', 'i_libro');

  const Leyenda(this.nombre, this.pista, this.icono);
  final String nombre, pista, icono;
}

class Cronica {
  const Cronica(this.id, this.titulo, this.pueblo, this.frases, this.epitafio, this.quienes, this.leyendas, this.dia);

  /// La partida y el invierno: si se vuelve a contar, sustituye a la de antes.
  final String id, titulo, pueblo, epitafio;
  final List<String> frases;

  /// De quién habla la tercera frase, por su número.
  final List<int> quienes;
  final List<Leyenda> leyendas;
  final int dia;
  List<Object> aJson() => [id, titulo, pueblo, frases, epitafio, [for (final l in leyendas) l.name], dia];
  static Cronica de(List<dynamic> j) =>
      Cronica(j[0] as String, j[1] as String, j[2] as String, (j[3] as List).cast<String>(), j[4] as String, const [], [for (final n in j[5] as List) ?Leyenda.values.asNameMap()[n]], j[6] as int);
}

extension Cronistas on Aldea {
  static const _numeros = ['ninguna', 'una', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez', 'once', 'doce', 'trece', 'catorce', 'quince', 'dieciséis', 'diecisiete', 'dieciocho', 'diecinueve', 'veinte'];

  /// Cómo acaba la frase de una muerte cuando fue peleando. Quien se convierte también cuenta.
  static const _dePelea = ['en el ataque', 'defendiendo', 'por sus heridas', 'ya no es', 'en una explosión'];
  String _cuantas(int n) => n < _numeros.length ? _numeros[n] : '$n';
  static String _may(String t) => t[0].toUpperCase() + t.substring(1);

  /// Elige siempre lo mismo en la misma partida, sin gastar azar.
  T _variante<T>(List<T> l, int k) => l[((semilla * 31 + ciclo * 7 + k * 977) * 2654435761 >> 9 & 1023) % l.length];

  bool get _florece => causa == Causa.primavera || causa == Causa.retirada;

  Cronica get cronicaFinal {
    final (peor, golpe) = _golpeMayor;
    final (pueblo, son) = _pueblo;
    final (destinos, quienes) = _destinos;
    final l = leyendas;
    return Cronica('$semilla-$ciclo', l.isNotEmpty ? l.first.nombre : _may(peor), pueblo, [golpe, '$son $_despensa', destinos], _epitafio, quienes, l, diaInv);
  }

  // ---------------------------------------------------------------- Lo peor que pasó

  /// Su nombre y su frase. Gana lo que más dolió.
  (String, String) get _golpeMayor {
    final l = <(double, String, String)>[], de = inicio, muertes = [for (final t in rollo.tomas) if (t.que == Toma.muere && t.dia >= de) t];
    int porque(String como) => muertes.where((t) => t.texto.contains(como)).length;
    String nombre(Recorte t) => t.quien.isEmpty ? 'nadie' : rollo.vecino(t.quien.first)?.nombre ?? 'alguien';
    for (final t in rollo.tomas) {
      if (t.dia < de) continue;
      final d = cuando(t.dia.floor());
      if (t.que == Toma.horda) {
        // Un ataque puede durar varios días: cuenta hasta que llega el siguiente.
        final sig = rollo.tomas.where((x) => x.que == Toma.horda && x.hora > t.hora).firstOrNull?.hora ?? 1 << 30, v = t.dato;
        final caen = [for (final m in muertes) if (m.hora >= t.hora && m.hora < sig && _dePelea.any(m.texto.contains)) m]..sort((a, b) => b.dato % 100 - a.dato % 100), n = caen.length;
        if (n == 0) {
          l.add((1.5 + v / 25, _variante(const ['la noche que aguantó el muro', 'la noche en vela', 'la noche del cuerno'], t.hora), 'El día $d vinieron $v de noche. Por la mañana estaba todo el mundo.'));
        } else if (gente.isEmpty && sig == 1 << 30) {
          l.add((3.0 + n * 2, _variante(const ['la última noche', 'la noche que no amaneció', 'la nieve sin huellas'], 1), 'El día $d vinieron $v. Para entonces erais $n, y no bastó.'));
        } else if (n == 1) {
          l.add((4 + caen.first.dato % 100 / 6, 'la noche de ${nombre(caen.first)}', 'El día $d vinieron $v. La aldea aguantó. ${nombre(caen.first)}, no.'));
        } else {
          final (tit, f) = _variante([
            ('la noche de las ${_cuantas(n)} sillas', 'El día $d vinieron $v. Cuando se fueron, sobraban ${_cuantas(n)} sillas.'),
            ('la noche más larga', 'El día $d vinieron $v. Acabó amaneciendo, pero faltaban ${_cuantas(n)} personas.'),
            ('la nieve roja', 'El día $d vinieron $v. Hubo que cavar ${_cuantas(n)} tumbas con el suelo helado.'),
            ('la noche de ${nombre(caen[0])} y ${nombre(caen[1])}', 'El día $d vinieron $v. Se llevaron a ${n > 3 ? '${nombre(caen[0])}, ${nombre(caen[1])}' : _enFila([for (final m in caen) nombre(m)])}${n > 3 ? ' y ${_cuantas(n - 2)} ${n == 3 ? 'persona' : 'personas'} más' : ''}.'),
          ], t.hora);
          l.add((3.0 + n * 2, tit, f));
        }
      } else if (t.que == Toma.caso) {
        l.add((6.5, 'la noche de la puerta', '${t.texto} Desde entonces se cierra con dos vueltas.'));
      } else if (t.que == Toma.mando && t.texto.contains('solas')) {
        l.add((5.5, 'el día que se guardaron las urnas', 'El día $d dejaste de preguntar y empezaste a mandar.'));
      } else if (t.que == Toma.marcha) {
        l.add((2.6, 'el día que se fue ${nombre(t)}', t.texto.startsWith('Echas') ? 'El día $d echaste a ${nombre(t)}. Se oyeron sus pasos en la nieve mucho rato.' : 'El día $d se fue ${nombre(t)}, y dejó la cama hecha.'));
      } else if (t.que == Toma.jefe) {
        l.add((4.5, 'la caída del más grande', '${t.texto} Hay quien guarda un diente.'));
      }
    }
    final hambre = porque('de hambre'), fiebre = porque('de fiebre'), lejos = porque('lejos de casa'), orden = porque('por orden tuya'), guerra = porque('a manos de');
    if (hambre > 1) l.add((2.5 + hambre * 2, 'el invierno de las ollas vacías', 'El hambre se llevó a ${_cuantas(hambre)} personas, una detrás de otra.'));
    if (fiebre > 1) l.add((2.5 + fiebre * 1.9, 'las semanas de la fiebre', 'La fiebre entró sin llamar y se llevó a ${_cuantas(fiebre)} personas.'));
    if (lejos > 0) l.add((3.5 + lejos * 2, 'el viaje sin vuelta', '${_may(_cuantas(lejos))} ${lejos == 1 ? 'persona salió' : 'personas salieron'} a buscar comida. El bosque no ${lejos == 1 ? 'la' : 'las'} devolvió.'));
    if (orden > 0) l.add((9, 'la mañana de la plaza', 'Una mañana mandaste matar en la plaza. Nadie volvió a cruzarla por el centro.'));
    if (guerra > 0) l.add((7.0 + guerra, 'los días de la guerra', 'Hubo una guerra dentro del muro. ${_may(_cuantas(guerra))} ${guerra == 1 ? 'muerte' : 'muertes'}, y ningún muerto viviente.'));
    if (l.isEmpty) return ('el invierno tranquilo', 'No pasó nada que merezca una canción. Con eso soñaba todo el mundo.');
    final (_, n, f) = l.reduce((a, b) => b.$1 > a.$1 ? b : a);
    return (n, f);
  }

  // ---------------------------------------------------------------- Cómo erais

  double _parte(bool Function(Persona) f) => adultos.isEmpty ? 0 : adultos.where(f).length / adultos.length;

  /// Qué clase de aldea fue, y la frase que lo dice.
  (String, String) get _pueblo {
    final ap = apoyoReal, miedo = adultos.isEmpty ? 0.0 : adultos.fold(0.0, (n, p) => n + p.miedo) / adultos.length, margen = marcas['margen'];
    if (gente.isEmpty) {
      return switch (gobierno) {
        Gobierno.democracia => _variante(const [('la aldea que votaba', 'Se votaba. La última papeleta sigue clavada en la puerta.'), ('la aldea que hubo aquí', 'Se decidía entre todos. Contra el invierno no había nada que votar.')], 5),
        Gobierno.dictadura => ('la aldea de nadie', 'Mandabas a solas. Al final, también estabas a solas.'),
        Gobierno.comunismo => ('la olla vacía', 'Todo era de todos. Ahora es de los cuervos.'),
      };
    }
    if (adultos.isEmpty) return ('la aldea sin mayores', 'Quedaban ${_cuantas(gente.length)} menores, y nadie que les mandara a la cama.');
    if (gente.length < 4) return ('las últimas brasas', 'Al final no hacía falta gobierno: cabíais alrededor de una vela.');
    if (_parte((p) => p.bando == Bando.callados) > .4) return ('el pueblo del Silencio', 'Mandaba el fuego. Delante de él se callaba, y a él se le pedía perdón.');
    if (gobierno == Gobierno.dictadura) {
      if (miedo > 40) return ('la aldea que callaba', 'Mandabas a solas y nadie te llevaba la contraria. Tampoco te decían la verdad.');
      if (ap > 62) return ('la aldea de una sola voz', 'Mandabas a solas y casi todo el mundo dormía mejor así.');
      return ('la aldea del puño', 'Mandabas a solas, contra media aldea.');
    }
    if (gobierno == Gobierno.comunismo) {
      if (ap > 62) return ('la aldea de la olla común', 'Todo era de todos, y casi siempre salían las cuentas.');
      return ('la aldea de las cuentas raras', 'Todo era de todos. Lo que faltaba no era de nadie.');
    }
    if (margen != null && margen.abs() <= 2) return ('la aldea por un voto', 'Se votaba, y la última vez lo decidieron ${margen.abs() < 2 ? 'una o ninguna papeleta' : 'dos papeletas'}.');
    if (_parte((p) => p.bando == Bando.libres) > .35) return ('la aldea sin candados', 'Se votaba, y se discutía hasta el color de las mantas.');
    if (_parte((p) => p.bando == Bando.firmes) > .35) return ('la aldea del muro alto', 'Se votaba, y casi siempre ganaba el muro.');
    if (ap > 70) return ('la aldea a mano alzada', 'Se votaba alrededor del fuego, y casi siempre con ganas.');
    if (ap > 50) return ('la aldea que lo hablaba todo', 'Se votaba. Se protestaba. Y al día siguiente se trabajaba igual.');
    return ('la aldea harta', 'Se votaba, pero cada vez iba menos gente.');
  }

  /// Qué quedaba en la despensa y alrededor.
  String get _despensa {
    if (gente.isEmpty) return _variante(['Las herramientas siguen en su sitio.', 'Quedaban ${comida.round()} raciones en el almacén.', 'Alguien dejó la mesa puesta.'], 4);
    final dias = comida / max(.1, gastoComida), piedraEntera = muro.isNotEmpty && muro.every((t) => t.nivel > 2), roto = muro.where((t) => t.roto).length;
    if (piedraEntera && dias < 2) return 'Había un muro perfecto alrededor de una despensa vacía.';
    if (piedraEntera) return 'Detrás de esa muralla se podía dormir.';
    if (dias < 1.5) return 'En la despensa resonaba la voz.';
    if (roto > 3) return 'Por el muro cabía un carro.';
    if (dias > 9) return 'Había comida para una boda, y ganas.';
    if (talados.length > 260) return 'Desde la hoguera ya no se veía un árbol.';
    if (alRaso.length > 3) return 'No había cama para todo el mundo.';
    if (madera > gastoMadera * 8) return 'Y la leña llegaba al techo.';
    return _variante(const ['Con lo justo, como siempre.', 'La olla no estaba llena, pero estaba caliente.', 'Quedaba para una semana, y alguien ya la estaba contando.'], 3);
  }

  // ---------------------------------------------------------------- Qué fue de quién

  /// Tres personas, cada una por algo distinto. Devuelve la frase y quiénes son.
  (String, List<int>) get _destinos {
    final l = <(double, int, String, int)>[];
    void pon(double n, int clase, String t, int id) => l.add((n + ((id * 37 + semilla) % 10) / 20, clase, t, id));
    for (final p in gente) {
      for (final c in p.marcas) {
        final cura = c.que.fuerte;
        c.duele ? pon(4.2, 0, 'A ${p.nombre} le quedó una cicatriz: ${_min(c.que.nombre)}.', p.id) : pon(5.6, 1, '${p.nombre} venció lo suyo: ${_min(cura)}.', p.id);
      }
      if (p.deAqui) pon(3.4, 2, '${p.nombre} nació aquí y no conoce otra cosa.', p.id);
      if (p.giros.isNotEmpty) pon(3 + p.giros.length * .4, 3, '${p.nombre} llegó con un carácter, «${_min(p.giros.first.$2.nombre)}», y acabó con otro: «${_min(p.giros.last.$3.nombre)}».', p.id);
      if (deTi(p) case final r?) pon(2.4 + r.apoyo.abs() / 9, r.apoyo > 0 ? 4 : 5, r.apoyo > 0 ? '${p.nombre} lo cuenta siempre: ${_min(r.texto)}.' : '${p.nombre} no lo olvida: ${_min(r.texto)}.', p.id);
      if (p.pareja > p.id) {
        if (persona(p.pareja) case final q?) pon(3.1, 6, '${p.nombre} y ${q.nombre} siguen compartiendo manta.', p.id);
      }
      if (p.oficio != null && p.sabe(p.oficio!) > 1.45) pon(2.6 + p.sabe(p.oficio!), 7, 'Nadie igualó a ${p.nombre} en lo suyo: ${_min(p.oficio!.nombre)}.', p.id);
    }
    for (final t in rollo.tomas) {
      if (t.que != Toma.muere || t.dia < inicio || t.quien.isEmpty || t.dato % 100 < 3) continue;
      final n = t.dato % 100;
      if (rollo.vecino(t.quien.first) case final v?) pon(3.6 + n / 5, 8, gente.isEmpty ? 'Por ${v.nombre} lloraron ${_cuantas(n)} personas.' : 'A ${v.nombre} todavía le llevan flores.', v.id);
    }
    if (gente.isEmpty) {
      if (rollo.tomas.where((t) => t.que == Toma.muere && t.quien.isNotEmpty).lastOrNull case final t?) pon(9, 10, 'Quien más aguantó fue ${rollo.vecino(t.quien.first)?.nombre}.', t.quien.first);
      if (rollo.tomas.where((t) => t.que == Toma.marcha && t.quien.isNotEmpty).lastOrNull case final t?) pon(8, 11, '${rollo.vecino(t.quien.first)?.nombre} se había ido antes. De toda la aldea, eso queda.', t.quien.first);
    }
    if (causa == Causa.retirada) {
      if (relevo case final p?) pon(9, 9, '${p.nombre} ocupa tu silla, y le queda grande.', p.id);
    }
    l.sort((a, b) => b.$1.compareTo(a.$1));
    final r = <String>[], ids = <int>[], ya = <int>{};
    for (final (_, clase, t, id) in l) {
      if (r.length == 3 || ids.contains(id) || !ya.add(clase)) continue;
      r.add(t);
      ids.add(id);
    }
    if (r.isEmpty) return (gente.isEmpty ? 'De nadie se sabe más.' : 'De lo demás se encargará quien venga.', ids);
    return (r.join(' '), ids);
  }

  // ---------------------------------------------------------------- La última línea

  String get _epitafio {
    final vivos = gente.length, triste = gente.isNotEmpty && gente.fold(0.0, (n, p) => n + p.animo) / vivos < 45;
    if (gente.isNotEmpty && adultos.isEmpty) return 'El fuego lo encendió quien llegaba a la leña.';
    if (_florece && triste) return 'Nadie celebró la primavera. Cada cual recogió lo suyo sin levantar la voz.';
    return _variante(
        switch (causa) {
          _ when _florece && muertos == 0 => const ['Se contaron dos veces. Estaba todo el mundo.', 'El cementerio se quedó sin estrenar.'],
          _ when _florece && muertos > vivos => const ['El deshielo dejó a la vista más tumbas que tejados.', 'Las flores salieron primero junto a las tumbas.'],
          Causa.primavera => const ['El hielo se rompió de noche. Nadie quiso perdérselo.', 'Lo primero que se hizo fue abrir las ventanas.', 'Alguien metió los pies en el lago. Luego, todo el mundo.', 'El muñeco de nieve fue el último en irse.'],
          Causa.retirada => const ['Dejaste la silla limpia y la puerta abierta.', 'Te fuiste andando, y alguien te dio un bocadillo.', 'En tu casa vive ahora una gallina. Dicen que manda bien.'],
          Causa.urnas => const ['Contaron los votos tres veces, por si acaso.', 'Diste la mano, recogiste el abrigo y te quedaste a cenar.'],
          Causa.congreso => const ['Levantaron la mano a la vez. Se oyó el roce de los abrigos.', 'El acta ocupa dos líneas. Una es la fecha.'],
          Causa.levantamiento => const ['Te devolvieron el abrigo. La corona, no.', 'Alguien se sentó en tu silla. Cojeaba, y nadie la había arreglado.'],
          Causa.vacia => const ['La hoguera tardó tres días en apagarse.', 'La nieve cerró las puertas, una a una.', 'Los cuervos siguen contando la historia, a su manera.'],
        },
        9);
  }

  // ---------------------------------------------------------------- Leyendas

  List<Leyenda> get leyendas {
    final nacen = rollo.tomas.where((t) => t.que == Toma.nace).length, n = gente.length;
    return [
      if (n == 1 && dia > 25) Leyenda.brasa,
      if (ciclo >= 3) Leyenda.largo,
      if (n > 7 && gente.where((p) => p.deAqui).length * 2 >= n) Leyenda.hijos,
      if (gente.where((p) => p.marcas.any((c) => !c.duele)).length >= 4) Leyenda.doradas,
      if (n > 7 && _parte((p) => p.bando == Bando.callados) > .45) Leyenda.silencio,
      if (_florece) ...[
        if (muertos == 0) Leyenda.todos,
        if (marcas.containsKey('devuelta')) Leyenda.silla,
        if (muro.isNotEmpty && muro.every((t) => t.nivel > 2)) Leyenda.piedra,
        if (nacen > muertos && nacen > 1) Leyenda.cunas,
        if (marcas['margen'] == 1) Leyenda.unvoto,
        if (n > 40) Leyenda.abierta,
        if (!marcas.containsKey('mano') && const ['robo', 'planton', 'caso', 'protesta'].any(marcas.containsKey)) Leyenda.blanda,
      ],
    ];
  }
}
