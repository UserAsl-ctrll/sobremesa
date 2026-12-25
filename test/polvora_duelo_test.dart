import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_red.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/red.dart';

import 'ayuda.dart';

/// El otro móvil, sin red: guarda la partida buena y juega solo.
class Falso extends Duelo {
  Falso(int lado, {int semilla = 4}) : buena = Partida.red(semilla: semilla), super(lado, const Yo('yo-mismo', 'Ana', 0)) {
    rival = 'Leo';
  }
  Partida buena;
  final pedidas = <Orden>[];
  bool cortada = false;
  int? _mia;
  String? fin;
  @override
  bool get corta => cortada;
  @override
  String? get cerrada => fin;
  void llega() {
    vez++;
    acabado = false;
    cola.clear();
    estado = Partida.deJson(jsonDecode(jsonEncode(buena.aJson())) as Mensaje)..quien = lado;
    notifyListeners();
  }

  void avisa() => notifyListeners();
  void _da(int b, Orden o) {
    cola.add((b, o));
    notifyListeners();
  }

  void orden(int b, Orden o) {
    if (!buena.vale(b, o)) return;
    buena.hace(b, o);
    _da(b, o);
  }

  @override
  void pide(Orden o) {
    pedidas.add(o);
    if (o case ['puja', final int n]) {
      _mia = n;
      return _da(lado, ['sellado']);
    }
    if (o case ['otra']) return _da(lado, ['quiere']);
    orden(lado, o);
  }

  /// El rival hace lo que le toque. Falso si no le toca nada.
  bool juega(Random z) {
    final b = 1 - lado, p = buena..quien = b;
    if (p.listos[b]) return false;
    if (p.fase == Fase.juega && p.arena.ganador == null) {
      if (p.arena.turno != b) return false;
      final m = piensa(p.arena, cabezas[0], z);
      orden(b, ['mueve', m.$1, m.$2]);
      return true;
    }
    if (p.fase == Fase.subasta && !p.selladas) {
      if (_mia == null) return false;
      final o = <Object?>['pujas', b == 0 ? 1 : _mia, b == 0 ? _mia : 1];
      _mia = null;
      p.hace(b, o);
      _da(b, o);
      return true;
    }
    if (p.fase == Fase.fin) return false;
    if (p.fase == Fase.tienda && p.hayTirada) orden(b, ['tira']);
    if (p.fase == Fase.tienda && p.salida.isNotEmpty) orden(b, ['elige', 0]);
    orden(b, ['listo']);
    return true;
  }

  @override
  void dice(int n) {}
}

Widget app(Widget w) => MaterialApp(key: UniqueKey(), debugShowCheckedModeBanner: false, home: w);

/// Lo que hace una persona con su móvil hasta que acaba la fase en la que está.
Future<void> actua(WidgetTester t, Falso d, Random z) async {
  final p = d.buena;
  int g(int i) => d.lado == 0 ? i : p.arena.tab.length - 1 - i;
  switch (p.fase) {
    case Fase.coloca:
      final a = p.arena, l = [for (var i = 0; i < a.tab.length; i++) if (esPieza(a.tab[i]) && bandoDe(a.tab[i]) == d.lado) i];
      await toca(t, 'c${g(l[0])}');
      await toca(t, 'c${g(l[1])}');
      expect(d.pedidas.last, ['cambia', l[0], l[1]]);
      await toca(t, 'listo');
      expect(find.textContaining('Esperando a Leo'), findsWidgets);
    case Fase.juega when p.arena.ganador != null:
      final solo = !p.listos[1 - d.lado];
      await toca(t, 'ronda');
      if (solo) expect(find.text('Esperando…'), findsOneWidget);
    case Fase.juega:
      if (p.arena.turno != d.lado) break;
      final m = piensa(p.arena, cabezas[0], z);
      if (esPoder(m)) {
        await t.tap(clave('poder${d.lado}'));
        await t.pump();
      }
      if (esTirada(m)) {
        await t.tap(clave('forja${d.lado}'));
        await t.pumpAndSettle();
        await t.tap(clave('receta_palanca'));
        await t.pumpAndSettle();
      } else if (esForja(m)) {
        await t.tap(clave('forja${d.lado}'));
        await t.pumpAndSettle();
        await t.tap(clave('receta_${Receta.values[m.$1 - forja].name}'));
        await t.pumpAndSettle();
      } else {
        await t.tap(clave(m.$1 < 0 ? 'refuerzo${d.lado}${-1 - m.$1}' : 'c${g(m.$1 % poder)}'));
      }
      await t.pump();
      final pedidas = d.pedidas.length;
      await t.tap(clave('c${g(m.$2)}'));
      await t.pumpAndSettle();
      // Una explosión se enseña con el primer toque y se pide con el segundo.
      if (d.pedidas.length == pedidas) await toca(t, 'c${g(m.$2)}');
      expect(d.pedidas.last, ['mueve', m.$1, m.$2]);
    case Fase.subasta when p.selladas:
      await toca(t, 'cobrar');
      expect(find.textContaining('Esperando a Leo'), findsWidgets);
    case Fase.subasta:
      expect(clave('soy_yo'), findsNothing);
      await toca(t, 'mas');
      await toca(t, 'sellar');
      expect(d.pedidas.last, ['puja', 1]);
      expect(find.textContaining('Esperando el sobre de Leo'), findsOneWidget);
    case Fase.tienda:
      p.quien = d.lado;
      if (p.hayTirada) {
        await toca(t, 'palanca');
        p.quien = d.lado;
        if (p.salida.isNotEmpty) await toca(t, 'rodillo0');
      }
      await toca(t, 'siguiente');
      expect(find.textContaining('Esperando a Leo'), findsWidgets);
    case Fase.fin:
  }
}

