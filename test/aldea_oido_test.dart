/// Lo que se oye en Empalizada: que cada sonido exista, que la música siga a la aldea y que los golpes caigan cuando se ven.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_pincel.dart' show Texturas;
import 'package:sobremesa/aldea_reglas.dart';
import 'package:sobremesa/sonido.dart';


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Texturas.carga);

  test('cada sonido que se pide existe, y no sobra ninguno', () {
    final hay = {for (final f in Directory('assets/sonidos/aldea').listSync()) f.uri.pathSegments.last.replaceAll('.mp3', '')}, pide = <String>{};
    for (final f in Directory('lib').listSync().whereType<File>().where((f) => f.path.contains('/aldea'))) {
      for (final l in f.readAsLinesSync().where((l) => RegExp(r"_son\(|_uno\(|_toque\(|_sonidoToma =|Oficio\.lenador => \('hacha'|\[String n = |musicaDe|ambienteDe|'(viento|fuego|agua|pajaros|calma)'|\? '(tension|horda)'").hasMatch(l))) {
        pide.addAll(RegExp("'([a-z]+[0-9]?)'").allMatches(l).map((m) => m[1]!));
      }
    }
    final usa = {for (final h in hay) if (pide.contains(h) || pide.contains(h.replaceAll(RegExp(r'\d$'), ''))) h};
    expect(hay.difference(usa), isEmpty, reason: 'pesan y no suenan');
    for (final n in ['toque', 'campana', 'alarma', 'cuerno', 'hallazgo', 'pena', 'obra', 'hoja', 'tajo', 'flecha', 'mosquete', 'buho', 'lobo', 'ladrido', 'gallo', 'martillo1', 'calma', 'noche', 'tension', 'horda', 'viento', 'ventisca', 'fuego', 'agua', 'pajaros', for (final (x, c) in [('hacha', 3), ('pico', 3), ('yunque', 3), ('martillo', 3), ('gemido', 3), ('nieve', 4), ('tierra', 4)]) for (var k = 1; k <= c; k++) '$x$k']) {
      expect(hay, contains(n));
    }
  });

  test('todo junto pesa poco', () {
    final kb = Directory('assets/sonidos/aldea').listSync().whereType<File>().fold(0, (s, f) => s + f.lengthSync()) ~/ 1024;
    expect(kb, lessThan(5000));
  });

  test('la música sigue a la aldea: calma, noche, la horda que se ve venir y la horda', () {
    final a = Aldea(semilla: 3), oido = <String>[];
    while (a.dia < 9 && a.final_ == null) {
      a.tic();
      while (a.asuntos.isNotEmpty) {
        a.responde(0);
      }
      if (a.oferta.isNotEmpty) a.ningunaVentaja();
      if (a.fuera) continue;
      final m = musicaDe(a);
      if (a.ataque) expect(m, 'horda');
      if (oido.lastOrNull != m) oido.add(m);
    }
    expect(oido.toSet(), {'calma', 'noche', 'tension', 'horda'});
    expect(oido.indexOf('tension'), greaterThan(0));
  });

  test('el ambiente: la ventisca tapa al viento, los pájaros esperan a la primavera y el fuego se oye de cerca', () {
    final a = Aldea(semilla: 3);
    while (a.hora < 12) {
      a.tic();
    }
    expect(ambienteDe(a).keys, ['viento']);
    a.marcas['ventisca'] = a.marcas['ventisca_fin'] = a.dia;
    expect(ambienteDe(a).keys, ['ventisca']);
    expect(ambienteDe(a, cerca: 1, fuego: 1)['fuego']!, greaterThan(ambienteDe(a, cerca: .2, fuego: 1)['fuego']!));
    a.madera = 0;
    expect(ambienteDe(a, cerca: 1, fuego: 1).containsKey('fuego'), isFalse);
    a.marcas['ventisca'] = 999;
    a.paso = finInvierno * pasosPorDia + 4 * pasosPorHora;
    expect(ambienteDe(a).keys, contains('pajaros'));
  });

  test('un hacha suena una vez por golpe', () {
    final a = Aldea(semilla: 3), m = Mundo(a, 3), p = a.gente.first
      ..oficio = Oficio.lenador
      ..hace = Hace.trabaja
      ..destino = null
      ..lleva = '';
    for (final q in a.gente.skip(1)) {
      q.hace = Hace.casa;
    }
    var n = 0;
    for (var k = 0; k < 900; k++) {
      m.reloj += 1 / 60;
      n += golpesDesde(m, m.reloj - 1 / 60).length;
    }
    expect(n, inInclusiveRange(9, 11), reason: 'quince segundos, uno cada segundo y medio');
    p.destino = Punto(p.sitio.x + 5, p.sitio.y);
    m.reloj += 3;
    expect(golpesDesde(m, m.reloj - 3), isEmpty, reason: 'andando no se tala');
    m.dispose();
  });

  testWidgets('las capas suben despacio, se paran al llegar a cero y se cierran', (t) async {
    final dice = <(String, Object?)>[], canal = t.binding.defaultBinaryMessenger;
    // Cada reproductor abre su propio canal: se atienden todos.
    canal.allMessagesHandler = (c, _, m) async {
      if (!c.startsWith('xyz.luan/audioplayers')) return null;
      final l = const StandardMethodCodec().decodeMethodCall(m);
      dice.add((l.method, l.arguments));
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    };
    addTearDown(() => canal.allMessagesHandler = null);
    Sonido.activo = true;
    addTearDown(() => Sonido.activo = false);
    await t.runAsync(() async {
      for (var k = 0; k < 10; k++) {
        Sonido.fondo({'aldea/viento.mp3': .5}, .1);
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      Sonido.fondo(const {}, 99);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      Sonido.sinFondo();
    });
    final v = [for (final (m, a) in dice) if (m == 'setVolume') (a! as Map)['volume'] as double];
    expect(v, isNotEmpty);
    expect(v.first, lessThan(.1), reason: 'empieza flojo');
    expect(v.last, 0);
    expect(dice.map((d) => d.$1), contains('pause'));
  });

  testWidgets('la última pantalla que pide sonido es la que suena, y al irse vuelve la de antes', (t) async {
    final oye = <String>{};
    Sonido.espia = (n, _, _) => oye.add(n);
    addTearDown(() => Sonido.espia = null);
    Future<Set<String>> escucha() async {
      oye.clear();
      await t.pump(const Duration(seconds: 1));
      return {...oye};
    }

    final aldea = Oido(() => ('calma', const {'viento': .5}));
    expect(await escucha(), {'aldea/calma.mp3', 'aldea/viento.mp3'});
    final cine = Oido(() => ('horda', const {}));
    expect(await escucha(), {'aldea/horda.mp3'});
    cine.cierra();
    expect(await escucha(), {'aldea/calma.mp3', 'aldea/viento.mp3'});
    Oido.musica = false;
    expect(await escucha(), {'aldea/viento.mp3'}, reason: 'sin música, el viento sigue');
    Oido.musica = true;
    aldea.cierra();
    expect(await escucha(), isEmpty);
  });
}
