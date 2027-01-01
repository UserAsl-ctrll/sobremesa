/// Jugar por Bluetooth, sin wifi ni cobertura. Quien abre se anuncia; quien entra busca el anuncio y se conecta.
/// Van y vienen los mismos mensajes que por la wifi, cortados en trozos: por Bluetooth caben pocas letras cada vez.
library;

import 'dart:async';
import 'dart:math';

import 'package:bluetooth_low_energy_platform_interface/bluetooth_low_energy_platform_interface.dart';
import 'package:flutter/foundation.dart';

import 'red.dart';

/// El número que anuncia cada juego: así nadie entra por error en la partida de otro. Un juego nuevo, una línea más.
final _servicios = {'polvora': UUID.fromString('7d1f0c52-9a4e-4b0d-8f3b-5e2c61a4d901'), 'bancales': UUID.fromString('7d1f0c52-9a4e-4b0d-8f3b-5e2c61a4d911')};
UUID servicioDe(String juego) => _servicios[juego]!;
final _hiloCerca = UUID.fromString('7d1f0c52-9a4e-4b0d-8f3b-5e2c61a4d902');

bool get hayBluetooth => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

/// Los dos mandos del Bluetooth. Las pruebas ponen aquí los suyos.
@visibleForTesting
PeripheralManager? cercaAbre;
@visibleForTesting
CentralManager? cercaEntra;

/// Pide permiso y espera a que el Bluetooth esté encendido, o dice qué falta.
Future<void> _listo(BluetoothLowEnergyManager m) async {
  if (m.state != BluetoothLowEnergyState.poweredOn) {
    try {
      if (!await m.authorize()) throw const NoSePuede('Falta el permiso de Bluetooth. Se da en los ajustes del móvil, en Sobremesa.');
    } on UnsupportedError {
      // El iPhone lo pide él solo.
    }
    if (m.state != BluetoothLowEnergyState.poweredOn) {
      // Con todo en regla se enciende enseguida; si no, el tiempo es para contestar a la pregunta del móvil.
      await m.stateChanged.firstWhere((x) => x.state != BluetoothLowEnergyState.unknown).then((_) {}, onError: (Object _) {}).timeout(const Duration(seconds: 6), onTimeout: () {});
    }
  }
  switch (m.state) {
    case BluetoothLowEnergyState.poweredOn:
      return;
    case BluetoothLowEnergyState.unauthorized:
      throw const NoSePuede('Falta el permiso de Bluetooth. Se da en los ajustes del móvil, en Sobremesa.');
    case BluetoothLowEnergyState.unsupported:
      throw const NoSePuede('Este móvil no puede jugar así por Bluetooth. Prueba al revés: que abra el duelo la otra persona.');
    case BluetoothLowEnergyState.poweredOff || BluetoothLowEnergyState.unknown:
      throw const NoSePuede('Enciende el Bluetooth y prueba otra vez.');
  }
}

class ViaCerca extends Via {
  ViaCerca(this._trozo, this._envia, this._alCerrar);

  /// Cuánto cabe cada vez. Se pregunta en cada envío: crece cuando los móviles se ponen de acuerdo.
  final Future<int> Function() _trozo;
  final Future<void> Function(Uint8List) _envia;
  final void Function() _alCerrar;
  final _entra = StreamController<List<int>>();
  final _cola = <int>[];
  Future<void>? _saca;
  bool _cerrada = false;

  void recibe(List<int> x) => _cerrada ? null : _entra.add(x);

  @override
  Stream<List<int>> get llega => _entra.stream;

  @override
  void manda(List<int> x) {
    if (_cerrada) return;
    _cola.addAll(x);
    _saca ??= _vacia();
  }

  Future<void> _vacia() async {
    try {
      while (_cola.isNotEmpty && !_cerrada) {
        final n = min(_cola.length, await _trozo()), x = Uint8List.fromList(_cola.sublist(0, n));
        _cola.removeRange(0, n);
        await _envia(x).timeout(const Duration(seconds: 6));
      }
    } catch (_) {
      seVa();
    }
    _saca = null;
  }

  @override
  Future<void> vacia() async => _saca;

  /// El otro lado ya no está.
  void seVa() {
    if (!_entra.isClosed) unawaited(_entra.close());
  }

  @override
  void cierra() {
    if (_cerrada) return;
    _cerrada = true;
    seVa();
    _alCerrar();
  }
}

/// Quien abre: se anuncia hasta que entra alguien, y vuelve a anunciarse si se va.
class Faro extends Boca {
  Faro(this.puerta, String juego) : servicio = servicioDe(juego);
  final Puerta puerta;
  final UUID servicio;
  late final PeripheralManager _m = cercaAbre ?? PeripheralManager();
  final _oye = <StreamSubscription<Object?>>[];
  final _hay = <Central, ViaCerca>{};
  final _hilo = GATTCharacteristic.mutable(
    uuid: _hiloCerca,
    properties: const [GATTCharacteristicProperty.write, GATTCharacteristicProperty.notify],
    permissions: const [GATTCharacteristicPermission.write],
    descriptors: const [],
  );
  bool _cerrado = false, _puesto = false;

