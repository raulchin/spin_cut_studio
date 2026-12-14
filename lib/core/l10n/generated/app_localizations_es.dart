// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'SpinCut Studio';

  @override
  String get libraryLabel => 'Biblioteca';

  @override
  String get projectsLabel => 'Proyectos';

  @override
  String get settingsLabel => 'Ajustes';

  @override
  String get primaryNavigationLabel => 'Secciones principales';

  @override
  String get libraryHeading => 'Tu biblioteca de audio';

  @override
  String get libraryDescription =>
      'Un espacio para organizar el audio que quieras editar.';

  @override
  String get importTitle => 'Importación de audio';

  @override
  String get importDescription =>
      'El selector de archivos y la reproducción llegarán en la siguiente fase.';

  @override
  String get workflowHeading => 'Espacios de trabajo';

  @override
  String get editorTitle => 'Editor de audio';

  @override
  String get editorLinkDescription => 'Abre la sección de edición';

  @override
  String get editorEmptyTitle => 'El editor aún no está disponible';

  @override
  String get editorEmptyDescription =>
      'La forma de onda y la selección de intervalos se incorporarán cuando esté lista la importación.';

  @override
  String get exportTitle => 'Exportación';

  @override
  String get exportLinkDescription => 'Abre la sección de exportación';

  @override
  String get exportEmptyTitle => 'La exportación aún no está disponible';

  @override
  String get exportEmptyDescription =>
      'Aquí podrás configurar y guardar un recorte cuando se incorpore la exportación.';

  @override
  String get projectsHeading => 'Proyectos recientes';

  @override
  String get projectsEmptyTitle => 'Todavía no hay proyectos';

  @override
  String get projectsEmptyDescription =>
      'El historial estará disponible cuando se incorpore el guardado de proyectos.';

  @override
  String get settingsHeading => 'Preferencias y aplicación';

  @override
  String get languageTitle => 'Idioma de la interfaz';

  @override
  String get languageDescription => 'Español';

  @override
  String get offlineTitle => 'Procesamiento local';

  @override
  String get offlineDescription =>
      'SpinCut Studio está diseñado para funcionar sin cuenta ni conexión.';

  @override
  String get aboutHeading => 'Acerca de';

  @override
  String get publisherName => 'ChinLabs Group';

  @override
  String get licensesTitle => 'Licencias de código abierto';
}
