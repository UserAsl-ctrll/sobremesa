import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/bancales.dart';
import 'package:sobremesa/bancales_red.dart';
import 'package:sobremesa/bancales_reglas.dart';
import 'package:sobremesa/polvora_red.dart' show DueloAbierto, DueloInvitado;
import 'package:sobremesa/red.dart';
import 'package:sobremesa/red_cerca.dart';
import 'package:sobremesa/red_lejos.dart';

import 'ayuda.dart';
import 'ayuda_red.dart' show aqui, gente, hasta;

/// La pantalla sin pantalla: cumple lo que llega y juega sola.
class Mano {
  Mano(this.d, int s) : z = Random(s) {
    d.addListener(mira);
  }
  final DueloBancales d;
  final Random z;
  late Mesa p;
  int vez = 0, hechas = 0;
  bool sola = true;
  void mira() {
    if (d.estado == null) return;
    if (vez != d.vez) {
      vez = d.vez;
      p = d.estado!;
    }
    while (d.cola.isNotEmpty) {
      if (d.cola.removeFirst().$2 case ['juega', final int c, final int x, final int y]) {
        p.monte.juega((c, x, y));
        hechas++;
      }
    }
    if (sola && !d.corta && !p.monte.acabada && p.monte.turno == p.color(d.lado)) juega();
  }

  void juega() {
    final (c, x, y) = Cabeza(p.monte, 12, z).piensa().jugada;
    d.pide(['juega', c, x, y]);
  }
}

String foto(Mesa p) => jsonEncode(p.aJson());

/// El otro móvil, sin red.
class Falso extends DueloBancales {
  Falso(int lado, {int negras = 0}) : buena = Mesa.nueva(6, negras: negras, semilla: 4), super(lado, const Yo('yo-mismo', 'Ana', 0)) {
    rival = 'Leo';
    vez = 1;
    estado = Mesa.deJson(jsonDecode(jsonEncode(buena.aJson())) as Mensaje);
  }
  final Mesa buena;
  final pedidas = <Orden>[];
  bool cortada = false;
  @override
  bool get corta => cortada;
  void da(int b, Orden o) {
    cola.add((b, o));
    notifyListeners();
  }

