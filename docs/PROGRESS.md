# SpinCut Studio — Progreso

## Fase 06: persistencia e historial de proyectos

- **Guardar proyecto** guarda una copia privada del audio de origen,
  junto con la selección y la posición de la pista completa. Guardar de
  nuevo desde la misma pista actualiza el proyecto; no duplica el audio.
- **Proyectos recientes** ordena por último guardado o reapertura. Un
  proyecto vuelve al Editor en pausa con sus límites y posición. La forma
  de onda se reconstruye en el caché de trabajo. Se puede eliminar el
  proyecto con confirmación sin borrar el original ni las exportaciones.
- Metadatos JSON versión 1 y audio están en el directorio de soporte de
  la aplicación, sin rutas absolutas en el manifiesto, dependencias nuevas
  ni permisos adicionales. El guardado publica la copia al final y una
  reapertura fallida conserva la pista de trabajo anterior.
- La copia persistente ocupa espacio adicional; al reabrirla se prepara
  otra copia de trabajo temporal. Los datos ilegibles o de otra versión
  se señalan y se conservan. Un cierre forzado durante una escritura
  puede dejar un borrador oculto sin publicar. El guardado es explícito;
  zoom, bucle y opciones de exportación no se restauran. Queda pendiente
  comprobar el flujo en iPhone y el comportamiento con grabaciones
  grandes en equipos físicos.

Para probar: `flutter run`, importar audio, abrir el Editor, ajustar la
selección y pulsar **Guardar proyecto**. Cerrar y volver a abrir la app,
ir a **Proyectos** y tocar la entrada. La fase 07 no se ha iniciado.

### Comprobaciones de fase 06

- `dart format .`: completado. `flutter analyze`: sin incidencias.
- `flutter test`: **26 pruebas aprobadas**, con FFmpeg de escritorio
  habilitado. Las nuevas pruebas cubren reapertura, orden por fecha,
  reemplazo de metadatos, eliminación, limpieza de un guardado fallido y
  detección de fuentes ausentes y manifiestos no compatibles.
- `flutter test integration_test/phase06_test.dart -d emulator-5554`:
  **1 prueba aprobada** en Android 14 x86_64, en modo avión. Tras
  reconstruir la aplicación y vaciar el caché de prueba, se recuperaron
  la selección `1237–4863 ms` y la posición `2750 ms` en pausa. Se actualizó
  el mismo proyecto y se eliminó con confirmación; el WAV original quedó
  idéntico byte a byte.
- `flutter build apk --debug --no-pub --target-platform android-x64` compiló
  el APK de la aplicación. En ese APK, en modo avión, se importó un WAV
  desde Descargas, se guardó como proyecto, se detuvo el proceso y se reabrió
  desde Proyectos. Se confirmó la eliminación y se comprobó que el SHA-256
  del archivo de Descargas permanecía intacto.

## Fase 05: exportación y conversión

- **Exportar selección** en el Editor conserva los límites de la selección;
  **Biblioteca → Exportación** convierte la pista completa. El nombre,
  canales, frecuencia y calidad se pueden ajustar antes de generar.
- Ofrece MP3, WAV, AAC/M4A y FLAC según las capacidades del binario. Añade
  OGG/Vorbis y Opus si FFmpeg comunica que dispone de sus codificadores y del
  contenedor Ogg. WAV permite 16 o 24 bits; los valores de frecuencia y
  calidad se acotan por formato.
- La codificación indica progreso con el tiempo de salida de FFmpeg.
  La verificación posterior decodifica el archivo completo y comprueba sus
  metadatos. Las operaciones informan de cancelación, fallo de escritura
  y falta de espacio cuando puede identificarse. Cancelar o salir durante
  el renderizado elimina el parcial.
- En Android se guarda con el selector de documentos, por bloques. En iOS
  se guarda en la carpeta local `SpinCut Studio/Exportaciones` de Archivos:
  `file_picker` 13.6.3 no implementa guardado por flujo en iOS. Se evita
  sobrescribir archivos existentes. `share_plus` **13.3.1** (BSD-3-Clause)
  permite compartir mediante el menú del sistema, con anclaje en iPad.
  La versión se comprobó contra Flutter, iOS, AGP, Gradle y Kotlin del
  proyecto antes de incorporarla. No se añadieron permisos.
