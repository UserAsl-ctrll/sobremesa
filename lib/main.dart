import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bocado.dart';
import 'bocado_reglas.dart';
import 'croqueta.dart';
import 'croqueta_reglas.dart';
import 'aldea.dart';
import 'aldea_mapa.dart' show Dibujos, Maquetas, Gente;
import 'aldea_reglas.dart' show Edificio;
import 'diseno.dart';
import 'memoria.dart';
import 'menu.dart';
import 'niveles.dart';
import 'picante.dart';
import 'picante_ia.dart';
import 'plato.dart';
import 'plato_piezas.dart' show Retrato;
import 'plato_reglas.dart' show Plato;
import 'polvora.dart';
import 'poquer.dart';
import 'polvora_escena.dart' show Estampa;
import 'sonido.dart';
import 'ultimo.dart';
import 'ultimo_reglas.dart' show Caso;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  Future<dynamic> lee(String f) async => jsonDecode(await rootBundle.loadString('assets/$f.json'));
  final contenido = Contenido.deJson(await lee('niveles') as Map<String, dynamic>, await lee('ultimo') as List, await lee('picante_ia') as Map<String, dynamic>, await lee('plato') as Map<String, dynamic>, await lee('menu') as Map<String, dynamic>, await lee('mesas') as List);
  runApp(App(contenido, Memoria(await SharedPreferences.getInstance())));
}

/// Todo lo que se lee de `assets/` al arrancar.
class Contenido {
  Contenido.deJson(Map<String, dynamic> niveles, List<dynamic> ultimo, Map<String, dynamic> ia, Map<String, dynamic> plato, Map<String, dynamic> menu, List<dynamic> mesas)
      : retos = [for (final x in niveles['bocado'] as List) Reto.deJson(x as Map<String, dynamic>)],
        planos = [for (final x in niveles['croqueta'] as List) Plano.deJson(x as Map<String, dynamic>)],
        casos = [for (final x in ultimo) Caso.deJson(x as Map<String, dynamic>)],
        cerebro = Cerebro.deJson(ia),
        plato = Plato.deJson(plato),
        menu = Menu.deJson(menu, mesas);
  final List<Reto> retos;
  final List<Plano> planos;
  final List<Caso> casos;
  final Cerebro cerebro;
  final Plato plato;
  final Menu menu;
}

class App extends StatelessWidget {
  const App(this.contenido, this.memoria, {super.key});
  final Contenido contenido;
  final Memoria memoria;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sobremesa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Figtree', scaffoldBackgroundColor: carbon, colorScheme: const ColorScheme.dark(primary: crema, surface: carbon)),
        home: Portada(contenido, memoria),
      );
}

class Portada extends StatelessWidget {
  const Portada(this.contenido, this.memoria, {super.key});
  final Contenido contenido;
  final Memoria memoria;

