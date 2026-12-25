/// Lo que deja marca, y lo que queda escrito.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sobremesa/aldea.dart';
import 'package:sobremesa/aldea_reglas.dart';
import 'package:sobremesa/memoria.dart';

import 'ayuda_aldea.dart';

void main() {
  test('con la cicatriz evita ese trabajo; al superarla, lo busca', () {
    final a = invierno(5, 9), p = a.adultos.first..marcas = [Cicatriz(Marca.hielo, 3, 'Cayó al agua helada')];
    expect(a.teme(p, Oficio.pescador), isTrue);
    expect(a.pesaEn(p, 'redes'), isNotNull);
    p.marcas.first.vencida = 9;
    expect(a.teme(p, Oficio.pescador), isFalse);
    expect(a.domina(p, Oficio.pescador), isTrue);
    expect(a.pesaEn(p, 'redes'), isNull);
  });

  test('en un invierno se abren heridas, algunas quedan y nadie lleva más de tres', () {
    var heridas = 0, marcas = 0;
    for (final s in [3, 4, 5, 6, 7, 8]) {
      final a = Aldea(semilla: s);
      while (a.final_ == null && a.dia < 36) {
        a.asuntos.isNotEmpty ? a.responde(0) : a.tic();
        if (a.oferta.isNotEmpty) a.ningunaVentaja();
        if (a.paso % pasosPorDia == 0) heridas += a.gente.where((p) => p.herida != null).length;
      }
      for (final p in a.gente) {
        marcas += p.marcas.length;
        expect(p.marcas.length, lessThanOrEqualTo(Cicatrices.maxMarcas));
        expect({for (final c in p.marcas) c.que}.length, p.marcas.length, reason: 'no se repiten');
      }
    }
    expect(heridas, greaterThan(0));
    expect(marcas, greaterThan(0));
  });

  test('herida y cicatrices se guardan', () {
    final a = invierno(5, 9);
    a.adultos.first
      ..herida = Cicatriz(Marca.fuego, 8, 'Se quemó las manos')
      ..marcas = [Cicatriz(Marca.silla, 2, 'Perdió a Nora', 7, 1)];
    final p = Aldea.deJson(a.aJson()).persona(a.adultos.first.id)!;
    expect(p.herida!.que, Marca.fuego);
    expect(p.marcas.single.aJson(), ['silla', 2, 'Perdió a Nora', 7, 1]);
  });

  test('la crónica cuenta cada partida a su manera', () {
    final l = [for (final s in [11, 12, 13, 14]) invierno(s).cronicaFinal];
    for (final c in l) {
      expect(c.titulo, isNotEmpty);
      expect(c.frases, hasLength(3));
      expect(c.epitafio, isNotEmpty);
      for (final t in [c.titulo, c.pueblo, c.epitafio, ...c.frases]) {
        expect(t, isNot(contains('null')));
        expect(t, isNot(contains('  ')));
      }
      expect(Cronica.de(c.aJson()).aJson(), c.aJson());
    }
    expect({for (final c in l) c.frases.join()}.length, l.length);
  });

  test('el libro no repite partidas y nunca olvida una leyenda', () async {
    SharedPreferences.setMockInitialValues({});
    final m = Memoria(await SharedPreferences.getInstance());
    Cronica c(int k, [List<Leyenda> y = const []]) => Cronica('$k-1', 'T$k', 'Un pueblo', const ['a', 'b', 'c'], 'Fin.', const [], y, 40);
    expect(guardaCronica(m, c(0, [Leyenda.todos])), {Leyenda.todos});
    expect(guardaCronica(m, c(0, [Leyenda.todos])), isEmpty);
    expect(cronicasDe(m), hasLength(1));
    for (var k = 1; k < 40; k++) {
      guardaCronica(m, c(k));
    }
    expect(cronicasDe(m), hasLength(30));
    expect(cronicasDe(m).first.titulo, 'T39');
    expect(leyendasDe(m), {Leyenda.todos});
  });
}
