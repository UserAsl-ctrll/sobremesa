/// Pasa por las pantallas de los tres juegos y mide cada una.
/// Para verlas: `FOTOS=carpeta flutter test test/recorrido_test.dart`.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_guia.dart';
import 'package:sobremesa/aldea_mapa.dart';
import 'package:sobremesa/aldea_reglas.dart' hide Viaje;
import 'package:sobremesa/polvora.dart';
import 'package:sobremesa/polvora_cadena_reglas.dart';
import 'package:sobremesa/polvora_mazmorra_reglas.dart';
import 'package:sobremesa/polvora_red.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/polvora_viaje.dart';
import 'package:sobremesa/poquer.dart' hide Partida;
import 'package:sobremesa/portada.dart';
import 'package:sobremesa/red.dart' as red;
import 'package:sobremesa/red_lejos.dart';

import 'ayuda.dart';
import 'ayuda_aldea.dart';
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
    AldeaMesa.quieto = true;
    SharedPreferences.setMockInitialValues({'poquer_nombre:a_medias': 'Leo'});
  });

  for (final (n, (tam, letra)) in const [(Size(360, 740), 1.0), (Size(320, 568), 1.0), (Size(360, 740), 1.5)].indexed) {
    Future<void> foto(WidgetTester t, String x) => retrata(t, '$x$n');
    Future<void> espera(WidgetTester t, [int ms = 1500]) async {
      for (var i = 0; i < ms ~/ 60; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    group('$tam x$letra', () {
      testWidgets('portada', (t) async {
        await pon(t, (m) => _app(Portada(m)), tam: tam, letra: letra);
        await espera(t, 1200);
        await foto(t, 'portada');
        // El del centro se toca y se entra. Los otros se traen al centro, tocándolos o girando la rueda, y se entra con el botón.
        for (final (juego, pantalla) in const [('poquer', PoquerPantalla), ('polvora', PolvoraPantalla), ('aldea', AldeaPantalla)]) {
          if (juego == 'polvora') await t.tap(clave(juego));
          if (juego == 'aldea') await t.fling(clave('rueda'), Offset(0, -tam.height * .14), 300);
          await espera(t, 1200);
          await foto(t, 'portada_$juego');
          await t.tap(clave(juego == 'poquer' ? juego : 'jugar'));
          await espera(t, 600);
          expect(find.byType(pantalla), findsOneWidget);
          Navigator.of(t.element(find.byType(pantalla))).pop();
          await espera(t, 600);
          expect(find.byType(pantalla), findsNothing);
        }
      });

      testWidgets('póker', (t) async {
        await pon(t, (m) => _app(PoquerPantalla(memoria: m, azar: Random(7))), tam: tam, letra: letra);
        await foto(t, 'k_menu');
        await t.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await t.pumpAndSettle();
        await foto(t, 'k_menu_b');
        await toca(t, 'normas');
        await foto(t, 'k_normas');
        await toca(t, 'rivales3');
        await toca(t, 'listo');
        await toca(t, 'cara');
        await foto(t, 'k_quien');
        await toca(t, 'listo');
        await toca(t, 'elige_tipo');
        await foto(t, 'k_tipos');
        await toca(t, 'como_va');
        await foto(t, 'k_manos');
        await toca(t, 'entendido');
        await toca(t, 'tipo_texas');
        await toca(t, 'plan_amigos');
        await foto(t, 'k_corro');
        Navigator.of(t.element(clave('repartir'))).pop();
        await t.pumpAndSettle();
        await toca(t, 'aprende');
        await foto(t, 'k_escuela');
        Navigator.of(t.element(clave('clase0'))).pop();
        await t.pumpAndSettle();
        await t.ensureVisible(clave('solo'));
        await t.tap(clave('solo'));
        await espera(t, 4000);
        await foto(t, 'k_mesa');
        await t.tap(clave('sube'));
        await espera(t, 600);
        await foto(t, 'k_subir');
        await t.tap(clave('cierra_subir'));
        await espera(t, 600);
        await t.tap(clave('mas'));
        await espera(t, 600);
        await foto(t, 'k_mas');
        await t.pumpWidget(const SizedBox());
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
        await toca(t, 'nivel_movil');
        await foto(t, 'p_nivel');
        await toca(t, 'entendido');
        servidorSalas = 'wss://ejemplo.invalid';
        addTearDown(() => servidorSalas = '');
        await toca(t, 'alguien');
        await foto(t, 'p_alguien');
        Navigator.of(t.element(clave('duo'))).pop();
        await t.pumpAndSettle();
        await toca(t, 'mas');
        await foto(t, 'p_mas');
        await t.tap(find.byTooltip('Volver'));
        await t.pumpAndSettle();
        await toca(t, 'retos');
        await foto(t, 'p_retos');
        await toca(t, 'duelos');
        await foto(t, 'p_duelos');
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
        }
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: Partida.deJson({...h.aJson(), 'personas': 1}), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await foto(t, 'p_grande_medio');
        await toca(t, 'muro0');
        await foto(t, 'p_grande_muro');
        await toca(t, 'muro0');
        await toca(t, 'c${h.arena.reyDe(0)}');
        await foto(t, 'p_grande_rey');
        // Ganar, lo que se cuenta al acabar, perder y las reglas.
        const nada = '........';
        Partida corta(List<String> filas, [int turno = 0]) => Partida.grande(personas: turno == 0 ? 1 : 2, semilla: 1, partes: Parte.grande(1))..arena = Arena.dibujada(filas, turno: turno, partes: Parte.grande(1));
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: corta(['r..T...t', 'pp......', nada, nada, nada, nada, 'PPP.....', '.C....R.']), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c3');
        await toca(t, 'c0');
        await foto(t, 'p_grande_gana');
        await toca(t, 'ronda');
        await foto(t, 'p_grande_final');
        await pon(t, (m) => _app(PolvoraJuego(key: UniqueKey(), partida: corta(['r..t....', nada, nada, nada, nada, '...T....', nada, '...R....']), memoria: m, clave: 'polvora_grande')), tam: tam, letra: letra);
        await toca(t, 'c43');
        await toca(t, 'c44');
        await foto(t, 'p_grande_aviso');
        await t.tap(find.byTooltip('Cómo se juega'));
        await t.pumpAndSettle();
        await foto(t, 'p_reglas');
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

      testWidgets('empalizada', (t) async {
        SharedPreferences.setMockInitialValues({});
        await pon(t, (m) => _app(AldeaPantalla(memoria: m)), tam: tam, letra: letra);
        await foto(t, 'e_portada');
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: Aldea(semilla: 3), semilla: 3, memoria: m)), tam: tam, letra: letra);
        await foto(t, 'e_saludo');
        for (var i = 0; i < 3; i++) {
          await toca(t, 'ahora_boton');
        }
        // La primera carta, quien se ha perdido, el objetivo y el primer consejo.
        await foto(t, 'e_cartas');
        final n = mundoDe(t).a;
        await t.tap(clave('carta_${n.oferta.first.name}'));
        await t.pump();
        if (clave('pausa').evaluate().isNotEmpty) await t.tap(clave('pausa'));
        await t.pumpAndSettle();
        await foto(t, 'e_claro');
        await toca(t, 'objetivo');
        await foto(t, 'e_meta_funda');
        await toca(t, 'cierra');
        final m0 = mundoDe(t), s0 = t.getSize(clave('mapa')), g = n.perdidos.first;
        m0
          ..vista = deP(g.sitio)
          ..encuadra(s0)
          ..avisa();
        await t.pump();
        await t.tapAt(m0.enPantalla(deP(g.sitio), s0));
        await t.pumpAndSettle();
        await foto(t, 'e_perdidos');
        await toca(t, 'cierra_perdidos');
        await t.tap(clave('corre'));
        for (var i = 0; i < 80 && clave('consejo').evaluate().isEmpty; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        if (clave('pausa').evaluate().isNotEmpty) await t.tap(clave('pausa'));
        await t.pumpAndSettle();
        await foto(t, 'e_consejo');
        await toca(t, 'consejo_cierra');
        await t.pumpWidget(const SizedBox());
        SharedPreferences.setMockInitialValues({'aldea_guia': 1, 'aldea_saludo': 9, 'aldea_consejos': 4095});
        // Una noche de horda, con las tres órdenes.
        final h = Aldea(semilla: 3, fundada: true)..marcas['mella2'] = 90;
        while (!h.ataque && h.final_ == null) {
          h.oferta.isNotEmpty ? h.ningunaVentaja() : h.asuntos.isEmpty ? h.tic() : h.responde(0);
        }
        for (var i = 0; i < 4; i++) {
          h.tic();
        }
        h.asuntos.clear();
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: h, semilla: 3, memoria: m)), tam: tam, letra: letra);
        await toca(t, 'lupa0');
        await foto(t, 'e_batalla');
        await toca(t, 'orden_bandera');
        await foto(t, 'e_orden');
        await t.tapAt(t.getCenter(clave('mapa')));
        await t.pump();
        expect(h.bandera, isNotNull);
        await t.tap(clave('orden_fuego'));
        await t.pump();
        await t.tapAt(t.getCenter(clave('mapa')) + const Offset(20, 10));
        await t.pump();
        if (clave('pausa').evaluate().isNotEmpty) await t.tap(clave('pausa'));
        await t.pumpAndSettle();
        await foto(t, 'e_batalla2');
        await toca(t, 'objetivo');
        await foto(t, 'e_meta');
        await toca(t, 'cierra');
        // Alguien abrió la puerta: la mañana siguiente, el cuaderno, las preguntas y el juicio.
        await t.pumpWidget(const SizedBox());
        final k = Aldea(semilla: 1, fundada: true, invierno: Invierno.suave);
        while (k.asuntos.firstOrNull?.tipo != 'puerta') {
          k.oferta.isNotEmpty ? k.ningunaVentaja() : k.asuntos.isEmpty ? k.tic() : k.responde(k.prudente(k.asuntos.first));
        }
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: k, semilla: 1, memoria: m)), tam: tam, letra: letra);
        await foto(t, 'e_puerta');
        await toca(t, 'opcion0');
        await foto(t, 'e_pisadas');
        await toca(t, 'aviso');
        await foto(t, 'e_aviso');
        await toca(t, 'ahora_boton');
        await foto(t, 'e_cuaderno');
        final dice = k.caso!.pistas.where((p) => p.de == k.caso!.quienes.first).first;
        await toca(t, 'pregunta${dice.de}');
        await foto(t, 'e_pregunta');
        await toca(t, 'responde0');
        await toca(t, 'despide');
        expect(dice.sabida, isTrue);
        for (final p in k.caso!.pistas) {
          p.sabida = true;
        }
        await toca(t, 'tacha${dice.de}');
        await foto(t, 'e_cuaderno2');
        await toca(t, 'reunir');
        while (k.asuntos.firstOrNull?.tipo != 'puerta_juicio') {
          k.oferta.isNotEmpty ? k.ningunaVentaja() : k.asuntos.isEmpty ? k.tic() : k.responde(k.prudente(k.asuntos.first));
        }
        await t.pumpWidget(const SizedBox());
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: k, semilla: 1, memoria: m)), tam: tam, letra: letra);
        await foto(t, 'e_juicio');
        await toca(t, 'opcion${k.caso!.indice}');
        await foto(t, 'e_juicio2');
        await toca(t, 'senala');
        expect(k.asuntos.first.tipo, 'puerta_culpa');
        await foto(t, 'e_confiesa');
        await t.pumpWidget(const SizedBox());
        final a = Aldea(semilla: 3, fundada: true);
        hasta(a, 12);
        while (a.hora < 14 || a.asuntos.isNotEmpty) {
          a.asuntos.isEmpty ? a.tic() : a.responde(0);
        }
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
        await foto(t, 'e_mapa');
        // Lo que pasa sin parar la aldea: un asunto y un apuro a un lado, y una cara arrastrada hasta allí.
        a.pendientes.clear();
        final ladron = a.adultos.firstWhere(a.puedeAcudir), sale = apuros['tronco']!.donde(a, null)!;
        a.pendientes
          ..add(Pendiente(9001, 'robo', a.paso - 20, a.paso + 40, asunto: Asunto('robo', '${ladron.nombre} ha robado comida', 'Faltan 6 raciones. Dice que tenía hambre, y se le nota. La justicia que has elegido es «Trabajo».', const [('Perdonar', 'La mayoría lo entiende. Quien valora el orden, no'), ('Encerrar tres días', 'Tres días sin sus manos'), ('Desterrar', 'Una boca menos. Y un ejemplo')], quien: ladron.id)))
          ..add(Pendiente(9002, 'tronco', a.paso - 6, a.paso + 48, sitio: sale));
        await t.pumpWidget(const SizedBox());
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
        await foto(t, 'e_asunto');
        await toca(t, 'lado_9001');
        await foto(t, 'e_lado');
        await toca(t, 'lado_9002');
        await foto(t, 'e_apuro');
        final va = a.candidatos(a.pendientes.last).first, donde = t.getCenter(clave('cara_${va.id}'));
        final dedo = await t.startGesture(donde);
        await dedo.moveBy(const Offset(0, 30));
        await t.pump(const Duration(milliseconds: 200));
        await dedo.moveTo(Offset(tam.width / 2, tam.height * .72));
        await t.pump(const Duration(milliseconds: 200));
        await foto(t, 'e_arrastra');
        await dedo.up();
        await t.pump();
        expect(a.pendientes.last.quien, va.id);
        if (clave('pausa').evaluate().isNotEmpty) await t.tap(clave('pausa'));
        await t.pumpAndSettle();
        await foto(t, 'e_va');
        a.pendientes.clear();
        await t.pumpWidget(const SizedBox());
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
        final m = mundoDe(t), s = t.getSize(clave('mapa')), sitio = a.lugares.indexWhere((l) => l.sitio == Sitio.barrio);
        m
          ..escala = m.delValle(s)
          ..vista = m.lugarEn(sitio)
          ..encuadra(s);
        await t.tapAt((m.lugarEn(sitio) - m.vista) * m.escala + s.center(Offset.zero));
        await t.pumpAndSettle();
        await foto(t, 'e_sitio');
        await toca(t, 'cierra_sitio');
        await toca(t, 'lupa0');
        await foto(t, 'e_cerca');
        // Un edificio, el muro y qué se levanta.
        final casa = a.casas.where((h) => h.camas > 0).first;
        for (final (o, k) in [(casa.sitio, 'casa'), (Punto(centro.x + 5, centro.y - a.radio), 'muro')]) {
          m
            ..vista = deP(o)
            ..encuadra(s)
            ..avisa();
          for (final p in a.gente) {
            p.sitio = const Punto(20, 20);
          }
          await t.pump();
          await t.tapAt(m.enPantalla(deP(o), s));
          await t.pumpAndSettle();
          await foto(t, 'e_$k');
          await toca(t, 'cierra_$k');
        }
        m
          ..vista = deP(centro)
          ..encuadra(s);
        // Un solar libre: qué se levanta y cómo quedaría. Y un trozo de bosque.
        await t.pump();
        a
          ..madera = 200
          ..casas.removeWhere((c) => c.que == Edificio.escuela || c.que == Edificio.taller);
        final libre = a.solares.first;
        m
          ..vista = deP(parcelas[libre]) + const Offset(0, 2)
          ..encuadra(s)
          ..avisa();
        await t.pump();
        await t.tapAt(m.enPantalla(deP(parcelas[libre]), s));
        await t.pumpAndSettle();
        await foto(t, 'e_solar');
        final algo = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('solar_'));
        await t.tap(algo.first);
        await t.pumpAndSettle();
        await foto(t, 'e_plano');
        await toca(t, 'levanta');
        expect(a.solar, libre);
        final arbol = a.terreno.bosque.indexed.firstWhere((x) => x.$2.$3 >= 0 && x.$2.$3 != 9 && !a.talados.containsKey(x.$1) && Punto(x.$2.$1, x.$2.$2).a(centro) > 15 && a.arbolesEn(Punto(x.$2.$1, x.$2.$2)) > 3).$2;
        final alli = Offset(arbol.$1, arbol.$2);
        m
          ..vista = alli
          ..encuadra(s)
          ..avisa();
        await t.pump();
        await t.tapAt(m.enPantalla(alli, s));
        await t.pumpAndSettle();
        await foto(t, 'e_bosque');
        await toca(t, 'tala');
        expect(a.tala, isNotNull);
        // Buscarte, y quedarse solo con la aldea.
        await toca(t, 'lupa1');
        await foto(t, 'e_tuya');
        await toca(t, 'cierra_tuya');
        m
          ..vista = deP(centro)
          ..encuadra(s);
        final quien = a.adultos.firstWhere((p) => p.hace != Hace.casa && a.persona(p.id) != null);
        for (final p in a.gente) {
          p.sitio = p == quien ? const Punto(28, 33) : const Punto(20, 20);
        }
        m.avisa();
        await t.tapAt((deP(const Punto(28, 33)) - m.vista) * m.escala + s.center(Offset.zero));
        await t.pumpAndSettle();
        await foto(t, 'e_persona');
        await toca(t, 'cierra_barra');
        await toca(t, 'mandar');
        await foto(t, 'e_mandar');
        await toca(t, 'cierra');
        for (final x in ['cuentas', 'panel_economia', 'panel_leyes', 'panel_aldea', 'panel_mundo', 'panel_gente']) {
          x == 'cuentas' ? await cuentas(t) : await manda(t, x);
          await foto(t, 'e_$x');
          if (clave('pagina1').evaluate().isNotEmpty) {
            await toca(t, 'pagina1');
            await foto(t, 'e_${x}_b');
          }
          await toca(t, 'cierra');
        }
        // La mesa de obras: pedir, elegir solar, ordenar y quitar.
        final antes = a.cola.length;
        await toca(t, 'obras');
        await foto(t, 'e_mesa');
        Future<void> elige(String x) async {
          await toca(t, 'hoja1');
          await t.dragUntilVisible(clave(x), find.byType(ListView), const Offset(0, -90));
          await t.pumpAndSettle();
        }

        await elige('obra_nueva_taller');
        await foto(t, 'e_mesa_b');
        await toca(t, 'obra_nueva_taller');
        await foto(t, 'e_mesa_obra');
        await toca(t, 'obra_primero');
        expect(a.cola.first.clave, 'nueva_taller');
        await elige('obra_nueva_escuela');
        await toca(t, 'obra_nueva_escuela');
        await toca(t, 'obra_cola');
        expect(a.cola.last.clave, 'nueva_escuela');
        expect(a.cola.length, antes + 2);
        await foto(t, 'e_mesa_cola');
        await toca(t, 'cierra');
        await manda(t, 'panel_leyes');
        await toca(t, 'abre_puertas');
        await foto(t, 'e_ley');
        await toca(t, 'cierra');
        final p = a.adultos.first
          ..herida = Cicatriz(Marca.hielo, 9, 'Cayó al agua helada')
          ..marcas = [Cicatriz(Marca.colmillo, 4, 'Le mordió un lobo'), Cicatriz(Marca.fuego, 2, 'Se quemó las manos', 8)];
        await manda(t, 'panel_gente');
        await toca(t, 'persona${p.id}');
        await toca(t, 'abre_marcas');
        await foto(t, 'e_marcas');
        await t.drag(find.byType(Scrollable).last, const Offset(0, 3000));
        await t.pumpAndSettle();
        await foto(t, 'e_ficha');
        // Mandarle algo que no quiere: se pide o se ordena, y se nota.
        final otro = Oficio.values.firstWhere((o) => o != p.prefiere && o != p.oficio);
        await toca(t, 'cambia_oficio');
        await foto(t, 'e_oficios');
        await toca(t, 'a_${otro.name}');
        await foto(t, 'e_pide');
        await toca(t, 'mandaselo');
        expect(p.oficio, otro);
        p.yugo = 64;
        await foto(t, 'e_ordena');
        // Hablar cara a cara.
        await t.pumpWidget(const SizedBox());
        a.yo.sitio = p.sitio = const Punto(28, 33);
        p
          ..hace = Hace.trabaja
          ..charlado.clear();
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
        a.veA(p.id, Quiere.hablar);
        await t.tap(clave('corre'));
        for (var i = 0; i < 80 && clave('responde0').evaluate().isEmpty; i++) {
          await t.pump(const Duration(milliseconds: 60));
        }
        await t.pumpAndSettle();
        await foto(t, 'e_habla');
        await toca(t, 'responde0');
        await foto(t, 'e_contesta');
        await toca(t, 'quiere');
        await foto(t, 'e_quiere');
        await t.pumpWidget(const SizedBox());
      });

      testWidgets('película', (t) async {
        SharedPreferences.setMockInitialValues({'aldea_guia': 1, 'aldea_saludo': 9, 'aldea_consejos': 4095});
        await pon(t, (m) => _app(AldeaPantalla(memoria: m)), tam: tam, letra: letra);
        await toca(t, 'aldea_codigo');
        await foto(t, 'e_codigo');
        await t.enterText(clave('escribe_codigo'), codigoDe(424242, Invierno.duro));
        await t.pumpAndSettle();
        await foto(t, 'e_codigo2');
        await toca(t, 'juega_codigo');
        await foto(t, 'e_codigo3');
        // La de la semana, con el botón de «Ahora», y la del invierno.
        final a = [for (var s = 7932; s < 7950; s++) s].map((s) => invierno(s, 40, 'semana')).firstWhere((a) => a.ahora?.id == 'semana');
        expect(a.ahora?.id, 'semana');
        await pon(t, (m) => _app(AldeaJuego(key: UniqueKey(), aldea: a, semilla: 3, memoria: m)), tam: tam, letra: letra);
        await foto(t, 'e_semana');
        await toca(t, 'aviso');
        await t.tap(find.text('Ver la semana'));
        for (final (k, s) in const [(0, 4), (1, 24)]) {
          await espera(t, s * 100);
          await t.tap(clave('cine'));
          await t.pump(const Duration(milliseconds: 400));
          await foto(t, 'e_cine$k');
          await t.tap(clave('cine'));
        }
        await t.tap(clave('cine_salta'));
        await t.pumpAndSettle();
        await foto(t, 'e_cartel');
        await t.drag(find.byType(Scrollable).last, const Offset(0, -1200));
        await t.pumpAndSettle();
        await foto(t, 'e_cartel_b');
        await t.tap(clave('cine_sigue'));
        await t.pumpAndSettle();
        expect(find.byType(AldeaCine), findsNothing);
        // El final, con su crónica, y el libro que se va llenando.
        final f = invierno(12);
        await pon(t, (m) => _app(AldeaFinal(a: f)), tam: tam, letra: letra);
        await foto(t, 'e_final');
        await pon(t, (m) {
          for (final s in [11, 12]) {
            guardaCronica(m, invierno(s).cronicaFinal);
          }
          return _app(AldeaPantalla(key: UniqueKey(), memoria: m));
        }, tam: tam, letra: letra);
        await foto(t, 'e_portada_libro');
        await toca(t, 'aldea_libro');
        await foto(t, 'e_libro');
        await toca(t, 'elige_leyendas');
        await foto(t, 'e_leyendas');
        await t.pumpWidget(const SizedBox());
      });
    });
  }
}