- Los códecs con pérdida pueden introducir relleno. Un recorte tardío
  decodifica desde el principio y una salida WAV sigue limitada por RIFF.
  El guardado requiere espacio adicional en el destino y el menú de
  compartir puede requerir otra copia en caché. La compilación y el flujo
  nativo de iOS quedan pendientes de validación en macOS/iPhone.

Para probar: `flutter run`, importar audio, abrir **Exportación** desde
Biblioteca o **Exportar selección** desde el Editor. Elegir las opciones,
pulsar **Generar archivo** y luego **Guardar** o **Compartir**. Los proyectos
locales se documentan en la fase 06.

### Comprobaciones de fase 05

- `dart format .`: completado. `flutter analyze`: sin incidencias.
- `flutter test`: **23 pruebas aprobadas** con FFmpeg de escritorio
  habilitado. Las nuevas pruebas cubren detección de codificadores, opciones
  incompatibles, progreso, guardado y uso compartido mediante un adaptador de
  pruebas, limpieza al cancelar y un `ENOSPC` simulado.
- `flutter test integration_test/phase05_test.dart -d emulator-5554`:
  **2 pruebas aprobadas** en Android 14 x86_64, en modo avión. Se generaron y
  decodificaron MP3, WAV PCM de 24 bits, AAC/M4A, FLAC, OGG/Vorbis y Opus.
  Los seis emitieron datos de progreso y conservaron el canal mono solicitado
  y la frecuencia elegida (44,1 kHz, o 48 kHz para Opus).
- Se exportó desde el Editor el intervalo `[1237,4863)` ms con el nombre
  indicado. La salida WAV conservó **174 048 muestras por canal**, idénticas
  al fragmento del WAV original de 48 kHz; el archivo de entrada quedó
  intacto byte a byte.
- `flutter build apk --debug --no-pub --target-platform android-x64` compiló
  el APK de la aplicación. En ese APK, en modo avión, el flujo completo de
  Biblioteca convirtió un WAV de 30 s y guardó el MP3 en Descargas con el
  selector nativo. FFprobe confirmó MP3 estéreo a 48 kHz. Se abrió el menú
  nativo de compartir y se comprobó que el SHA-256 del WAV no había cambiado.

## Fase 04: selección, marcadores y recorte

- El Editor permite arrastrar los dos marcadores o editar inicio y fin en
  milisegundos. Valida los límites, resalta el intervalo sobre la onda y
  muestra la duración de la selección.
- **Recortar y escuchar** decodifica el intervalo y prepara un WAV privado
  con la frecuencia y canales de origen. La escucha admite pausa, búsqueda
  y bucle. **Volver a la pista completa** deja disponibles la edición de
  límites y el transporte de la pista en su posición anterior.
- El WAV usa PCM de 16 bits y está sujeto al espacio libre y al límite de
  RIFF. Para recortar cerca del final de un audio largo, FFmpeg decodifica
  desde el principio. La preparación es cancelable; se limpia el temporal
  al salir del Editor o al preparar otra selección.
- No se añadieron dependencias ni permisos. Queda por verificar la
  reproducción del WAV en iPhone y medir la latencia acústica del bucle en
  dispositivos físicos. La precisión contrastada corresponde al PCM
  recortado, no a una medición de latencia de salida de audio.

Para probar: `flutter run`, importar audio en **Biblioteca**, abrir **Editor
de audio**, mover los marcadores o usar **Editar tiempos** y pulsar **Recortar
y escuchar**. La exportación se documenta en la fase 05.

### Comprobaciones de fase 04

- `dart format .`: completado. `flutter analyze`: sin incidencias.
- `flutter test`: **20 pruebas aprobadas**, con FFmpeg de escritorio
  habilitado. Las nuevas pruebas cubren los límites de la selección y la
  limpieza del WAV parcial al cancelar, sin mover el transporte original.
