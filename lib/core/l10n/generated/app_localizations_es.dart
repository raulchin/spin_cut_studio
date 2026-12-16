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
  String get libraryDescription => 'Editor y recortador de audio';

  @override
  String get importTitle => 'Importación de audio';

  @override
  String get importDescription =>
      'Elige un archivo disponible en este dispositivo para escucharlo.';

  @override
  String get importAudio => 'Importar audio';

  @override
  String get replaceAudio => 'Importar otra pista';

  @override
  String get importWorking => 'Preparando audio…';

  @override
  String get importPickerError => 'No se pudo abrir el selector de archivos.';

  @override
  String get importReadError =>
      'No se pudo leer el archivo. Comprueba que esté disponible en el dispositivo.';

  @override
  String get importSpaceError =>
      'No hay espacio suficiente para preparar esta pista.';

  @override
  String get importInvalidError =>
      'Este archivo no contiene audio válido o su formato no es compatible.';

  @override
  String get playbackError => 'No se pudo reproducir esta pista.';

  @override
  String get activeTrack => 'Pista activa';

  @override
  String get trackDetails => 'Detalles de la pista';

  @override
  String get removeAudio => 'Quitar pista';

  @override
  String get playAudio => 'Reproducir';

  @override
  String get pauseAudio => 'Pausar';

  @override
  String get playbackLoading => 'Cargando audio…';

  @override
  String get playbackCopy => 'Reproducción desde una copia temporal en WAV.';

  @override
  String get audioFormatLabel => 'Formato y códec';

  @override
  String get audioDurationLabel => 'Duración';

  @override
  String get audioChannelsLabel => 'Canales';

  @override
  String get audioSampleRateLabel => 'Frecuencia de muestreo';

  @override
  String audioSampleRateHz(String value) {
    return '$value Hz';
  }

  @override
  String get seekAudioLabel => 'Posición de reproducción';

  @override
  String get workflowHeading => 'Espacios de trabajo';

  @override
  String get editorTitle => 'Editor de audio';

  @override
  String get editorLinkDescription => 'Visualiza la onda y navega por la pista';

  @override
  String get editorEmptyTitle => 'Importa una pista para ver su onda';

  @override
  String get editorEmptyDescription =>
      'Elige un archivo de audio en Biblioteca para abrirlo en el editor.';

  @override
  String get waveformTitle => 'Forma de onda y línea de tiempo';

  @override
  String get waveformZoomIn => 'Acercar';

  @override
  String get waveformZoomOut => 'Alejar';

  @override
  String get waveformFit => 'Ajustar a la pista completa';

  @override
  String waveformZoomValue(String value) {
    return 'Zoom: $value';
  }

  @override
  String get waveformOverview => 'Minimapa de la pista';

  @override
  String waveformVisibleRange(String start, String end) {
    return 'Vista de $start a $end';
  }

  @override
  String get waveformLoading => 'Generando la forma de onda…';

  @override
  String get waveformError =>
      'No se pudo generar la forma de onda. Puedes seguir escuchando la pista o volver a abrir el editor para reintentar.';

  @override
  String get cutTitle => 'Selección del recorte';

  @override
  String get cutStart => 'Inicio';

  @override
  String get cutEnd => 'Fin';

  @override
  String get cutDuration => 'Duración del recorte';

  @override
  String cutTimes(String start, String end, String length) {
    return 'Inicio $start · Fin $end\nDuración $length';
  }

  @override
  String get cutStartMarker => 'Marcador de inicio';

  @override
  String get cutEndMarker => 'Marcador de fin';

  @override
  String get cutEditTimes => 'Editar tiempos';

  @override
  String get cutStartInput => 'Inicio (ms)';

  @override
  String get cutEndInput => 'Fin (ms)';

  @override
  String cutTimeLimit(int maximum) {
    return 'Tiempo dentro de la pista: 0–$maximum ms.';
  }

  @override
  String get cutInvalidRange =>
      'Introduce tiempos válidos. El inicio debe ser anterior al fin.';

  @override
  String get cutApply => 'Aplicar';

  @override
  String get cutLoop => 'Repetir selección en bucle';

  @override
  String get cutFailure =>
      'No se pudo preparar o reproducir el fragmento. Comprueba el espacio disponible o prueba una selección más corta.';

  @override
  String get cutListen => 'Recortar y escuchar';

  @override
  String get cutPreparing => 'Preparando el recorte…';

  @override
  String get cutCancel => 'Cancelar recorte';

  @override
  String get cutReady => 'Recorte WAV temporal listo';

  @override
  String get cutPause => 'Pausar fragmento';

  @override
  String get cutPlay => 'Reproducir fragmento';

  @override
  String get cutBack => 'Volver a la pista completa';

  @override
  String get editorMenu => 'Opciones del editor';

  @override
  String get editorFragment => 'Fragmento seleccionado';

  @override
  String get editorPreviewShort => 'Fragmento';

  @override
  String get editorPlaybackStart => 'Ir al inicio de la selección';

  @override
  String get editorPlaybackEnd => 'Ir al final de la selección';

  @override
  String get editorTrimTool => 'Recortar';

  @override
  String get editorSplitTool => 'Dividir';

  @override
  String get editorRemoveTool => 'Eliminar';

  @override
  String get editorFadeInTool => 'Fade In';

  @override
  String get editorFadeOutTool => 'Fade Out';

  @override
  String get editorNormalizeTool => 'Normalizar';

  @override
  String get editorTempoTool => 'BPM';

  @override
  String get editorMixTool => 'Mezclar';

  @override
  String get editorMoreTool => 'Más';

  @override
  String get editorMoreTools => 'Más herramientas';

  @override
  String get editorNoSegments => 'Divide la pista para ver sus segmentos aquí.';

  @override
  String get editorSegments => 'Segmentos';

  @override
  String get exportTitle => 'Exportación';

  @override
  String get exportScreenTitle => 'Exportar audio';

  @override
  String get exportLinkDescription =>
      'Convierte la pista completa a otro formato';

  @override
  String get exportEmptyTitle => 'Importa audio para exportar';

  @override
  String get exportEmptyDescription =>
      'Elige una pista en Biblioteca o envía una selección desde el Editor.';

  @override
  String get exportWholeTrack => 'Pista completa';

  @override
  String get exportSelectedRange => 'Recorte seleccionado';

  @override
  String get exportFormatsLoading => 'Consultando formatos disponibles…';

  @override
  String get exportFormatHelp => 'Elige el formato y la calidad del archivo.';

  @override
  String get exportAudioSettings => 'Canales y frecuencia';

  @override
  String get exportResultTitle => 'Archivo listo';

  @override
  String get exportPreviousResultTitle => 'Último archivo verificado';

  @override
  String get exportSelection => 'Exportar selección';

  @override
  String exportRange(String start, String end) {
    return 'Selección: $start → $end';
  }

  @override
  String get exportName => 'Nombre del archivo';

  @override
  String get exportInvalidName =>
      'Introduce un nombre válido y sin separadores de ruta.';

  @override
  String get exportFormat => 'Formato de salida';

  @override
  String get exportRate => 'Frecuencia de salida';

  @override
  String get exportQuality => 'Calidad';

  @override
  String exportChannelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canales',
      two: 'Estéreo (2)',
      one: 'Mono (1)',
    );
    return '$_temp0';
  }

  @override
  String exportBits(int value) {
    return '$value bits';
  }

  @override
  String exportBitrate(int value) {
    return '$value kb/s';
  }

  @override
  String exportFlacLevel(int value) {
    return 'Sin pérdida · compresión $value';
  }

  @override
  String exportVorbisLevel(int value) {
    return 'Nivel $value';
  }

  @override
  String get exportGenerate => 'Exportar';

  @override
  String get exportEncoding => 'Procesando audio…';

  @override
  String exportEncodingProgress(String value) {
    return 'Procesando audio: $value';
  }

  @override
  String get exportValidating => 'Verificando el archivo…';

  @override
  String get exportSaving => 'Guardando el archivo…';

  @override
  String get exportSharing => 'Abriendo el menú para compartir…';

  @override
  String get exportCancel => 'Cancelar exportación';

  @override
  String get exportCancelled => 'Exportación cancelada.';

  @override
  String get exportFormatsError =>
      'No se pudieron consultar los formatos disponibles. Vuelve a abrir Exportación para reintentar.';

  @override
  String get exportRenderError =>
      'No se pudo generar un archivo válido con estas opciones.';

  @override
  String get exportSpaceError =>
      'No hay espacio suficiente para completar la operación.';

  @override
  String get exportSaveError =>
      'No se pudo guardar el archivo. Prueba otra ubicación.';

  @override
  String get exportShareError => 'No se pudo abrir el menú para compartir.';

  @override
  String get exportReady =>
      'Archivo verificado y listo para guardar o compartir.';

  @override
  String get exportSave => 'Guardar';

  @override
  String get exportShare => 'Compartir';

  @override
  String get exportSaved => 'Archivo guardado.';

  @override
  String get projectsHeading => 'Proyectos recientes';

  @override
  String get projectsEmptyTitle => 'Todavía no hay proyectos';

  @override
  String get projectsEmptyDescription =>
      'Abre una pista en el Editor y pulsa Guardar proyecto para volver a trabajar en ella más adelante.';

  @override
  String get projectSave => 'Guardar proyecto';

  @override
  String get projectSaving => 'Guardando proyecto…';

  @override
  String get projectSaved => 'Proyecto guardado.';

  @override
  String get projectRefresh => 'Actualizar proyectos';

  @override
  String get projectDelete => 'Eliminar proyecto';

  @override
  String projectDeleteConfirmation(String name) {
    return '¿Eliminar «$name»? Se borrará su copia de trabajo. El archivo original y las exportaciones se conservarán.';
  }

  @override
  String projectsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudieron leer $count proyectos.',
      one: 'No se pudo leer 1 proyecto.',
    );
    return '$_temp0';
  }

  @override
  String get projectsReadError => 'No se pudo leer el historial de proyectos.';

  @override
  String get projectSourceMissing =>
      'No se encuentra el audio guardado de este proyecto.';

  @override
  String get projectOpenError => 'No se pudo abrir este proyecto.';

  @override
  String get projectSaveError => 'No se pudo guardar el proyecto.';

  @override
  String get projectDeleteError => 'No se pudo eliminar el proyecto.';

  @override
  String get projectSpaceError =>
      'No hay espacio suficiente para completar la operación.';

  @override
  String get advancedTitle => 'Herramientas avanzadas';

  @override
  String get editFadeIn => 'Fade de entrada';

  @override
  String get editFadeOut => 'Fade de salida';

  @override
  String get editSplit => 'Dividir en el cursor';

  @override
  String get editRemove => 'Eliminar selección';

  @override
  String get editNormalize => 'Normalizar pista';

  @override
  String get editUndo => 'Deshacer';

  @override
  String get editRedo => 'Rehacer';

  @override
  String get editTempo => 'Detectar BPM';

  @override
  String get editMix => 'Mezclar pistas';

  @override
  String get editProcessing => 'Procesando edición…';

  @override
  String get editCancel => 'Cancelar edición';

  @override
  String get editError =>
      'No se pudo aplicar la edición. Comprueba los límites y el archivo.';

  @override
  String get editReturnToTrack => 'Vuelve a la pista completa para editar.';

  @override
  String get editTempoUnknown =>
      'No se detectó un tempo fiable. Puedes ajustar la cuadrícula a mano.';

  @override
  String editTempoResult(int value) {
    return 'Tempo estimado: $value BPM';
  }

  @override
  String get beatGridTitle => 'Cuadrícula rítmica';

  @override
  String get beatAnalyze => 'Analizar pulsos';

  @override
  String get beatAnalyzing => 'Analizando pulsos…';

  @override
  String get beatCancelAnalysis => 'Cancelar análisis';

  @override
  String get beatAnalysisFailed =>
      'No se pudo analizar el audio. Puedes reintentar o ajustar la cuadrícula a mano.';

  @override
  String get beatSnapOn => 'Desactivar ajuste al pulso';

  @override
  String get beatSnapOff => 'Activar ajuste al pulso';

  @override
  String get beatShowGrid => 'Mostrar cuadrícula';

  @override
  String get beatResolution => 'Resolución del ajuste';

  @override
  String get beatManualBpm => 'BPM manual';

  @override
  String get beatOrigin => 'Origen de la cuadrícula (ms)';

  @override
  String get beatApplyManual => 'Aplicar cuadrícula manual';

  @override
  String get beatUseDetected => 'Volver a la detección';

  @override
  String get beatBpmError => 'Introduce un tempo entre 30 y 300 BPM.';

  @override
  String get beatOriginError =>
      'Introduce un tiempo en milisegundos dentro de la pista.';

  @override
  String beatCount(String value) {
    return '$value beats';
  }

  @override
  String get beatCountUnknown => '— beats';

  @override
  String get beatLoops => 'Crear bucle (beats)';

  @override
  String get beatLoopUnavailable =>
      'El bucle no cabe o la cuadrícula no es fiable en ese tramo. Prueba otro punto de inicio.';

  @override
  String editSegment(int value) {
    return 'Segmento $value';
  }

  @override
  String get mixDescription =>
      'Añade pistas, ajusta su entrada y nivel, y renderiza una mezcla estéreo.';

  @override
  String get mixAddTrack => 'Añadir pista';

  @override
  String get mixApply => 'Aplicar mezcla';

  @override
  String get mixOffset => 'Entrada (ms)';

  @override
  String get mixInvalidOffset => 'Introduce un tiempo entre 0 y 86 400 000 ms.';

  @override
  String mixGain(int value) {
    return 'Nivel: $value %';
  }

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

  @override
  String get privacyTitle => 'Privacidad';

  @override
  String get privacyDescription =>
      'SpinCut Studio procesa el audio en tu dispositivo. No requiere cuenta y no envía tus archivos, proyectos ni datos de uso a ChinLabs Group.\n\nLos archivos de trabajo se guardan en la caché y los proyectos permanecen en el almacenamiento privado hasta que los elimines o borres los datos de la app. Las exportaciones se guardan donde elijas; si usas un proveedor en la nube o compartes una exportación, ese destino gestiona su propia copia.';
}
