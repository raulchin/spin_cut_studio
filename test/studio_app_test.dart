import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spin_cut_studio/app/spin_cut_app.dart';
import 'package:spin_cut_studio/projects/data/project_store.dart';
import 'package:spin_cut_studio/projects/domain/saved_project.dart';

void main() {
  testWidgets('Navega por las cinco pantallas en un teléfono', (tester) async {
    await _mount(tester, const Size(390, 844));

    expect(find.text('SpinCut Studio'), findsOneWidget);
    expect(find.text('Tu biblioteca de audio'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await _tapText(tester, 'Editor de audio');
    expect(find.text('Importa una pista para ver su onda'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await _tapText(tester, 'Exportación');
    expect(find.text('Importa audio para exportar'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Tu biblioteca de audio'), findsOneWidget);

    await _tapText(tester, 'Proyectos');
    expect(find.text('Proyectos recientes'), findsOneWidget);
    await _tapText(tester, 'Ajustes');
    expect(find.text('Preferencias y aplicación'), findsOneWidget);
    await _tapText(tester, 'Biblioteca');
    expect(find.text('Tu biblioteca de audio'), findsOneWidget);
  });

  testWidgets('Conserva la sección al rotar y usa navegación lateral', (
    tester,
  ) async {
    await _mount(tester, const Size(390, 844));
    await _tapText(tester, 'Proyectos');

    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.selectedIndex, 1);
    expect(find.text('Proyectos recientes'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _tapText(tester, 'Ajustes');
    expect(find.text('Preferencias y aplicación'), findsOneWidget);
  });

  testWidgets('Ofrece español, licencias y privacidad con texto ampliado', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _mount(tester, const Size(320, 600));

    final heading = tester.element(find.text('Tu biblioteca de audio'));
    expect(Localizations.localeOf(heading), const Locale('es'));
    expect(Theme.of(heading).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);

    await _tapText(tester, 'Ajustes');
    final licenses = find.text('Licencias de código abierto');
    await tester.scrollUntilVisible(licenses, 120);
    await tester.tap(licenses);
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final privacy = find.text('Privacidad');
    await tester.scrollUntilVisible(privacy, 120);
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(
        of: dialog,
        matching: find.textContaining('procesa el audio en tu dispositivo'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mount(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(const SpinCutApp(projectStore: _EmptyProjects()));
  await tester.pumpAndSettle();
}

class _EmptyProjects extends ProjectStore {
  const _EmptyProjects();

  @override
  Future<ProjectListing> list() async =>
      (projects: const <RecentProject>[], unreadable: 0);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final control = find.text(text);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
