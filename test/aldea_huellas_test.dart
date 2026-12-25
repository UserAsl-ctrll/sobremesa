import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/aldea_huellas.dart';
import 'package:sobremesa/aldea_reglas.dart';
import 'package:sobremesa/aldea_viejas.dart';

void main() {
  test('cada huella tiene su forma, su nombre y en qué se la conoce', () {
    for (final h in Pisa.values) {
      final b = h.forma().getBounds();
      expect(b.width, inInclusiveRange(.6, 1.5), reason: h.name);
      expect(b.center.dx.abs(), lessThan(.35), reason: h.name);
      if (h != Pisa.bota) expect(h.nombre.isNotEmpty && h.senal.isNotEmpty, isTrue, reason: h.name);
    }
    for (final e in Especie.values) {
      expect(Pisa.de(e).name, e.name);
    }
  });

  test('las botas van a un lado y a otro, y miran hacia donde se anda', () {
    final l = camina(Pisa.bota, const [Offset.zero, Offset(5, 0)]);
    expect(l.length, greaterThan(6));
    for (var k = 1; k < l.length; k++) {
      expect(l[k].o.dy.sign, -l[k - 1].o.dy.sign);
      expect(l[k].o.dx, greaterThan(l[k - 1].o.dx));
      expect(l[k].giro.abs(), lessThan(.4));
    }
  });

  test('se borran con el tiempo y nunca se amontonan', () {
    final h = Huellas()..anda(1, Pisa.lobo, Offset.zero, const Offset(3, 0), 10, 20);
    final p = h.en(const Offset(1.5, 0), 1, 11)!;
    expect(Huellas.cuenta(p, 11, (_) => false), allOf(startsWith('Huellas de lobo. '), contains('recién hechas')));
    expect(h.en(const Offset(1.5, 0), 1, 9), isNull, reason: 'antes de pasar no hay nada');
    h.limpia(40);
    expect(h.en(const Offset(1.5, 0), 1, 40), isNull);
    for (var k = 0; k < 900; k++) {
      h.anda(k, Pisa.perro, Offset(0, k * 1.0), Offset(3, k * 1.0), 50, 20);
    }
    h.limpia(51);
    expect(h.cuantas, lessThanOrEqualTo(Huellas.tope));
  });

  test('dicen la verdad de hacia dónde van', () {
    String de(Offset a, Offset b, [bool agua = false]) => Huellas.cuenta(camina(Pisa.oso, [a, b], rastro: -1).first, 0, (_) => agua);
    expect(de(const Offset(28, 50), const Offset(28, 44)), contains('Van hacia la aldea'));
    expect(de(const Offset(28, 44), const Offset(28, 50)), contains('Van hacia el bosque'));
    expect(de(const Offset(28, 44), const Offset(28, 50), true), contains('Van hacia el agua'));
  });

  test('las casas viejas no pisan nada y dejan sitio a las vuestras', () {
    var suma = 0;
    for (var s = 0; s < 40; s++) {
      final a = Aldea(semilla: s), l = viejasDe(a.terreno);
      suma += l.length;
      for (final v in l) {
        expect((v.sitio.dx - 28).abs(), greaterThan(3), reason: 'por en medio pasa la calle');
        for (final w in l) {
          if (w != v) expect((w.sitio - v.sitio).distance, greaterThan(3.4));
        }
      }
      for (final v in enPie(a)) {
        for (final h in a.casas) {
          expect((h.sitio.x - v.sitio.dx).abs() > 3 || (h.sitio.y - v.sitio.dy).abs() > 3, isTrue);
        }
      }
    }
    expect(suma / 40, greaterThan(3));
  });
}
