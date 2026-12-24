import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'memoria.dart';
import 'portada.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(App(Memoria(await SharedPreferences.getInstance())));
}

class App extends StatelessWidget {
  const App(this.memoria, {super.key});
  final Memoria memoria;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sobremesa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Inter', scaffoldBackgroundColor: const Color(0xFF141414)),
        // La hora y la batería, en claro. La portada, que es clara, pone las suyas.
        builder: (_, w) => AnnotatedRegion(value: SystemUiOverlayStyle.light, child: w!),
        home: Portada(memoria),
      );
}
