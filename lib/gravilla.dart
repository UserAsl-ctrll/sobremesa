/// Gravilla, dentro de la app. El juego entero es una página (`assets/gravilla/index.html`) hecha con `gravilla/`: aquí solo se abre,
/// se guarda la temporada y se le presta lo que es del móvil: el sonido, la vibración y el botón de atrás. No usa internet.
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

const _fondo = Color(0xFF1D1519), _crema = Color(0xFFF8F3E6), _lima = Color(0xFFE8D84A);

class GravillaPantalla extends StatefulWidget {
  const GravillaPantalla({required this.memoria, super.key});
  final Memoria memoria;
  @override
  State<GravillaPantalla> createState() => _GravillaPantallaState();
}

class _GravillaPantallaState extends State<GravillaPantalla> with WidgetsBindingObserver {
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
    // La página ya cuida sus tamaños: si el móvil agranda la letra por su cuenta, los menús no caben.
    if (_web.platform case final AndroidWebViewController a) await a.setTextZoom(100);
    await _carga();
  }

  Future<void> _carga() async {
    _espera?.cancel();
    _espera = Timer(const Duration(seconds: 12), () {
      if (mounted && !_listo) setState(() => _falla = true);
    });
    await _web.loadFlutterAsset('assets/gravilla/index.html');
  }

  void _oye(String x) {
    if (!mounted) return;
    final o = jsonDecode(x) as Map<String, dynamic>;
    switch (o['t']) {
      case 'ready':
        _espera?.cancel();
        unawaited(_web.runJavaScript('gravillaStart(${jsonEncode({'save': m.aMedias('gravilla'), 'muted': !Sonido.activo})})'));
        _mandaBordes();
        setState(() {
          _listo = true;
          _falla = false;
        });
      case 'save':
        m.guarda('gravilla', o['s'] as String);
        m.guarda('gravilla_copa', o['copa'] as String);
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

  void _mandaBordes() => unawaited(_web.runJavaScript('gravilla.bordes(${_bordes.left}, ${_bordes.right})'));

  /// Atrás lo decide el juego: de la pista a la pausa, de un menú a la portada y, desde ella, fuera.
  Future<void> _atras() async {
    if (!_listo) return Navigator.pop(context);
    await _web.runJavaScript('gravilla.back()');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (_listo && s == AppLifecycleState.inactive) unawaited(_web.runJavaScript('gravilla.keep()'));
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
                  if (!_listo) const ColoredBox(color: _fondo, child: Center(child: CircularProgressIndicator(color: _lima))),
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
              const Text('El juego no se ha abierto', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _crema)),
              const SizedBox(height: 10),
              const Text('Suele pasar cuando «Android System WebView» está sin actualizar. Actualízalo en Play Store y prueba otra vez. Tu temporada sigue guardada.', style: TextStyle(fontSize: 16, height: 1.4, color: _crema)),
              const SizedBox(height: 22),
              FilledButton(key: const ValueKey('otra'), onPressed: otra, style: FilledButton.styleFrom(backgroundColor: _lima, foregroundColor: _fondo, minimumSize: const Size(0, 52)), child: const Text('Probar otra vez', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              const SizedBox(height: 8),
              TextButton(key: const ValueKey('vuelve'), onPressed: () => Navigator.pop(context), style: TextButton.styleFrom(foregroundColor: _crema, minimumSize: const Size(0, 48)), child: const Text('Volver', style: TextStyle(fontSize: 16))),
            ]),
          ),
        ),
      );
}