  @override
  Future<void> abre() async {
    await _listo(_m);
    _oye.addAll([
      _m.characteristicNotifyStateChanged.listen((x) => x.state ? _llega(x.central) : _hay.remove(x.central)?.seVa()),
      _m.characteristicWriteRequested.listen((x) {
        _hay[x.central]?.recibe(x.request.value);
        unawaited(_m.respondWriteRequest(x.request).catchError((Object _) {}));
      }),
      _m.stateChanged.listen((x) {
        if (x.state == BluetoothLowEnergyState.poweredOn) return unawaited(_pon());
        _puesto = false;
        _suelta();
      }),
    ]);
    try {
      _oye.add(_m.connectionStateChanged.listen((x) => x.state == ConnectionState.disconnected ? _hay.remove(x.central)?.seVa() : null));
    } on UnsupportedError {
      // En el iPhone lo dice el aviso de arriba.
    }
    if (!await _pon()) throw const NoSePuede('No se ha podido abrir el duelo por Bluetooth. Apágalo, enciéndelo y prueba otra vez.');
  }

  Future<bool> _pon() async {
    try {
      if (!_puesto) {
        await _m.removeAllServices();
        await _m.addService(GATTService(uuid: servicio, isPrimary: true, includedServices: const [], characteristics: [_hilo]));
        _puesto = true;
      }
      await _anuncia();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _anuncia() async {
    if (_cerrado || _hay.isNotEmpty) return;
    await _m.stopAdvertising().catchError((Object _) {});
    await _m.startAdvertising(Advertisement(serviceUUIDs: [servicio]));
  }

  void _llega(Central c) {
    _hay.remove(c)?.seVa();
    late final ViaCerca v;
    v = _hay[c] = ViaCerca(() => _m.getMaximumNotifyLength(c), (x) => _m.notifyCharacteristic(c, _hilo, value: x), () {
      if (_hay[c] == v) _hay.remove(c);
      // Un iPhone no puede echar a nadie: ya se lo ha dicho el juego.
      if (!_hay.containsKey(c)) unawaited(Future.sync(() => _m.disconnect(c)).catchError((Object _) {}));
      unawaited(_anuncia().catchError((Object _) {}));
    });
    unawaited(_m.stopAdvertising().catchError((Object _) {}));
    puerta.llega(v);
  }

  void _suelta() {
    for (final v in [..._hay.values]) {
      v.seVa();
    }
    _hay.clear();
  }

  @override
  void cierra() {
    if (_cerrado) return;
    _cerrado = true;
    for (final x in _oye) {
      unawaited(x.cancel());
    }
    unawaited(_m.stopAdvertising().catchError((Object _) {}));
    // Deja salir la despedida.
    Timer(const Duration(milliseconds: 600), () {
      _suelta();
      unawaited(_m.removeAllServices().catchError((Object _) {}));
    });
  }
}

/// Quien entra: busca a quien se anuncia, escoge el más cercano y se conecta.
Future<Via> entraCerca(String juego) async {
  final servicio = servicioDe(juego);
  final m = cercaEntra ?? CentralManager();
  await _listo(m);
  for (var n = 0;; n++) {
    final p = await _busca(m, servicio);
    try {
      return await _conecta(m, p, servicio);
    } catch (_) {
      // La primera conexión falla a menudo sin que pase nada.
      if (n == 2) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
  }
}

Future<Peripheral> _busca(CentralManager m, UUID servicio) async {
  final vistos = <Peripheral, int>{}, alguien = Completer<void>();
  final s = m.discovered.listen((x) {
    vistos[x.peripheral] = x.rssi;
    if (!alguien.isCompleted) alguien.complete();
  });
  try {
    await m.startDiscovery(serviceUUIDs: [servicio]);
    await alguien.future.timeout(const Duration(seconds: 30));
    // Un momento más, por si hay otro duelo abierto al lado.
    await Future<void>.delayed(const Duration(milliseconds: 700));
  } on TimeoutException {
    throw const NoSePuede('No se ve ningún duelo cerca. ¿Lo ha abierto ya la otra persona?');
  } finally {
    unawaited(s.cancel());
    await m.stopDiscovery().catchError((Object _) {});
  }
  return vistos.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
}

Future<Via> _conecta(CentralManager m, Peripheral p, UUID servicio) async {
  final oye = <StreamSubscription<Object?>>[];
  void corta() {
    for (final x in oye) {
      unawaited(x.cancel());
    }
    unawaited(m.disconnect(p).catchError((Object _) {}));
  }

  try {
    await m.connect(p).timeout(const Duration(seconds: 10));
    try {
      await m.requestMTU(p, mtu: 517);
    } catch (_) {
      // El iPhone lo hace él solo, y sin esto también se juega: solo va en más trozos.
    }
    final hilo = (await m.discoverGATT(p)).firstWhere((x) => x.uuid == servicio).characteristics.firstWhere((x) => x.uuid == _hiloCerca);
    final v = ViaCerca(() => m.getMaximumWriteLength(p, type: GATTCharacteristicWriteType.withoutResponse), (x) => m.writeCharacteristic(p, hilo, value: x, type: GATTCharacteristicWriteType.withResponse), corta);
    oye
      ..add(m.characteristicNotified.listen((x) => x.peripheral == p && x.characteristic.uuid == _hiloCerca ? v.recibe(x.value) : null))
      ..add(m.connectionStateChanged.listen((x) => x.peripheral == p && x.state == ConnectionState.disconnected ? v.seVa() : null));
    await m.setCharacteristicNotifyState(p, hilo, state: true);
    return v;
  } catch (_) {
    corta();
    rethrow;
  }
}
