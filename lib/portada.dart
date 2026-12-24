/// La portada: tres mundos a pantalla completa, sin deslizar. Cada uno se pinta con lo suyo.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'aldea.dart';
import 'memoria.dart';
import 'polvora.dart';
import 'polvora_escena.dart' show Estampa, px;
import 'polvora_salon.dart' show Galeria;
import 'poquer.dart';
import 'sonido.dart';

class Portada extends StatelessWidget {
  const Portada(this.memoria, {super.key});
  final Memoria memoria;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  // Al volver de un juego cambia lo que se cuenta de él.
                  child: StatefulBuilder(builder: (context, pinta) {
                    Future<void> va(Widget w) async {
                      toque();
                      await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
                      if (context.mounted) pinta(() {});
                    }

                    return Column(children: [
                      Row(children: [
                        const SizedBox(width: 8),
                        const Expanded(child: Text('Sobremesa', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
                        IconButton(
                          key: const ValueKey('sonido'),
                          tooltip: Sonido.activo ? 'Apagar el sonido' : 'Encender el sonido',
                          onPressed: () => pinta(memoria.cambiaSonido),
                          icon: Icon(Sonido.activo ? Icons.volume_up_rounded : Icons.volume_off_rounded, size: 26),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      Expanded(child: _Poquer(memoria, () => va(PoquerPantalla(memoria: memoria)))),
                      const SizedBox(height: 10),
                      Expanded(child: _Polvora(memoria, () => va(PolvoraPantalla(memoria: memoria)))),
                      const SizedBox(height: 10),
                      Expanded(child: _Aldea(memoria, () => va(AldeaPantalla(memoria: memoria)))),
                    ]);
                  }),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Un mundo que se toca entero.
class _Puerta extends StatelessWidget {
  const _Puerta(this.clave, this.dice, this.forma, this.fondo, this.alTocar, this.child);
  final String clave, dice;
  final ShapeBorder forma;
  final Color fondo;
  final VoidCallback alTocar;
  final Widget child;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: dice,
        excludeSemantics: true,
        onTap: alTocar,
        child: Material(
          color: fondo,
          shape: forma,
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [child, Material(type: MaterialType.transparency, child: InkWell(key: ValueKey(clave), onTap: alTocar))]),
        ),
      );
}

class _Poquer extends StatelessWidget {
  const _Poquer(this.m, this.va);
  final Memoria m;
  final VoidCallback va;
  @override
  Widget build(BuildContext context) {
    final n = m.numero('poquer_jugadas', 0);
    final t = m.aMedias('poquer') != null ? 'Tienes una partida a medias' : n > 0 ? '${m.numero('poquer_ganadas', 0)} ganadas de $n' : 'A solas o con gente';
    return _Puerta(
      'poquer', 'Póker. $t', RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)), Colors.black, va, //
      LayoutBuilder(builder: (_, k) {
        final alto = min(k.maxHeight * .72, k.maxWidth * .37), ancho = alto * .72;
        return Stack(children: [
          for (final (i, c) in const [38, 41, 48].indexed)
            Positioned(right: 22 + (2 - i) * ancho * .44, top: (k.maxHeight - alto) / 2 + (i == 1 ? 0 : 7), child: Transform.rotate(angle: (i - 1) * .13, child: Naipe(c, ancho: ancho, alto: alto, sombra: true))),
          Positioned(
            left: 22,
            top: 0,
            bottom: 0,
            width: k.maxWidth * .36,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FittedBox(child: Text('Póker', style: TextStyle(fontSize: 32, height: 1.1, fontWeight: FontWeight.w600))),
              const SizedBox(height: 8),
              Text(t, style: const TextStyle(fontSize: 15, height: 1.3, color: Color(0xC4FFFFFF))),
            ]),
          ),
        ]);
      }),
    );
  }
}

class _Polvora extends StatelessWidget {
  const _Polvora(this.m, this.va);
  final Memoria m;
  final VoidCallback va;
  @override
  Widget build(BuildContext context) {
    final v = AventuraPantalla.guardada(m), t = v == null ? 'Ajedrez a cuchillo' : v.acabado ? 'Aventura terminada' : 'Capítulo ${v.cap + 1}: ${v.capitulo.nombre}';
    return _Puerta(
      'polvora', 'Pólvora. $t', const RoundedRectangleBorder(side: BorderSide(color: Color(0xFFFFE09A), width: 3)), const Color(0xFF14163A), va, //
      LayoutBuilder(
        builder: (_, k) => Stack(children: [
          Positioned(left: 3, right: 3, top: 3, height: k.maxHeight * .5, child: Galeria(lugar: 0, quieta: PolvoraJuego.quieto)),
          Positioned(right: 14, bottom: 10, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Estampa('torre', k.maxWidth * .17), Estampa('dama', k.maxWidth * .22, bando: 1)])),
          Positioned(
            left: 19,
            bottom: 14,
            width: k.maxWidth * .5,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(child: Text('PÓLVORA', style: px(38, color: const Color(0xFFFFE09A)))),
              Text(t, style: px(17)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Aldea extends StatelessWidget {
  const _Aldea(this.m, this.va);
  final Memoria m;
  final VoidCallback va;
  @override
  Widget build(BuildContext context) {
    final n = m.numero('aldea_dias', 0), t = m.aMedias('aldea') != null ? 'Tu aldea te espera' : n > 0 ? 'Tu mandato más largo: $n días' : 'Una aldea y tú al mando';
    return _Puerta(
      'aldea', 'Empalizada. $t', RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)), const Color(0xFFDCE7EE), va, //
      LayoutBuilder(
        builder: (_, k) => Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned(left: 0, right: 0, top: -k.maxHeight * .1, height: k.maxHeight * 1.5, child: const PaisajeAldea()),
          Positioned(left: 16, top: 16, width: k.maxWidth * .5, child: const RotuloAldea()),
          Positioned(left: 14, bottom: 14, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), decoration: BoxDecoration(color: papel, borderRadius: BorderRadius.circular(16)), child: Text(t, style: ax(Letra.texto)))),
        ]),
      ),
    );
  }
}