- `flutter test integration_test/phase04_test.dart -d emulator-5554`:
  **2 pruebas aprobadas** en Android 14 en modo avión. Se verificaron el
  arrastre de ambos marcadores, el formulario (incluido un intervalo
  invertido), el bucle, la pausa y el regreso a la pista completa.
- El rango `[1237,4863)` ms de la señal estéreo a 48 kHz produjo **174 048
  muestras por canal**. El WAV coincide muestra por muestra con la sección
  correspondiente del PCM decodificado de cada entrada probada (WAV, MP3
  y AAC/M4A). Se verificó que el WAV original seguía idéntico byte a byte.
- Se repitieron las **2 pruebas de integración de la fase 03**, incluida
  la navegación por la onda con zoom y pinza. Compiló el APK de depuración
  con `flutter build apk --debug --no-pub --target-platform android-x64`.

## Fase 03: forma de onda y línea de tiempo

- El Editor abre la pista que está en Biblioteca y dibuja sus canales al
  producirse los picos. La regla temporal, los botones de zoom, el gesto
  de pinza, el desplazamiento horizontal y el cursor usan la misma escala.
  Un toque en la onda busca esa posición usando el reproductor compartido.
- Se usa FFmpegKit Audio y un isolate de Dart, sin dependencias ni permisos
  adicionales. Se conserva el caché completo mientras la pista está activa;
  el Editor lee solo los picos de la ventana visible y no replica en memoria
  ni el PCM ni el caché completo de la pista.
- El PCM se guarda temporalmente en partes y se elimina conforme se procesa.
  El espacio transitorio depende de cuánto se adelante FFmpeg al isolate;
  en grabaciones de alta frecuencia o con muchos canales un disco lleno
  puede impedir la generación. Un cierre abrupto puede dejar caché temporal.
- La posición usa el tiempo informado por el reproductor: los retardos,
  el relleno y las discontinuidades de algunos contenedores comprimidos
  requieren verificación por formato. Queda pendiente verificar iOS en
  macOS y medir rendimiento en dispositivos físicos y audio multicanal.

Para probar: `flutter run`, importar una pista en **Biblioteca**, abrir
**Editor de audio** y usar los botones de zoom, pellizcar y arrastrar la onda.
Tocar la onda mueve el cursor; **Reproducir** y **Pausar** actúan sobre la
misma pista. La selección y el recorte se documentan en la fase 04.

### Comprobaciones de fase 03

- `dart format .`: completado. `flutter analyze`: sin incidencias.
- `flutter test`: **18 pruebas aprobadas** con FFmpeg de escritorio. Las
  pruebas nuevas verifican extremos estéreo entre segmentos y niveles,
  reutilización de caché, cancelación y límites de la ventana temporal.
- `flutter test integration_test/phase03_test.dart -d emulator-5554`:
  **2 pruebas aprobadas** en Android 14 x86_64, en modo avión. En el Editor
  se comprobaron ambos botones de zoom, la pinza, el arrastre y el cursor
  tras tocar un punto de la onda.
- En ese emulador, una pista FLAC mono de una hora a 8 kHz dio el primer
  avance a los **120 ms** y completó el caché en **2,62 s**. El caché ocupó
  **2,40 MB**; la lectura de vista general a 360 píxeles devolvió **440 picos**
  y se comprobó el nivel de detalle en el último segundo.
- `flutter build apk --debug --no-pub --target-platform android-x64`:
  APK de la aplicación compilado.

## Fase 02: importación y reproducción

- Biblioteca importa con el selector nativo, muestra los metadatos originales
  y ofrece reproducción, pausa, reinicio y búsqueda. Solo se mantiene una
  pista de la sesión y su selección sobrevive al cambio de sección.
- Los adaptadores verificados en la PoC pasan al módulo `audio_engine`; la
  PoC conserva su entrada. No se incorporaron dependencias ni permisos:
  se usan `file_picker` 13.6.3, `just_audio` 0.10.6,
  `ffmpeg_kit_flutter_new_audio` 3.0.0 y `path_provider` 2.1.6.
