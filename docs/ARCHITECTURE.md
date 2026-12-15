# Arquitectura

## Fase 00: prueba de concepto

La prueba se ejecuta con `lib/phase00/main.dart`. Es una pantalla de laboratorio
que usa archivos temporales privados: no incorpora biblioteca, proyectos,
guardado de documentos ni la interfaz definitiva.

- `AudioCommands` aísla el transporte de FFmpeg/FFprobe; `FfmpegAudio` construye
  los argumentos y aplica la política de entrada local, recorte y validación.
  La prueba de escritorio usa los mismos argumentos y un transporte distinto.
- `AudioPreview` separa reproducción de procesamiento. `JustAudioPreview`
  configura el intervalo y el bucle en el reproductor nativo. Si no puede abrir
  el original o aplicar el intervalo, la pantalla prueba un WAV del recortador.
- El selector entrega un flujo de bytes. Se copia por bloques al espacio
  temporal de la prueba; el original queda intacto. FFprobe inspecciona la
  primera pista. Las listas de reproducción y los protocolos remotos quedan
  fuera de la política de entrada. En Android se observó que el selector
  ya crea su propio archivo en caché: la PoC mantiene una segunda copia bajo
  control de la aplicación. Para archivos grandes conviene reutilizar la
  copia del selector cuando se pueda garantizar su ciclo de vida.
- El intervalo es `[inicio, fin)`. La interfaz usa milisegundos y el adaptador
  redondea a índices de muestra de la pista. FFmpeg decodifica, aplica `atrim`
  por muestra, reconstruye el reloj y codifica. No se remuestrea ni cambia el
  número de canales en esta fase. La salida se publica después de inspeccionarla
  y decodificarla completamente; una cancelación o fallo limpia el directorio
  parcial.
- FFmpeg extrae un máximo de 60 segundos a PCM mono temporal. Un isolate lee el
  PCM por bloques y conserva mínimos y máximos cada 64 muestras; combina ocho
  bloques para la vista general. El pintor solo recorre los picos visibles. La
  caché está en memoria por pista. El resumen mono puede atenuar señales de
  canales en oposición de fase; para el editor se prefieren picos por canal.
  Los niveles profundos y la caché persistente requieren validar el acceso
  incremental durante la fase 03.

La combinación elegida para la PoC es **FFmpegKit Audio para procesamiento y
`just_audio` para escucha**. Véanse la evidencia por plataforma y las
condiciones de aceptación en [PROGRESS.md](PROGRESS.md).

## Fase 01: base de la aplicación

- `lib/main.dart` inicia `SpinCutApp` y registra los avisos de las fuentes.
  `lib/phase00/main.dart` conserva la PoC técnica y el contador de la plantilla
  se puede ejecutar con `lib/phase00/counter_demo.dart`.
- `lib/app/` configura Material 3 y mantiene la sección seleccionada en el
  estado local de `StudioShell`. Biblioteca, Proyectos y Ajustes se seleccionan
  desde una barra inferior o, a partir de 720 píxeles lógicos, una barra lateral
  desplazable. Editor y Exportación son rutas secundarias de Biblioteca;
  se vuelve a Biblioteca con la navegación de retroceso del sistema.
- `lib/core/theme/` reúne la paleta oscura y las dimensiones de diseño.
  `lib/core/widgets/` aporta la distribución adaptable de las páginas y su
  panel informativo. Inter se usa para la interfaz; Roboto Mono queda
  disponible para los indicadores temporales.
- `lib/core/l10n/app_es.arb` es el catálogo de textos; `l10n.yaml` configura
  `flutter gen-l10n`. Español es la única localización disponible y el idioma
  de reserva. Los archivos de `lib/core/l10n/generated/` se regeneran desde
  el catálogo, sin editarse a mano.
- `library`, `editor`, `export`, `projects` y `settings` tienen su propia
  capa de presentación. Los estados vacíos anuncian con claridad las
  funcionalidades pendientes.

## Fase 02: importación y reproducción

- `lib/audio_engine/` comparte el adaptador FFprobe/FFmpeg y el reproductor
  de la PoC. `TrackPlayer` expone posición, duración, estado, errores y
  búsqueda sin depender de `just_audio` en la presentación. Las rutas
  anteriores de la PoC siguen exportando sus contratos.
- `LocalLibraryImporter` usa el selector del sistema. Mueve la copia privada
  de Android solo cuando su ruta canónica confirma que pertenece al caché
  del selector; las demás entradas se copian al caché propio escribiendo
  un bloque antes de leer el siguiente. Nunca se mueve el documento del
  proveedor. En iOS el selector puede generar una copia adicional.
- FFprobe inspecciona la primera pista de audio y FFmpeg comprueba su
  decodificación inicial con un máximo de 250 ms de salida. Se valida la
  carga en el reproductor nativo. Si lo rechaza, se compone un WAV privado
  de 16 bits, mono o estéreo, limitado por WAV/RIFF. No se cambia el original
  ni se reemplazan sus metadatos en pantalla.
- `LibraryController`, propiedad de `StudioShell`, conserva una pista al
  navegar. Pausa la anterior al abrir el selector; si se cancela o falla la
  importación, conserva esa pista y su posición. La candidata se entrega
  solo después de cargar; al reemplazar, retirar o cerrar, se liberan el
  reproductor, la suscripción de errores y los temporales propios.