  void avisa() => notifyListeners();
  @override
  void pide(Orden o) => pedidas.add(o);
  @override
  void dice(int n) {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BancalesJuego.quieto = true;
  });

  Future<(BancalesAbierto, Mano)> abre({int semilla = 3, int casillas = 6, bool sola = true, void Function(String?)? alGuardar}) async {
    final a = BancalesAbierto(gente(0), semilla: semilla, casillas: casillas, alGuardar: alGuardar);
    addTearDown(a.dispose);
    final m = Mano(a, 1)..sola = sola;
    await a.abre(enPuerto: 0);
    return (a, m);
  }

  test('dos móviles juegan partidas enteras, cuentan igual y en la revancha cambian los colores', () async {
    String? guardada;
    final (a, x) = await abre(alGuardar: (t) => guardada = t);
    final b = BancalesInvitado(gente(1), aqui, enPuerto: a.enPuerto!);
    addTearDown(b.dispose);
    final y = Mano(b, 2);
    for (var n = 1; n <= 4; n++) {
      await hasta(() => x.vez >= n && y.vez >= n && x.p.monte.acabada && y.p.monte.acabada, 'final $n');
      expect(foto(x.p), foto(y.p));
      expect(x.p.negras, (n - 1) % 2);
      expect(x.p.gana, y.p.gana);
      expect(guardada, isNull, reason: 'lo acabado no se guarda');
      a.pide(['otra']);
      b.pide(['otra']);
      await hasta(() => a.vez > n && b.vez > n, 'revancha');
      expect(a.marcador, b.marcador);
      expect(a.marcador[0] + a.marcador[1], n);
    }
    expect(x.hechas, y.hechas);
  });

  test('si se corta, quien vuelve se pone al día; y una partida guardada se sigue', () async {
    String? guardada;
    final (a, x) = await abre(casillas: 7, alGuardar: (t) => guardada = t);
    final vias = <Via>[];
    final b = BancalesInvitado.por(gente(1), () async {
      final v = ViaWifi(await Socket.connect(aqui, a.enPuerto!));
      vias.add(v);
      return v;
    });
    addTearDown(b.dispose);
    final y = Mano(b, 2);
    await hasta(() => x.hechas > 8, 'unas jugadas');
    vias.last.cierra();
    await hasta(() => a.corta || b.corta, 'se nota');
    await hasta(() => x.vez > 0 && y.vez > 1 && x.p.monte.acabada && y.p.monte.acabada, 'final');
    expect(foto(x.p), foto(y.p));
    expect(vias.length, 2);
    // Otra, a medias: se cierra y se abre con lo guardado.
    x.sola = y.sola = false;
    a.pide(['otra']);
    b.pide(['otra']);
    await hasta(() => y.p.negras == 1 && !y.p.monte.acabada, 'revancha');
    b.pide(['juega', -1, 10, -1]);
    await hasta(() => x.p.monte.tab[10] == negra, 'jugada');
    final c = BancalesAbierto(gente(0), sigue: Mesa.deJson(jsonDecode(guardada!) as Mensaje));
    addTearDown(c.dispose);
    await c.abre(enPuerto: 0);
    final e = BancalesInvitado(gente(2), aqui, enPuerto: c.enPuerto!);
    addTearDown(e.dispose);
    await hasta(() => e.estado != null, 'sigue');
    expect(foto(e.estado!), foto(x.p));
  });

  test('lo que no vale no se cumple, venga como venga', () async {
    final (a, x) = await abre(sola: false);
    final b = BancalesInvitado(gente(1), aqui, enPuerto: a.enPuerto!), y = Mano(b, 2)..sola = false;
    addTearDown(b.dispose);
    await hasta(() => x.vez > 0 && y.vez > 0, 'entra');
    for (final o in <Orden>[
      ['juega', -1, 3, -1],
      ['juega', -1, 999, -1],
      ['juega', 99, 0, 0],
      ['juega', -5, -5, -5],
      ['juega', 'x', 0, 0],
      ['otra'],
      ['mueve', 1, 2],
      [],
    ]) {
      b.pide(o);
    }
    // Una frase detrás: cuando llega, ya ha llegado todo lo de antes.
    final dicho = a.dichas.first;
    b.dice(0);
    await dicho;
    expect(x.hechas, 0);
    a.pide(['juega', -1, 14, -1]);
    await hasta(() => y.hechas == 1, 'la buena');
    b.pide(['juega', -1, 14, -1]);
    b.pide(['juega', -1, 15, -1]);
    b.pide(['juega', -1, 16, -1]);
    await hasta(() => y.hechas == 2, 'responde');
    a.pide(['juega', -1, 20, -1]);
    await hasta(() => y.hechas == 3, 'sigue');
    expect(y.p.monte.tab[15], blanca);
    expect(y.p.monte.tab[16], vacia, reason: 'no era su turno');
    expect(foto(x.p), foto(y.p));
  });

  test('quien viene de Pólvora no entra en Bancales, ni al revés, y se le dice por qué', () async {
    final (a, _) = await abre();
    final b = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!);
    addTearDown(b.dispose);
    await hasta(() => b.cerrada != null, 'le cierran');
    expect(b.cerrada, contains('otro juego'));
    final p = DueloAbierto(gente(0), semilla: 1);
    addTearDown(p.dispose);
    await p.abre(enPuerto: 0);
    final c = BancalesInvitado(gente(1), aqui, enPuerto: p.enPuerto!);
    addTearDown(c.dispose);
    await hasta(() => c.cerrada != null, 'le cierran');
    expect(c.cerrada, contains('otro juego'));
    expect([a.estado, p.estado], [null, null]);
    expect(servicioDe('bancales'), isNot(servicioDe('polvora')), reason: 'por Bluetooth ni se ven');
  });

  test('la partida más larga cabe de sobra en un mensaje', () {
    final z = Random(2);
    var mas = 0;
    for (var s = 0; s < 6; s++) {
      final p = Mesa.nueva(8, semilla: s);
      while (!p.monte.acabada) {
        p.monte.juega(Cabeza(p.monte, 6, z).piensa().jugada);
      }
      mas = max(mas, foto(p).length);
    }
    expect(mas, lessThan(12000));
  });

  test('la invitación se puede pegar entera', () => expect(codigoEn(invitacionBancales('BCDFGH')), 'BCDFGH'));

  Future<Falso> juego(WidgetTester t, int lado, {int negras = 0}) async {
    final d = Falso(lado, negras: negras);
    addTearDown(d.dispose);
    await pon(t, (m) => MaterialApp(home: BancalesJuego(partida: Partida(Modo.red, d.estado!.monte, semilla: 4), memoria: m, red: d)));
    return d;
  }

  testWidgets('en la pantalla: se pide, se cumple al volver, y el otro juega', (t) async {
    final d = await juego(t, 0), m = d.estado!.monte;
    expect(find.text('Contra Leo'), findsOneWidget);
    await toca(t, 'b14');
    await toca(t, 'haz');
    expect(d.pedidas.single, ['juega', -1, 14, -1]);
    expect(m.hechas, 0);
    await toca(t, 'b15');
    await toca(t, 'b15');
    expect(d.pedidas.length, 1, reason: 'mientras no vuelve, no se pide otra');
    d.da(0, ['juega', -1, 14, -1]);
    await t.pumpAndSettle();
    expect(m.tab[14], negra);
    expect(find.text('Juega Leo.'), findsOneWidget);
    d.da(1, ['juega', -1, 15, -1]);
    await t.pumpAndSettle();
    expect(m.tab[15], blanca);
    expect(find.text('Te toca.'), findsOneWidget);
    // Se corta: no se puede jugar, y se dice.
    d
      ..cortada = true
      ..avisa();
    await t.pumpAndSettle();
    expect(find.textContaining('Se ha cortado'), findsOneWidget);
    await toca(t, 'b20');
    await toca(t, 'b20');
    expect(d.pedidas.length, 1);
  });

  testWidgets('quien entra lleva las blancas y se ve abajo; al final, marcador y revancha', (t) async {
    final d = await juego(t, 1), m = d.estado!.monte;
    expect(t.getCenter(find.text('Tú')).dy, greaterThan(t.getCenter(find.text('Leo')).dy));
    await toca(t, 'b14');
    expect(d.pedidas, isEmpty, reason: 'salen las negras');
    d
      ..da(0, ['juega', -1, 14, -1])
      ..da(1, ['juega', -1, -1, -1])
      ..da(0, ['juega', -1, -1, -1]);
    await t.pumpAndSettle();
    expect(m.acabada, isTrue);
    expect(d.acabado, isTrue);
    expect(find.text('Gana Leo'), findsOneWidget);
    expect(find.textContaining('Vais 0 a 1.'), findsOneWidget);
    d.da(0, ['quiere']);
    await t.pumpAndSettle();
    expect(find.textContaining('Leo quiere la revancha.'), findsOneWidget);
    await toca(t, 'otra');
    expect(d.pedidas.last, ['otra']);
    d.da(1, ['quiere']);
    await t.pumpAndSettle();
    expect(find.text('Esperando a Leo…'), findsOneWidget);
  });

  testWidgets('sin nombre no se abre, y por la wifi se entra tocando o con el código', (t) async {
    await pon(t, (m) => MaterialApp(home: RedBancales(memoria: m, camino: Camino.wifi)));
    await toca(t, 'abrir');
    expect(find.textContaining('Escribe tu nombre'), findsOneWidget);
    Object? va;
    final casa = InternetAddress('192.168.1.20'), otra = InternetAddress('192.168.1.7');
    for (final l in [<Hallada>[Hallada(otra, 'Leo', 1, 1, false)], <Hallada>[]]) {
      await pon(t, (_) => MaterialApp(key: UniqueKey(), home: Builder(builder: (c) => TextButton(onPressed: () async => va = await Navigator.push<Object>(c, MaterialPageRoute(builder: (_) => UnirseBancales(Camino.wifi, con: () async => l, mias: () async => [casa]))), child: const Text('ir')))));
      await t.tap(find.text('ir'));
      await t.pumpAndSettle();
      if (l.isNotEmpty) {
        await toca(t, 'con_Leo');
      } else {
        await t.enterText(clave('escribe'), codigoDe(otra));
        await t.pumpAndSettle();
      }
      expect(va, otra);
      va = null;
    }
  });
}
