/// Cencellada, dentro de la app. El juego entero es una página (`assets/cencellada/index.html`) hecha con `cencellada/`: aquí solo se abre,
/// se guarda el turno y se le presta lo que es del móvil: el sonido, la vibración y el botón de atrás. No usa internet.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'memoria.dart';
import 'sonido.dart';

const _fondo = Color(0xFF0D1116), _hueso = Color(0xFFE9E4CF), _rojo = Color(0xFFC4412F);

class CencelladaPantalla extends StatefulWidget {
  const CencelladaPantalla({required this.memoria, super.key});
  final Memoria memoria;
  @override
  State<CencelladaPantalla> createState() => _CencelladaPantallaState();
}

class _CencelladaPantallaState extends State<CencelladaPantalla> with WidgetsBindingObserver {
  Memoria get m => widget.memoria;
  late final WebViewController _web;
  bool _listo = false, _falla = false;
  Timer? _espera;
  EdgeInsets _bordes = EdgeInsets.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(WakelockPlus.enable().catchError((_) {}));
    // Este juego se juega tumbado y a pantalla completa; al salir, la app vuelve a su sitio.
    unawaited(SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
    _web = WebViewController();
    unawaited(_abre());
  }

  Future<void> _abre() async {
    await _web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _web.setBackgroundColor(_fondo);
    await _web.addJavaScriptChannel('Movil', onMessageReceived: (x) => _oye(x.message));
    // La página no sale de sí misma.
    await _web.setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) => r.url.startsWith('file:') ? NavigationDecision.navigate : NavigationDecision.prevent));
    // La página ya cuida sus tamaños: si el móvil agranda la letra por su cuenta, el salpicadero no cabe.
    if (_web.platform case final AndroidWebViewController a) await a.setTextZoom(100);
    await _carga();
  }

  Future<void> _carga() async {
    _espera?.cancel();
    _espera = Timer(const Duration(seconds: 12), () {
      if (mounted && !_listo) setState(() => _falla = true);
    });
    await _web.loadFlutterAsset('assets/cencellada/index.html');
  }

  void _oye(String x) {
    if (!mounted) return;
    final o = jsonDecode(x) as Map<String, dynamic>;
    switch (o['t']) {
      case 'ready':
        _espera?.cancel();
        unawaited(_web.runJavaScript('cencelladaStart(${jsonEncode({'save': m.aMedias('cencellada'), 'marks': m.aMedias('cencellada_marcas'), 'muted': !Sonido.activo})})'));
        _mandaBordes();
        setState(() {
          _listo = true;
          _falla = false;
        });
      case 'save':
        m.guarda('cencellada', o['s'] as String?);
        m.ponNumero('cencellada_dia', (o['day'] as num).toInt());
      case 'marks':
        m.guarda('cencellada_marcas', o['s'] as String);
      case 'mute':
        if (Sonido.activo == (o['v'] as bool)) m.cambiaSonido();
      case 'buzz':
        unawaited(HapticFeedback.mediumImpact());
      case 'exit':
        Navigator.pop(context);
    }
  }

  /// La muesca queda a un lado o al otro según se gire el móvil.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final b = MediaQuery.viewPaddingOf(context);
    if (b == _bordes) return;
    _bordes = b;
    if (_listo) _mandaBordes();
  }

  void _mandaBordes() => unawaited(_web.runJavaScript('cencellada.bordes(${_bordes.left}, ${_bordes.right}, ${_bordes.bottom})'));

  /// Atrás lo decide el juego: del volante a los papeles, de una hoja a la anterior y, desde su portada, fuera.
  Future<void> _atras() async {
    if (!_listo) return Navigator.pop(context);
    await _web.runJavaScript("cencellada.back()");
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (_listo && s == AppLifecycleState.inactive) unawaited(_web.runJavaScript('cencellada.keep()'));
  }

  @override
  void dispose() {
    _espera?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(WakelockPlus.disable().catchError((_) {}));
    unawaited(SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (ido, _) {
          if (!ido) unawaited(_atras());
        },
        child: Scaffold(
          backgroundColor: _fondo,
          body: _falla
              ? _Fallo(otra: () {
                  setState(() => _falla = false);
                  unawaited(_carga());
                })
              : Stack(fit: StackFit.expand, children: [
                  WebViewWidget(controller: _web),
                  if (!_listo) const ColoredBox(color: _fondo, child: Center(child: CircularProgressIndicator(color: _rojo))),
                ]),
        ),
      );
}

class _Fallo extends StatelessWidget {
  const _Fallo({required this.otra});
  final VoidCallback otra;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('El juego no se ha abierto', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _hueso)),
              const SizedBox(height: 10),
              const Text('Suele pasar cuando «Android System WebView» está sin actualizar. Actualízalo en Play Store y prueba otra vez. Tu turno sigue guardado.', style: TextStyle(fontSize: 16, height: 1.4, color: _hueso)),
              const SizedBox(height: 22),
              FilledButton(key: const ValueKey('otra'), onPressed: otra, style: FilledButton.styleFrom(backgroundColor: _rojo, foregroundColor: _hueso, minimumSize: const Size(0, 52)), child: const Text('Probar otra vez', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              const SizedBox(height: 8),
              TextButton(key: const ValueKey('vuelve'), onPressed: () => Navigator.pop(context), style: TextButton.styleFrom(foregroundColor: _hueso, minimumSize: const Size(0, 48)), child: const Text('Volver', style: TextStyle(fontSize: 16))),
            ]),
          ),
        ),
      );
}
