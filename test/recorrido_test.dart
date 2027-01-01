/// Pasa por las pantallas de los juegos y mide cada una.
/// Para verlas: `FOTOS=carpeta flutter test test/recorrido_test.dart`.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/bancales.dart' show BancalesJuego, BancalesPantalla, DueloBancalesPantalla, Modo, RedBancales, UnirseBancales;
import 'package:sobremesa/bancales_red.dart' show BancalesAbierto, Mesa;
import 'package:sobremesa/bancales.dart' as ban show Partida;
import 'package:sobremesa/bancales_escuela.dart';
import 'package:sobremesa/bancales_reglas.dart' as go;
import 'package:sobremesa/bancales_reglas.dart' show Carta, Naipe;
import 'package:sobremesa/bancales_subida.dart' show subida, tablero;
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_cadena_reglas.dart';
import 'package:sobremesa/polvora_mazmorra_reglas.dart';
import 'package:sobremesa/polvora_recortada_reglas.dart' hide Pieza;
import 'package:sobremesa/polvora_red.dart';
import 'package:sobremesa/portada.dart';
import 'package:sobremesa/polvora_misiones_reglas.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_viaje.dart';
import 'package:sobremesa/red.dart' as red;
import 'package:sobremesa/red_lejos.dart';

import 'ayuda.dart';
import 'medidas.dart';