- `library/presentation` muestra los metadatos originales y el transporte
  sincronizado con `TrackPlayer`; la búsqueda usa la duración del reproductor.
  Los avances de posición no reconstruyen toda Biblioteca.

## Fase 03: forma de onda y línea de tiempo

- El Editor observa la pista activa de Biblioteca. Usa el archivo de origen
  del caché privado para conservar sus canales, incluso cuando el reproductor
  usa la copia WAV de compatibilidad. Ambos comparten el mismo transporte.
- `audio_engine/waveform` decodifica la primera pista de audio en una sola
  sesión FFmpeg, a PCM de 16 bits con su frecuencia y canales originales.
  El decodificador escribe segmentos nominales de 4 s; un isolate consume
  los segmentos cerrados, reduce los mínimos y máximos por canal y retira
  el PCM procesado.
- El caché guarda un nivel base de 64 muestras por canal y agrega cada
  cuatro picos para producir el nivel siguiente. La caché completa se publica
  de forma atómica dentro del directorio de la pista, se reutiliza al volver
  al Editor y se retira con la pista. Salir del Editor cancela la extracción
  que esté en curso y elimina sus archivos de trabajo.
- El Editor lee por rango un nivel acorde a la densidad de pantalla. La
  ventana está en marcos PCM y los tiempos de la regla, el cursor y la
  búsqueda se convierten usando la frecuencia de muestreo. El cursor tiene
  su propia área de repintado.

## Fase 04: selección y recorte

- `CutController` pertenece a la ruta del Editor. Conserva un `AudioRange`
  semiabierto `[inicio, fin)` que comparten los marcadores, el formulario y
  el recortador. Los tiempos se traducen a índices de muestra con la misma
  regla de redondeo que la PoC. La forma de onda completa puede acotar una
  duración sobreestimada por el contenedor.
- `FfmpegAudio` lee el origen privado y usa `atrim` por muestra y `asetpts`
  para producir un WAV PCM de 16 bits con la frecuencia y canales originales.
  Comprueba el límite de RIFF, la longitud en muestras, los metadatos y la
  decodificación antes de publicar el fragmento en caché privado.
- Un `FragmentPlayer` reproduce ese WAV en modo normal o bucle. Su reloj
  local se suma al inicio del intervalo para dibujar el cursor. El transporte
  de Biblioteca conserva su posición al pasar a esta escucha; no se le
  aplican límites de reproducción. El Editor mantiene un solo recorte
  preparado y lo limpia al generar otro intervalo o al salir de la ruta.

## Fase 05: exportación y conversión

- Desde el Editor se entrega a Exportación una copia del `AudioRange`; desde
  Biblioteca la conversión no aplica recorte. Ambos flujos leen el origen
  privado y no utilizan el WAV de escucha.
- `EncodingOptions` reúne los límites de cada codificador. El adaptador
  consulta codificadores y contenedores antes de ofrecerlos. FFmpeg aplica
  `atrim` antes del remuestreo, informa su tiempo de salida y luego verifica
  los metadatos y decodifica íntegramente el resultado. La comprobación de
  duración distingue PCM/FLAC del relleno de codificación con pérdida.
- `ExportController` pertenece a la ruta de Exportación. Serializa
  generación, guardado y uso compartido. Una salida cancelada nunca se
  publica; el último resultado válido puede volver a guardarse aunque un
  intento nuevo falle. Los parciales y el resultado privado se eliminan
  cuando pierden su propietario.
- `NativeExportDestination` guarda por flujo con el selector de documentos
  de Android. En iOS copia a `Documents/Exportaciones`, accesible desde
  Archivos, reservando un nombre exclusivo. `share_plus` abre el menú
  nativo con el archivo y su MIME; en Android el plugin gestiona una copia
  de transferencia en el caché de la aplicación.

## Fase 06: proyectos locales

- `ProjectStore` usa el directorio de soporte de la aplicación. Cada
  proyecto tiene una copia del audio original y un `project.json` con
  versión, nombre, selección, posición y fecha de actividad. Los tiempos
  se guardan en microsegundos y las rutas se resuelven desde el directorio
  actual de la aplicación.
- Un guardado nuevo se publica renombrando el directorio provisional
  después de copiar el audio y escribir los metadatos. Las actualizaciones
  reemplazan el JSON de forma atómica sin copiar audio. La lista distingue
  fuentes desaparecidas de metadatos ilegibles o de una versión desconocida.
- `ProjectsController` serializa el guardado, la reapertura y la eliminación.
  Restaurar usa el mismo importador local de Biblioteca, que prepara una
  copia de trabajo en caché y valida el audio. Biblioteca no sustituye la
  pista actual hasta que la nueva se haya cargado y posicionado. El Editor
  restaura el intervalo sin arrancar la reproducción.
- Se vuelve a guardar sobre el mismo proyecto cuando la pista activa
  procede de él, o si esa pista ya se guardó durante la sesión. Eliminar
  un proyecto confirmado retira su copia persistente, sin tocar el origen,
  las exportaciones del usuario ni una pista de trabajo que siga abierta.
