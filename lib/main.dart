import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bocado.dart';
import 'bocado_reglas.dart';
import 'croqueta.dart';
import 'croqueta_reglas.dart';
import 'diseno.dart';
import 'memoria.dart';
import 'migas.dart';
import 'migas_reglas.dart' hide enMano, Pieza, Ficha;
import 'niveles.dart';
import 'picante.dart';
import 'sonido.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final n = jsonDecode(await rootBundle.loadString('assets/niveles.json')) as Map<String, dynamic>;
  final b = jsonDecode(await rootBundle.loadString('assets/batallas.json')) as List;
  runApp(App(leeRetos(n), leePlanos(n), leeMapas(b), Memoria(await SharedPreferences.getInstance())));
}

List<Reto> leeRetos(Map<String, dynamic> n) => [for (final x in n['bocado'] as List) Reto.deJson(x as Map<String, dynamic>)];
List<Plano> leePlanos(Map<String, dynamic> n) => [for (final x in n['croqueta'] as List) Plano.deJson(x as Map<String, dynamic>)];

List<Mapa> leeMapas(List<dynamic> n) => [for (final x in n) Mapa.deJson(x as Map<String, dynamic>)];

class App extends StatelessWidget {
  const App(this.retos, this.planos, this.mapas, this.memoria, {super.key});
  final List<Reto> retos;
  final List<Plano> planos;
  final List<Mapa> mapas;
  final Memoria memoria;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sobremesa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Figtree', scaffoldBackgroundColor: carbon, colorScheme: const ColorScheme.dark(primary: crema, surface: carbon)),
        home: Portada(retos, planos, mapas, memoria),
      );
}

class Portada extends StatelessWidget {
  const Portada(this.retos, this.planos, this.mapas, this.memoria, {super.key});
  final List<Reto> retos;
  final List<Plano> planos;
  final List<Mapa> mapas;
  final Memoria memoria;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          const Positioned(left: 0, right: 0, top: 0, height: 170, child: CustomPaint(painter: Hojas())),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListenableBuilder(
                  listenable: memoria,
                  builder: (context, _) => LayoutBuilder(
                    builder: (context, k) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: k.maxHeight),
                        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 66, 20, 16),
                            child: Column(children: [
                              FittedBox(child: Transform.rotate(angle: -.035, child: Text('Sobremesa', textScaler: TextScaler.noScaling, style: titular(60)))),
                              const SizedBox(height: 6),
                              Text('Cuatro juegos para cuando nadie se levanta', textAlign: TextAlign.center, style: letra(17, color: tenue)),
                            ]),
                          ),
                          _tablero(context, 'picante', rojo, -.03, 'Picante', 'Cartas y faroles para 2 a 5', memoria.jugadas == 0 ? 'Con amigos o contra la app' : '${memoria.ganadas} ganadas de ${memoria.jugadas}', _adornoCartas(), () => Mesas(memoria: memoria)),
                          _tablero(context, 'migas', verde, .025, 'Guerra de migas', 'Hormigas contra merienda', '${memoria.resueltos('migas', mapas.length)} de ${mapas.length}', _adornoMigas(), () => Niveles(titulo: 'Guerra de migas', clave: 'migas', total: mapas.length, color: verde, capitulos: const {0: 'La merienda', 5: 'La gran reina', 10: 'Dos reinas'}, memoria: memoria, abre: (i) => Migas(mapas, i, memoria))),
                          _tablero(context, 'bocado', azul, -.02, 'Eres lo que comiste', 'Ajedrez con digestión', '${memoria.resueltos('bocado', retos.length)} de ${retos.length}', _adornoAjedrez(), () => Niveles(titulo: 'Eres lo que comiste', clave: 'bocado', total: retos.length, color: azul, capitulos: const {0: 'Torres y alfiles', 8: 'Llega el caballo', 16: 'Peones y agujeros', 24: 'La dama y el rey', 32: 'Banquete'}, memoria: memoria, abre: (i) => Bocado(retos, i, memoria))),
                          _tablero(context, 'croqueta', amarillo, .02, 'La última croqueta', '¿Quién se la comió?', '${memoria.resueltos('croqueta', planos.length)} de ${planos.length}', _adornoCroqueta(), () => Niveles(titulo: 'La última croqueta', clave: 'croqueta', total: planos.length, color: amarillo, capitulos: const {0: 'Tres salas', 8: 'Cuatro salas', 18: 'Pistas en negativo', 28: 'Cinco salas'}, memoria: memoria, abre: (i) => Croqueta(planos, i, memoria))),
                          Padding(
                            padding: EdgeInsets.zero,
                            child: TextButton.icon(onPressed: memoria.cambiaSonido, icon: Icon(Sonido.activo ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: tenue), label: Text(Sonido.activo ? 'Sonido activado' : 'Sonido apagado', style: letra(15, color: tenue))),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );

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

  Widget _adornoCartas() => Stack(clipBehavior: Clip.none, children: [
        for (final (i, (a, b)) in const [(2, 4), (0, 0), (1, 3)].indexed)
          Positioned(left: i * 27.0, top: i == 1 ? 0 : 5, child: Transform.rotate(angle: (i - 1) * .16, child: CartaPartida((a: a, b: b), ancho: 56))),
      ]);

  Widget _adornoMigas() => Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, top: -8, child: dibujo('reina', 60)),
        const Positioned(right: 6, top: 0, child: Dado(5, lado: 38)),
        Positioned(right: 2, bottom: -8, child: Transform.rotate(angle: .08, child: Domino(dibujo('mover', 22, color: tinta), dibujo('atacar', 24, color: tinta), alto: 36))),
      ]);

  Widget _adornoAjedrez() => Stack(clipBehavior: Clip.none, children: [
        Positioned(right: 4, top: -4, child: dibujo('caballo', 58, color: tinta)),
        Positioned(left: 6, bottom: -4, child: Transform.rotate(angle: -.1, child: Domino(dibujo('torre', 26, color: tinta), dibujo('alfil', 26, color: tinta), alto: 38))),
      ]);

  Widget _adornoCroqueta() => Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, top: -8, child: dibujo('aguacate', 54)),
        Positioned(right: -2, top: -8, child: dibujo('platano', 54)),
        Positioned(left: 22, bottom: -10, child: dibujo('croqueta', 66)),
      ]);
}
