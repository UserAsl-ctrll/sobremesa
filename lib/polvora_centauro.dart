part of 'polvora.dart';

// El centauro: tú y la máquina contra un rival más fuerte. Las reglas, en `polvora_centauro_reglas.dart`.

const _claveCentauro = 'polvora_centauro', _claveBalance = 'polvora_centauro_balance';

int _ventajaDe(Memoria m) => m.numero('polvora_c_ventaja', ventajaRival);

/// Una nueva: el rival juega varios niveles por encima del tuyo.
Partida partidaCentauro(Memoria m) {
  m.guarda(_claveBalance, null);
  return Partida.grande(personas: 1, tino: min(12, tinoDe(m) + _ventajaDe(m)), partes: partesCentauro);
}

/// Si ganáis, el siguiente es un nivel mejor; si no, uno peor. Tu nivel a solas no se toca. Devuelve el del rival antes y ahora.
(int, int) apuntaCentauro(Memoria m, Partida p) {
  final gana = p.arena.ganador == 0, n = nivelDe(p.tino);
  m.ponNumero('polvora_c_ventaja', (_ventajaDe(m) + (gana ? 1 : -1)).clamp(1, 11));
  if (gana) m.ponNumero('polvora_c_mejor', max(n, m.numero('polvora_c_mejor', 0)));
  return (n, nivelDe(min(12, tinoDe(m) + _ventajaDe(m))));
}

Consulta _consulta((Arena, double) x) => Consulta(x.$1, x.$2);

/// La máquina, durante una partida. Se pone a mirar en cuanto te toca, así que al preguntarle suele tenerlo listo.
class _Socia {
  _Socia(this.m) : balance = Balance.lee(m.aMedias(_claveBalance));
  final Memoria m;
  final Balance balance;
  Future<Consulta>? _piensa;

  /// Si este turno ya se ha preguntado, lo que ha dicho y la idea que se está mirando.
  bool pide = false;
  Consulta? dice;
  int? mira;

  void turno(Arena a, double tino) {
    pide = false;
    dice = null;
    mira = null;
    _piensa = PolvoraJuego.enHilo ? compute(_consulta, (a, tino)) : Future.value(_consulta((a, tino)));
  }

  Future<void> pregunta() async {
    if (pide || balance.quedan == 0) return;
    pide = true;
    balance.pregunta();
    _guarda();
    final antes = _piensa, c = await antes!;
    if (identical(antes, _piensa)) dice = c;
  }

  /// Has jugado: se apunta si has acertado.
  void hecha(Jugada x) {
    final pidio = pide;
    _piensa?.then((c) {
      balance.apunta(c, x, pidio: pidio);
      _guarda();
    });
    _piensa = null;
    pide = false;
    dice = null;
    mira = null;
  }

  void _guarda() => m.guarda(_claveBalance, '$balance');
}

/// Las tres ideas debajo del tablero. Al tocar una se ve sola, con lo que contestaría el rival; otro toque la hace.
class _Ideas extends StatelessWidget {
  const _Ideas(this.a, this.s, {required this.mira, required this.hace});
  final Arena a;
  final _Socia s;
  final void Function(int?) mira;
  final void Function(Jugada) hace;

  static Widget _casilla(String clave, String voz, Color filo, VoidCallback f, Widget w, {double? ancho}) => Semantics(
        button: true,
        label: voz,
        excludeSemantics: true,
        child: GestureDetector(
          key: ValueKey(clave),
          behavior: HitTestBehavior.opaque,
          onTap: f,
          child: Container(width: ancho, height: 48, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 5), decoration: marca(noche2, filo: filo), child: w),
        ),
      );

  /// Lo que contesta el rival a la idea que se mira, y si duele.
  static bool duele(Arena a, Idea x) => x.contesta != null && RegExp('^(Come|Golpea|Da jaque)').hasMatch(queGana((a.copia()..ciega = true).juega(x.jugada), x.contesta!, rival: true));

  static String _baja(String t) => t[0].toLowerCase() + t.substring(1);

  @override
  Widget build(BuildContext context) {
    final c = s.dice;
    if (c == null) return Align(alignment: Alignment.centerLeft, child: Text('Está calculando…', style: tx(20, color: cian)));
    if (s.mira case final n?) {
      final x = c.ideas[n], n2 = (a.copia()..ciega = true).juega(x.jugada), r = x.contesta == null ? (n2.ganador == 0 ? 'Y habéis ganado.' : 'Y te vuelve a tocar.') : 'Te contesta: ${_baja(queGana(n2, x.contesta!, rival: true))}';
      return Row(children: [
        _casilla('ideas_todas', 'Ver las tres ideas', borde, () => mira(null), const Dibujo('deshacer', 22), ancho: 46),
        const SizedBox(width: 8),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text('${n + 1}. ${x.gana}', style: tx(18)))),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(r, style: tx(17, color: x.contesta == null ? oro : duele(a, x) ? _alerta : cian)))),
          ]),
        ),
        const SizedBox(width: 8),
        _casilla('idea_hace', 'Hacer la idea ${n + 1}', oro, () => hace(x.jugada), Text('Hacerla', textScaler: TextScaler.noScaling, style: tx(17, color: oro)), ancho: 78),
      ]);
    }
    return Row(children: [
      for (final (n, x) in c.ideas.indexed) ...[
        if (n > 0) const SizedBox(width: 6),
        Expanded(
          child: _casilla('idea$n', 'Idea ${n + 1}: ${x.gana}', borde, () => mira(n), Row(children: [
            Text('${n + 1}', textScaler: TextScaler.noScaling, style: tx(22, color: oro)),
            const SizedBox(width: 5),
            Expanded(child: Text(x.gana, maxLines: 2, textScaler: TextScaler.noScaling, style: tx(14))),
          ])),
        ),
      ],
    ]);
  }
}

/// Al acabar: en cuántos turnos se decidía algo y qué tal decidiste.
class _CuentaCentauro extends StatelessWidget {
  const _CuentaCentauro(this.b);
  final Balance b;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: _Caja(
          key: const ValueKey('balance'),
          borde: oro,
          child: Row(children: [
            const Dibujo('cuaderno', 40),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (n, t) in b.cuento.indexed) Text(t, style: tx(18, color: n == 0 ? cian : hueso))])),
          ]),
        ),
      );
}