- En Android se adopta la copia privada del selector para evitar una segunda
  copia completa. Las demás entradas se leen por bloques. Se prueban la
  decodificación inicial y la carga nativa; si esta última falla se intenta
  un WAV temporal. Los formatos no se aceptan solo por su extensión.
- Si la selección se cancela o no se puede validar, se conserva la pista
  anterior. Al retirar o sustituir la pista se liberan sus temporales. Un
  cierre abrupto puede dejar caché que el sistema puede recuperar.
- Queda pendiente comprobar el selector de Archivos y AVPlayer en iPhone,
  así como el comportamiento con proveedores y grabaciones grandes.
  La validación inicial acotada no detecta necesariamente daños al final
  de una pista. La copia WAV solo se genera si falla la carga nativa y
  está limitada por el espacio disponible y los 4 GiB de WAV/RIFF.

Para probar: `flutter run`, abrir **Biblioteca → Importar audio**, elegir
un audio disponible en el dispositivo y usar **Reproducir**, **Pausar**
y el control de posición. Para validar el adaptador en un dispositivo:
`flutter test integration_test/phase02_test.dart -d <dispositivo>`.

### Comprobaciones de fase 02

- `dart format .`: completado. `flutter analyze`: sin incidencias.
- `flutter test`: **15 pruebas aprobadas**, con FFmpeg de escritorio habilitado.
  Incluye pruebas de importación por bloques, adopción del caché, disco lleno,
  sustitución fallida y controles de Biblioteca.
- `flutter test integration_test/phase02_test.dart -d emulator-5554`:
  **2 pruebas aprobadas** en Android 14 en modo avión. Se comprobó búsqueda
  y pausa con el reproductor nativo, rechazo de un WAV truncado y conversión
  real de OGG/Vorbis a WAV al simular el rechazo de la primera carga nativa.
- `flutter build apk --debug --no-pub --target-platform android-x64`:
  APK de la entrada principal compilado.
- En el emulador Android 14 x86_64, en modo avión, Biblioteca importó un WAV
  real de 30 s desde Descargas y mostró 48 kHz y dos canales. Se buscó hacia
  la mitad, se reanudó y se pausó a 00:16. El selector también devolvió un
  WAV dañado; la app lo rechazó y conservó el anterior pausado en 00:16.
- El SHA-256 del WAV de Descargas quedó intacto. La única copia de esa pista
  en el caché de trabajo fue `source.wav`; se verificó que no quedó otra
  copia con el nombre original en el caché del selector.

La fase 03 se documenta en la sección anterior.

## Fase 01: diseño, navegación y estructura base

- `lib/main.dart` abre la aplicación con la Biblioteca. Proyectos y Ajustes
  completan la navegación principal; Editor y Exportación se abren como
  pantallas secundarias desde Biblioteca.
- Material 3 oscuro centralizado, nombre visible en Android e iOS, pantallas
  adaptables y catálogo localizable en español. Las vistas explican qué
  operaciones no están disponibles en esta fase. Ajustes muestra los datos
  de la aplicación y abre los avisos de licencias.
