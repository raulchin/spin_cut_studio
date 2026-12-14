# SpinCut Studio — Progreso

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
  distribución y pruebas físicas de fase 00 siguen pendientes. La fase 02
  no se ha iniciado.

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
