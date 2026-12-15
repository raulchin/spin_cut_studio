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
  /// **'Elige un archivo disponible en este dispositivo para escucharlo.'**
  String get importDescription;

  /// No description provided for @importAudio.
  ///
  /// In es, this message translates to:
  /// **'Importar audio'**
  String get importAudio;

  /// No description provided for @replaceAudio.
  ///
  /// In es, this message translates to:
  /// **'Importar otra pista'**
  String get replaceAudio;

  /// No description provided for @importWorking.
  ///
  /// In es, this message translates to:
  /// **'Preparando audio…'**
  String get importWorking;

  /// No description provided for @importPickerError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el selector de archivos.'**
  String get importPickerError;

  /// No description provided for @importReadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el archivo. Comprueba que esté disponible en el dispositivo.'**
  String get importReadError;

  /// No description provided for @importSpaceError.
  ///
  /// In es, this message translates to:
  /// **'No hay espacio suficiente para preparar esta pista.'**
  String get importSpaceError;

  /// No description provided for @importInvalidError.
  ///
  /// In es, this message translates to:
  /// **'Este archivo no contiene audio válido o su formato no es compatible.'**
  String get importInvalidError;

  /// No description provided for @playbackError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reproducir esta pista.'**
  String get playbackError;

  /// No description provided for @removeAudio.
  ///
  /// In es, this message translates to:
  /// **'Quitar pista'**
  String get removeAudio;

  /// No description provided for @playAudio.
  ///
  /// In es, this message translates to:
  /// **'Reproducir'**
  String get playAudio;

  /// No description provided for @pauseAudio.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get pauseAudio;

  /// No description provided for @playbackLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando audio…'**
  String get playbackLoading;

  /// No description provided for @playbackCopy.
  ///
  /// In es, this message translates to:
  /// **'Reproducción desde una copia temporal en WAV.'**
  String get playbackCopy;

  /// No description provided for @audioFormatLabel.
  ///
  /// In es, this message translates to:
  /// **'Formato y códec'**
  String get audioFormatLabel;

  /// No description provided for @audioDurationLabel.
  ///
  /// In es, this message translates to:
  /// **'Duración'**
  String get audioDurationLabel;

  /// No description provided for @audioChannelsLabel.
  ///
  /// In es, this message translates to:
  /// **'Canales'**
  String get audioChannelsLabel;

  /// No description provided for @audioSampleRateLabel.
  ///
  /// In es, this message translates to:
  /// **'Frecuencia de muestreo'**
  String get audioSampleRateLabel;

  /// No description provided for @audioSampleRateHz.
  ///
  /// In es, this message translates to:
  /// **'{value} Hz'**
  String audioSampleRateHz(String value);

  /// No description provided for @seekAudioLabel.
  ///
  /// In es, this message translates to:
  /// **'Posición de reproducción'**
  String get seekAudioLabel;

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
  /// **'Visualiza la onda y navega por la pista'**
  String get editorLinkDescription;

  /// No description provided for @editorEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Importa una pista para ver su onda'**
  String get editorEmptyTitle;

  /// No description provided for @editorEmptyDescription.
  ///
  /// In es, this message translates to:
  /// **'Elige un archivo de audio en Biblioteca para abrirlo en el editor.'**
  String get editorEmptyDescription;

  /// No description provided for @waveformTitle.
  ///
  /// In es, this message translates to:
  /// **'Forma de onda y línea de tiempo'**
  String get waveformTitle;

  /// No description provided for @waveformZoomIn.
  ///
  /// In es, this message translates to:
  /// **'Acercar'**
  String get waveformZoomIn;

  /// No description provided for @waveformZoomOut.
  ///
  /// In es, this message translates to:
  /// **'Alejar'**
  String get waveformZoomOut;

  /// No description provided for @waveformLoading.
  ///
  /// In es, this message translates to:
  /// **'Generando la forma de onda…'**
  String get waveformLoading;

  /// No description provided for @waveformError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo generar la forma de onda. Puedes seguir escuchando la pista o volver a abrir el editor para reintentar.'**
  String get waveformError;

  /// No description provided for @cutTitle.
  ///
  /// In es, this message translates to:
  /// **'Selección del recorte'**
  String get cutTitle;

  /// No description provided for @cutTimes.
  ///
  /// In es, this message translates to:
  /// **'Inicio {start} · Fin {end}\nDuración {length}'**
  String cutTimes(String start, String end, String length);

  /// No description provided for @cutStartMarker.
  ///
  /// In es, this message translates to:
  /// **'Marcador de inicio'**
  String get cutStartMarker;

  /// No description provided for @cutEndMarker.
  ///
  /// In es, this message translates to:
  /// **'Marcador de fin'**
  String get cutEndMarker;

  /// No description provided for @cutEditTimes.
  ///
  /// In es, this message translates to:
  /// **'Editar tiempos'**
  String get cutEditTimes;

  /// No description provided for @cutStartInput.
  ///
  /// In es, this message translates to:
  /// **'Inicio (ms)'**
  String get cutStartInput;

  /// No description provided for @cutEndInput.
  ///
  /// In es, this message translates to:
  /// **'Fin (ms)'**
  String get cutEndInput;

  /// No description provided for @cutTimeLimit.
  ///
  /// In es, this message translates to:
  /// **'Tiempo dentro de la pista: 0–{maximum} ms.'**
  String cutTimeLimit(int maximum);

  /// No description provided for @cutInvalidRange.
  ///
  /// In es, this message translates to:
  /// **'Introduce tiempos válidos. El inicio debe ser anterior al fin.'**
  String get cutInvalidRange;

  /// No description provided for @cutApply.
  ///
  /// In es, this message translates to:
  /// **'Aplicar'**
  String get cutApply;

  /// No description provided for @cutLoop.
  ///
  /// In es, this message translates to:
  /// **'Repetir selección en bucle'**
  String get cutLoop;

  /// No description provided for @cutFailure.
  ///
  /// In es, this message translates to:
  /// **'No se pudo preparar o reproducir el fragmento. Comprueba el espacio disponible o prueba una selección más corta.'**
  String get cutFailure;

  /// No description provided for @cutListen.
  ///
  /// In es, this message translates to:
  /// **'Recortar y escuchar'**
  String get cutListen;

  /// No description provided for @cutPreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando el recorte…'**
  String get cutPreparing;

  /// No description provided for @cutCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar recorte'**
  String get cutCancel;

  /// No description provided for @cutReady.
  ///
  /// In es, this message translates to:
  /// **'Recorte WAV temporal listo'**
  String get cutReady;

  /// No description provided for @cutPause.
  ///
  /// In es, this message translates to:
  /// **'Pausar fragmento'**
  String get cutPause;

  /// No description provided for @cutPlay.
  ///
  /// In es, this message translates to:
  /// **'Reproducir fragmento'**
  String get cutPlay;

  /// No description provided for @cutBack.
  ///
  /// In es, this message translates to:
  /// **'Volver a la pista completa'**
  String get cutBack;

  /// No description provided for @exportTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportación'**
  String get exportTitle;

  /// No description provided for @exportLinkDescription.
  ///
  /// In es, this message translates to:
  /// **'Convierte la pista completa a otro formato'**
  String get exportLinkDescription;

  /// No description provided for @exportEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Importa audio para exportar'**
  String get exportEmptyTitle;

  /// No description provided for @exportEmptyDescription.
  ///
  /// In es, this message translates to:
  /// **'Elige una pista en Biblioteca o envía una selección desde el Editor.'**
  String get exportEmptyDescription;

  /// No description provided for @exportWholeTrack.
  ///
  /// In es, this message translates to:
  /// **'Pista completa'**
  String get exportWholeTrack;

  /// No description provided for @exportSelection.
  ///
  /// In es, this message translates to:
  /// **'Exportar selección'**
  String get exportSelection;

  /// No description provided for @exportRange.
  ///
  /// In es, this message translates to:
  /// **'Selección: {start} → {end}'**
  String exportRange(String start, String end);

  /// No description provided for @exportName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del archivo'**
  String get exportName;

  /// No description provided for @exportInvalidName.
  ///
  /// In es, this message translates to:
  /// **'Introduce un nombre válido y sin separadores de ruta.'**
  String get exportInvalidName;

  /// No description provided for @exportFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de salida'**
  String get exportFormat;

  /// No description provided for @exportRate.
  ///
  /// In es, this message translates to:
  /// **'Frecuencia de salida'**
  String get exportRate;

  /// No description provided for @exportQuality.
  ///
  /// In es, this message translates to:
  /// **'Calidad'**
  String get exportQuality;

  /// No description provided for @exportChannelCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Mono (1)} =2{Estéreo (2)} other{{count} canales}}'**
  String exportChannelCount(int count);

  /// No description provided for @exportBits.
  ///
  /// In es, this message translates to:
  /// **'{value} bits'**
  String exportBits(int value);

  /// No description provided for @exportBitrate.
  ///
  /// In es, this message translates to:
  /// **'{value} kb/s'**
  String exportBitrate(int value);

  /// No description provided for @exportFlacLevel.
  ///
  /// In es, this message translates to:
  /// **'Sin pérdida · compresión {value}'**
  String exportFlacLevel(int value);

  /// No description provided for @exportVorbisLevel.
  ///
  /// In es, this message translates to:
  /// **'Nivel {value}'**
  String exportVorbisLevel(int value);

  /// No description provided for @exportGenerate.
  ///
  /// In es, this message translates to:
  /// **'Generar archivo'**
  String get exportGenerate;

  /// No description provided for @exportEncoding.
  ///
  /// In es, this message translates to:
  /// **'Procesando audio…'**
  String get exportEncoding;

  /// No description provided for @exportEncodingProgress.
  ///
  /// In es, this message translates to:
  /// **'Procesando audio: {value}'**
  String exportEncodingProgress(String value);

  /// No description provided for @exportValidating.
  ///
  /// In es, this message translates to:
  /// **'Verificando el archivo…'**
  String get exportValidating;

  /// No description provided for @exportSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando el archivo…'**
  String get exportSaving;

  /// No description provided for @exportSharing.
  ///
  /// In es, this message translates to:
  /// **'Abriendo el menú para compartir…'**
  String get exportSharing;

  /// No description provided for @exportCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar exportación'**
  String get exportCancel;

  /// No description provided for @exportCancelled.
  ///
  /// In es, this message translates to:
  /// **'Exportación cancelada.'**
  String get exportCancelled;

  /// No description provided for @exportFormatsError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron consultar los formatos disponibles. Vuelve a abrir Exportación para reintentar.'**
  String get exportFormatsError;

  /// No description provided for @exportRenderError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo generar un archivo válido con estas opciones.'**
  String get exportRenderError;

  /// No description provided for @exportSpaceError.
  ///
  /// In es, this message translates to:
  /// **'No hay espacio suficiente para completar la operación.'**
  String get exportSpaceError;

  /// No description provided for @exportSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el archivo. Prueba otra ubicación.'**
  String get exportSaveError;

  /// No description provided for @exportShareError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el menú para compartir.'**
  String get exportShareError;

  /// No description provided for @exportReady.
  ///
  /// In es, this message translates to:
  /// **'Archivo verificado y listo para guardar o compartir.'**
  String get exportReady;

  /// No description provided for @exportSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get exportSave;

  /// No description provided for @exportShare.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get exportShare;

  /// No description provided for @exportSaved.
  ///
  /// In es, this message translates to:
  /// **'Archivo guardado.'**
  String get exportSaved;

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
  /// **'Abre una pista en el Editor y pulsa Guardar proyecto para volver a trabajar en ella más adelante.'**
  String get projectsEmptyDescription;

  /// No description provided for @projectSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar proyecto'**
  String get projectSave;

  /// No description provided for @projectSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando proyecto…'**
  String get projectSaving;

  /// No description provided for @projectSaved.
  ///
  /// In es, this message translates to:
  /// **'Proyecto guardado.'**
  String get projectSaved;

  /// No description provided for @projectRefresh.
  ///
  /// In es, this message translates to:
  /// **'Actualizar proyectos'**
  String get projectRefresh;

  /// No description provided for @projectDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar proyecto'**
  String get projectDelete;

  /// No description provided for @projectDeleteConfirmation.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar «{name}»? Se borrará su copia de trabajo. El archivo original y las exportaciones se conservarán.'**
  String projectDeleteConfirmation(String name);

  /// No description provided for @projectsUnreadable.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{No se pudo leer 1 proyecto.} other{No se pudieron leer {count} proyectos.}}'**
  String projectsUnreadable(int count);

  /// No description provided for @projectsReadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el historial de proyectos.'**
  String get projectsReadError;

  /// No description provided for @projectSourceMissing.
  ///
  /// In es, this message translates to:
  /// **'No se encuentra el audio guardado de este proyecto.'**
  String get projectSourceMissing;

  /// No description provided for @projectOpenError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir este proyecto.'**
  String get projectOpenError;

  /// No description provided for @projectSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el proyecto.'**
  String get projectSaveError;

  /// No description provided for @projectDeleteError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo eliminar el proyecto.'**
  String get projectDeleteError;

  /// No description provided for @projectSpaceError.
  ///
  /// In es, this message translates to:
  /// **'No hay espacio suficiente para completar la operación.'**
  String get projectSpaceError;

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
