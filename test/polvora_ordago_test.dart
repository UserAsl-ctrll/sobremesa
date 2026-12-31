import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/memoria.dart';
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_red.dart';
import 'package:sobremesa/polvora_reglas.dart';

import 'ayuda.dart';
import 'ayuda_red.dart';

const _nada = '........';
final _partes = Parte.junta(const [Parte.rey, Parte.muros, Parte.barriles, Parte.ordago]);
Partida _con(List<String> f, {int personas = 1, int turno = 0, int hechas = 12}) =>
    Partida.grande(personas: personas, semilla: 1, partes: _partes)..arena = (Arena.dibujada(f, turno: turno, partes: _partes)..hechas = hechas);

/// Quien juega primero gana de calle, o va perdido.
const _gana = ['r.......', _nada, _nada, _nada, 'T.......', _nada, 'DT......', '.......R'], _pierde = ['rd.....t', 't.......', _nada, _nada, _nada, _nada, '......P.', '.......R'];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'polvora_primeras_g': 0xFFFFFF, 'polvora_pistas': 0xFFFFFF});
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
  });

  group('la cuenta', () {
    test('suma bajas ajenas y lo vistoso, no las propias, y coincide con la proeza', () {
      final a = Arena.dibujada(['..pp...r', _nada, _nada, _nada, _nada, '..*.....', '..T.....', '.......R'], partes: _partes), ev = <Evento>[], b = a.juega((50, 42), ev);
      final l = cuentaGolpe(ev, 0, b.ganador);
      expect(l.where((x) => x == 40).length, 2);
      expect(l.length, greaterThan(2));
      expect(cuentaGolpe(ev, 1, b.ganador).any((x) => x >= 40), isFalse);
      final p = _con(const [_nada])..arena = a;
      p.aplica((50, 42));
      expect(p.proezas.single.puntos, l.fold(0, (x, y) => x + y));
    });

    testWidgets('se ve crecer debajo del tablero, se guarda el récord y se va sola', (t) async {
      final p = _con(['..pp...r', _nada, _nada, _nada, _nada, '..*.....', '..T.....', '.......R']);
      final m = await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'x')));
      await toca(t, 'c50');
      await toca(t, 'c42');
      await t.tap(clave('c42'));
      final vistos = <int>[];
      for (var n = 0; n < 200; n++) {
        await t.pump(const Duration(milliseconds: 30));
        if (clave('cuenta').evaluate().isEmpty) continue;
        final x = int.parse(t.widget<Text>(clave('cuenta')).data!);
        if (vistos.isEmpty || vistos.last != x) vistos.add(x);
        expect(t.getRect(clave('cuenta')).top, greaterThanOrEqualTo(t.getRect(find.byType(TableroTactil)).bottom));
      }
      expect(vistos.length, greaterThan(2));
      expect(vistos, [...vistos]..sort());
      expect(m.numero('polvora_golpe', 0), vistos.last);
      await t.pumpAndSettle();
      expect(clave('cuenta'), findsNothing);
    });
  });

  group('el trato', () {
    test('tres distintos, sin repetir lo que lleva cada cual y solo de lo abierto', () {
      for (var n = 0; n < 300; n++) {
        final partes = Parte.grande(n % 9 + 1), z = Random(n);
        var mias = <Cartucho>[], suyas = <Cartucho>[];
        for (var k = 0; k < (n % 9 < 4 ? 3 : maxCartuchos); k++) {
          final l = tratos(z, [...mias, ...Tropa.jinetes.cartas], suyas, partes);
          expect(l.length, 3);
          expect({for (final x in l) ...[x.tuya, x.suya]}.length, 6);
          for (final x in l) {
            expect(mias.contains(x.tuya) || suyas.contains(x.suya) || Tropa.jinetes.cartas.contains(x.tuya), isFalse);
            for (final c in [x.tuya, x.suya]) {
              expect(c.pide == null || hayParte(partes, c.pide!), isTrue);
            }
          }
          // Si algo de lo que lleva cada cual tiene pareja libre, sale. Y cada uno se lleva una de su talla.
          final lleva = [...mias, ...Tropa.jinetes.cartas];
          if (Cartucho.locas.any((c) => Duo.con(lleva, c) != null && (c.pide == null || hayParte(partes, c.pide!)))) expect(l.any((x) => Duo.con(lleva, x.tuya) != null), isTrue);
          final orden = [...l]..sort((x, y) => fuerzas.indexOf(x.tuya) - fuerzas.indexOf(y.tuya));
          expect([for (final x in orden) fuerzas.indexOf(x.suya)], [for (final x in orden) fuerzas.indexOf(x.suya)]..sort());
          mias = [...mias, l.first.tuya];
          suyas = [...suyas, l.first.suya];
        }
      }
      expect(fuerzas.toSet(), Cartucho.locas.toSet());
      // El ejército del móvil se arrima a sus cartas, pero puede salir cualquiera.
      final z = Random(2), sale = [for (var n = 0; n < 400; n++) tropaRival(z, [Cartucho.granada])];
      expect(sale.toSet(), Tropa.values.toSet());
      expect(sale.where((x) => x == Tropa.corte).length, greaterThan(150));
      // Ningún ejército trae ya una de las del móvil: el trato siempre se nota.
      expect(Tropa.values.any((x) => x.cartas.any(pegas.contains)), isFalse);
      expect(Partida.desmascara(Partida.mascara(Cartucho.values)), Cartucho.values);
    });
  });

  group('el órdago', () {
    test('una vez, en tu turno y con partido por delante', () {
      final p = _con(_gana);
      expect([p.vale(0, ['ordago']), p.vale(1, ['ordago']), _con(_gana, hechas: 3).puedeCantar(0)], [true, false, false]);
      final m = p.arena.jugadas.first;
      p.hace(0, ['ordago']);
      expect([p.vale(0, ['mueve', m.$1, m.$2]), p.vale(0, ['acepta']), p.vale(1, ['acepta']), p.vale(1, ['retira'])], [false, false, true, true]);
      final q = Partida.deJson(jsonDecode(jsonEncode(p.aJson())) as Map<String, dynamic>);
      expect((q.ordago, q.canta), (Ordago.cantado, 0));
      p.hace(1, ['acepta']);
      expect((p.enJuego, p.puedeCantar(0), p.vale(0, ['mueve', m.$1, m.$2])), (2, false, true));
      q.hace(1, ['retira']);
      expect((q.enJuego, q.arena.ganador, q.retirado), (1, 0, 1));
    });

    test('la app se retira si va perdida, acepta si va ganando y decide siempre lo mismo', () {
      expect((_con(_gana).aceptaApp, _con(_pierde).aceptaApp), (false, true));
      expect(_con(_gana, turno: 1).cantaApp, _con(_gana, turno: 1).cantaApp);
      expect(_con(_pierde, personas: 2, turno: 1).cantaApp, isFalse);
    });

    test('doble cuenta dos en victorias, racha y tratos; retirarse conserva la racha', () async {
      SharedPreferences.setMockInitialValues({'polvora_racha': 2, 'polvora_cartas': Cartucho.mula.bit, 'polvora_suyas': Cartucho.granada.bit});
      final m = Memoria(await SharedPreferences.getInstance());
      apuntaGrande(m, _con(_gana)..ordago = Ordago.cantado..canta = 1..responde(false));
      expect([m.numero('polvora_gd', 0), rachaDe(m), cartasDe(m), suyasDe(m)], [1, 2, [Cartucho.mula], [Cartucho.granada]]);
      apuntaGrande(m, _con(_gana)..ordago = Ordago.doble..arena.ganador = 0);
      expect((m.numero('polvora_gv', 0), rachaDe(m), m.numero('polvora_elige', 0)), (2, 4, 2));
      apuntaGrande(m, _con(_gana)..ordago = Ordago.doble..arena.ganador = 1);
      expect((m.numero('polvora_gd', 0), rachaDe(m), cartasDe(m).length, suyasDe(m).length, tocaCarta(m)), (3, 0, 0, 0, false));
    });

    testWidgets('contra el móvil: cantar, que se retire y cobrar una', (t) async {
      final m = await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: _con(_gana), memoria: m, clave: 'polvora_grande')));
      await toca(t, 'ordago');
      await toca(t, 'canta_ordago');
      expect(find.text('¡Don Anselmo se retira!'), findsOneWidget);
      await toca(t, 'ronda');
      expect((m.numero('polvora_gv', 0), rachaDe(m)), (1, 1));
    });

    testWidgets('si acepta, vale doble y ya no se deshace; se guarda a medias', (t) async {
      final m = await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: _con(_pierde), memoria: m, clave: 'polvora_grande')));
      await toca(t, 'ordago');
      await toca(t, 'canta_ordago');
      expect(find.textContaining('vale doble'), findsOneWidget);
      expect(clave('ordago'), findsNothing);
      expect(Partida.deJson(jsonDecode(m.aMedias('polvora_grande')!) as Map<String, dynamic>).enJuego, 2);
    });

    testWidgets('si lo canta el móvil, se contesta al volver y se escapa sin perder la racha', (t) async {
      SharedPreferences.setMockInitialValues({'polvora_racha': 3, 'polvora_primeras_g': 0xFFFFFF, 'polvora_pistas': 0xFFFFFF});
      final p = _con(_pierde, turno: 1)..cantaOrdago(1), m = await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'polvora_grande')));
      // Mientras tanto no se mueve nadie.
      expect(clave('c54'), findsNothing);
      await toca(t, 'retira');
      expect(find.text('¡Te has escapado!'), findsOneWidget);
      expect(clave('deshacer'), findsNothing);
      await toca(t, 'ronda');
      expect((m.numero('polvora_gd', 0), rachaDe(m)), (1, 3));
      expect(find.textContaining('sigue en pie'), findsOneWidget);
    });

    testWidgets('en un móvil para dos contesta el otro, y la cuenta de hoy sigue en la revancha', (t) async {
      final p = _con(const ['r..T....', _nada, _nada, _nada, _nada, _nada, _nada, '.......R'], personas: 2);
      await pon(t, (m) => MaterialApp(home: PolvoraJuego(partida: p, memoria: m, clave: 'polvora_duo')));
      await toca(t, 'ordago');
      await toca(t, 'canta_ordago');
      await toca(t, 'acepta');
      await toca(t, 'c3');
      await toca(t, 'c0');
      await toca(t, 'ronda');
      expect(find.textContaining('Vais 2 a 0'), findsOneWidget);
      await toca(t, 'otra');
      expect(find.text('Cara a cara · 2 a 0'), findsOneWidget);
    });

    test('en dos móviles: los dos llegan a lo mismo y el marcador suma dos', () async {
      final a = DueloAbierto(gente(0), semilla: 3, partes: _partes);
      addTearDown(a.dispose);
      final x = Mano(a, 1)..sola = false;
      await a.abre(enPuerto: 0);
      final b = DueloInvitado(gente(1), aqui, enPuerto: a.enPuerto!), y = Mano(b, 2)..sola = false;
      addTearDown(b.dispose);
      await hasta(() => x.vez > 0 && y.vez > 0, 'entra');
      void manda(int l, Orden o) => (l == 0 ? a : b).pide(o);
      while (x.p.arena.hechas < Envite.desde) {
        final m = piensa(x.p.arena, cabezas[0], Random(1)), n = x.p.arena.hechas, z = x.p.arena;
        manda(z.turno, ['mueve', m.$1, m.$2]);
        await hasta(() => !identical(x.p.arena, z) && foto(x.p) == foto(y.p), 'jugada $n');
      }
      expect(x.p.arena.ganador, isNull);
      final t = x.p.arena.turno;
      manda(t, ['ordago']);
      await hasta(() => x.p.ordago == Ordago.cantado && y.p.ordago == Ordago.cantado, 'canta');
      manda(1 - t, ['acepta']);
      await hasta(() => x.p.enJuego == 2 && y.p.enJuego == 2, 'acepta');
      x.sola = y.sola = true;
      final m = piensa(x.p.arena, cabezas[0], Random(1));
      manda(t, ['mueve', m.$1, m.$2]);
      await hasta(() => x.p.fase == Fase.fin && y.p.fase == Fase.fin, 'final');
      expect(foto(x.p), foto(y.p));
      a.pide(['otra']);
      b.pide(['otra']);
      await hasta(() => a.vez > 1 && b.vez > 1, 'revancha');
      expect(a.marcador.reduce(max), 2);
      expect(b.marcador, a.marcador);
    });
  });
}