void main() {
  setUpAll(() async {
    await cargaLetras();
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });
  setUp(() => SharedPreferences.setMockInitialValues({'polvora_escuela': 1}));

  for (final (n, (tam, letra)) in tamanos.indexed) {
    final lado = n.isEven ? 1 : 0;
    testWidgets('un duelo entero visto desde el lado $lado cabe en $tam', (t) async {
      final d = Falso(lado), z = Random(5);
      await pon(t, (m) => app(DueloPantalla(duelo: d, memoria: m, codigo: 'AB3D')), tam: tam, letra: letra);
      expect(clave('codigo'), findsOneWidget);
      d.llega();
      await t.pumpAndSettle();
      final vistas = <Fase>{};
      for (var pasos = 0; d.buena.fase != Fase.fin; pasos++) {
        expect(pasos, lessThan(900));
        if (vistas.length == 4) {
          // Ya se ha visto todo: el resto, sin tocar la pantalla.
          d.buena
            ..fase = Fase.fin
            ..victorias = [3, 1]
            ..ronda = 2;
          break;
        }
        final f = d.buena.fase;
        await actua(t, d, z);
        d.juega(z);
        await t.pumpAndSettle();
        if (d.buena.fase != f) vistas.add(f);
      }
      expect(vistas, hasLength(4));
      d.llega();
      await t.pumpAndSettle();
      expect(find.text(lado == 0 ? '¡Duelo ganado!' : 'Gana Leo'), findsOneWidget);
      d._da(1 - lado, ['quiere']);
      await t.pumpAndSettle();
      expect(find.text('¡Leo quiere revancha!'), findsOneWidget);
      await toca(t, 'otra');
      expect(d.pedidas.last, ['otra']);
      expect(find.text('Esperando a Leo…'), findsOneWidget);
    });
    testWidgets('la entrada y la búsqueda caben en $tam', (t) async {
      await pon(t, (m) => app(DueloEntrada(memoria: m)), tam: tam, letra: letra);
      await toca(t, 'abrir');
      expect(find.textContaining('Escribe tu nombre'), findsOneWidget);
      final yo = InternetAddress('192.168.1.20');
      InternetAddress? va;
      Widget busca(List<Hallada> l) => app(Builder(builder: (c) => TextButton(onPressed: () async => va = await Navigator.push(c, MaterialPageRoute<InternetAddress>(builder: (_) => BuscaDuelo(con: () async => l, mias: () async => [yo]))), child: const Text('va'))));
      final hay = Hallada(InternetAddress('192.168.1.7'), 'Leo', 1, 1, false);
      for (final l in [<Hallada>[], [hay]]) {
        await pon(t, (_) => busca(l), tam: tam, letra: letra);
        await t.tap(find.text('va'));
        await t.pumpAndSettle();
        if (l.isEmpty) {
          expect(find.textContaining('Buscando duelos'), findsOneWidget);
          await t.enterText(clave('escribe'), codigoDe(InternetAddress('192.168.1.9')));
          await t.pumpAndSettle();
          expect(va?.address, '192.168.1.9');
        } else {
          await toca(t, 'duelo_Leo');
          expect(va?.address, '192.168.1.7');
        }
      }
    });
  }
  testWidgets('la invitación se pega entera; si lo copiado no lo es, se dice', (t) async {
    var copiado = 'la lista de la compra';
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async => c.method == 'Clipboard.getData' ? {'text': copiado} : null);
    String? va;
    await pon(t, (_) => MaterialApp(home: Builder(builder: (c) => TextButton(onPressed: () async => va = await Navigator.push(c, MaterialPageRoute<String>(builder: (_) => const EscribeInvitacion())), child: const Text('va')))));
    await t.tap(find.text('va'));
    await t.pumpAndSettle();
    await toca(t, 'pegar');
    expect(find.textContaining('no es una invitación'), findsOneWidget);
    copiado = invitacion('BCDFGH');
    await toca(t, 'pegar');
    expect(va, 'BCDFGH');
  });
  testWidgets('no se ve la banda del rival mientras se coloca, ni se toca lo suyo', (t) async {
    final d = Falso(1);
    await pon(t, (m) => app(DueloPantalla(duelo: d, memoria: m)));
    d.llega();
    await t.pumpAndSettle();
    final e = t.widget<TableroTactil>(find.byType(TableroTactil));
    expect(e.arena.tab.where((c) => esPieza(c) && bandoDe(c) == 0), isEmpty);
    expect(e.arena.tab.where((c) => esPieza(c)), isNotEmpty);
    await toca(t, 'c0');
    await toca(t, 'c1');
    expect(d.pedidas, isEmpty);
  });
  testWidgets('se corta, vuelve, se cierra; salir pregunta antes', (t) async {
    final d = Falso(0);
    await pon(t, (m) => app(DueloPantalla(duelo: d, memoria: m)));
    d.llega();
    await t.pumpAndSettle();
    d
      ..cortada = true
      ..avisa();
    await t.pumpAndSettle();
    expect(find.text('Esperando a Leo…'), findsOneWidget);
    await t.tap(find.byTooltip('Volver'));
    await t.pumpAndSettle();
    expect(find.text('¿Dejar el duelo?'), findsOneWidget);
    await t.tap(find.text('Seguir jugando'));
    await t.pumpAndSettle();
    await toca(t, 'charla');
    await toca(t, 'frase1');
    d
      ..fin = 'Se ha perdido la partida.'
      ..avisa();
    await t.pumpAndSettle();
    expect(clave('fuera'), findsOneWidget);
  });
}
