import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('es')];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'SpinCut Studio'**
  String get appTitle;

  /// No description provided for @libraryLabel.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get libraryLabel;

  /// No description provided for @projectsLabel.
  ///
  /// In es, this message translates to:
  /// **'Proyectos'**
  String get projectsLabel;

  /// No description provided for @settingsLabel.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsLabel;

  /// No description provided for @primaryNavigationLabel.
  ///
  /// In es, this message translates to:
  /// **'Secciones principales'**
  String get primaryNavigationLabel;

  /// No description provided for @libraryHeading.
  ///
  /// In es, this message translates to:
  /// **'Tu biblioteca de audio'**
  String get libraryHeading;

  /// No description provided for @libraryDescription.
  ///
  /// In es, this message translates to:
  /// **'Un espacio para organizar el audio que quieras editar.'**
  String get libraryDescription;

  /// No description provided for @importTitle.
  ///
  /// In es, this message translates to:
  /// **'Importación de audio'**
  String get importTitle;

  /// No description provided for @importDescription.
  ///
  /// In es, this message translates to:
  /// **'El selector de archivos y la reproducción llegarán en la siguiente fase.'**
  String get importDescription;

  /// No description provided for @workflowHeading.
  ///
  /// In es, this message translates to:
  /// **'Espacios de trabajo'**
  String get workflowHeading;

  /// No description provided for @editorTitle.
  ///
  /// In es, this message translates to:
  /// **'Editor de audio'**
  String get editorTitle;

  /// No description provided for @editorLinkDescription.
  ///
  /// In es, this message translates to:
  /// **'Abre la sección de edición'**
  String get editorLinkDescription;

  /// No description provided for @editorEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'El editor aún no está disponible'**
  String get editorEmptyTitle;

  /// No description provided for @editorEmptyDescription.
  ///
  /// In es, this message translates to:
  /// **'La forma de onda y la selección de intervalos se incorporarán cuando esté lista la importación.'**
  String get editorEmptyDescription;

  /// No description provided for @exportTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportación'**
  String get exportTitle;

  /// No description provided for @exportLinkDescription.
  ///
  /// In es, this message translates to:
  /// **'Abre la sección de exportación'**
  String get exportLinkDescription;

  /// No description provided for @exportEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'La exportación aún no está disponible'**
  String get exportEmptyTitle;

  /// No description provided for @exportEmptyDescription.
  ///
  /// In es, this message translates to:
  /// **'Aquí podrás configurar y guardar un recorte cuando se incorpore la exportación.'**
  String get exportEmptyDescription;

  /// No description provided for @projectsHeading.
  ///
  /// In es, this message translates to:
  /// **'Proyectos recientes'**
  String get projectsHeading;

  /// No description provided for @projectsEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay proyectos'**
  String get projectsEmptyTitle;

  /// No description provided for @projectsEmptyDescription.
  ///
  /// In es, this message translates to:
  /// **'El historial estará disponible cuando se incorpore el guardado de proyectos.'**
  String get projectsEmptyDescription;

  /// No description provided for @settingsHeading.
  ///
  /// In es, this message translates to:
  /// **'Preferencias y aplicación'**
  String get settingsHeading;

  /// No description provided for @languageTitle.
  ///
  /// In es, this message translates to:
  /// **'Idioma de la interfaz'**
  String get languageTitle;

  /// No description provided for @languageDescription.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get languageDescription;

  /// No description provided for @offlineTitle.
  ///
  /// In es, this message translates to:
  /// **'Procesamiento local'**
  String get offlineTitle;

  /// No description provided for @offlineDescription.
  ///
  /// In es, this message translates to:
  /// **'SpinCut Studio está diseñado para funcionar sin cuenta ni conexión.'**
  String get offlineDescription;

  /// No description provided for @aboutHeading.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get aboutHeading;

  /// No description provided for @publisherName.
  ///
  /// In es, this message translates to:
  /// **'ChinLabs Group'**
  String get publisherName;

  /// No description provided for @licensesTitle.
  ///
  /// In es, this message translates to:
  /// **'Licencias de código abierto'**
  String get licensesTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
