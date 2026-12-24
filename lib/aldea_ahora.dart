part of 'aldea.dart';

/// Lo que se ve abajo: la tarjeta «Ahora», el menú de mandar y la ficha de cada sitio del valle.

/// Las tres primeras tarjetas de quien nunca ha jugado. Nada de manual: se aprende tocando.
const _bienvenida = [
  ('i_puerta', 'Es invierno. Lleva a esta gente hasta la primavera', 'Verla de cerca'),
  ('i_gente', 'Quien lleva la flecha encima eres tú. Toca a cualquiera y sabrás qué piensa', 'Vale'),
  ('i_idea', 'Aquí verás siempre lo más urgente, y un botón para hacerlo', 'Empezar'),
];

/// Una frase y un botón. Al lado, todo lo demás.
class _TarjetaAhora extends StatelessWidget {
  const _TarjetaAhora({required this.icono, required this.texto, required this.boton, required this.alPulsar, this.alDejar, this.alMandar, this.avisa = false, this.urge = false, this.fuerte = true});
  final String icono, texto, boton;
  final VoidCallback? alPulsar, alDejar, alMandar;

  /// `avisa` pone un punto en «Más». `urge` pinta la tarjeta de aviso.
  final bool avisa, urge, fuerte;

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('ahora'),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: _hoja(urge ? Tono.aviso : papel, sombra: 3),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icono(icono, 30),
            const SizedBox(width: 12),
            Expanded(child: Text(texto, key: const ValueKey('ahora_texto'), style: ax(Letra.boton))),
            if (alDejar != null) ...[const SizedBox(width: 8), Tecla(key: const ValueKey('ahora_luego'), dice: 'Dejarlo para luego', minimo: 48, relleno: const EdgeInsets.all(12), alTocar: alDejar, child: const Icono('i_cierra', 16))],
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Tecla(
                key: const ValueKey('ahora_boton'),
                minimo: 56,
                color: fuerte ? naranjaA : Colors.white,
                alTocar: alPulsar,
                child: Center(heightFactor: 1, child: Text(boton, textAlign: TextAlign.center, style: ax(Letra.titulo))),
              ),
            ),
            if (alMandar != null) ...[
              const SizedBox(width: 8),
              Tecla(
                key: const ValueKey('mandar'),
                minimo: 56,
                dice: 'Más cosas que mandar',
                relleno: const EdgeInsets.symmetric(horizontal: 18),
                alTocar: alMandar,
                child: SizedBox(
                  height: 53,
                  child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                    Text('Más', textScaler: TextScaler.noScaling, style: ax(Letra.boton)),
                    if (avisa) Positioned(right: -8, top: 4, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: Tono.punto, border: Border.all(color: Colors.white, width: 2)))),
                  ]),
                ),
              ),
            ],
          ]),
        ]),
      );
}

typedef _Orden = (String, String, String, String, Future<void> Function(), bool);

/// Todo lo que se puede mandar, dicho en una línea cada cosa. Devuelve lo elegido.
Future<_Orden?> _panelMandar(BuildContext context, List<_Orden> l) => _panel<_Orden>(context, 'Mandar', (x, _) => [
      for (final o in l) ...[
        const SizedBox(height: 10),
        Stack(clipBehavior: Clip.none, children: [
          SizedBox(width: double.infinity, child: Boton(o.$2, () => Navigator.pop(x, o), key: ValueKey('panel_${o.$1}'), sub: o.$3, fuerte: false, dibujo: Icono(o.$4, 34))),
          if (o.$6) Positioned(right: 12, top: 10, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: Tono.punto, border: Border.all(color: Colors.white, width: 2)))),
        ]),
      ],
    ], icono: 'i_oficio', color: naranjaA);

/// Un sitio del valle, al tocarlo: qué es, qué hay y un botón con el equipo ya hecho.
class _BarraSitio extends StatelessWidget {
  const _BarraSitio(this.a, this.que, {required this.alMandar, required this.alElegir, required this.alCerrar});
  final Aldea a;
  final Toque que;
  final void Function(int lugar, int aldea, Mision m, Viaje v, List<Persona> l) alMandar;
  final VoidCallback alElegir, alCerrar;