  @override
  Widget build(BuildContext context) {
    final Contenido(:retos, :planos, :casos, :cerebro, :plato, :menu) = contenido;
    final margen = MediaQuery.paddingOf(context);
    return Scaffold(
      body: ListenableBuilder(
        listenable: memoria,
        builder: (context, _) => LayoutBuilder(
          builder: (context, k) => SingleChildScrollView(
            child: Stack(alignment: Alignment.topCenter, children: [
              const Positioned(left: 0, right: 0, top: 0, height: 170, child: CustomPaint(painter: Hojas())),
              Padding(
                padding: EdgeInsets.only(top: margen.top, bottom: margen.bottom),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 560, minHeight: k.maxHeight - margen.vertical),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 66, 20, 16),
                            child: Column(children: [
                              FittedBox(child: Transform.rotate(angle: -.035, child: Text('Sobremesa', textScaler: TextScaler.noScaling, style: titular(60)))),
                              const SizedBox(height: 6),
                              Text('Siete juegos para cuando nadie se levanta', textAlign: TextAlign.center, style: letra(17, color: tenue)),
                            ]),
                          ),
                          _tablero(context, 'aldea', const Color(0xFFDDE6EC), -.02, 'Empalizada', 'Gobierna una aldea rodeada de zombis', _pieAldea(), _adornoAldea(), () => AldeaPantalla(memoria: memoria)),
                          _tablero(context, 'polvora', const Color(0xFFABA5E6), .02, 'Pólvora', 'Ajedrez a cuchillo, para dos o contra la app', _piePolvora(), _adornoPolvora(), () => PolvoraPantalla(memoria: memoria)),
                          _tablero(context, 'poquer', const Color(0xFFF4F3F1), -.02, 'Póker', 'Aprende desde cero y juega con quien quieras', _piePoquer(), _adornoPoquer(), () => PoquerPantalla(memoria: memoria)),
                          _tablero(context, 'plato', amarillo, .02, 'Un plato de más', 'Seis asesinatos, una casa', '${memoria.resueltos('plato', plato.casos.length)} de ${plato.casos.length}', _adornoPlato(), () => Caja(plato: plato, memoria: memoria, sueltos: () => Niveles(titulo: 'La última croqueta', clave: 'croqueta', total: planos.length, color: amarillo, capitulos: const {0: 'Tres salas', 8: 'Cuatro salas', 18: 'Pistas en negativo', 28: 'Cinco salas'}, memoria: memoria, abre: (i) => Croqueta(planos, i, memoria)))),
                          _tablero(context, 'picante', rojo, -.025, 'Picante', 'Cartas y faroles para 2 a 5', memoria.jugadas == 0 ? 'Contra la app o con amigos' : '${memoria.ganadas} ganadas de ${memoria.jugadas}', _adornoCartas(), () => Mesas(memoria: memoria, cerebro: cerebro)),
                          _tablero(context, 'ultimo', morado, .02, 'El último en entrar', 'Quien llega tarde, miente', '${memoria.resueltos('ultimo', casos.length)} de ${casos.length}', _adornoUltimo(), () => Niveles(titulo: 'El último en entrar', clave: 'ultimo', total: casos.length, color: morado, capitulos: const {0: 'Tres sospechosos', 3: 'Cuatro sospechosos', 8: 'Cinco sospechosos'}, memoria: memoria, abre: (i) => Ultimo(casos, i, memoria))),
                          _tablero(context, 'bocado', azul, -.02, 'Eres lo que comiste', 'Un peón con hambre busca al rey', '${memoria.resueltos('menu', menu.mesas.length)} de ${menu.mesas.length}', _adornoAjedrez(), () => MenuPantalla(menu: menu, memoria: memoria, sueltos: () => Niveles(titulo: 'Bocados sueltos', clave: 'bocado', total: retos.length, color: azul, capitulos: const {0: 'Torres y alfiles', 8: 'Llega el caballo', 16: 'Peones y agujeros', 24: 'La dama y el rey', 32: 'Banquete'}, memoria: memoria, abre: (i) => Bocado(retos, i, memoria)))),
                          Padding(
                            padding: EdgeInsets.zero,
                            child: TextButton.icon(onPressed: memoria.cambiaSonido, icon: Icon(Sonido.activo ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: tenue), label: Text(Sonido.activo ? 'Sonido activado' : 'Sonido apagado', style: letra(15, color: tenue))),
                          ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _tablero(BuildContext context, String clave, Color color, double giro, String t, String sub, String pie, Widget adorno, Widget Function() abre) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Transform.rotate(
          angle: giro,
          child: Material(
            color: color,
            elevation: 8,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey(clave),
              onTap: () {
                toque();
                Navigator.push(context, MaterialPageRoute<void>(builder: (_) => abre()));
              },
              child: CustomPaint(
                painter: Grabado(color),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 18, 18, 18),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t, style: titular(25, color: tinta)),
                        const SizedBox(height: 5),
                        Text(sub, style: letra(16, color: tinta, peso: FontWeight.w600)),
                        Text(pie, style: letra(15, color: tinta)),
                      ]),
                    ),
                    SizedBox(width: 112, height: 88, child: adorno),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );

  String _pieAldea() {
    final n = memoria.numero('aldea_dias', 0);
    return n == 0 ? 'Con votos, con miedo o con un plan' : 'Tu mandato más largo: $n días';
  }

  Widget _adornoAldea() => Stack(clipBehavior: Clip.none, children: [
        Positioned(right: -22, bottom: -30, child: RawImage(image: Maquetas.edificio(Edificio.cabana, nivel: 2), width: 140, fit: BoxFit.contain, filterQuality: FilterQuality.none)),
        Positioned(left: 0, bottom: 0, child: RawImage(image: Gente.zombi(0), width: 56, fit: BoxFit.contain, filterQuality: FilterQuality.none)),
        Positioned(left: 40, bottom: 0, child: RawImage(image: Dibujos.de('fuego0'), width: 28, fit: BoxFit.contain, filterQuality: FilterQuality.none)),
      ]);

  String _piePolvora() {
    final r = [for (var i = 0; i < 4; i++) memoria.estrellas('polvora', i)].reduce((a, b) => a > b ? a : b);
    return r == 0 ? 'Aventura, duelos y jefes' : 'Récord: $r de 9 tableros';
  }

  String _piePoquer() {
    final n = memoria.numero('poquer_jugadas', 0);
    return n == 0 ? 'Sin internet, contra la app' : '${memoria.numero('poquer_ganadas', 0)} ganadas de $n';
  }

  Widget _adornoPoquer() => Stack(clipBehavior: Clip.none, children: [
        for (final (i, c) in const [39, 36].indexed) Positioned(left: 8 + i * 40.0, top: i * 4.0, child: Transform.rotate(angle: i * .2 - .1, child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 10)]), child: Naipe(c, ancho: 58, alto: 80)))),
      ]);

  Widget _adornoPolvora() => Stack(clipBehavior: Clip.none, children: [
        const Positioned(left: 0, bottom: 0, child: Estampa('dama', 62)),
        Positioned(right: 0, top: 0, child: Transform.flip(flipX: true, child: const Estampa('torre', 62, bando: 1))),
      ]);

  Widget _adornoCartas() => Stack(clipBehavior: Clip.none, children: [
        for (final (i, (a, b)) in const [(2, 4), (0, 0), (1, 3)].indexed)
          Positioned(left: i * 27.0, top: i == 1 ? 0 : 5, child: Transform.rotate(angle: (i - 1) * .16, child: CartaPartida((a: a, b: b), ancho: 56))),
      ]);

  Widget _adornoUltimo() => Stack(clipBehavior: Clip.none, children: [
        for (final (i, p) in const [3, 1, 2].indexed) Positioned(left: i * 36.0 - 4, top: 14, child: CartaPuesto(puesto: i, ultima: i == 2, ancho: 42, personaje: p)),
      ]);

  Widget _adornoAjedrez() => Stack(clipBehavior: Clip.none, children: [
        Positioned(right: 4, top: -4, child: dibujo('caballo', 58, color: tinta)),
        Positioned(left: 6, bottom: -4, child: Transform.rotate(angle: -.1, child: Domino(dibujo('torre', 26, color: tinta), dibujo('alfil', 26, color: tinta), alto: 38))),
      ]);

  Widget _adornoPlato() => Stack(clipBehavior: Clip.none, children: [
        for (final (i, q) in const ['baltasar', 'zora', 'quim'].indexed) Positioned(left: i * 29.0, top: i == 1 ? 0 : 14, child: Transform.rotate(angle: (i - 1) * .13, child: Retrato(q, 58))),
      ]);
}
