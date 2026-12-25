/// Un visor de páginas de mentira: apunta lo que la pantalla le pide y deja hablar por la página.
library;

import 'package:flutter/widgets.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class Visor extends WebViewPlatform {
  Visor._();
  static late Control ultimo;
  static void pon() => WebViewPlatform.instance = Visor._();
  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams p) => ultimo = Control(p);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams p) => _Guia(p);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams p) => _Hueco(p);
}

class Control extends PlatformWebViewController {
  Control(super.p) : super.implementation();
  final hecho = <String>[];
  final abierto = <String>[];
  late void Function(JavaScriptMessage) _oye;
  void dice(String x) => _oye(JavaScriptMessage(message: x));
  @override
  Future<void> setJavaScriptMode(JavaScriptMode m) async {}
  @override
  Future<void> setBackgroundColor(Color c) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams p) async => _oye = p.onMessageReceived;
  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate d) async {}
  @override
  Future<void> loadFlutterAsset(String k) async => abierto.add(k);
  @override
  Future<void> runJavaScript(String x) async => hecho.add(x);
}

class _Guia extends PlatformNavigationDelegate {
  _Guia(super.p) : super.implementation();
  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback f) async {}
}

class _Hueco extends PlatformWebViewWidget {
  _Hueco(super.p) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
