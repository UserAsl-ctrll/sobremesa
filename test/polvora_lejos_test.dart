import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:bluetooth_low_energy_platform_interface/bluetooth_low_energy_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobremesa/polvora_red.dart';
import 'package:sobremesa/polvora_reglas.dart';
import 'package:sobremesa/red.dart';
import 'package:sobremesa/red_cerca.dart';
import 'package:sobremesa/red_lejos.dart';

import 'ayuda_red.dart';

/// El servidor de salas en pequeño: hace lo mismo que `servidor/sala.js`.
/// Con `SALAS=ws://localhost:8787` se prueba contra el de verdad (`npx wrangler dev` en `servidor/`).
class SalasFalsas {
  final _llaves = <String, String>{};
  final _abre = <String, WebSocket>{}, _entra = <String, WebSocket>{};
  late HttpServer s;

  Future<void> pon([int puerto = 0]) async {
    s = await HttpServer.bind(aqui, puerto);
    s.listen((p) async {
      final c = p.uri.pathSegments.last, llave = p.uri.queryParameters['llave'], w = await WebSocketTransformer.upgrade(p);
      String? no;
      if (llave != null) {
        if ((_llaves[c] ?? llave) != llave) no = 'ocupada';
      } else if (_abre[c] == null) {
        no = _llaves.containsKey(c) ? 'ausente' : 'nadie';
      } else if (_entra[c] != null) {
        no = 'llena';
      }
      if (no != null) {
        w.add(no);
        return unawaited(w.close());
      }
      final suyo = llave != null ? _abre : _entra, otro = llave != null ? _entra : _abre;
      if (llave != null) {
        _llaves[c] = llave;
        unawaited(_abre.remove(c)?.close());
        unawaited(_entra.remove(c)?.close());
      }
      suyo[c] = w;
      w.add(llave != null ? 'abierta' : '+');
      if (llave == null) _abre[c]!.add('+');
      w.listen((x) {
        if (suyo[c] != w) return;
        if (llave != null && x == '-') return unawaited(_entra.remove(c)?.close());
        if (llave != null && x == 'x') {
          _llaves.remove(c);
          return;
        }
        if ('$x'.length > 1) otro[c]?.add(x);
      }, onDone: () {
        if (suyo[c] != w) return;
        suyo.remove(c);
        llave != null ? unawaited(_entra.remove(c)?.close()) : _abre[c]?.add('-');
      });
    });
  }
}

// ---------------------------------------------------------------- La radio

/// Bluetooth de mentira: un anuncio, conexiones y trozos cortos que tardan, como los de verdad.
class Radio {
  AireAbre? anuncia;
  bool encendida = true;
  int trozo = 20, enviados = 0, fallan = 0;
  final conectados = <Central, AireEntra>{};
}

class _Alguien implements Central, Peripheral {
  _Alguien(int n) : uuid = UUID.short(n);
  @override
  final UUID uuid;
  @override
  bool operator ==(Object other) => other is _Alguien && other.uuid == uuid;
  @override
  int get hashCode => uuid.hashCode;
}

mixin _Aire {
  Radio get r;
  final cambia = StreamController<BluetoothLowEnergyStateChangedEventArgs>.broadcast();
  bool permiso = false;
  BluetoothLowEnergyState get state => !permiso ? BluetoothLowEnergyState.unauthorized : r.encendida ? BluetoothLowEnergyState.poweredOn : BluetoothLowEnergyState.poweredOff;
  Stream<BluetoothLowEnergyStateChangedEventArgs> get stateChanged => cambia.stream;
  Future<bool> authorize() async {
    permiso = true;
    scheduleMicrotask(() => cambia.add(BluetoothLowEnergyStateChangedEventArgs(state)));
    return true;
  }
}

