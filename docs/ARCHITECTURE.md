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
  capa de presentación. El punto de entrada principal no crea reproductores,
  servicios de almacenamiento ni sesiones de FFmpeg. Los estados vacíos
  anuncian con claridad las funcionalidades pendientes.
