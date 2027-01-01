/// El duelo de Pólvora entre dos móviles: su partida y qué órdenes valen. Lo demás, en `red_duelo.dart`.
/// Las pujas no salen del móvil de quien abre hasta que están las dos.
library;

import 'dart:convert';
import 'dart:io';

import 'polvora_reglas.dart';
import 'red.dart';
import 'red_duelo.dart';

export 'red_duelo.dart' show Camino, Orden;

const puertoDuelo = 47114;
const frases = ['¡Desenfunda!', 'Te tiembla el pulso.', 'Buen tiro.', 'Eso ha dolido.', 'Así no se apunta.', 'Te espero al amanecer.'];

/// Lo que se manda a la otra persona. Quien la recibe puede pegarla entera.
String invitacion(String codigo) => '¿Un duelo a Pólvora? Abre Pólvora, en la app Sobremesa, y toca «Con tu amigo», «Por internet», «Tengo una invitación». Allí pega este mensaje.\n\n$codigo';

typedef Duelo = Extremo<Partida>;

class DueloAbierto extends Abierto<Partida> {
  DueloAbierto(super.yo, {Partida? sigue, this.semilla, this.partes, this.reglas, this.alGuardar}) : super(juego: 'polvora', cuantasFrases: frases.length, buena: sigue);
  final int? semilla, partes;

  /// Qué trae la siguiente partida, según la que se acaba de jugar.
  final int Function(Partida?)? reglas;
  final void Function(String?)? alGuardar;
  final _sobres = <int?>[null, null];

  @override
  Future<void> abre({int enPuerto = puertoDuelo}) => super.abre(enPuerto: enPuerto);
  @override
  Partida nueva(Partida? antes) => Partida.red(semilla: semilla == null ? null : semilla! + marcador[0] + marcador[1], partes: reglas?.call(antes) ?? antes?.partes ?? partes);
  @override
  Mensaje escribe(Partida p) => p.aJson();
  @override
  Partida lee(Mensaje m) => Partida.deJson(m)..quien = lado;

  @override
  void orden(int b, Orden o) {
    final p = buena!;
    switch (o) {
      case ['puja', final int n] when p.fase == Fase.subasta && !p.selladas && n >= 0 && n <= p.fondos[b]:
        _sobres[b] = n;
        if (_sobres case [final int x, final int y]) {
          _sobres.fillRange(0, 2, null);
          p.hace(b, ['pujas', x, y]);
          reparte(b, ['pujas', x, y]);
        } else {
          reparte(b, ['sellado']);
        }
      case ['otra'] when p.fase == Fase.fin:
        otra(b, p.campeon, p.enJuego);
      default:
        if (!p.vale(b, o)) return;
        p.hace(b, o);
        reparte(b, o);
    }
    alGuardar?.call(buena!.fase == Fase.fin ? null : jsonEncode(buena!.aJson()));
  }
}

class DueloInvitado extends Invitado<Partida> {
  DueloInvitado(super.yo, InternetAddress donde, {int enPuerto = puertoDuelo, super.paciencia}) : super(juego: 'polvora', donde: donde, enPuerto: enPuerto);

  /// Entrar por internet o por Bluetooth.
  DueloInvitado.por(super.yo, Future<Via> Function() llama, {super.paciencia}) : super(juego: 'polvora', llama: llama);

  @override
  Partida lee(Mensaje m) => Partida.deJson(m)..quien = lado;
}