class AireAbre with _Aire implements PeripheralManager {
  AireAbre(this.r);
  @override
  final Radio r;
  final avisa = StreamController<GATTCharacteristicNotifyStateChangedEventArgs>.broadcast(), escribe = StreamController<GATTCharacteristicWriteRequestedEventArgs>.broadcast(), conecta = StreamController<CentralConnectionStateChangedEventArgs>.broadcast();
  GATTService? servicio;
  @override
  Stream<GATTCharacteristicNotifyStateChangedEventArgs> get characteristicNotifyStateChanged => avisa.stream;
  @override
  Stream<GATTCharacteristicWriteRequestedEventArgs> get characteristicWriteRequested => escribe.stream;
  @override
  Stream<CentralConnectionStateChangedEventArgs> get connectionStateChanged => conecta.stream;
  @override
  Future<void> removeAllServices() async => servicio = null;
  @override
  Future<void> addService(GATTService service) async => servicio = service;
  @override
  Future<void> startAdvertising(Advertisement advertisement) async => r.anuncia = this;
  @override
  Future<void> stopAdvertising() async => r.anuncia = null;
  @override
  Future<int> getMaximumNotifyLength(Central central) async => r.trozo;
  @override
  Future<void> respondWriteRequest(GATTWriteRequest request) async {}
  @override
  Future<void> disconnect(Central central) async => r.conectados[central]?.corta();
  @override
  Future<void> notifyCharacteristic(Central central, GATTCharacteristic characteristic, {required Uint8List value}) async {
    expect(value.length, lessThanOrEqualTo(r.trozo));
    r.enviados++;
    await Future<void>.delayed(Duration.zero);
    final e = r.conectados[central];
    if (e == null) throw StateError('se ha ido');
    e.oye.add(GATTCharacteristicNotifiedEventArgs(_Alguien(1), characteristic, value));
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class AireEntra with _Aire implements CentralManager {
  AireEntra(this.r, this.yo);
  @override
  final Radio r;
  final Central yo;
  AireAbre? _con;
  final ve = StreamController<DiscoveredEventArgs>.broadcast(), oye = StreamController<GATTCharacteristicNotifiedEventArgs>.broadcast(), conecta = StreamController<PeripheralConnectionStateChangedEventArgs>.broadcast();
  Timer? _t;
  @override
  Stream<DiscoveredEventArgs> get discovered => ve.stream;
  @override
  Stream<GATTCharacteristicNotifiedEventArgs> get characteristicNotified => oye.stream;
  @override
  Stream<PeripheralConnectionStateChangedEventArgs> get connectionStateChanged => conecta.stream;
  @override
  Future<void> startDiscovery({List<UUID>? serviceUUIDs}) async => _t = Timer.periodic(const Duration(milliseconds: 20), (_) => r.anuncia == null ? null : ve.add(DiscoveredEventArgs(_Alguien(1), -40, Advertisement(serviceUUIDs: serviceUUIDs!))));
  @override
  Future<void> stopDiscovery() async => _t?.cancel();
  @override
  Future<void> connect(Peripheral peripheral) async {
    if (r.fallan-- > 0) throw StateError('133');
    _con = r.anuncia!;
    r.conectados[yo] = this;
  }

  @override
  Future<int> requestMTU(Peripheral peripheral, {required int mtu}) async => r.trozo = 180;
  @override
  Future<int> getMaximumWriteLength(Peripheral peripheral, {required GATTCharacteristicWriteType type}) async => r.trozo;
  @override
  Future<List<GATTService>> discoverGATT(Peripheral peripheral) async => [_con!.servicio!];
  @override
  Future<void> setCharacteristicNotifyState(Peripheral peripheral, GATTCharacteristic characteristic, {required bool state}) async => _con!.avisa.add(GATTCharacteristicNotifyStateChangedEventArgs(yo, characteristic, state));
  @override
  Future<void> writeCharacteristic(Peripheral peripheral, GATTCharacteristic characteristic, {required Uint8List value, required GATTCharacteristicWriteType type}) async {
    expect(value.length, lessThanOrEqualTo(r.trozo));
    await Future<void>.delayed(Duration.zero);
    if (!r.conectados.containsKey(yo)) throw StateError('se ha ido');
    _con!.escribe.add(GATTCharacteristicWriteRequestedEventArgs(yo, characteristic, _Escrito(value)));
  }

  /// Se pierde la conexión y los dos lados lo notan.
  void corta() {
    if (r.conectados.remove(yo) == null) return;
    conecta.add(PeripheralConnectionStateChangedEventArgs(_Alguien(1), ConnectionState.disconnected));
    _con!.conecta.add(CentralConnectionStateChangedEventArgs(yo, ConnectionState.disconnected));
  }

  @override
  Future<void> disconnect(Peripheral peripheral) async => corta();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Escrito implements GATTWriteRequest {
  _Escrito(this.value);
  @override
  final Uint8List value;
  @override
  int get offset => 0;
}

void main() {
  /// Un duelo entero con revancha, un corte en medio y una despedida, por el camino que sea.
  Future<void> duelo(DueloAbierto a, DueloInvitado b, void Function() corte) async {
    final x = Mano(a, 1), y = Mano(b, 2);
    await hasta(() => x.vez > 0 && y.vez > 0 && x.p.marcas.turnos > 3, 'unas jugadas');
    corte();
    await hasta(() => b.corta || a.corta, 'se nota el corte');
    for (var n = 1; n <= 2; n++) {
      await hasta(() => !a.corta && !b.corta && x.p.fase == Fase.fin && y.p.fase == Fase.fin && a.marcador[0] + a.marcador[1] == n - 1, 'final $n');
      expect(foto(x.p), foto(y.p));
      a.pide(['otra']);
      b.pide(['otra']);
      await hasta(() => a.marcador[0] + a.marcador[1] == n && b.marcador[0] + b.marcador[1] == n, 'revancha');
      expect(a.marcador, b.marcador);
    }
  }

  group('por internet', () {
    final otro = Platform.environment['SALAS'];
    setUpAll(() async {
      if (otro != null) return servidorSalas = otro;
      final s = SalasFalsas();
      await s.pon();
      servidorSalas = 'ws://${aqui.address}:${s.s.port}';
    });

    test('un duelo entero por una sala: se corta, se vuelve y se repite', () async {
      final a = DueloAbierto(gente(0), semilla: 3), sala = await a.abrePor(Sala.new);
      addTearDown(a.dispose);
      expect(codigoEn(sala.codigo), sala.codigo);
      final vias = <Via>[];
      final b = DueloInvitado.por(gente(1), () async {
        final v = await ViaLejos.entra(sala.codigo);
        vias.add(v);
        return v;
      });
      addTearDown(b.dispose);
      await duelo(a, b, () => vias.last.cierra());
      expect(vias.length, 2);
      // Un tercero no cabe.
      final c = DueloInvitado.por(gente(2), () => ViaLejos.entra(sala.codigo));
      addTearDown(c.dispose);
      await hasta(() => c.cerrada != null, 'tercero');
      expect(c.cerrada, contains('Ya hay dos'));
    });

    test('quien abre pierde la conexión y vuelve a la misma sala', () async {
      final a = DueloAbierto(gente(0), semilla: 5), sala = await a.abrePor(Sala.new);
      addTearDown(a.dispose);
      final b = DueloInvitado.por(gente(1), () => ViaLejos.entra(sala.codigo));
      addTearDown(b.dispose);
      await duelo(a, b, sala.pierde);
    });

    test('si quien abrió ha salido a mandar la invitación, se espera a que vuelva', () async {
      final a = DueloAbierto(gente(0), semilla: 5), sala = await a.abrePor(Sala.new);
      addTearDown(a.dispose);
      sala.pierde();
      final b = DueloInvitado.por(gente(1), () => ViaLejos.entra(sala.codigo));
      addTearDown(b.dispose);
      await hasta(() => a.estado != null && b.estado != null, 'entra');
      expect(b.cerrada, isNull);
    });

    test('al cerrar, el otro lo sabe y el código deja de valer', () async {
      final a = DueloAbierto(gente(0), semilla: 5), sala = await a.abrePor(Sala.new);
      final b = DueloInvitado.por(gente(1), () => ViaLejos.entra(sala.codigo));
      addTearDown(b.dispose);
      await hasta(() => b.estado != null, 'entra');
      a.dispose();
      await hasta(() => b.cerrada != null, 'lo sabe');
      expect(b.cerrada, contains('la ha cerrado'));
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await expectLater(ViaLejos.entra(sala.codigo), throwsA(isA<NoSePuede>().having((x) => x.por, 'por', contains('no existe'))));
    });

    test('sin servidor se dice que no hay conexión', () async {
      final era = servidorSalas;
      servidorSalas = 'ws://${aqui.address}:9';
      addTearDown(() => servidorSalas = era);
      final a = DueloAbierto(gente(0));
      addTearDown(a.dispose);
      await expectLater(a.abrePor(Sala.new), throwsA(isA<NoSePuede>()));
      await expectLater(ViaLejos.entra('BCDFGH'), throwsA(isA<NoSePuede>()));
    });

    test('el código se saca del mensaje entero, de solo las letras o en minúsculas', () {
      expect(codigoEn(invitacion('BCDFGH')), 'BCDFGH');
      expect(codigoEn(' bcdfgh\n'), 'BCDFGH');
      for (final x in ['', 'BCDFG', 'BCDFGHJ', 'hola, ¿jugamos?', 'BCDFGA', invitacion('')]) {
        expect(codigoEn(x), isNull, reason: x);
      }
    });
  });

  group('por Bluetooth', () {
    test('un duelo entero en trozos cortos: la primera conexión falla, se corta, se vuelve y se repite', () async {
      final r = Radio()..fallan = 1;
      final b0 = AireEntra(r, _Alguien(2));
      cercaAbre = AireAbre(r);
      cercaEntra = b0;
      final a = DueloAbierto(gente(0), semilla: 3);
      addTearDown(a.dispose);
      await a.abrePor((p) => Faro(p, 'polvora'));
      expect(r.anuncia, isNotNull);
      final b = DueloInvitado.por(gente(1), () => entraCerca('polvora'));
      addTearDown(b.dispose);
      await hasta(() => a.estado != null, 'entra');
      expect(r.anuncia, isNull, reason: 'con dos dentro no se anuncia');
      await duelo(a, b, b0.corta);
      expect(r.enviados, greaterThan(50));
    });

    test('con el Bluetooth apagado se dice qué hacer', () async {
      final r = Radio()..encendida = false;
      cercaAbre = AireAbre(r);
      cercaEntra = AireEntra(r, _Alguien(2));
      final a = DueloAbierto(gente(0));
      addTearDown(a.dispose);
      final apagado = throwsA(isA<NoSePuede>().having((x) => x.por, 'por', contains('Enciende el Bluetooth')));
      await expectLater(a.abrePor((p) => Faro(p, 'polvora')), apagado);
      await expectLater(entraCerca('polvora'), apagado);
    });

    test('lo mandado llega entero y en orden, sea cual sea el trozo', () async {
      final z = Random(4), todo = List.generate(5000, (_) => z.nextInt(256)), sale = <int>[];
      final v = ViaCerca(() async => 1 + z.nextInt(200), (x) async => sale.addAll(x), () {});
      for (var i = 0; i < 5000; i += 700) {
        v.manda(todo.sublist(i, min(5000, i + 700)));
      }
      await v.vacia();
      expect(listEquals(sale, todo), isTrue);
      v.cierra();
    });
  });
}
