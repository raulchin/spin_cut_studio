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
  /// **'Editor y recortador de audio'**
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

  /// No description provided for @activeTrack.
  ///
  /// In es, this message translates to:
  /// **'Pista activa'**
  String get activeTrack;

  /// No description provided for @trackDetails.
  ///
  /// In es, this message translates to:
  /// **'Detalles de la pista'**
  String get trackDetails;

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

  /// No description provided for @waveformFit.
  ///
  /// In es, this message translates to:
  /// **'Ajustar a la pista completa'**
  String get waveformFit;

  /// No description provided for @waveformZoomValue.
  ///
  /// In es, this message translates to:
  /// **'Zoom: {value}'**
  String waveformZoomValue(String value);

  /// No description provided for @waveformOverview.
  ///
  /// In es, this message translates to:
  /// **'Minimapa de la pista'**
  String get waveformOverview;

  /// No description provided for @waveformVisibleRange.
  ///
  /// In es, this message translates to:
  /// **'Vista de {start} a {end}'**
  String waveformVisibleRange(String start, String end);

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

  /// No description provided for @cutStart.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get cutStart;

  /// No description provided for @cutEnd.
  ///
  /// In es, this message translates to:
  /// **'Fin'**
  String get cutEnd;

  /// No description provided for @cutDuration.
  ///
  /// In es, this message translates to:
  /// **'Duración del recorte'**
  String get cutDuration;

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

  /// No description provided for @editorMenu.
  ///
  /// In es, this message translates to:
  /// **'Opciones del editor'**
  String get editorMenu;

  /// No description provided for @editorFragment.
  ///
  /// In es, this message translates to:
  /// **'Fragmento seleccionado'**
  String get editorFragment;

  /// No description provided for @editorPreviewShort.
  ///
  /// In es, this message translates to:
  /// **'Fragmento'**
  String get editorPreviewShort;

  /// No description provided for @editorPlaybackStart.
  ///
  /// In es, this message translates to:
  /// **'Ir al inicio de la selección'**
  String get editorPlaybackStart;

  /// No description provided for @editorPlaybackEnd.
  ///
  /// In es, this message translates to:
  /// **'Ir al final de la selección'**
  String get editorPlaybackEnd;

  /// No description provided for @editorTrimTool.
  ///
  /// In es, this message translates to:
  /// **'Recortar'**
  String get editorTrimTool;

  /// No description provided for @editorSplitTool.
  ///
  /// In es, this message translates to:
  /// **'Dividir'**
  String get editorSplitTool;

  /// No description provided for @editorRemoveTool.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get editorRemoveTool;

  /// No description provided for @editorFadeInTool.
  ///
  /// In es, this message translates to:
  /// **'Fade In'**
  String get editorFadeInTool;

  /// No description provided for @editorFadeOutTool.
  ///
  /// In es, this message translates to:
  /// **'Fade Out'**
  String get editorFadeOutTool;

  /// No description provided for @editorNormalizeTool.
  ///
  /// In es, this message translates to:
  /// **'Normalizar'**
  String get editorNormalizeTool;

  /// No description provided for @editorTempoTool.
  ///
  /// In es, this message translates to:
  /// **'BPM'**
  String get editorTempoTool;

  /// No description provided for @editorMixTool.
  ///
  /// In es, this message translates to:
  /// **'Mezclar'**
  String get editorMixTool;

  /// No description provided for @editorMoreTool.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get editorMoreTool;

  /// No description provided for @editorMoreTools.
  ///
  /// In es, this message translates to:
  /// **'Más herramientas'**
  String get editorMoreTools;

  /// No description provided for @editorNoSegments.
  ///
  /// In es, this message translates to:
  /// **'Divide la pista para ver sus segmentos aquí.'**
  String get editorNoSegments;

  /// No description provided for @editorSegments.
  ///
  /// In es, this message translates to:
  /// **'Segmentos'**
  String get editorSegments;

  /// No description provided for @exportTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportación'**
  String get exportTitle;

  /// No description provided for @exportScreenTitle.
  ///
  /// In es, this message translates to:
  /// **'Exportar audio'**
  String get exportScreenTitle;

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

  /// No description provided for @exportSelectedRange.
  ///
  /// In es, this message translates to:
  /// **'Recorte seleccionado'**
  String get exportSelectedRange;

  /// No description provided for @exportFormatsLoading.
  ///
  /// In es, this message translates to:
  /// **'Consultando formatos disponibles…'**
  String get exportFormatsLoading;

  /// No description provided for @exportFormatHelp.
  ///
  /// In es, this message translates to:
  /// **'Elige el formato y la calidad del archivo.'**
  String get exportFormatHelp;

  /// No description provided for @exportAudioSettings.
  ///
  /// In es, this message translates to:
  /// **'Canales y frecuencia'**
  String get exportAudioSettings;

  /// No description provided for @exportResultTitle.
  ///
  /// In es, this message translates to:
  /// **'Archivo listo'**
  String get exportResultTitle;

  /// No description provided for @exportPreviousResultTitle.
  ///
  /// In es, this message translates to:
  /// **'Último archivo verificado'**
  String get exportPreviousResultTitle;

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
  /// **'Exportar'**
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

  /// No description provided for @advancedTitle.
  ///
  /// In es, this message translates to:
  /// **'Herramientas avanzadas'**
  String get advancedTitle;

  /// No description provided for @editFadeIn.
  ///
  /// In es, this message translates to:
  /// **'Fade de entrada'**
  String get editFadeIn;

  /// No description provided for @editFadeOut.
  ///
  /// In es, this message translates to:
  /// **'Fade de salida'**
  String get editFadeOut;

  /// No description provided for @editSplit.
  ///
  /// In es, this message translates to:
  /// **'Dividir en el cursor'**
  String get editSplit;

  /// No description provided for @editRemove.
  ///
  /// In es, this message translates to:
  /// **'Eliminar selección'**
  String get editRemove;

  /// No description provided for @editNormalize.
  ///
  /// In es, this message translates to:
  /// **'Normalizar pista'**
  String get editNormalize;

  /// No description provided for @editUndo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get editUndo;

  /// No description provided for @editRedo.
  ///
  /// In es, this message translates to:
  /// **'Rehacer'**
  String get editRedo;

  /// No description provided for @editTempo.
  ///
  /// In es, this message translates to:
  /// **'Detectar BPM'**
  String get editTempo;

  /// No description provided for @editMix.
  ///
  /// In es, this message translates to:
  /// **'Mezclar pistas'**
  String get editMix;

  /// No description provided for @editProcessing.
  ///
  /// In es, this message translates to:
  /// **'Procesando edición…'**
  String get editProcessing;

  /// No description provided for @editCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar edición'**
  String get editCancel;

  /// No description provided for @editError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo aplicar la edición. Comprueba los límites y el archivo.'**
  String get editError;

  /// No description provided for @editReturnToTrack.
  ///
  /// In es, this message translates to:
  /// **'Vuelve a la pista completa para editar.'**
  String get editReturnToTrack;

  /// No description provided for @editTempoUnknown.
  ///
  /// In es, this message translates to:
  /// **'No se detectó un tempo fiable. Puedes ajustar la cuadrícula a mano.'**
  String get editTempoUnknown;

  /// No description provided for @editTempoResult.
  ///
  /// In es, this message translates to:
  /// **'Tempo estimado: {value} BPM'**
  String editTempoResult(int value);

  /// No description provided for @beatGridTitle.
  ///
  /// In es, this message translates to:
  /// **'Cuadrícula rítmica'**
  String get beatGridTitle;

  /// No description provided for @beatAnalyze.
  ///
  /// In es, this message translates to:
  /// **'Analizar pulsos'**
  String get beatAnalyze;

  /// No description provided for @beatAnalyzing.
  ///
  /// In es, this message translates to:
  /// **'Analizando pulsos…'**
  String get beatAnalyzing;

  /// No description provided for @beatCancelAnalysis.
  ///
  /// In es, this message translates to:
  /// **'Cancelar análisis'**
  String get beatCancelAnalysis;

  /// No description provided for @beatAnalysisFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo analizar el audio. Puedes reintentar o ajustar la cuadrícula a mano.'**
  String get beatAnalysisFailed;

  /// No description provided for @beatSnapOn.
  ///
  /// In es, this message translates to:
  /// **'Desactivar ajuste al pulso'**
  String get beatSnapOn;

  /// No description provided for @beatSnapOff.
  ///
  /// In es, this message translates to:
  /// **'Activar ajuste al pulso'**
  String get beatSnapOff;

  /// No description provided for @beatShowGrid.
  ///
  /// In es, this message translates to:
  /// **'Mostrar cuadrícula'**
  String get beatShowGrid;

  /// No description provided for @beatResolution.
  ///
  /// In es, this message translates to:
  /// **'Resolución del ajuste'**
  String get beatResolution;

  /// No description provided for @beatManualBpm.
  ///
  /// In es, this message translates to:
  /// **'BPM manual'**
  String get beatManualBpm;

  /// No description provided for @beatOrigin.
  ///
  /// In es, this message translates to:
  /// **'Origen de la cuadrícula (ms)'**
  String get beatOrigin;

  /// No description provided for @beatApplyManual.
  ///
  /// In es, this message translates to:
  /// **'Aplicar cuadrícula manual'**
  String get beatApplyManual;

  /// No description provided for @beatUseDetected.
  ///
  /// In es, this message translates to:
  /// **'Volver a la detección'**
  String get beatUseDetected;

  /// No description provided for @beatBpmError.
  ///
  /// In es, this message translates to:
  /// **'Introduce un tempo entre 30 y 300 BPM.'**
  String get beatBpmError;

  /// No description provided for @beatOriginError.
  ///
  /// In es, this message translates to:
  /// **'Introduce un tiempo en milisegundos dentro de la pista.'**
  String get beatOriginError;

  /// No description provided for @beatCount.
  ///
  /// In es, this message translates to:
  /// **'{value} beats'**
  String beatCount(String value);

  /// No description provided for @beatCountUnknown.
  ///
  /// In es, this message translates to:
  /// **'— beats'**
  String get beatCountUnknown;

  /// No description provided for @beatLoops.
  ///
  /// In es, this message translates to:
  /// **'Crear bucle (beats)'**
  String get beatLoops;

  /// No description provided for @beatLoopUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El bucle no cabe o la cuadrícula no es fiable en ese tramo. Prueba otro punto de inicio.'**
  String get beatLoopUnavailable;

  /// No description provided for @editSegment.
  ///
  /// In es, this message translates to:
  /// **'Segmento {value}'**
  String editSegment(int value);

  /// No description provided for @mixDescription.
  ///
  /// In es, this message translates to:
  /// **'Añade pistas, ajusta su entrada y nivel, y renderiza una mezcla estéreo.'**
  String get mixDescription;

  /// No description provided for @mixAddTrack.
  ///
  /// In es, this message translates to:
  /// **'Añadir pista'**
  String get mixAddTrack;

  /// No description provided for @mixApply.
  ///
  /// In es, this message translates to:
  /// **'Aplicar mezcla'**
  String get mixApply;

  /// No description provided for @mixOffset.
  ///
  /// In es, this message translates to:
  /// **'Entrada (ms)'**
  String get mixOffset;

  /// No description provided for @mixInvalidOffset.
  ///
  /// In es, this message translates to:
  /// **'Introduce un tiempo entre 0 y 86 400 000 ms.'**
  String get mixInvalidOffset;

  /// No description provided for @mixGain.
  ///
  /// In es, this message translates to:
  /// **'Nivel: {value} %'**
  String mixGain(int value);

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

  /// No description provided for @privacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Privacidad'**
  String get privacyTitle;

  /// No description provided for @privacyDescription.
  ///
  /// In es, this message translates to:
  /// **'SpinCut Studio procesa el audio en tu dispositivo. No requiere cuenta y no envía tus archivos, proyectos ni datos de uso a ChinLabs Group.\n\nLos archivos de trabajo se guardan en la caché y los proyectos permanecen en el almacenamiento privado hasta que los elimines o borres los datos de la app. Las exportaciones se guardan donde elijas; si usas un proveedor en la nube o compartes una exportación, ese destino gestiona su propia copia.'**
  String get privacyDescription;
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