- `flutter_localizations` del SDK e `intl` **0.20.3** (BSD-3-Clause) pasan de
  transitivas a directas; ya estaban resueltas con Material UI. Inter **4.1**
  ([rsms/inter](https://github.com/rsms/inter/releases/tag/v4.1)) y Roboto Mono
  ([googlefonts/RobotoMono, revisión `111eb14`](https://github.com/googlefonts/RobotoMono/tree/111eb14e367888c9374da4da0b018e72cf8ac46d))
  se empaquetan en formato TTF con sus textos **SIL OFL 1.1**. No se requiere
  conexión para cargarlas.
- La navegación usa el estado local de Flutter y `Navigator`. Las pantallas
  no requieren un proveedor de estado global ni añaden permisos o plugins
  nativos. El nombre visible en iOS se configuró en `Info.plist`; no se
  compiló iOS desde este entorno Linux.
- La PoC y el contador se conservan como entradas independientes. Los pasos de
  distribución y pruebas físicas de fase 00 siguen pendientes.

Para abrir la aplicación: `flutter run`. Para abrir la PoC:
`flutter run -t lib/phase00/main.dart`. El contador de la plantilla se puede
ejecutar con `flutter run -t lib/phase00/counter_demo.dart`.

### Comprobaciones de fase 01

- `dart format .`: completado con Flutter 3.50.3 / Dart 3.14.3.
- `flutter analyze`: sin incidencias.
- `flutter test`: **8 pruebas aprobadas**, con FFmpeg de escritorio habilitado.
  Las tres pruebas nuevas cubren las cinco pantallas y el retroceso, la
  conservación de la sección al girar, y el español como idioma de reserva con
  texto ampliado y acceso a las licencias.
- `flutter build apk --debug --no-pub --target-platform android-x64`:
  APK de la entrada principal compilado.
- APK instalado en un emulador Android 14 x86_64. En modo avión se recorrieron
  las cinco pantallas, se verificó el retroceso del sistema desde Editor y
  Exportación y se abrió la página de licencias. El APK contiene ambas
  tipografías y sus avisos OFL.

## Fase 00: validación técnica

### Alcance y resultado

Validación de una PoC local independiente: selector del sistema, inspección,
onda de dos niveles, escucha y bucle de un intervalo, y exportación y reapertura
de MP3, WAV, AAC/M4A y FLAC. Durante la fase 00, la plantilla del contador
seguía siendo la entrada predeterminada.

Se elige **FFmpegKit Audio 3.0.0 para el procesamiento** de la PoC: el
binario Android pasó la matriz de códecs y precisión y comparte el adaptador
con FFprobe. Se usa **`just_audio` para la escucha**, sin mezclarlo con la
exportación; queda prevista la escucha en WAV cuando el reproductor no acepta
el original. La adopción para distribuir en iOS sigue condicionada a la prueba
en dispositivo y a la revisión de la integración y las licencias.

### Entorno y dependencias

- Flutter **3.50.3** / Dart **3.14.3**. Android **API 24+**, compile/target
  **36**, AGP **9.3.1**, Gradle **9.5.0**. iOS **15.0+**, configurado en Xcode
  y en el framework de la aplicación.
- Dependencias directas fijadas en `pubspec.yaml`: `ffmpeg_kit_flutter_new_audio`
  **3.0.0** (LGPL-3.0), `just_audio` **0.10.6** (MIT), `file_picker`
  **13.6.3** (MIT), `path_provider` **2.1.6** (BSD-3-Clause), `material_ui`
  **1.13.0** (BSD-3-Clause, implementación oficial de Material para este SDK)
  e `integration_test` del SDK para pruebas. El fork 3.0.0 publicado en noviembre
  de 2026 usa FFmpeg **8.1.3** y requiere Flutter 3.41+, Dart 3.11+, API 24+
  e iOS 15+. No se incorporaron las dependencias de fases posteriores.
- Se cambió únicamente el import de Material de la plantilla y de su prueba a
  la biblioteca oficial `material_ui`, porque Flutter 3.50 marca el import
  anterior como obsoleto.

### Distribución

| Artefacto | Evidencia y limitación |
| --- | --- |
| Android `com.antonkarpenko:ffmpeg-kit-audio:2.3.0` | AAR SHA-256 `509d1613946c4e33401ddcc5038b07a0b5775194ba99b6cf5259a3872ee4adf6`. Los ELF arm64 y x86_64 tienen alineación de 16 KiB. En un emulador x86_64 Android 15/API 35, `getconf PAGE_SIZE` devolvió `16384` y el AAR codificó y decodificó los cuatro formatos. `LICENSES/NOTICE.txt` incluye FFmpeg y LAME 3.100. Queda verificar el AAB de distribución. |
| iOS [8.1.3-audio](https://github.com/sk3llo/ffmpeg_kit_flutter/releases/tag/8.1.3-audio) | Verificados los SHA-256 del ZIP iOS y del XCFramework `ffmpegkit`. El XCFramework de SwiftPM declara arm64 de dispositivo y arm64/x86_64 de simulador. El binario inspeccionado enlaza dinámicamente los frameworks FFmpeg vía `@rpath`; el inventario declara un mínimo de iOS 15.0 y contiene LAME. Compilación, firma, rendimiento y reproducción pendientes de un Mac y un iPhone. |

El APK debug de integración se compiló e instaló en el emulador. Su manifiesto
empaquetado declara `minSdkVersion=24` y `targetSdkVersion=36`; pasó
`zipalign -c -P 16 -v 4`. Incluye `arm64-v8a`, `armeabi-v7a` y `x86_64` y pesa
unos 152 MiB en depuración. No es una medida del tamaño del AAB de publicación.

Antes de distribuir: verificar `-buildconf` de ambos binarios integrados,
adjuntar avisos y fuentes correspondientes incluidas las modificaciones,
validar las condiciones LGPL de sustitución o reenlace en el canal elegido y
revisar las obligaciones de AAC según mercado. Referencias:
[FFmpeg](https://ffmpeg.org/legal.html), [páginas Android de 16 KiB](https://developer.android.com/guide/practices/page-sizes).

### Matriz y precisión

El fixture es de 10 s, estéreo, 48 kHz. El recorte `[1237,4863)` ms
corresponde a las muestras `[59376,233424)` (174 048 por canal). Linux usó
FFmpeg **6.1.1** del sistema a través del mismo contrato y de los mismos
argumentos Dart; este binario es una referencia de prueba y no se distribuye.

| Salida | Linux: muestras por canal | Linux: comparación | Linux: exportar, decodificar y verificar |
| --- | ---: | --- | ---: |
| MP3 (`libmp3lame`) | 174 048 | Dos marcas con desfase `[0, 0]` muestras | 379–825 ms |
| WAV (`pcm_s16le`) | 174 048 | PCM idéntico muestra por muestra | 360–834 ms |
| AAC-LC/M4A (`aac`) | 174 080 | 32 muestras adicionales al decodificar; marcas `[0, 0]` | 480–1 005 ms |
| FLAC (`flac`) | 174 048 | PCM idéntico muestra por muestra | 410–807 ms |

Entradas inspeccionadas y decodificadas en Linux: WAV, MP3 VBR, AAC ADTS,
AAC/M4A, FLAC y OGG/Vorbis. Se rechazó un WAV truncado, se comparó el archivo
original byte a byte y se verificó la limpieza al cancelar antes de procesar.
Los desfases son los medidos por correlación de dos marcas internas; no son una
medición acústica de los límites al reproducir en un dispositivo.

La misma señal se probó también desde Java con el **AAR FFmpeg 8.1.3**, en un
emulador **Android 14/API 34, x86_64, páginas de 4 KiB, modo avión**. FFprobe
inspeccionó y FFmpeg decodificó las mismas seis entradas. Los cinco orígenes
comprimidos también se recortaron a WAV y dieron 174 048 muestras por canal.
`-encoders` incluyó además `libvorbis` y `libopus`. `-buildconf` no listó
`--enable-gpl` ni `--enable-nonfree`.

| Salida | Android AAR: muestras por canal | Android AAR: comparación | Android AAR: codificar y decodificar |
| --- | ---: | --- | ---: |
| MP3 | 174 048 | Desfase `[0, 0]` | 834 ms |
| WAV | 174 048 | PCM idéntico | 757 ms |
| AAC-LC/M4A | 174 080 | 32 muestras de relleno; desfase `[0, 0]` | 959 ms |
| FLAC | 174 048 | PCM idéntico | 834 ms |

La integración Flutter reprodujo la misma matriz de precisión en el emulador
Android 14 en modo avión y reabrió las cuatro salidas con `just_audio`.
También abrió los seis tipos de entrada y registró **29 posiciones relativas** y
el retorno al comienzo de un bucle de 400 ms. La onda del fixture tardó
686 ms; exportar, decodificar, comprobar y abrir las salidas tardó 2 509 ms
(MP3), 2 370 ms (WAV), 1 827 ms (AAC/M4A) y 1 506 ms (FLAC).
La onda de 60 s de una pista de una hora tardó **563 ms**; el recorte desde el
minuto 59 tardó **9 375 ms**. El RSS al final de esas operaciones fue de
aproximadamente 403 MiB para el proceso Flutter de depuración, no un pico.
Se canceló el renderizado de una hora después del primer progreso y se
comprobó que el directorio parcial se eliminó.

Los tiempos Android de esta comprobación incluyen dos arranques de `app_process`
y no miden la interfaz Flutter. El AAR emitió los 60 s de PCM de la pista de
una hora en **369 ms** y recortó 3 s en el minuto 59 en **1 797 ms** (ambos
incluyen el arranque Java). Una operación de render de una hora cancelada
tras recibir progreso finalizó con código nativo **255** (`cancel`).
La prueba desde `shell` no pudo crear una FIFO en `/data/local/tmp`, pero la
**integración Flutter sí abrió la FIFO de FFmpegKit en el sandbox de la app**:
transfirió 96 000 bytes de PCM mono en **141 ms**. Es una comprobación de
transporte de un segundo. La pantalla sigue usando un temporal acotado y lo
elimina tras generar los picos hasta probar la lectura incremental, la
cancelación de ambos extremos y el mismo transporte en iOS.

En Linux la onda de 10 s tardó **106–230 ms** (960 000 bytes PCM); la ventana
de 60 s de una pista FLAC de una hora, **110–306 ms** (5 760 000 bytes PCM,
RSS del proceso Dart ≈149–153 MiB). El recorte de 3 s en el minuto 59 tardó
**975–2 460 ms**
con decodificación desde el comienzo. La pista de una hora es silencio
comprimido, por lo que no modela el volumen de E/S de una grabación grande.
Son medidas puntuales de desarrollo;
RSS no incluye el subproceso FFmpeg y no representa un pico ni un presupuesto
de memoria móvil.

### Comprobaciones del proyecto

- `dart format .`: completado.
- `flutter analyze`: sin incidencias.
- `flutter test`, con el binario de referencia habilitado: **5 pruebas
  aprobadas**, incluida la prueba del contador. La gestión de un fallo de
  escritura con parcial se verifica con un error `ENOSPC` simulado; no se
  llenó el disco de un dispositivo.
- `flutter test integration_test/phase00_test.dart -d emulator-5554`:
  **2 pruebas de integración aprobadas** en Android 14 x86_64, modo avión.
- `flutter build apk --debug --target-platform android-x64 -t lib/phase00/main.dart`:
  APK de la pantalla PoC compilado.
- Pantalla PoC instalada en Android 14: en modo avión se seleccionó el WAV
  desde Descargas, se vieron sus metadatos, la onda y el zoom a 7×, se inició la
  escucha de `1237–4863` ms, se exportó a WAV y se reabrió el resultado. El
  SHA-256 del archivo de Descargas fue idéntico antes y después.

**Pendiente para cerrar la validación multiplataforma:** repetir el flujo en
un iPhone con la herramienta de compilación y firma de Apple, comprobar
limitaciones de AVPlayer y el selector de Archivos, y revisar la distribución
LGPL. Quedan también por validar Android físico, el AAB final y escenarios de
E/S de grabaciones grandes con proveedores de documentos reales. Estas
comprobaciones no se contabilizan como aprobadas.

### Cómo repetir la validación

Usa Flutter **3.50.3** en `PATH`; el SDK **3.38.4** que tenía la plantilla
no puede resolver este `pubspec`.

```sh
flutter pub get
dart format .
flutter analyze
flutter test
SPINCUT_FFMPEG_BIN_DIR=/ruta/a/bin flutter test test/phase00_audio_test.dart
flutter test integration_test/phase00_test.dart -d <dispositivo>
flutter run -d <dispositivo> -t lib/phase00/main.dart
```

La validación de escritorio es opcional y requiere `ffmpeg` y `ffprobe` en el
directorio indicado. La prueba nativa genera su propio WAV estéreo de 10 s a
48 kHz. Para el selector, colocar un audio disponible sin red en Descargas o
Archivos. Importar, probar ambos niveles de zoom, introducir `1237` y `4863` ms
para una pista de al menos cinco segundos, activar el bucle, exportar con cada
formato y pulsar **Reabrir resultado**. La ruta indicada es privada y temporal;
el guardado en una ubicación elegida por el usuario corresponde a la fase 05.
