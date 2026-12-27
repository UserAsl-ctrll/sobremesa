/// Verdant Covenant, dentro de la app. Se juega en la ciudad de Dique, y de ahí el nombre de los archivos. El juego entero es una página (`assets/dique/index.html`) hecha con `dique/`: aquí solo se abre,
/// se guarda la partida y se le presta lo que es del móvil: el sonido, el portapapeles y el botón de atrás. No usa internet.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'memoria.dart';
import 'sonido.dart';

const _fondo = Color(0xFF17191D), _claro = Color(0xFFF0EDE4), _ambar = Color(0xFFF2A900);

class DiquePantalla extends StatefulWidget {
  const DiquePantalla({required this.memoria, super.key});
  final Memoria memoria;
  @override
  State<DiquePantalla> createState() => _DiquePantallaState();
}

class _DiquePantallaState extends State<DiquePantalla> with WidgetsBindingObserver {
  Memoria get m => widget.memoria;
  late final WebViewController _web;
  bool _listo = false, _falla = false;
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(WakelockPlus.enable().catchError((_) {}));
    _web = WebViewController();
    unawaited(_abre());
  }

  Future<void> _abre() async {
    await _web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _web.setBackgroundColor(_fondo);
    await _web.addJavaScriptChannel('Movil', onMessageReceived: (x) => _oye(x.message));
    // La página no sale de sí misma.
    await _web.setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) => r.url.startsWith('file:') ? NavigationDecision.navigate : NavigationDecision.prevent));
    // La página ya cuida sus tamaños: si el móvil agranda la letra por su cuenta, los paneles no caben.
    if (_web.platform case final AndroidWebViewController a) await a.setTextZoom(100);
    await _carga();
  }

  Future<void> _carga() async {
    _espera?.cancel();
    _espera = Timer(const Duration(seconds: 12), () {
      if (mounted && !_listo) setState(() => _falla = true);
    });
    await _web.loadFlutterAsset('assets/dique/index.html');
  }

  void _oye(String x) {
    if (!mounted) return;
    final o = jsonDecode(x) as Map<String, dynamic>;
    switch (o['t']) {
      case 'ready':
        _espera?.cancel();
        final b = MediaQuery.viewPaddingOf(context);
        unawaited(_web.runJavaScript('diqueStart(${jsonEncode({'save': m.aMedias('dique'), 'muted': !Sonido.activo, 'top': b.top, 'bottom': b.bottom})})'));
        setState(() {
          _listo = true;
          _falla = false;
        });
      case 'save':
        m.guarda('dique', o['s'] as String?);
        final d = (o['day'] as num).toInt();
        if (d > m.numero('dique_dias', 0)) m.ponNumero('dique_dias', d);
      case 'mute':
        if (Sonido.activo == (o['v'] as bool)) m.cambiaSonido();
      case 'copy':
        unawaited(Clipboard.setData(ClipboardData(text: o['s'] as String)));
      case 'ver':
        // El juego no abre internet por su cuenta: para ver algo en vídeo hay que salir, y lo decide quien juega.
        unawaited(_fuera(o['s'] as String));
      case 'exit':
        Navigator.pop(context);
    }
  }

  /// Manda un enlace fuera del juego, al navegador o a donde quiera quien juega. Si el móvil no sabe, no pasa nada.
  Future<void> _fuera(String url) async {
    final caja = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(ShareParams(text: url, sharePositionOrigin: caja == null ? null : caja.localToGlobal(Offset.zero) & caja.size));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: url));
    }
  }

  /// Atrás cierra primero lo que haya abierto en el juego; si no hay nada, guarda y sale.
  Future<void> _atras() async {
    if (!_listo) return Navigator.pop(context);
    await _web.runJavaScript("dique.back() || (dique.keep(), Movil.postMessage('{\"t\":\"exit\"}'))");
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (_listo && s == AppLifecycleState.inactive) unawaited(_web.runJavaScript('dique.keep()'));
  }

  @override
  void dispose() {
    _espera?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(WakelockPlus.disable().catchError((_) {}));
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
                  if (!_listo) const ColoredBox(color: _fondo, child: Center(child: CircularProgressIndicator(color: _ambar))),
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
              const Text('El juego no se ha abierto', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _claro)),
              const SizedBox(height: 10),
              const Text('Suele pasar cuando «Android System WebView» está sin actualizar. Actualízalo en Play Store y prueba otra vez. Tu partida sigue guardada.', style: TextStyle(fontSize: 16, height: 1.4, color: _claro)),
              const SizedBox(height: 22),
              FilledButton(key: const ValueKey('otra'), onPressed: otra, style: FilledButton.styleFrom(backgroundColor: _ambar, foregroundColor: _fondo, minimumSize: const Size(0, 52)), child: const Text('Probar otra vez', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              const SizedBox(height: 8),
              TextButton(key: const ValueKey('vuelve'), onPressed: () => Navigator.pop(context), style: TextButton.styleFrom(foregroundColor: _claro, minimumSize: const Size(0, 48)), child: const Text('Volver', style: TextStyle(fontSize: 16))),
            ]),
          ),
        ),
      );
}
