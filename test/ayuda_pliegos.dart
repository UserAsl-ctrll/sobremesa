import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Abre todo lo que un panel de Empalizada lleva plegado.
Future<void> despliega(WidgetTester t) async {
  final hechos = <String>{};
  while (true) {
    final l = [for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('abre_')).evaluate()) (e.widget.key! as ValueKey<String>).value].where((k) => !hechos.contains(k));
    if (l.isEmpty) return;
    final k = l.first;
    hechos.add(k);
    await t.ensureVisible(find.byKey(ValueKey(k)));
    await t.tap(find.byKey(ValueKey(k)));
    await t.pumpAndSettle();
  }
}