  @override
  Widget build(BuildContext context) {
    final (clase, k) = que;
    final l = clase == 'lugar' ? a.lugares[k] : null, v = clase == 'vecina' ? a.vecinas[k] : null, gente = a.equipo;
    if (v != null && (!v.conocida || v.caida)) {
      return _marco(v.caida ? 'Aquí hubo una aldea' : 'Humo a lo lejos', [Text(v.caida ? 'Era ${v.nombre}. No queda nadie.' : 'Alguien vive ahí. Ya vendrán, o dará con ellos quien salga a explorar.', style: ax(Letra.texto))], 'm_aldea');
    }
    final viaje = l != null && l.sitio.agua ? Viaje.barco : a.puedeViaje(Viaje.trineo) ? Viaje.trineo : Viaje.pie, lugar = l == null ? -1 : k, mision = v == null ? Mision.buscar : v.trato > 15 && !v.aliada ? Mision.alianza : Mision.comerciar;
    final fuera = a.expediciones.where((e) => v == null ? e.lugar == k && e.aldea < 0 : e.aldea == k).firstOrNull, pega = a.pega(lugar, viaje, gente), dias = a.diasIda(lugar) * 2;
    return _marco(v?.nombre ?? l!.sitio.nombre, [
      Text(v != null ? '${v.gobierno.o.nombre}, unas ${v.gente.round()} personas. ${_trato(v.trato)}.' : '${l!.sitio.texto}.${l.queda < .1 ? ' Ya no queda nada.' : ''}', style: ax(Letra.texto)),
      const SizedBox(height: 4),
      Text(fuera != null ? 'Ya va gente vuestra. Vuelven el día ${a.cuando(fuera.vuelve)}.' : pega != null ? '$pega.' : 'Peligro: ${_peligro(a.riesgo(lugar, gente))}. Vuelven en $dias días.', style: ax(Letra.texto, color: pega != null && fuera == null ? rojoA : pizarra)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: Tecla(
            key: const ValueKey('manda_ya'),
            minimo: 56,
            color: naranjaA,
            alTocar: fuera == null && pega == null && gente.isNotEmpty && (l == null || l.queda >= .1) ? () => alMandar(lugar, v == null ? -1 : k, mision, viaje, gente) : null,
            child: Center(heightFactor: 1, child: Text(v == null ? 'Mandar a ${gente.length} personas' : mision == Mision.alianza ? 'Proponer alianza' : 'Mandar a comerciar', textAlign: TextAlign.center, style: ax(Letra.boton))),
          ),
        ),
        const SizedBox(width: 8),
        Tecla(key: const ValueKey('manda_elige'), dice: 'Elegir quién va y cómo', minimo: 56, alTocar: alElegir, child: Center(widthFactor: 1, heightFactor: 1, child: Text('Elegir', style: ax(Letra.texto)))),
      ]),
    ], v != null ? 'm_aldea' : 'i_mundo');
  }

  Widget _marco(String t, List<Widget> l, String i) => Container(
        key: const ValueKey('barra_sitio'),
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
        decoration: _hoja(papel, sombra: 3),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icono(i, 30),
            const SizedBox(width: 10),
            Expanded(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: ax(Letra.titulo))),
            Tecla(key: const ValueKey('cierra_sitio'), dice: 'Cerrar', minimo: 48, relleno: const EdgeInsets.all(12), alTocar: alCerrar, child: const Icono('i_cierra', 16)),
          ]),
          const SizedBox(height: 4),
          ...l,
        ]),
      );
}

/// Lo que tiene en la cabeza, para la ficha: qué hace y por qué, qué le llama ahora y qué ha aprendido.
Widget? _enSuCabeza(Aldea a, Persona p, VoidCallback pinta) {
  if (p.menor || !a.cerebros) return null;
  final ahora = a.piensa(p), l = a.leLlama(p).take(3).toList(), sabe = a.loAprendido(p);
  return _caja([
    Text('En su cabeza', style: ax(Letra.boton, color: _naranja)),
    if (ahora != null) Text('$ahora.', key: const ValueKey('piensa'), style: ax(Letra.boton)),
    const SizedBox(height: 6),
    Text('Lo que más le llama ahora', style: ax(Letra.nota, color: pizarra)),
    for (final (i, n) in l)
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [Expanded(flex: 3, child: Text(i.nombre, style: ax(Letra.texto))), Expanded(flex: 2, child: _barra(((n + .3) / 1.3).clamp(.03, 1), color: i.mala ? rojoA : i.buena ? verdeA : brasa))]),
      ),
    if (sabe.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text('Lo que ha aprendido aquí', style: ax(Letra.nota, color: pizarra)),
      for (final t in sabe) Text('$t.', style: ax(Letra.texto)),
    ],
    if (a.puedeEducar(p)) ...[
      const SizedBox(height: 10),
      _educa(a, p, (_) => pinta()),
    ],
  ]);
}

/// «Bien hecho» y «Así no». Cambia lo que hará la próxima vez, y lo que harán quienes miran.
Widget _educa(Aldea a, Persona p, void Function(String) alDecir) {
  Widget b(bool bien) => Expanded(
        child: Tecla(
          key: ValueKey(bien ? 'bien' : 'mal'),
          alTocar: () {
            toque();
            alDecir(a.educa(p, bien: bien));
          },
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icono(bien ? 'bien' : 'mal', 20), const SizedBox(width: 8), Flexible(child: Text(bien ? 'Bien hecho' : 'Así no', maxLines: 1, style: ax(Letra.texto)))]),
        ),
      );
  return Row(children: [b(true), const SizedBox(width: 8), b(false)]);
}
