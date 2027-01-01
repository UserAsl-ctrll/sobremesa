/// El duelo de Bancales entre dos móviles: su partida y qué órdenes valen. Lo demás, en `red_duelo.dart`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'bancales_reglas.dart';
import 'bancales_subida.dart';
import 'red.dart';
import 'red_duelo.dart';

export 'red_duelo.dart' show Camino, Orden;

const puertoBancales = 47115;
const frasesBancales = ['Buena jugada.', 'Esa no la vi venir.', '¿Seguro?', 'Te falta el aire.', 'La cumbre es mía.', 'Qué bonito está quedando.'];

/// Lo que se manda a la otra persona. Quien la recibe puede pegarla entera.
String invitacionBancales(String codigo) => '¿Una partida de go en la montaña? Abre Bancales, en la app Sobremesa, y toca «En dos móviles», «Por internet», «Unirme». Allí pega este mensaje.\n\n$codigo';

/// El tablero, quién lleva las negras (que salen) y la semilla con la que los dos móviles cuentan igual.
class Mesa {
  Mesa(this.monte, {this.negras = 0, this.semilla = 0});
  factory Mesa.nueva(int lado, {int negras = 0, int? semilla}) {
    final s = semilla ?? Random().nextInt(1 << 30);
    return Mesa(suelta(lado, s), negras: negras, semilla: s);
  }
  final Monte monte;
  final int negras, semilla;

  /// El color de cada lado del duelo: 0 negras, 1 blancas.
  int color(int lado) => lado == negras ? 0 : 1;

  /// El lado que ha ganado.
  int get gana {
    final [x, y] = recuento(monte, semilla).puntos;
    return x > y ? negras : 1 - negras;
  }

  Mensaje aJson() => {'monte': monte.aJson(), 'negras': negras, 'semilla': semilla};
  factory Mesa.deJson(Mensaje j) => Mesa(Monte.deJson(j['monte'] as Mensaje), negras: j['negras'] as int, semilla: j['semilla'] as int);
}

class BancalesAbierto extends Abierto<Mesa> {
  BancalesAbierto(super.yo, {Mesa? sigue, this.casillas = 7, this.semilla, this.alGuardar}) : super(juego: 'bancales', cuantasFrases: frasesBancales.length, buena: sigue);

  /// De cuántas casillas de lado es el tablero.
  final int casillas;
  final int? semilla;
  final void Function(String?)? alGuardar;

  @override
  Future<void> abre({int enPuerto = puertoBancales}) => super.abre(enPuerto: enPuerto);

  /// En la revancha se cambian los colores: salir primero es ventaja.
  @override
  Mesa nueva(Mesa? antes) => Mesa.nueva(antes?.monte.n ?? casillas, negras: antes == null ? 0 : 1 - antes.negras, semilla: semilla == null ? null : semilla! + marcador[0] + marcador[1]);
  @override
  Mensaje escribe(Mesa p) => p.aJson();
  @override
  Mesa lee(Mensaje m) => Mesa.deJson(m);

  @override
  void orden(int b, Orden o) {
    final m = buena!.monte;
    switch (o) {
      case ['juega', final int c, final int x, final int y] when m.turno == buena!.color(b) && [c, x, y].every((k) => k >= -1 && k < m.total) && m.puede((c, x, y)):
        m.juega((c, x, y));
        reparte(b, o);
      case ['otra'] when m.acabada:
        otra(b, buena!.gana);
      default:
        return;
    }
    alGuardar?.call(buena!.monte.acabada ? null : jsonEncode(buena!.aJson()));
  }
}

class BancalesInvitado extends Invitado<Mesa> {
  BancalesInvitado(super.yo, InternetAddress donde, {int enPuerto = puertoBancales, super.paciencia}) : super(juego: 'bancales', donde: donde, enPuerto: enPuerto);
  BancalesInvitado.por(super.yo, Future<Via> Function() llama, {super.paciencia}) : super(juego: 'bancales', llama: llama);
  @override
  Mesa lee(Mensaje m) => Mesa.deJson(m);
}

typedef DueloBancales = Extremo<Mesa>;
