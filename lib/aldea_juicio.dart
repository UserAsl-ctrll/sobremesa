part of 'aldea.dart';

/// El cuaderno de «¿Quién abrió la puerta?» y el momento de decir un nombre junto al fuego.

/// Los asuntos que se resuelven de noche, con toda la aldea alrededor del fuego.
const _alFuego = {'puerta_juicio', 'puerta_culpa', 'puerta_no'};

/// Quien está en el corro: delante, las cuatro personas bajo sospecha.
List<Persona> _corro(Aldea a) => [for (final id in a.caso?.quienes ?? const <int>[]) ?a.persona(id), for (final p in a.gente) if (!(a.caso?.quienes.contains(p.id) ?? false) && p.edad > 3) p];

/// Las pistas, las cuatro personas y lo que cuenta cada cual.
Future<void> _panelCaso(BuildContext context, Aldea a) => _panel(context, 'El cuaderno', (x, pinta) {
      final c = a.caso;
      if (c == null) return [Text('No hay nada que averiguar.', style: ax(Letra.texto))];
      Future<void> habla(Persona p) async {
        await _panelHabla(x, a, p);
        pinta();
      }

      /// Lo que ha dicho alguien, o el botón para preguntárselo.
      Widget dice(Pista s) {
        final p = a.persona(s.de);
        return s.sabida
            ? Text(s.texto, style: ax(Letra.texto).copyWith(height: 1.35))
            : Boton(p == null ? 'No está en la aldea' : a.debeHablar(p) ? 'Preguntar a ${p.nombre}' : 'Hoy no quiere hablar', p == null || !a.debeHablar(p) || !a.puedeCharlar(p) ? null : () => unawaited(habla(p)), key: ValueKey('pregunta${s.de}'), fuerte: false, dibujo: const Icono('chisme', 26));
      }

      return [
        Text('Una de estas cuatro personas abrió la puerta del ${lados[c.puerta]}. Las otras tres no salieron de casa. Solo miente quien abrió.', style: ax(Letra.texto).copyWith(height: 1.35)),
        _rotulo('En la puerta'),
        for (final p in c.pistas.where((p) => p.tipo == 'huella'))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icono('i_puerta', 28), const SizedBox(width: 12), Expanded(child: Text(p.sabida ? '${p.texto}.' : 'Todavía no has ido a mirar.', style: ax(Letra.texto).copyWith(height: 1.35)))]),
          ),
        _rotulo('Bajo sospecha'),
        for (final id in c.quienes) _sospechoso(a, c, id, () {
          _toque();
          a.tacha(id);
          pinta();
        }, dice),
        if (c.pistas.any((p) => p.de >= 0 && !c.quienes.contains(p.de))) ...[
          _rotulo('Vieron algo'),
          for (final p in c.pistas)
            if (p.de >= 0 && !c.quienes.contains(p.de))
              _caja([
                Row(children: [
                  if (a.persona(p.de) case final q?) ...[_sello(q, 44), const SizedBox(width: 12)],
                  Expanded(child: Text(c.nombres[p.de] ?? '', style: ax(Letra.titulo))),
                ]),
                const SizedBox(height: 8),
                dice(p),
              ]),
        ],
        const SizedBox(height: 18),
        if (c.fase == Pesquisa.preguntar)
          Boton(a.citada ? 'Esta noche, junto al fuego' : 'Reunir a la gente esta noche', a.citada ? null : () {
            _toque();
            a.reune();
            Navigator.pop(x);
          }, key: const ValueKey('reunir'), sub: a.citada ? 'Habrá que decir un nombre' : a.porOir.isEmpty ? 'Ya has oído a todo el mundo' : 'Falta por oír a ${a.porOir.length}'),
      ];
    }, icono: 'i_libro', color: Tono.peligro);