Widget _app(Widget w) => MaterialApp(key: UniqueKey(), debugShowCheckedModeBanner: false, theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Inter'), home: w);

/// Una bajada que ya va por ese sótano.
Mazmorra _enSotano(int semilla, int piso) {
  final m = Mazmorra(semilla);
  while (m.piso < piso) {
    m
      ..momento = Momento.premio
      ..premios = 1
      ..elige(null);
  }
  return m;
}

void main() {
  setUpAll(cargaLetras);
  setUp(() {
    PolvoraJuego.enHilo = false;
    PolvoraJuego.quieto = true;
    SharedPreferences.setMockInitialValues({'poquer_nombre:a_medias': 'Leo'});
  });

  for (final (n, (tam, letra)) in const [(Size(360, 740), 1.0), (Size(320, 568), 1.0), (Size(360, 740), 1.5)].indexed) {
    Future<void> foto(WidgetTester t, String x) => retrata(t, '$x$n');

    group('$tam x$letra', () {
      testWidgets('portada y bancales', (t) async {
        SharedPreferences.setMockInitialValues({});
        BancalesJuego.quieto = true;
        await pon(t, (m) => _app(Portada(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'portada');
        await toca(t, 'juego_bancales');
        await foto(t, 'b_menu');
        await toca(t, 'sube');
        await foto(t, 'b_leccion');
        for (final l in lecciones) {
          if (l.carta != null) {
            await foto(t, 'b_leccion_carta');
            await toca(t, 'carta0');
          }
          await toca(t, 'b${l.buenas.first}');
          if (l.titulo.contains('terreno')) await foto(t, 'b_leccion_hecha');
          await toca(t, 'siguiente');
        }
        await foto(t, 'b_vado');
        await toca(t, 'b12');
        await foto(t, 'b_vado_pone');
        await toca(t, 'haz');
        await t.tap(find.byTooltip('Cómo se juega'));
        await t.pumpAndSettle();
        await foto(t, 'b_ayuda');
        // Con premio por elegir, y después en la cumbre con cuatro cartas.
        final m = await pon(t, (m) => _app(BancalesPantalla(memoria: m..ponNumero('bancales_escuela', 1)..ponNumero('bancales_paso', 4)..ponNumero('bancales_premio', 5)..guarda('bancales', null)..guarda('bancales_mano', '0,4'))), tam: tam, letra: letra);
        await foto(t, 'b_menu_cartas');
        await toca(t, 'sube');
        await toca(t, 'premio0');
        await foto(t, 'b_premio');
        await toca(t, 'me_lo_llevo');
        await foto(t, 'b_robledal');
        final z = Random(3), alta = tablero(subida.last, [const Naipe(Carta.alzar), const Naipe(Carta.niebla), const Naipe(Carta.viento, true), const Naipe(Carta.doble)], 4);
        for (var k = 0; k < 44; k++) {
          alta.juega(go.Cabeza(alta, 60, z).piensa().jugada);
        }
        if (alta.jugada) alta.juega(go.Cabeza(alta, 60, z).piensa().jugada);
        if (alta.turno == 1) alta.juega(go.Cabeza(alta, 60, z).piensa().jugada);
        alta
          ..agua = [9, 6]
          ..manos[0].clear()
          ..manos[0].addAll(const [Naipe(Carta.alzar), Naipe(Carta.niebla), Naipe(Carta.viento, true), Naipe(Carta.doble)]);
        await pon(t, (m) => _app(BancalesJuego(partida: ban.Partida(Modo.subida, alta, paso: 7), memoria: m)), tam: tam, letra: letra);
        await foto(t, 'b_cumbre');
        await toca(t, 'carta0');
        await toca(t, 'b27');
        await foto(t, 'b_cumbre_alza');
        await toca(t, 'sus_cartas');
        await foto(t, 'b_sus_cartas');
        await toca(t, 'entendido');
        await t.tap(find.byTooltip('De quién es cada casilla'));
        await t.pumpAndSettle();
        await foto(t, 'b_mapa');
        // El final, con sus cuentas.
        final fin = alta.copia();
        while (!fin.acabada) {
          fin.juega(go.Cabeza(fin, 60, z).piensa().jugada);
        }
        await pon(t, (m) => _app(BancalesJuego(partida: ban.Partida(Modo.subida, fin, paso: 4), memoria: m)), tam: tam, letra: letra);
        await foto(t, 'b_fin');
        await pon(t, (x) => _app(BancalesPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'duo');
        await foto(t, 'b_tamanos');
        await toca(t, 'lado7');
        await toca(t, 'b24');
        await toca(t, 'haz');
        await foto(t, 'b_duo');
        // En dos móviles.
        for (final c in Camino.values) {
          await pon(t, (m) => _app(RedBancales(key: UniqueKey(), memoria: m, camino: c)), tam: tam, letra: letra);
          await foto(t, 'b_red_${c.name}');
          final d = BancalesAbierto(const red.Yo('identificador', 'Ana', 1));
          await pon(t, (m) => _app(DueloBancalesPantalla(key: UniqueKey(), duelo: d, memoria: m, camino: c, codigo: c == Camino.cerca ? null : 'BCDFGH')), tam: tam, letra: letra);
          await foto(t, 'b_espera_${c.name}');
        }
        await pon(t, (m) => _app(const UnirseBancales(Camino.lejos)), tam: tam, letra: letra);
        await foto(t, 'b_unirse');
        for (final (k, x) in [('', alta), ('_fin', fin)]) {
          final d = BancalesAbierto(const red.Yo('identificador', 'Ana', 1), sigue: Mesa(x))
            ..rival = 'Maximiliano'
            ..estado = Mesa(x.copia());
          await pon(t, (m) => _app(BancalesJuego(key: UniqueKey(), partida: ban.Partida(Modo.red, x.copia()), memoria: m, red: d)), tam: tam, letra: letra);
          await foto(t, 'b_red_juego$k');
          if (k.isEmpty) {
            await t.tap(find.byTooltip('Decir algo'));
            await t.pumpAndSettle();
            await foto(t, 'b_frases');
          }
          await t.pumpWidget(const SizedBox());
          d.dispose();
        }
      });

      testWidgets('pólvora', (t) async {
        final v = Viaje(semilla: 5)
          ..marcas.add('prologo')
          ..cap = 1
          ..paso = 2
          ..monedas = 9
          ..tino = 5
          ..recluta(Ficha.caballo, nombre: 'Lola')
          ..recluta(Ficha.alfil, nombre: 'Fermín');
        SharedPreferences.setMockInitialValues({});
        await pon(t, (m) => _app(PolvoraPantalla(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_menu');
        await toca(t, 'grande');
        await foto(t, 'p_primera_vez');
        await toca(t, 'de_nuevas');
        await foto(t, 'p_escuela');
        await toca(t, 'c17');
        await toca(t, 'c2');
        await foto(t, 'p_escuela_hecho');
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
        await toca(t, 'nivel_movil');
        await foto(t, 'p_nivel');
        await toca(t, 'suerte1');
        await foto(t, 'p_sin_suerte');
        await toca(t, 'suerte0');
        await toca(t, 'entendido');
        servidorSalas = 'wss://ejemplo.invalid';
        addTearDown(() => servidorSalas = '');
        await toca(t, 'centauro');
        await toca(t, 'ideas');
        await foto(t, 'p_centauro');
        await toca(t, 'idea0');
        await foto(t, 'p_centauro_idea');
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
        await toca(t, 'alguien');
        await foto(t, 'p_alguien');
        await toca(t, 'batalla');
        await foto(t, 'p_batallas_duo');
        await toca(t, 'batalla_todo');
        expect(find.text('Batalla: todo a la vez'), findsOneWidget);
        await toca(t, 'batalla');
        await toca(t, 'batalla_toca');
        await toca(t, 'reglas2');
        await foto(t, 'p_alguien_sin_suerte');
        await toca(t, 'reglas1');
        await toca(t, 'tablero1');
        await foto(t, 'p_alguien_corto');
        await toca(t, 'batalla');
        await foto(t, 'p_batallas_corto');
        await toca(t, 'batalla_toca');
        await toca(t, 'tablero0');
        await toca(t, 'reglas0');
        Navigator.of(t.element(clave('duo'))).pop();
        await t.pumpAndSettle();
        await toca(t, 'mas');
        await foto(t, 'p_mas');
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
        await toca(t, 'retos');
        await foto(t, 'p_retos');
        // Las misiones: la lista, cada una empezada y perder por tiempo.
        await toca(t, 'misiones');
        await foto(t, 'p_misiones');
        await t.tap(find.byTooltip('Volver').last);
        await t.pumpAndSettle();
        for (final q in Mision.values) {
          await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: mision(q, 7), memoria: m, clave: 'polvora_mision_c')), tam: tam, letra: letra);
          await foto(t, 'p_mision_${q.name}');
        }
        final tarde = mision(Mision.bomba, 0)
          ..arena = (Arena.dibujada(['....t', '.....', '.....', '.....', '..T..', '.....'], partes: Parte.junta(const [Parte.barriles]))
            ..meta = const Meta(Mision.bomba, [7], 1)
            ..plazo = 1);
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: tarde, memoria: m, clave: 'polvora_mision_c')), tam: tam, letra: letra);
        await toca(t, 'c22');
        await toca(t, 'c21');
        await foto(t, 'p_mision_bum');
        await pon(t, (m) => _app(RetosPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'duelos');
        await toca(t, 'reglas1');
        await foto(t, 'p_duelos');
        await toca(t, 'batalla');
        await foto(t, 'p_batallas_cortas');
        await toca(t, 'batalla_animas');
        expect(find.text('Batalla: Ánimas'), findsOneWidget);
        await toca(t, 'batalla');
        await toca(t, 'batalla_toca');
        final solo = Partida.duelo(personas: 1, nivel: 2, semilla: 3, partes: Batalla.animas.partesCorta)..listo();
        solo.arena = Arena.dibujada(const ['..d.t', 'p..p.', '.c...', '.....', 'P..PP', 'T.D.C'], partes: solo.partes)
          ..hechas = 6
          ..cargas[1] = Arena.cargaLlena
          ..preparaPoder(1);
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: solo, memoria: m, clave: 'polvora_contra')), tam: tam, letra: letra);
        expect(find.textContaining('va a soltar su poder'), findsOneWidget);
        await foto(t, 'p_poder_solo');
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: Partida.asalto(nivel: 1, semilla: 3)..listo(), memoria: m, clave: 'polvora_asalto')), tam: tam, letra: letra);
        await foto(t, 'p_asalto_batalla');
        // La recortada: al entrar, a media faena, con un jefe, el trato y los dos finales.
        Recortada en(int s, int asalto, int turnos) {
          final r = Recortada(s, 2), z = Random(s);
          for (var n = 0; n < 4000 && (r.asalto < asalto || r.turnos < turnos) && r.paso != Paso.muerto; n++) {
            if (r.paso == Paso.presenta) r.empieza();
            if (r.paso == Paso.trato) {
              r.elige(z.nextInt(3));
              continue;
            }
            r.chalecos = max(2, r.chalecos);
            final l = r.acciones, b = r.blancos;
            r.juega(b.isNotEmpty ? tira(b.keys.reduce((x, y) => b[x]! >= b[y]! ? x : y)) : l[z.nextInt(l.length)]);
          }
          return r;
        }

        for (final (k, x) in [('', Recortada(7)), ('_medio', en(3, 0, 6)), ('_jefe', en(5, 2, 0)), ('_mellizos', en(4, 8, 0)), ('_grande', en(4, 7, 0)..empieza()), ('_trato', en(5, 1, 0)..juega(recarga)..paso = Paso.trato..barajado = false..baraja()..barajado = false), ('_ayuda', Recortada(9)..mias = [Mia.postas, Mia.culatazo]..suyas = [Suya.corona, Suya.obispado]), ('_pareja', Recortada(9)..mias = [Mia.postas, Mia.canon, Mia.sed]..suyas = [Suya.corona, Suya.establo]..paso = Paso.trato..baraja()), ('_muerto', en(6, 1, 0)..paso = Paso.muerto), ('_gana', en(6, 1, 0)..paso = Paso.gana)]) {
          SharedPreferences.setMockInitialValues({'polvora_recortada_gana': 1, 'polvora_recortada:a_medias': jsonEncode({'r': x.aJson(), 'atras': <String>[jsonEncode(Recortada(1).aJson())]})});
          await pon(t, (m) => _app(RecortadaPantalla(key: UniqueKey(), memoria: m)), tam: tam, letra: letra);
          await foto(t, 'p_recortada$k');
          if (k == '_ayuda') {
            await t.tap(find.byTooltip('Cómo se juega').first);
            await t.pumpAndSettle();
            await foto(t, 'p_recortada_hoja');
          }
        }
        // La mazmorra: al entrar, con una carta en la mano, con un jefe, el mazo, el premio y los dos finales.
        for (final (k, x) in [('', Mazmorra(7)), ('_reja', _enSotano(3, 1)), ('_jefe', _enSotano(3, 2))]) {
          SharedPreferences.setMockInitialValues({'polvora_mazmorra:a_medias': jsonEncode(x.aJson())});
          await pon(t, (m) => _app(MazmorraPantalla(key: UniqueKey(), memoria: m)), tam: tam, letra: letra);
          await foto(t, 'p_mazmorra$k');
          await toca(t, 'carta${[for (var i = 0; i < x.mano.length; i++) i].firstWhere(x.puede)}');
          await foto(t, 'p_mazmorra_carta$k');
        }
        await toca(t, 'mazo');
        await foto(t, 'p_mazmorra_mazo');
        SharedPreferences.setMockInitialValues({'polvora_mazmorra_mejor': 6});
        await pon(t, (m) => _app(MazmorraPantalla(key: UniqueKey(), memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_mazmorra_quien');
        for (final (k, x) in [(Momento.premio, 0), (Momento.muerto, 5), (Momento.libre, 8)]) {
          final n = _enSotano(3, x)..momento = k;
          if (k == Momento.premio) n.oferta = [Truco.reina, Truco.disparo, Truco.trago];
          SharedPreferences.setMockInitialValues({'polvora_mazmorra:a_medias': jsonEncode(n.aJson())});
          await pon(t, (m) => _app(MazmorraPantalla(key: UniqueKey(), memoria: m)), tam: tam, letra: letra);
          await foto(t, 'p_mazmorra_${k.name}');
        }
        await t.pumpWidget(const SizedBox());
        // Cadena de almas: el menú, un nivel, sin salida y el contrarreloj acabado.
        SharedPreferences.setMockInitialValues({'polvora_cadena': 21, 'polvora_cadena_crono': 7});
        await pon(t, (m) => _app(CadenaPantalla(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_cadena');
        await toca(t, 'serie');
        await foto(t, 'p_cadena_nivel');
        final cadena = Cadena.nivel(21);
        while (!cadena.atascada) {
          final c = cadena.destinos.last;
          await toca(t, 'c$c');
          cadena.come(c);
        }
        await foto(t, 'p_cadena_sin');
        final suya = await pon(t, (m) => const SizedBox(), tam: tam, letra: letra);
        await t.pumpWidget(_app(CadenaJuego(memoria: suya, modo: ModoCadena.crono, segundos: 1)));
        await foto(t, 'p_cadena_crono');
        await t.pump(const Duration(seconds: 1));
        await t.pumpAndSettle();
        await foto(t, 'p_cadena_fin');
        SharedPreferences.setMockInitialValues({});
        // El tablero de 8 × 8: al empezar, con todo, poniendo una barrera, en jaque y al acabar.
        final g = Partida.grande(personas: 1, semilla: 4, partes: Parte.grande(0));
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: g, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_grande');
        await toca(t, 'c52');
        await foto(t, 'p_grande_mueve');
        final h = Partida.grande(personas: 2, semilla: 4)..hace(0, ['mueve', 52, 36]);
        final azar = Random(5);
        while (h.arena.hechas < 30 || h.arena.turno == 1) {
          final l = [for (final m in h.arena.jugadas) if (m.$1 >= 0 && m.$1 < 64 && h.arena.juega(m).ganador == null) m], come = [for (final m in l) if (h.arena.tab[m.$2] != 0) m];
          h.aplica((come.isEmpty ? l : come)[azar.nextInt((come.isEmpty ? l : come).length)]);
          if (h.fase == Fase.subasta) {
            h.pujas = [0, 0];
            h.adjudica();
          }
        }
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: Partida.deJson({...h.aJson(), 'personas': 1}), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_grande_medio');
        await toca(t, 'arsenal0');
        await foto(t, 'p_arsenal_elige');
        await toca(t, 'carta_${Ataque.values[h.arena.salida[0].first].name}');
        await toca(t, 'arsenal0');
        await foto(t, 'p_arsenal');
        await toca(t, 'carta_barrera');
        await foto(t, 'p_grande_muro');
        await toca(t, 'arsenal0');
        // La batalla con todo encima: bombas marcadas, nube, minas y un ataque a punto.
        final guerrero = Partida.deJson({...h.aJson(), 'personas': 1})
          ..arena = (Arena.dibujada(const ['.t.dr.t.', 'ppp.pppp', '..c.....', '.....a..', '...P....', '..C..A..', 'PPP.PPPP', 'T..DR.CT'], partes: Parte.grande(99))
            ..monedas = [12, 6]
            ..mano = [[0, 1], [2]]
            ..minas = [32 * 2, 23 * 2 + 1]
            ..bombas = [44 * 2 + 1, Ataque.tanque.index * 128 + 48 * 2 + 1]
            ..viene = 29 * 16 + Cosa.escopeta.index
            ..paraCosa = 2
            ..nubes = [for (final i in const [9, 10, 11, 17, 18, 19, 25, 26, 27]) i * 16 + 2]);
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: guerrero, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_guerra');
        await toca(t, 'arsenal0');
        await toca(t, 'carta_aereo');
        await toca(t, 'c13');
        await foto(t, 'p_guerra_apunta');
        for (final (carta, casilla, veces, ms) in const [('tanque', 'c12', 2, 600), ('dron', 'c18', 2, 420)]) {
          await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: Partida.deJson(guerrero.aJson()), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
          await toca(t, 'arsenal0');
          await toca(t, 'carta_$carta');
          for (var n = 0; n < veces; n++) {
            await t.tap(find.byKey(ValueKey(casilla)));
            await t.pump();
          }
          for (var n = 0; n < ms ~/ 30; n++) {
            await t.pump(const Duration(milliseconds: 30));
          }
          await foto(t, 'p_guerra_$carta');
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('arsenal0')), findsOneWidget);
        }
        // El móvil acaba de jugar: debajo del tablero dice qué ha hecho y para qué.
        SharedPreferences.setMockInitialValues({'polvora_primeras_g': 0xFFFFFF, 'polvora_pistas': 0xFFFFFF});
        final dice = Partida.grande(personas: 1, semilla: 3, tino: 9, partes: Batalla.guerra.partes(99));
        dice.arena
          ..salida = [[], []]
          ..hechas = 6
          ..turno = 1;
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: dice, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        expect(find.textContaining('${dice.rival!.nombre}: '), findsOneWidget);
        await foto(t, 'p_porque');
        final poderoso = Partida.grande(personas: 1, semilla: 3, tino: 9, partes: Batalla.animas.partes(99))
          ..arena = (Arena.dibujada(const ['t...r...', 'pp...ppp', '..c.....', '....p...', '...P....', '..C.....', 'PP..PPPP', 'T..DR..T'], partes: Batalla.animas.partes(99))
            ..hechas = 9
            ..cargas[1] = Arena.cargaLlena);
        poderoso.arena.preparaPoder(1);
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: poderoso, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        expect(find.textContaining('va a soltar su poder'), findsOneWidget);
        await foto(t, 'p_poder_avisa');
        final entreDos = Partida.grande(personas: 2, semilla: 3, partes: Batalla.animas.partes(99) | Parte.junta(const [Parte.aviso]))
          ..arena = (Arena.dibujada(const ['t...r...', 'pp...ppp', '..c.....', '....p...', '...P....', '..C.....', 'PP..PPPP', 'T..DR..T'], partes: Batalla.animas.partes(99) | Parte.junta(const [Parte.aviso]))
            ..hechas = 9
            ..turno = 1
            ..cargas[1] = Arena.cargaLlena);
        entreDos.aplica(entreDos.arena.jugadas.firstWhere((m) => m.$1 == poder + 18));
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: entreDos, memoria: m, clave: 'polvora_duo')), tam: tam, letra: letra);
        expect(find.textContaining('va a soltar su poder'), findsOneWidget);
        await foto(t, 'p_poder_duo');
        final breve = Partida.duelo(personas: 2, semilla: 3, partes: Batalla.animas.partesCorta | Parte.junta(const [Parte.aviso]))..listo()..listo();
        breve.arena = Arena.dibujada(const ['..d.t', 'p..p.', '.c...', '.....', 'P..PP', 'T.D.C'], partes: breve.partes)
          ..hechas = 6
          ..turno = 1
          ..cargas[1] = Arena.cargaLlena;
        breve.aplica(breve.arena.jugadas.firstWhere((m) => m.$1 == poder + 11));
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: breve, memoria: m, clave: 'polvora_duo')), tam: tam, letra: letra);
        expect(find.textContaining('va a soltar su poder'), findsOneWidget);
        await foto(t, 'p_poder_corto');
        SharedPreferences.setMockInitialValues({'polvora_grandes': 40, 'polvora_gv': 22, 'polvora_gd': 18});
        await pon(t, (m) => _app(PolvoraPantalla(key: UniqueKey(), memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_menu_batalla');
        await toca(t, 'batalla');
        await foto(t, 'p_batallas');
        final puja = Partida.deJson({...guerrero.aJson(), 'fase': Fase.subasta.index, 'premio': Ataque.gas.index, 'pujas': [-1, -1], 'quien': 0});
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: puja, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'mas');
        await foto(t, 'p_puja');
        await toca(t, 'sellar');
        await foto(t, 'p_puja_fin');
        await toca(t, 'cobrar');
        expect(puja.fase, Fase.juega);
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: Partida.deJson({...h.aJson(), 'personas': 1}), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c${h.arena.reyDe(0)}');
        await foto(t, 'p_grande_rey');
        // Los ejércitos: elegir uno, una partida empezada con ellos y las ventajas del rival.
        final mt = await pon(t, (m) => _app(TropasPantalla(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_tropas');
        final antes = mt.numero('polvora_grandes', 0);
        mt.ponNumero('polvora_grandes', 9);
        await pon(t, (m) => _app(PolvoraPantalla(key: UniqueKey(), memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_menu_tropas');
        mt.ponNumero('polvora_grandes', antes);
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: Partida.grande(personas: 1, semilla: 8, tropas: const [Tropa.jinetes, Tropa.barreneros]), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_grande_tropas');
        await toca(t, 'cartuchos1');
        await foto(t, 'p_grande_sus_cartas');
        // Elegir carta con cuatro encima, y jugar con cinco.
        await pon(t, (m) => _app(CartasPantalla(memoria: m..ponNumero('polvora_racha', 5)..ponNumero('polvora_grandes', 12)..ponNumero('polvora_elige', 1)..ponNumero('polvora_cartas', Partida.mascara(Cartucho.locas.take(4).toList()))..ponNumero('polvora_suyas', Partida.mascara(pegas.take(4).toList())))), tam: tam, letra: letra);
        await foto(t, 'p_cartas');
        await toca(t, 'trato1');
        await foto(t, 'p_trato');
        // El órdago: el botón, lo que supone y las dos caras de la respuesta.
        Partida envite(int turno) => Partida.deJson({...h.aJson(), 'personas': 1})..arena = (h.arena.copia()..turno = turno);
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: envite(0), memoria: m..ponNumero('polvora_primeras_g', 0xFFFFFF)..ponNumero('polvora_pistas', 0xFFFFFF), clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'ordago');
        await foto(t, 'p_ordago');
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: envite(1)..cantaOrdago(1), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_ordago_contesta');
        await toca(t, 'retira');
        await foto(t, 'p_ordago_escapa');
        // La cuenta de un golpe, a mitad y con su nombre.
        final tunda = Partida.grande(personas: 1, semilla: 1, partes: Parte.grande(4))..arena = Arena.dibujada(['..pp.a.r', '........', '...c....', '........', '........', '..*.*...', '..T.....', '.C....R.'], partes: Parte.grande(4));
        final mt2 = await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: tunda, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c50');
        await toca(t, 'c42');
        await t.tap(find.byKey(const ValueKey('c42')));
        for (var n = 0; n < 300 && (find.byKey(const ValueKey('cuenta')).evaluate().isEmpty || find.textContaining('!').evaluate().isEmpty); n++) {
          await t.pump(const Duration(milliseconds: 30));
        }
        await foto(t, 'p_cuenta');
        await t.pumpAndSettle();
        mt2..ponNumero('polvora_primeras_g', 0)..ponNumero('polvora_pistas', 0);
        final m0 = await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: Partida.deJson({...h.aJson(), 'personas': 1, 'cartuchos': [[for (final c in Cartucho.locas.take(5)) c.index], <int>[]]}), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_grande_cartas');
        await toca(t, 'cartuchos0');
        await foto(t, 'p_grande_mis_cartas');
        m0..ponNumero('polvora_elige', 0)..ponNumero('polvora_cartas', 0);
        // Una patada a un barril, antes de darla y con las llamas que deja.
        const nada = '........';
        final traca = Partida.deJson({...h.aJson(), 'personas': 1, 'arena': (Arena.dibujada(['..pp.a.r', nada, '...c....', nada, nada, '..*.*...', '..T.....', '.C....R.'], partes: Parte.grande(99))..tab[3] |= 16).aJson()});
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: traca, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c50');
        await toca(t, 'c42');
        await foto(t, 'p_grande_traca');
        await toca(t, 'c42');
        await foto(t, 'p_grande_llamas');
        // Ganar, lo que se cuenta al acabar, perder y las reglas.
        Partida corta(List<String> filas, [int turno = 0]) => Partida.grande(personas: turno == 0 ? 1 : 2, semilla: 1, partes: Parte.grande(1))..arena = Arena.dibujada(filas, turno: turno, partes: Parte.grande(1));
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: corta(['r..T...t', 'pp......', nada, nada, nada, nada, 'PPP.....', '.C....R.']), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c3');
        await toca(t, 'c0');
        await foto(t, 'p_grande_gana');
        await toca(t, 'ronda');
        await foto(t, 'p_grande_final');
        // Los tres golpes, con uno elegido.
        final brutos = corta(['r..T...t', nada, nada, nada, nada, nada, nada, '.C....R.']);
        for (final f in [['..pp.a.r', nada, '...c....', nada, nada, '..*.*...', '..T.....', '.C....R.'], ['t......r', nada, 'T.......', nada, nada, nada, nada, '......R.']]) {
          brutos.arena = Arena.dibujada(f, partes: Parte.grande(1));
          brutos.aplica(f[0][0] == 't' ? (16, 0) : (50, 42));
        }
        brutos.arena = Arena.dibujada(['r..T...t', nada, nada, nada, nada, nada, nada, '.C....R.'], partes: Parte.grande(1));
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: brutos, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c3');
        await toca(t, 'c0');
        await toca(t, 'ronda');
        await t.ensureVisible(find.byKey(const ValueKey('ver_golpe1')));
        await toca(t, 'ver_golpe1');
        await foto(t, 'p_grande_golpes');
        expect(find.byKey(const ValueKey('manda_golpe')), findsOneWidget);
        // La siguiente es contra otra persona. Quien ya perdió contigo recuerda con qué pieza, y lo dice.
        final mr = await pon(t, (m) => _app(PolvoraPantalla(memoria: m..ponNumero('polvora_gv', 7)..ponNumero('polvora_grandes', 9)..ponNumero('polvora_rival', 4)..ponNumero('polvora_rival_urraca', 1 + (Ficha.caballo.index + 1) * 4 + 31 * 64))), tam: tam, letra: letra);
        expect(find.text('«Me ganaste con el caballo. Hoy voy a por él.»'), findsOneWidget);
        await foto(t, 'p_rival_vuelve');
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: partidaGrande(mr), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_rival_juega');
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: corta(['r..t....', nada, nada, nada, nada, '...T....', nada, '...R....']), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c43');
        await toca(t, 'c44');
        await foto(t, 'p_grande_aviso');
        await t.tap(find.byTooltip('Cómo se juega'));
        await t.pumpAndSettle();
        await foto(t, 'p_reglas');
        await toca(t, 'tema_piezas');
        await foto(t, 'p_reglas_piezas');
        await toca(t, 'tema_piezas');
        await toca(t, 'tema0');
        await foto(t, 'p_reglas_rey');
        await toca(t, 'entendido');
        final duda = corta(['r..t....', 'ppp.....', nada, nada, '...c....', nada, 'PPP.D...', '...T...R'])..arena.hechas = 6;
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: duda, memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await t.tap(find.byTooltip('Cómo se juega'));
        await t.pumpAndSettle();
        await toca(t, 'que_hago');
        await foto(t, 'p_consejo');
        SharedPreferences.setMockInitialValues({'polvora_viaje:a_medias': jsonEncode(v.aJson())});
        await pon(t, (m) => _app(AventuraPantalla(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_mapa');
        await toca(t, 'parada0');
        await foto(t, 'p_dialogo');
        while (clave('pelea').evaluate().isEmpty) {
          await toca(t, 'sigue');
        }
        await foto(t, 'p_antes');
        await toca(t, 'pelea');
        if (clave('que_venga').evaluate().isNotEmpty) await toca(t, 'que_venga');
        await foto(t, 'p_coloca');
        if (clave('listo').evaluate().isNotEmpty) await toca(t, 'listo');
        await foto(t, 'p_tablero');
        SharedPreferences.setMockInitialValues({'polvora_viaje:a_medias': jsonEncode((v..elegida = 0..premio = 1).aJson())});
        await pon(t, (m) => _app(AventuraPantalla(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_premio');
        final p = Partida.asalto(nivel: 1, semilla: 7)
          ..dinero = 14
          ..fase = Fase.tienda;
        await pon(t, (m) => _app(PolvoraJuego(partida: p, memoria: m, clave: 'polvora')), tam: tam, letra: letra);
        await foto(t, 'p_tienda');
        for (final c in Camino.values) {
          await pon(t, (m) => _app(DueloEntrada(key: UniqueKey(), memoria: m, camino: c)), tam: tam, letra: letra);
          await foto(t, 'p_duelo_${c.name}');
          await pon(t, (m) => _app(DueloPantalla(key: UniqueKey(), duelo: DueloAbierto(const red.Yo('identificador', 'Ana', 1)), memoria: m, camino: c, codigo: c == Camino.cerca ? null : 'BCDFGH')), tam: tam, letra: letra);
          await foto(t, 'p_espera_${c.name}');
        }
        await pon(t, (m) => _app(const EscribeInvitacion()), tam: tam, letra: letra);
        await t.enterText(clave('escribe'), 'ABCDEF');
        await foto(t, 'p_invitacion');
        await pon(t, (m) => _app(AlbumPantalla(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'p_album');
        await t.pumpWidget(const SizedBox());
      });
    });
  }
}
