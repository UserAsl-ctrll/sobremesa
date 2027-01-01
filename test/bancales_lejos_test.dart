/// Bancales por internet y por Bluetooth: una partida entera con corte y revancha por cada camino.
/// Con `SALAS=ws://…` se prueba contra el servidor de verdad.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/bancales_red.dart';
import 'package:sobremesa/polvora_red.dart' show DueloInvitado;
import 'package:sobremesa/red_cerca.dart';
import 'package:sobremesa/red_lejos.dart';

import 'ayuda_red.dart' show aqui, gente, hasta;
import 'bancales_red_test.dart' show Mano, foto;
import 'polvora_lejos_test.dart' show AireAbre, AireEntra, Alguien, Radio, SalasFalsas;

void main() {
  setUpAll(() async {
    final otro = Platform.environment['SALAS'];
    if (otro != null) return servidorSalas = otro;
    final s = SalasFalsas();
    await s.pon();
    servidorSalas = 'ws://${aqui.address}:${s.s.port}';
  });

  Future<void> partida(BancalesAbierto a, BancalesInvitado b, void Function() corte) async {
    final x = Mano(a, 1), y = Mano(b, 2);
    await hasta(() => x.hechas > 3, 'unas jugadas');
    corte();
    await hasta(() => a.corta || b.corta, 'se nota el corte');
    await hasta(() => !a.corta && !b.corta && x.p.monte.acabada && y.p.monte.acabada, 'final');
    expect(foto(x.p), foto(y.p));
    a.pide(['otra']);
    b.pide(['otra']);
    await hasta(() => x.p.negras == 1 && y.p.negras == 1 && x.p.monte.acabada && y.p.monte.acabada, 'la revancha');
    expect(foto(x.p), foto(y.p));
    expect([a.marcador, a.marcador[0] + a.marcador[1]], [b.marcador, 1]);
  }

  test('por internet, con un corte y revancha', () async {
    final a = BancalesAbierto(gente(0), semilla: 3, casillas: 6), sala = await a.abrePor(Sala.new);
    addTearDown(a.dispose);
    final b = BancalesInvitado.por(gente(1), () => ViaLejos.entra(sala.codigo));
    addTearDown(b.dispose);
    await partida(a, b, sala.pierde);
  });

  test('con la invitación de otro juego no se entra, y se dice por qué', () async {
    final a = BancalesAbierto(gente(0)), sala = await a.abrePor(Sala.new);
    addTearDown(a.dispose);
    final b = DueloInvitado.por(gente(1), () => ViaLejos.entra(sala.codigo));
    addTearDown(b.dispose);
    await hasta(() => b.cerrada != null, 'le cierran');
    expect(b.cerrada, contains('otro juego'));
  });

  test('por Bluetooth, en trozos cortos, con un corte y revancha', () async {
    final r = Radio(), entra = AireEntra(r, Alguien(2));
    cercaAbre = AireAbre(r);
    cercaEntra = entra;
    final a = BancalesAbierto(gente(0), semilla: 5, casillas: 6);
    addTearDown(a.dispose);
    await a.abrePor((p) => Faro(p, 'bancales'));
    final b = BancalesInvitado.por(gente(1), () => entraCerca('bancales'));
    addTearDown(b.dispose);
    await partida(a, b, entra.corta);
  });
}