/// Alguien bajo sospecha: cara, señas y lo que cuenta. Se puede tachar.
Widget _sospechoso(Aldea a, Caso c, int id, VoidCallback alTachar, Widget Function(Pista) dice) {
  final p = a.persona(id), fuera = c.tachados.contains(id), s = c.pistas.where((p) => p.de == id).firstOrNull, senas = a.senasEscritas(id);
  Widget sena(int k) => Expanded(child: Text(senas[k], style: ax(Letra.texto)));
  return AnimatedOpacity(
    opacity: fuera ? .5 : 1,
    duration: const Duration(milliseconds: 200),
    child: _caja([
      Row(children: [
        if (p != null) ...[_sello(p, 60), const SizedBox(width: 12)],
        Expanded(child: Text(c.nombres[id] ?? '', style: ax(Letra.titulo).copyWith(decoration: fuera ? TextDecoration.lineThrough : null, decorationThickness: 2))),
        const SizedBox(width: 8),
        Tecla(key: ValueKey('tacha$id'), dice: fuera ? 'Volver a sospechar de ${c.nombres[id]}' : 'Tachar a ${c.nombres[id]}', alTocar: alTachar, minimo: 48, color: Tono.tabla, relleno: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: Text(fuera ? 'Dudar' : 'Tachar', style: ax(Letra.boton))),
      ]),
      const SizedBox(height: 10),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [sena(0), const SizedBox(width: 12), sena(1)]),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [sena(2), const SizedBox(width: 12), sena(3)]),
      const SizedBox(height: 10),
      if (s != null) dice(s),
    ]),
  );
}

/// Junto al fuego: cuatro caras, y todo el mundo esperando un nombre. Se toca una y se confirma.
class _Juicio extends StatefulWidget {
  const _Juicio(this.a, this.s, this.alResponder, {super.key, required this.alCuaderno});
  final Aldea a;
  final Asunto s;
  final void Function(int) alResponder;
  final VoidCallback alCuaderno;
  @override
  State<_Juicio> createState() => _JuicioState();
}

class _JuicioState extends State<_Juicio> {
  int _cual = -1;

  @override
  Widget build(BuildContext context) {
    final a = widget.a, c = a.caso!, callar = widget.s.opciones.length - 1;
    Widget cara(int i) {
      final id = c.quienes[i], p = a.persona(id), nombre = widget.s.opciones[i].$1;
      return Expanded(
        child: Tecla(
          key: ValueKey('opcion$i'),
          dice: nombre,
          color: _cual == i ? naranjaA : Tono.tabla,
          relleno: const EdgeInsets.fromLTRB(6, 10, 6, 10),
          alTocar: p == null ? null : () {
            _toque();
            setState(() => _cual = i);
          },
          child: Opacity(
            opacity: c.tachados.contains(id) && _cual != i ? .5 : 1,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (p != null) _sello(p, 72, cara: _cual == i ? Cara.susto : null, vivo: true),
              const SizedBox(height: 6),
              FittedBox(child: Text(nombre, style: ax(Letra.boton))),
            ]),
          ),
        ),
      );
    }

    return _Entra(
      child: Container(
        decoration: _hoja(papel, sombra: 4, curva: 26),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Container(padding: const EdgeInsets.fromLTRB(16, 14, 16, 12), decoration: _tablero(Tono.peligro, sombra: 0), child: Text(widget.s.titulo, style: _tallada(Letra.cabecera))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(widget.s.texto, style: ax(Letra.texto).copyWith(height: 1.4)),
                const SizedBox(height: 14),
                Row(children: [cara(0), const SizedBox(width: 10), cara(1)]),
                const SizedBox(height: 10),
                Row(children: [cara(2), const SizedBox(width: 10), cara(3)]),
                const SizedBox(height: 16),
                Boton(_cual < 0 ? 'Toca a quien creas que fue' : 'Señalar a ${widget.s.opciones[_cual].$1}', _cual < 0 ? null : () => widget.alResponder(_cual), key: const ValueKey('senala')),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: Boton('Cuaderno', widget.alCuaderno, key: const ValueKey('cuaderno'), fuerte: false)),
                  const SizedBox(width: 10),
                  Expanded(child: Boton('Callar', () => widget.alResponder(callar), key: ValueKey('opcion$callar'), fuerte: false)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
