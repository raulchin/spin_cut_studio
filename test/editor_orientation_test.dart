import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spin_cut_studio/app/editor_orientation.dart';

void main() {
  testWidgets('Solicita horizontal solo en Editor y la recupera al volver', (
    tester,
  ) async {
    final requests = <Object?>[];
    Completer<void>? pending;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          requests.add(call.arguments);
          await pending?.future;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final nav = GlobalKey<NavigatorState>();
    final orientation = EditorOrientation();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        navigatorObservers: [orientation],
        home: const Scaffold(body: Text('Biblioteca')),
      ),
    );
    const landscape = [
      'DeviceOrientation.landscapeLeft',
      'DeviceOrientation.landscapeRight',
    ];
    expect(requests, isEmpty);

    final editor = EditorWorkspaceRoute(
      builder: (_) => const Scaffold(body: Text('Editor')),
    );
    nav.currentState!.push(editor);
    await tester.pumpAndSettle();
    expect(requests, [landscape]);

    showDialog<void>(
      context: tester.element(find.text('Editor')),
      builder: (_) => const AlertDialog(title: Text('Editar tiempos')),
    );
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(requests, [landscape]);

    nav.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Exportar')),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests, [landscape, <String>[]]);
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(requests, [landscape, <String>[], landscape, <String>[]]);

    pending = Completer<void>();
    nav.currentState!.push(
      EditorWorkspaceRoute(
        builder: (_) => const Scaffold(body: Text('Editor')),
      ),
    );
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(requests.last, landscape);
    pending.complete();
    await tester.pumpAndSettle();
    expect(requests.last, isEmpty);
  });
}
